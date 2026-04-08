defmodule AutopublishAiWeb.ManagedBlogController do
  @moduledoc "Server-rendered managed blog pages served from site subdomains."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Cache
  alias AutopublishAi.Themes
  alias AutopublishAiWeb.CacheHeaders
  alias AutopublishAiWeb.SEO
  alias AutopublishAiWeb.ThemePreviewSeo
  alias AutopublishAiWeb.ThemeSearch

  @spec article(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def article(conn, %{"slug" => _slug}) do
    render_managed_site(conn)
  end

  @spec tag(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def tag(conn, %{"tag" => _tag}) do
    render_managed_site(conn)
  end

  @spec render_managed_site(Plug.Conn.t()) :: Plug.Conn.t()
  defp render_managed_site(conn) do
    site_slug = managed_site_slug!(conn.host)

    case Themes.get_site_with_theme(site_slug) do
      {:ok, site} ->
        theme_assigns =
          Cache.fetch_layered(
            {:theme_preview, site.id, {"managed", conn.request_path}},
            :timer.minutes(2),
            distributed_ttl_ms(),
            fn -> build_theme_assigns(site, conn) end
          )

        meta = SEO.build_meta(theme_assigns, %{current_url: theme_assigns.canonical_url})

        conn
        |> CacheHeaders.put_public_headers(
          browser_ttl_ms: :timer.minutes(5),
          edge_ttl_ms: :timer.hours(24),
          stale_ttl_ms: :timer.hours(24 * 7),
          scope: "site:#{site.id}",
          tags: ["theme-preview", "theme-preview:managed", "site:#{site.id}"],
          version: theme_assigns.cache_version
        )
        |> render(:page, Map.merge(theme_assigns, %{theme_assigns: theme_assigns, meta: meta}))

      {:error, :not_found} ->
        raise "site not found: #{site_slug}"
    end
  end

  @spec build_theme_assigns(map(), Plug.Conn.t()) :: map()
  defp build_theme_assigns(site, conn) do
    config = site.theme["config"]
    theme_slug = Map.get(site.theme, "theme_slug") || "organic"
    page_action = managed_page_key(conn.request_path)
    current_path = conn.request_path
    current_url = Plug.Conn.request_url(conn)
    articles = Themes.list_published_articles(site.id, limit: 9)

    seo_assigns =
      ThemePreviewSeo.build(
        theme_slug,
        page_action,
        current_path,
        site,
        config,
        articles,
        current_url
      )

    search_payload = ThemeSearch.build_payload(theme_slug, site, config, articles, "")

    %{
      site: site,
      config: config,
      articles: articles,
      search_payload: search_payload,
      cache_version: preview_cache_version(site, articles),
      current_path: current_path,
      page_action: page_action,
      canonical_url: current_url,
      active_tab: Map.get(conn.query_params, "tab", "latest")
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
    |> Enum.max(fn -> "managed-v1" end)
  end

  @spec timestamp_version(DateTime.t() | NaiveDateTime.t() | nil) :: String.t() | nil
  defp timestamp_version(nil), do: nil
  defp timestamp_version(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)
  defp timestamp_version(%NaiveDateTime{} = datetime), do: NaiveDateTime.to_iso8601(datetime)

  @spec managed_site_slug!(String.t()) :: String.t()
  defp managed_site_slug!(host) when is_binary(host) do
    case String.split(host, ".", parts: 2) do
      [slug, suffix] when slug != "" and suffix != "" -> slug
      _ -> raise "site not found: #{host}"
    end
  end

  @spec managed_page_key(String.t()) :: atom()
  defp managed_page_key(path) when is_binary(path) do
    cond do
      String.contains?(path, "/posts/") -> :article
      String.contains?(path, "/tags/") -> :tag
      true -> :home
    end
  end

  @spec distributed_ttl_ms() :: pos_integer()
  defp distributed_ttl_ms do
    Application.fetch_env!(:autopublish_ai, :cache)[:distributed_ttl_ms]
  end
end
