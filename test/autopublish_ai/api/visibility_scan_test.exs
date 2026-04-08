defmodule AutopublishAi.Api.VisibilityScanTest do
  use AutopublishAi.DataCase, async: false

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service

  setup do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "visibility-scan-#{suffix}@example.com",
        name: "Visibility Scan #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Visibility Scan Workspace #{suffix}",
        slug: "visibility-scan-workspace-#{suffix}",
        tenant: "visibility-scan-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Visibility Scan Site #{suffix}",
        primary_domain: "visibility-scan-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "active",
        onboarding_status: "completed"
      })
      |> Repo.insert!()

    %SiteBrandDocument{}
    |> SiteBrandDocument.changeset(%{
      site_id: site.id,
      source_url: "https://#{site.primary_domain}",
      page_title: "#{site.name} Home",
      content_markdown: "# #{site.name}\n\nVisibility scan source content.",
      content_text: "Visibility scan source content.",
      status: "embedded",
      chunk_count: 1,
      scraped_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
    })
    |> Repo.insert!()

    %Article{}
    |> Article.create_changeset(%{
      site_id: site.id,
      tenant: workspace.tenant,
      title: "Visibility Source Article",
      slug: "visibility-source-article",
      language: "en",
      country: "US",
      locale: "en-US",
      status: "draft",
      source_type: "keyword",
      keywords: ["visibility", "ai search"]
    })
    |> Repo.insert!()

    {:ok, project} =
      Service.create_visibility_project(%{workspace_id: workspace.id}, %{
        "site_id" => site.id,
        "brand_domain" => site.primary_domain,
        "keywords" => [site.name]
      })

    {:ok, workspace: workspace, project: project}
  end

  test "run_visibility_scan/3 rejects unverified providers when synthetic scans are disabled", %{
    workspace: workspace,
    project: project
  } do
    previous = Application.get_env(:autopublish_ai, :allow_synthetic_visibility_scans)

    Application.put_env(:autopublish_ai, :allow_synthetic_visibility_scans, false)

    on_exit(fn ->
      if is_nil(previous) do
        Application.delete_env(:autopublish_ai, :allow_synthetic_visibility_scans)
      else
        Application.put_env(:autopublish_ai, :allow_synthetic_visibility_scans, previous)
      end
    end)

    assert {:error, {:unverified_visibility_scan_provider, _provider}} =
             Service.run_visibility_scan(%{workspace_id: workspace.id}, project.id, %{})
  end
end
