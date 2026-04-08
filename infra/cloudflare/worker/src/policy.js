const NON_CACHEABLE_PREFIXES = ["/auth", "/dashboard", "/api", "/live", "/rpc"];

export const primaryHostRedirectUrl = (url, primaryHost) => {
  const normalizedPrimaryHost = (primaryHost || "").trim();

  if (normalizedPrimaryHost === "") {
    return null;
  }

  if (url.hostname !== `www.${normalizedPrimaryHost}`) {
    return null;
  }

  const redirectUrl = new URL(url.toString());
  redirectUrl.hostname = normalizedPrimaryHost;

  return redirectUrl.toString();
};

export const shouldBypassDynamicCache = (request, url) => {
  if (!["GET", "HEAD"].includes(request.method)) {
    return true;
  }

  if (
    NON_CACHEABLE_PREFIXES.some(
      (prefix) =>
        url.pathname === prefix || url.pathname.startsWith(`${prefix}/`),
    )
  ) {
    return true;
  }

  if ((request.headers.get("authorization") || "").trim() !== "") {
    return true;
  }

  if ((request.headers.get("cookie") || "").trim() !== "") {
    return true;
  }

  if ((request.headers.get("upgrade") || "").toLowerCase() === "websocket") {
    return true;
  }

  return false;
};
