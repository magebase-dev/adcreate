import {
  printErrors,
  readFiles,
  scanURLs,
  validateFiles,
} from "next-validate-link";

async function main() {
  const scanned = await scanURLs({ preset: "next" });
  const files = await readFiles("content/**/*.{md,mdx}");
  const results = await validateFiles(files, { scanned });

  printErrors(results, true);
}

void main();
