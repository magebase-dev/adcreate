import type { ReactNode } from "react";

import { DocsLayout } from "fumadocs-ui/layouts/docs";

import { baseOptions } from "@/lib/layout.shared";
import { source } from "@/lib/source";

export default async function DocsPageLayout({
  children,
  params,
}: {
  children: ReactNode;
  params: Promise<{ lang: string }>;
}) {
  const { lang } = await params;

  return (
    <DocsLayout
      {...baseOptions(lang)}
      tree={source.getPageTree(lang)}
      sidebar={{
        prefetch: false,
        banner: (
          <div className="hc-sidebar-callout">
            <strong>Start with the page guide.</strong>
            <span>
              Every dashboard Learn link points to the matching help article
              here.
            </span>
          </div>
        ),
      }}
    >
      {children}
    </DocsLayout>
  );
}
