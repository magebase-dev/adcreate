defmodule AutopublishAiWeb.Dashboard.Pages.OverviewPageTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.OverviewPage

  test "renders the empty overview state when no site is selected" do
    html =
      render_component(&OverviewPage.page_overview/1, %{
        site_id: nil,
        analytics_summary: nil,
        overview_counts: %{
          published_articles: 4,
          connected_sites: 2,
          saved_keywords: 11,
          connected_search_properties: 3
        },
        socket: nil
      })

    assert html =~ "Nothing is published yet"
    assert html =~ "Published Articles"
    assert html =~ "Connected Search Properties"
    assert html =~ "Sites currently in this workspace"
    assert html =~ "Find keywords"
    assert html =~ "Add your first site"
  end

  test "renders real analytics and a positive traffic delta from the snapshot series" do
    html =
      render_component(&OverviewPage.page_overview/1, %{
        site_id: "site-123",
        analytics_summary: %{
          kpis: %{clicks: 120, impressions: 910, ctr: 0.132, average_position: 7.4},
          series: [%{clicks: 20}, %{clicks: 80}],
          top_pages: %{"items" => [%{"url" => "https://example.com/pricing", "clicks" => 22}]},
          top_queries: %{"items" => [%{"query" => "content automation", "clicks" => 18}]}
        },
        socket: nil
      })

    assert html =~ "Search traffic is rising"
    assert html =~ "Search Console Clicks"
    assert html =~ "Showing Search Console clicks for the last 3 months"
    assert html =~ "120"
    assert html =~ "+300.0%"
    assert html =~ "Top pages"
    assert html =~ "https://example.com/pricing"
    assert html =~ "Top queries"
    assert html =~ "content automation"
  end

  test "renders a neutral delta when the first snapshot has no clicks" do
    html =
      render_component(&OverviewPage.page_overview/1, %{
        site_id: "site-123",
        analytics_summary: %{
          kpis: %{clicks: 5, impressions: 50, ctr: 0.1, average_position: 8.0},
          series: [%{clicks: 0}, %{clicks: 10}],
          top_pages: %{"items" => []},
          top_queries: %{"items" => []}
        },
        socket: nil
      })

    assert html =~ "New"
    assert html =~ "No pages yet."
    assert html =~ "No queries yet."
  end
end
