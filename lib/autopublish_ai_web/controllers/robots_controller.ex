defmodule AutopublishAiWeb.RobotsController do
  @moduledoc "Deterministic robots.txt for public crawling and sitemap discovery."

  use AutopublishAiWeb, :controller

  alias AutopublishAiWeb.Endpoint

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    body =
      """
      User-agent: *
      Allow: /
      Sitemap: #{Endpoint.url()}/sitemap.xml
      """
      |> String.trim_trailing()

    conn
    |> put_resp_content_type("text/plain")
    |> put_resp_header("cache-control", "public, max-age=3600, s-maxage=86400")
    |> send_resp(200, body)
  end
end
