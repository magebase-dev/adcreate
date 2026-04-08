defmodule AutopublishAiWeb.HighwayThemeControllerTest do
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
        email: "highway-theme-#{suffix}@example.com",
        name: "Highway Theme #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Highway Theme Workspace #{suffix}",
        slug: "highway-theme-workspace-#{suffix}",
        tenant: "highway-theme-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: "Highway Test Site",
        slug: "highway-test-site-#{suffix}",
        primary_domain: "highway-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    config = %{
      "site_title" => "Highway Dispatch",
      "site_tagline" => "Fast-moving editorial coverage",
      "nav_links" => [%{"label" => "Home", "href" => "/"}],
      "social_links" => [%{"platform" => "X", "href" => "https://x.com/test"}]
    }

    Themes.upsert_theme_hosting(site.id, "highway", config)

    {:ok, site: site}
  end

  test "renders the highway theme without demo article rows", %{conn: conn, site: site} do
    conn = get(conn, "/preview/highway/#{site.slug}")
    html = html_response(conn, 200)

    assert html =~ "Highway Dispatch"
    assert html =~ "No published articles yet"
    assert html =~ "/og/highway?"
    assert html =~ "kind=theme"
    assert html =~ "theme=highway"
    assert html =~ "slug=highway"
    assert html =~ "page=home"
    assert html =~ "theme-search-highway"
    assert html =~ "Search Highway articles"
    refute html =~ "Your first article will appear here"
    refute html =~ "AutoPublish AI keeps your pipeline moving"
    refute html =~ "Every post builds your search visibility"
  end

  test "renders cover images for published highway rows", %{conn: conn, site: site} do
    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: site.tenant,
        title: "Highway Card Article",
        slug: "highway-card-article",
        language: "en",
        status: "published",
        source_type: "manual",
        meta_description:
          "A published article that should render a Takumi OG card in the highway feed.",
        content_markdown:
          "# Highway Card Article\n\nA published article that should render a Takumi OG card in the highway feed."
      })
      |> Repo.insert!()

    html = conn |> get("/preview/highway/#{site.slug}") |> html_response(200)

    assert html =~ "/cover/#{article.slug}?"
    refute html =~ "/og/#{article.slug}?"
    assert html =~ "kind=cover"
    assert html =~ "page=article"
    assert html =~ "variant=row"
    assert html =~ "title=Highway+Card+Article"
    assert html =~ "site=Highway+Dispatch"
  end
end
