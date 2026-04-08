defmodule AutopublishAiWeb.Themes.BruteThemeHTML do
  @moduledoc """
  Server-rendered helper components for the Brute blog theme preview.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.Components.BruteTheme
  import AutopublishAiWeb.Components.ThemeSearch

  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    base_path =
      if String.starts_with?(assigns.current_path || "", "/preview/") do
        "/preview/brute/#{assigns.site.slug}"
      else
        ""
      end

    assigns =
      assigns
      |> Map.put(:base_path, base_path)
      |> Map.put(
        :theme_modifier,
        if(assigns.page_action == :home, do: "", else: "brute-theme--light")
      )

    ~H"""
    <div class={["brute-theme", @theme_modifier]}>
      <div class="bt-preview-banner">
        <span>
          Previewing <strong>{@config["site_title"]}</strong> · Brute theme ·
          <a href={~p"/dashboard/sites"}>← Back to Dashboard</a>
        </span>
      </div>

      <.bt_navbar
        site_title={@config["site_title"] || @site.name}
        nav_links={@config["nav_links"] || []}
        current_path={@current_path}
        base_path={@base_path}
        search_controls_id={@search_payload[:root_id] || @search_payload["root_id"]}
      />

      <%= case @page_action do %>
        <% :home -> %>
          <.bt_home_page
            articles={@articles}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />

        <% :article -> %>
          <.bt_article_page
            articles={@articles}
            slug={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />

        <% :tag -> %>
          <.bt_tag_page
            articles={@articles}
            tag={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            config={@config}
            base_path={@base_path}
          />
      <% end %>

      <.bt_footer
        site_title={@config["site_title"] || @site.name}
        footer_tagline={@config["footer_tagline"] || @config["site_tagline"] || @site.name}
        nav_links={@config["nav_links"] || []}
        footer_links={@config["footer_links"] || []}
        social_links={@config["social_links"] || []}
      />

      <.theme_search_modal theme="brute" search_payload={@search_payload} />
    </div>
    """
  end
end
