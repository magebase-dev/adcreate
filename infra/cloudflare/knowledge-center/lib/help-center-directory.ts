export type HelpCenterTutorialStep = {
  title: string;
  path: string;
  summary: string;
};

export type HelpCenterSectionGroup = {
  title: string;
  description: string;
  leadPath: string;
  paths: string[];
};

export const helpCenterTutorialSteps: HelpCenterTutorialStep[] = [
  {
    title: "Getting started",
    path: "dashboard/getting-started",
    summary:
      "See the launch sequence, the first site setup decisions, and the fastest route into the workflow.",
  },
  {
    title: "Research your first topic",
    path: "dashboard/tutorial-research",
    summary:
      "Use keyword research, topic clusters, and search-console context to pick the right article.",
  },
  {
    title: "Write the editorial brief",
    path: "dashboard/tutorial-brief",
    summary:
      "Turn the chosen topic into a brief that is ready for drafting or handoff.",
  },
  {
    title: "Draft the article",
    path: "dashboard/tutorial-draft",
    summary:
      "Move from brief to a first draft while keeping the target length and structure in view.",
  },
  {
    title: "Optimize the content",
    path: "dashboard/tutorial-optimize",
    summary:
      "Run the SEO pass, tighten the language, and prepare the article for review.",
  },
  {
    title: "Review before publish",
    path: "dashboard/tutorial-review",
    summary:
      "Check the queue, validate the edit, and confirm the article is ready to go live.",
  },
  {
    title: "Publish the article",
    path: "dashboard/tutorial-publish",
    summary:
      "Choose the delivery path, schedule the release, and push the article into production.",
  },
  {
    title: "Monitor and iterate",
    path: "dashboard/tutorial-monitor",
    summary:
      "Read analytics, visibility, and support signals so the next improvement is obvious.",
  },
];

export const helpCenterSectionGroups: HelpCenterSectionGroup[] = [
  {
    title: "Launch and site setup",
    description:
      "Create the hosted surface and lock in the site context before content starts flowing.",
    leadPath: "dashboard/overview",
    paths: [
      "dashboard/overview",
      "dashboard/sites",
      "dashboard/add-site",
      "dashboard/workflow-overview",
      "dashboard/launch-checklist",
      "dashboard/site-settings",
    ],
  },
  {
    title: "Research and planning",
    description:
      "Shape the next article with search intent, topic clusters, and campaign context.",
    leadPath: "dashboard/keyword-research",
    paths: [
      "dashboard/keyword-research",
      "dashboard/content-calendar",
      "dashboard/topic-clusters",
      "dashboard/competitor-gap-analysis",
      "dashboard/search-console-setup",
    ],
  },
  {
    title: "Draft and edit",
    description:
      "Move from brief to article, then tighten the structure and the SEO pass.",
    leadPath: "dashboard/articles",
    paths: [
      "dashboard/articles",
      "dashboard/new-article",
      "dashboard/article-editor",
      "dashboard/article-outline",
      "dashboard/article-briefs",
      "dashboard/generation-settings",
      "dashboard/seo-pass",
      "dashboard/revision-workflow",
      "dashboard/micro-tools",
    ],
  },
  {
    title: "Publish and distribute",
    description:
      "Push the article live and move it through the publishing and export channels.",
    leadPath: "dashboard/bulk-generate",
    paths: [
      "dashboard/bulk-generate",
      "dashboard/publish-queue",
      "dashboard/scheduling",
      "dashboard/youtube-to-blog",
      "dashboard/auto-blogging",
      "dashboard/wordpress-export",
      "dashboard/shopify-export",
      "dashboard/rss-syndication",
    ],
  },
  {
    title: "Monitor and support",
    description:
      "Track performance, visibility, and operational issues after publish.",
    leadPath: "dashboard/analytics",
    paths: [
      "dashboard/analytics",
      "dashboard/brand-analysis",
      "dashboard/ai-visibility",
      "dashboard/site-inspector",
      "dashboard/integrations",
      "dashboard/domains",
      "dashboard/billing",
      "dashboard/team",
      "dashboard/permissions",
      "dashboard/alerts",
      "dashboard/troubleshooting",
      "dashboard/settings",
    ],
  },
];

export function helpCenterArticleCount(): number {
  return (
    helpCenterTutorialSteps.length +
    helpCenterSectionGroups.reduce(
      (total, section) => total + section.paths.length,
      0,
    )
  );
}
