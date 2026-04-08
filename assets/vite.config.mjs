import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";
import { fileURLToPath } from "node:url";
import path from "node:path";

const rootDir = fileURLToPath(new URL(".", import.meta.url));

export default defineConfig({
  resolve: {
    alias: {
      "$app/environment": path.resolve(
        rootDir,
        "js/shims/sveltekit-environment.js",
      ),
    },
  },
  css: {
    modules: {
      generateScopedName: (localName, filename) => {
        const moduleName = path
          .basename(filename, ".module.css")
          .replace(/[^a-zA-Z0-9_-]/g, "-");

        return `${moduleName}__${localName}`;
      },
    },
  },
  plugins: [svelte()],
  server: {
    host: "0.0.0.0",
    port: 5173,
    strictPort: true,
  },
  build: {
    outDir: path.resolve(rootDir, "../priv/static/assets"),
    emptyOutDir: true,
    manifest: false,
    cssCodeSplit: false,
    rollupOptions: {
      input: {
        app: path.resolve(rootDir, "js/app.js"),
      },
      output: {
        entryFileNames: (chunkInfo) =>
          chunkInfo.name === "app" ? "app.js" : "[name].js",
        chunkFileNames: "chunks/[name]-[hash].js",
        assetFileNames: (assetInfo) => {
          if ((assetInfo.name || "").endsWith(".css")) {
            return "app.css";
          }

          return "assets/[name]-[hash][extname]";
        },
      },
    },
  },
});
