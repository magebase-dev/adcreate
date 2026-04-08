defmodule AutopublishAi.Repo do
  @moduledoc "AshPostgres repository backed by Supabase Postgres."

  use AshPostgres.Repo,
    otp_app: :autopublish_ai,
    warn_on_missing_ash_functions?: false

  @impl true
  @spec min_pg_version() :: Version.t()
  def min_pg_version do
    %Version{major: 16, minor: 0, patch: 0}
  end
end
