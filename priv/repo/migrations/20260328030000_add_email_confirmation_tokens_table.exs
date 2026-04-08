defmodule AutopublishAi.Repo.Migrations.AddEmailConfirmationTokensTable do
  use Ecto.Migration

  def change do
    create table(:email_confirmation_tokens, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false)
      add(:token_hash, :text, null: false)
      add(:expires_at, :utc_datetime_usec, null: false)
      add(:used_at, :utc_datetime_usec)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:email_confirmation_tokens, [:token_hash])
    create index(:email_confirmation_tokens, [:user_id])
  end
end
