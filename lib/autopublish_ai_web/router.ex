defmodule AutopublishAiWeb.Router do
  @moduledoc "Main router defining public, dashboard, RPC, and API surfaces."

  use AutopublishAiWeb, :router

  import Phoenix.LiveDashboard.Router

  alias AutopublishAiWeb.Plugs.RequireAuthPlug
  alias AutopublishAiWeb.SessionAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug AutopublishAiWeb.Plugs.PutLocale
    plug :fetch_live_flash
    plug :put_root_layout, html: {AutopublishAiWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug :fetch_session
  end

  pipeline :require_auth do
    plug RequireAuthPlug
  end

  scope "/", AutopublishAiWeb do
    pipe_through :browser

    get "/sitemap.xml", SitemapController, :index
    get "/robots.txt", RobotsController, :index
    get "/og/:slug", OgImagesController, :show
    get "/cover/:slug", CoverImagesController, :show

    get "/authors", PublicController, :authors

    get "/", PublicController, :page
    get "/blogs-hosting", PublicController, :page
    get "/pricing", PublicController, :page
    get "/product-tour", PublicController, :page
    get "/themes", PublicController, :page
    get "/ai-writer", PublicController, :page
    get "/auto-blogging", PublicController, :page
    get "/youtube-to-blog-post", PublicController, :page
    get "/ai-search-visibility", PublicController, :page
    get "/google-search-console", PublicController, :page
    get "/wordpress", PublicController, :page
    get "/shopify-ai-app", PublicController, :page
    get "/micro-tools", PublicController, :page
    get "/micro-tools/:slug", PublicController, :page
    get "/blog", PublicController, :page
    get "/blog/:slug", PublicController, :page
    get "/chatgpt-vs-autopublishai", PublicController, :page
    get "/privacy-policy", PublicController, :page
    get "/term-of-use", PublicController, :page
    get "/posts/:slug", ManagedBlogController, :article
    get "/tags/:tag", ManagedBlogController, :tag

    get "/preview/:site_id", OrganicThemeController, :preview
    get "/preview/:site_id/posts/:slug", OrganicThemeController, :preview
    get "/preview/:site_id/tags/:tag", OrganicThemeController, :preview

    get "/preview/highway/:site_id", HighwayThemeController, :preview
    get "/preview/highway/:site_id/posts/:slug", HighwayThemeController, :preview
    get "/preview/highway/:site_id/tags/:tag", HighwayThemeController, :preview

    get "/preview/brute/:site_id", BruteThemeController, :preview
    get "/preview/brute/:site_id/posts/:slug", BruteThemeController, :preview
    get "/preview/brute/:site_id/tags/:tag", BruteThemeController, :preview

    get "/preview/transact/:site_id", TransactThemeController, :preview
    get "/preview/transact/:site_id/posts/:slug", TransactThemeController, :preview
    get "/preview/transact/:site_id/tags/:tag", TransactThemeController, :preview

    get "/preview/groovy/:site_id", GroovyThemeController, :preview
    get "/preview/groovy/:site_id/posts/:slug", GroovyThemeController, :preview
    get "/preview/groovy/:site_id/tags/:tag", GroovyThemeController, :preview
    get "/onboarding", PublicController, :page
  end

  scope "/", AutopublishAiWeb do
    pipe_through :browser

    get "/auth", AuthController, :show
    post "/auth/sign-in", AuthController, :sign_in
    post "/auth/sign-up", AuthController, :sign_up
    get "/auth/confirm-email", AuthController, :confirm_email
    get "/auth/team-invites/:token", AuthController, :accept_team_invite
    post "/auth/resend-confirmation", AuthController, :resend_confirmation
    get "/auth/forgot-password", AuthController, :forgot_password
    post "/auth/forgot-password", AuthController, :forgot_password
    get "/auth/reset-password", AuthController, :reset_password
    post "/auth/reset-password", AuthController, :reset_password
    post "/auth/oauth/google", AuthController, :oauth_google
    get "/auth/oauth/google/callback", AuthController, :oauth_callback
  end

  scope "/dashboard", AutopublishAiWeb do
    pipe_through :browser

    live_session :authenticated_dashboard,
      on_mount: [{SessionAuth, :require_authenticated_session}] do
      live "/", Dashboard.PageLive, :overview
      live "/sites", Dashboard.PageLive, :sites
      live "/sites/new", Dashboard.PageLive, :new_site
      live "/sites/:site_id", Dashboard.PageLive, :site_detail

      # Site-scoped content routes — all content creation and analytics pages are
      # scoped to a specific site so users with multiple sites get isolated views.
      live "/sites/:site_id/articles", Dashboard.PageLive, :site_articles
      live "/sites/:site_id/articles/new", Dashboard.PageLive, :site_new_article
      live "/sites/:site_id/articles/:article_id", Dashboard.PageLive, :site_article_detail
      live "/sites/:site_id/bulk-generate", Dashboard.PageLive, :site_bulk_generate
      live "/sites/:site_id/youtube-to-blog", Dashboard.PageLive, :site_youtube_to_blog
      live "/sites/:site_id/auto-blogging", Dashboard.PageLive, :site_auto_blogging
      live "/sites/:site_id/keyword-research", Dashboard.PageLive, :site_keyword_research
      live "/sites/:site_id/analytics", Dashboard.PageLive, :site_analytics
      live "/sites/:site_id/brand-analysis", Dashboard.PageLive, :site_brand_analysis
      live "/sites/:site_id/ai-visibility", Dashboard.PageLive, :site_ai_visibility
      live "/sites/:site_id/integrations", Dashboard.PageLive, :site_integrations
      live "/sites/:site_id/domains", Dashboard.PageLive, :site_domains
      live "/sites/:site_id/integrations/:provider", Dashboard.PageLive, :site_integration_detail
      live "/sites/:site_id/site-inspector", Dashboard.PageLive, :site_site_inspector
      live "/sites/:site_id/micro-tools", Dashboard.PageLive, :site_micro_tools
      live "/sites/:site_id/micro-tools/:slug", Dashboard.PageLive, :site_micro_tool_detail

      # Global (account-level) routes — not scoped to a specific site.
      live "/keyword-research", Dashboard.PageLive, :keyword_research
      live "/articles", Dashboard.PageLive, :articles
      live "/articles/new", Dashboard.PageLive, :new_article
      live "/articles/:article_id", Dashboard.PageLive, :article_detail
      live "/youtube-to-blog", Dashboard.PageLive, :youtube_to_blog
      live "/auto-blogging", Dashboard.PageLive, :auto_blogging
      live "/bulk-generate", Dashboard.PageLive, :bulk_generate
      live "/ai-visibility", Dashboard.PageLive, :ai_visibility
      live "/analytics", Dashboard.PageLive, :analytics
      live "/site-inspector", Dashboard.PageLive, :site_inspector
      live "/brand-analysis", Dashboard.PageLive, :brand_analysis
      live "/micro-tools", Dashboard.PageLive, :micro_tools
      live "/micro-tools/:slug", Dashboard.PageLive, :micro_tool_detail
      live "/integrations", Dashboard.PageLive, :integrations
      live "/integrations/:provider", Dashboard.PageLive, :integration_detail
      live "/billing", Dashboard.PageLive, :billing
      live "/team", Dashboard.PageLive, :team
      live "/settings", Dashboard.PageLive, :settings
    end
  end

  scope "/rpc", AutopublishAiWeb do
    pipe_through :api

    post "/run", RpcController, :run
    post "/validate", RpcController, :validate
  end

  scope "/api", AutopublishAiWeb.Api do
    pipe_through :api

    get "/health", HealthController, :show

    post "/auth/sign-in", BackendController, :sign_in
    post "/auth/sign-up", BackendController, :sign_up
    post "/auth/confirm-email", BackendController, :confirm_email
    post "/auth/forgot-password", BackendController, :forgot_password
    post "/auth/reset-password", BackendController, :reset_password
    post "/auth/oauth/google", BackendController, :oauth_google

    get "/workspaces/current", BackendController, :workspaces_current
    post "/sites", BackendController, :sites_create
    get "/sites", BackendController, :sites_index
    get "/sites/:site_id", BackendController, :sites_show

    post "/sites/:site_id/integrations/:provider/connect",
         BackendController,
         :integrations_connect

    post "/sites/:site_id/integrations/:provider/test", BackendController, :integrations_test
    patch "/sites/:site_id/integrations/:provider", BackendController, :integrations_update

    post "/keywords/research", BackendController, :keywords_research
    post "/briefs", BackendController, :briefs_create
    get "/briefs/:brief_id", BackendController, :briefs_show
    post "/site-inspector/run", BackendController, :site_inspector_run

    post "/articles", BackendController, :articles_create
    get "/articles", BackendController, :articles_index
    get "/articles/:article_id", BackendController, :articles_show
    patch "/articles/:article_id", BackendController, :articles_update
    post "/articles/:article_id/generate-outline", BackendController, :articles_generate_outline
    post "/articles/:article_id/generate-draft", BackendController, :articles_generate_draft

    post "/articles/:article_id/regenerate-section",
         BackendController,
         :articles_regenerate_section

    post "/articles/:article_id/seo-pass", BackendController, :articles_seo_pass
    post "/articles/:article_id/export", BackendController, :articles_export

    post "/youtube/import", BackendController, :youtube_import
    post "/images/generate", BackendController, :images_generate
    post "/schedules", BackendController, :schedules_create
    get "/schedules", BackendController, :schedules_index
    patch "/schedules/:schedule_id", BackendController, :schedules_update
    post "/schedules/:schedule_id/pause", BackendController, :schedules_pause

    post "/articles/:article_id/publish", BackendController, :articles_publish
    post "/sites/:site_id/gsc/connect", BackendController, :gsc_connect
    post "/sites/:site_id/gsc/sync", BackendController, :gsc_sync
    get "/sites/:site_id/analytics/summary", BackendController, :analytics_summary
    post "/visibility/projects", BackendController, :visibility_projects_create
    post "/visibility/projects/:project_id/scan", BackendController, :visibility_projects_scan

    get "/visibility/projects/:project_id/results",
        BackendController,
        :visibility_projects_results

    post "/tools/:tool_slug/run", BackendController, :tools_run
    get "/billing/usage", BackendController, :billing_usage
    post "/billing/checkout", BackendController, :billing_checkout
    post "/billing/portal", BackendController, :billing_portal
    post "/webhooks/stripe", BackendController, :webhooks_stripe
    post "/webhooks/shopify", BackendController, :webhooks_shopify
  end

  if Application.compile_env(:autopublish_ai, :dev_routes, true) do
    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: AutopublishAiWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  scope "/" do
    pipe_through [:browser, :require_auth]

    import AshAdmin.Router
    ash_admin "/admin"
  end
end
