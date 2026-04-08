defmodule AutopublishAi.Repo.Migrations.AddArticleGenerationPreferences do
  use Ecto.Migration

  def change do
    alter table(:articles) do
      add(:keywords, {:array, :text}, null: false, default: [])
      add(:target_word_count, :integer, null: false, default: 700)
      add(:generation_model, :text)
    end
  end
end
