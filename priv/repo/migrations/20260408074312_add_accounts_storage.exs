defmodule AutopublishAi.Repo.Migrations.AddAccountsStorage do
  @moduledoc false

  use Ecto.Migration

  def up do
    alter table(:sites) do
      add(:archived_at, :utc_datetime_usec)
      add(:encrypted_brand_voice, :binary)
    end

    create table(:storage_blobs, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:key, :text, null: false)
      add(:filename, :text, null: false)
      add(:content_type, :text)
      add(:byte_size, :bigint)
      add(:checksum, :text)
      add(:service_name, :text, null: false)
      add(:service_opts, :map, default: %{})
      add(:metadata, :map, default: %{})
      add(:analyzers, :map, default: %{})
      add(:pending_purge, :boolean, null: false, default: false)
      add(:pending_analyzers, :boolean, null: false, default: false)
      add(:pending_variants, :boolean, null: false, default: false)
      add(:variant_of_blob_id, references(:storage_blobs, type: :uuid, on_delete: :nilify_all))
      add(:variant_name, :text)
      add(:variant_digest, :text)
    end

    create table(:storage_attachments, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:name, :text, null: false)
      add(:blob_id, references(:storage_blobs, type: :uuid, on_delete: :delete_all), null: false)
      add(:article_id, references(:articles, type: :uuid, on_delete: :delete_all))
    end

    alter table(:articles) do
      add(:archived_at, :utc_datetime_usec)
    end
  end

  def down do
    alter table(:articles) do
      remove(:archived_at)
    end

    drop(table(:storage_attachments))
    drop(table(:storage_blobs))

    alter table(:sites) do
      remove(:encrypted_brand_voice)
      remove(:archived_at)
    end
  end
end
