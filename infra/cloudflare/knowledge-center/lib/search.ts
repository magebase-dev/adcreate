import { cache } from "react";

import type { DocsPage } from "@/lib/source";
import { buildHelpCenterFaqRecords } from "@/lib/help-center-faqs";
import { source } from "@/lib/source";

import type { SearchRecord } from "@/lib/search-types";

type TocEntry = {
  title?: unknown;
  text?: unknown;
  label?: unknown;
  value?: unknown;
  children?: unknown;
};

function toText(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function flattenTocTitles(toc: unknown): string[] {
  if (!Array.isArray(toc)) return [];

  return toc.flatMap((entry) => {
    if (!entry || typeof entry !== "object") return [];

    const node = entry as TocEntry;
    const title =
      toText(node.title) ||
      toText(node.text) ||
      toText(node.label) ||
      toText(node.value);
    const children = flattenTocTitles(node.children);

    return [title, ...children].filter((item): item is string => item !== "");
  });
}

function pageToSearchRecord(page: DocsPage): SearchRecord {
  const headings = flattenTocTitles(page.data.toc);
  const title = page.data.title;
  const description = page.data.description || "";

  return {
    objectID: page.url,
    title,
    description,
    url: page.url,
    section: page.slugs[0] || "docs",
    kind: "guide",
    content: [title, description, ...headings].filter(Boolean).join(" "),
  };
}

export const buildDocsSearchRecords = cache(
  (locale: string): SearchRecord[] => {
    const records: SearchRecord[] = [
      {
        objectID: `home:${locale}`,
        title: "AutoPublish AI Help Center",
        description:
          "Clear answers for hosted blogs, themes, publishing, and client-site workflows.",
        url: locale === "en" ? "/" : `/${locale}`,
        section: "Home",
        kind: "home",
        content:
          "AutoPublish AI Help Center Clear answers for hosted blogs, themes, publishing, and client-site workflows.",
      },
    ];

    for (const params of source.generateParams()) {
      if (params.lang !== locale) continue;

      const page = source.getPage(params.slug, locale);
      if (!page) continue;

      records.push(pageToSearchRecord(page));
    }

    return records;
  },
);

export function buildHelpCenterSearchRecords(locale: string): SearchRecord[] {
  return [
    ...buildDocsSearchRecords(locale),
    ...buildHelpCenterFaqRecords(locale),
  ];
}
