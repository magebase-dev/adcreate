defmodule AutopublishAi.Repo.Migrations.SecurityIntegrationsThemesMultitenancy do
  use Ecto.Migration

  @spec up() :: :ok
  def up do
    alter table(:users) do
      add(:brevo_contact_id, :text)
      add(:marketing_opt_in, :boolean, null: false, default: false)
    end

    alter table(:password_reset_tokens) do
      add(:delivery_channel, :text, null: false, default: "email")
    end

    alter table(:cms_connections) do
      add(:base_url, :text)
      add(:oauth_access_token, :text)
      add(:oauth_refresh_token, :text)
      add(:oauth_expires_at, :utc_datetime_usec)
      add(:webhook_secret, :text)
    end

    alter table(:subscriptions) do
      add(:provider, :text, null: false, default: "lemon_squeezy")
      add(:provider_customer_id, :text)
      add(:provider_subscription_id, :text)
      add(:customer_portal_url, :text)
    end

    create table(:auth_sessions, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false)

      add(:workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all),
        null: false
      )

      add(:token_hash, :text, null: false)
      add(:ip_address, :text)
      add(:user_agent, :text)
      add(:expires_at, :utc_datetime_usec, null: false)
      add(:last_seen_at, :utc_datetime_usec)
      add(:rotated_at, :utc_datetime_usec)
      add(:revoked_at, :utc_datetime_usec)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:auth_sessions, [:token_hash])
    create index(:auth_sessions, [:user_id])
    create index(:auth_sessions, [:workspace_id])

    create table(:oauth_identities, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false)
      add(:provider, :text, null: false)
      add(:provider_user_id, :text, null: false)
      add(:access_token, :text)
      add(:refresh_token, :text)
      add(:expires_at, :utc_datetime_usec)
      add(:scopes, :map, null: false, default: %{"items" => []})

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:oauth_identities, [:provider, :provider_user_id])
    create unique_index(:oauth_identities, [:user_id, :provider])

    create table(:theme_hostings, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))

      add(:workspace_id, references(:workspaces, type: :uuid, on_delete: :delete_all),
        null: false
      )

      add(:site_id, references(:sites, type: :uuid, on_delete: :delete_all), null: false)
      add(:plan_key, :text, null: false)
      add(:theme_slug, :text, null: false)
      add(:theme_version, :text, null: false, default: "1.0.0")
      add(:theme_config_json, :map, null: false, default: %{})
      add(:seo_defaults_json, :map, null: false, default: %{})
      add(:page_quota, :integer, null: false)
      add(:storage_quota_mb, :integer, null: false)
      add(:published_pages_count, :integer, null: false, default: 0)
      add(:enabled, :boolean, null: false, default: true)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:theme_hostings, [:site_id])
    create index(:theme_hostings, [:workspace_id])

    create table(:plan_quotas, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:plan_key, :text, null: false)
      add(:limits_json, :map, null: false, default: %{})

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:plan_quotas, [:plan_key])

    execute("""
    INSERT INTO plan_quotas (id, plan_key, limits_json, inserted_at, updated_at)
    VALUES
      (uuid_generate_v4(), 'free', '{"managed_theme": false, "max_pages": 50, "storage_mb": 100}', NOW(), NOW()),
      (uuid_generate_v4(), 'basic', '{"managed_theme": false, "max_pages": 250, "storage_mb": 500}', NOW(), NOW()),
      (uuid_generate_v4(), 'advanced', '{"managed_theme": true, "max_pages": 2500, "storage_mb": 5000}', NOW(), NOW())
    ON CONFLICT (plan_key) DO NOTHING;
    """)

    create table(:email_deliveries, primary_key: false) do
      add(:id, :uuid, primary_key: true, null: false, default: fragment("uuid_generate_v4()"))
      add(:workspace_id, references(:workspaces, type: :uuid, on_delete: :nilify_all))
      add(:user_id, references(:users, type: :uuid, on_delete: :nilify_all))
      add(:campaign_type, :text, null: false)
      add(:template_key, :text, null: false)
      add(:provider, :text, null: false, default: "brevo")
      add(:provider_message_id, :text)
      add(:status, :text, null: false)
      add(:payload_json, :map, null: false, default: %{})

      timestamps(type: :utc_datetime_usec)
    end

    create index(:email_deliveries, [:workspace_id])
    create index(:email_deliveries, [:user_id])

    alter table(:workspaces) do
      add(:tenant, :text, null: false, default: "default")
    end

    alter table(:sites) do
      add(:tenant, :text, null: false, default: "default")
    end

    alter table(:articles) do
      add(:tenant, :text, null: false, default: "default")
    end

    alter table(:publish_jobs) do
      add(:tenant, :text, null: false, default: "default")
    end

    execute("UPDATE workspaces SET tenant = slug WHERE slug IS NOT NULL")
    execute("UPDATE sites SET tenant = workspace_id::text")

    execute("""
    UPDATE articles a
    SET tenant = s.workspace_id::text
    FROM sites s
    WHERE a.site_id = s.id
    """)

    execute("""
    UPDATE publish_jobs p
    SET tenant = s.workspace_id::text
    FROM articles a
    JOIN sites s ON s.id = a.site_id
    WHERE p.article_id = a.id
    """)

    create index(:workspaces, [:tenant])
    create index(:sites, [:tenant])
    create index(:articles, [:tenant])
    create index(:publish_jobs, [:tenant])

    :ok
  end

  @spec down() :: :ok
  def down do
    drop(index(:publish_jobs, [:tenant]))
    drop(index(:articles, [:tenant]))
    drop(index(:sites, [:tenant]))
    drop(index(:workspaces, [:tenant]))

    alter table(:publish_jobs) do
      remove(:tenant)
    end

    alter table(:articles) do
      remove(:tenant)
    end

    alter table(:sites) do
      remove(:tenant)
    end

    alter table(:workspaces) do
      remove(:tenant)
    end

    drop(table(:email_deliveries))
    drop(table(:plan_quotas))
    drop(table(:theme_hostings))
    drop(table(:oauth_identities))
    drop(table(:auth_sessions))

    alter table(:subscriptions) do
      remove(:customer_portal_url)
      remove(:provider_subscription_id)
      remove(:provider_customer_id)
      remove(:provider)
    end

    alter table(:cms_connections) do
      remove(:webhook_secret)
      remove(:oauth_expires_at)
      remove(:oauth_refresh_token)
      remove(:oauth_access_token)
      remove(:base_url)
    end

    alter table(:password_reset_tokens) do
      remove(:delivery_channel)
    end

    alter table(:users) do
      remove(:marketing_opt_in)
      remove(:brevo_contact_id)
    end

    :ok
  end
end
