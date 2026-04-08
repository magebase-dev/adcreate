defmodule AutopublishAiWeb.TransactThemeControllerTest do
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
        email: "transact-theme-#{suffix}@example.com",
        name: "Transact Theme #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Transact Theme Workspace #{suffix}",
        slug: "transact-theme-workspace-#{suffix}",
        tenant: "transact-theme-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: "Transact Test Site",
        slug: "transact-test-site-#{suffix}",
        primary_domain: "transact-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    config = %{
      "site_title" => "Synapse",
      "site_tagline" => "Sleek publishing for tech, science, and culture",
      "hero_title" => "Welcome to Synapse!",
      "nav_links" => [%{"label" => "Science", "href" => "#"}],
      "social_links" => [%{"platform" => "X", "href" => "https://x.com/synapse"}]
    }

    Themes.upsert_theme_hosting(site.id, "transact", config)

    {:ok, site: site}
  end

  describe "GET /preview/transact/:site_id" do
    test "renders the transact theme without demo article rows", %{conn: conn, site: site} do
      conn = get(conn, "/preview/transact/#{site.slug}")
      html = html_response(conn, 200)

      assert html =~ "Synapse"
      assert html =~ "Welcome to Synapse!"
      assert html =~ "Featured Posts"
      assert html =~ "Popular Tags"
      assert html =~ "No published articles yet"
      assert html =~ "/og/transact?"
      assert html =~ "kind=theme"
      assert html =~ "theme=transact"
      assert html =~ "slug=transact"
      assert html =~ "page=home"
      assert html =~ "theme-search-transact"
      assert html =~ "Search Transact articles"
    end

    test "renders cover images for published transact cards", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Transact Card Article",
          slug: "transact-card-article",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description:
            "A published article that should render a Takumi OG card in the transact grid.",
          content_markdown:
            "# Transact Card Article\n\nA published article that should render a Takumi OG card in the transact grid."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/transact/#{site.slug}") |> html_response(200)

      assert html =~ "/cover/#{article.slug}?"
      refute html =~ "/og/#{article.slug}?"
      assert html =~ "kind=cover"
      assert html =~ "page=article"
      assert html =~ "variant=card"
      assert html =~ "title=Transact+Card+Article"
      assert html =~ "site=Synapse"
    end

    test "tag page renders the matching articles", %{conn: conn, site: site} do
      article =
        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          title: "Transact SEO Story",
          slug: "transact-seo-story",
          language: "en",
          status: "published",
          source_type: "manual",
          meta_description: "Transact theme tag coverage.",
          content_markdown: "Tag coverage for transact."
        })
        |> Repo.insert!()

      html = conn |> get("/preview/transact/#{site.slug}/tags/seo") |> html_response(200)

      assert html =~ "Seo"
      assert html =~ article.title
    end
  end

  describe "caching" do
    test "returns aggressive cache headers", %{conn: conn, site: site} do
      conn = get(conn, "/preview/transact/#{site.slug}")

      assert get_resp_header(conn, "cache-control") |> List.first() =~ "public, max-age=300"
      assert get_resp_header(conn, "cdn-cache-control") |> List.first() =~ "s-maxage=86400"
      assert get_resp_header(conn, "surrogate-key") |> List.first() =~ "theme-preview"
      assert get_resp_header(conn, "x-autopublish-cache-scope") |> List.first() =~ site.id
    end
  end
end
