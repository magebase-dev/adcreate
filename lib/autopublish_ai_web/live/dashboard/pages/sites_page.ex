defmodule AutopublishAiWeb.Dashboard.Pages.SitesPage do
  @moduledoc "Dashboard site selector page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  attr :sites, :list, required: true

  @spec page_sites(map()) :: Phoenix.LiveView.Rendered.t()
  def page_sites(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Sites">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:sites)} />
          <.salad_button navigate={dashboard_path(nil, :new_site)}>+ Add Site</.salad_button>
        </:actions>
      </.db_page_header>

      <p class="db-page-subtitle">Choose a site to continue.</p>

      <%= if Enum.empty?(@sites) do %>
        <.db_state_card
          class="db-card"
          eyebrow="Sites"
          icon="circle-dot"
          title="No sites yet"
          body="Add your first site to continue."
        >
          <div class="db-state-card__actions">
            <.salad_button navigate={dashboard_path(nil, :new_site)}>Add your first site</.salad_button>
          </div>
        </.db_state_card>
      <% else %>
        <div class="db-card">
          <div class="db-card__header">
            <h2 class="db-card__title">Sites</h2>
            <span class="db-badge db-badge--neutral"><%= length(@sites) %> sites</span>
          </div>

          <.salad_table class="salad-table-shell--sites">
            <:header>
              <th>Site</th>
              <th>Domains</th>
              <th>CMS</th>
              <th>Actions</th>
            </:header>

            <:row :for={site <- @sites}>
              <tr data-site-slug={site.slug}>
                <td><strong><%= site.name %></strong></td>
                <td>
                  <div><strong><%= site_hosted_domain(site) %></strong></div>
                  <div class="salad-table__muted"><%= site.primary_domain %></div>
                </td>
                <td><span class="db-badge db-badge--neutral"><%= String.upcase(site.cms_type) %></span></td>
                <td>
                  <div class="salad-table__actions">
                    <.salad_button size="sm" navigate={dashboard_path(site, :articles)}>Use site</.salad_button>
                    <.salad_button size="sm" variant="ghost" navigate={dashboard_path(site, :site_detail)}>Settings</.salad_button>
                  </div>
                </td>
              </tr>
            </:row>

          </.salad_table>

          <.db_table_pagination />
        </div>
      <% end %>
    </div>
    """
  end

  @spec site_hosted_domain(map()) :: String.t()
  defp site_hosted_domain(%{slug: slug}) when is_binary(slug) and slug != "" do
    "#{slug}.autopublishai.com"
  end

  defp site_hosted_domain(site) do
    raise "site slug is missing for hosted domain: #{inspect(site)}"
  end
end
