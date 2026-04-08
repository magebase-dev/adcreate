import path from "node:path";
import { fileURLToPath } from "node:url";

import { createMDX } from "fumadocs-mdx/next";

const withMDX = createMDX();
const rootDir = path.dirname(fileURLToPath(import.meta.url));

const nextConfig = {
  pageExtensions: ["ts", "tsx", "md", "mdx"],
  serverExternalPackages: ["@takumi-rs/image-response"],
  turbopack: {
    root: rootDir,
  },
  images: {
    unoptimized: true,
  },
  async rewrites() {
    return [
      {
        source: "/:lang/docs/:path*.mdx",
        destination: "/llms.mdx/:lang/docs/:path*",
      },
    ];
  },
};

export default withMDX(nextConfig);
