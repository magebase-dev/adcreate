defmodule AutopublishAiWeb.ConnCase do
  @moduledoc "Test case to be used by tests requiring a connection."

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint AutopublishAiWeb.Endpoint

      use AutopublishAiWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import AutopublishAiWeb.ConnCase
    end
  end

  setup tags do
    AutopublishAi.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
