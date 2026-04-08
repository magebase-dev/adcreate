# Cloudflare Edge, R2, DNS, and Cache Scaffolding

This folder contains Cloudflare infrastructure and edge runtime scaffolding for the Phoenix/Fly deployment.

## Layout

- `worker/`: Cloudflare Worker that serves `/cdn/*` from R2 and proxies dynamic traffic to Fly origin with edge caching.
- `worker/wrangler.toml`: Worker, route, R2 binding, and runtime vars.
- `takumi-og-worker/`: Dedicated OpenNext + Takumi worker mounted on `/og/*` for social-card rendering across Phoenix marketing, blog, and theme preview routes.
- `dns/reconcile.mjs`: shared Cloudflare DNS reconciliation helper used by the deploy scripts.

## Worker Behavior

- `GET`/`HEAD` requests to `/cdn/*`:
  - Read object from `ASSETS` R2 bucket.
  - Apply immutable cache headers.
  - Store/retrieve from Cloudflare edge cache.
- All other routes:
  - Proxy request to `ORIGIN_URL` (Fly app).
  - Apply short-lived dynamic caching for successful responses.
- `GET` requests to `/og/:slug`:
  - Handled by the `takumi-og-worker/` OpenNext package.
  - Render Takumi-powered OG images from Next route handlers using the query payload produced by Phoenix controllers.

## Provision R2 + Bootstrap DNS

```bash
npx wrangler r2 bucket create autopublishai-assets
CLOUDFLARE_API_TOKEN='<api_token>' \
CLOUDFLARE_ZONE_ID='<zone_id>' \
CLOUDFLARE_DOMAIN='autopublishai.com' \
CLOUDFLARE_ROOT_CNAME_TARGET='autopublishai.fly.dev' \
CLOUDFLARE_ENABLE_WILDCARD_RECORD='true' \
node scripts/cloudflare/ensure_dns_records.mjs
```

## DNS and Route Notes

- The DNS helper upserts proxied CNAME records for the apex, `www`, and optional wildcard targets directly through the Cloudflare API.
- Configure an orange-cloud proxied CNAME for the root hostname in Cloudflare DNS and point it at the Fly app hostname.
- Ensure `routes` in `infra/cloudflare/worker/wrangler.toml` matches your zone and host.
- Dynamic and static caching policies are handled inside `worker/src/index.ts` via explicit cache headers and edge cache API usage.

## Required Secrets for GitHub Actions

- `CLOUDFLARE_API_TOKEN`
- `CLOUDFLARE_ACCOUNT_ID`
- `CLOUDFLARE_ZONE_ID`
- `FLY_API_TOKEN`

The DNS helper uses the Cloudflare DNS API directly, so no Pulumi backend or state bucket is required.

## Required Runtime Vars in `wrangler.toml`

- `ORIGIN_URL`
- `STATIC_PREFIX`
- `DYNAMIC_CACHE_SECONDS`
- `STATIC_CACHE_SECONDS`

## One-Time Bootstrap via GitHub Actions

- Run `.github/workflows/cloudflare-bootstrap.yml` once to create the R2 bucket and upsert the DNS records with the Fly hostname input through the direct Cloudflare API helper.
- The main deploy workflow now deploys both the edge proxy worker and the Takumi OG worker, then runs `scripts/cloudflare/ensure_dns_records.mjs` to reconcile the DNS records directly through the Cloudflare API.
