defmodule AutopublishAiWeb.Dashboard.FailingGoogleSearchConsoleStub do
  @moduledoc false

  @behaviour AutopublishAi.Api.GoogleSearchConsole

  @spec fetch_performance(String.t(), Date.t(), Date.t()) :: {:error, :forced_sync_failure}
  def fetch_performance(_property_id, _start_date, _end_date), do: {:error, :forced_sync_failure}
end

defmodule AutopublishAiWeb.Dashboard.PageLiveGscAtomicTest do
  use AutopublishAiWeb.ConnCase, async: false

  import Ecto.Query
  import Phoenix.LiveViewTest

  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo

  setup do
    original_provider = Application.get_env(:autopublish_ai, :google_search_console_provider)

    Application.put_env(
      :autopublish_ai,
      :google_search_console_provider,
      AutopublishAiWeb.Dashboard.FailingGoogleSearchConsoleStub
    )

    on_exit(fn ->
      Application.put_env(:autopublish_ai, :google_search_console_provider, original_provider)
    end)

    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "gsc-atomic-#{suffix}@example.com",
        name: "GSC Atomic #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "GSC Atomic Workspace #{suffix}",
        slug: "gsc-atomic-workspace-#{suffix}",
        tenant: "gsc-atomic-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %Subscription{}
    |> Subscription.changeset(%{
      workspace_id: workspace.id,
      provider: "lemon_squeezy",
      plan_key: "pro",
      billing_interval: "monthly",
      status: "active",
      extra_site_count: 1
    })
    |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "GSC Atomic Site #{suffix}",
        slug: "gsc-atomic-site-#{suffix}",
        primary_domain: "gsc-atomic-#{suffix}.example.com",
        default_language: "en",
        region: "us",
        cms_type: "managed",
        status: "active"
      })
      |> Repo.insert!()

    session = SessionManager.create_session!(user.id, workspace.id)

    conn =
      build_conn()
      |> Plug.Test.init_test_session(%{
        authenticated: true,
        session_token: session.token,
        workspace_id: workspace.id,
        user_id: user.id
      })

    {:ok, conn: conn, site: site}
  end

  test "site-scoped analytics rolls back a partial Search Console connect when sync fails", %{
    conn: conn,
    site: site
  } do
    managed_blog_property_id = "sc-domain:#{site.slug}.autopublishai.com"

    %AnalyticsProperty{}
    |> AnalyticsProperty.changeset(%{
      site_id: site.id,
      provider: "gsc",
      property_id: managed_blog_property_id,
      display_name: "Managed blog domain · #{site.slug}.autopublishai.com",
      connected_at: DateTime.utc_now() |> DateTime.truncate(:second),
      status: "connected"
    })
    |> Repo.insert!()

    {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/analytics")

    assert html =~ "Tracking 1 connected Search Console property"
    assert html =~ managed_blog_property_id

    _review_html =
      render_click(
        element(view, ".db-page-header__actions button[phx-click='open_gsc_connect_modal']")
      )

    _review_html =
      view
      |> element("form[phx-submit='next_gsc_connect_step']")
      |> render_submit(%{
        "gsc_connect" => %{
          "site_domain" => site.primary_domain,
          "blog_domain" => "#{site.slug}.autopublishai.com",
          "connect_site_domain" => "true",
          "connect_blog_domain" => "true"
        }
      })

    error_html =
      view
      |> element("form[phx-submit='connect_gsc']")
      |> render_submit(%{
        "gsc_connect" => %{
          "site_domain" => site.primary_domain,
          "blog_domain" => "#{site.slug}.autopublishai.com",
          "connect_site_domain" => "true",
          "connect_blog_domain" => "true"
        }
      })

    assert error_html =~ "Failed to connect Search Console"

    properties =
      Repo.all(
        from prop in AnalyticsProperty,
          where: prop.site_id == ^site.id and prop.provider == "gsc",
          order_by: [asc: prop.property_id]
      )

    assert Enum.map(properties, & &1.property_id) == [managed_blog_property_id]
  end
end
