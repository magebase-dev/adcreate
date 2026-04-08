defmodule AutopublishAiWeb.Components.ThemeSearch do
  @moduledoc """
  Shared search shell for the server-rendered blog themes.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.UIIcons

  attr :class, :string, default: nil
  attr :label, :string, required: true
  attr :shortcut, :string, default: nil
  attr :controls_id, :string, required: true

  @spec theme_search_trigger(map()) :: Phoenix.LiveView.Rendered.t()
  def theme_search_trigger(assigns) do
    ~H"""
    <button
      type="button"
      class={@class}
      data-theme-search-open
      aria-haspopup="dialog"
      aria-controls={@controls_id}
      aria-label={@label}
    >
      <.ui_icon name="search" class="theme-search__trigger-icon" />
      <span class="theme-search__trigger-label">{@label}</span>
      <%= if @shortcut do %>
        <span class="theme-search__trigger-shortcut">{@shortcut}</span>
      <% end %>
    </button>
    """
  end

  attr :theme, :string, required: true
  attr :search_payload, :map, required: true

  @spec theme_search_modal(map()) :: Phoenix.LiveView.Rendered.t()
  def theme_search_modal(assigns) do
    ~H"""
    <div
      id={@search_payload[:root_id] || @search_payload["root_id"]}
      class="theme-search"
      data-theme-search-root
      data-theme-search-theme={@theme}
      hidden
    >
      <button type="button" class="theme-search__backdrop" data-theme-search-close aria-label="Close search"></button>

      <section class="theme-search__panel" role="dialog" aria-modal="true" aria-label={@search_payload[:title] || @search_payload["title"]}>
        <div class="theme-search__header">
          <div class="theme-search__copy">
            <span class="theme-search__eyebrow">{@search_payload[:theme_label] || @search_payload["theme_label"]} search</span>
            <h2 class="theme-search__title">{@search_payload[:title] || @search_payload["title"]}</h2>
            <p class="theme-search__subtitle">{@search_payload[:subtitle] || @search_payload["subtitle"]}</p>
          </div>

          <button type="button" class="theme-search__close" data-theme-search-close aria-label="Close search">
            <.ui_icon name="x" class="theme-search__close-icon" />
          </button>
        </div>

        <div class="theme-search__box" data-theme-search-box></div>
        <div class="theme-search__stats" data-theme-search-stats></div>
        <div class="theme-search__hits" data-theme-search-hits></div>

        <script type="application/json" data-theme-search-data>
          <%= raw(AutopublishAiWeb.ThemeSearch.safe_json(@search_payload)) %>
        </script>
      </section>
    </div>
    """
  end
end
