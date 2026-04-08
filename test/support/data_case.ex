defmodule AutopublishAi.DataCase do
  @moduledoc "This module sets up aliases and imports for database tests."

  use ExUnit.CaseTemplate

  using do
    quote do
      alias AutopublishAi.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import AutopublishAi.DataCase
    end
  end

  setup tags do
    AutopublishAi.DataCase.setup_sandbox(tags)
    :ok
  end

  @spec setup_sandbox(map()) :: :ok
  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(AutopublishAi.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
    :ok
  end
end
