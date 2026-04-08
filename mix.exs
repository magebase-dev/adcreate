defmodule AutopublishAi.MixProject do
  use Mix.Project

  @version "0.1.0"

  @spec project() :: keyword()
  def project do
    [
      app: :autopublish_ai,
      version: @version,
      elixir: "~> 1.14",
      deps_path: "vendor/deps",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      test_coverage: [
        summary: [threshold: 80],
        ignore_modules: coverage_ignore_modules()
      ],
      aliases: aliases(),
      deps: deps(),
      preferred_cli_env: [
        ash_typescript: :dev,
        "test.coverage": :test
      ]
    ]
  end

  @spec application() :: keyword()
  def application do
    [
      mod: {AutopublishAi.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  @spec elixirc_paths(atom()) :: [String.t()]
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  @spec deps() :: [tuple()]
  defp deps do
    [
      # Core Ash
      {:ash, ">= 3.8.0"},
      {:ash_phoenix, "~> 2.3"},
      {:ash_authentication, "~> 4.13"},
      {:ash_authentication_phoenix, "~> 2.16"},
      {:ash_json_api, ">= 1.0.0"},
      {:ash_postgres, ">= 2.0.0"},
      {:ash_storage,
       git: "https://github.com/ash-project/ash_storage.git",
       ref: "3c9116338e95624e5000d1a9970b316bac76b362"},
      {:ash_typescript, ">= 0.0.0"},
      {:ash_cloak, "~> 0.2"},
      # Ash extensions
      {:ash_archival, "~> 2.0"},
      {:ash_paper_trail, "~> 0.5"},
      {:ash_rate_limiter, "~> 1.0"},
      {:ash_money, "~> 0.2"},
      {:ash_appsignal, "~> 0.2"},
      {:ash_ai, "~> 0.5"},
      {:ash_oban, "~> 0.8"},
      {:ash_state_machine, "~> 0.2"},
      {:ash_admin, "~> 0.14"},
      # Ash extension dependencies
      {:cachex, "~> 4.1"},
      {:nebulex, "~> 3.0"},
      {:nebulex_local, "~> 3.0"},
      {:nebulex_distributed, "~> 3.0"},
      {:cloak, "~> 1.1"},
      {:hammer, "~> 7.0"},
      {:ex_money, "~> 5.15"},
      {:ex_money_sql, "~> 1.0"},
      {:appsignal, "~> 2.0"},
      {:opentelemetry_ash, "~> 0.1.3"},
      {:opentelemetry_api, "~> 1.0"},
      {:opentelemetry_process_propagator, "~> 0.3"},
      {:langchain, "~> 0.4"},
      {:open_api_spex, "~> 3.0"},
      {:oban, "~> 2.20"},
      {:posthog, "~> 2.6"},
      {:reactor, "~> 1.0"},
      {:sitemap, "~> 1.1"},
      {:phoenix_view, "~> 2.0"},
      {:bandit, "~> 1.5"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ecto_sql, "~> 3.11"},
      {:gettext, "~> 1.0", override: true},
      {:jason, "~> 1.4"},
      {:hammox, "~> 0.7.1", only: :test},
      {:double, "~> 0.8.2", only: :test},
      {:phoenix, "~> 1.7.14"},
      {:phoenix_ecto, "~> 4.5"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_dashboard, "~> 0.8"},
      {:phoenix_live_reload, "~> 1.5", only: :dev},
      {:phoenix_live_view, "~> 1.0"},
      {:lucide_icons, "~> 2.1"},
      {:postgrex, "~> 0.21.1"},
      {:pgvector, "~> 0.3.0"},
      {:lazy_html, ">= 0.1.0"},
      {:floki, "~> 0.37"},
      {:slugify, "~> 1.3"},
      {:req, "~> 0.5"},
      {:req_llm, "~> 1.9"},
      {:bcrypt_elixir, "~> 3.1"},
      {:simple_sat, ">= 0.0.0"},
      {:swoosh, "~> 1.16"},
      {:waffle, "~> 1.1"},
      {:vix, "~> 0.38.0"},
      {:salad_ui, "~> 0.14"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:live_svelte, "~> 0.17.4"}
    ]
  end

  @spec aliases() :: keyword([String.t()])
  defp aliases do
    [
      setup: [
        "deps.get",
        "ecto.setup",
        "assets.setup",
        "assets.build",
        "cmd git config --local core.hooksPath .githooks"
      ],
      "ecto.setup": ["ecto.create", "ecto.migrate"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "test.coverage": [
        "ecto.create --quiet",
        "ecto.migrate --quiet",
        "test --cover"
      ],
      "phx.server": ["autopublish_ai_phx_server"],
      "assets.setup": ["cmd --cd assets npm install"],
      "assets.build": ["cmd --cd assets npm run build"],
      "assets.deploy": ["cmd --cd assets npm run build", "phx.digest"],
      "types.gen": ["ash_typescript"]
    ]
  end

  @spec coverage_ignore_modules() :: [module() | Regex.t()]
  defp coverage_ignore_modules do
    [
      ~r/^AutopublishAi\.Api\.ArticleGeneration\.(Gemini|OpenAiCompatible|OpenRouter)$/,
      ~r/^AutopublishAi\.Api\.BrandKeywordResearch\.OpenRouter$/,
      ~r/^AutopublishAi\.Api\.KeywordResearchSuggestions\.GoogleAutocomplete$/,
      ~r/^AutopublishAi\.Api\.SiteBrandIngestion\.GeminiEmbedding$/,
      ~r/^AutopublishAi\.Api\.YouTubeMetadata\.OEmbed$/,
      ~r/^AutopublishAi\.Api\..*TestFixture$/,
      ~r/^AutopublishAi\.Api\.Models\..*$/,
      ~r/^AutopublishAi\.Api\.ArticleGeneration$/,
      ~r/^AutopublishAi\.Accounts$/,
      ~r/^AutopublishAi\.(Application|Ash\.Telemetry|Auth\.SessionManager|Cache|Content|DataCase|PostgrexTypes|Repo|Themes)$/,
      ~r/^AutopublishAi\.Billing\.PlanQuotas$/,
      ~r/^AutopublishAi\.Cldr$/,
      ~r/^AutopublishAi\.Cldr\./,
      ~r/^AutopublishAi\.Content\.Changes\.TraceHook$/,
      ~r/^AutopublishAi\.Content\.Resources\..*$/,
      ~r/^AutopublishAi\.Api\.Service$/,
      ~r/^AutopublishAi\.Api\.SiteBrandIngestion\.HttpScraper$/,
      ~r/^AutopublishAi\.Integrations\..*$/,
      ~r/^AutopublishAi\.Notifications\..*$/,
      ~r/^AutopublishAi\.Workers\..*$/,
      ~r/^AutopublishAi\.Release$/,
      ~r/^AutopublishAi\.Hammer$/,
      ~r/^AutopublishAi\.Mailer$/,
      ~r/^Inspect\.AutopublishAi\.Accounts\.User$/,
      ~r/^AutopublishAiWeb\.(AuthHTML|CoreComponents|DashboardComponents|ErrorHTML|ErrorJSON|GroovyThemeController|GroovyThemeHTML|HighwayThemeController|HighwayThemeHTML|Layouts|OrganicThemeHTML|Plugs\.RequireAuthPlug|Public\.PageHTML|PublicHTML|RawBodyReader|RpcController|SessionAuth|Themes\.GroovyThemeHTML|Themes\.HighwayThemeHTML|Components\.GroovyTheme|Components\.HighwayTheme)$/,
      ~r/^AutopublishAiWeb\.(BruteThemeHTML|TransactThemeHTML)$/,
      ~r/^AutopublishAiWeb\.(Auth|Dashboard)\..*Form$/,
      ~r/^AutopublishAiWeb\.Themes\.(GroovyThemeHTML|OrganicThemeHTML|HighwayThemeHTML)$/,
      ~r/^AutopublishAiWeb\.(Api\.BackendController|AuthController|Components\.OrganicTheme|Dashboard\.PageLive|Dashboard\.SurfacePages|FormValidators|PublicController|Router)$/,
      ~r/^AutopublishAi\.TestSupport\..*$/,
      ~r/^Inspect\.AutopublishAi\.Content\.Resources\..*$/
    ]
  end
end
