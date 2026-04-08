defmodule AutopublishAiWeb.Dashboard.Pages.OverviewPage do
  @moduledoc "Dashboard overview page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  attr :site_id, :string, default: nil
  attr :analytics_summary, :map, default: nil
  attr :overview_counts, :map, default: nil
  attr :socket, :map, default: nil

  @spec page_overview(map()) :: Phoenix.LiveView.Rendered.t()
  def page_overview(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Dashboard">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:overview)} />
          <.salad_button navigate={dashboard_path(@site_id, :new_article)}>+ New Article</.salad_button>
        </:actions>
      </.db_page_header>

      <%= if @site_id && @analytics_summary do %>
        <% summary = @analytics_summary %>
        <% kpis = Map.get(summary, :kpis, %{}) %>
        <% series = Map.get(summary, :series, []) %>
        <% top_pages = Map.get(Map.get(summary, :top_pages, %{}), "items", []) |> Enum.take(5) %>
        <% top_queries = Map.get(Map.get(summary, :top_queries, %{}), "items", []) |> Enum.take(5) %>
        <% first_point = List.first(series) || %{} %>
        <% last_point = List.last(series) || %{} %>
        <% first_clicks = Map.get(first_point, :clicks, 0) %>
        <% last_clicks = Map.get(last_point, :clicks, 0) %>
        <% clicks_delta = overview_clicks_delta(first_clicks, last_clicks) %>
        <% clicks_delta_dir = overview_clicks_delta_dir(first_clicks, last_clicks) %>

        <div class="db-kpi-row">
          <.db_kpi_card label="Search Console Clicks" value={Integer.to_string(Map.get(kpis, :clicks, 0))} delta={clicks_delta} delta_dir={clicks_delta_dir} note="Google Search Console clicks over the last 90 days" />
          <.db_kpi_card label="Impressions" value={Integer.to_string(Map.get(kpis, :impressions, 0))} note="How often the site appeared in search" />
          <.db_kpi_card label="CTR" value={"#{Float.round(Map.get(kpis, :ctr, 0.0) * 100, 1)}%"} note="Click-through rate from search results" />
          <.db_kpi_card label="Average Position" value={"#{Float.round(Map.get(kpis, :average_position, 0.0), 1)}"} note="Lower is better for ranking" />
        </div>

        <div class="db-card-grid">
            <.db_state_card
              eyebrow="Traffic proof"
              icon="bar-chart-2"
              title="Search traffic is rising"
              body="Real Search Console data, not demo numbers."
            >
            <.svelte
              name="AnalyticsAreaChart"
              props={%{
                series: series,
                title: "Search Console clicks",
                subtitle: "Showing Search Console clicks for the last 3 months",
                source_label: "Google Search Console clicks",
                metric_label: "clicks"
              }}
              socket={@socket}
            />
          </.db_state_card>

            <.db_state_card
              eyebrow="SEO evidence"
              icon="sparkles"
              title="The pages and queries winning traction"
              body="Updated from your latest Search Console data."
            >
            <div class="db-card-grid">
              <div class="db-card db-card--form">
                <div class="db-card__header">
                  <h3 class="db-card__title">Top pages</h3>
                </div>
                <%= if top_pages == [] do %>
                  <p class="db-muted">No pages yet.</p>
                <% else %>
                  <ul class="db-check-list">
                    <%= for page <- top_pages do %>
                      <li>
                        <strong><%= page["url"] %></strong>
                        <span> <%= page["clicks"] %> clicks</span>
                      </li>
                    <% end %>
                  </ul>
                <% end %>
              </div>

              <div class="db-card db-card--form">
                <div class="db-card__header">
                  <h3 class="db-card__title">Top queries</h3>
                </div>
                <%= if top_queries == [] do %>
                  <p class="db-muted">No queries yet.</p>
                <% else %>
                  <ul class="db-check-list">
                    <%= for query <- top_queries do %>
                      <li>
                        <strong><%= query["query"] %></strong>
                        <span> <%= query["clicks"] %> clicks</span>
                      </li>
                    <% end %>
                  </ul>
                <% end %>
              </div>
            </div>
          </.db_state_card>
        </div>
      <% else %>
        <% counts = @overview_counts || %{} %>
        <div class="db-kpi-row">
          <.db_kpi_card label="Published Articles" value={Integer.to_string(Map.get(counts, :published_articles, 0))} note="Published article count across the workspace" />
          <.db_kpi_card label="Connected Sites" value={Integer.to_string(Map.get(counts, :connected_sites, 0))} note="Sites currently in this workspace" />
          <.db_kpi_card label="Saved Keywords" value={Integer.to_string(Map.get(counts, :saved_keywords, 0))} note="Saved keyword research rows across connected sites" />
          <.db_kpi_card label="Connected Search Properties" value={Integer.to_string(Map.get(counts, :connected_search_properties, 0))} note="Search Console properties stored for this workspace" />
        </div>

        <div class="db-zero-grid">
          <.db_state_card
            eyebrow="First run"
            icon="sparkles"
            title="Nothing is published yet"
            body="Create a site to get started."
          >
            <div class="db-state-card__actions">
                <.salad_button navigate={dashboard_path(@site_id, :keyword_research)}>Find keywords</.salad_button>
                <.salad_button variant="secondary" navigate={dashboard_path(nil, :new_site)}>Add your first site</.salad_button>
            </div>
          </.db_state_card>

          <.db_state_card
            eyebrow="What fills next"
            icon="arrow-right"
            title="These panels fill in as you publish"
            body="Your activity will appear here as you publish."
          >
            <ul class="db-check-list">
              <li>Keyword research adds topic ideas.</li>
              <li>Article generation adds drafts and posts.</li>
              <li>Analytics fills in after you connect Search Console.</li>
            </ul>
          </.db_state_card>
        </div>
      <% end %>

      <div class="db-workflow-pipeline">
        <.db_section_label label="CONTENT PIPELINE" />
        <div class="db-pipeline-steps">
          <%= for {step, i} <- Enum.with_index(["Research", "Brief", "Draft", "Optimize", "Review", "Publish", "Monitor"], 1) do %>
            <div class="db-pipeline-step">
              <span class="db-pipeline-step__num"><%= i %></span>
              <span class="db-pipeline-step__label"><%= step %></span>
            </div>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  @spec overview_clicks_delta(non_neg_integer(), non_neg_integer()) :: String.t()
  defp overview_clicks_delta(first_clicks, last_clicks) do
    cond do
      first_clicks == 0 and last_clicks > 0 ->
        "New"

      first_clicks == 0 ->
        "0%"

      true ->
        ratio = (last_clicks - first_clicks) / first_clicks * 100
        sign = if ratio >= 0, do: "+", else: ""
        "#{sign}#{Float.round(ratio, 1)}%"
    end
  end

  @spec overview_clicks_delta_dir(non_neg_integer(), non_neg_integer()) :: String.t()
  defp overview_clicks_delta_dir(first_clicks, last_clicks) do
    cond do
      last_clicks > first_clicks -> "up"
      last_clicks < first_clicks -> "down"
      true -> "neutral"
    end
  end
end
