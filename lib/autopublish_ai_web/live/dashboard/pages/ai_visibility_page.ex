defmodule AutopublishAiWeb.Dashboard.Pages.AiVisibilityPage do
  @moduledoc "Dashboard AI visibility page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  @show_manual_scan_actions Application.compile_env(
                              :autopublish_ai,
                              :show_manual_scan_actions,
                              true
                            )

  attr :site_id, :string, default: nil
  attr :visibility_result, :any, default: nil

  @spec page_ai_visibility(map()) :: Phoenix.LiveView.Rendered.t()
  def page_ai_visibility(assigns) do
    assigns =
      assigns
      |> assign(:show_manual_scan_actions, @show_manual_scan_actions)
      |> assign(:manual_visibility_scan_available, @show_manual_scan_actions)
      |> assign(:scan_query, visibility_scan_query(assigns.visibility_result))
      |> assign(:scan_mode, visibility_scan_mode(assigns.visibility_result))
      |> assign(:scan_mode_label, visibility_scan_mode_label(assigns.visibility_result))
      |> assign(:scan_run_count, visibility_scan_run_count(assigns.visibility_result))
      |> assign(:scan_runs, visibility_scan_runs(assigns.visibility_result))

    ~H"""
    <div class="db-page ai-visibility-page">
      <.db_page_header title="AI Visibility">
        <:actions :if={not is_nil(@site_id) and @manual_visibility_scan_available}>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:ai_visibility)} />
          <.salad_button variant="secondary" type="button" phx-click="run_visibility_scan" phx-disable-with="Scanning...">Refresh Scan</.salad_button>
        </:actions>
      </.db_page_header>

      <div class="ai-visibility-page__intro">
        <div :if={@site_id} class="db-info-banner db-info-banner--violet ai-visibility-page__banner">
          <span class="db-info-banner__text">Visibility checks run weekly. Scale gets daily updates.</span>
          <.link class="db-info-banner__link" navigate={dashboard_path(@site_id, :billing)}>Upgrade to Scale →</.link>
        </div>

        <p class="db-page-subtitle ai-visibility-page__subtitle">See where your site appears in AI search results.</p>
      </div>

      <%= if visibility_scan_available?(@visibility_result) do %>
        <% latest_scan_date = visibility_scan_date(@visibility_result) %>
        <% latest_score = visibility_latest_score(@visibility_result) %>
        <% latest_share_of_voice = visibility_share_of_voice(@visibility_result) %>
        <% citations = visibility_citations(@visibility_result) %>
        <% platform_rows = visibility_platform_rows(@visibility_result) %>
        <% recommendations = visibility_recommendations(@visibility_result) %>
        <% top_platform_rows = Enum.take(platform_rows, 3) %>
        <% top_citations = Enum.take(citations, 3) %>

        <div class="db-kpi-row">
              <.db_kpi_card label="Visibility score" value={"#{format_visibility_score(latest_score)}/100"} note={"Scanned on #{latest_scan_date}"} />
              <.db_kpi_card label="Platforms" value={Integer.to_string(length(top_platform_rows))} note="Top cited platforms" />
          <.db_kpi_card label="Citations" value={Integer.to_string(length(citations))} note="Real citations from the latest scan" />
          <.db_kpi_card label="Scan mode" value={@scan_mode_label} note={"Query: #{@scan_query}"} />
        </div>

        <div class="db-card-grid ai-visibility-page__hero-grid">
          <div class="db-card ai-visibility-page__card ai-visibility-page__hero-card">
            <div class="db-card__header">
              <div>
                <p class="db-label">Scan focus</p>
                <h2 class="db-card__title">AI visibility</h2>
              </div>
              <div class="ai-visibility-page__score-ring" style={"--score: #{latest_score};"}>
                <strong><%= format_visibility_score(latest_score) %></strong>
                <span>score</span>
              </div>
            </div>

            <div class="ai-visibility-page__meta-row">
              <span class="db-status-pill db-status-pill--neutral"><%= @scan_mode_label %></span>
              <span class="db-status-pill db-status-pill--success">Live</span>
              <span class="db-status-pill db-status-pill--neutral"><%= latest_scan_date %></span>
            </div>

            <p class="db-muted ai-visibility-page__scan-summary">
              The latest scan checked <strong><%= @scan_query %></strong> and scored <strong><%= format_visibility_score(latest_score) %>/100</strong> across <strong><%= @scan_run_count %></strong> runs.
            </p>

            <div class="ai-visibility-page__summary-stats">
              <div>
                <p class="db-label">Share of voice</p>
                <strong><%= visibility_share_of_voice_label(latest_share_of_voice) %></strong>
              </div>
              <div>
                <p class="db-label">Scan query</p>
                <strong><%= @scan_query %></strong>
              </div>
            </div>
          </div>

          <div class="db-card ai-visibility-page__card">
            <div class="db-card__header">
              <div>
                <p class="db-label">Top platforms</p>
                <h2 class="db-card__title">Top cited platforms</h2>
              </div>
              <span class="db-status-pill db-status-pill--neutral">Top 3</span>
            </div>

            <div class="db-bar-list ai-visibility-page__platform-list">
              <%= for platform <- top_platform_rows do %>
                <div class="db-bar-list__row">
                  <div class="db-bar-list__label">
                    <strong><%= platform.platform %></strong>
                    <span><%= platform.citations %> citations</span>
                  </div>
                  <div class="db-bar-list__track">
                    <div class="db-bar-list__fill ai-visibility-page__platform-fill" style={"--bar-width: #{platform.width}%; --bar-color: #{platform.color};"}></div>
                  </div>
                </div>
              <% end %>
            </div>
          </div>
        </div>

        <div class="db-card ai-visibility-page__card ai-visibility-page__model-card">
          <div class="db-card__header">
            <div>
              <p class="db-label">Model passes</p>
              <h2 class="db-card__title">Recent scans</h2>
            </div>
            <span class="db-status-pill db-status-pill--neutral"><%= @scan_run_count %> runs</span>
          </div>

          <div class="ai-visibility-page__model-grid">
            <div :for={run <- @scan_runs} class="ai-visibility-page__model-item">
              <div class="ai-visibility-page__model-head">
                <div>
                  <strong class="ai-visibility-page__model-label"><%= visibility_scan_run_label(run) %></strong>
                  <p class="ai-visibility-page__model-subtitle"><%= visibility_scan_run_model(run) %></p>
                </div>
                <span class={visibility_scan_run_badge_class(run)}><%= visibility_scan_run_search_mode_label(run) %></span>
              </div>

              <div class="ai-visibility-page__model-meter">
                <div class="ai-visibility-page__model-track">
                  <div class="ai-visibility-page__model-fill" style={"--model-width: #{visibility_scan_run_width(run)}%;"}></div>
                </div>
                <div class="ai-visibility-page__model-stats">
                  <span><%= format_visibility_score(visibility_scan_run_score(run)) %>/100</span>
                  <span><%= visibility_scan_run_citations_count(run) %> citations</span>
                </div>
              </div>
            </div>
          </div>
        </div>

        <div class="db-card-grid ai-visibility-page__evidence-grid">
          <div class="db-card ai-visibility-page__card">
            <div class="db-card__header">
              <div>
                <p class="db-label">Latest scan</p>
                <h2 class="db-card__title">Latest scan and tips</h2>
              </div>
            </div>

            <div class="ai-visibility-page__scan-body">
              <div class="ai-visibility-page__scan-metric-row">
                <div>
                  <p class="db-label">Captured on</p>
                  <strong><%= latest_scan_date %></strong>
                </div>
                <div>
                  <p class="db-label">Mode</p>
                  <strong><%= @scan_mode_label %></strong>
                </div>
                <div>
                  <p class="db-label">Query</p>
                  <strong><%= @scan_query %></strong>
                </div>
              </div>

              <div>
                <p class="db-label">Recommendations</p>
                <ul class="db-list ai-visibility-page__scan-list">
                  <%= for recommendation <- recommendations do %>
                    <li><%= recommendation %></li>
                  <% end %>
                </ul>
              </div>
            </div>
          </div>

          <div class="db-card ai-visibility-page__card">
            <div class="db-card__header">
              <div>
                <p class="db-label">Top citations</p>
                <h2 class="db-card__title">Where your site appeared</h2>
              </div>
            </div>

            <div class="ai-visibility-page__citation-grid">
              <div :for={citation <- top_citations} class="ai-visibility-page__citation-card">
                <% platform_name = Map.get(citation, :platform) || Map.get(citation, "platform") || "unknown" %>
                <% citation_rank = Map.get(citation, :rank) || Map.get(citation, "rank") || 0 %>
                <% citation_domain = Map.get(citation, :mentioned_domain) || Map.get(citation, "mentioned_domain") || "unknown" %>
                <% citation_query = Map.get(citation, :query) || Map.get(citation, "query") || @scan_query %>
                <% citation_url = Map.get(citation, :cited_url) || Map.get(citation, "cited_url") %>

                <div class="ai-visibility-page__citation-head">
                  <span class="db-status-pill db-status-pill--neutral"><%= visibility_platform_label(platform_name) %></span>
                  <span class="ai-visibility-page__citation-rank">Rank <%= citation_rank %></span>
                </div>

                <strong class="ai-visibility-page__citation-domain"><%= citation_domain %></strong>
                <p class="ai-visibility-page__citation-query"><%= citation_query %></p>
                <p class="ai-visibility-page__citation-summary"><%= visibility_platform_label(platform_name) %> rank <%= citation_rank %> cited <%= citation_domain %></p>
                <a :if={is_binary(citation_url) and citation_url != ""} class="ai-visibility-page__citation-url" href={citation_url} target="_blank" rel="noreferrer">Open citation</a>
              </div>
              <%= if top_citations == [] do %>
                <p class="db-muted ai-visibility-page__empty-inline">No citations yet.</p>
              <% end %>
            </div>
          </div>
        </div>
      <% else %>
        <.db_state_card
          class="db-card ai-visibility-page__empty-state"
          eyebrow="AI visibility"
          icon="sparkles"
          title="No scans yet"
          body={visibility_empty_state_copy(@visibility_result)}
        />
      <% end %>
    </div>
    """
  end

  @spec visibility_scan_opportunities(map() | nil) :: map() | nil
  defp visibility_scan_opportunities(nil), do: nil

  defp visibility_scan_opportunities(%{opportunities: opportunities}) when is_map(opportunities),
    do: opportunities

  defp visibility_scan_opportunities(%{"opportunities" => opportunities})
       when is_map(opportunities),
       do: opportunities

  defp visibility_scan_opportunities(_), do: nil

  @spec visibility_scan_mode(map() | nil) :: String.t()
  defp visibility_scan_mode(nil), do: "latest_run"

  defp visibility_scan_mode(%{scan_mode: scan_mode})
       when is_binary(scan_mode) and scan_mode != "",
       do: scan_mode

  defp visibility_scan_mode(%{"scan_mode" => scan_mode})
       when is_binary(scan_mode) and scan_mode != "",
       do: scan_mode

  defp visibility_scan_mode(result) do
    if length(visibility_scan_runs(result)) > 1 do
      "combined_runs"
    else
      "latest_run"
    end
  end

  @spec visibility_scan_mode_label(map() | nil) :: String.t()
  defp visibility_scan_mode_label(result) do
    case visibility_scan_mode(result) do
      "combined_runs" -> "Combined runs"
      _ -> "Latest run"
    end
  end

  @spec visibility_scan_query(map() | nil) :: String.t()
  defp visibility_scan_query(nil), do: "AI model API"

  defp visibility_scan_query(%{scan_query: scan_query})
       when is_binary(scan_query) and scan_query != "",
       do: scan_query

  defp visibility_scan_query(%{"scan_query" => scan_query})
       when is_binary(scan_query) and scan_query != "",
       do: scan_query

  defp visibility_scan_query(result) do
    opportunities = visibility_scan_opportunities(result)

    case opportunities do
      %{"scan_query" => scan_query} when is_binary(scan_query) and scan_query != "" -> scan_query
      %{scan_query: scan_query} when is_binary(scan_query) and scan_query != "" -> scan_query
      _ -> "AI model API"
    end
  end

  @spec visibility_scan_runs(map() | nil) :: [map()]
  defp visibility_scan_runs(nil), do: []

  defp visibility_scan_runs(%{scan_runs: scan_runs}) when is_list(scan_runs), do: scan_runs
  defp visibility_scan_runs(%{"scan_runs" => scan_runs}) when is_list(scan_runs), do: scan_runs

  defp visibility_scan_runs(result), do: [visibility_latest_run_snapshot(result)]

  @spec visibility_latest_run_snapshot(map() | nil) :: map()
  defp visibility_latest_run_snapshot(result) do
    %{
      "model" => "combined",
      "label" => "Latest run",
      "platform" => "combined",
      "search_enabled" => false,
      "search_mode" => "latest_run",
      "latest_score" => visibility_latest_score(result),
      "share_of_voice" => visibility_share_of_voice(result),
      "recommendations" => visibility_recommendations(result),
      "platform_breakdown" => visibility_platform_rows(result),
      "citations" => visibility_citations(result)
    }
  end

  @spec visibility_share_of_voice(map() | nil) :: float()
  defp visibility_share_of_voice(nil), do: 0.0

  defp visibility_share_of_voice(%{share_of_voice: share_of_voice})
       when is_number(share_of_voice),
       do: share_of_voice * 1.0

  defp visibility_share_of_voice(%{"share_of_voice" => share_of_voice})
       when is_number(share_of_voice),
       do: share_of_voice * 1.0

  defp visibility_share_of_voice(_), do: 0.0

  @spec visibility_scan_run_label(map()) :: String.t()
  defp visibility_scan_run_label(%{"label" => label}) when is_binary(label) and label != "",
    do: label

  defp visibility_scan_run_label(%{label: label}) when is_binary(label) and label != "",
    do: label

  defp visibility_scan_run_label(%{"model" => model}) when is_binary(model) and model != "",
    do: model

  defp visibility_scan_run_label(%{model: model}) when is_binary(model) and model != "",
    do: model

  defp visibility_scan_run_label(_), do: "Latest run"

  @spec visibility_scan_run_model(map()) :: String.t()
  defp visibility_scan_run_model(%{"model" => model}) when is_binary(model), do: model
  defp visibility_scan_run_model(%{model: model}) when is_binary(model), do: model
  defp visibility_scan_run_model(_), do: ""

  @spec visibility_scan_run_search_mode_label(map()) :: String.t()
  defp visibility_scan_run_search_mode_label(%{"search_mode" => search_mode}),
    do: visibility_scan_run_search_mode_label(search_mode)

  defp visibility_scan_run_search_mode_label(%{search_mode: search_mode}),
    do: visibility_scan_run_search_mode_label(search_mode)

  defp visibility_scan_run_search_mode_label("web_search_options"), do: "Web search"
  defp visibility_scan_run_search_mode_label("tools"), do: "Search tools"
  defp visibility_scan_run_search_mode_label("latest_run"), do: "Latest run"

  defp visibility_scan_run_search_mode_label(search_mode)
       when is_binary(search_mode) and search_mode != "",
       do: String.replace(search_mode, "_", " ") |> String.capitalize()

  defp visibility_scan_run_search_mode_label(_), do: "Latest run"

  @spec visibility_scan_run_badge_class(map()) :: String.t()
  defp visibility_scan_run_badge_class(run) do
    if visibility_scan_run_search_enabled?(run) do
      "db-status-pill db-status-pill--success"
    else
      "db-status-pill db-status-pill--neutral"
    end
  end

  @spec visibility_scan_run_search_enabled?(map()) :: boolean()
  defp visibility_scan_run_search_enabled?(%{"search_enabled" => search_enabled})
       when is_boolean(search_enabled),
       do: search_enabled

  defp visibility_scan_run_search_enabled?(%{search_enabled: search_enabled})
       when is_boolean(search_enabled),
       do: search_enabled

  defp visibility_scan_run_search_enabled?(_), do: false

  @spec visibility_scan_run_score(map()) :: float() | integer()
  defp visibility_scan_run_score(%{"latest_score" => latest_score}) when is_number(latest_score),
    do: latest_score

  defp visibility_scan_run_score(%{latest_score: latest_score}) when is_number(latest_score),
    do: latest_score

  defp visibility_scan_run_score(_), do: 0

  @spec visibility_scan_run_width(map()) :: non_neg_integer()
  defp visibility_scan_run_width(run) do
    score = visibility_scan_run_score(run)
    round(score)
  end

  @spec visibility_scan_run_citations_count(map()) :: non_neg_integer()
  defp visibility_scan_run_citations_count(run) do
    run
    |> visibility_scan_run_citations()
    |> length()
  end

  @spec visibility_scan_run_citations(map()) :: [map()]
  defp visibility_scan_run_citations(%{"citations" => citations}) when is_list(citations),
    do: citations

  defp visibility_scan_run_citations(%{citations: citations}) when is_list(citations),
    do: citations

  defp visibility_scan_run_citations(_), do: []

  @spec visibility_scan_run_count(map() | nil) :: non_neg_integer()
  defp visibility_scan_run_count(nil), do: 0

  defp visibility_scan_run_count(%{scan_runs: scan_runs}) when is_list(scan_runs),
    do: length(scan_runs)

  defp visibility_scan_run_count(%{"scan_runs" => scan_runs}) when is_list(scan_runs),
    do: length(scan_runs)

  defp visibility_scan_run_count(result) do
    if visibility_scan_available?(result), do: 1, else: 0
  end

  @spec visibility_empty_state_copy(map() | nil) :: String.t()
  defp visibility_empty_state_copy(result) do
    if visibility_ignored_scan_count(result) > 0 do
      "No AI visibility scans have been recorded. Legacy or synthetic visibility entries are hidden until a verified scan provider is configured. Old results are hidden. Run a new scan to see live citations."
    else
      "No AI visibility scans have been recorded. Run a scan on a site to populate real citation, platform, and date data here."
    end
  end

  @spec visibility_share_of_voice_label(float()) :: String.t()
  defp visibility_share_of_voice_label(value) when is_number(value) do
    "#{Float.round(value * 100, 1)}%"
  end

  @spec visibility_scan_available?(map() | nil) :: boolean()
  defp visibility_scan_available?(nil), do: false

  defp visibility_scan_available?(%{latest_scan_at: %DateTime{}}), do: true
  defp visibility_scan_available?(%{"latest_scan_at" => %DateTime{}}), do: true
  defp visibility_scan_available?(_), do: false

  @spec visibility_scan_date(map()) :: String.t()
  defp visibility_scan_date(%{latest_scan_at: %DateTime{} = latest_scan_at}) do
    latest_scan_at
    |> DateTime.to_date()
    |> Date.to_string()
  end

  defp visibility_scan_date(%{"latest_scan_at" => %DateTime{} = latest_scan_at}) do
    latest_scan_at
    |> DateTime.to_date()
    |> Date.to_string()
  end

  @spec visibility_latest_score(map()) :: integer() | float()
  defp visibility_latest_score(%{latest_score: latest_score}) when is_number(latest_score),
    do: latest_score

  defp visibility_latest_score(%{"latest_score" => latest_score}) when is_number(latest_score),
    do: latest_score

  defp visibility_latest_score(_), do: 0

  @spec visibility_citations(map()) :: [map()]
  defp visibility_citations(%{citations: citations}) when is_list(citations), do: citations
  defp visibility_citations(%{"citations" => citations}) when is_list(citations), do: citations
  defp visibility_citations(_), do: []

  @spec visibility_platform_rows(map()) :: [
          %{
            platform: String.t(),
            citations: non_neg_integer(),
            width: non_neg_integer(),
            color: String.t()
          }
        ]
  defp visibility_platform_rows(%{platform_breakdown: platform_breakdown})
       when is_list(platform_breakdown) do
    total_citations =
      Enum.reduce(platform_breakdown, 0, fn row, acc -> acc + visibility_platform_count(row) end)

    platform_breakdown
    |> Enum.map(fn row ->
      citations = visibility_platform_count(row)

      %{
        platform: visibility_platform_label(visibility_platform_name(row)),
        citations: citations,
        width: visibility_platform_width(citations, total_citations),
        color: visibility_platform_color(visibility_platform_name(row))
      }
    end)
    |> Enum.sort_by(fn row -> {-row.citations, row.platform} end)
  end

  defp visibility_platform_rows(%{"platform_breakdown" => platform_breakdown})
       when is_list(platform_breakdown) do
    total_citations =
      Enum.reduce(platform_breakdown, 0, fn row, acc -> acc + visibility_platform_count(row) end)

    platform_breakdown
    |> Enum.map(fn row ->
      citations = visibility_platform_count(row)

      %{
        platform: visibility_platform_label(visibility_platform_name(row)),
        citations: citations,
        width: visibility_platform_width(citations, total_citations),
        color: visibility_platform_color(visibility_platform_name(row))
      }
    end)
    |> Enum.sort_by(fn row -> {-row.citations, row.platform} end)
  end

  defp visibility_platform_rows(_), do: []

  @spec visibility_recommendations(map()) :: [String.t()]
  defp visibility_recommendations(%{opportunities: opportunities}) when is_map(opportunities) do
    opportunities
    |> Map.get("recommendations", [])
    |> List.wrap()
    |> Enum.map(&to_string/1)
  end

  defp visibility_recommendations(%{"opportunities" => opportunities})
       when is_map(opportunities) do
    opportunities
    |> Map.get("recommendations", [])
    |> List.wrap()
    |> Enum.map(&to_string/1)
  end

  defp visibility_recommendations(_), do: []

  @spec visibility_ignored_scan_count(map() | nil) :: non_neg_integer()
  defp visibility_ignored_scan_count(%{ignored_scan_count: ignored_scan_count})
       when is_integer(ignored_scan_count) and ignored_scan_count >= 0,
       do: ignored_scan_count

  defp visibility_ignored_scan_count(%{"ignored_scan_count" => ignored_scan_count})
       when is_integer(ignored_scan_count) and ignored_scan_count >= 0,
       do: ignored_scan_count

  defp visibility_ignored_scan_count(_), do: 0

  @spec visibility_platform_name(map()) :: String.t()
  defp visibility_platform_name(row) do
    Map.get(row, :platform) || Map.get(row, "platform") || "Unknown"
  end

  @spec visibility_platform_count(map()) :: non_neg_integer()
  defp visibility_platform_count(row) do
    Map.get(row, :citations) || Map.get(row, "citations") || 0
  end

  @spec visibility_platform_width(non_neg_integer(), non_neg_integer()) :: non_neg_integer()
  defp visibility_platform_width(_citations, 0), do: 0

  defp visibility_platform_width(citations, total_citations) do
    round(citations / total_citations * 100)
  end

  @spec visibility_platform_color(String.t()) :: String.t()
  defp visibility_platform_color("chatgpt"), do: "#3b82f6"
  defp visibility_platform_color("gemini"), do: "#8b5cf6"
  defp visibility_platform_color("perplexity"), do: "#c4f82a"
  defp visibility_platform_color(_platform), do: "#f59e0b"

  @spec visibility_platform_label(String.t()) :: String.t()
  defp visibility_platform_label(platform) when is_binary(platform),
    do: String.capitalize(platform)

  @spec format_visibility_score(float() | integer() | nil) :: String.t()
  defp format_visibility_score(nil), do: "0.0"
  defp format_visibility_score(score) when is_integer(score), do: Integer.to_string(score)

  defp format_visibility_score(score) when is_float(score) do
    :erlang.float_to_binary(score, decimals: 1)
  end
end
