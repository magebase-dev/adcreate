defmodule AutopublishAi.Release do
  @moduledoc "Release tasks for migrations in Fly deploy pipelines."

  @app :autopublish_ai

  @spec migrate() :: :ok
  def migrate do
    load_app()

    Enum.each(repos(), fn repo ->
      {:ok, _migrated, _apps} =
        Ecto.Migrator.with_repo(repo, fn repo ->
          Ecto.Migrator.run(repo, :up, all: true)
        end)
    end)

    :ok
  end

  @spec rollback(module(), pos_integer()) :: :ok
  def rollback(repo, version) do
    load_app()

    {:ok, _migrated, _apps} =
      Ecto.Migrator.with_repo(repo, fn repo ->
        Ecto.Migrator.run(repo, :down, to: version)
      end)

    :ok
  end

  @spec load_app() :: :ok
  defp load_app do
    Application.load(@app)
  end

  @spec repos() :: [module()]
  defp repos do
    Application.fetch_env!(@app, :ecto_repos)
  end
end
