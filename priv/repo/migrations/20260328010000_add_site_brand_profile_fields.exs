defmodule AutopublishAi.Repo.Migrations.AddSiteBrandProfileFields do
  use Ecto.Migration

  def up do
    alter table(:sites) do
      add(:brand_name, :text)
      add(:brand_overview, :text)
      add(:key_features, :text)
      add(:brand_source_url, :text)
    end
  end

  def down do
    alter table(:sites) do
      remove(:brand_source_url)
      remove(:key_features)
      remove(:brand_overview)
      remove(:brand_name)
    end
  end
end
