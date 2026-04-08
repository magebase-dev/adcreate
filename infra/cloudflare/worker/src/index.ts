import { primaryHostRedirectUrl, shouldBypassDynamicCache } from "./policy.js";

interface R2ObjectBody {
  body: ReadableStream<Uint8Array> | null;
  httpEtag: string;
  writeHttpMetadata: (headers: Headers) => void;
}

interface R2BucketBinding {
  get: (key: string) => Promise<R2ObjectBody | null>;
}

interface WorkerExecutionContext {
  waitUntil: (promise: Promise<unknown>) => void;
}

interface Env {
  ASSETS: R2BucketBinding;
  PRIMARY_HOST: string;
  ORIGIN_URL: string;
  STATIC_PREFIX: string;
  DYNAMIC_CACHE_SECONDS: string;
  STATIC_CACHE_SECONDS: string;
}

interface WorkerHandler {
  fetch: (
    request: Request,
    env: Env,
    ctx: WorkerExecutionContext,
  ) => Promise<Response>;
}

const STATIC_MIME_BY_EXTENSION: Record<string, string> = {
  css: "text/css; charset=utf-8",
  gif: "image/gif",
  html: "text/html; charset=utf-8",
  ico: "image/x-icon",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  js: "application/javascript; charset=utf-8",
  json: "application/json; charset=utf-8",
  png: "image/png",
  svg: "image/svg+xml",
  webp: "image/webp",
  xml: "application/xml; charset=utf-8",
};

const cacheableMethod = (method: string): boolean =>
  method === "GET" || method === "HEAD";

const sanitizeCacheSeconds = (
  value: string | undefined,
  fallback: number,
): number => {
  const parsed = Number.parseInt(value ?? "", 10);
  if (Number.isNaN(parsed) || parsed <= 0) return fallback;
  return parsed;
};

const detectMimeType = (key: string): string => {
  const extension = key.split(".").at(-1)?.toLowerCase();
  if (!extension) return "application/octet-stream";
  return STATIC_MIME_BY_EXTENSION[extension] ?? "application/octet-stream";
};

const withCacheHeader = (
  headers: Headers,
  seconds: number,
  immutable: boolean,
): void => {
  const immutablePart = immutable ? ", immutable" : "";
  headers.set("cache-control", `public, max-age=${seconds}${immutablePart}`);
};

const hasNoStoreDirective = (value: string | null): boolean => {
  if (!value) return false;
  return /\b(?:no-store|private)\b/i.test(value);
};

const applyDynamicCacheHeaders = (
  headers: Headers,
  fallbackSeconds: number,
): void => {
  const preferred =
    headers.get("cdn-cache-control") ?? headers.get("cache-control");

  if (preferred && !hasNoStoreDirective(preferred)) {
    headers.set("cache-control", preferred);

    if (!headers.has("cdn-cache-control")) {
      headers.set("cdn-cache-control", preferred);
    }

    if (!headers.has("surrogate-control")) {
      headers.set("surrogate-control", preferred);
    }

    return;
  }

  withCacheHeader(headers, fallbackSeconds, false);
  headers.set("cdn-cache-control", headers.get("cache-control") ?? "");
  headers.set(
    "surrogate-control",
    headers.get("cache-control") ?? `public, max-age=${fallbackSeconds}`,
  );
};

const normalizeStaticKey = (pathname: string, staticPrefix: string): string => {
  const key = pathname.replace(staticPrefix, "");
  return key.startsWith("/") ? key.slice(1) : key;
};

const fetchStatic = async (
  request: Request,
  env: Env,
  ctx: WorkerExecutionContext,
  cache: Cache,
  pathname: string,
): Promise<Response> => {
  const staticPrefix = env.STATIC_PREFIX || "/cdn/";
  const cacheSeconds = sanitizeCacheSeconds(env.STATIC_CACHE_SECONDS, 86_400);
  const cacheKey = new Request(request.url, { method: "GET" });

  if (cacheableMethod(request.method)) {
    const hit = await cache.match(cacheKey);
    if (hit) return hit;
  }

  const objectKey = normalizeStaticKey(pathname, staticPrefix);
  if (objectKey.length === 0) {
    return new Response("Asset key is required", { status: 400 });
  }

  const object = await env.ASSETS.get(objectKey);
  if (!object) {
    return new Response("Asset not found", { status: 404 });
  }

  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set("etag", object.httpEtag);
  headers.set(
    "content-type",
    headers.get("content-type") ?? detectMimeType(objectKey),
  );
  withCacheHeader(headers, cacheSeconds, true);

  const response = new Response(object.body, {
    status: 200,
    headers,
  });

  if (cacheableMethod(request.method)) {
    ctx.waitUntil(cache.put(cacheKey, response.clone()));
  }

  return response;
};

const fetchDynamic = async (
  request: Request,
  env: Env,
  ctx: WorkerExecutionContext,
  cache: Cache,
  url: URL,
): Promise<Response> => {
  const dynamicCacheSeconds = sanitizeCacheSeconds(
    env.DYNAMIC_CACHE_SECONDS,
    120,
  );
  const cacheKey = new Request(url.toString(), { method: "GET" });
  const bypassCache = shouldBypassDynamicCache(request, url);

  if (!bypassCache && cacheableMethod(request.method)) {
    const hit = await cache.match(cacheKey);
    if (hit) return hit;
  }

  const origin = new URL(env.ORIGIN_URL);
  origin.pathname = url.pathname;
  origin.search = url.search;

  const originRequest = new Request(origin.toString(), request);
  const originResponse = await fetch(originRequest);

  const headers = new Headers(originResponse.headers);
  const status = originResponse.status;
  const originCacheHeader =
    headers.get("cdn-cache-control") ?? headers.get("cache-control");
  const shouldCache =
    !bypassCache &&
    status >= 200 &&
    status < 400 &&
    !hasNoStoreDirective(originCacheHeader) &&
    cacheableMethod(request.method);

  if (shouldCache) {
    applyDynamicCacheHeaders(headers, dynamicCacheSeconds);
  } else {
    headers.set("cache-control", "no-store");
    headers.set("cdn-cache-control", "no-store");
    headers.set("surrogate-control", "no-store");
  }

  const response = new Response(originResponse.body, {
    status,
    statusText: originResponse.statusText,
    headers,
  });

  if (shouldCache) {
    ctx.waitUntil(cache.put(cacheKey, response.clone()));
  }

  return response;
};

export default {
  async fetch(
    request: Request,
    env: Env,
    ctx: WorkerExecutionContext,
  ): Promise<Response> {
    const url = new URL(request.url);
    const pathname = url.pathname;
    const cache = (caches as CacheStorage & { default: Cache }).default;
    const redirectUrl = primaryHostRedirectUrl(url, env.PRIMARY_HOST);

    if (redirectUrl) {
      return Response.redirect(redirectUrl, 301);
    }

    if (pathname.startsWith(env.STATIC_PREFIX || "/cdn/")) {
      return fetchStatic(request, env, ctx, cache, pathname);
    }

    return fetchDynamic(request, env, ctx, cache, url);
  },
} satisfies WorkerHandler;
