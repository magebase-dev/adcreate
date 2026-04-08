defmodule AutopublishAiWeb.Dashboard.Pages.SettingsPage do
  @moduledoc "Dashboard workspace settings page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  alias AutopublishAi.Api.ArticleGeneration

  @workspace_settings_tabs [
    {"Audiences", "audiences"},
    {"Content Options", "content-options"},
    {"Image Generation", "image-generation"},
    {"Integrations", "integrations"}
  ]

  attr :settings_tab, :string, required: true
  attr :integrations, :list, required: true
  attr :site_id, :string, default: nil
  attr :workspace, :map, required: true
  attr :workspace_settings, :map, default: %{}
  attr :workspace_settings_form, :any, required: true

  @spec page_settings(map()) :: Phoenix.LiveView.Rendered.t()
  def page_settings(assigns) do
    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title">Settings</h1>
      </div>

      <.db_tab_bar class="settings-page__tab-bar" tabs={workspace_settings_tabs()} active={@settings_tab} event="set_settings_tab" param="tab" />

      <div class="db-form-note">Site brand details now live in site settings. This page only controls workspace defaults.</div>

      <%= case @settings_tab do %>
        <% "audiences" -> %>
          <.form for={@workspace_settings_form} class="db-card db-card--form settings-page__card" phx-submit="save_workspace_settings">
            <p class="db-label">Primary Audience</p>
            <textarea class="db-input db-textarea" rows="3" name={@workspace_settings_form[:primary_audience].name} placeholder="Describe your ideal reader or customer…"><%= @workspace_settings_form[:primary_audience].value || "" %></textarea>
            <.field_errors field={@workspace_settings_form[:primary_audience]} />
            <p class="db-label">Secondary Audience</p>
            <textarea class="db-input db-textarea" rows="3" name={@workspace_settings_form[:secondary_audience].name} placeholder="Optional secondary audience…"><%= @workspace_settings_form[:secondary_audience].value || "" %></textarea>
            <.field_errors field={@workspace_settings_form[:secondary_audience]} />
            <.salad_button type="submit" phx-disable-with="Saving settings...">Save Changes</.salad_button>
          </.form>

        <% "content-options" -> %>
          <.form for={@workspace_settings_form} class="db-card db-card--form settings-page__card" phx-submit="save_workspace_settings">
            <p class="db-label">Article Length</p>
            <select class="db-input" name={@workspace_settings_form[:article_length].name}>
              <option value="" selected={(@workspace_settings_form[:article_length].value || "") == ""} disabled>Select a default length</option>
              <option value="Long (2,000 words)" selected={@workspace_settings_form[:article_length].value == "Long (2,000 words)"}>Long (2,000 words)</option>
              <option value="Medium (1,500 words)" selected={@workspace_settings_form[:article_length].value == "Medium (1,500 words)"}>Medium (1,500 words)</option>
              <option value="Short (800 words)" selected={@workspace_settings_form[:article_length].value == "Short (800 words)"}>Short (800 words)</option>
            </select>
            <.field_errors field={@workspace_settings_form[:article_length]} />
            <p class="db-label">Writing Style</p>
            <select class="db-input" name={@workspace_settings_form[:writing_style].name}>
              <option value="" selected={(@workspace_settings_form[:writing_style].value || "") == ""} disabled>Select a default style</option>
              <option value="Professional" selected={@workspace_settings_form[:writing_style].value == "Professional"}>Professional</option>
              <option value="Conversational" selected={@workspace_settings_form[:writing_style].value == "Conversational"}>Conversational</option>
              <option value="Educational" selected={@workspace_settings_form[:writing_style].value == "Educational"}>Educational</option>
            </select>
            <.field_errors field={@workspace_settings_form[:writing_style]} />
            <p class="db-label">AI Model</p>
            <%= if length(ArticleGeneration.available_models_for_plan(@workspace.plan_key)) > 1 do %>
              <select class="db-input" name={@workspace_settings_form[:ai_model].name}>
                <option value="" selected={(@workspace_settings_form[:ai_model].value || "") == ""} disabled>Select an OpenRouter model</option>
                <%= for model <- ArticleGeneration.available_models_for_plan(@workspace.plan_key) do %>
                  <option value={model} selected={@workspace_settings_form[:ai_model].value == model}><%= model %></option>
                <% end %>
              </select>
              <.field_errors field={@workspace_settings_form[:ai_model]} />
            <% else %>
              <input type="hidden" name="settings[ai_model]" value={ArticleGeneration.default_model_for_plan(@workspace.plan_key)} />
              <div class="db-status-pill db-status-pill--neutral settings-page__status-pill">Default model: <%= ArticleGeneration.default_model_for_plan(@workspace.plan_key) %></div>
            <% end %>
            <.salad_button type="submit" phx-disable-with="Saving settings...">Save Changes</.salad_button>
          </.form>

        <% "image-generation" -> %>
          <.form for={@workspace_settings_form} class="db-card db-card--form settings-page__card" phx-submit="save_workspace_settings">
            <p class="db-label">Image Source</p>
            <select class="db-input" name={@workspace_settings_form[:visual_source].name}>
              <option value="" selected={(@workspace_settings_form[:visual_source].value || "") == ""} disabled>Select an image source</option>
              <option value="ai" selected={@workspace_settings_form[:visual_source].value == "ai"}>AI images</option>
              <option value="stock" selected={@workspace_settings_form[:visual_source].value == "stock"}>Stock images</option>
            </select>
            <.field_errors field={@workspace_settings_form[:visual_source]} />
            <p class="db-label">Image Style</p>
            <select class="db-input" name={@workspace_settings_form[:image_style].name}>
              <option value="" selected={(@workspace_settings_form[:image_style].value || "") == ""} disabled>Select an image style</option>
              <option value="Abstract / Editorial" selected={@workspace_settings_form[:image_style].value == "Abstract / Editorial"}>Abstract / Editorial</option>
              <option value="Photorealistic" selected={@workspace_settings_form[:image_style].value == "Photorealistic"}>Photorealistic</option>
              <option value="Illustrative" selected={@workspace_settings_form[:image_style].value == "Illustrative"}>Illustrative</option>
              <option value="None (no images)" selected={@workspace_settings_form[:image_style].value == "None (no images)"}>None (no images)</option>
            </select>
            <.field_errors field={@workspace_settings_form[:image_style]} />
            <p class="db-label">Images per Article</p>
            <select class="db-input" name={@workspace_settings_form[:images_per_article].name}>
              <option value="" selected={to_string(@workspace_settings_form[:images_per_article].value || "") == ""} disabled>Select an image count</option>
              <option value="1" selected={to_string(@workspace_settings_form[:images_per_article].value || "") == "1"}>1 (cover only)</option>
              <option value="3" selected={to_string(@workspace_settings_form[:images_per_article].value || "") == "3"}>3 (cover + 2 in article)</option>
              <option value="5" selected={to_string(@workspace_settings_form[:images_per_article].value || "") == "5"}>5 (cover + 4)</option>
            </select>
            <.field_errors field={@workspace_settings_form[:images_per_article]} />
            <.salad_button type="submit" phx-disable-with="Saving settings...">Save Changes</.salad_button>
          </.form>

        <% "integrations" -> %>
          <div class="db-state-card db-card settings-page__integration-card">
            <div class="db-state-card__copy">
              <p class="db-state-card__eyebrow">Integrations</p>
              <h2 class="db-state-card__title">Choose a site to connect integrations.</h2>
              <p class="db-state-card__body">Choose a site first, then connect it.</p>
            </div>
          </div>

          <div class="db-integration-grid">
            <%= for integration <- @integrations do %>
              <div class="db-integration-card">
                <div class="db-integration-card__header">
                  <span class="db-integration-card__icon"><%= integration.icon %></span>
                  <div>
                    <h3 class="db-integration-card__name"><%= integration.name %></h3>
                    <span class="db-badge db-badge--neutral"><%= integration.category %></span>
                  </div>
                  <span class="db-integration-card__status">Not connected</span>
                </div>
                <p class="db-integration-card__body"><%= integration.body %></p>
                <.salad_button navigate={dashboard_path(@site_id, {:integration, integration.slug})}>
                  Connect <%= integration.name %>
                </.salad_button>
              </div>
            <% end %>
          </div>

        <% _ -> %>
          <div class="db-empty-state">
            <p class="db-empty-state__title">Unknown settings tab</p>
          </div>
      <% end %>
    </div>
    """
  end

  @spec workspace_settings_tabs() :: [{String.t(), String.t()}]
  def workspace_settings_tabs, do: @workspace_settings_tabs
end
