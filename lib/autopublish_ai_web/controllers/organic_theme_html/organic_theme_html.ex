defmodule AutopublishAiWeb.Themes.OrganicThemeHTML do
  @moduledoc """
  Server-rendered helper components for the Organic blog theme preview.

  This module is HTML-only. The preview page is rendered by the controller,
  so readers do not open a LiveView connection.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.Components.OrganicTheme
  import AutopublishAiWeb.Components.ThemeSearch

  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    ~H"""
    <div class="organic-theme">
      <div class="og-preview-banner">
        <span>
          📋 You are viewing a preview of <strong>{@config["site_title"]}</strong>.
          <a class="organic-theme-html__back-link" href={~p"/dashboard/sites"}>
            ← Back to Dashboard
          </a>
        </span>
      </div>

      <.og_navbar
        site_title={@config["site_title"]}
        nav_links={@config["nav_links"] || []}
        current_path={@current_path}
        site_id={@site.slug}
        search_controls_id={@search_payload[:root_id] || @search_payload["root_id"]}
      />

      <%= case @page_action do %>
        <% :home -> %>
          <.og_hero
            hero_title={@config["hero_title"]}
            hero_subtitle={@config["hero_subtitle"]}
            subscribe_cta={@config["subscribe_cta"]}
          />
          <.og_featured_section articles={@articles} site_title={@config["site_title"]} site_id={@site.slug} />
          <.og_latest_section articles={@articles} site_title={@config["site_title"]} site_id={@site.slug} />

        <% :article -> %>
          <.og_article_page
            articles={@articles}
            slug={@current_path |> String.split("/") |> List.last()}
            site_id={@site.slug}
            config={@config}
          />

        <% :tag -> %>
          <.og_tag_page
            articles={@articles}
            tag={@current_path |> String.split("/") |> List.last()}
            site_id={@site.slug}
            config={@config}
          />
      <% end %>

      <.og_footer
        site_title={@config["site_title"]}
        footer_tagline={@config["footer_tagline"]}
        nav_links={@config["nav_links"] || []}
        footer_links={@config["footer_links"] || []}
        social_links={@config["social_links"] || []}
      />

      <.theme_search_modal theme="organic" search_payload={@search_payload} />
    </div>
    """
  end
end
