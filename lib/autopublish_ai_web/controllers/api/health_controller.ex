defmodule AutopublishAiWeb.Api.HealthController do
  @moduledoc "Liveness/readiness endpoint for CI and runtime probes."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Repo

  require Logger

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    repo = Map.get(conn.private, :health_repo, Repo)

    case repo.query("SELECT 1") do
      {:ok, _result} ->
        json(conn, %{
          status: "ok",
          app: AutopublishAi.app_name(),
          timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
        })

      {:error, _error} ->
        Logger.error("[HealthController] database readiness check failed")

        conn
        |> put_status(:service_unavailable)
        |> json(%{
          status: "error",
          app: AutopublishAi.app_name(),
          timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
        })
    end
  end
end
