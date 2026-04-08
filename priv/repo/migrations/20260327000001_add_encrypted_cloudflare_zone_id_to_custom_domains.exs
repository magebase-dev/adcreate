defmodule AutopublishAi.Repo.Migrations.AddEncryptedCloudflareZoneIdToCustomDomains do
  use Ecto.Migration

  def change do
    alter table(:custom_domains) do
      add :encrypted_cloudflare_zone_id, :binary
    end
  end
end
