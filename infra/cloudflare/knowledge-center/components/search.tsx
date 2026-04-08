"use client";

import { useEffect, useRef } from "react";

import instantsearch from "instantsearch.js";
import { hits, searchBox, stats } from "instantsearch.js/es/widgets";

import {
  SearchDialog as FumadocsSearchDialog,
  SearchDialogClose,
  SearchDialogContent,
  SearchDialogOverlay,
  type SharedProps,
} from "fumadocs-ui/components/dialog/search";

import type { SearchRecord } from "@/lib/search-types";

type SearchSurfaceProps = {
  records: SearchRecord[];
  title: string;
  subtitle: string;
  emptyLabel: string;
  variant: "dialog" | "centered";
  showHeading: boolean;
  autoFocus?: boolean;
};

type StaticSearchClient = {
  search: (requests: Array<{ indexName: string; params?: string }>) => Promise<{
    results: Array<{
      hits: SearchRecord[];
      nbHits: number;
      page: number;
      hitsPerPage: number;
      nbPages: number;
      processingTimeMS: number;
      query: string;
      params?: string;
      index: string;
      exhaustiveNbHits: boolean;
      exhaustiveTypo: boolean;
    }>;
  }>;
  searchForFacetValues: () => Promise<{ results: [] }>;
  addAlgoliaAgent: () => void;
};

function normalizeText(value: string): string {
  return value
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[^\p{L}\p{N}]+/gu, " ")
    .trim();
}

function scoreRecord(record: SearchRecord, tokens: string[]): number {
  const title = normalizeText(record.title);
  const description = normalizeText(record.description);
  const content = normalizeText(record.content);
  const combined = `${title} ${description} ${content}`;

  if (!tokens.length) return 0;

  let score = 0;

  for (const token of tokens) {
    if (!combined.includes(token)) continue;

    score += 1;

    if (title.includes(token)) score += 6;
    if (description.includes(token)) score += 3;
    if (content.includes(token)) score += 1;
  }

  if (title.startsWith(tokens.join(" "))) {
    score += 10;
  }

  return score;
}

function searchRecords(
  records: SearchRecord[],
  query: string,
  hitsPerPage: number,
  page: number,
) {
  const normalizedQuery = normalizeText(query);

  if (normalizedQuery === "") {
    return {
      hits: [] as SearchRecord[],
      nbHits: 0,
      nbPages: 1,
      page: 0,
    };
  }

  const tokens = normalizedQuery.split(" ").filter(Boolean);
  const rankedRecords = records
    .map((record) => ({
      record,
      score: scoreRecord(record, tokens),
    }))
    .filter(({ score }) => score > 0)
    .sort((left, right) => {
      if (right.score !== left.score) return right.score - left.score;
      return left.record.title.localeCompare(right.record.title);
    })
    .map(({ record }) => record);

  const nbHits = rankedRecords.length;
  const nbPages = Math.max(1, Math.ceil(nbHits / hitsPerPage));
  const currentPage = Math.min(Math.max(page, 0), Math.max(nbPages - 1, 0));
  const start = currentPage * hitsPerPage;

  return {
    hits: rankedRecords.slice(start, start + hitsPerPage),
    nbHits,
    nbPages,
    page: currentPage,
  };
}

function createStaticSearchClient(records: SearchRecord[]): StaticSearchClient {
  return {
    search(requests) {
      return Promise.resolve({
        results: requests.map((request) => {
          const params = new URLSearchParams(request.params ?? "");
          const query = params.get("query") ?? "";
          const hitsPerPage = Number.parseInt(
            params.get("hitsPerPage") ?? "5",
            10,
          );
          const page = Number.parseInt(params.get("page") ?? "0", 10);
          const searchResult = searchRecords(
            records,
            query,
            Number.isFinite(hitsPerPage) ? hitsPerPage : 5,
            Number.isFinite(page) ? page : 0,
          );

          return {
            hits: searchResult.hits,
            nbHits: searchResult.nbHits,
            page: searchResult.page,
            hitsPerPage: Number.isFinite(hitsPerPage) ? hitsPerPage : 5,
            nbPages: searchResult.nbPages,
            processingTimeMS: 0,
            query,
            params: request.params,
            index: request.indexName,
            exhaustiveNbHits: true,
            exhaustiveTypo: true,
          };
        }),
      });
    },
    searchForFacetValues() {
      return Promise.resolve({ results: [] as [] });
    },
    addAlgoliaAgent() {},
  };
}

function recordKindLabel(kind: string): string {
  switch (kind) {
    case "home":
      return "Home";
    case "guide":
      return "Guide";
    case "faq":
      return "FAQ";
    case "page":
      return "Page";
    case "article":
      return "Article";
    default:
      return "Result";
  }
}

