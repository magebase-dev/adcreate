defmodule AutopublishAiWeb.OrganicThemeControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Themes

  setup do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "theme-#{suffix}@example.com",
        name: "Theme Owner #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Theme Workspace #{suffix}",
        slug: "theme-workspace-#{suffix}",
        tenant: "theme-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: "Organic Test Site",
        slug: "organic-test-site-#{suffix}",
        primary_domain: "organic-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    # Set up initial theme config
    config = %{
      "site_title" => "Organic Bloom",
      "site_tagline" => "Freshly Picked Content",
      "accent_color" => "#c4f82a",
      "nav_links" => [%{"label" => "Home", "href" => "/"}],
      "social_links" => [%{"platform" => "Instagram", "href" => "https://instagr.am/test"}]
    }

    Themes.upsert_theme_hosting(site.id, "organic", config)

    {:ok, site: site, workspace: workspace}
  end

  describe "GET /preview/:site_id" do
    test "renders the organic theme with site data and no demo article cards", %{
      conn: conn,
      site: site
    } do
      conn = get(conn, "/preview/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Organic Bloom"
      assert html =~ "Freshly Picked Content"
      assert html =~ "instagr.am/test"
      assert html =~ "No published articles yet"
      assert html =~ "/og/organic?"
      assert html =~ "kind=theme"
      assert html =~ "theme=organic"
      assert html =~ "slug=organic"
      assert html =~ "page=home"
      assert html =~ "theme-search-organic"
      assert html =~ "Search Organic articles"
      refute html =~ "Your first featured story will appear here"
      refute html =~ "Share your perspectives with the world"
      refute html =~ "Build your audience with consistent publishing"
    end

    test "renders cover images for published article cards", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Organic Card Article",
          slug: "organic-card-article",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description:
            "A published article that should render a Takumi OG card in the list view.",
          content_markdown:
            "# Organic Card Article\n\nA published article that should render a Takumi OG card in the list view."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/#{site.slug}") |> html_response(200)

      assert html =~ "/cover/#{article.slug}?"
      refute html =~ "/og/#{article.slug}?"
      assert html =~ "kind=cover"
      assert html =~ "page=article"
      assert html =~ "variant=card"
      assert html =~ "title=Organic+Card+Article"
      assert html =~ "site=Organic+Bloom"
    end

    test "reflects updated theme configuration", %{conn: conn, site: site} do
      initial_html = conn |> get("/preview/#{site.slug}") |> html_response(200)

      assert initial_html =~ "Organic Bloom"

      new_config = %{
        "site_title" => "Updated Title",
        "site_tagline" => "Updated Tagline"
      }

      Themes.upsert_theme_hosting(site.id, "organic", new_config)

      conn = get(conn, "/preview/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Updated Title"
      assert html =~ ~s(<meta property="og:description" content="Updated Tagline")
    end

    test "normalizes placeholder theme links into real preview targets", %{conn: conn, site: site} do
      Themes.upsert_theme_hosting(site.id, "organic", %{
        "site_title" => "Organic Bloom",
        "nav_links" => [%{"label" => "Lifestyle", "href" => "#"}],
        "footer_links" => [%{"label" => "Privacy", "href" => "#"}]
      })

      html = conn |> get("/preview/#{site.slug}") |> html_response(200)

      refute html =~ ~s(href="#")
      assert html =~ "/preview/#{site.slug}/tags/lifestyle"
      assert html =~ ~s(href="/privacy-policy")
    end

    test "article preview uses article-specific OG metadata and theme card", %{
      conn: conn,
      site: site
    } do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Search Visibility Roadmap",
          slug: "search-visibility-roadmap",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description: "A practical roadmap for compound AI search visibility.",
          content_markdown:
            "Search visibility compounds when your publishing system stays in motion."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/#{site.slug}/posts/#{article.slug}") |> html_response(200)

      assert html =~
               ~s(<meta property="og:title" content="Search Visibility Roadmap · Organic Bloom")

      assert html =~
               ~s(<meta property="og:description" content="A practical roadmap for compound AI search visibility.")

      assert html =~ "/og/organic?"
      assert html =~ "kind=theme"
      assert html =~ "theme=organic"
      assert html =~ "slug=organic"
      assert html =~ "page=article"
      assert html =~ "title=Search+Visibility+Roadmap"
      assert html =~ "site=Organic+Bloom"
    end
  end

  describe "caching" do
    test "returns aggressive cache headers", %{conn: conn, site: site} do
      conn = get(conn, "/preview/#{site.slug}")

      assert get_resp_header(conn, "cache-control") |> List.first() =~ "public, max-age=300"
      assert get_resp_header(conn, "cdn-cache-control") |> List.first() =~ "s-maxage=86400"
      assert get_resp_header(conn, "surrogate-key") |> List.first() =~ "theme-preview"
      assert get_resp_header(conn, "x-autopublish-cache-scope") |> List.first() =~ site.id
    end
  end
end
