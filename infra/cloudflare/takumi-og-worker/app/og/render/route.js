import { ImageResponse } from "takumi-js/response";

import { loadFonts } from "../../../src/og-fonts.js";
import { renderOgCard } from "../../../src/og-cards.jsx";
import { decodeOgRequest, selectCardVariant } from "../../../src/og-payload.js";

const CACHE_CONTROL =
  "public, max-age=300, s-maxage=86400, stale-while-revalidate=604800, stale-if-error=604800";

const cacheVersionFor = (url) =>
  [...url.search]
    .reduce((hash, character) => (hash * 31 + character.charCodeAt(0)) >>> 0, 7)
    .toString(16);

export async function GET(request) {
  try {
    const url = new URL(request.url);
    const payload = decodeOgRequest(url);
    const cardVariant = selectCardVariant(payload);
    const fonts = await loadFonts(cardVariant);

    const response = new ImageResponse(renderOgCard(payload, cardVariant), {
      width: 1200,
      height: 630,
      fonts,
      emoji: "twemoji",
    });

    const cacheVersion = cacheVersionFor(url);

    response.headers.set("Cache-Control", CACHE_CONTROL);
    response.headers.set("CDN-Cache-Control", CACHE_CONTROL);
    response.headers.set("Surrogate-Control", CACHE_CONTROL);
    response.headers.set(
      "Surrogate-Key",
      `og og:${payload.kind} og:${payload.page}`,
    );
    response.headers.set(
      "X-Autopublish-Cache-Scope",
      `public:og:${payload.page}`,
    );
    response.headers.set("X-Autopublish-Cache-Version", cacheVersion);

    return response;
  } catch (error) {
    const message = error instanceof Error ? error.message : "invalid_request";

    return new Response(message, {
      status: 400,
      headers: {
        "content-type": "text/plain; charset=utf-8",
        "cache-control": "no-store",
      },
    });
  }
}
