defmodule AutopublishAiWeb.Themes.OrganicThemeControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.ThemeHosting
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo

  defp unique_suffix, do: Integer.to_string(System.unique_integer([:positive]))

  defp insert_user(suffix) do
    %User{}
    |> User.create_changeset(%{
      email: "organic-test-#{suffix}@example.com",
      name: "Organic Tester #{suffix}",
      password_hash: "hashed-password"
    })
    |> Repo.insert!()
  end

  defp insert_workspace(user, suffix) do
    %Workspace{}
    |> Workspace.create_changeset(%{
      name: "Test Workspace #{suffix}",
      slug: "organic-ws-#{suffix}",
      tenant: "organic-ws-#{suffix}",
      owner_user_id: user.id,
      plan_key: "pro",
      billing_interval: "monthly"
    })
    |> Repo.insert!()
  end

  defp insert_site(workspace, suffix) do
    %Site{}
    |> Site.create_changeset(%{
      workspace_id: workspace.id,
      tenant: workspace.tenant,
      name: "My Test Blog #{suffix}",
      slug: "my-test-blog-#{suffix}",
      primary_domain: "my-test-blog-#{suffix}.example.com",
      cms_type: "managed",
      default_language: "en",
      region: "us",
      status: "active"
    })
    |> Repo.insert!()
  end

  defp insert_article(site, workspace, attrs) do
    suffix = unique_suffix()

    %Article{}
    |> Article.create_changeset(
      Map.merge(
        %{
          site_id: site.id,
          tenant: workspace.tenant,
          title: "Test Article #{suffix}",
          slug: "test-article-#{suffix}",
          status: "published",
          source_type: "keyword",
          content_markdown: "This is the article body.\n\nSecond paragraph content.",
          language: "en"
        },
        attrs
      )
    )
    |> Repo.insert!()
  end

  defp insert_theme_hosting(site, workspace, config) do
    default_config = %{
      "site_title" => "Custom Blog Title",
      "site_tagline" => "Custom tagline",
      "hero_title" => "Custom Hero Title",
      "hero_subtitle" => "Custom Hero Subtitle",
      "subscribe_cta" => "Subscribe Now",
      "nav_links" => [%{"label" => "Lifestyle", "href" => "#"}],
      "footer_tagline" => "Custom footer tagline",
      "footer_links" => [%{"label" => "About", "href" => "/about"}],
      "social_links" => [%{"platform" => "Instagram", "href" => "https://instagram.com/test"}]
    }

    merged = Map.merge(default_config, config)

    %ThemeHosting{}
    |> ThemeHosting.changeset(%{
      site_id: site.id,
      workspace_id: workspace.id,
      theme_slug: "organic",
      theme_version: "1.0.0",
      theme_config_json: merged,
      plan_key: "free",
      page_quota: 50,
      storage_quota_mb: 100,
      enabled: true
    })
    |> Repo.insert!()
  end

  setup do
    suffix = unique_suffix()
    user = insert_user(suffix)
    workspace = insert_workspace(user, suffix)
    site = insert_site(workspace, suffix)

    session = SessionManager.create_session!(user.id, workspace.id)

    conn =
      build_conn()
      |> Plug.Test.init_test_session(%{
        authenticated: true,
        session_token: session.token,
        workspace_id: workspace.id,
        user_id: user.id
      })

    {:ok, conn: conn, workspace: workspace, site: site}
  end

  describe "preview SSR pages" do
    test "home page renders via controller with cache headers", %{
      conn: conn,
      site: site,
      workspace: ws
    } do
      insert_theme_hosting(site, ws, %{"site_title" => "The Garden Dispatch"})

      conn = get(conn, "/preview/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "The Garden Dispatch"
      assert html =~ "og-preview-banner"
      assert html =~ "og-navbar"
      assert get_resp_header(conn, "cache-control") != []
      assert get_resp_header(conn, "cdn-cache-control") != []
    end

    test "article page renders the article title and body", %{
      conn: conn,
      site: site,
      workspace: ws
    } do
      article =
        insert_article(site, ws, %{
          title: "How to Build a Content Pipeline",
          slug: "how-to-build-content-pipeline",
          content_markdown:
            "This is the first paragraph.\n\nThis is the second paragraph with more details."
        })

      conn = get(conn, "/preview/#{site.slug}/posts/#{article.slug}")
      html = html_response(conn, 200)

      assert html =~ "How to Build a Content Pipeline"
      assert html =~ "This is the first paragraph."
      assert html =~ "This is the second paragraph with more details."
      assert html =~ "/preview/#{site.slug}"
    end

    test "tag page renders the tag heading", %{conn: conn, site: site, workspace: ws} do
      insert_article(site, ws, %{title: "Lifestyle Story"})

      conn = get(conn, "/preview/#{site.slug}/tags/lifestyle")
      html = html_response(conn, 200)

      assert html =~ "Lifestyle"
      assert html =~ "og-tag-hero"
      assert html =~ "Lifestyle Story"
    end
  end

  describe "dashboard theme settings" do
    test "theme tab pre-populates saved theme config", %{conn: conn, site: site, workspace: ws} do
      insert_theme_hosting(site, ws, %{
        "site_title" => "Prepopulated Blog Title",
        "hero_title" => "Prepopulated Hero Title"
      })

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")
      html = render_click(view, "set_site_settings_tab", %{"tab" => "theme"})

      assert html =~ "Prepopulated Blog Title"
      assert html =~ "Prepopulated Hero Title"
    end

    test "saving theme config persists to the theme_hostings table", %{conn: conn, site: site} do
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")
      html = render_click(view, "set_site_settings_tab", %{"tab" => "theme"})
      assert html =~ "Site title"

      render_submit(view, "save_theme_config", %{
        "theme_config" => %{
          "theme_slug" => "organic",
          "site_title" => "Updated Blog Title",
          "hero_title" => "Updated Hero Title",
          "hero_subtitle" => "Updated subtitle",
          "subscribe_cta" => "Join Now",
          "footer_tagline" => "Updated footer",
          "nav_links_csv" => "Lifestyle, Travel",
          "instagram_href" => "https://instagram.com/updated",
          "pinterest_href" => ""
        }
      })

      saved = Repo.get_by(ThemeHosting, site_id: site.id)
      assert saved.theme_slug == "organic"
      assert saved.theme_config_json["site_title"] == "Updated Blog Title"

      assert Enum.any?(saved.theme_config_json["nav_links"], fn link ->
               link["label"] == "Travel" and link["href"] == "/preview/#{site.slug}/tags/travel"
             end)

      refute Enum.any?(saved.theme_config_json["nav_links"], fn link ->
               link["href"] == "#"
             end)

      refute Enum.any?(saved.theme_config_json["footer_links"], fn link ->
               link["href"] == "#"
             end)
    end

    test "saving theme config accepts brute and transact preview slugs", %{conn: conn, site: site} do
      Enum.each(
        [
          {"brute", "/preview/brute/#{site.slug}/tags/travel"},
          {"transact", "/preview/transact/#{site.slug}/tags/travel"}
        ],
        fn {theme_slug, expected_href} ->
          {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")
          render_click(view, "set_site_settings_tab", %{"tab" => "theme"})

          render_submit(view, "save_theme_config", %{
            "theme_config" => %{
              "theme_slug" => theme_slug,
              "site_title" => "#{String.capitalize(theme_slug)} Title",
              "hero_title" => "#{String.capitalize(theme_slug)} Hero",
              "hero_subtitle" => "Updated subtitle",
              "subscribe_cta" => "Join Now",
              "footer_tagline" => "Updated footer",
              "nav_links_csv" => "Travel",
              "instagram_href" => "",
              "pinterest_href" => ""
            }
          })

          saved = Repo.get_by!(ThemeHosting, site_id: site.id)
          assert saved.theme_slug == theme_slug

          assert Enum.any?(saved.theme_config_json["nav_links"], fn link ->
                   link["label"] == "Travel" and link["href"] == expected_href
                 end)
        end
      )
    end
  end
end
