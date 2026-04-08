defmodule AutopublishAiWeb.RpcController do
  @moduledoc "AshTypescript RPC endpoints used by generated frontend clients."

  use AutopublishAiWeb, :controller

  @spec run(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def run(conn, params) do
    result = AshTypescript.Rpc.run_action(:autopublish_ai, conn, params)
    json(conn, result)
  end

  @spec validate(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def validate(conn, params) do
    result = AshTypescript.Rpc.validate_action(:autopublish_ai, conn, params)
    json(conn, result)
  end
end
