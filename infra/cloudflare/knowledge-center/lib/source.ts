import { docs } from "../.source/server";
import { loader, type InferPageType } from "fumadocs-core/source";

import { i18n } from "@/lib/i18n";

export const source = loader({
  baseUrl: "/docs",
  source: docs.toFumadocsSource(),
  i18n,
});

export type DocsPage = InferPageType<typeof source>;

export function getPageImage(page: DocsPage) {
  const segments = [...page.slugs, "image.webp"];

  return {
    segments,
    url: `/og/docs/${page.locale}/${segments.join("/")}`,
  };
}
