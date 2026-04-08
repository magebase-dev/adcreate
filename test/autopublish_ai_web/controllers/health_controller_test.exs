defmodule AutopublishAiWeb.Api.HealthControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  defmodule RepoUnavailable do
    @spec query(String.t()) :: {:error, :db_down}
    def query("SELECT 1"), do: {:error, :db_down}
  end

  test "GET /api/health returns ok payload", %{conn: conn} do
    conn = get(conn, "/api/health")

    assert %{"status" => "ok", "app" => "AutoPublish AI"} = json_response(conn, 200)
  end

  test "GET /api/health returns a service unavailable payload when the repo check fails", %{
    conn: conn
  } do
    conn =
      conn
      |> Plug.Conn.put_private(:health_repo, RepoUnavailable)
      |> get("/api/health")

    assert %{"status" => "error", "app" => "AutoPublish AI"} = json_response(conn, 503)
  end
end
