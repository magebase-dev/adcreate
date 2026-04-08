const SUPPORTED_KINDS = ["marketing", "blog", "theme"];
const SUPPORTED_MARKETING_VARIANTS = [
  "landing",
  "docs",
  "product",
  "grid",
  "comparison",
  "paper",
];

const trimTo = (value, maxLength) => value.trim().slice(0, maxLength);

const readString = (searchParams, key, maxLength = 240) => {
  const value = searchParams.get(key);

  if (value == null) {
    return "";
  }

  return trimTo(value, maxLength);
};

const requiredString = (searchParams, key, maxLength = 240) => {
  const value = readString(searchParams, key, maxLength);

  if (value === "") {
    throw new Error(`${key} is required`);
  }

  return value;
};

const requireEnum = (value, label, supported) => {
  if (!supported.includes(value)) {
    throw new Error(`unsupported ${label}: ${value}`);
  }

  return value;
};

export function decodeOgRequest(url) {
  const searchParams = url.searchParams;
  const kind = requireEnum(
    requiredString(searchParams, "kind", 32),
    "OG kind",
    SUPPORTED_KINDS,
  );
  const payload = {
    kind,
    page: requiredString(searchParams, "page", 80),
    variant: requiredString(searchParams, "variant", 80),
    theme: readString(searchParams, "theme", 40),
    title: requiredString(searchParams, "title", 140),
    description: requiredString(searchParams, "description", 260),
    eyebrow: readString(searchParams, "eyebrow", 80),
    meta: readString(searchParams, "meta", 120),
    site: requiredString(searchParams, "site", 80),
    cta: readString(searchParams, "cta", 80),
    accent: readString(searchParams, "accent", 24),
  };

  if (kind === "theme" && payload.theme === "") {
    throw new Error("theme is required");
  }

  return payload;
}

export function selectCardVariant(payload) {
  switch (payload.kind) {
    case "marketing":
      return requireEnum(
        payload.variant,
        "OG marketing variant",
        SUPPORTED_MARKETING_VARIANTS,
      );

    case "blog":
      if (payload.variant !== "blog-post") {
        throw new Error(`unsupported OG blog variant: ${payload.variant}`);
      }

      return "blog-post";

    case "theme":
      if (payload.variant !== "theme") {
        throw new Error(`unsupported OG theme variant: ${payload.variant}`);
      }

      if (payload.theme === "organic") {
        return "organic-theme";
      }

      if (payload.theme === "highway") {
        return "highway-theme";
      }

      throw new Error(`unsupported OG theme: ${payload.theme}`);

    default:
      throw new Error(`unsupported OG kind: ${payload.kind}`);
  }
}
