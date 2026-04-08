defmodule AutopublishAiWeb.PublicController do
  @moduledoc "Server-rendered marketing pages with CDN-friendly cache headers."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Cache
  alias AutopublishAiWeb.CacheHeaders
  alias AutopublishAiWeb.Locale
  alias AutopublishAiWeb.OgImage
  alias AutopublishAiWeb.PublicPageHTML
  alias AutopublishAiWeb.SEO

  @public_page_cache_version "public-page-v7"

  @spec authors(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def authors(conn, _params) do
    conn
    |> Plug.Conn.put_resp_header("cdn-cache-control", "no-store")
    |> Plug.Conn.put_resp_header("surrogate-control", "no-store")
    |> Plug.Conn.put_status(:not_implemented)
    |> Phoenix.Controller.text("not_implemented")
  end

  @spec page(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def page(conn, params) do
    page_key = public_page_key(conn.request_path)
    current_url = public_current_url(conn.request_path)

    page_assigns =
      Cache.fetch_local(
        :public,
        {:public_page, @public_page_cache_version, page_key, conn.host, conn.request_path},
        :timer.minutes(15),
        fn ->
          PublicPageHTML.build_assigns(page_key, params)
          |> Map.put(:canonical_url, current_url)
        end
      )

    page_assigns = Map.put(page_assigns, :og_image, OgImage.public_url(page_assigns))

    meta =
      SEO.build_meta(page_assigns, %{
        current_url: current_url,
        robots: onboarding_robots(page_key),
        lang: Locale.current_locale()
      })

    conn
    |> CacheHeaders.put_public_headers(
      browser_ttl_ms: :timer.minutes(5),
      edge_ttl_ms: :timer.hours(24),
      stale_ttl_ms: :timer.hours(24 * 7),
      scope: "public:#{page_key}",
      tags: ["marketing", "marketing:#{page_key}"],
      version: @public_page_cache_version
    )
    |> render(:page, Map.merge(page_assigns, %{page_assigns: page_assigns, meta: meta}))
  end

  @spec public_page_key(String.t()) :: atom()
  defp public_page_key("/"), do: :landing
  defp public_page_key("/blogs-hosting"), do: :blogs_hosting
  defp public_page_key("/pricing"), do: :pricing
  defp public_page_key("/product-tour"), do: :product_tour
  defp public_page_key("/themes"), do: :themes
  defp public_page_key("/ai-writer"), do: :ai_writer
  defp public_page_key("/auto-blogging"), do: :auto_blogging
  defp public_page_key("/youtube-to-blog-post"), do: :youtube_to_blog_post
  defp public_page_key("/ai-search-visibility"), do: :ai_search_visibility
  defp public_page_key("/google-search-console"), do: :google_search_console
  defp public_page_key("/wordpress"), do: :wordpress
  defp public_page_key("/shopify-ai-app"), do: :shopify_ai_app
  defp public_page_key("/micro-tools"), do: :micro_tools
  defp public_page_key("/blog"), do: :blog_index
  defp public_page_key("/chatgpt-vs-autopublishai"), do: :comparison_chatgpt
  defp public_page_key("/privacy-policy"), do: :privacy_policy
  defp public_page_key("/term-of-use"), do: :term_of_use
  defp public_page_key("/onboarding"), do: :onboarding

  defp public_page_key(path) when is_binary(path) do
    cond do
      String.starts_with?(path, "/micro-tools/") -> :micro_tool_detail
      String.starts_with?(path, "/blog/") -> :blog_post
      true -> raise("unexpected public route: #{path}")
    end
  end

  defp public_page_key(path), do: raise("unexpected public route: #{path}")

  @spec public_current_url(String.t()) :: String.t()
  defp public_current_url(request_path) do
    AutopublishAiWeb.Endpoint.url()
    |> String.trim_trailing("/")
    |> Kernel.<>(request_path)
  end

  @spec onboarding_robots(atom()) :: String.t() | nil
  defp onboarding_robots(:onboarding), do: "noindex, nofollow"
  defp onboarding_robots(_page_key), do: nil
end
