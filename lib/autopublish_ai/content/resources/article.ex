defmodule AutopublishAi.Content.Resources.Article do
  @moduledoc "Generated or manually edited article record."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    otp_app: :autopublish_ai,
    extensions: [
      AshTypescript.Resource,
      AshArchival.Resource,
      AshPaperTrail.Resource,
      AshOban,
      AshRateLimiter,
      AshAdmin.Resource,
      AshStorage
    ],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "articles"
    repo AutopublishAi.Repo
  end

  multitenancy do
    strategy :attribute
    attribute :tenant
  end

  typescript do
    type_name("Article")
  end

  storage do
    blob_resource(AutopublishAi.Content.Resources.StorageBlob)
    attachment_resource(AutopublishAi.Content.Resources.StorageAttachment)

    has_one_attached(:featured_image)
  end

  attributes do
    uuid_primary_key :id

    attribute :site_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :tenant, :string do
      allow_nil? false
      public? true
    end

    attribute :title, :string do
      allow_nil? false
      public? true
    end

    attribute :slug, :string do
      allow_nil? false
      public? true
    end

    attribute :status, :string do
      allow_nil? false
      default "draft"
      public? true
    end

    attribute :source_type, :string do
      allow_nil? false
      default "keyword"
      public? true
    end

    attribute :images_per_article, :integer do
      allow_nil? false
      default 1
      public? true
    end

    attribute :visual_source, :string do
      allow_nil? false
      default "ai"
      public? true
    end

    attribute :content_markdown, :string do
      allow_nil? true
      public? true
    end

    attribute :bulk_generation_job_id, :uuid do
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
        :site_id,
        :tenant,
        :title,
        :slug,
        :status,
        :source_type,
        :images_per_article,
        :visual_source,
        :content_markdown,
        :bulk_generation_job_id
      ]

      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end

    update :update do
      primary? true

      accept [
        :tenant,
        :title,
        :slug,
        :status,
        :source_type,
        :images_per_article,
        :visual_source,
        :content_markdown,
        :bulk_generation_job_id
      ]

      require_atomic? false
      change AutopublishAi.Content.Changes.TraceHook
      public? true
    end
  end

  policies do
    bypass AshOban.Checks.AshObanInteraction do
      authorize_if always()
    end

    policy always() do
      authorize_if always()
    end
  end

  identities do
    identity :unique_slug_per_site, [:site_id, :slug]
  end

  paper_trail do
    change_tracking_mode :changes_only
    attributes_as_attributes [:tenant]
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
    # Do not create a version on hard destroy – use archival instead
    create_version_on_destroy? false
  end

  rate_limit do
    backend AutopublishAi.Hammer

    action :create, limit: 20, per: :timer.minutes(1)
    action :update, limit: 60, per: :timer.minutes(1)
  end

  oban do
    triggers do
      trigger :generate_draft do
        action :update
        where expr(status == "draft" and not is_nil(title) and is_nil(content_markdown))
        queue :ai_generation
        scheduler_cron false
        worker_module_name AutopublishAi.Content.Resources.Article.AshOban.Workers.GenerateDraft

        scheduler_module_name AutopublishAi.Content.Resources.Article.AshOban.Schedulers.GenerateDraft
      end
    end
  end

  admin do
  end
end
