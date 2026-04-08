defmodule AutopublishAiWeb.Plugs.RequireAuthPlug do
  @moduledoc "Simple route-level guard for dashboard LiveViews."

  @behaviour Plug

  alias AutopublishAiWeb.SessionAuth

  @impl true
  @spec init(keyword()) :: keyword()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  def call(conn, _opts) do
    SessionAuth.authenticate_conn(conn)
  end
end
