defmodule AutopublishAiWeb.DashboardHelpTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.DashboardHelp
  alias AutopublishAiWeb.DashboardComponents

  @page_paths [
    overview: "/en/docs/dashboard/overview",
    sites: "/en/docs/dashboard/sites",
    new_site: "/en/docs/dashboard/add-site",
    site_detail: "/en/docs/dashboard/site-settings",
    keyword_research: "/en/docs/dashboard/keyword-research",
    site_keyword_research: "/en/docs/dashboard/keyword-research",
    articles: "/en/docs/dashboard/articles",
    site_articles: "/en/docs/dashboard/articles",
    new_article: "/en/docs/dashboard/new-article",
    site_new_article: "/en/docs/dashboard/new-article",
    article_detail: "/en/docs/dashboard/article-editor",
    site_article_detail: "/en/docs/dashboard/article-editor",
    youtube_to_blog: "/en/docs/dashboard/youtube-to-blog",
    site_youtube_to_blog: "/en/docs/dashboard/youtube-to-blog",
    auto_blogging: "/en/docs/dashboard/auto-blogging",
    site_auto_blogging: "/en/docs/dashboard/auto-blogging",
    ai_visibility: "/en/docs/dashboard/ai-visibility",
    site_ai_visibility: "/en/docs/dashboard/ai-visibility",
    analytics: "/en/docs/dashboard/analytics",
    site_analytics: "/en/docs/dashboard/analytics",
    brand_analysis: "/en/docs/dashboard/brand-analysis",
    site_brand_analysis: "/en/docs/dashboard/brand-analysis",
    site_inspector: "/en/docs/dashboard/site-inspector",
    site_site_inspector: "/en/docs/dashboard/site-inspector",
    micro_tools: "/en/docs/dashboard/micro-tools",
    site_micro_tools: "/en/docs/dashboard/micro-tools",
    micro_tool_detail: "/en/docs/dashboard/micro-tools",
    site_micro_tool_detail: "/en/docs/dashboard/micro-tools",
    integrations: "/en/docs/dashboard/integrations",
    site_integrations: "/en/docs/dashboard/integrations",
    integration_detail: "/en/docs/dashboard/integrations",
    site_integration_detail: "/en/docs/dashboard/integrations",
    bulk_generate: "/en/docs/dashboard/bulk-generate",
    site_bulk_generate: "/en/docs/dashboard/bulk-generate",
    site_domains: "/en/docs/dashboard/domains",
    billing: "/en/docs/dashboard/billing",
    team: "/en/docs/dashboard/team",
    settings: "/en/docs/dashboard/settings"
  ]

  test "maps every dashboard page to a knowledge-center path" do
    Enum.each(@page_paths, fn {page, expected_path} ->
      assert DashboardHelp.article_path(page) == expected_path
      assert DashboardHelp.article_url(page) == "https://help.autopublishai.com#{expected_path}"
    end)
  end

  test "learn bar renders the knowledge-center call to action" do
    html =
      render_component(&DashboardComponents.db_page_learn_bar/1, %{
        help_url: DashboardHelp.article_url(:overview)
      })

    assert html =~ "Learn how to use this page"
    assert html =~ ~s(href="https://help.autopublishai.com/en/docs/dashboard/overview")
    assert html =~ "Open guide"
  end

  test "state cards and empty states render emoji icons" do
    state_card_html =
      render_component(&DashboardComponents.db_state_card/1, %{
        eyebrow: "Members",
        icon: "👥",
        title: "No workspace members yet",
        body: "Invite collaborators to populate this roster."
      })

    empty_state_html =
      render_component(&DashboardComponents.db_empty_state/1, %{
        icon: "📝",
        title: "No articles yet",
        body: "Create your first article from a keyword, topic, or brief."
      })

    assert state_card_html =~ "👥"
    assert state_card_html =~ "No workspace members yet"
    assert empty_state_html =~ "📝"
    assert empty_state_html =~ "No articles yet"
  end

  test "table pagination renders disabled controls when no click event is provided" do
    html =
      render_component(&DashboardComponents.db_table_pagination/1, %{
        current_page: 1,
        previous_page: nil,
        next_page: nil
      })

    assert html =~ ~s(class="pagination_previous")
    assert html =~ ~s(class="pagination_link pagination_link--active")
    assert html =~ ~s(class="pagination_next")
    assert html =~ ~s(disabled)
    refute html =~ "phx-click="
  end
end
