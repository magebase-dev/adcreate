defmodule AutopublishAi.Repo.Migrations.AddArticleCountryAndLocale do
  use Ecto.Migration

  def change do
    alter table(:articles) do
      add(:country, :text)
      add(:locale, :text)
    end
  end
end
