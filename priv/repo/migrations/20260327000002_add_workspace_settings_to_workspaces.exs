defmodule AutopublishAi.Repo.Migrations.AddWorkspaceSettingsToWorkspaces do
  use Ecto.Migration

  def change do
    alter table(:workspaces) do
      add :settings, :map, null: false, default: %{}
    end
  end
end