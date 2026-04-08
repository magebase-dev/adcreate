import assert from "node:assert/strict";
import { test } from "node:test";

import {
  heroWorkflowIntervalMs,
  heroWorkflowPhrases,
} from "../lib/help-center-home";
import {
  helpCenterArticleCount,
  helpCenterSectionGroups,
  helpCenterTutorialSteps,
} from "../lib/help-center-directory";
import { baseOptions } from "../lib/layout.shared";

test("help center hero workflow uses the published research-to-publish loop", () => {
  assert.deepEqual(heroWorkflowPhrases, [
    "Research",
    "Brief",
    "Draft",
    "Optimize",
    "Review",
    "Publish",
    "Monitor",
  ]);

  assert.equal(heroWorkflowIntervalMs, 1000);
});

test("home navbar keeps the full Fumadocs header interactive on hover", () => {
  const options = baseOptions("en");

  assert.equal(options.nav?.url, "/");
  assert.equal(options.nav?.enableHoverToOpen, true);
  assert.equal(options.searchToggle?.enabled, true);
  assert.equal(options.themeSwitch?.enabled, false);
  assert.equal(options.links?.[0]?.text, "Start here");
});

test("help center directory exposes the 48-article tutorial and support library", () => {
  const articlePaths = helpCenterSectionGroups.flatMap(
    (section) => section.paths,
  );

  assert.equal(helpCenterTutorialSteps.length, 8);
  assert.equal(helpCenterSectionGroups.length, 5);
  assert.equal(helpCenterArticleCount(), 48);
  assert.equal(articlePaths.length, 40);
  assert.equal(new Set(articlePaths).size, articlePaths.length);
  assert.deepEqual(helpCenterTutorialSteps[0]?.title, "Getting started");
  assert.deepEqual(
    helpCenterTutorialSteps.at(-1)?.title,
    "Monitor and iterate",
  );
});
