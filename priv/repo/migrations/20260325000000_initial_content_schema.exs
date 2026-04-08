defmodule AutopublishAi.Repo.Migrations.InitialContentSchema do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    execute("CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";")

    create table(:workspaces, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :name, :text, null: false
      add :slug, :text, null: false
      add :plan_key, :text, null: false, default: "free"

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:workspaces, [:slug])

    create table(:sites, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :name, :text, null: false
      add :primary_domain, :text, null: false
      add :cms_type, :text, null: false
      add :default_language, :text, null: false, default: "en"
      add :brand_voice, :text

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:sites, [:workspace_id, :primary_domain])

    create table(:articles, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :title, :text, null: false
      add :slug, :text, null: false
      add :status, :text, null: false, default: "draft"
      add :source_type, :text, null: false, default: "keyword"
      add :content_markdown, :text

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:articles, [:site_id, :slug])

    create table(:publish_jobs, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :article_id, references(:articles, type: :uuid, on_delete: :delete_all), null: false
      add :status, :text, null: false, default: "queued"
      add :target_provider, :text, null: false
      add :target_status, :text, null: false, default: "draft"
      add :external_post_id, :text
      add :external_url, :text

      timestamps(type: :utc_datetime_usec)
    end

    create index(:publish_jobs, [:article_id])
    :ok
  end

  @spec down() :: :ok
  def down do
    drop table(:publish_jobs)
    drop table(:articles)
    drop table(:sites)
    drop table(:workspaces)
    :ok
  end
end
