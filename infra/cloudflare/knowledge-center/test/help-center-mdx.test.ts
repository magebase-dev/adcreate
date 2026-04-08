import assert from "node:assert/strict";
import { test } from "node:test";

import {
  defaultScreenshotHeight,
  defaultScreenshotWidth,
  resolveScreenshotDimensions,
} from "../lib/help-center-screenshot";

test("help center screenshot defaults to the published screenshot dimensions", () => {
  assert.equal(defaultScreenshotWidth, 1600);
  assert.equal(defaultScreenshotHeight, 960);
  assert.deepEqual(resolveScreenshotDimensions(), {
    width: 1600,
    height: 960,
  });
  assert.deepEqual(resolveScreenshotDimensions(1024, 768), {
    width: 1024,
    height: 768,
  });
});
