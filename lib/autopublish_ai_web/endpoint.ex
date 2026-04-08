defmodule AutopublishAiWeb.Endpoint do
  @moduledoc "Phoenix endpoint for HTTP and LiveView sockets."

  use Phoenix.Endpoint, otp_app: :autopublish_ai

  @session_options [
    store: :cookie,
    key: "_autopublish_ai_key",
    signing_salt: "7FmbO0qh"
  ]

  socket "/live", Phoenix.LiveView.Socket, websocket: [connect_info: [session: @session_options]]

  plug Plug.Static,
    at: "/",
    from: :autopublish_ai,
    gzip: false,
    only: AutopublishAiWeb.static_paths()

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
    plug Phoenix.Ecto.CheckRepoStatus, otp_app: :autopublish_ai
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library(),
    body_reader: {AutopublishAiWeb.RawBodyReader, :read_body, []}

  plug Plug.MethodOverride
  plug Plug.Head
  plug AutopublishAiWeb.Plugs.HelpCenterProxyPlug, host: "help.localhost"
  plug Plug.Session, @session_options
  plug AutopublishAiWeb.Router
end
