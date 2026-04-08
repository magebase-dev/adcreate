defmodule AutopublishAiWeb.ManagedBlogHTML do
  @moduledoc false

  use AutopublishAiWeb, :html

  embed_templates "managed_blog_html/*"

  @spec render_theme(map()) :: String.t()
  def render_theme(assigns) do
    site = Map.get(assigns, :site, %{})
    theme = Map.get(site, :theme, %{})

    rendered =
      case Map.get(theme, "theme_slug") do
        "highway" -> AutopublishAiWeb.Themes.HighwayThemeHTML.render(assigns)
        "brute" -> AutopublishAiWeb.Themes.BruteThemeHTML.render(assigns)
        "transact" -> AutopublishAiWeb.Themes.TransactThemeHTML.render(assigns)
        "groovy" -> AutopublishAiWeb.Themes.GroovyThemeHTML.render(assigns)
        _ -> AutopublishAiWeb.Themes.OrganicThemeHTML.render(assigns)
      end

    rendered
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
  end
end
