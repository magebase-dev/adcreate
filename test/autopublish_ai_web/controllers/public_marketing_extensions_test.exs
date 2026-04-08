defmodule AutopublishAiWeb.PublicMarketingExtensionsTest do
  use AutopublishAiWeb.ConnCase, async: true

  @redesigned_marketing_routes [
    {"/pricing", "pricing", "Price per site. Profit per client."},
    {"/product-tour", "product_tour", "See the system from research to publish."},
    {"/ai-writer", "ai_writer", "Drafts, angles, and outlines in one pass."},
    {"/auto-blogging", "auto_blogging", "Keep publishing without manual handoffs."},
    {"/youtube-to-blog-post", "youtube_to_blog_post", "Turn videos into SEO-ready articles."},
    {"/ai-search-visibility", "ai_search_visibility", "See when AI engines cite your work."},
    {"/google-search-console", "google_search_console", "Turn search data into content action."},
    {"/wordpress", "wordpress", "Publish directly to WordPress with guardrails."},
    {"/shopify-ai-app", "shopify_ai_app", "Write for products, collections, and intent."},
    {"/blogs-hosting", "blogs_hosting", "One click managed blog hosting for every client site."},
    {"/themes", "themes",
     "Launch branded blogs with themes that are already wired for publishing."},
    {"/micro-tools", "micro_tools", "Small SEO tools that unblock the workflow."},
    {"/blog", "blog_index", "Guides, updates, and playbooks."},
    {"/chatgpt-vs-autopublishai", "comparison_chatgpt",
     "ChatGPT can draft. AutoPublish AI runs the system."}
  ]

  @marketing_routes [
    {"/blogs-hosting", "blogs_hosting", "One click managed blog hosting for every client site."},
    {"/themes", "themes",
     "Launch branded blogs with themes that are already wired for publishing."}
  ]

  test "marketing routes render with the redesigned shell", %{conn: conn} do
    Enum.each(@redesigned_marketing_routes, fn {path, page_key, expected_copy} ->
      html = conn |> get(path) |> html_response(200)

      assert html =~ ~s(data-section="public")
      assert html =~ ~s(data-page="#{page_key}")
      assert html =~ ~s(marketing-page--landing-redesign)
      assert html =~ ~s(marketing-main--landing-redesign)
      assert html =~ ~s(landing-section--hero)
      assert html =~ expected_copy
    end)
  end

  test "new marketing routes render their hero copy", %{conn: conn} do
    Enum.each(@marketing_routes, fn {path, page_key, expected_copy} ->
      html = conn |> get(path) |> html_response(200)

      assert html =~ ~s(data-section="public")
      assert html =~ ~s(data-page="#{page_key}")
      assert html =~ expected_copy
    end)
  end

  test "pricing route reflects the updated starter and scale prices", %{conn: conn} do
    html = conn |> get("/pricing") |> html_response(200)

    assert html =~ "$29"
    assert html =~ "$299"
    refute html =~ "$49"
    refute html =~ "$399"
  end

  test "blog routes link to real article pages", %{conn: conn} do
    index_html = conn |> get("/blog") |> html_response(200)

    assert index_html =~ ~s(href="/blog/the-content-engine-that-replaces-the-spreadsheet")
    assert index_html =~ ~s(href="/blog/what-ai-visibility-means-for-content-teams")
    assert index_html =~ ~s(href="/blog/from-youtube-transcript-to-publish-ready-article")
    assert index_html =~ ~s(href="/blog/how-to-keep-quality-high-while-publishing-more")

    post_html =
      conn |> get("/blog/the-content-engine-that-replaces-the-spreadsheet") |> html_response(200)

    assert post_html =~ ~s(href="/blog/what-ai-visibility-means-for-content-teams")
    assert post_html =~ ~s(href="/blog/from-youtube-transcript-to-publish-ready-article")
    assert post_html =~ ~s(href="/blog/how-to-keep-quality-high-while-publishing-more")
  end

  test "marketing navigation exposes blogs hosting and themes pages", %{conn: conn} do
    html = conn |> get("/") |> html_response(200)

    assert html =~ ~s(href="/blogs-hosting")
    assert html =~ ~s(href="/themes")
    assert html =~ "Blogs + Hosting"
    assert html =~ "Themes"
  end

  test "marketing header sign up cta points to the register auth mode", %{conn: conn} do
    html = conn |> get("/") |> html_response(200)

    assert html =~ ~s(salad-button--cta-pill)
    assert html =~ ~s(href="/auth?mode=register")
  end

  test "themes page lists the managed theme catalog with demo previews", %{conn: conn} do
    html = conn |> get("/themes") |> html_response(200)

    assert html =~ "Organic"
    assert html =~ "Highway"
    assert html =~ "Brute"
    assert html =~ "Transact"
    assert html =~ "View demo"
    assert html =~ ~s(href="/preview/organic-demo")
    assert html =~ ~s(href="/preview/highway/highway-demo")
    assert html =~ ~s(href="/preview/brute/brute-demo")
    assert html =~ ~s(href="/preview/transact/transact-demo")
    assert html =~ "Built for managed hosting"
  end
end
