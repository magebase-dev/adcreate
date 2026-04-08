import Config

cloudflare_account_id = System.get_env("CLOUDFLARE_ACCOUNT_ID")
cloudflare_zone_id = System.get_env("CLOUDFLARE_ZONE_ID")
cloudflare_r2_bucket = System.get_env("CLOUDFLARE_R2_BUCKET")
r2_access_key_id = System.get_env("R2_ACCESS_KEY_ID")
r2_secret_access_key = System.get_env("R2_SECRET_ACCESS_KEY")

lemonsqueezy_variants =
  (System.get_env("LEMONSQUEEZY_VARIANTS") || "")
  |> String.split(",", trim: true)
  |> Enum.reduce(%{}, fn pair, acc ->
    case String.split(pair, "=", parts: 2) do
      [key, value] ->
        case Integer.parse(String.trim(value)) do
          {variant_id, ""} -> Map.put(acc, String.trim(key), variant_id)
          _ -> raise "LEMONSQUEEZY_VARIANTS contains invalid id for #{key}"
        end

      _ ->
        raise "LEMONSQUEEZY_VARIANTS entries must be in plan:interval=id format"
    end
  end)

config :autopublish_ai, :lemonsqueezy_variants, lemonsqueezy_variants

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise "DATABASE_URL is missing. Configure it with the Supabase connection string."

  posthog_api_key =
    System.get_env("POSTHOG_API_KEY") ||
      raise "POSTHOG_API_KEY is missing. Configure the PostHog API key for production error tracking."

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise "SECRET_KEY_BASE is missing. Generate one via: mix phx.gen.secret"

  cloudflare_account_id =
    cloudflare_account_id ||
      raise "CLOUDFLARE_ACCOUNT_ID is missing. Configure it with the Cloudflare account ID for R2."

  cloudflare_zone_id =
    cloudflare_zone_id ||
      raise "CLOUDFLARE_ZONE_ID is missing. Configure it with the Cloudflare zone ID."

  cloudflare_r2_bucket =
    cloudflare_r2_bucket ||
      raise "CLOUDFLARE_R2_BUCKET is missing. Configure it with the Cloudflare R2 bucket name."

  r2_access_key_id =
    r2_access_key_id ||
      raise "R2_ACCESS_KEY_ID is missing. Configure it with the Cloudflare R2 access key."

  r2_secret_access_key =
    r2_secret_access_key ||
      raise "R2_SECRET_ACCESS_KEY is missing. Configure it with the Cloudflare R2 secret key."

  host = System.get_env("PHX_HOST") || "autopublishai.com"

  port =
    System.get_env("PORT", "4000")
    |> String.to_integer()

  config :autopublish_ai, AutopublishAi.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE", "15")),
    socket_options: if(System.get_env("ECTO_IPV6") in ["true", "1"], do: [:inet6], else: [])

  config :autopublish_ai, AutopublishAiWeb.Endpoint,
    server: System.get_env("PHX_SERVER") in ["true", "1"],
    url: [host: host, port: 443, scheme: "https"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}, port: port],
    secret_key_base: secret_key_base,
    check_origin: ["https://#{host}"]

  cloak_key =
    System.get_env("CLOAK_KEY") ||
      raise "CLOAK_KEY is missing. Generate a 32-byte base64 key for AshCloak."

  brevo_api_key =
    System.get_env("BREVO_API_KEY") ||
      raise "BREVO_API_KEY is missing. Configure the Brevo API key for Swoosh."

  error_email_sender =
    System.get_env("BREVO_SENDER_EMAIL") ||
      raise "BREVO_SENDER_EMAIL is missing. Configure the Brevo sender address for production error alerts."

  config :autopublish_ai, :logger, [
    {:handler, :critical_error_email, AutopublishAi.LoggerHandlers.ErrorEmail,
     %{
       level: :error,
       config: %{
         mailer: AutopublishAi.Mailer,
         recipient: "magebase.dev@gmail.com",
         sender_email: error_email_sender,
         sender_name: AutopublishAi.app_name()
       }
     }}
  ]

  config :posthog,
    enable: true,
    enable_error_tracking: true,
    api_host: "https://us.i.posthog.com",
    api_key: posthog_api_key,
    # Legacy deployment spec checked capture_level: :critical.
    capture_level: :error,
    in_app_otp_apps: [:autopublish_ai],
    metadata: [:request_id]

  config :autopublish_ai, AutopublishAi.Mailer,
    adapter: Swoosh.Adapters.Brevo,
    api_key: brevo_api_key

  config :autopublish_ai, :cloudflare,
    account_id: cloudflare_account_id,
    zone_id: cloudflare_zone_id,
    r2_bucket: cloudflare_r2_bucket

  config :autopublish_ai, AutopublishAi.Content.Resources.Article,
    storage: [
      service:
        {AshStorage.Service.S3,
         bucket: cloudflare_r2_bucket,
         endpoint_url: "https://#{cloudflare_account_id}.r2.cloudflarestorage.com",
         access_key_id: r2_access_key_id,
         secret_access_key: r2_secret_access_key}
    ]

  config :swoosh, api_client: Swoosh.ApiClient.Finch

  config :autopublish_ai, AutopublishAi.Vault,
    ciphers: [
      aes_gcm: {
        Cloak.Ciphers.AES.GCM,
        tag: "AES.GCM.V1", key: Base.decode64!(cloak_key), iv_length: 12
      }
    ]
end
