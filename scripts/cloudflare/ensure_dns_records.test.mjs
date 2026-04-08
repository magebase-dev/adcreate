import assert from "node:assert/strict";
import test from "node:test";

const scriptUrl = new URL("./ensure_dns_records.mjs", import.meta.url);

test("treats an existing same-type record as unchanged when the exact lookup misses it", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "root-cname",
              type: "CNAME",
              name: "autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({ success: true, result: [] });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "c1",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        return Response.json(
          {
            success: false,
            errors: [
              {
                code: 81053,
                message:
                  "An A, AAAA, or CNAME record with that host already exists.",
              },
            ],
          },
          { status: 400 },
        );
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=same-type-record-miss-${Date.now()}`);

    assert.equal(
      calls.some(
        ({ method, url }) => method === "POST" && url.endsWith("/dns_records"),
      ),
      false,
    );
    assert.equal(
      calls.some(
        ({ method, url }) =>
          method === "DELETE" && url.includes("/dns_records/"),
      ),
      false,
    );
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});

test("updates a conflicting same-type CNAME in place", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({ success: true, result: [] });
      }

      if (url.includes("/dns_records?name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "stale-cname",
              type: "CNAME",
              name: "autopublishai.com",
              content: "old.example.com",
              proxied: false,
              ttl: 120,
            },
          ],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.endsWith("/dns_records/stale-cname") && method === "PUT") {
        return Response.json({
          success: true,
          result: {
            id: "stale-cname",
            type: "CNAME",
            name: "autopublishai.com",
            content: "autopublishai.fly.dev",
            proxied: true,
            ttl: 1,
          },
        });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        throw new Error("unexpected POST for stale same-type CNAME");
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=replace-stale-cname-${Date.now()}`);

    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "PUT" && url.endsWith("/dns_records/stale-cname"),
      ).length,
      1,
    );
    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "DELETE" && url.includes("/dns_records/"),
      ).length,
      0,
    );
    assert.equal(
      calls.filter(
        ({ method, url }) => method === "POST" && url.endsWith("/dns_records"),
      ).length,
      0,
    );
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});

test("updates a stale same-type record in place when the exact lookup misses it", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({ success: true, result: [] });
      }

      if (url.includes("/dns_records?name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "stale-root",
              type: "CNAME",
              name: "autopublishai.com",
              content: "old.example.com",
              proxied: false,
              ttl: 120,
            },
            {
              id: "conflict-a",
              type: "A",
              name: "autopublishai.com",
              content: "198.51.100.4",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.endsWith("/dns_records/conflict-a") && method === "DELETE") {
        return Response.json({ success: true, result: { id: "conflict-a" } });
      }

      if (url.endsWith("/dns_records/stale-root") && method === "PUT") {
        return Response.json({
          success: true,
          result: {
            id: "stale-root",
            type: "CNAME",
            name: "autopublishai.com",
            content: "autopublishai.fly.dev",
            proxied: true,
            ttl: 1,
          },
        });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        return Response.json({
          success: true,
          result: { id: "unexpected-post" },
        });
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=update-stale-same-type-${Date.now()}`);

    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "PUT" && url.endsWith("/dns_records/stale-root"),
      ).length,
      1,
    );
    assert.equal(
      calls.some(
        ({ method, url }) => method === "POST" && url.endsWith("/dns_records"),
      ),
      false,
    );
    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "DELETE" && url.endsWith("/dns_records/stale-root"),
      ).length,
      0,
    );
    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "DELETE" && url.endsWith("/dns_records/conflict-a"),
      ).length,
      1,
    );
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});

test("updates an exact stale CNAME in place", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];
  let deleteCount = 0;
  let postCount = 0;

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "stale-root",
              type: "CNAME",
              name: "autopublishai.com",
              content: "old.example.com",
              proxied: false,
              ttl: 120,
            },
          ],
        });
      }

      if (url.includes("/dns_records?name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "stale-root",
              type: "CNAME",
              name: "autopublishai.com",
              content: "old.example.com",
              proxied: false,
              ttl: 120,
            },
          ],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.endsWith("/dns_records/stale-root") && method === "PUT") {
        return Response.json({
          success: true,
          result: {
            id: "stale-root",
            type: "CNAME",
            name: "autopublishai.com",
            content: "autopublishai.fly.dev",
            proxied: true,
            ttl: 1,
          },
        });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        throw new Error("unexpected POST for exact stale CNAME");
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=exact-stale-cname-${Date.now()}`);

    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "PUT" && url.endsWith("/dns_records/stale-root"),
      ).length,
      1,
    );
    assert.equal(deleteCount, 0);
    assert.equal(postCount, 0);
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});

