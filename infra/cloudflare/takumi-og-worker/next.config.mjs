import path from "node:path";
import { fileURLToPath } from "node:url";

import { initOpenNextCloudflareForDev } from "@opennextjs/cloudflare";

const rootDir = path.dirname(fileURLToPath(import.meta.url));

const nextConfig = {
  serverExternalPackages: ["@takumi-rs/core"],
  turbopack: {
    root: rootDir,
  },
};

export default nextConfig;

initOpenNextCloudflareForDev();
