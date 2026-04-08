defmodule AutopublishAi.Repo.Migrations.AddObanJobsTable do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    Oban.Migrations.up()
    :ok
  end

  @spec down() :: :ok
  def down do
    Oban.Migrations.down()
    :ok
  end
end