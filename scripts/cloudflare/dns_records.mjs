const trimOrEmpty = (value) => (value == null ? "" : String(value).trim());

export const parseBoolean = (value, defaultValue = false) => {
  if (value == null || value === "") {
    return defaultValue;
  }

  const normalizedValue = String(value).trim().toLowerCase();

  if (["1", "true", "yes", "on"].includes(normalizedValue)) {
    return true;
  }

  if (["0", "false", "no", "off"].includes(normalizedValue)) {
    return false;
  }

  throw new Error(`Invalid boolean value: ${value}`);
};

const recordNameFor = (domain, label, mode) => {
  if (mode !== "api") {
    return label;
  }

  if (label === "@") {
    return domain;
  }

  if (label === "www") {
    return `www.${domain}`;
  }

  if (label === "*") {
    return `*.${domain}`;
  }

  return label;
};

export const buildDesiredRecords = ({
  domain,
  rootTarget,
  wildcardEnabled = false,
  wwwTarget = "",
  wildcardTarget = "",
}) => {
  const normalizedDomain = trimOrEmpty(domain);
  const normalizedRootTarget = trimOrEmpty(rootTarget);
  const normalizedWwwTarget = trimOrEmpty(wwwTarget);
  const normalizedWildcardTarget = trimOrEmpty(wildcardTarget);

  if (normalizedDomain === "") {
    throw new Error("domain is required");
  }

  if (normalizedRootTarget === "") {
    throw new Error("rootTarget is required");
  }

  const recordNameMode = parseBoolean(
    process.env.CLOUDFLARE_DNS_RECORD_NAME_MODE === "api" ? "true" : "",
    false,
  )
    ? "api"
    : "abstract";

  const records = [
    {
      type: "CNAME",
      name: recordNameFor(normalizedDomain, "@", recordNameMode),
      content: normalizedRootTarget,
      proxied: true,
      ttl: 1,
    },
    {
      type: "CNAME",
      name: recordNameFor(normalizedDomain, "www", recordNameMode),
      content: normalizedWwwTarget || normalizedRootTarget,
      proxied: true,
      ttl: 1,
    },
  ];

  if (wildcardEnabled) {
    records.push({
      type: "CNAME",
      name: recordNameFor(normalizedDomain, "*", recordNameMode),
      content: normalizedWildcardTarget || normalizedRootTarget,
      proxied: true,
      ttl: 1,
    });
  }

  return records;
};
