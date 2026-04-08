defmodule AutopublishAi.Repo.Migrations.AddBulkGenerationJobIdToArticles do
  use Ecto.Migration

  @spec change() :: :ok
  def change do
    alter table(:articles) do
      add(:bulk_generation_job_id, :uuid)
    end

    create index(:articles, [:bulk_generation_job_id])

    :ok
  end
end
