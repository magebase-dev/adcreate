defmodule AutopublishAi.DeploymentConfigTest do
  use ExUnit.Case, async: true

  @config_file Path.expand("../../config/config.exs", __DIR__)
  @dockerignore Path.expand("../../.dockerignore", __DIR__)
  @fly_toml Path.expand("../../fly.toml", __DIR__)
  @deploy_workflow Path.expand("../../.github/workflows/deploy.yml", __DIR__)
  @cloudflare_bootstrap_workflow Path.expand(
                                   "../../.github/workflows/cloudflare-bootstrap.yml",
                                   __DIR__
                                 )
  @env_example Path.expand("../../.env.example", __DIR__)
  @application_file Path.expand("../../lib/autopublish_ai/application.ex", __DIR__)
  @prod_config Path.expand("../../config/prod.exs", __DIR__)
  @runtime_config Path.expand("../../config/runtime.exs", __DIR__)

  test "base config keeps PostHog disabled outside production" do
    config_file = File.read!(@config_file)

    assert config_file =~ "config :posthog,"
    assert config_file =~ "enable: false"
    assert config_file =~ "enable_error_tracking: false"
  end

  test "base config wires Ash to OpenTelemetry" do
    config_file = File.read!(@config_file)

    assert config_file =~ "config :ash, :tracer, [OpentelemetryAsh]"
    assert config_file =~ "config :opentelemetry_ash,"
    assert config_file =~ "trace_types: [:custom, :action, :flow]"
  end

  test "production logger keeps warnings and errors" do
    prod_config = File.read!(@prod_config)

    assert prod_config =~ "config :logger, level: :warning"
  end

  test "application startup registers the configured logger handlers" do
    application_file = File.read!(@application_file)

    assert application_file =~
             "Logger.add_handlers(Application.get_env(:autopublish_ai, :logger, []))"
  end

  test "runtime config enables PostHog only for critical production errors" do
    runtime_config = File.read!(@runtime_config)

    assert runtime_config =~ "POSTHOG_API_KEY"
    assert runtime_config =~ "enable: true"
    assert runtime_config =~ "enable_error_tracking: true"
    assert runtime_config =~ "capture_level: :critical"
    assert runtime_config =~ "api_host: \"https://us.i.posthog.com\""
  end

  test "runtime config wires critical error emails to the alert mailbox" do
    runtime_config = File.read!(@runtime_config)

    assert runtime_config =~ "AutopublishAi.LoggerHandlers.ErrorEmail"
    assert runtime_config =~ "magebase.dev@gmail.com"
    assert runtime_config =~ "BREVO_SENDER_EMAIL"
  end

  test "runtime config wires Ash storage to Cloudflare R2" do
    runtime_config = File.read!(@runtime_config)

    assert runtime_config =~ "AshStorage.Service.S3"
    assert runtime_config =~ "CLOUDFLARE_ACCOUNT_ID is missing"
    assert runtime_config =~ "CLOUDFLARE_R2_BUCKET is missing"
    assert runtime_config =~ "R2_ACCESS_KEY_ID is missing"
    assert runtime_config =~ "R2_SECRET_ACCESS_KEY is missing"
    assert runtime_config =~ "endpoint_url: \"https://"
    assert runtime_config =~ "cloudflare_account_id"
    assert runtime_config =~ ".r2.cloudflarestorage.com\""
    assert runtime_config =~ "access_key_id: r2_access_key_id"
    assert runtime_config =~ "secret_access_key: r2_secret_access_key"
  end

  test "example env documents the PostHog API key" do
    env_example = File.read!(@env_example)

    assert env_example =~ "POSTHOG_API_KEY=replace_with_posthog_api_key"
  end

  test "fly config keeps one machine running and does not auto-suspend idle machines" do
    fly_toml = File.read!(@fly_toml)

    assert fly_toml =~ ~r/auto_stop_machines = "off"/
    assert fly_toml =~ ~r/min_machines_running = 1/
  end

  test "deploy workflow clamps the Fly machine count to one" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ ~r/flyctl scale count 1 -a "\$FLY_APP_NAME" -y/
  end

  test "runtime config enables the endpoint server in production" do
    runtime_config = File.read!(@runtime_config)

    assert runtime_config =~ "server: System.get_env(\"PHX_SERVER\") in [\"true\", \"1\"]"
  end

  test "dockerignore excludes build artifacts and local node modules" do
    dockerignore = File.read!(@dockerignore)

    assert dockerignore =~ "assets/node_modules"
    assert dockerignore =~ "infra/cloudflare/knowledge-center/node_modules"
    assert dockerignore =~ "infra/cloudflare/takumi-og-worker/node_modules"
    assert dockerignore =~ "_build"
    assert dockerignore =~ "deps"
  end

  test "deploy workflow derives the Fly database URL from the Supabase CI connection" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ "GH_ACTIONS_DATABASE_URL"
    assert workflow =~ ~r/DATABASE_URL=\$GH_ACTIONS_DATABASE_URL/
  end

  test "deploy workflow uses the manual Cloudflare API DNS reconciler" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ ~r/CLOUDFLARE_ROOT_CNAME_TARGET: autopublishai\.fly\.dev/
    assert workflow =~ ~r/CLOUDFLARE_DNS_MAX_CREATE_ATTEMPTS: "8"/
    assert workflow =~ ~r/CLOUDFLARE_ENABLE_WILDCARD_RECORD: "true"/
    assert workflow =~ ~r/CLOUDFLARE_DOMAIN: \$\{\{ env\.PRIMARY_HOST \}\}/
    assert workflow =~ "node scripts/cloudflare/ensure_dns_records.mjs"
    assert workflow =~ "CLOUDFLARE_API_TOKEN"
    assert workflow =~ "CLOUDFLARE_ZONE_ID"
    assert workflow =~ "timeout-minutes: 60"

    refute workflow =~ "Install Pulumi CLI"
    refute workflow =~ "PULUMI_BACKEND_URL"
    refute workflow =~ "CLOUDFLARE_OBJECT_STORAGE_ACCESS_KEY"
    refute workflow =~ "CLOUDFLARE_OBJECT_STORAGE_SECRET_KEY"
    refute workflow =~ "PULUMI_CONFIG_PASSPHRASE"
    refute workflow =~ ~r/pulumi up --stack autopublishai-cloudflare-dns --skip-preview --yes/
    refute workflow =~ "CLOUDFLARE_ROOT_A_CONTENT"
  end

  test "deploy workflow provisions the R2 bucket and syncs its credentials" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ "CLOUDFLARE_R2_BUCKET: ${{ secrets.CLOUDFLARE_R2_BUCKET }}"
    assert workflow =~ "R2_ACCESS_KEY_ID: ${{ secrets.R2_ACCESS_KEY_ID }}"
    assert workflow =~ "R2_SECRET_ACCESS_KEY: ${{ secrets.R2_SECRET_ACCESS_KEY }}"
    assert workflow =~ ~r/r2 bucket info "\$CLOUDFLARE_R2_BUCKET"/
    assert workflow =~ ~r/r2 bucket create "\$CLOUDFLARE_R2_BUCKET"/
  end

  test "deploy workflow caches frontend node modules before the release asset build" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ "Cache frontend node_modules"
    assert workflow =~ "assets/node_modules"
    assert workflow =~ "cache-assets-node-modules"
    assert workflow =~ ~r/if: steps\.cache-assets-node-modules\.outputs\.cache-hit != 'true'/
  end

  test "cloudflare bootstrap workflow accepts a Fly hostname for the apex CNAME" do
    workflow = File.read!(@cloudflare_bootstrap_workflow)

    assert workflow =~
             ~r/root_cname_target:\n        description: Fly hostname for the apex CNAME record/

    assert workflow =~ ~r/CLOUDFLARE_ROOT_CNAME_TARGET: \$\{\{ inputs\.root_cname_target \}\}/
    assert workflow =~ ~r/CLOUDFLARE_DOMAIN: autopublishai\.com/
    assert workflow =~ ~r/CLOUDFLARE_ENABLE_WILDCARD_RECORD: "true"/
    assert workflow =~ "node scripts/cloudflare/ensure_dns_records.mjs"
    assert workflow =~ "CLOUDFLARE_API_TOKEN"
    assert workflow =~ "CLOUDFLARE_ZONE_ID"
    assert workflow =~ ~r/r2 bucket info \$\{\{ inputs\.r2_bucket \}\}/
    assert workflow =~ ~r/r2 bucket create \$\{\{ inputs\.r2_bucket \}\}/

    refute workflow =~ "Install Pulumi CLI"
    refute workflow =~ "PULUMI_BACKEND_URL"
    refute workflow =~ "CLOUDFLARE_OBJECT_STORAGE_ACCESS_KEY"
    refute workflow =~ "CLOUDFLARE_OBJECT_STORAGE_SECRET_KEY"
    refute workflow =~ "PULUMI_CONFIG_PASSPHRASE"
    refute workflow =~ ~r/pulumi up --stack autopublishai-cloudflare-dns --skip-preview --yes/
    refute workflow =~ "root_v4"
    refute workflow =~ "root_v6"
  end

  test "example env omits Pulumi DNS backend variables" do
    env_example = File.read!(@env_example)

    refute env_example =~ "CLOUDFLARE_OBJECT_STORAGE_ACCESS_KEY"
    refute env_example =~ "CLOUDFLARE_OBJECT_STORAGE_SECRET_KEY"
    refute env_example =~ "PULUMI_CONFIG_PASSPHRASE"
  end

  test "example env documents the R2 credentials" do
    env_example = File.read!(@env_example)

    assert env_example =~ "CLOUDFLARE_R2_BUCKET=autopublishai-assets"
    assert env_example =~ "R2_ACCESS_KEY_ID=replace_with_r2_access_key_id"
    assert env_example =~ "R2_SECRET_ACCESS_KEY=replace_with_r2_secret_access_key"
  end

  test "deploy workflow keeps the Fly runtime pool size at 2" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ ~r/Sync Fly runtime secrets[\s\S]*POOL_SIZE: "2"/
    assert workflow =~ ~r/"POOL_SIZE=\$POOL_SIZE"/
  end

  test "deploy workflow keeps SECRET_KEY_BASE out of the Fly secret sync" do
    workflow = File.read!(@deploy_workflow)

    refute workflow =~ ~r/"SECRET_KEY_BASE=\$SECRET_KEY_BASE"/
  end

  test "dockerfile digests production assets before building the release" do
    dockerfile = File.read!(Path.expand("../../Dockerfile", __DIR__))

    assert dockerfile =~ "RUN mix assets.deploy"
  end

  test "deploy workflow runs release migrations with the Ecto minimum pool size" do
    workflow = File.read!(@deploy_workflow)

    assert workflow =~ ~r/Run database migrations[\s\S]*POOL_SIZE: "2"/
  end
end
