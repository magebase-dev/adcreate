import assert from "node:assert/strict";
import test from "node:test";

import { buildDesiredRecords, parseBoolean } from "./dns_records.mjs";

test("buildDesiredRecords returns apex, www, and wildcard CNAME records", () => {
  assert.deepEqual(
    buildDesiredRecords({
      domain: "autopublishai.com",
      rootTarget: "autopublishai.fly.dev",
      wildcardEnabled: true,
    }),
    [
      {
        type: "CNAME",
        name: "@",
        content: "autopublishai.fly.dev",
        proxied: true,
        ttl: 1,
      },
      {
        type: "CNAME",
        name: "www",
        content: "autopublishai.fly.dev",
        proxied: true,
        ttl: 1,
      },
      {
        type: "CNAME",
        name: "*",
        content: "autopublishai.fly.dev",
        proxied: true,
        ttl: 1,
      },
    ],
  );
});

test("buildDesiredRecords requires a Fly hostname target", () => {
  assert.throws(
    () => buildDesiredRecords({ domain: "autopublishai.com", rootTarget: "" }),
    /rootTarget is required/,
  );
});

test("parseBoolean handles explicit and default values", () => {
  assert.equal(parseBoolean("true"), true);
  assert.equal(parseBoolean("1"), true);
  assert.equal(parseBoolean("false"), false);
  assert.equal(parseBoolean(undefined, true), true);
  assert.throws(() => parseBoolean("not-a-bool"), /Invalid boolean value/);
});