function SearchSurface({
  records,
  title,
  subtitle,
  emptyLabel,
  variant,
  showHeading,
  autoFocus = false,
}: SearchSurfaceProps) {
  const boxRef = useRef<HTMLDivElement | null>(null);
  const hitsRef = useRef<HTMLDivElement | null>(null);
  const statsRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    if (!boxRef.current || !hitsRef.current || !statsRef.current)
      return undefined;

    const search = instantsearch({
      indexName: `${variant}-static-search`,
      searchClient: createStaticSearchClient(records) as any,
    });

    search.addWidgets([
      searchBox({
        container: boxRef.current,
        placeholder: title,
        showSubmit: false,
        showReset: true,
        showLoadingIndicator: false,
      }),
      stats({
        container: statsRef.current,
        templates: {
          text({ nbHits, query }) {
            if (!query) {
              return "Start typing to search.";
            }

            return `${nbHits} result${nbHits === 1 ? "" : "s"} for \"${query}\"`;
          },
        },
      }),
      hits({
        container: hitsRef.current,
        transformItems(items, { results }) {
          if (!results?.query) return [];
          return items;
        },
        templates: {
          empty(results, { html }) {
            const query = results?.query ?? "";

            if (!query) {
              return html`<div class="hc-search-empty">${emptyLabel}</div>`;
            }

            return html`<div class="hc-search-empty">
              No results found for "${query}".
            </div>`;
          },
          item(hit, { html }) {
            return html`
              <article class="hc-search-result hc-search-result--${hit.kind}">
                <span class="hc-search-result__eyebrow"
                  >${recordKindLabel(hit.kind)}</span
                >
                <h3 class="hc-search-result__title">
                  <a href="${hit.url}">${hit.title}</a>
                </h3>
                <p class="hc-search-result__excerpt">${hit.description}</p>
              </article>
            `;
          },
        },
      }),
    ]);

    search.start();

    if (autoFocus) {
      window.requestAnimationFrame(() => {
        boxRef.current?.querySelector<HTMLInputElement>("input")?.focus();
      });
    }

    return () => search.dispose();
  }, [autoFocus, emptyLabel, records, subtitle, title, variant]);

  return (
    <div className={`hc-search-surface hc-search-surface--${variant}`}>
      {showHeading ? (
        <div className="hc-search-surface__heading">
          <span className="hc-badge hc-badge--soft">Search first</span>
          <h2>{title}</h2>
          <p>{subtitle}</p>
        </div>
      ) : null}

      <div className="hc-search-surface__box" ref={boxRef} />
      <div className="hc-search-surface__stats" ref={statsRef} />
      <div className="hc-search-surface__hits" ref={hitsRef} />
    </div>
  );
}

type SearchDialogProps = SharedProps & {
  records: SearchRecord[];
};

export default function SearchDialog({ records, ...props }: SearchDialogProps) {
  return (
    <FumadocsSearchDialog
      search=""
      onSearchChange={() => undefined}
      isLoading={false}
      {...props}
    >
      <SearchDialogOverlay />
      <SearchDialogContent className="hc-search-dialog__content">
        <div className="hc-search-dialog__surface">
          <div className="hc-search-dialog__header">
            <div className="hc-search-dialog__copy">
              <span className="hc-badge hc-badge--soft">Help center</span>
              <h2>Search guides, screenshots, and FAQs</h2>
              <p>Search the docs without leaving the page.</p>
            </div>

            <SearchDialogClose className="hc-search-dialog__close" />
          </div>

          <SearchSurface
            records={records}
            title="Search guides, screenshots, and FAQs"
            subtitle="Search the docs without leaving the page."
            emptyLabel="Type a page name, workflow, or question to find the right guide."
            variant="dialog"
            showHeading={false}
            autoFocus
          />
        </div>
      </SearchDialogContent>
    </FumadocsSearchDialog>
  );
}

type CenteredSearchPanelProps = {
  records: SearchRecord[];
  title?: string;
  subtitle?: string;
  showHeading?: boolean;
};

export function CenteredSearchPanel({
  records,
  title = "Search guides, screenshots, and FAQs",
  subtitle = "Type a page name, workflow, or question to find the right guide.",
  showHeading = true,
}: CenteredSearchPanelProps) {
  return (
    <div className="hc-search-center">
      <SearchSurface
        records={records}
        title={title}
        subtitle={subtitle}
        emptyLabel="Start typing to search the help center."
        variant="centered"
        showHeading={showHeading}
      />
    </div>
  );
}
