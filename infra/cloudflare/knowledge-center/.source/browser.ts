// @ts-nocheck
import { browser } from "fumadocs-mdx/runtime/browser";
import type * as Config from "../source.config";

const create = browser<
  typeof Config,
  import("fumadocs-mdx/runtime/types").InternalTypeConfig & {
    DocData: {};
  }
>();
const browserCollections = {
  docs: create.doc("docs", {
    "index.mdx": () => import("../content/docs/index.mdx?collection=docs"),
    "dashboard/add-site.mdx": () =>
      import("../content/docs/dashboard/add-site.mdx?collection=docs"),
    "dashboard/ai-visibility.mdx": () =>
      import("../content/docs/dashboard/ai-visibility.mdx?collection=docs"),
    "dashboard/alerts.mdx": () =>
      import("../content/docs/dashboard/alerts.mdx?collection=docs"),
    "dashboard/analytics.mdx": () =>
      import("../content/docs/dashboard/analytics.mdx?collection=docs"),
    "dashboard/article-briefs.mdx": () =>
      import("../content/docs/dashboard/article-briefs.mdx?collection=docs"),
    "dashboard/article-editor.mdx": () =>
      import("../content/docs/dashboard/article-editor.mdx?collection=docs"),
    "dashboard/article-outline.mdx": () =>
      import("../content/docs/dashboard/article-outline.mdx?collection=docs"),
    "dashboard/articles.mdx": () =>
      import("../content/docs/dashboard/articles.mdx?collection=docs"),
    "dashboard/auto-blogging.mdx": () =>
      import("../content/docs/dashboard/auto-blogging.mdx?collection=docs"),
    "dashboard/billing.mdx": () =>
      import("../content/docs/dashboard/billing.mdx?collection=docs"),
    "dashboard/brand-analysis.mdx": () =>
      import("../content/docs/dashboard/brand-analysis.mdx?collection=docs"),
    "dashboard/bulk-generate.mdx": () =>
      import("../content/docs/dashboard/bulk-generate.mdx?collection=docs"),
    "dashboard/competitor-gap-analysis.mdx": () =>
      import("../content/docs/dashboard/competitor-gap-analysis.mdx?collection=docs"),
    "dashboard/content-calendar.mdx": () =>
      import("../content/docs/dashboard/content-calendar.mdx?collection=docs"),
    "dashboard/domains.mdx": () =>
      import("../content/docs/dashboard/domains.mdx?collection=docs"),
    "dashboard/generation-settings.mdx": () =>
      import("../content/docs/dashboard/generation-settings.mdx?collection=docs"),
    "dashboard/getting-started.mdx": () =>
      import("../content/docs/dashboard/getting-started.mdx?collection=docs"),
    "dashboard/integrations.mdx": () =>
      import("../content/docs/dashboard/integrations.mdx?collection=docs"),
    "dashboard/keyword-research.mdx": () =>
      import("../content/docs/dashboard/keyword-research.mdx?collection=docs"),
    "dashboard/launch-checklist.mdx": () =>
      import("../content/docs/dashboard/launch-checklist.mdx?collection=docs"),
    "dashboard/micro-tools.mdx": () =>
      import("../content/docs/dashboard/micro-tools.mdx?collection=docs"),
    "dashboard/new-article.mdx": () =>
      import("../content/docs/dashboard/new-article.mdx?collection=docs"),
    "dashboard/overview.mdx": () =>
      import("../content/docs/dashboard/overview.mdx?collection=docs"),
    "dashboard/permissions.mdx": () =>
      import("../content/docs/dashboard/permissions.mdx?collection=docs"),
    "dashboard/publish-queue.mdx": () =>
      import("../content/docs/dashboard/publish-queue.mdx?collection=docs"),
    "dashboard/revision-workflow.mdx": () =>
      import("../content/docs/dashboard/revision-workflow.mdx?collection=docs"),
    "dashboard/rss-syndication.mdx": () =>
      import("../content/docs/dashboard/rss-syndication.mdx?collection=docs"),
    "dashboard/scheduling.mdx": () =>
      import("../content/docs/dashboard/scheduling.mdx?collection=docs"),
    "dashboard/search-console-setup.mdx": () =>
      import("../content/docs/dashboard/search-console-setup.mdx?collection=docs"),
    "dashboard/seo-pass.mdx": () =>
      import("../content/docs/dashboard/seo-pass.mdx?collection=docs"),
    "dashboard/settings.mdx": () =>
      import("../content/docs/dashboard/settings.mdx?collection=docs"),
    "dashboard/shopify-export.mdx": () =>
      import("../content/docs/dashboard/shopify-export.mdx?collection=docs"),
    "dashboard/site-inspector.mdx": () =>
      import("../content/docs/dashboard/site-inspector.mdx?collection=docs"),
    "dashboard/site-settings.mdx": () =>
      import("../content/docs/dashboard/site-settings.mdx?collection=docs"),
    "dashboard/sites.mdx": () =>
      import("../content/docs/dashboard/sites.mdx?collection=docs"),
    "dashboard/team.mdx": () =>
      import("../content/docs/dashboard/team.mdx?collection=docs"),
    "dashboard/topic-clusters.mdx": () =>
      import("../content/docs/dashboard/topic-clusters.mdx?collection=docs"),
    "dashboard/troubleshooting.mdx": () =>
      import("../content/docs/dashboard/troubleshooting.mdx?collection=docs"),
    "dashboard/tutorial-brief.mdx": () =>
      import("../content/docs/dashboard/tutorial-brief.mdx?collection=docs"),
    "dashboard/tutorial-draft.mdx": () =>
      import("../content/docs/dashboard/tutorial-draft.mdx?collection=docs"),
    "dashboard/tutorial-monitor.mdx": () =>
      import("../content/docs/dashboard/tutorial-monitor.mdx?collection=docs"),
    "dashboard/tutorial-optimize.mdx": () =>
      import("../content/docs/dashboard/tutorial-optimize.mdx?collection=docs"),
    "dashboard/tutorial-publish.mdx": () =>
      import("../content/docs/dashboard/tutorial-publish.mdx?collection=docs"),
    "dashboard/tutorial-research.mdx": () =>
      import("../content/docs/dashboard/tutorial-research.mdx?collection=docs"),
    "dashboard/tutorial-review.mdx": () =>
      import("../content/docs/dashboard/tutorial-review.mdx?collection=docs"),
    "dashboard/wordpress-export.mdx": () =>
      import("../content/docs/dashboard/wordpress-export.mdx?collection=docs"),
    "dashboard/workflow-overview.mdx": () =>
      import("../content/docs/dashboard/workflow-overview.mdx?collection=docs"),
    "dashboard/youtube-to-blog.mdx": () =>
      import("../content/docs/dashboard/youtube-to-blog.mdx?collection=docs"),
  }),
};
export default browserCollections;
