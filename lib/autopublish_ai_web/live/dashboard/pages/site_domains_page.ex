defmodule AutopublishAiWeb.Dashboard.Pages.SiteDomainsPage do
  @moduledoc "Dashboard custom domains page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  attr :site, :map, default: nil
  attr :site_id, :string, default: nil
  attr :workspace, :map, default: %{}
  attr :domain_wizard_step, :string, default: nil
  attr :domain_wizard_form, :any, required: true
  attr :domain_wizard_result, :map, default: nil
  attr :custom_domains, :list, default: []
  attr :domain_entitlement, :map, default: %{}

  @spec page_site_domains(map()) :: Phoenix.LiveView.Rendered.t()
  def page_site_domains(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Custom Domains">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:site_domains)} />
          <.salad_button phx-click="open_domain_wizard" disabled={not Map.get(@domain_entitlement, :can_add?, false)}>+ Add domain</.salad_button>
          <.salad_button :if={not Map.get(@domain_entitlement, :can_add?, false)} navigate={dashboard_path(@site_id, :billing)}><%= Map.get(@domain_entitlement, :upgrade_label, "Upgrade to connect a domain") %></.salad_button>
        </:actions>
      </.db_page_header>

      <p class="db-page-subtitle">
        Connect your own domain.
        <%= Map.get(@domain_entitlement, :note, "Free plan accounts are limited to the managed subdomain.") %>
      </p>

      <div class={["db-info-banner", not Map.get(@domain_entitlement, :can_add?, false) && "db-info-banner--violet", "db-domain-banner"]}>
        <span class="db-domain-banner__text">
          <strong><%= Map.get(@domain_entitlement, :limit_label, "Custom domains are available on Starter and above.") %></strong>
          <%= if Map.get(@workspace, :plan_key) == "free", do: " Custom domains are available on Starter and above.", else: "" %>
          <.link :if={not Map.get(@domain_entitlement, :can_add?, false)} class="db-info-banner__link" navigate={dashboard_path(@site_id, :billing)}>Upgrade your plan →</.link>
        </span>
      </div>

      <%= if @domain_wizard_step do %>
        <div class={[
          "db-domain-wizard",
          if(@domain_wizard_step == "success", do: "db-domain-wizard--success db-dark-copy", else: "db-dark-copy")
        ]}>
          <div class="db-domain-wizard__header">
            <h2 class="db-state-card__title">Connect a custom domain</h2>
            <.salad_button variant="ghost" size="sm" phx-click="close_domain_wizard">Close</.salad_button>
          </div>

          <div class="db-domain-wizard__body">
            <%= case @domain_wizard_step do %>
              <% "domain" -> %>
                <.form for={@domain_wizard_form} phx-change="change_domain_wizard" phx-submit="next_domain_wizard_step" class="db-domain-wizard__form">
                  <p class="db-label">Domain</p>
                  <input class="db-input" type="text" name={@domain_wizard_form[:domain].name} value={@domain_wizard_form[:domain].value} placeholder="blog.yourcompany.com" required />
                  <.field_errors field={@domain_wizard_form[:domain]} />

                  <div class="db-domain-wizard__summary">
                    <p class="db-state-card__eyebrow">Manual CNAME setup</p>
                    <h3 class="db-state-card__title">Manual CNAME instructions are always available.</h3>
                    <p class="db-state-card__body">Add the CNAME record on the next step, then verify it.</p>
                  </div>

                  <div class="db-domain-wizard__actions">
                    <.salad_button type="submit" phx-disable-with="Continuing...">Continue</.salad_button>
                  </div>
                </.form>

              <% "provider" -> %>
                <.form for={@domain_wizard_form} phx-change="change_domain_wizard" phx-submit="create_domain" class="db-domain-wizard__form">
                  <input type="hidden" name={@domain_wizard_form[:domain].name} value={@domain_wizard_form[:domain].value} />
                  <input type="hidden" name={@domain_wizard_form[:dns_provider].name} value={@domain_wizard_form[:dns_provider].value} />

                  <p class="db-label">Selected domain</p>
                  <div class="db-domain-wizard__code"><%= @domain_wizard_form[:domain].value %></div>
                  <.field_errors field={@domain_wizard_form[:domain]} />

                  <div class="db-domain-wizard__summary">
                    <p class="db-state-card__eyebrow">Manual CNAME setup</p>
                    <h3 class="db-state-card__title">cname.autopublishai.com</h3>
                    <p class="db-state-card__body">Add the CNAME record below, then verify it.</p>
                  </div>

                  <div class="db-domain-wizard__actions">
                    <.salad_button variant="ghost" type="button" phx-click="open_domain_wizard">Back</.salad_button>
                    <.salad_button type="submit" phx-disable-with="Creating domain...">Create domain</.salad_button>
                  </div>
                </.form>

              <% "success" -> %>
                <div class="db-domain-wizard__summary">
                  <p class="db-state-card__eyebrow">Connected</p>
                  <h3 class="db-state-card__title">Domain added successfully</h3>
                  <p class="db-state-card__body"><%= @domain_wizard_result["domain"] %> is ready for verification.</p>
                  <ul class="db-check-list">
                    <li>Provider: <%= @domain_wizard_result["dns_provider"] %></li>
                    <li>SSL status: <%= String.capitalize(@domain_wizard_result["ssl_status"] || "pending") %></li>
                    <li>Verify DNS to finish setup.</li>
                  </ul>
                  <div class="db-domain-wizard__actions">
                    <.salad_button type="button" phx-click="close_domain_wizard">Done</.salad_button>
                  </div>
                </div>
            <% end %>
          </div>
        </div>
      <% end %>

      <div class="db-card">
        <.salad_table class="salad-table-shell--domains">
          <:header>
            <th>Domain</th>
            <th>Type</th>
            <th>Status</th>
            <th>Actions</th>
          </:header>

          <:row>
            <tr>
              <td><strong><%= if @site, do: managed_site_domain(@site), else: "—" %></strong></td>
              <td><span class="db-badge db-badge--neutral">Managed subdomain</span></td>
              <td><span class="db-badge db-badge--success">Active</span></td>
              <td class="salad-table__muted">–</td>
            </tr>
          </:row>

          <:row :for={domain <- @custom_domains}>
            <tr data-domain-id={domain.id}>
              <td><strong><%= domain.domain %></strong></td>
              <td><span class="db-badge db-badge--neutral">Custom</span></td>
              <td>
                <span class={"db-badge #{domain_status_badge_class(domain.status)}"}>
                  <%= String.capitalize(domain.status) %>
                </span>
              </td>
              <td>
                <div class="salad-table__actions" data-domain-id={domain.id}>
                  <.salad_button
                    size="sm"
                    variant="secondary"
                    phx-click="verify_domain"
                    phx-disable-with="Verifying DNS..."
                    phx-value-domain_id={domain.id}
                  >
                    Verify DNS
                  </.salad_button>
                  <.salad_button
                    size="sm"
                    variant="danger"
                    phx-click="remove_domain"
                    phx-disable-with="Removing domain..."
                    phx-value-domain_id={domain.id}
                    data-confirm="Remove this domain?"
                  >
                    Remove
                  </.salad_button>
                </div>
              </td>
            </tr>
          </:row>
        </.salad_table>

        <.db_table_pagination />
      </div>

      <%= if Enum.empty?(@custom_domains) do %>
        <.db_state_card
          class="db-card"
          eyebrow="Custom Domains"
          icon="globe"
          title="No custom domain connected yet"
          body="Connect your own domain for a branded site. Manual setup works with every DNS provider."
        >
          <div class="db-state-card__actions">
            <.salad_button navigate={dashboard_path(@site_id, :billing)}><%= Map.get(@domain_entitlement, :upgrade_label, "Upgrade to connect a domain") %></.salad_button>
            <.salad_button variant="ghost" navigate={dashboard_path(@site_id, :billing)}>View plans</.salad_button>
          </div>
        </.db_state_card>
      <% end %>

      <div class="db-card">
        <div class="db-card__header">
          <h2 class="db-card__title">How domain routing works</h2>
        </div>
        <p class="db-muted">
          Add a <strong>CNAME</strong> record pointing your domain to
          <code class="db-domain-wizard__code">cname.autopublishai.com</code>.
          After DNS updates, your site is live on that domain.
        </p>
        <div class="db-domain-guide-grid">
          <div class="db-domain-guide-card">
            <p class="db-domain-guide-card__label">Record Type</p>
            <p class="db-domain-guide-card__value">CNAME</p>
          </div>
          <div class="db-domain-guide-card">
            <p class="db-domain-guide-card__label">Points to</p>
            <p class="db-domain-guide-card__value">cname.autopublishai.com</p>
          </div>
          <div class="db-domain-guide-card">
            <p class="db-domain-guide-card__label">TTL</p>
            <p class="db-domain-guide-card__value">300 seconds</p>
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp domain_status_badge_class("active"), do: "db-badge--success"
  defp domain_status_badge_class("failed"), do: "db-badge--danger"
  defp domain_status_badge_class(_), do: "db-badge--neutral"

  @spec managed_site_domain(map()) :: String.t()
  defp managed_site_domain(%{slug: slug}) when is_binary(slug) and slug != "" do
    "#{slug}.autopublishai.com"
  end

  defp managed_site_domain(site) do
    raise "site slug is missing for managed domain row: #{inspect(site)}"
  end
end
