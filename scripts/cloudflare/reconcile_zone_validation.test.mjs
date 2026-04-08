import assert from "node:assert/strict";
import test from "node:test";

import { ensureCloudflareDnsRecords } from "../../infra/cloudflare/dns/reconcile.mjs";

test("fails fast when validateZone is enabled and the zone does not manage the domain", async () => {
  const calls = [];

  const fetchImpl = async (url, options = {}) => {
    const method = options.method || "GET";
    calls.push({ url, method });

    if (url.endsWith("/zones/wrong-zone")) {
      return Response.json({
        success: true,
        result: {
          id: "wrong-zone",
          name: "genfix.com.au",
        },
      });
    }

    throw new Error(`unexpected fetch ${method} ${url}`);
  };

  await assert.rejects(
    ensureCloudflareDnsRecords({
      apiToken: "token",
      zoneId: "wrong-zone",
      domain: "autopublishai.com",
      rootTarget: "autopublishai.fly.dev",
      validateZone: true,
      retryDelayMs: 0,
      fetchImpl,
      logger: { log() {} },
    }),
    /Cloudflare zone genfix\.com\.au does not manage domain autopublishai\.com/,
  );

  assert.equal(
    calls.some(({ url }) => url.includes("/dns_records")),
    false,
  );
});
