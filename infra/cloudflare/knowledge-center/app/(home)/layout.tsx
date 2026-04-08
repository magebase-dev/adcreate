import type { ReactNode } from "react";

import { HomeLayout } from "fumadocs-ui/layouts/home";

import { Provider } from "@/components/provider";
import { baseOptions } from "@/lib/layout.shared";
import { buildHelpCenterSearchRecords } from "@/lib/search";

export default function HomeGroupLayout({ children }: { children: ReactNode }) {
  const searchRecords = buildHelpCenterSearchRecords("en");

  return (
    <Provider locale="en" searchRecords={searchRecords}>
      <HomeLayout {...baseOptions("en")}>{children}</HomeLayout>
    </Provider>
  );
}
