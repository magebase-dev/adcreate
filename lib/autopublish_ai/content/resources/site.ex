defmodule AutopublishAi.Content.Resources.Site do
  @moduledoc "Publish target site and CMS integration profile."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshTypescript.Resource,
      AshArchival.Resource,
      AshAdmin.Resource,
      AshCloak
    ],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "sites"
    repo AutopublishAi.Repo
  end

  multitenancy do
    strategy :attribute
    attribute :tenant
  end

  typescript do
    type_name("Site")
  end

  attributes do
    uuid_primary_key :id

    attribute :workspace_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :tenant, :string do
      allow_nil? false
      public? true
    end

    attribute :name, :string do
      allow_nil? false
      public? true
    end

    attribute :slug, :string do
      allow_nil? true
      public? true
    end

    attribute :primary_domain, :string do
      allow_nil? false
      public? true
    end

    attribute :landing_page_url, :string do
      allow_nil? true
      public? true
    end

    attribute :brand_name, :string do
      allow_nil? true
      public? true
    end

    attribute :brand_overview, :string do
      allow_nil? true
      public? true
    end

    attribute :key_features, :string do
      allow_nil? true
      public? true
    end

    attribute :brand_source_url, :string do
      allow_nil? true
      public? true
    end

    attribute :cms_type, :string do
      allow_nil? false
      public? true
    end

    attribute :default_language, :string do
      allow_nil? false
      default "en"
      public? true
    end

    attribute :brand_voice, :string do
      allow_nil? true
      public? true
    end

    attribute :subscribe_access, :string do
      allow_nil? false
      default "anyone"
      public? true
    end

    attribute :post_access, :string do
      allow_nil? false
      default "public"
      public? true
    end

    attribute :post_access_tiers, {:array, :string} do
      allow_nil? false
      default []
      public? true
    end

    attribute :comment_access, :string do
      allow_nil? false
      default "nobody"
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

    create :create do
      primary? true

      accept [
        :workspace_id,
        :tenant,
        :name,
        :slug,
        :primary_domain,
        :landing_page_url,
        :brand_name,
        :brand_overview,
        :key_features,
        :brand_source_url,
        :cms_type,
        :default_language,
        :brand_voice,
        :subscribe_access,
        :post_access,
        :post_access_tiers,
        :comment_access
      ]

      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end

    update :update do
      primary? true

      accept [
        :tenant,
        :name,
        :slug,
        :primary_domain,
        :landing_page_url,
        :brand_name,
        :brand_overview,
        :key_features,
        :brand_source_url,
        :cms_type,
        :default_language,
        :brand_voice,
        :subscribe_access,
        :post_access,
        :post_access_tiers,
        :comment_access
      ]

      require_atomic? false
      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end
  end

  policies do
    policy action_type(:create) do
      authorize_if {AutopublishAi.Content.Checks.SiteCapacityAvailable, []}
    end

    policy always() do
      authorize_if always()
    end
  end

  identities do
    identity :unique_slug, [:slug]
    identity :unique_domain_per_workspace, [:workspace_id, :primary_domain]
  end

  cloak do
    vault AutopublishAi.Vault
    attributes [:brand_voice]
    decrypt_by_default [:brand_voice]
  end

  admin do
  end
end
