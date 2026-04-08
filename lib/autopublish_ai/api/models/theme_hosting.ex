defmodule AutopublishAi.Api.Models.ThemeHosting do
  @moduledoc "Direct Ecto schema for the theme_hostings table. Used for public/pre-auth reads."

  use AutopublishAi.Api.Schema

  schema "theme_hostings" do
    field :workspace_id, :binary_id
    field :site_id, :binary_id
    field :plan_key, :string
    field :theme_slug, :string
    field :theme_version, :string
    field :theme_config_json, :map
    field :seo_defaults_json, :map
    field :page_quota, :integer
    field :storage_quota_mb, :integer
    field :published_pages_count, :integer
    field :enabled, :boolean

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :site_id,
      :plan_key,
      :theme_slug,
      :theme_version,
      :theme_config_json,
      :seo_defaults_json,
      :page_quota,
      :storage_quota_mb,
      :enabled
    ])
    |> validate_required([:workspace_id, :site_id, :theme_slug])
    |> unique_constraint([:site_id])
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :site_id,
      :plan_key,
      :theme_slug,
      :theme_version,
      :theme_config_json,
      :seo_defaults_json,
      :page_quota,
      :storage_quota_mb,
      :published_pages_count,
      :enabled
    ])
    |> validate_required([
      :workspace_id,
      :site_id,
      :plan_key,
      :theme_slug,
      :theme_version,
      :page_quota,
      :storage_quota_mb,
      :enabled
    ])
    |> unique_constraint([:site_id])
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :theme_slug,
      :theme_version,
      :theme_config_json,
      :seo_defaults_json,
      :page_quota,
      :storage_quota_mb,
      :published_pages_count,
      :enabled
    ])
  end
end
