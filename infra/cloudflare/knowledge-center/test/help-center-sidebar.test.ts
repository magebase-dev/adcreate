import assert from "node:assert/strict";
import { test } from "node:test";

import React from "react";
import { renderToString } from "react-dom/server";

import { helpCenterSidebarBanner } from "../lib/help-center-sidebar";

test("help center sidebar banner does not trigger React key warnings", () => {
  const errors: string[] = [];
  const originalConsoleError = console.error;

  console.error = (...args: unknown[]) => {
    errors.push(args.join(" "));
  };

  try {
    renderToString(
      React.createElement("div", null, [helpCenterSidebarBanner()]),
    );
  } finally {
    console.error = originalConsoleError;
  }

  assert.deepEqual(errors, []);
});
