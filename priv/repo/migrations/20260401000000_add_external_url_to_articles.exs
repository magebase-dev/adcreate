defmodule AutopublishAi.Repo.Migrations.AddExternalUrlToArticles do
  use Ecto.Migration

  @spec change() :: :ok
  def change do
    alter table(:articles) do
      add(:external_url, :text)
    end

    :ok
  end
end
