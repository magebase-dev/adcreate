defmodule AutopublishAiWeb.OrganicThemeController do
  @moduledoc "Server-rendered Organic theme preview pages with aggressive CDN caching."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Cache
  alias AutopublishAi.Themes
  alias AutopublishAiWeb.CacheHeaders
  alias AutopublishAiWeb.ThemeSearch
  alias AutopublishAiWeb.ThemePreviewSeo
  alias AutopublishAiWeb.SEO

  @spec preview(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def preview(conn, %{"site_id" => site_id} = params) do
    case Themes.get_site_with_theme(site_id) do
      {:ok, site} ->
        theme_assigns =
          Cache.fetch_layered(
            {:theme_preview, site.id, {"organic", conn.request_path}},
            :timer.minutes(2),
            distributed_ttl_ms(),
            fn -> build_theme_assigns(site, conn.request_path, params) end
          )

        meta = SEO.build_meta(theme_assigns, %{current_url: theme_assigns.canonical_url})

        conn
        |> CacheHeaders.put_public_headers(
          browser_ttl_ms: :timer.minutes(5),
          edge_ttl_ms: :timer.hours(24),
          stale_ttl_ms: :timer.hours(24 * 7),
          scope: "site:#{site.id}",
          tags: ["theme-preview", "theme-preview:organic", "site:#{site.id}"],
          version: theme_assigns.cache_version
        )
        |> render(:page, Map.merge(theme_assigns, %{theme_assigns: theme_assigns, meta: meta}))

      {:error, :not_found} ->
        raise "site not found: #{site_id}"
    end
  end

  @spec build_theme_assigns(map(), String.t(), map()) :: map()
  defp build_theme_assigns(site, request_path, params) do
    config = site.theme["config"]
    page_action = organic_page_key(request_path)
    current_path = theme_current_path(request_path, params)
    articles = Themes.list_published_articles(site.id, limit: 9)
    canonical_url = AutopublishAiWeb.Endpoint.url() <> request_path
    base_path = "/preview/#{site.slug}"

    seo_assigns =
      ThemePreviewSeo.build(
        "organic",
        page_action,
        current_path,
        site,
        config,
        articles,
        canonical_url
      )

    search_payload = ThemeSearch.build_payload("organic", site, config, articles, base_path)

    %{
      site: site,
      config: config,
      articles: articles,
      search_payload: search_payload,
      cache_version: preview_cache_version(site, articles),
      current_path: current_path,
      page_action: page_action,
      canonical_url: canonical_url
    }
    |> Map.merge(seo_assigns)
  end

  @spec preview_cache_version(map(), list()) :: String.t()
  defp preview_cache_version(site, articles) do
    [
      Map.get(site, :theme_cache_version)
      | Enum.map(articles, &timestamp_version(&1.updated_at || &1.published_at || &1.inserted_at))
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.max(fn -> "organic-v1" end)
  end

  @spec timestamp_version(DateTime.t() | NaiveDateTime.t() | nil) :: String.t() | nil
  defp timestamp_version(nil), do: nil
  defp timestamp_version(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)
  defp timestamp_version(%NaiveDateTime{} = datetime), do: NaiveDateTime.to_iso8601(datetime)

  @spec distributed_ttl_ms() :: pos_integer()
  defp distributed_ttl_ms do
    Application.fetch_env!(:autopublish_ai, :cache)[:distributed_ttl_ms]
  end

  @spec organic_page_key(String.t()) :: atom()
  defp organic_page_key(path) when is_binary(path) do
    cond do
      String.contains?(path, "/posts/") -> :article
      String.contains?(path, "/tags/") -> :tag
      true -> :home
    end
  end

  @spec theme_current_path(String.t(), map()) :: String.t()
  defp theme_current_path(request_path, _params), do: request_path
end
