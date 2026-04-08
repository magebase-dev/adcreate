#!/usr/bin/env node

import { ensureCloudflareDnsRecords } from "../../infra/cloudflare/dns/reconcile.mjs";

const requiredEnv = (name) => {
  const value = process.env[name];

  if (!value || value.trim() === "") {
    throw new Error(`${name} is required`);
  }

  return value.trim();
};

const domain = requiredEnv("CLOUDFLARE_DOMAIN");
const previousRecordNameMode = process.env.CLOUDFLARE_DNS_RECORD_NAME_MODE;

process.env.CLOUDFLARE_DNS_RECORD_NAME_MODE = "api";

try {
  await ensureCloudflareDnsRecords({
    apiToken: requiredEnv("CLOUDFLARE_API_TOKEN"),
    zoneId: requiredEnv("CLOUDFLARE_ZONE_ID"),
    domain,
    rootTarget: requiredEnv("CLOUDFLARE_ROOT_CNAME_TARGET"),
    wildcardEnabled: process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD === "true",
    wwwTarget: (process.env.CLOUDFLARE_WWW_TARGET || "").trim(),
    wildcardTarget: (process.env.CLOUDFLARE_WILDCARD_TARGET || "").trim(),
    retryDelayMs: Number(process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS || "2000"),
    maxCreateAttempts: Number(
      process.env.CLOUDFLARE_DNS_MAX_CREATE_ATTEMPTS || "8",
    ),
  });
} finally {
  if (previousRecordNameMode == null) {
    delete process.env.CLOUDFLARE_DNS_RECORD_NAME_MODE;
  } else {
    process.env.CLOUDFLARE_DNS_RECORD_NAME_MODE = previousRecordNameMode;
  }
}
