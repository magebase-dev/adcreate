defmodule AutopublishAiWeb.Plugs.HelpCenterProxyPlug do
  @moduledoc false

  @behaviour Plug

  require Logger

  alias Plug.Conn

  @hop_by_hop_headers MapSet.new([
                        "connection",
                        "content-length",
                        "content-encoding",
                        "keep-alive",
                        "proxy-authenticate",
                        "proxy-authorization",
                        "te",
                        "trailer",
                        "transfer-encoding",
                        "upgrade"
                      ])

  @spec init(keyword()) :: keyword()
  def init(opts), do: opts

  @spec call(Conn.t(), keyword()) :: Conn.t()
  def call(%Conn{host: host} = conn, opts) do
    proxy_host = Keyword.fetch!(opts, :host)

    if host == proxy_host do
      proxy(conn, opts)
    else
      conn
    end
  end

  @spec proxy(Conn.t(), keyword()) :: Conn.t()
  defp proxy(conn, opts) do
    request = [
      method: request_method!(conn.method),
      url: request_url!(conn),
      headers: request_headers(conn, opts),
      redirect: false,
      retry: false,
      connect_options: [timeout: Keyword.get(opts, :connect_timeout, 5_000)],
      receive_timeout: Keyword.get(opts, :receive_timeout, 15_000)
    ]

    case Req.request(request) do
      {:ok, %Req.Response{} = response} ->
        forward_response(conn, response)

      {:error, reason} ->
        unavailable_response(conn, reason)
    end
  end

  @spec unavailable_response(Conn.t(), term()) :: Conn.t()
  defp unavailable_response(conn, reason) do
    Logger.error("[HelpCenterProxyPlug] upstream request failed",
      reason: inspect(reason),
      host: conn.host,
      path: conn.request_path
    )

    conn
    |> Conn.put_resp_header("content-type", "text/plain; charset=utf-8")
    |> Conn.put_resp_header("cache-control", "no-store")
    |> Conn.send_resp(503, "Help center is temporarily unavailable.")
    |> Conn.halt()
  end

  @spec forward_response(Conn.t(), Req.Response.t()) :: Conn.t()
  defp forward_response(conn, %Req.Response{} = response) do
    %{status: status, headers: headers, body: body} = Req.Response.to_map(response)

    conn
    |> put_response_headers(headers)
    |> Conn.send_resp(status, body || "")
    |> Conn.halt()
  end

  @spec put_response_headers(Conn.t(), list()) :: Conn.t()
  defp put_response_headers(conn, headers) do
    Enum.reduce(headers, conn, fn {header, value}, acc ->
      if hop_by_hop_header?(header) do
        acc
      else
        Conn.put_resp_header(acc, header, value)
      end
    end)
  end

  @spec request_headers(Conn.t(), keyword()) :: list()
  defp request_headers(conn, opts) do
    forwarded_host = Keyword.get(opts, :forwarded_host, "#{conn.host}:#{conn.port}")

    conn.req_headers
    |> Enum.reject(fn {header, _value} -> header == "host" end)
    |> then(fn headers ->
      [
        {"host", forwarded_host},
        {"x-forwarded-host", forwarded_host},
        {"x-forwarded-port", Integer.to_string(conn.port)},
        {"x-forwarded-proto", Atom.to_string(conn.scheme)}
        | headers
      ]
    end)
  end

  @spec request_url!(Conn.t()) :: String.t()
  defp request_url!(conn) do
    upstream_base_url =
      Application.fetch_env!(:autopublish_ai, :help_center_proxy)
      |> Keyword.fetch!(:upstream_base_url)
      |> String.trim_trailing("/")

    base = upstream_base_url <> conn.request_path

    case conn.query_string do
      "" -> base
      query_string -> base <> "?" <> query_string
    end
  end

  @spec request_method!(String.t()) :: atom()
  defp request_method!("GET"), do: :get
  defp request_method!("HEAD"), do: :head

  defp request_method!(method) do
    raise "help center proxy only supports GET and HEAD requests, got #{inspect(method)}"
  end

  @spec hop_by_hop_header?(String.t()) :: boolean()
  defp hop_by_hop_header?(header) do
    MapSet.member?(@hop_by_hop_headers, header)
  end
end
