import Config

Code.require_file("env_file.exs", __DIR__)

if config_env() == :dev do
  AutopublishAi.Config.EnvFile.load!(Path.expand("../.env.local", __DIR__))
end

config :autopublish_ai,
  ecto_repos: [AutopublishAi.Repo],
  ash_domains: [AutopublishAi.Accounts, AutopublishAi.Content]

config :autopublish_ai, :knowledge_center, base_url: "https://help.autopublishai.com"

config :autopublish_ai,
       :google_search_console_provider,
       AutopublishAi.Api.GoogleSearchConsole.HttpProvider

config :autopublish_ai,
       :site_inspector_provider,
       AutopublishAi.Api.SiteInspector.HttpProvider

config :autopublish_ai, AutopublishAi.Repo,
  types: AutopublishAi.PostgrexTypes,
  migration_primary_key: [name: :id, type: :binary_id],
  migration_foreign_key: [column: :id, type: :binary_id]

config :autopublish_ai, AutopublishAiWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: AutopublishAiWeb.ErrorHTML, json: AutopublishAiWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: AutopublishAi.PubSub,
  live_view: [signing_salt: "autopublishai-signing-salt"]

config :autopublish_ai, AutopublishAi.Mailer, adapter: Swoosh.Adapters.Local

config :autopublish_ai, :logger, []

config :posthog,
  enable: false,
  enable_error_tracking: false

config :ash_typescript,
  output_file: "assets/js/ash_rpc.ts",
  run_endpoint: "/rpc/run",
  validate_endpoint: "/rpc/validate",
  input_field_formatter: :camel_case,
  output_field_formatter: :camel_case

# LiveSvelte — server-side rendering via NodeJS
config :live_svelte, ssr: true

config :nodejs,
  path: "assets",
  module_paths: ["node_modules"],
  server_module_path: "js/server.js"

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

# Oban job queue backed by Postgres
config :autopublish_ai, Oban,
  engine: Oban.Engines.Basic,
  repo: AutopublishAi.Repo,
  queues: [
    default: 10,
    publishing: 5,
    ai_generation: 3
  ],
  plugins: [
    Oban.Plugins.Pruner,
    {Oban.Plugins.Cron,
     crontab: [
       # Lifecycle emails: day-3 SEO playbook, day-7 upgrade offer, trial ending — daily 09:00 UTC
       {"0 9 * * *", AutopublishAi.Workers.LifecycleEmailWorker},
       # Weekly brand analysis: every Monday 09:00 UTC
       {"0 9 * * 1", AutopublishAi.Workers.WeeklyBrandAnalysisWorker},
       # Weekly digest: every Monday 09:00 UTC
       {"0 9 * * 1", AutopublishAi.Workers.WeeklyDigestWorker}
     ]}
  ]

# AshOban – maps domain resources to Oban
config :ash_oban, :oban_app, :autopublish_ai

config :autopublish_ai, :cache,
  public_local_ttl_ms: :timer.minutes(15),
  public_local_limit: 5_000,
  live_view_local_ttl_ms: :timer.minutes(2),
  live_view_local_limit: 10_000,
  job_local_ttl_ms: :timer.minutes(30),
  job_local_limit: 2_000,
  distributed_ttl_ms: :timer.minutes(10),
  distributed_registry_ttl_ms: :timer.hours(6)

config :autopublish_ai, AutopublishAi.Cache.Distributed,
  primary: [
    gc_interval: :timer.hours(12),
    max_size: 50_000,
    allocated_memory: 256_000_000,
    gc_memory_check_interval: :timer.seconds(30)
  ]

# AshAdmin – enable admin UI for the Content domain (opt-in per domain)
config :ash_admin,
  show_sensitive?: false

# ex_money / AshMoney – global currency config
config :ex_money,
  default_cldr_backend: AutopublishAi.Cldr,
  json_library: Jason

# AshRateLimiter – use Hammer's ETS backend by default
config :hammer,
  backend: {Hammer.Backend.ETS, [expiry_ms: 60_000 * 60 * 2, cleanup_rate_ms: 60_000 * 2]}

config :autopublish_ai, :ash_rate_limiter, backend: AutopublishAi.Hammer

# OpenTelemetry tracer for Ash spans
config :ash, :tracer, [OpentelemetryAsh]

config :opentelemetry_ash,
  trace_types: [:custom, :action, :flow]

# LangChain / AshAI – provider configured at runtime via env
config :langchain, openai_key: {:system, "OPENAI_API_KEY"}

import_config "#{config_env()}.exs"
