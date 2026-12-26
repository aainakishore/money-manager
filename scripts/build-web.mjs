import { cp, mkdir, readFile, rm, writeFile } from "node:fs/promises";
import path from "node:path";
import { createHash } from "node:crypto";

const root = process.cwd();
const webDir = path.join(root, "web");
const outputs = ["dist", "docs"];
const qrModule = path.join(root, "node_modules", "jsqr");

const zxing = path.join(root, "node_modules", "zxing-wasm");
const readerFiles = [
  ["dist/iife/reader/index.js", "zxing.js"],
  ["dist/reader/zxing_reader.wasm", "zxing_reader.wasm"],
  ["LICENSE", "zxing-LICENSE.txt"]
];

const pdfRoot = path.join(root, "node_modules", "pdfjs-dist");
const pdfFiles = [["legacy/build/pdf.min.mjs","pdf.js"],["legacy/build/pdf.worker.min.mjs","pdf.worker.js"],["LICENSE","pdf-LICENSE.txt"]];
const cacheInputs = ["app.js", "zepto.js", "bank.js", "tools.js", "market.js", "chapters.js", "course.js", "school.js", "styles.css", "school.css", "index.html", "manifest.webmanifest", "service-worker.js"];
const hash = createHash("sha256");
for (const file of cacheInputs) {
  hash.update(await readFile(path.join(webDir, file), "utf8"));
}
hash.update(await readFile(path.join(qrModule, "dist", "jsQR.js")));
for (const [file] of readerFiles) hash.update(await readFile(path.join(zxing, file)));
for (const [file] of pdfFiles) hash.update(await readFile(path.join(pdfRoot,file)));
const cacheName = `money-lens-${hash.digest("hex").slice(0, 12)}`;

for (const output of outputs) {
  const target = path.join(root, output);
  await rm(target, { recursive: true, force: true });
  await mkdir(target, { recursive: true });
  await cp(webDir, target, { recursive: true });
  const vendor = path.join(target, "vendor");
  await mkdir(vendor, { recursive: true });
  await cp(path.join(qrModule, "dist", "jsQR.js"), path.join(vendor, "jsQR.js"));
  await cp(path.join(qrModule, "LICENSE"), path.join(vendor, "jsQR-LICENSE.txt"));

  for (const [file,name] of readerFiles) await cp(path.join(zxing,file),path.join(vendor,name));

  for (const [file,name] of pdfFiles) await cp(path.join(pdfRoot,file),path.join(vendor,name));

  // Stamp a deterministic cache key into the copied service worker to avoid manual bumps.
  const swPath = path.join(target, "service-worker.js");
  const sw = await readFile(swPath, "utf8");
  await writeFile(swPath, sw.replace("__MONEYLENS_CACHE__", cacheName), "utf8");
  // An older installed worker may still be serving the previous unversioned scripts.
  const indexPath = path.join(target, "index.html");
  const index = await readFile(indexPath, "utf8");
  await writeFile(indexPath, index.replace(/(src|href)="([\w.-]+\.(?:js|css))"/g, `$1="$2?v=${cacheName}"`));
}

console.log(`Built MoneyLens PWA to dist/ and docs/ (cache: ${cacheName})`);
