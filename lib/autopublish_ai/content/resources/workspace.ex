defmodule AutopublishAi.Content.Resources.Workspace do
  @moduledoc "Workspace tenant-like root for plan and ownership boundaries."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshTypescript.Resource,
      AshAdmin.Resource
    ],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "workspaces"
    repo AutopublishAi.Repo
  end

  multitenancy do
    strategy :attribute
    attribute :tenant
  end

  typescript do
    type_name("Workspace")
  end

  attributes do
    uuid_primary_key :id

    attribute :name, :string do
      allow_nil? false
      public? true
    end

    attribute :slug, :string do
      allow_nil? false
      public? true
    end

    attribute :tenant, :string do
      allow_nil? false
      public? true
    end

    attribute :plan_key, :string do
      allow_nil? false
      default "free"
      public? true
    end

    attribute :default_subscribe_access, :string do
      allow_nil? false
      default "anyone"
      public? true
    end

    attribute :default_post_access, :string do
      allow_nil? false
      default "public"
      public? true
    end

    attribute :default_comment_access, :string do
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
        :name,
        :slug,
        :tenant,
        :plan_key,
        :default_subscribe_access,
        :default_post_access,
        :default_comment_access
      ]

      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end

    update :update do
      primary? true

      accept [
        :name,
        :slug,
        :tenant,
        :plan_key,
        :default_subscribe_access,
        :default_post_access,
        :default_comment_access
      ]

      require_atomic? false
      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end
  end

  policies do
    policy always() do
      authorize_if always()
    end
  end

  identities do
    identity :unique_slug, [:slug]
  end

  admin do
  end
end
