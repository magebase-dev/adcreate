defmodule AutopublishAiWeb.CacheHeaders do
  @moduledoc false

  import Plug.Conn

  @spec put_public_headers(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  def put_public_headers(conn, opts) do
    browser_ttl_ms = Keyword.fetch!(opts, :browser_ttl_ms)
    edge_ttl_ms = Keyword.fetch!(opts, :edge_ttl_ms)
    stale_ttl_ms = Keyword.fetch!(opts, :stale_ttl_ms)
    stale_if_error_ttl_ms = Keyword.get(opts, :stale_if_error_ttl_ms, stale_ttl_ms)
    scope = Keyword.fetch!(opts, :scope)
    version = Keyword.get(opts, :version, "v1")

    surrogate_key =
      ([scope] ++ Keyword.get(opts, :tags, []))
      |> Enum.uniq()
      |> Enum.join(" ")

    cache_control =
      "public, max-age=#{seconds(browser_ttl_ms)}, s-maxage=#{seconds(edge_ttl_ms)}, " <>
        "stale-while-revalidate=#{seconds(stale_ttl_ms)}, " <>
        "stale-if-error=#{seconds(stale_if_error_ttl_ms)}"

    surrogate_control =
      "public, max-age=#{seconds(edge_ttl_ms)}, " <>
        "stale-while-revalidate=#{seconds(stale_ttl_ms)}, " <>
        "stale-if-error=#{seconds(stale_if_error_ttl_ms)}"

    conn
    |> put_resp_header("cache-control", cache_control)
    |> put_resp_header("cdn-cache-control", cache_control)
    |> put_resp_header("surrogate-control", surrogate_control)
    |> put_resp_header("surrogate-key", surrogate_key)
    |> put_resp_header("x-autopublish-cache-scope", scope)
    |> put_resp_header("x-autopublish-cache-version", version)
  end

  @spec seconds(non_neg_integer()) :: non_neg_integer()
  defp seconds(milliseconds) when is_integer(milliseconds) and milliseconds >= 0 do
    div(milliseconds, 1_000)
  end
end
