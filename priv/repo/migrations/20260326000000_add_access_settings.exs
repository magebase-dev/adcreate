defmodule AutopublishAi.Repo.Migrations.AddAccessSettings do
  @moduledoc "Adds membership access settings to sites and workspace-level defaults to workspaces."

  use Ecto.Migration

  def up do
    alter table(:sites) do
      add :subscribe_access, :string, null: false, default: "anyone"
      add :post_access, :string, null: false, default: "public"
      add :post_access_tiers, {:array, :string}, null: false, default: []
      add :comment_access, :string, null: false, default: "nobody"
    end

    alter table(:workspaces) do
      add :default_subscribe_access, :string, null: false, default: "anyone"
      add :default_post_access, :string, null: false, default: "public"
      add :default_comment_access, :string, null: false, default: "nobody"
    end
  end

  def down do
    alter table(:sites) do
      remove :subscribe_access
      remove :post_access
      remove :post_access_tiers
      remove :comment_access
    end

    alter table(:workspaces) do
      remove :default_subscribe_access
      remove :default_post_access
      remove :default_comment_access
    end
  end
end
