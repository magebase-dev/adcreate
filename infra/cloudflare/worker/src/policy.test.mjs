import assert from "node:assert/strict";
import test from "node:test";

import { primaryHostRedirectUrl, shouldBypassDynamicCache } from "./policy.js";

test("primaryHostRedirectUrl redirects www requests to the apex host", () => {
  const url = new URL("https://www.autopublishai.com/pricing?plan=growth");

  assert.equal(
    primaryHostRedirectUrl(url, "autopublishai.com"),
    "https://autopublishai.com/pricing?plan=growth",
  );
});

test("shouldBypassDynamicCache keeps authenticated and app routes uncached", () => {
  const dashboardRequest = new Request("https://autopublishai.com/dashboard", {
    headers: { cookie: "_autopublish_ai_key=session" },
  });

  assert.equal(
    shouldBypassDynamicCache(dashboardRequest, new URL(dashboardRequest.url)),
    true,
  );

  const websocketRequest = new Request(
    "https://autopublishai.com/live/websocket",
    {
      headers: { upgrade: "websocket" },
    },
  );

  assert.equal(
    shouldBypassDynamicCache(websocketRequest, new URL(websocketRequest.url)),
    true,
  );

  const publicRequest = new Request("https://autopublishai.com/pricing");

  assert.equal(
    shouldBypassDynamicCache(publicRequest, new URL(publicRequest.url)),
    false,
  );
});
