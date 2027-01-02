const CACHE_NAME = "money-lens-19ceec1b377d";
const ASSETS = [
  "./index.html", "./vendor/jsQR.js", "./vendor/pdf.js", "./vendor/pdf.worker.js", "./vendor/zxing.js", "./vendor/zxing_reader.wasm", "./manifest.webmanifest",
  "./icons/icon-192.png", "./icons/icon-512.png",
  ...["styles.css", "school.css", "chapters.js", "course.js", "school.js", "app.js", "bank.js", "amazon.js", "zepto.js", "market.js", "tools.js"]
    .map(name => `./${name}?v=${CACHE_NAME}`)
];

self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await cache.addAll(ASSETS.map(path => new Request(new URL(path, self.registration.scope), {cache:"reload"})));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(key => key.startsWith("money-lens-") && key !== CACHE_NAME)
      .map(key => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", event => {
  const request = event.request;
  if (request.method !== "GET" || !request.url.startsWith(self.registration.scope)) return;
  const url = new URL(request.url);
  const path = "./" + url.pathname.slice(new URL(self.registration.scope).pathname.length);
  if (request.mode === "navigate" && (path === "./" || path === "./index.html")) {
    event.respondWith((async () => {
      try {
        const response = await fetch(request, {cache:"no-store"});
        if (response.ok) return response;
      } catch { /* Use the last complete installation while offline. */ }
      return (await caches.open(CACHE_NAME)).match("./index.html");
    })());
  } else if (["./vendor/tesseract.min.js","./vendor/worker.min.js","./vendor/tesseract-core-lstm.wasm.js","./vendor/eng.traineddata.gz"].includes(path)) {
    // Keep the OCR engine optional for people who only use manual entries.
    event.respondWith((async()=>{
      const cache=await caches.open(CACHE_NAME);
      const hit=await cache.match(request);
      if(hit)return hit;
      const response=await fetch(request);
      if(response.ok)await cache.put(request,response.clone()).catch(()=>{});
      return response;
    })());
  } else if (ASSETS.includes(path + url.search)) {
    event.respondWith(caches.open(CACHE_NAME).then(async cache => (await cache.match(request)) || fetch(request)));
  }
});
