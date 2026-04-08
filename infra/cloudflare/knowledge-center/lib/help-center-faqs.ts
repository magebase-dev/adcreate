import type { SearchRecord } from "@/lib/search-types";

export type HelpCenterFaq = {
  slug: string;
  hrefPath: string;
  question: string;
  answer: string;
};

export const helpCenterFaqs: HelpCenterFaq[] = [
  {
    slug: "fastest-path",
    hrefPath: "/docs/dashboard/add-site",
    question:
      "Where do I start if I want the fastest path to a live client blog?",
    answer:
      "Open the Add Site guide first, then follow Site Settings, Domains, and Articles in that order. That sequence mirrors how agencies launch a hosted blog without unnecessary setup work.",
  },
  {
    slug: "daily-workflow",
    hrefPath: "/docs/dashboard/overview",
    question:
      "Which guides explain the everyday workflow instead of technical setup?",
    answer:
      "Start with Overview, Keyword Research, Articles, Article Editor, and Auto Blogging. Those pages focus on repeatable publishing work instead of implementation details.",
  },
  {
    slug: "find-right-guide",
    hrefPath: "/#help-center-faqs",
    question: "How do I find the right guide from inside the app?",
    answer:
      "Use the help-center search bar first. Every dashboard page also has a Learn link that opens the matching guide here.",
  },
];

function buildFaqUrl(locale: string, hrefPath: string): string {
  return `/${locale}${hrefPath}`;
}

export function buildHelpCenterFaqRecords(locale: string): SearchRecord[] {
  return helpCenterFaqs.map((faq) => ({
    objectID: `faq:${locale}:${faq.slug}`,
    title: faq.question,
    description: faq.answer,
    url: buildFaqUrl(locale, faq.hrefPath),
    section: "FAQ",
    kind: "faq",
    content: [faq.question, faq.answer].join(" "),
  }));
}
