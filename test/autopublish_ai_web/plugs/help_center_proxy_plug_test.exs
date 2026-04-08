defmodule AutopublishAiWeb.Plugs.HelpCenterProxyPlugTest do
  use AutopublishAiWeb.ConnCase, async: false

  import Plug.Conn

  defmodule UpstreamPlug do
    @moduledoc false

    import Plug.Conn

    @spec init(keyword()) :: keyword()
    def init(opts), do: opts

    @spec call(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
    def call(conn, _opts) do
      case conn.request_path do
        "/redirect" ->
          conn
          |> put_resp_header("location", "/en/docs/dashboard/overview")
          |> send_resp(302, "redirecting")

        "/missing" ->
          send_resp(conn, 404, "missing from upstream")

        _ ->
          forwarded_host =
            conn
            |> get_req_header("x-forwarded-host")
            |> List.first() ||
              ""

          body =
            [
              "method=#{conn.method}",
              "host=#{conn.host}",
              "forwarded_host=#{forwarded_host}",
              "path=#{conn.request_path}",
              "query=#{conn.query_string}"
            ]
            |> Enum.join("\n")

          conn
          |> put_resp_header("content-type", "text/plain; charset=utf-8")
          |> send_resp(200, body)
      end
    end
  end

  setup do
    previous_proxy_config = Application.get_env(:autopublish_ai, :help_center_proxy)

    on_exit(fn ->
      case previous_proxy_config do
        nil -> Application.delete_env(:autopublish_ai, :help_center_proxy)
        config -> Application.put_env(:autopublish_ai, :help_center_proxy, config)
      end
    end)

    {:ok, conn: build_conn()}
  end

  test "help.localhost requests are proxied to the upstream help center", %{conn: conn} do
    upstream_port = start_upstream!()

    Application.put_env(:autopublish_ai, :help_center_proxy,
      host: "help.localhost",
      upstream_base_url: "http://127.0.0.1:#{upstream_port}"
    )

    conn = %{conn | host: "help.localhost", port: 4000}

    proxied_conn = get(conn, "/docs/dashboard/overview?tab=latest")

    response_body = response(proxied_conn, 200)

    assert response_body ==
             "method=GET\nhost=help.localhost\nforwarded_host=help.localhost:4000\npath=/docs/dashboard/overview\nquery=tab=latest"
  end

  test "help.localhost preserves upstream redirects and errors", %{conn: conn} do
    upstream_port = start_upstream!()

    Application.put_env(:autopublish_ai, :help_center_proxy,
      host: "help.localhost",
      upstream_base_url: "http://127.0.0.1:#{upstream_port}"
    )

    conn = %{conn | host: "help.localhost", port: 4000}

    redirect_conn = get(conn, "/redirect")
    assert redirect_conn.status == 302
    assert get_resp_header(redirect_conn, "location") == ["/en/docs/dashboard/overview"]

    missing_conn = get(conn, "/missing")
    assert missing_conn.status == 404
    assert response(missing_conn, 404) == "missing from upstream"
  end

  test "help.localhost returns a 503 when the upstream is unavailable", %{conn: conn} do
    Application.put_env(:autopublish_ai, :help_center_proxy,
      host: "help.localhost",
      upstream_base_url: "http://127.0.0.1:1"
    )

    conn = %{conn | host: "help.localhost", port: 4000}

    unavailable_conn = get(conn, "/docs/dashboard/overview")

    assert unavailable_conn.status == 503
    assert response(unavailable_conn, 503) == "Help center is temporarily unavailable."
  end

  test "normal Phoenix hosts still render the landing page", %{conn: conn} do
    html = conn |> get("/") |> html_response(200)

    assert html =~ "AutoPublish AI"
    refute html =~ "missing from upstream"
  end

  @spec start_upstream!() :: non_neg_integer()
  defp start_upstream! do
    listener_pid =
      start_supervised!(
        Bandit.child_spec(
          plug: UpstreamPlug,
          ip: {127, 0, 0, 1},
          port: 0
        )
      )

    {:ok, {_address, port}} = ThousandIsland.listener_info(listener_pid)
    port
  end
end
