import Link from "next/link";

import {
  helpCenterArticleCount,
  helpCenterSectionGroups,
  helpCenterTutorialSteps,
} from "@/lib/help-center-directory";
import { source } from "@/lib/source";

function resolveArticle(path: string) {
  const page = source.getPage(path.split("/"), "en");

  return {
    href: `/en${page?.url ?? `/docs/${path}`}`,
    title: page?.data.title ?? path.split("/").at(-1) ?? path,
    description: page?.data.description ?? "",
  };
}

export function HelpCenterDirectory() {
  return (
    <div className="hc-directory">
      <section className="hc-section">
        <div className="hc-section__head">
          <h2>Progressive tutorial</h2>
          <p>
            Follow the workflow from setup through monitoring, then use the
            support articles below as reference.
          </p>
          <p>{helpCenterArticleCount()} help articles are organized below.</p>
        </div>

        <ol>
          {helpCenterTutorialSteps.map((step) => {
            const article = resolveArticle(step.path);

            return (
              <li key={step.path}>
                <Link href={article.href}>{step.title}</Link> - {step.summary}
              </li>
            );
          })}
        </ol>
      </section>

      <section className="hc-section">
        <div className="hc-section__head">
          <h2>Article directory</h2>
          <p>
            Browse the grouped help-center articles by outcome instead of
            guessing at the right page.
          </p>
        </div>

        {helpCenterSectionGroups.map((section) => (
          <section key={section.title} className="hc-directory__group">
            <h3>{section.title}</h3>
            <p>{section.description}</p>

            <ul>
              {section.paths.map((path) => {
                const article = resolveArticle(path);

                return (
                  <li key={path}>
                    <Link href={article.href}>{article.title}</Link> -{" "}
                    {article.description}
                  </li>
                );
              })}
            </ul>
          </section>
        ))}
      </section>
    </div>
  );
}
