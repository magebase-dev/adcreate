import assert from "node:assert/strict";
import test from "node:test";

import { decodeOgRequest, selectCardVariant } from "./og-payload.js";

test("decodeOgRequest normalizes marketing render requests", () => {
  const payload = decodeOgRequest(
    new URL(
      "https://autopublishai.com/og/landing?kind=marketing&page=landing&variant=landing&slug=landing&title=Growth+on+Autopilot&description=Fresh+content+without+manual+handoffs&site=AutoPublish+AI",
    ),
  );

  assert.deepEqual(payload, {
    kind: "marketing",
    page: "landing",
    variant: "landing",
    theme: "",
    title: "Growth on Autopilot",
    description: "Fresh content without manual handoffs",
    eyebrow: "",
    meta: "",
    site: "AutoPublish AI",
    cta: "",
    accent: "",
  });
});

test("selectCardVariant keeps theme previews on their own card families", () => {
  assert.equal(
    selectCardVariant({ kind: "theme", variant: "theme", theme: "organic" }),
    "organic-theme",
  );

  assert.equal(
    selectCardVariant({ kind: "theme", variant: "theme", theme: "highway" }),
    "highway-theme",
  );
});

test("selectCardVariant rejects unknown theme cards", () => {
  assert.throws(
    () =>
      selectCardVariant({ kind: "theme", variant: "theme", theme: "unknown" }),
    /unsupported OG theme: unknown/,
  );
});
