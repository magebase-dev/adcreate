import type { ReactNode } from "react";

import type { HomeLayoutProps } from "fumadocs-ui/layouts/home";
import {
  BookOpenText,
  ExternalLink,
  House,
  LifeBuoy,
  Rocket,
  Sparkles,
} from "lucide-react";

import { i18n } from "@/lib/i18n";

type BaseOptions = Pick<
  HomeLayoutProps,
  "githubUrl" | "links" | "nav" | "searchToggle" | "themeSwitch" | "i18n"
>;

function navTitle(): ReactNode {
  return (
    <span className="hc-nav-title">
      <span className="hc-nav-title__mark">AP</span>
      <span>
        <strong>AutoPublish AI</strong>
        <span>Help Center</span>
      </span>
    </span>
  );
}

export function baseOptions(locale = "en"): BaseOptions {
  const docs = `/${locale}/docs`;

  return {
    i18n,
    nav: {
      title: navTitle(),
      url: locale === "en" ? "/" : `/${locale}`,
      enableHoverToOpen: true,
      transparentMode: "top",
    },
    searchToggle: {
      enabled: true,
    },
    themeSwitch: {
      enabled: false,
    },
    links: [
      {
        type: "main",
        text: "Start here",
        url: `${docs}/dashboard/overview`,
        active: "nested-url",
        icon: <House className="hc-icon-sm" />,
      },
      {
        type: "menu",
        text: "Guides",
        icon: <Sparkles className="hc-icon-sm" />,
        items: [
          {
            text: "Launch your first hosted site",
            url: `${docs}/dashboard/add-site`,
            description: "Create the site, theme it, and start publishing.",
          },
          {
            text: "Run keyword research",
            url: `${docs}/dashboard/keyword-research`,
            description:
              "Turn site context into prioritized content opportunities.",
          },
          {
            text: "Review and publish articles",
            url: `${docs}/dashboard/articles`,
            description: "Move from draft creation into the publish queue.",
          },
          {
            text: "Connect domains and integrations",
            url: `${docs}/dashboard/domains`,
            description:
              "Map custom domains and CMS connections without guesswork.",
          },
        ],
      },
      {
        type: "main",
        text: "FAQs",
        url: `${docs}/faq`,
        active: "nested-url",
        icon: <LifeBuoy className="hc-icon-sm" />,
      },
      {
        type: "main",
        text: "Hosted blogs",
        url: `${docs}/dashboard/site-settings`,
        active: "nested-url",
        icon: <BookOpenText className="hc-icon-sm" />,
      },
      {
        type: "button",
        text: "Open the app",
        url: "https://app.autopublishai.com/dashboard",
        external: true,
        icon: <Rocket className="hc-icon-sm" />,
      },
      {
        type: "icon",
        text: "AutoPublish AI website",
        label: "Open AutoPublish AI website",
        url: "https://www.autopublishai.com",
        external: true,
        icon: <ExternalLink className="hc-icon-sm" />,
      },
    ],
  };
}
