defmodule AutopublishAiWeb.BruteThemeControllerTest do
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
        email: "brute-theme-#{suffix}@example.com",
        name: "Brute Theme #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Brute Theme Workspace #{suffix}",
        slug: "brute-theme-workspace-#{suffix}",
        tenant: "brute-theme-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: "Brute Test Site",
        slug: "brute-test-site-#{suffix}",
        primary_domain: "brute-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    config = %{
      "site_title" => "Brute Bulletin",
      "site_tagline" => "Punchy publishing for bold editorial teams",
      "hero_title" => "Big blocks. Loud headlines. Fast reading.",
      "nav_links" => [%{"label" => "Editorial", "href" => "#"}],
      "social_links" => [%{"platform" => "X", "href" => "https://x.com/brutebulletin"}]
    }

    Themes.upsert_theme_hosting(site.id, "brute", config)

    {:ok, site: site}
  end

  describe "GET /preview/brute/:site_id" do
    test "renders the brute theme without demo article rows", %{conn: conn, site: site} do
      conn = get(conn, "/preview/brute/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Brute Bulletin"
      assert html =~ "Meet the Authors"
      assert html =~ "No published articles yet"
      assert html =~ "/og/brute?"
      assert html =~ "kind=theme"
      assert html =~ "theme=brute"
      assert html =~ "slug=brute"
      assert html =~ "page=home"
      assert html =~ "theme-search-brute"
      assert html =~ "Search Brute articles"
    end

    test "renders cover images for published brute cards", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Brute Card Article",
          slug: "brute-card-article",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description:
            "A published article that should render a Takumi OG card in the brute grid.",
          content_markdown:
            "# Brute Card Article\n\nA published article that should render a Takumi OG card in the brute grid."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/brute/#{site.slug}") |> html_response(200)

      assert html =~ "/cover/#{article.slug}?"
      refute html =~ "/og/#{article.slug}?"
      assert html =~ "kind=cover"
      assert html =~ "page=article"
      assert html =~ "variant=card"
      assert html =~ "title=Brute+Card+Article"
      assert html =~ "site=Brute+Bulletin"
    end

    test "tag page renders the matching articles", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Brute SEO Story",
          slug: "brute-seo-story",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description: "Brute theme tag coverage.",
          content_markdown: "Tag coverage for brute."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/brute/#{site.slug}/tags/seo") |> html_response(200)

      assert html =~ "Seo"
      assert html =~ article.title
    end
  end

  describe "caching" do
    test "returns aggressive cache headers", %{conn: conn, site: site} do
      conn = get(conn, "/preview/brute/#{site.slug}")

      assert get_resp_header(conn, "cache-control") |> List.first() =~ "public, max-age=300"
      assert get_resp_header(conn, "cdn-cache-control") |> List.first() =~ "s-maxage=86400"
      assert get_resp_header(conn, "surrogate-key") |> List.first() =~ "theme-preview"
      assert get_resp_header(conn, "x-autopublish-cache-scope") |> List.first() =~ site.id
    end
  end
end
