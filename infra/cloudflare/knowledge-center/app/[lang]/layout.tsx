import type { ReactNode } from "react";

import { Provider } from "@/components/provider";
import { buildHelpCenterSearchRecords } from "@/lib/search";

export default async function LocaleLayout({
  children,
  params,
}: {
  children: ReactNode;
  params: Promise<{ lang: string }>;
}) {
  const { lang } = await params;
  const searchRecords = buildHelpCenterSearchRecords(lang);

  return (
    <Provider locale={lang} searchRecords={searchRecords}>
      {children}
    </Provider>
  );
}
