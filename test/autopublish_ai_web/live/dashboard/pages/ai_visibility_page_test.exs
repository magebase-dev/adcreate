defmodule AutopublishAiWeb.Dashboard.Pages.AiVisibilityPageTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.AiVisibilityPage

  test "renders live scan data and platform evidence when a verified result exists" do
    latest_scan_at =
      DateTime.utc_now()
      |> DateTime.truncate(:second)

    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: "site-123",
        visibility_result: %{
          latest_scan_at: latest_scan_at,
          latest_score: 72.5,
          platform_breakdown: [
            %{platform: "chatgpt", citations: 2},
            %{"platform" => "gemini", "citations" => 1}
          ],
          citations: [
            %{platform: "chatgpt", rank: 1, mentioned_domain: "example.com"},
            %{platform: "gemini", rank: 2, mentioned_domain: "example.com"}
          ],
          opportunities: %{
            "recommendations" => ["Expand supporting content", "Improve FAQ snippets"]
          }
        }
      })

    assert html =~ "Refresh Scan"
    assert html =~ "72.5/100"
    assert html =~ Date.to_string(DateTime.to_date(latest_scan_at))
    assert html =~ "Chatgpt"
    assert html =~ "Gemini"
    assert html =~ "2 citations"
    assert html =~ "Expand supporting content"
    assert html =~ "Improve FAQ snippets"
    assert html =~ "db-page ai-visibility-page"
    assert html =~ "ai-visibility-page__intro"
    assert html =~ "ai-visibility-page__hero-grid"
    assert html =~ "ai-visibility-page__citation-card"
  end

  test "renders the no-data state and hidden legacy notice when synthetic rows were ignored" do
    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: "site-123",
        visibility_result: %{
          ignored_scan_count: 2
        }
      })

    assert html =~ "Refresh Scan"
    assert html =~ "No AI visibility scans have been recorded"

    assert html =~
             "Legacy or synthetic visibility entries are hidden until a verified scan provider is configured."
  end

  test "renders the default empty-state guidance when no scans exist yet" do
    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: "site-123",
        visibility_result: %{}
      })

    assert html =~ "No AI visibility scans have been recorded"
    assert html =~ "Run a scan on a site to populate real citation, platform, and date data here."
  end

  test "hides manual scan actions when no site is selected" do
    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: nil,
        visibility_result: nil
      })

    refute html =~ "Refresh Scan"
    refute html =~ "Upgrade to Scale"
  end

  test "renders string-key scan results and unknown platforms" do
    latest_scan_at = DateTime.utc_now() |> DateTime.truncate(:second)

    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: "site-123",
        visibility_result: %{
          "latest_scan_at" => latest_scan_at,
          "latest_score" => 12,
          "platform_breakdown" => [%{"platform" => "custom", "citations" => 0}],
          "citations" => [%{platform: "custom", rank: 3, mentioned_domain: "example.com"}],
          "opportunities" => %{"recommendations" => ["Check entity coverage"]}
        }
      })

    assert html =~ "12/100"
    assert html =~ "Custom"
    assert html =~ "0 citations"
    assert html =~ "Check entity coverage"
    assert html =~ "Custom rank 3 cited example.com"
  end

  test "renders combined scan runs and query fallbacks from opportunities" do
    latest_scan_at = DateTime.utc_now() |> DateTime.truncate(:second)

    html =
      render_component(&AiVisibilityPage.page_ai_visibility/1, %{
        site_id: "site-123",
        visibility_result: %{
          latest_scan_at: latest_scan_at,
          latest_score: 88,
          share_of_voice: 0.44,
          scan_runs: [
            %{
              "label" => "Latest run",
              "model" => "openai/gpt-5.4-mini",
              "platform" => "chatgpt",
              "search_enabled" => true,
              "search_mode" => "tools",
              "latest_score" => 88,
              "share_of_voice" => 0.44,
              "citations" => [
                %{"platform" => "chatgpt", "rank" => 1, "mentioned_domain" => "example.com"}
              ]
            },
            %{
              label: "Perplexity Sonar Pro Search",
              model: "perplexity/sonar-pro-search",
              platform: "perplexity",
              search_enabled: false,
              search_mode: "web_search_options",
              latest_score: 76.5,
              share_of_voice: 0.31,
              citations: [
                %{"platform" => "perplexity", "rank" => 2, "mentioned_domain" => "example_com"}
              ]
            }
          ],
          platform_breakdown: [
            %{"platform" => "chatgpt", "citations" => 1},
            %{"platform" => "perplexity", "citations" => 2}
          ],
          citations: [
            %{"platform" => "chatgpt", "rank" => 1, "mentioned_domain" => "example.com"},
            %{"platform" => "perplexity", "rank" => 2, "mentioned_domain" => "example_com"}
          ],
          opportunities: %{
            "scan_query" => "  AI model API  ",
            "recommendations" => ["Refresh docs", "Expand docs"]
          }
        }
      })

    assert html =~ "Combined runs"
    assert html =~ "2 runs"
    assert html =~ "AI model API"
    assert html =~ "Refresh docs"
    assert html =~ "Expand docs"
    assert html =~ "Latest run"
    assert html =~ "Perplexity Sonar Pro Search"
    assert html =~ "Search tools"
    assert html =~ "Web search"
  end
end
