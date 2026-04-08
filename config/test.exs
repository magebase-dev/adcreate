import Config

config :req_llm, load_dotenv: false
config :llm_db, load_dotenv: false

config :autopublish_ai, :dev_routes, false
config :autopublish_ai, :show_manual_scan_actions, true
config :autopublish_ai, :allow_synthetic_visibility_scans, true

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
       AutopublishAi.Api.GoogleSearchConsole.TestFixture

config :autopublish_ai,
       :site_inspector_provider,
       AutopublishAi.Api.SiteInspector.TestFixture

config :autopublish_ai,
       :site_landing_page_embedding_provider,
       AutopublishAi.Api.SiteBrandIngestion.EmbeddingTestFixture

config :autopublish_ai,
       :article_generation_provider,
       AutopublishAi.Api.ArticleGeneration.TestFixture

config :autopublish_ai,
       :article_generation_backup_provider,
       AutopublishAi.Api.ArticleGeneration.GeminiTestFixture

config :autopublish_ai,
       :brand_analysis_provider,
       AutopublishAi.Api.BrandAnalysis.TestFixture

config :autopublish_ai,
       :visibility_scan_provider,
       AutopublishAi.Api.VisibilityScan.TestFixture

config :autopublish_ai,
       :youtube_metadata_provider,
       AutopublishAi.Api.YouTubeMetadata.TestFixture

config :autopublish_ai, AutopublishAi.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "autopublish_ai_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :autopublish_ai, AutopublishAiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "test-secret-key-base-test-secret-key-base-test-secret-base-0123456789",
  server: false

config :autopublish_ai, Oban, testing: :manual

config :autopublish_ai, AutopublishAi.Content.Resources.Article,
  storage: [service: {AshStorage.Service.Test, []}]

config :autopublish_ai, AutopublishAi.Vault,
  ciphers: [
    aes_gcm: {
      Cloak.Ciphers.AES.GCM,
      tag: "AES.GCM.V1",
      key: Base.decode64!("MDEyMzQ1Njc4OUFCQ0RFRjAxMjM0NTY3ODlBQkNERUY="),
      iv_length: 12
    }
  ]

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :swoosh, :api_client, false
