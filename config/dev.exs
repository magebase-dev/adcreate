import Config

cloudflare_account_id =
  System.get_env("CLOUDFLARE_ACCOUNT_ID") ||
    raise "CLOUDFLARE_ACCOUNT_ID is missing. Configure it with the Cloudflare account ID for R2."

cloudflare_r2_bucket =
  System.get_env("CLOUDFLARE_R2_BUCKET") ||
    raise "CLOUDFLARE_R2_BUCKET is missing. Configure it with the Cloudflare R2 bucket name."

r2_access_key_id =
  System.get_env("R2_ACCESS_KEY_ID") ||
    raise "R2_ACCESS_KEY_ID is missing. Configure it with the Cloudflare R2 access key."

r2_secret_access_key =
  System.get_env("R2_SECRET_ACCESS_KEY") ||
    raise "R2_SECRET_ACCESS_KEY is missing. Configure it with the Cloudflare R2 secret key."

config :req_llm, load_dotenv: false
config :llm_db, load_dotenv: false

config :autopublish_ai, :dev_routes, true
config :autopublish_ai, :show_manual_scan_actions, true

config :autopublish_ai, AutopublishAi.Content.Resources.Article,
  storage: [
    service:
      {AshStorage.Service.S3,
       bucket: cloudflare_r2_bucket,
       endpoint_url: "https://#{cloudflare_account_id}.r2.cloudflarestorage.com",
       access_key_id: r2_access_key_id,
       secret_access_key: r2_secret_access_key}
  ]

config :autopublish_ai,
       :keyword_research_suggestions_provider,
       AutopublishAi.Api.KeywordResearchSuggestions.TestFixture

config :autopublish_ai,
       :brand_keyword_research_provider,
       AutopublishAi.Api.BrandKeywordResearch.TestFixture

config :autopublish_ai,
       :site_landing_page_scraper_provider,
       AutopublishAi.Api.SiteBrandIngestion.ScraperTestFixture

config :autopublish_ai,
       :google_search_console_provider,
       AutopublishAi.Api.GoogleSearchConsole.HttpProvider

config :autopublish_ai,
       :site_inspector_provider,
       AutopublishAi.Api.SiteInspector.TestFixture

config :autopublish_ai,
       :site_landing_page_embedding_provider,
       AutopublishAi.Api.SiteBrandIngestion.EmbeddingTestFixture

config :autopublish_ai,
       :article_generation_provider,
       AutopublishAi.Api.ArticleGeneration.OpenRouter

config :autopublish_ai,
       :article_generation_backup_provider,
       AutopublishAi.Api.ArticleGeneration.Gemini

config :autopublish_ai,
       :brand_analysis_provider,
       AutopublishAi.Api.BrandAnalysis.OpenRouter

config :autopublish_ai,
       :visibility_scan_provider,
       AutopublishAi.Api.VisibilityScan.OpenRouter

config :autopublish_ai,
       :youtube_metadata_provider,
       AutopublishAi.Api.YouTubeMetadata.OEmbed

config :autopublish_ai, AutopublishAi.Vault,
  ciphers: [
    aes_gcm: {
      Cloak.Ciphers.AES.GCM,
      tag: "AES.GCM.V1",
      key: Base.decode64!("MDEyMzQ1Njc4OUFCQ0RFRjAxMjM0NTY3ODlBQkNERUY="),
      iv_length: 12
    }
  ]

config :autopublish_ai, AutopublishAi.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "autopublish_ai_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

path_prefix = Path.expand("../bin", __DIR__)
current_path = System.get_env("PATH") || raise("Expected PATH to be set for dev watchers")
System.put_env("PATH", path_prefix <> ":" <> current_path)

config :autopublish_ai, AutopublishAiWeb.Endpoint,
  static_url: [host: "localhost", port: 5173],
  url: [host: "localhost", port: 4000],
  http: [ip: {0, 0, 0, 0, 0, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base:
    "dev-secret-key-base-dev-secret-key-base-dev-secret-key-base-dev-secret-key-base",
  watchers: [
    {
      System.find_executable("npm") ||
        raise("Expected npm to be available for the knowledge center watcher"),
      [
        "run",
        "dev",
        "--",
        "--port",
        "4100",
        cd: "infra/cloudflare/knowledge-center"
      ]
    }
  ],
  live_reload: [
    patterns: [
      ~r"priv/static/.*(js|css|png|jpeg|jpg|gif|svg)$",
      ~r"lib/autopublish_ai_web/(controllers|live|components)/.*(ex|heex)$"
    ]
  ]

config :autopublish_ai, :knowledge_center, base_url: "http://help.localhost:4000"

config :autopublish_ai, :help_center_proxy,
  host: "help.localhost",
  upstream_base_url: "http://127.0.0.1:4100"

config :autopublish_ai, AutopublishAi.Mailer, adapter: Swoosh.Adapters.Local

config :phoenix_live_reload,
  dirs: [
    "priv/static",
    "lib/autopublish_ai_web/controllers",
    "lib/autopublish_ai_web/live",
    "lib/autopublish_ai_web/components",
    "assets/css",
    "assets/js",
    "assets/svelte"
  ],
  backend: :fs_poll,
  backend_opts: [interval: 1000]

config :phoenix_live_view,
  colocated_js: [
    target_directory: Path.expand("../assets/node_modules/phoenix-colocated", __DIR__)
  ]

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

config :swoosh, :api_client, false

# Path to install SaladUI components
config :salad_ui, components_path: Path.join(File.cwd!(), "lib/autopublish_ai_web/components")
