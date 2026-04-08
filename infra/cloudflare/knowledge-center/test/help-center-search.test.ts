import assert from "node:assert/strict";
import { test } from "node:test";

import { buildHelpCenterFaqRecords } from "../lib/help-center-faqs";

test("help center search builds every FAQ record", () => {
  const faqRecords = buildHelpCenterFaqRecords("en");
  const faqUrls = faqRecords.map((record) => record.url).sort();

  assert.deepEqual(faqUrls, [
    "/en/#help-center-faqs",
    "/en/docs/dashboard/add-site",
    "/en/docs/dashboard/overview",
  ]);

  assert.ok(
    faqRecords.some((record) =>
      record.title.includes("fastest path to a live client blog"),
    ),
    "the FAQ index should include the launch-path question",
  );

  assert.ok(
    faqRecords.every((record) => record.kind === "faq"),
    "FAQ records should be labeled as FAQ results",
  );

  assert.ok(
    faqRecords.every((record) => record.description.length > 0),
    "FAQ records should carry descriptions for the search result snippet",
  );
});
