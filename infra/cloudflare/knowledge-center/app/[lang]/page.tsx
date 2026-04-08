import { HomeLayout } from "fumadocs-ui/layouts/home";

import { HelpCenterHome } from "@/components/help-center-home";
import { baseOptions } from "@/lib/layout.shared";

export default async function LocaleHomePage({
  params,
}: {
  params: Promise<{ lang: string }>;
}) {
  const { lang } = await params;

  return (
    <HomeLayout {...baseOptions(lang)}>
      <HelpCenterHome locale={lang} />
    </HomeLayout>
  );
}

export function generateStaticParams() {
  return [{ lang: "en" }];
}
