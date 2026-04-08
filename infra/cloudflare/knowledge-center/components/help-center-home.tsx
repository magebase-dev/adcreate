import Link from "next/link";

import {
  ArrowRight,
  BookOpenText,
  ChartNoAxesCombined,
  ClipboardCheck,
  Globe,
  Layers3,
} from "lucide-react";

import { HeroTicker } from "@/components/hero-ticker";
import { CenteredSearchPanel } from "@/components/search";
import {
  helpCenterArticleCount,
  helpCenterSectionGroups,
  helpCenterTutorialSteps,
} from "@/lib/help-center-directory";
import { buildDocsSearchRecords } from "@/lib/search";
import {
  buildHelpCenterFaqRecords,
  helpCenterFaqs,
} from "@/lib/help-center-faqs";

const sectionIcons = [
  Globe,
  ClipboardCheck,
  BookOpenText,
  Layers3,
  ChartNoAxesCombined,
];

export function HelpCenterHome({ locale }: { locale: string }) {
  const docsBase = `/${locale}/docs/dashboard`;
  const docsSearchRecords = buildDocsSearchRecords(locale);
  const faqSearchRecords = buildHelpCenterFaqRecords(locale);
  const searchRecords = [...docsSearchRecords, ...faqSearchRecords];
  const articleCount = helpCenterArticleCount();
  const tutorialCount = helpCenterTutorialSteps.length;
  const faqCount = faqSearchRecords.length;

  return (
    <div className="hc-home">
      <section className="hc-hero">
        <div className="hc-hero__copy">
          <span className="hc-badge">Knowledge center</span>
          <h1>Search the answer, then keep shipping.</h1>
          <HeroTicker />
          <p>
            Research, brief, draft, optimize, review, publish, and monitor.
            Search the help center first and jump straight to the step you need
            instead of browsing the tree.
          </p>

          <div className="hc-hero__actions">
            <Link className="hc-primary-link" href={`${docsBase}/overview`}>
              Start with the overview
              <ArrowRight className="hc-icon-sm" />
            </Link>
            <Link className="hc-secondary-link" href="#help-center-faqs">
              Browse FAQs
            </Link>
          </div>
        </div>

        <div className="hc-hero__panel">
          <CenteredSearchPanel
            records={searchRecords}
            title="Search the help center"
            subtitle="Type a workflow, page, or FAQ question to find the right answer instantly."
            showHeading={false}
          />

          <div className="hc-kpis">
            <div>
              <strong>{articleCount}</strong>
              <span>help articles</span>
            </div>
            <div>
              <strong>{tutorialCount}</strong>
              <span>tutorial steps</span>
            </div>
            <div>
              <strong>{faqCount}</strong>
              <span>FAQ entries</span>
            </div>
          </div>

          <div className="hc-article-stack">
            {helpCenterTutorialSteps.map((article) => (
              <Link
                key={article.path}
                href={`${docsBase}/${article.path.split("/").slice(1).join("/")}`}
                className="hc-article-teaser"
              >
                <span>Tutorial step</span>
                <strong>{article.title}</strong>
                <p>{article.summary}</p>
              </Link>
            ))}
          </div>
        </div>
      </section>

      <section className="hc-section">
        <div className="hc-section__head">
          <span className="hc-badge hc-badge--soft">Browse by outcome</span>
          <h2>
            Common workflows, organized the way teams actually use the product.
          </h2>
        </div>

        <div className="hc-card-grid">
          {helpCenterSectionGroups.map((section, index) => {
            const Icon = sectionIcons[index] ?? Globe;

            return (
              <Link
                key={section.title}
                href={`${docsBase}/${section.leadPath.split("/").slice(1).join("/")}`}
                className="hc-card"
              >
                <span className="hc-card__icon">
                  <Icon className="hc-icon-md" />
                </span>
                <div className="hc-card__copy">
                  <strong>{section.title}</strong>
                  <p>{section.description}</p>
                  <span>{section.paths.length} articles</span>
                </div>
                <ArrowRight className="hc-card__arrow hc-icon-sm" />
              </Link>
            );
          })}
        </div>
      </section>

      <section className="hc-section hc-section--faq" id="help-center-faqs">
        <div className="hc-section__head">
          <span className="hc-badge hc-badge--soft">Popular questions</span>
          <h2>Frequently asked before teams go hunting through every page.</h2>
        </div>

        <div className="hc-faq-grid">
          {helpCenterFaqs.map((entry) => (
            <article key={entry.slug} className="hc-faq-card">
              <h3>{entry.question}</h3>
              <p>{entry.answer}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="hc-section hc-section--links">
        <div className="hc-section__head">
          <span className="hc-badge hc-badge--soft">Popular pages</span>
          <h2>Jump straight to the page guide you need.</h2>
        </div>

        <div className="hc-link-cloud">
          {helpCenterTutorialSteps.map((article) => (
            <Link
              key={article.path}
              href={`${docsBase}/${article.path.split("/").slice(1).join("/")}`}
              className="hc-link-pill"
            >
              <BookOpenText className="hc-icon-sm" />
              {article.title}
            </Link>
          ))}
          {helpCenterSectionGroups.map((section) => (
            <Link
              key={section.leadPath}
              href={`${docsBase}/${section.leadPath.split("/").slice(1).join("/")}`}
              className="hc-link-pill"
            >
              <BookOpenText className="hc-icon-sm" />
              {section.title}
            </Link>
          ))}
        </div>
      </section>
    </div>
  );
}
