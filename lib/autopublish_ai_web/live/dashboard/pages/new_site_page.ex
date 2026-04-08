defmodule AutopublishAiWeb.Dashboard.Pages.NewSitePage do
  @moduledoc "Dashboard add-site page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  attr :create_site_form, :any, required: true

  @spec page_new_site(map()) :: Phoenix.LiveView.Rendered.t()
  def page_new_site(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Add Site">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:new_site)} />
        </:actions>
      </.db_page_header>

      <div class="db-form-split">
        <.form for={@create_site_form} class="db-state-card" phx-change="change_create_site" phx-submit="create_site">
          <div class="db-state-card__copy">
            <p class="db-state-card__eyebrow">Site setup</p>
            <h2 class="db-state-card__title">Create a publishing destination</h2>
            <p class="db-state-card__body">This site powers articles, analytics, and integrations.</p>
          </div>

          <p class="db-label">Site URL</p>
          <input class="db-input" type="text" name={@create_site_form[:primary_domain].name} value={@create_site_form[:primary_domain].value} placeholder="https://yourdomain.com" required />
          <.field_errors field={@create_site_form[:primary_domain]} />

          <p class="db-label">Managed blog subdomain</p>
          <input class="db-input" type="text" name={@create_site_form[:slug].name} value={@create_site_form[:slug].value} placeholder="northstar-editorial" required />
          <.field_errors field={@create_site_form[:slug]} />
          <p class="db-field-hint">This site will publish from <strong><%= (@create_site_form[:slug].value || "your-site") %>.autopublishai.com</strong>.</p>

          <p class="db-label">Site Name</p>
          <input class="db-input" type="text" name={@create_site_form[:name].name} value={@create_site_form[:name].value} placeholder="My Blog" required />
          <.field_errors field={@create_site_form[:name]} />
          <p class="db-label">Publish Platform</p>
          <select class="db-input" name={@create_site_form[:cms_type].name} required>
            <option value="managed" selected={@create_site_form[:cms_type].value == "managed"}>Managed blog (AutoPublish AI)</option>
            <option value="wordpress" selected={@create_site_form[:cms_type].value == "wordpress"}>WordPress</option>
            <option value="ghost" selected={@create_site_form[:cms_type].value == "ghost"}>Ghost</option>
            <option value="shopify" selected={@create_site_form[:cms_type].value == "shopify"}>Shopify</option>
          </select>
          <.field_errors field={@create_site_form[:cms_type]} />
          <div class="db-state-card__actions">
            <.salad_button type="submit" phx-disable-with="Creating site...">Create Site</.salad_button>
          </div>
        </.form>

        <.db_state_card
          eyebrow="Before you create it"
          icon="check"
          title="A few inputs make the next steps smoother"
          body="Once the site exists, the rest of the dashboard will use it for integrations, article queues, and analytics."
        >
          <ul class="db-check-list">
            <li>Use the final domain you plan to publish on.</li>
            <li>Pick a simple subdomain for hosted links.</li>
            <li>Choose the managed platform for the fastest start.</li>
            <li>Pick the CMS you plan to publish into.</li>
          </ul>
        </.db_state_card>
      </div>
    </div>
    """
  end
end
