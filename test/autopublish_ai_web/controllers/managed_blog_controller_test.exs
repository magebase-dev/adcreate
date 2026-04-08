defmodule AutopublishAiWeb.ManagedBlogControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo
  alias AutopublishAi.Themes

  test "renders an organic managed blog article route with SEO metadata", %{conn: conn} do
    {site, article} = site_fixture("organic", "Organic Bloom", "organic")
    conn = %{conn | host: "#{site.slug}.example.com"}

    html = conn |> get("/posts/#{article.slug}") |> html_response(200)

    assert html =~ "Organic Bloom"
    assert html =~ article.title
    assert html =~ "/og/organic?"
    assert html =~ "kind=theme"
    assert html =~ "theme=organic"
    assert html =~ "page=article"
    assert html =~ "Search Organic articles"
  end

  test "renders a highway managed blog tag route", %{conn: conn} do
    {site, _article} = site_fixture("highway", "Highway Dispatch", "highway")
    conn = %{conn | host: "#{site.slug}.example.com"}

    html = conn |> get("/tags/seo") |> html_response(200)

    assert html =~ "Highway Dispatch"
    assert html =~ "Seo · Highway Dispatch"
    assert html =~ "/og/highway?"
    assert html =~ "kind=theme"
    assert html =~ "theme=highway"
    assert html =~ "page=tag"
    assert html =~ "Search Highway articles"
  end

  test "renders a brute managed blog article route", %{conn: conn} do
    {site, article} = site_fixture("brute", "Brute Bulletin", "brute")
    conn = %{conn | host: "#{site.slug}.example.com"}

    html = conn |> get("/posts/#{article.slug}") |> html_response(200)

    assert html =~ "Brute Bulletin"
    assert html =~ article.title
    assert html =~ "/og/brute?"
    assert html =~ "kind=theme"
    assert html =~ "theme=brute"
    assert html =~ "page=article"
    assert html =~ "Search Brute articles"
    assert html =~ "Meet the Authors"
  end

  test "renders a transact managed blog tag route", %{conn: conn} do
    {site, _article} = site_fixture("transact", "Synapse", "transact")
    conn = %{conn | host: "#{site.slug}.example.com"}

    html = conn |> get("/tags/seo") |> html_response(200)

    assert html =~ "Synapse"
    assert html =~ "Seo · Synapse"
    assert html =~ "/og/transact?"
    assert html =~ "kind=theme"
    assert html =~ "theme=transact"
    assert html =~ "page=tag"
    assert html =~ "Search Transact articles"
    assert html =~ "Popular Tags"
  end

  test "raises loudly when the host does not map to a managed site", %{conn: conn} do
    conn = %{conn | host: "broken-host"}

    assert_raise RuntimeError, ~r/site not found: broken-host/, fn ->
      get(conn, "/posts/missing")
    end
  end

  defp site_fixture(theme_slug, site_title, slug_prefix) do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "managed-blog-#{suffix}@example.com",
        name: "Managed Blog #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Managed Blog Workspace #{suffix}",
        slug: "managed-blog-workspace-#{suffix}",
        tenant: "managed-blog-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        name: site_title,
        slug: "#{slug_prefix}-site-#{suffix}",
        primary_domain: "#{slug_prefix}-#{suffix}.example.com",
        cms_type: "managed",
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    Themes.upsert_theme_hosting(site.id, theme_slug, %{
      "site_title" => site_title,
      "site_tagline" => "Managed blog coverage for #{site_title}",
      "nav_links" => [%{"label" => "Home", "href" => "/"}],
      "social_links" => [%{"platform" => "X", "href" => "https://x.com/test"}]
    })

    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: "#{site_title} Article",
        slug: "#{slug_prefix}-article",
        language: "en",
        status: "published",
        source_type: "manual",
        meta_description: "Published article for managed blog route coverage.",
        content_markdown:
          "# #{site_title} Article\n\nPublished article for managed blog route coverage."
      })
      |> Repo.insert!()

    {site, article}
  end
end
