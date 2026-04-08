defmodule AutopublishAiWeb.Themes.GroovyThemeHTML do
  @moduledoc """
  Server-rendered helper for the Groovy blog theme preview.

  Dispatches to page-level components based on @page_action.
  Works for both the preview controller route and the managed-blog subdomain route.
  """

  use AutopublishAiWeb, :html

  import AutopublishAiWeb.Components.GroovyTheme

  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    base_path =
      if String.starts_with?(assigns.current_path || "", "/preview/") do
        "/preview/groovy/#{assigns.site.slug}"
      else
        ""
      end

    assigns = Map.put(assigns, :base_path, base_path)

    ~H"""
    <div class="gv-preview-banner">
      📋 Previewing <strong>{@config["site_title"] || @site.name}</strong>.
      <a href={~p"/dashboard/sites"}>← Back to Dashboard</a>
    </div>
    <div class="groovy-theme groovy-theme--with-banner">
      <%= case @page_action do %>
        <% :home -> %>
          <.gv_home_page
            articles={@articles}
            site_title={@config["site_title"] || @site.name}
            site_id={@site.slug}
            config={@config}
            search_payload={@search_payload}
            current_path={@current_path}
            base_path={@base_path}
          />
        <% :article -> %>
          <.gv_article_page
            articles={@articles}
            slug={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            site_id={@site.slug}
            config={@config}
            search_payload={@search_payload}
            current_path={@current_path}
            base_path={@base_path}
          />
        <% :tag -> %>
          <.gv_tag_page
            articles={@articles}
            tag={@current_path |> String.split("/") |> List.last()}
            site_title={@config["site_title"] || @site.name}
            site_id={@site.slug}
            config={@config}
            search_payload={@search_payload}
            current_path={@current_path}
            base_path={@base_path}
          />
      <% end %>
    </div>
    """
  end
end
