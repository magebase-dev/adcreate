defmodule AutopublishAi.Repo.Migrations.AddArticleVisualPreferences do
  use Ecto.Migration

  def change do
    alter table(:articles) do
      add(:images_per_article, :integer, null: false, default: 1)
      add(:visual_source, :text, null: false, default: "ai")
    end
  end
end
