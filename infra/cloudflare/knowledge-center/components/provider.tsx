"use client";

import type { ReactNode } from "react";

import { RootProvider } from "fumadocs-ui/provider/next";
import type { SharedProps } from "fumadocs-ui/components/dialog/search";

import SearchDialog from "@/components/search";
import { i18nUI } from "@/lib/i18n";
import type { SearchRecord } from "@/lib/search-types";

export function Provider({
  children,
  locale = "en",
  searchRecords = [],
}: {
  children: ReactNode;
  locale?: string;
  searchRecords?: SearchRecord[];
}) {
  function SearchDialogWithRecords(props: SharedProps) {
    return <SearchDialog records={searchRecords} {...props} />;
  }

  return (
    <RootProvider
      i18n={i18nUI.provider(locale)}
      theme={{
        enabled: false,
      }}
      search={{
        SearchDialog: SearchDialogWithRecords,
      }}
    >
      {children}
    </RootProvider>
  );
}
