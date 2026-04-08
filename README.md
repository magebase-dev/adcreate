# AutoPublish AI Phoenix Scaffold

Phoenix + Elixir scaffold for an autonomous content platform with Ash, AshTypescript, LiveSvelte, Fly.io deployment, and Cloudflare edge delivery.

## Stack

- Elixir `1.17` / OTP `27`
- Phoenix `1.7`
- Ash + AshPostgres + AshTypescript
- LiveView + LiveSvelte
- Lucide icons via `lucide_icons` and the shared `AutopublishAiWeb.UIIcons` wrapper
- Supabase Postgres via `DATABASE_URL`
- Fly.io managed deployment
- Cloudflare Worker + R2 + DNS + cache rules

## Icon Usage

Use Lucide icons for every new or refactored SVG icon. Prefer `Lucideicons.<icon_name>` directly in HEEx when the icon name is static, and use the shared `AutopublishAiWeb.UIIcons` wrapper for dynamic icon names that come from content metadata or page configuration. Do not add hand-written SVG icon sets.

## Included Route Surface

- Public pages: `/`, `/pricing`, `/product-tour`, `/ai-writer`, `/auto-blogging`, `/youtube-to-blog-post`, `/ai-search-visibility`, `/google-search-console`, `/wordpress`, `/shopify-ai-app`, `/micro-tools`, `/micro-tools/:slug`, `/blog`, `/blog/:slug`, `/chatgpt-vs-autopublishai`, `/privacy-policy`, `/term-of-use`
- Product pages: `/auth`, `/onboarding`, `/dashboard/**`
- API contract scaffold under `/api/**` based on the full product route inventory
- AshTypescript endpoints: `/rpc/run`, `/rpc/validate`

## Local Setup

1. Install runtime prerequisites:
   - Elixir 1.17+
   - Erlang/OTP 27+
   - Node.js 22+
   - PostgreSQL 16+
1. Copy env values:

```bash
cp .env.example .env
```

1. Install deps and prepare DB:

```bash
mix setup
```

This also configures the repo-local git hooks path so the Lefthook pre-commit checks run automatically.

1. Start server:

```bash
mix phx.server
```

## Type Generation

Generate TypeScript RPC/types from Ash resources:

```bash
mix types.gen
```

Output file is configured at `assets/js/ash_rpc.ts`.

## Deployment

### Fly.io

- App config: `fly.toml`
- Docker release image: `Dockerfile`
- Migration command: `AutopublishAi.Release.migrate`

### Cloudflare

- Worker config: `infra/cloudflare/worker/wrangler.toml`
- R2 + Worker deploy: Wrangler CLI (`wrangler r2 bucket create`, `wrangler deploy`)

## GitHub Actions

- `CI`: pull requests run format, compile, asset build, and tests
- `Deploy` on `main`: runs tests, validates a production release build, runs production migrations against `GH_ACTIONS_DATABASE_URL`, syncs Fly runtime secrets, deploys Fly without the remote release command, deploys the Cloudflare Worker, and then reconciles Cloudflare DNS through the direct API helper with the Fly hostname target
- `Cloudflare Bootstrap`: manual Wrangler workflow for initial R2 bucket creation and direct Cloudflare API DNS provisioning

Required GitHub secrets for `Deploy`:

- `FLY_API_TOKEN`
- `DATABASE_URL`
- `GH_ACTIONS_DATABASE_URL`
- `SECRET_KEY_BASE`
- `CLOAK_KEY`
- `BREVO_API_KEY`
- `CLOUDFLARE_API_TOKEN`
- `CLOUDFLARE_ACCOUNT_ID`
- `CLOUDFLARE_ZONE_ID`

Optional GitHub secrets that are synced to Fly when present:

- `CLOUDFLARE_R2_BUCKET`
- `OPENAI_API_KEY`
- `OPENROUTER_API_KEY`
- `LEMONSQUEEZY_VARIANTS`

## Notes

- This scaffold intentionally includes explicit `501 not_implemented` responses for API routes not implemented yet.
- Runtime hard-fails when required production environment variables are missing.
