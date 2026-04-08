defmodule AutopublishAi.Repo.Migrations.MakeUsersPasswordHashNullable do
  use Ecto.Migration

  @spec change() :: :ok
  def change do
    alter table(:users) do
      modify(:password_hash, :text, null: true)
    end
  end
end
