defmodule AutopublishAiWeb.GroovyThemeControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo
  alias AutopublishAi.Themes

  setup do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "groovy-theme-#{suffix}@example.com",
        name: "Groovy Theme #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Groovy Theme Workspace #{suffix}",
        slug: "groovy-theme-workspace-#{suffix}",
        tenant: "groovy-theme-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: "Groovy Test Site",
        slug: "groovy-test-site-#{suffix}",
        primary_domain: "groovy-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    config = %{
      "site_title" => "Groovy Press",
      "site_tagline" => "Colourful independent publishing",
      "nav_links" => [%{"label" => "Home", "href" => "/"}],
      "social_links" => [%{"platform" => "X", "href" => "https://x.com/groovypress"}]
    }

    Themes.upsert_theme_hosting(site.id, "groovy", config)

    {:ok, site: site}
  end

  describe "GET /preview/groovy/:site_id" do
    test "renders the groovy theme without demo article rows", %{conn: conn, site: site} do
      conn = get(conn, "/preview/groovy/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Groovy Press"
      assert html =~ "No published articles yet"
      assert html =~ "/og/groovy?"
      assert html =~ "kind=theme"
      assert html =~ "theme=groovy"
      assert html =~ "slug=groovy"
      assert html =~ "page=home"
      assert html =~ "theme-search-groovy"
      assert html =~ "Search Groovy articles"
      refute html =~ "Your first article will appear here"
      refute html =~ "AutoPublish AI keeps your pipeline moving"
      refute html =~ "Every post builds your search visibility"
    end

    test "renders cover images for published groovy card rows", %{
      conn: conn,
      site: site
    } do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Groovy Card Article",
          slug: "groovy-card-article",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description:
            "A published article that should render a Takumi OG card in the groovy grid.",
          content_markdown:
            "# Groovy Card Article\n\nA published article that should render a Takumi OG card in the groovy grid."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/groovy/#{site.slug}") |> html_response(200)

      assert html =~ "/cover/#{article.slug}?"
      refute html =~ "/og/#{article.slug}?"
      assert html =~ "kind=cover"
      assert html =~ "page=article"
      assert html =~ "variant=card"
      assert html =~ "title=Groovy+Card+Article"
      assert html =~ "site=Groovy+Press"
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
          title: "Content That Ranks",
          slug: "content-that-ranks",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description: "A practical guide to ranking content in 2026.",
          content_markdown: "Content compounds when you ship it consistently."
        })
        |> Repo.insert!()

      html =
        conn
        |> get("/preview/groovy/#{site.slug}/posts/#{article.slug}")
        |> html_response(200)

      assert html =~ ~s(<meta property="og:title" content="Content That Ranks · Groovy Press")

      assert html =~
               ~s(<meta property="og:description" content="A practical guide to ranking content in 2026.")

      assert html =~ "/og/groovy?"
      assert html =~ "kind=theme"
      assert html =~ "theme=groovy"
      assert html =~ "slug=groovy"
      assert html =~ "page=article"
      assert html =~ "title=Content+That+Ranks"
      assert html =~ "site=Groovy+Press"
    end

    test "tag page renders tag heading and empty state when no articles", %{
      conn: conn,
      site: site
    } do
      html =
        conn
        |> get("/preview/groovy/#{site.slug}/tags/seo")
        |> html_response(200)

      assert html =~ "Seo"
      assert html =~ "No articles tagged"
    end

    test "tag page lists published articles for the matching tag", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Tag Test Article",
          slug: "tag-test-article",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description: "An article for tag page testing.",
          content_markdown: "Tag test content."
        })
        |> Repo.insert!()

      html =
        conn
        |> get("/preview/groovy/#{site.slug}/tags/seo")
        |> html_response(200)

      assert html =~ article.title
      assert html =~ article.slug
    end

    test "reflects updated theme configuration", %{conn: conn, site: site} do
      initial_html = conn |> get("/preview/groovy/#{site.slug}") |> html_response(200)
      assert initial_html =~ "Groovy Press"

      Themes.upsert_theme_hosting(site.id, "groovy", %{
        "site_title" => "Updated Groovy",
        "site_tagline" => "Updated tagline"
      })

      conn = get(conn, "/preview/groovy/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Updated Groovy"
      assert html =~ ~s(<meta property="og:description" content="Updated tagline")
    end
  end

  describe "caching" do
    test "returns aggressive cache headers", %{conn: conn, site: site} do
      conn = get(conn, "/preview/groovy/#{site.slug}")

      assert get_resp_header(conn, "cache-control") |> List.first() =~ "public, max-age=300"
      assert get_resp_header(conn, "cdn-cache-control") |> List.first() =~ "s-maxage=86400"
      assert get_resp_header(conn, "surrogate-key") |> List.first() =~ "theme-preview"
      assert get_resp_header(conn, "x-autopublish-cache-scope") |> List.first() =~ site.id
    end
  end
end
