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
const ocrFiles = [
  ["tesseract.js/dist/tesseract.min.js","tesseract.min.js"],
  ["tesseract.js/dist/worker.min.js","worker.min.js"],
  ["tesseract.js-core/tesseract-core-lstm.wasm.js","tesseract-core-lstm.wasm.js"],
  ["@tesseract.js-data/eng/4.0.0_best_int/eng.traineddata.gz","eng.traineddata.gz"],
  ["tesseract.js/LICENSE.md","tesseract-LICENSE.md"],
  ["tesseract.js-core/LICENSE","tesseract-core-LICENSE.txt"],
  ...["worker.min.js.LICENSE.txt","tesseract.min.js.LICENSE.txt"].map(name=>["tesseract.js/dist/"+name,name])
];
const cacheInputs = ["app.js","amazon.js", "zepto.js", "bank.js", "tools.js", "market.js", "chapters.js", "course.js", "school.js", "styles.css", "school.css", "index.html", "manifest.webmanifest", "service-worker.js"];
const hash = createHash("sha256");
for (const file of cacheInputs) {
  hash.update(await readFile(path.join(webDir, file), "utf8"));
}
hash.update(await readFile(path.join(qrModule, "dist", "jsQR.js")));
for (const [file] of readerFiles) hash.update(await readFile(path.join(zxing, file)));
for (const [file] of pdfFiles) hash.update(await readFile(path.join(pdfRoot,file)));
for(const [file] of ocrFiles)hash.update(await readFile(path.join(root,"node_modules",file)));
const cacheName = `money-lens-${hash.digest("hex").slice(0, 12)}`;

for (const output of outputs) {
  const target = path.join(root, output);
  await rm(target, { recursive: true, force: true });
  await mkdir(target, { recursive: true });
  // Only release known app assets. A stray invoice or backup in web/ must stay private.
  await mkdir(path.join(target,"icons"), { recursive: true });
  for (const file of [...cacheInputs,"icons/icon-192.png","icons/icon-512.png"]) {
    await cp(path.join(webDir,file),path.join(target,file));
  }
  const vendor = path.join(target, "vendor");
  await mkdir(vendor, { recursive: true });
  await cp(path.join(qrModule, "dist", "jsQR.js"), path.join(vendor, "jsQR.js"));
  await cp(path.join(qrModule, "LICENSE"), path.join(vendor, "jsQR-LICENSE.txt"));

  for (const [file,name] of readerFiles) await cp(path.join(zxing,file),path.join(vendor,name));

  for (const [file,name] of pdfFiles) await cp(path.join(pdfRoot,file),path.join(vendor,name));

  for(const [file,name] of ocrFiles)await cp(path.join(root,"node_modules",file),path.join(vendor,name));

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
