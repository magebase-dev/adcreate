defmodule AutopublishAiWeb.Dashboard.Pages.SiteInspectorPage do
  @moduledoc "Dashboard site inspector page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents
  import AutopublishAiWeb.UIIcons

  attr :site_id, :string, default: nil
  attr :site_inspector_result, :any, default: nil

  @spec page_site_inspector(map()) :: Phoenix.LiveView.Rendered.t()
  def page_site_inspector(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Site Inspector">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:site_inspector)} />
          <.salad_button :if={@site_id} phx-click="run_site_inspector" phx-disable-with="Crawling...">New crawl</.salad_button>
        </:actions>
      </.db_page_header>

      <%= if @site_id do %>
        <%= if @site_inspector_result do %>
          <p class="db-page-subtitle">
            <%= Map.get(@site_inspector_result, "summary", "Latest crawl summary unavailable") %>
            <%= if saved_at = Map.get(@site_inspector_result, "saved_at") do %>
              <span> · saved <%= format_saved_at(saved_at) %></span>
            <% end %>
          </p>

          <div class="db-kpi-row">
            <.db_kpi_card label="Pages checked" value={metric(@site_inspector_result, "pages_crawled")} note="Pages checked in the latest run" />
            <.db_kpi_card label="Metadata issues" value={metric(@site_inspector_result, "metadata_issues")} note="Pages missing a title or description" />
            <.db_kpi_card label="Link issues" value={metric(@site_inspector_result, "internal_link_issues")} note="Pages with weak or missing links" />
            <.db_kpi_card label="Average word count" value={metric(@site_inspector_result, "avg_word_count")} note="Average visible words per page" />
          </div>

          <div class="db-card-grid phoenix-shared__mt-24">
            <.db_state_card
              eyebrow="Content gaps"
              icon="alert-circle"
              title="Pages that need attention"
              body="These pages need stronger content, titles, or links."
            >
              <%= if site_inspector_content_gaps(@site_inspector_result) == [] do %>
                <.db_empty_state
                  size="sm"
                  icon="check"
                  title="No content gaps were detected"
                  body="No issues found in this site."
                />
              <% else %>
                <ul class="db-check-list">
                  <%= for gap <- site_inspector_content_gaps(@site_inspector_result) do %>
                    <li>
                      <strong><%= gap["url"] %></strong>
                      <span> · <%= Enum.join(gap["issues"] || [], ", ") %> · <%= gap["word_count"] %> words</span>
                    </li>
                  <% end %>
                </ul>
              <% end %>
            </.db_state_card>

            <.db_state_card
              eyebrow="Checks"
              icon="check-square"
              title="What the inspector validates"
              body="We check page structure, titles, links, and content depth."
            >
              <ul class="db-check-list">
                <li>Broken pages and bad responses.</li>
                <li>Missing titles, descriptions, and headings.</li>
                <li>Thin content and weak internal links.</li>
              </ul>
            </.db_state_card>
          </div>

          <div class="db-card phoenix-shared__mt-24">
            <div class="db-card__header">
              <h2 class="db-card__title">Crawled pages</h2>
              <span class="db-status-pill db-status-pill--neutral"><%= metric(@site_inspector_result, "pages_requested") %> requested</span>
            </div>

            <.salad_table class="salad-table-shell--compact">
              <:header>
                <th>URL</th>
                <th>Status</th>
                <th>Words</th>
                <th>Links</th>
                <th>Issues</th>
              </:header>

              <:row :for={page <- site_inspector_pages(@site_inspector_result)}>
                <tr>
                  <td><%= page["url"] %></td>
                  <td><%= page["status"] %></td>
                  <td><%= page["word_count"] %></td>
                  <td><%= page["internal_link_count"] %></td>
                  <td><%= Enum.join(page["issues"] || [], ", ") %></td>
                </tr>
              </:row>
            </.salad_table>
          </div>
        <% else %>
          <div class="db-zero-grid">
            <.db_state_card
              eyebrow="First crawl"
              icon="search"
              title="Run a crawl to inspect this site"
              body="Run the first check to see page issues."
            >
              <div class="db-state-card__actions">
                <.salad_button phx-click="run_site_inspector" phx-disable-with="Crawling...">Run first crawl</.salad_button>
              </div>
            </.db_state_card>

            <.db_state_card
              eyebrow="Checks"
              icon="check-square"
              title="What the inspector will validate"
              body="Run a check to surface page issues."
            >
              <ul class="db-check-list">
                <li>Broken links and bad page responses.</li>
                <li>Missing titles, weak headings, and thin content.</li>
                <li>Weak internal links.</li>
              </ul>
            </.db_state_card>
          </div>
        <% end %>
      <% else %>
        <div class="db-empty-state">
          <.ui_icon name="search" class="db-empty-state__icon" />
          <p class="db-empty-state__title">No site selected</p>
          <p class="db-empty-state__body">Select a site to inspect for page issues.</p>
        </div>
      <% end %>
    </div>
    """
  end

  @spec metric(map(), String.t()) :: String.t()
  defp metric(result, key) do
    result
    |> Map.get(key, 0)
    |> to_string()
  end

  @spec site_inspector_content_gaps(map()) :: [map()]
  defp site_inspector_content_gaps(result) do
    Map.get(result, "content_gaps", [])
  end

  @spec site_inspector_pages(map()) :: [map()]
  defp site_inspector_pages(result) do
    Map.get(result, "pages", [])
  end

  @spec format_saved_at(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_saved_at(nil), do: "unknown"

  defp format_saved_at(%DateTime{} = saved_at) do
    saved_at |> DateTime.to_date() |> Date.to_iso8601()
  end

  defp format_saved_at(%NaiveDateTime{} = saved_at) do
    saved_at |> NaiveDateTime.to_date() |> Date.to_iso8601()
  end
end
