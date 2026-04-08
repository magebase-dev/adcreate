defmodule AutopublishAi.Repo.Migrations.AddSiteOnboardingBrandVectors do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    execute("CREATE EXTENSION IF NOT EXISTS vector")

    alter table(:sites) do
      add(:landing_page_url, :text)
      add(:onboarding_status, :text, null: false, default: "completed")
      add(:onboarding_completed_at, :utc_datetime_usec)
      add(:last_scraped_at, :utc_datetime_usec)
    end

    create table(:site_brand_documents, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false)
      add(:source_url, :text, null: false)
      add(:page_title, :text)
      add(:source_html, :text)
      add(:content_markdown, :text, null: false)
      add(:content_text, :text, null: false)
      add(:status, :text, null: false, default: "embedded")
      add(:chunk_count, :integer, null: false, default: 0)
      add(:scraped_at, :utc_datetime_usec, null: false)
      add(:embedded_at, :utc_datetime_usec)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:site_brand_documents, [:site_id])

    create table(:site_brand_embeddings, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false)

      add(
        :site_brand_document_id,
        references(:site_brand_documents, type: :uuid, on_delete: :delete_all),
        null: false
      )

      add(:chunk_index, :integer, null: false)
      add(:content_text, :text, null: false)
      add(:token_count, :integer, null: false, default: 0)
      add(:embedding, :vector, size: 3072, null: false)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:site_brand_embeddings, [:site_id])
    create unique_index(:site_brand_embeddings, [:site_brand_document_id, :chunk_index])

    alter table(:keyword_research_rows) do
      add(:page_number, :integer, null: false, default: 1)
    end

    create index(:keyword_research_rows, [:site_id, :page_number])
  end

  @spec down() :: :ok
  def down do
    drop(index(:keyword_research_rows, [:site_id, :page_number]))

    alter table(:keyword_research_rows) do
      remove(:page_number)
    end

    drop(table(:site_brand_embeddings))
    drop(table(:site_brand_documents))

    alter table(:sites) do
      remove(:last_scraped_at)
      remove(:onboarding_completed_at)
      remove(:onboarding_status)
      remove(:landing_page_url)
    end
  end
end
