defmodule AutopublishAi.Content.Resources.ThemeHosting do
  @moduledoc "Managed-blog theme selection and JSON configuration per site (one record per site)."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshTypescript.Resource],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "theme_hostings"
    repo AutopublishAi.Repo
  end

  typescript do
    type_name("ThemeHosting")
  end

  attributes do
    uuid_primary_key :id

    attribute :workspace_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :site_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :plan_key, :string do
      allow_nil? false
      default "free"
      public? true
    end

    attribute :theme_slug, :string do
      allow_nil? false
      default "organic"
      public? true
    end

    attribute :theme_version, :string do
      allow_nil? false
      default "1.0.0"
      public? true
    end

    attribute :theme_config_json, :map do
      allow_nil? false
      default %{}
      public? true
    end

    attribute :seo_defaults_json, :map do
      allow_nil? false
      default %{}
      public? true
    end

    attribute :page_quota, :integer do
      allow_nil? false
      default 50
      public? true
    end

    attribute :storage_quota_mb, :integer do
      allow_nil? false
      default 100
      public? true
    end

    attribute :published_pages_count, :integer do
      allow_nil? false
      default 0
      public? true
    end

    attribute :enabled, :boolean do
      allow_nil? false
      default true
      public? true
    end

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  actions do
    defaults [:destroy]

    read :read do
      primary? true
      public? true

      pagination do
        required? false
        offset? true
        keyset? true
        countable true
      end
    end

    read :by_site do
      argument :site_id, :uuid, allow_nil?: false
      filter expr(site_id == ^arg(:site_id))
      get? true
      public? true
    end

    create :create do
      primary? true

      accept [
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
      ]

      public? true
    end

    update :update do
      primary? true

      accept [
        :plan_key,
        :theme_slug,
        :theme_version,
        :theme_config_json,
        :seo_defaults_json,
        :page_quota,
        :storage_quota_mb,
        :enabled,
        :published_pages_count
      ]

      require_atomic? false
      public? true
    end
  end

  policies do
    policy always() do
      authorize_if always()
    end
  end

  identities do
    identity :unique_per_site, [:site_id]
  end
end
