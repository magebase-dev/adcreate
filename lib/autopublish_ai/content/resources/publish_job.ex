defmodule AutopublishAi.Content.Resources.PublishJob do
  @moduledoc "CMS publish job state machine record."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshTypescript.Resource,
      AshStateMachine,
      AshAdmin.Resource
    ],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "publish_jobs"
    repo AutopublishAi.Repo
  end

  multitenancy do
    strategy :attribute
    attribute :tenant
  end

  typescript do
    type_name("PublishJob")
  end

  attributes do
    uuid_primary_key :id

    attribute :article_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :tenant, :string do
      allow_nil? false
      public? true
    end

    attribute :target_provider, :string do
      allow_nil? false
      public? true
    end

    attribute :target_status, :string do
      allow_nil? false
      default "draft"
      public? true
    end

    attribute :external_post_id, :string do
      allow_nil? true
      public? true
    end

    attribute :external_url, :string do
      allow_nil? true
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
        :article_id,
        :tenant,
        :target_provider,
        :target_status,
        :external_post_id,
        :external_url
      ]

      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end

    update :update do
      primary? true
      accept [:tenant, :target_provider, :target_status, :external_post_id, :external_url]
      require_atomic? false
      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end

    update :start do
      change transition_state(:running)
      public? true
    end

    update :succeed do
      change transition_state(:succeeded)
      public? true
    end

    update :fail do
      change transition_state(:failed)
      public? true
    end

    update :retry do
      change transition_state(:queued)
      public? true
    end
  end

  state_machine do
    initial_states [:queued]
    default_initial_state :queued
    state_attribute :status

    transitions do
      transition :start, from: [:queued], to: :running
      transition :succeed, from: [:running], to: :succeeded
      transition :fail, from: [:running], to: :failed
      transition :retry, from: [:failed], to: :queued
    end
  end

  policies do
    policy always() do
      authorize_if always()
    end
  end

  admin do
  end
end
