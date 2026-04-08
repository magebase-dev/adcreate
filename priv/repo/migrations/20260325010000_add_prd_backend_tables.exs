defmodule AutopublishAi.Repo.Migrations.AddPrdBackendTables do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    execute("CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";")

    create table(:users, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :email, :text, null: false
      add :name, :text, null: false
      add :avatar_url, :text
      add :password_hash, :text, null: false
      add :email_verified_at, :utc_datetime_usec
      add :last_login_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:users, [:email])

    alter table(:workspaces) do
      add :owner_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      add :default_site_id, :uuid
      add :billing_interval, :text, default: "monthly", null: false
    end

    create index(:workspaces, [:owner_user_id])

    alter table(:sites) do
      add :region, :text, default: "global", null: false
      add :status, :text, default: "active", null: false
    end

    create table(:workspace_memberships, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false
      add :role, :text, null: false, default: "member"
      add :invited_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:workspace_memberships, [:workspace_id, :user_id])

    create table(:site_sitemaps, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :url, :text, null: false
      add :last_imported_at, :utc_datetime_usec
      add :status, :text, null: false, default: "pending"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:site_sitemaps, [:site_id])

    create table(:cms_connections, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :provider, :text, null: false
      add :provider_account_id, :text
      add :label, :text
      add :encrypted_credentials, :map, null: false, default: %{}
      add :default_author, :text
      add :default_status, :text, null: false, default: "draft"
      add :default_categories, :map, null: false, default: %{}
      add :last_verified_at, :utc_datetime_usec
      add :status, :text, null: false, default: "disconnected"

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:cms_connections, [:site_id, :provider])

    create table(:keyword_research_rows, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :seed_keyword, :text, null: false
      add :keyword, :text, null: false
      add :cluster, :text
      add :intent, :text
      add :difficulty, :integer, null: false, default: 0
      add :volume, :integer, null: false, default: 0
      add :priority_score, :integer, null: false, default: 0
      add :locale, :text, null: false, default: "en-US"
      add :source, :text, null: false, default: "internal"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:keyword_research_rows, [:site_id])

    create table(:content_briefs, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :primary_keyword, :text, null: false
      add :secondary_keywords, :map, null: false, default: %{"items" => []}
      add :audience, :text
      add :angle, :text
      add :tone, :text
      add :references, :map, null: false, default: %{"items" => []}
      add :status, :text, null: false, default: "draft"
      add :created_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:content_briefs, [:site_id])

    create table(:youtube_sources, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :video_id, :text, null: false
      add :url, :text, null: false
      add :title, :text
      add :channel_name, :text
      add :transcript, :text
      add :detected_language, :text
      add :status, :text, null: false, default: "pending"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:youtube_sources, [:site_id])

    alter table(:articles) do
      add :brief_id, references(:content_briefs, type: :uuid, on_delete: :nilify_all)
      add :youtube_source_id, references(:youtube_sources, type: :uuid, on_delete: :nilify_all)
      add :created_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      add :language, :text, null: false, default: "en"
      add :content_html, :text
      add :word_count, :integer, null: false, default: 0
      add :seo_score, :integer, null: false, default: 0
      add :meta_title, :text
      add :meta_description, :text
      add :faq_schema_json, :map, null: false, default: %{}
      add :article_schema_json, :map, null: false, default: %{}
      add :published_at, :utc_datetime_usec
    end

    create table(:article_versions, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :article_id, references(:articles, type: :uuid, on_delete: :delete_all), null: false
      add :revision_number, :integer, null: false
      add :content_markdown, :text
      add :change_summary, :text
      add :prompt_snapshot, :map, null: false, default: %{}
      add :provider, :text
      add :provider_model, :text

      timestamps(type: :utc_datetime_usec)
    end

    create index(:article_versions, [:article_id])

    create table(:generation_jobs, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all)
      add :article_id, references(:articles, type: :uuid, on_delete: :nilify_all)
      add :job_type, :text, null: false
      add :status, :text, null: false, default: "queued"
      add :input_json, :map, null: false, default: %{}
      add :output_json, :map, null: false, default: %{}
      add :provider, :text
      add :provider_model, :text
      add :started_at, :utc_datetime_usec
      add :completed_at, :utc_datetime_usec
      add :error_code, :text
      add :error_message, :text

      timestamps(type: :utc_datetime_usec)
    end

    create index(:generation_jobs, [:workspace_id])

    alter table(:publish_jobs) do
      add :cms_connection_id, references(:cms_connections, type: :uuid, on_delete: :nilify_all)
      add :scheduled_for, :utc_datetime_usec
      add :published_at, :utc_datetime_usec
      add :error_message, :text
    end

    create table(:content_schedules, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :source_type, :text, null: false
      add :source_config_json, :map, null: false, default: %{}
      add :cadence, :text, null: false
      add :max_per_run, :integer, null: false, default: 1
      add :target_connection_id, references(:cms_connections, type: :uuid, on_delete: :nilify_all)
      add :target_status, :text, null: false, default: "draft"
      add :enabled, :boolean, null: false, default: true
      add :last_run_at, :utc_datetime_usec
      add :next_run_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec)
    end

    create index(:content_schedules, [:site_id])

    create table(:visibility_projects, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :brand_domain, :text, null: false
      add :keywords, :map, null: false, default: %{"items" => []}
      add :competitor_domains, :map, null: false, default: %{"items" => []}
      add :locale, :text, null: false, default: "en-US"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:visibility_projects, [:site_id])

    create table(:visibility_scans, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :visibility_project_id,
          references(:visibility_projects, type: :uuid, on_delete: :delete_all),
          null: false

      add :status, :text, null: false, default: "queued"
      add :started_at, :utc_datetime_usec
      add :completed_at, :utc_datetime_usec
      add :visibility_score, :float, null: false, default: 0.0
      add :share_of_voice, :float, null: false, default: 0.0
      add :summary_json, :map, null: false, default: %{}

      timestamps(type: :utc_datetime_usec)
    end

    create index(:visibility_scans, [:visibility_project_id])

    create table(:visibility_citations, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :visibility_scan_id, references(:visibility_scans, type: :uuid, on_delete: :delete_all), null: false
      add :platform, :text, null: false
      add :query, :text, null: false
      add :rank, :integer, null: false, default: 1
      add :mentioned_domain, :text
      add :cited_url, :text
      add :competitor_domain, :text
      add :sentiment, :text
      add :action_hint, :text

      timestamps(type: :utc_datetime_usec)
    end

    create index(:visibility_citations, [:visibility_scan_id])

    create table(:analytics_properties, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false
      add :provider, :text, null: false
      add :property_id, :text, null: false
      add :display_name, :text
      add :connected_at, :utc_datetime_usec
      add :status, :text, null: false, default: "connected"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:analytics_properties, [:site_id])

    create table(:analytics_snapshots, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :analytics_property_id,
          references(:analytics_properties, type: :uuid, on_delete: :delete_all),
          null: false

      add :date, :date, null: false
      add :clicks, :integer, null: false, default: 0
      add :impressions, :integer, null: false, default: 0
      add :ctr, :float, null: false, default: 0.0
      add :average_position, :float, null: false, default: 0.0
      add :top_pages_json, :map, null: false, default: %{}
      add :top_queries_json, :map, null: false, default: %{}

      timestamps(type: :utc_datetime_usec)
    end

    create index(:analytics_snapshots, [:analytics_property_id])

    create table(:micro_tool_runs, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :tool_slug, :text, null: false
      add :input_json, :map, null: false, default: %{}
      add :output_json, :map, null: false, default: %{}
      add :created_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:micro_tool_runs, [:workspace_id])

    create table(:subscriptions, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :stripe_customer_id, :text
      add :stripe_subscription_id, :text
      add :plan_key, :text, null: false, default: "free"
      add :billing_interval, :text, null: false, default: "monthly"
      add :status, :text, null: false, default: "active"
      add :trial_ends_at, :utc_datetime_usec
      add :renewal_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:subscriptions, [:workspace_id])

    create table(:usage_ledgers, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all), null: false
      add :metric, :text, null: false
      add :delta, :integer, null: false
      add :source_type, :text
      add :source_id, :text
      add :notes, :text

      timestamps(type: :utc_datetime_usec)
    end

    create index(:usage_ledgers, [:workspace_id])

    create table(:password_reset_tokens, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false
      add :token_hash, :text, null: false
      add :expires_at, :utc_datetime_usec, null: false
      add :used_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:password_reset_tokens, [:token_hash])

    create table(:oauth_states, primary_key: false) do
      add :id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()")
      add :provider, :text, null: false
      add :state, :text, null: false
      add :redirect_uri, :text
      add :status, :text, null: false, default: "created"
      add :user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      add :workspace_id, references(:workspaces, type: :uuid, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:oauth_states, [:provider, :state])

    :ok
  end

  @spec down() :: :ok
  def down do
    drop table(:oauth_states)
    drop table(:password_reset_tokens)
    drop table(:usage_ledgers)
    drop table(:subscriptions)
    drop table(:micro_tool_runs)
    drop table(:analytics_snapshots)
    drop table(:analytics_properties)
    drop table(:visibility_citations)
    drop table(:visibility_scans)
    drop table(:visibility_projects)
    drop table(:content_schedules)
    drop table(:generation_jobs)
    drop table(:article_versions)
    drop table(:youtube_sources)
    drop table(:content_briefs)
    drop table(:keyword_research_rows)
    drop table(:cms_connections)
    drop table(:site_sitemaps)
    drop table(:workspace_memberships)

    alter table(:publish_jobs) do
      remove :error_message
      remove :published_at
      remove :scheduled_for
      remove :cms_connection_id
    end

    alter table(:articles) do
      remove :published_at
      remove :article_schema_json
      remove :faq_schema_json
      remove :meta_description
      remove :meta_title
      remove :seo_score
      remove :word_count
      remove :content_html
      remove :language
      remove :created_by_user_id
      remove :youtube_source_id
      remove :brief_id
    end

    drop table(:users)

    alter table(:sites) do
      remove :status
      remove :region
    end

    alter table(:workspaces) do
      remove :billing_interval
      remove :default_site_id
      remove :owner_user_id
    end

    :ok
  end
end
