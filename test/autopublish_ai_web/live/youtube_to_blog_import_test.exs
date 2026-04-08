defmodule AutopublishAiWeb.Dashboard.YouTubeMetadataStub do
  @moduledoc false

  @behaviour AutopublishAi.Api.YouTubeMetadata

  @spec fetch(String.t()) :: {:ok, map()}
  def fetch(_url) do
    {:ok,
     %{
       video_id: "EyMkPUQ6b18",
       title: "Draft from a real YouTube URL",
       channel_name: "Demo Channel",
       canonical_url: "https://www.youtube.com/watch?v=EyMkPUQ6b18"
     }}
  end
end

defmodule AutopublishAiWeb.Dashboard.YouTubeToBlogImportTest do
  use AutopublishAiWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.YouTubeSource
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo

  defp auth_conn(conn), do: conn

  setup do
    original_provider = Application.get_env(:autopublish_ai, :youtube_metadata_provider)

    Application.put_env(
      :autopublish_ai,
      :youtube_metadata_provider,
      AutopublishAiWeb.Dashboard.YouTubeMetadataStub
    )

    on_exit(fn ->
      Application.put_env(:autopublish_ai, :youtube_metadata_provider, original_provider)
    end)

    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "youtube-import-#{suffix}@example.com",
        name: "YouTube Import #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "YouTube Import Workspace #{suffix}",
        slug: "youtube-import-workspace-#{suffix}",
        tenant: "youtube-import-workspace-#{suffix}",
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
        name: "YouTube Import Site #{suffix}",
        slug: "youtube-import-site-#{suffix}",
        primary_domain: "youtube-import-#{suffix}.example.com",
        default_language: "en",
        region: "us",
        cms_type: "managed",
        status: "active"
      })
      |> Repo.insert!()

    {:ok, %{site: onboarded_site}} =
      Service.onboard_site(
        %{workspace_id: workspace.id},
        site.id,
        %{"landing_page_url" => "https://#{site.primary_domain}"}
      )

    session = SessionManager.create_session!(user.id, workspace.id)

    conn =
      build_conn()
      |> Plug.Test.init_test_session(%{
        authenticated: true,
        session_token: session.token,
        workspace_id: workspace.id,
        user_id: user.id
      })

    {:ok, conn: conn, site: onboarded_site}
  end

  test "creates and renders a draft row for a non-fixture YouTube URL", %{conn: conn, site: site} do
    conn = auth_conn(conn)

    {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")

    html =
      view
      |> element("form[phx-submit='import_youtube']")
      |> render_submit(%{
        "youtube_import" => %{
          "urls" => "https://www.youtube.com/watch?v=EyMkPUQ6b18"
        }
      })

    assert html =~ "Article Drafts"
    assert html =~ "Draft from a real YouTube URL"
    assert html =~ "Demo Channel"
    assert html =~ "Open draft"
    assert html =~ "Open video"

    assert source =
             Repo.get_by(YouTubeSource,
               site_id: site.id,
               video_id: "EyMkPUQ6b18"
             )

    assert article =
             Repo.get_by(Article,
               site_id: site.id,
               youtube_source_id: source.id,
               source_type: "youtube"
             )

    assert article.title == "Draft from a real YouTube URL"
    assert article.status == "draft"
    assert article.title == source.title
  end
end
