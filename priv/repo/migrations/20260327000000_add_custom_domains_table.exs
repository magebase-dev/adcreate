defmodule AutopublishAi.Repo.Migrations.AddCustomDomainsTable do
  use Ecto.Migration

  def change do
    create table(:custom_domains, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false
      add :workspace_id, :uuid, null: false
      add :tenant, :string, null: false
      add :site_id, :uuid, null: false
      add :domain, :string, null: false
      add :status, :string, null: false, default: "pending"
      add :verification_token, :string
      add :dns_provider, :string
      add :cloudflare_zone_id, :binary
      add :dns_record_id, :string
      add :ssl_status, :string, default: "pending"
      add :verified_at, :utc_datetime_usec
      add :archived_at, :utc_datetime_usec
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:custom_domains, [:domain], where: "archived_at IS NULL")
    create unique_index(:custom_domains, [:site_id, :domain], where: "archived_at IS NULL")
    create index(:custom_domains, [:workspace_id])
    create index(:custom_domains, [:site_id])
  end
end
