defmodule AutopublishAiWeb.Themes.TransactThemeHTML do
  @moduledoc """
  Server-rendered helper components for the Transact blog theme preview.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.Components.ThemeSearch
  import AutopublishAiWeb.Components.TransactTheme

  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    base_path =
      if String.starts_with?(assigns.current_path || "", "/preview/") do
        "/preview/transact/#{assigns.site.slug}"
      else
        ""
      end

    assigns = Map.put(assigns, :base_path, base_path)

    ~H"""
    <div class={["transact-theme", @page_action == :article && "transact-theme--light"]}>
      <div class="tx-preview-banner">
        <span>
          Previewing <strong>{@config["site_title"]}</strong> · Transact theme ·
          <a href={~p"/dashboard/sites"}>← Back to Dashboard</a>
        </span>
      </div>

      <.tx_navbar
        site_title={@config["site_title"] || @site.name}
        nav_links={@config["nav_links"] || []}
        current_path={@current_path}
        base_path={@base_path}
        search_controls_id={@search_payload[:root_id] || @search_payload["root_id"]}
        light={@page_action == :article}
      />

      <%= case @page_action do %>
        <% :home -> %>
          <.tx_home_page
            articles={@articles}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />

        <% :article -> %>
          <.tx_article_page
            articles={@articles}
            slug={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />

        <% :tag -> %>
          <.tx_tag_page
            articles={@articles}
            tag={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />
      <% end %>

      <.tx_footer
        site_title={@config["site_title"] || @site.name}
        footer_tagline={@config["footer_tagline"] || @config["site_tagline"] || @site.name}
        nav_links={@config["nav_links"] || []}
        footer_links={@config["footer_links"] || []}
        social_links={@config["social_links"] || []}
      />

      <.theme_search_modal theme="transact" search_payload={@search_payload} />
    </div>
    """
  end
end