test("retries creating a CNAME after conflicting records keep returning 81053", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];
  let deleteCount = 0;
  let postCount = 0;

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "root-cname",
              type: "CNAME",
              name: "autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({ success: true, result: [] });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result:
            deleteCount >= 2
              ? []
              : [
                  {
                    id: "conflict-a",
                    type: "A",
                    name: "www.autopublishai.com",
                    content: "66.241.125.124",
                    proxied: true,
                    ttl: 1,
                  },
                ],
        });
      }

      if (url.endsWith("/dns_records/conflict-a") && method === "DELETE") {
        deleteCount += 1;
        return Response.json({ success: true, result: { id: "conflict-a" } });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        postCount += 1;

        if (postCount < 3) {
          return Response.json(
            {
              success: false,
              errors: [
                {
                  code: 81053,
                  message:
                    "An A, AAAA, or CNAME record with that host already exists.",
                },
              ],
            },
            { status: 400 },
          );
        }

        return Response.json({
          success: true,
          result: { id: `cname-${postCount}` },
        });
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=conflict-retry-${Date.now()}`);

    assert.equal(postCount, 3);
    assert.equal(deleteCount, 2);
    assert.equal(
      calls.filter(
        ({ method, url }) =>
          method === "DELETE" && url.includes("/dns_records/"),
      ).length,
      2,
    );
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});

test("retries creating a record when Cloudflare returns 81058 for an empty authoritative zone", async () => {
  const originalFetch = globalThis.fetch;
  const originalEnv = {
    CLOUDFLARE_API_TOKEN: process.env.CLOUDFLARE_API_TOKEN,
    CLOUDFLARE_ZONE_ID: process.env.CLOUDFLARE_ZONE_ID,
    CLOUDFLARE_DOMAIN: process.env.CLOUDFLARE_DOMAIN,
    CLOUDFLARE_ROOT_CNAME_TARGET: process.env.CLOUDFLARE_ROOT_CNAME_TARGET,
    CLOUDFLARE_DNS_RETRY_DELAY_MS: process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS,
    CLOUDFLARE_ENABLE_WILDCARD_RECORD:
      process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD,
    CLOUDFLARE_WWW_TARGET: process.env.CLOUDFLARE_WWW_TARGET,
    CLOUDFLARE_WILDCARD_TARGET: process.env.CLOUDFLARE_WILDCARD_TARGET,
  };

  const calls = [];
  let postCount = 0;
  let nameLookupCount = 0;

  try {
    process.env.CLOUDFLARE_API_TOKEN = "token";
    process.env.CLOUDFLARE_ZONE_ID = "zone";
    process.env.CLOUDFLARE_DOMAIN = "autopublishai.com";
    process.env.CLOUDFLARE_ROOT_CNAME_TARGET = "autopublishai.fly.dev";
    process.env.CLOUDFLARE_DNS_RETRY_DELAY_MS = "0";
    delete process.env.CLOUDFLARE_ENABLE_WILDCARD_RECORD;
    delete process.env.CLOUDFLARE_WWW_TARGET;
    delete process.env.CLOUDFLARE_WILDCARD_TARGET;

    globalThis.fetch = async (url, options = {}) => {
      const method = options.method || "GET";
      calls.push({ url, method });

      if (url.includes("/dns_records?type=CNAME&name=autopublishai.com")) {
        return Response.json({ success: true, result: [] });
      }

      if (url.includes("/dns_records?name=autopublishai.com")) {
        nameLookupCount += 1;

        return Response.json({
          success: true,
          result:
            nameLookupCount >= 3
              ? [
                  {
                    id: "root-cname",
                    type: "CNAME",
                    name: "autopublishai.com",
                    content: "autopublishai.fly.dev",
                    proxied: true,
                    ttl: 1,
                  },
                ]
              : [],
        });
      }

      if (url.includes("/dns_records?type=CNAME&name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.includes("/dns_records?name=www.autopublishai.com")) {
        return Response.json({
          success: true,
          result: [
            {
              id: "www-cname",
              type: "CNAME",
              name: "www.autopublishai.com",
              content: "autopublishai.fly.dev",
              proxied: true,
              ttl: 1,
            },
          ],
        });
      }

      if (url.endsWith("/dns_records") && method === "POST") {
        postCount += 1;

        if (postCount === 1) {
          return Response.json(
            {
              success: false,
              errors: [
                {
                  code: 81058,
                  message: "An identical record already exists.",
                },
              ],
            },
            { status: 400 },
          );
        }

        throw new Error("unexpected retry POST for empty authoritative zone");
      }

      throw new Error(`unexpected fetch ${method} ${url}`);
    };

    await import(`${scriptUrl.href}?case=identical-record-${Date.now()}`);

    assert.equal(
      calls.some(
        ({ method, url }) =>
          method === "DELETE" && url.includes("/dns_records/"),
      ),
      false,
    );
    assert.equal(postCount, 1);
    assert.equal(nameLookupCount, 3);
  } finally {
    globalThis.fetch = originalFetch;

    for (const [key, value] of Object.entries(originalEnv)) {
      if (value == null) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
});
