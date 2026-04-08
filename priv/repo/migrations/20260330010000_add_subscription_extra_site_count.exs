defmodule AutopublishAi.Repo.Migrations.AddSubscriptionExtraSiteCount do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    alter table(:subscriptions) do
      add(:extra_site_count, :integer, null: false, default: 0)
    end

    :ok
  end

  @spec down() :: :ok
  def down do
    alter table(:subscriptions) do
      remove(:extra_site_count)
    end

    :ok
  end
end
