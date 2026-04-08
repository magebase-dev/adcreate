import Config

config :autopublish_ai, :dev_routes, false
config :autopublish_ai, :show_manual_scan_actions, false
config :autopublish_ai, :allow_synthetic_visibility_scans, false

config :autopublish_ai, AutopublishAiWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

config :logger, level: :warning

config :swoosh, api_client: Swoosh.ApiClient.Req

# Runtime production configuration lives in runtime.exs.
