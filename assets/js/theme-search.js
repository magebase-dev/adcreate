import instantsearch from "instantsearch.js";
import { hits, searchBox, stats } from "instantsearch.js/es/widgets";

const ROOT_SELECTOR = "[data-theme-search-root]";
const OPEN_SELECTOR = "[data-theme-search-open]";
const CLOSE_SELECTOR = "[data-theme-search-close]";

function normalizeText(value) {
  return value
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^a-z0-9]+/gi, " ")
    .trim();
}

function scoreRecord(record, tokens) {
  const title = normalizeText(record.title || "");
  const description = normalizeText(record.description || "");
  const content = normalizeText(record.content || "");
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

function searchRecords(records, query, hitsPerPage, page) {
  const normalizedQuery = normalizeText(query || "");

  if (normalizedQuery === "") {
    return { hits: [], nbHits: 0, nbPages: 1, page: 0 };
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
      return String(left.record.title || "").localeCompare(
        String(right.record.title || ""),
      );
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

function createStaticSearchClient(records) {
  return {
    search(requests) {
      return Promise.resolve({
        results: requests.map((request) => {
          const params = new URLSearchParams(request.params || "");
          const query = params.get("query") || "";
          const hitsPerPage = Number.parseInt(
            params.get("hitsPerPage") || "5",
            10,
          );
          const page = Number.parseInt(params.get("page") || "0", 10);
          const result = searchRecords(
            records,
            query,
            Number.isFinite(hitsPerPage) ? hitsPerPage : 5,
            Number.isFinite(page) ? page : 0,
          );

          return {
            hits: result.hits,
            nbHits: result.nbHits,
            page: result.page,
            hitsPerPage: Number.isFinite(hitsPerPage) ? hitsPerPage : 5,
            nbPages: result.nbPages,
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
      return Promise.resolve({ results: [] });
    },
    addAlgoliaAgent() {},
  };
}

function recordKindLabel(kind) {
  switch (kind) {
    case "home":
      return "Home";
    case "page":
      return "Page";
    case "article":
      return "Article";
    default:
      return "Result";
  }
}

function parsePayload(root) {
  const data =
    root.querySelector("[data-theme-search-data]")?.textContent || "";

  if (data.trim() === "") {
    return null;
  }

  return JSON.parse(data);
}

function mountSearch(root) {
  const payload = parsePayload(root);

  if (!payload) return;

  const records = Array.isArray(payload.records) ? payload.records : [];
  const search = instantsearch({
    indexName: payload.index_name || payload.indexName || "static-search",
    searchClient: createStaticSearchClient(records),
  });

  const boxContainer = root.querySelector("[data-theme-search-box]");
  const statsContainer = root.querySelector("[data-theme-search-stats]");
  const hitsContainer = root.querySelector("[data-theme-search-hits]");

  if (!boxContainer || !statsContainer || !hitsContainer) return;

  search.addWidgets([
    searchBox({
      container: boxContainer,
      placeholder: payload.placeholder || "Search",
      showSubmit: false,
      showReset: true,
      showLoadingIndicator: false,
    }),
    stats({
      container: statsContainer,
      templates: {
        text({ nbHits, query }) {
          if (!query) return "Start typing to search.";
          return `${nbHits} result${nbHits === 1 ? "" : "s"} for "${query}"`;
        },
      },
    }),
    hits({
      container: hitsContainer,
      transformItems(items, { results }) {
        if (!results.query) return [];
        return items;
      },
      templates: {
        empty(results, { html }) {
          if (!results.query) {
            return html`<div class="theme-search__empty">
              ${payload.emptyLabel || "Start typing to search."}
            </div>`;
          }

          return html`<div class="theme-search__empty">
            No results found for "${results.query}".
          </div>`;
        },
        item(hit, { html }) {
          return html`
            <article
              class="theme-search__result theme-search__result--${hit.kind}"
            >
              <span class="theme-search__result-eyebrow"
                >${recordKindLabel(hit.kind)}</span
              >
              <h3 class="theme-search__result-title">
                <a href="${hit.url}">${hit.title}</a>
              </h3>
              <p class="theme-search__result-excerpt">${hit.description}</p>
            </article>
          `;
        },
      },
    }),
  ]);

  search.start();
  root.__instantSearch = search;
}

function openSearch(root) {
  root.hidden = false;
  root.setAttribute("aria-hidden", "false");
  document.body.dataset.themeSearchOpen = "true";

  window.requestAnimationFrame(() => {
    root.querySelector(".ais-SearchBox-input")?.focus();
  });
}

function closeSearch(root) {
  root.hidden = true;
  root.setAttribute("aria-hidden", "true");
  delete document.body.dataset.themeSearchOpen;
}

export function initThemeSearch() {
  const roots = Array.from(document.querySelectorAll(ROOT_SELECTOR));

  if (!roots.length) return;

  roots.forEach((root) => {
    if (root.dataset.themeSearchMounted === "true") return;

    root.dataset.themeSearchMounted = "true";
    root.setAttribute("aria-hidden", "true");
    mountSearch(root);
  });

  document.addEventListener("click", (event) => {
    const target = event.target;

    if (!(target instanceof Element)) return;

    const openButton = target.closest(OPEN_SELECTOR);
    if (openButton instanceof HTMLElement) {
      const controlsId = openButton.getAttribute("aria-controls");
      const root = controlsId
        ? document.getElementById(controlsId)
        : openButton.closest(ROOT_SELECTOR);

      if (root instanceof HTMLElement) {
        event.preventDefault();
        openSearch(root);
      }
      return;
    }

    const closeButton = target.closest(CLOSE_SELECTOR);
    if (closeButton instanceof HTMLElement) {
      const root = closeButton.closest(ROOT_SELECTOR);

      if (root instanceof HTMLElement) {
        event.preventDefault();
        closeSearch(root);
      }
    }
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;

    const root = document.querySelector(`${ROOT_SELECTOR}:not([hidden])`);

    if (root instanceof HTMLElement) {
      closeSearch(root);
    }
  });
}
