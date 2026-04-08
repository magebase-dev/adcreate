defmodule AutopublishAi.Repo.Migrations.AddTeamInvitesTable do
  use Ecto.Migration

  def change do
    create table(:team_invites, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))

      add(:workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all),
        null: false
      )

      add(:email, :text, null: false)
      add(:role, :text, null: false)

      add(:invited_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all),
        null: false
      )

      add(:token_hash, :text, null: false)
      add(:expires_at, :utc_datetime_usec, null: false)
      add(:accepted_at, :utc_datetime_usec)
      add(:accepted_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all))

      timestamps(type: :utc_datetime_usec)
    end

    create index(:team_invites, [:workspace_id])
    create index(:team_invites, [:email])
    create unique_index(:team_invites, [:token_hash])
  end
end
