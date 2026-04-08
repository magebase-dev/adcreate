defmodule AutopublishAiWeb.SitemapController do
  @moduledoc "Deterministic sitemap.xml for public routes and published articles."

  use AutopublishAiWeb, :controller

  import Ecto.Query

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Repo
  alias AutopublishAi.Cache
  alias AutopublishAiWeb.CacheHeaders
  alias AutopublishAiWeb.SEO
  alias AutopublishAiWeb.Endpoint

  @cache_ttl_ms :timer.minutes(15)

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    payload =
      Cache.fetch_layered(
        {:sitemap_xml},
        @cache_ttl_ms,
        distributed_ttl_ms(),
        &build_sitemap_payload/0
      )

    conn
    |> put_resp_content_type("application/xml")
    |> CacheHeaders.put_public_headers(
      browser_ttl_ms: 0,
      edge_ttl_ms: @cache_ttl_ms,
      stale_ttl_ms: :timer.hours(24),
      scope: "public:sitemap",
      tags: ["sitemap", "public"],
      version: payload.version
    )
    |> send_resp(200, payload.xml)
  end

  @spec build_sitemap_payload() :: map()
  defp build_sitemap_payload do
    base_url = public_base_url!()
    generated_at = DateTime.utc_now() |> DateTime.truncate(:second)
    article_entries = published_article_entries(base_url)

    entries =
      SEO.public_routes()
      |> Enum.map(&static_entry(base_url, &1, generated_at))
      |> Kernel.++(article_entries)

    %{
      xml: wrap_document(entries),
      version: sitemap_version(article_entries, generated_at)
    }
  end

  @spec published_article_entries(String.t()) :: [map()]
  defp published_article_entries(base_url) do
    Repo.all(
      from(article in Article,
        where: article.status == "published",
        order_by: [desc: article.published_at, desc: article.updated_at]
      )
    )
    |> Enum.map(fn article ->
      %{
        loc: "#{base_url}/blog/#{article.slug}",
        lastmod: article.published_at || article.updated_at,
        priority: 0.6
      }
    end)
  end

  @spec static_entry(String.t(), String.t(), DateTime.t()) :: map()
  defp static_entry(base_url, path, generated_at) do
    %{
      loc: "#{base_url}#{path}",
      lastmod: generated_at,
      priority: priority_for_path(path)
    }
  end

  @spec wrap_document([map()]) :: String.t()
  defp wrap_document(entries) do
    body = Enum.map_join(entries, "", &render_url/1)

    """
    <?xml version="1.0" encoding="UTF-8"?>
    <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
    #{body}
    </urlset>
    """
    |> String.trim()
  end

  @spec render_url(map()) :: String.t()
  defp render_url(%{loc: loc, lastmod: lastmod, priority: priority}) do
    "  <url><loc>#{xml_escape(loc)}</loc><lastmod>#{format_lastmod(lastmod)}</lastmod><priority>#{format_priority(priority)}</priority></url>\n"
  end

  @spec format_lastmod(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_lastmod(nil), do: ""
  defp format_lastmod(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)
  defp format_lastmod(%NaiveDateTime{} = datetime), do: NaiveDateTime.to_iso8601(datetime)

  @spec format_priority(number()) :: String.t()
  defp format_priority(priority) when is_float(priority),
    do: :erlang.float_to_binary(priority, decimals: 1)

  defp format_priority(priority) when is_integer(priority), do: format_priority(priority * 1.0)

  @spec priority_for_path(String.t()) :: float()
  defp priority_for_path("/"), do: 1.0
  defp priority_for_path("/blog"), do: 0.8

  defp priority_for_path(path)
       when path in [
              "/pricing",
              "/product-tour",
              "/ai-writer",
              "/auto-blogging",
              "/youtube-to-blog-post",
              "/ai-search-visibility",
              "/google-search-console",
              "/wordpress",
              "/shopify-ai-app",
              "/micro-tools",
              "/chatgpt-vs-autopublishai"
            ],
       do: 0.7

  defp priority_for_path(path) when path in ["/privacy-policy", "/term-of-use"], do: 0.3
  defp priority_for_path(_path), do: 0.6

  @spec xml_escape(String.t()) :: String.t()
  defp xml_escape(value) do
    value
    |> Phoenix.HTML.html_escape()
    |> Phoenix.HTML.safe_to_string()
  end

  @spec public_base_url!() :: String.t()
  defp public_base_url! do
    Endpoint.url()
    |> String.trim_trailing("/")
  end

  @spec sitemap_version([map()], DateTime.t()) :: String.t()
  defp sitemap_version([], generated_at), do: DateTime.to_iso8601(generated_at)

  defp sitemap_version(entries, generated_at) do
    entries
    |> Enum.map(&Map.get(&1, :lastmod))
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&format_lastmod_timestamp/1)
    |> Enum.max(fn -> DateTime.to_iso8601(generated_at) end)
  end

  @spec format_lastmod_timestamp(DateTime.t() | NaiveDateTime.t()) :: String.t()
  defp format_lastmod_timestamp(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)

  defp format_lastmod_timestamp(%NaiveDateTime{} = datetime),
    do: NaiveDateTime.to_iso8601(datetime)

  @spec distributed_ttl_ms() :: pos_integer()
  defp distributed_ttl_ms do
    Application.fetch_env!(:autopublish_ai, :cache)[:distributed_ttl_ms]
  end
end
