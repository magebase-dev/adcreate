defmodule AutopublishAi.Api.ServicePlanEntitlementsTest do
  use AutopublishAi.DataCase, async: true

  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Content.Checks.CustomDomainSlotAvailable
  alias AutopublishAi.Content.Checks.SiteCapacityAvailable
  alias AutopublishAi.Content
  alias AutopublishAi.Content.Resources.CustomDomain
  alias AutopublishAi.Content.Resources.Site, as: SiteResource
  alias Ash.Error.Forbidden

  defp workspace_fixture(plan_key) do
    suffix = System.unique_integer([:positive])

    user =
      %User{}
      |> User.create_changeset(%{
        email: "plan-owner-#{suffix}@example.com",
        name: "Plan Owner #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Plan Workspace #{suffix}",
        slug: "plan-workspace-#{suffix}",
        tenant: "plan-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: plan_key,
        billing_interval: "monthly",
        settings: %{}
      })
      |> Repo.insert!()

    %WorkspaceMembership{}
    |> WorkspaceMembership.changeset(%{
      workspace_id: workspace.id,
      user_id: user.id,
      role: "owner",
      invited_by_user_id: user.id
    })
    |> Repo.insert!()

    subscription =
      %Subscription{}
      |> Subscription.changeset(%{
        workspace_id: workspace.id,
        provider: "lemon_squeezy",
        plan_key: plan_key,
        billing_interval: "monthly",
        status: "active",
        extra_site_count: 0
      })
      |> Repo.insert!()

    %{user: user, workspace: workspace, subscription: subscription}
  end

  defp site_attrs(index) do
    %{
      "name" => "Client Site #{index}",
      "slug" => "client-site-#{index}",
      "primary_domain" => "client-site-#{index}.example.com",
      "cms_type" => "managed"
    }
  end

  test "starter plan blocks a second site through the service layer" do
    %{workspace: workspace} = workspace_fixture("starter")

    assert {:ok, _site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    assert {:error, :site_limit_reached} =
             Service.create_site(%{workspace_id: workspace.id}, site_attrs(2))
  end

  test "starter plan blocks invites once the single seat is occupied" do
    %{user: user, workspace: workspace} = workspace_fixture("starter")

    assert {:error, :seat_limit_reached} =
             Service.create_team_invite(%{
               "workspace_id" => workspace.id,
               "invited_by_user_id" => user.id,
               "email" => "teammate@example.com",
               "role" => "member"
             })
  end

  test "site resource create action is forbidden when starter capacity is exhausted" do
    %{workspace: workspace} = workspace_fixture("starter")

    assert {:ok, _site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    assert {:error, %Forbidden{}} =
             Ash.create(
               SiteResource,
               %{
                 workspace_id: workspace.id,
                 tenant: workspace.id,
                 name: "Second Site",
                 slug: "second-site",
                 primary_domain: "second-site.example.com",
                 cms_type: "managed",
                 default_language: "en"
               },
               action: :create,
               domain: Content,
               tenant: workspace.id,
               authorize?: true
             )
  end

  test "custom domains are forbidden on the free plan through Ash policies" do
    %{workspace: workspace} = workspace_fixture("free")
    assert {:ok, site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    assert {:error, %Forbidden{}} =
             Ash.create(
               CustomDomain,
               %{
                 site_id: site.id,
                 workspace_id: workspace.id,
                 tenant: workspace.id,
                 domain: "blog.client-site-1.example.com",
                 dns_provider: "manual"
               },
               action: :add_domain,
               domain: Content,
               tenant: workspace.id,
               authorize?: true
             )
  end

  test "custom domain slot check authorizes starter sites with no attached domain" do
    %{workspace: workspace} = workspace_fixture("starter")
    assert {:ok, site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    changeset =
      Ash.Changeset.for_create(
        CustomDomain,
        :add_domain,
        %{
          workspace_id: workspace.id,
          tenant: workspace.id,
          site_id: site.id,
          domain: "blog.client-site-1.example.com",
          dns_provider: "manual"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert {:ok, true} =
             CustomDomainSlotAvailable.match?(nil, %{subject: changeset}, [])
  end

  test "custom domain slot check rejects sites that already have a custom domain and fails loudly without a subject" do
    %{workspace: workspace} = workspace_fixture("starter")
    assert {:ok, site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    assert {:ok, _domain} =
             Ash.create(
               CustomDomain,
               %{
                 site_id: site.id,
                 workspace_id: workspace.id,
                 tenant: workspace.id,
                 domain: "blog.client-site-1.example.com",
                 dns_provider: "manual"
               },
               action: :add_domain,
               domain: Content,
               tenant: workspace.id,
               authorize?: true
             )

    changeset =
      Ash.Changeset.for_create(
        CustomDomain,
        :add_domain,
        %{
          workspace_id: workspace.id,
          tenant: workspace.id,
          site_id: site.id,
          domain: "second.blog.client-site-1.example.com",
          dns_provider: "manual"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert {:ok, false} =
             CustomDomainSlotAvailable.match?(nil, %{subject: changeset}, [])

    assert {:error, "custom domain check requires a changeset subject"} =
             CustomDomainSlotAvailable.match?(nil, %{}, [])
  end

  test "custom domain slot check raises when the changeset is missing workspace or site ids" do
    %{workspace: workspace} = workspace_fixture("starter")
    assert {:ok, site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    missing_workspace_changeset =
      Ash.Changeset.for_create(
        CustomDomain,
        :add_domain,
        %{
          tenant: workspace.id,
          site_id: site.id,
          domain: "missing-workspace.example.com",
          dns_provider: "manual"
        },
        domain: Content,
        tenant: workspace.id
      )

    missing_site_changeset =
      Ash.Changeset.for_create(
        CustomDomain,
        :add_domain,
        %{
          workspace_id: workspace.id,
          tenant: workspace.id,
          domain: "missing-site.example.com",
          dns_provider: "manual"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert_raise RuntimeError, "custom domain check requires workspace_id", fn ->
      CustomDomainSlotAvailable.match?(nil, %{subject: missing_workspace_changeset}, [])
    end

    assert_raise RuntimeError, "custom domain check requires site_id", fn ->
      CustomDomainSlotAvailable.match?(nil, %{subject: missing_site_changeset}, [])
    end
  end

  test "site capacity check authorizes empty workspaces and rejects saturated ones" do
    %{workspace: workspace} = workspace_fixture("starter")

    empty_site_changeset =
      Ash.Changeset.for_create(
        SiteResource,
        :create,
        %{
          workspace_id: workspace.id,
          tenant: workspace.id,
          name: "Empty Site",
          slug: "empty-site",
          primary_domain: "empty-site.example.com",
          cms_type: "managed",
          default_language: "en"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert {:ok, true} =
             SiteCapacityAvailable.match?(nil, %{subject: empty_site_changeset}, [])

    assert {:ok, _site} = Service.create_site(%{workspace_id: workspace.id}, site_attrs(1))

    full_site_changeset =
      Ash.Changeset.for_create(
        SiteResource,
        :create,
        %{
          workspace_id: workspace.id,
          tenant: workspace.id,
          name: "Second Site",
          slug: "second-site",
          primary_domain: "second-site.example.com",
          cms_type: "managed",
          default_language: "en"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert {:ok, false} =
             SiteCapacityAvailable.match?(nil, %{subject: full_site_changeset}, [])

    assert {:error, "site capacity check requires a changeset subject"} =
             SiteCapacityAvailable.match?(nil, %{}, [])
  end

  test "site capacity check raises when the workspace id is missing from the changeset" do
    %{workspace: workspace} = workspace_fixture("starter")

    missing_workspace_changeset =
      Ash.Changeset.for_create(
        SiteResource,
        :create,
        %{
          tenant: workspace.id,
          name: "Missing Workspace",
          slug: "missing-workspace",
          primary_domain: "missing-workspace.example.com",
          cms_type: "managed",
          default_language: "en"
        },
        domain: Content,
        tenant: workspace.id
      )

    assert_raise RuntimeError, "site capacity check requires workspace_id", fn ->
      SiteCapacityAvailable.match?(nil, %{subject: missing_workspace_changeset}, [])
    end
  end
end
