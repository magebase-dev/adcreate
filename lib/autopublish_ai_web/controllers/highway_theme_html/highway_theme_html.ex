defmodule AutopublishAiWeb.Themes.HighwayThemeHTML do
  @moduledoc """
  Server-rendered helper components for the Highway blog theme preview.

  This module is HTML-only. The preview page is rendered by the controller,
  so readers do not open a LiveView connection.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.Components.HighwayTheme
  import AutopublishAiWeb.Components.ThemeSearch
  import AutopublishAiWeb.UIIcons

  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    ~H"""
    <div class="highway-theme">
      <div class="hw-preview-banner">
        <span>
          <.ui_icon name="arrow-up-right" class="hw-preview-banner__icon" /> Previewing <strong>{@config["site_title"]}</strong> · Highway theme ·
          <a href={~p"/dashboard/sites"}>← Back to Dashboard</a>
        </span>
      </div>

      <.hw_navbar
        site_title={@config["site_title"]}
        nav_links={@config["nav_links"] || []}
        current_path={@current_path}
        site_id={@site.slug}
        subscribe_cta={@config["subscribe_cta"] || "Subscribe"}
        search_controls_id={@search_payload[:root_id] || @search_payload["root_id"]}
      />

      <%= case @page_action do %>
        <% :home -> %>
          <.hw_hero_subscribe
            hero_title={@config["hero_title"]}
            subscribe_cta={@config["subscribe_cta"]}
          />
          <.hw_tab_bar active_tab={@active_tab} site_id={@site.slug} />
          <div class="hw-main-layout">
            <.hw_sidebar_left
              nav_links={@config["nav_links"] || []}
              site_id={@site.slug}
              current_path={@current_path}
            />
            <.hw_feed_section articles={@articles} site_title={@config["site_title"]} site_id={@site.slug} />
            <.hw_sidebar_right articles={@articles} site_id={@site.slug} config={@config} />
          </div>

        <% :article -> %>
          <.hw_article_page
            articles={@articles}
            slug={@current_path |> String.split("/") |> List.last()}
            site_id={@site.slug}
            config={@config}
          />

        <% :tag -> %>
          <.hw_tag_page
            articles={@articles}
            tag={@current_path |> String.split("/") |> List.last()}
            site_id={@site.slug}
            config={@config}
          />
      <% end %>

      <.hw_footer
        site_title={@config["site_title"]}
        footer_tagline={@config["footer_tagline"]}
        nav_links={@config["nav_links"] || []}
        footer_links={@config["footer_links"] || []}
        social_links={@config["social_links"] || []}
      />

      <.theme_search_modal theme="highway" search_payload={@search_payload} />
    </div>
    """
  end
end
