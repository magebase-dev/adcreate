defmodule AutopublishAiWeb.SessionAuth do
  @moduledoc "Shared browser and LiveView authentication helpers backed by SessionManager tokens."

  use AutopublishAiWeb, :verified_routes
  import Plug.Conn
  alias AutopublishAi.Auth.SessionManager

  @spec authenticate_conn(Plug.Conn.t()) :: Plug.Conn.t()
  def authenticate_conn(conn) do
    case session_token(conn) do
      token when is_binary(token) and token != "" ->
        case SessionManager.verify_and_rotate(token, session_metadata(conn)) do
          {:ok, context, rotated_token} ->
            conn
            |> put_session(:authenticated, true)
            |> put_session(:session_token, rotated_token)
            |> put_session(:user_id, context.user_id)
            |> put_session(:workspace_id, context.workspace_id)

          {:error, :invalid_session} ->
            unauthorized_conn(conn)
        end

      _ ->
        unauthorized_conn(conn)
    end
  end

  @spec on_mount(atom(), map(), map(), Phoenix.LiveView.Socket.t()) ::
          {:cont, Phoenix.LiveView.Socket.t()} | {:halt, Phoenix.LiveView.Socket.t()}
  def on_mount(:require_authenticated_session, _params, session, socket) do
    case session_token(session) do
      token when is_binary(token) and token != "" ->
        case SessionManager.verify(token) do
          {:ok, context} ->
            {:cont,
             socket
             |> Phoenix.Component.assign(:user_id, context.user_id)
             |> Phoenix.Component.assign(:workspace_id, context.workspace_id)
             |> Phoenix.Component.assign(:session_id, context.session_id)}

          {:error, :invalid_session} ->
            {:halt, Phoenix.LiveView.redirect(socket, to: "/auth")}
        end

      _ ->
        {:halt, Phoenix.LiveView.redirect(socket, to: "/auth")}
    end
  end

  @spec session_metadata(Plug.Conn.t()) :: keyword()
  def session_metadata(conn) do
    user_agent = get_req_header(conn, "user-agent") |> List.first()
    ip_address = conn.remote_ip |> :inet.ntoa() |> to_string()

    [user_agent: user_agent, ip_address: ip_address]
  end

  @spec session_token(Plug.Conn.t() | map()) :: String.t() | nil
  def session_token(%Plug.Conn{} = conn), do: get_session(conn, :session_token)

  def session_token(session) when is_map(session) do
    Map.get(session, "session_token") || Map.get(session, :session_token)
  end

  @spec unauthorized_conn(Plug.Conn.t()) :: Plug.Conn.t()
  defp unauthorized_conn(conn) do
    conn
    |> configure_session(drop: true)
    |> Phoenix.Controller.redirect(to: "/auth")
    |> halt()
  end
end
