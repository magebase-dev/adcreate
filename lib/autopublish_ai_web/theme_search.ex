defmodule AutopublishAiWeb.ThemeSearch do
  @moduledoc """
  Static search payload helpers for the preview blog themes.
  """

  alias AutopublishAi.Api.Models.Site

  @type article_like :: %{
          required(:slug) => String.t(),
          required(:title) => String.t(),
          optional(:meta_description) => String.t() | nil,
          optional(:content_markdown) => String.t() | nil
        }

  @spec build_payload(String.t(), Site.t() | map(), map(), [article_like()], String.t()) :: map()
  def build_payload(theme_slug, site, config, articles, base_path) do
    normalized_base_path = normalize_base_path(base_path)
    theme_label = String.capitalize(theme_slug)
    site_title = Map.get(config, "site_title") || Map.get(site, :name) || theme_label
    site_tagline = Map.get(config, "site_tagline") || site_title
    nav_links = Map.get(config, "nav_links", [])

    %{
      index_name: "#{theme_slug}-#{Map.get(site, :slug)}",
      theme: theme_slug,
      theme_label: theme_label,
      title: "Search #{theme_label} articles",
      subtitle: "Search the preview, article titles, and navigation links.",
      placeholder: "Search articles...",
      root_id: "theme-search-#{theme_slug}-#{Map.get(site, :slug)}",
      records:
        [
          home_record(normalized_base_path, site_title, site_tagline, config),
          nav_link_records(nav_links),
          article_records(normalized_base_path, articles, site_title)
        ]
        |> List.flatten()
        |> Enum.reject(&is_nil/1)
    }
  end

  @spec safe_json(term()) :: String.t()
  def safe_json(value) do
    value
    |> Jason.encode!()
    |> String.replace("</", "<\\/")
  end

  @spec home_record(String.t(), String.t(), String.t(), map()) :: map()
  defp home_record(base_path, site_title, site_tagline, config) do
    hero_title = Map.get(config, "hero_title", site_title)
    hero_subtitle = Map.get(config, "hero_subtitle", site_tagline)
    home_url = if base_path == "", do: "/", else: base_path

    %{
      objectID: "home:#{base_path}",
      title: site_title,
      description: site_tagline,
      url: home_url,
      section: "Home",
      kind: "home",
      content: Enum.join([site_title, site_tagline, hero_title, hero_subtitle], " ")
    }
  end

  @spec nav_link_records(list()) :: [map()]
  defp nav_link_records(nav_links) when is_list(nav_links) do
    nav_links
    |> Enum.flat_map(fn link ->
      label = Map.get(link, "label", "")
      href = Map.get(link, "href", "")

      if blank?(label) or blank?(href) or href == "#" do
        []
      else
        [
          %{
            objectID: "nav:#{slugify(label)}:#{href}",
            title: label,
            description: "Navigate to #{label}",
            url: href,
            section: "Topic",
            kind: "page",
            content: Enum.join([label, href], " ")
          }
        ]
      end
    end)
  end

  @spec article_records(String.t(), [article_like()], String.t()) :: [map()]
  defp article_records(base_path, articles, site_title) when is_list(articles) do
    Enum.map(articles, fn article ->
      description =
        Map.get(article, :meta_description) ||
          Map.get(article, "meta_description") ||
          Map.get(article, :title) ||
          Map.get(article, "title") ||
          ""

      title = Map.get(article, :title) || Map.get(article, "title") || ""
      slug = Map.get(article, :slug) || Map.get(article, "slug") || ""
      content = Map.get(article, :content_markdown) || Map.get(article, "content_markdown") || ""

      %{
        objectID: "article:#{slug}",
        title: title,
        description: description,
        url: "#{base_path}/posts/#{slug}",
        section: "Article",
        kind: "article",
        content: Enum.join([site_title, title, description, content], " ")
      }
    end)
  end

  @spec normalize_base_path(String.t()) :: String.t()
  defp normalize_base_path(path) when is_binary(path) do
    String.trim_trailing(path, "/")
  end

  defp blank?(value) when is_nil(value), do: true
  defp blank?(value) when is_binary(value), do: String.trim(value) == ""
  defp blank?(_), do: false

  @spec slugify(String.t()) :: String.t()
  defp slugify(value) do
    value
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/u, "-")
    |> String.trim("-")
  end
end
