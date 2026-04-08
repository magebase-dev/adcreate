defmodule AutopublishAi.Repo.Migrations.AddEmailDeliveriesTable do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    create index(:email_deliveries, [:template_key, :user_id])

    :ok
  end

  @spec down() :: :ok
  def down do
    drop(index(:email_deliveries, [:template_key, :user_id]))
    :ok
  end
end
