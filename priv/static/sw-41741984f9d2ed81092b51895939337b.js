if (!self.define) {
  let e,
    i = {};
  const n = (n, r) => (
    (n = new URL(n + ".js", r).href),
    i[n] ||
      new Promise((i) => {
        if ("document" in self) {
          const e = document.createElement("script");
          ((e.src = n), (e.onload = i), document.head.appendChild(e));
        } else ((e = n), importScripts(n), i());
      }).then(() => {
        let e = i[n];
        if (!e) throw new Error(`Module ${n} didn’t register its module`);
        return e;
      })
  );
  self.define = (r, c) => {
    const s =
      e ||
      ("document" in self ? document.currentScript.src : "") ||
      location.href;
    if (i[s]) return;
    let d = {};
    const o = (e) => n(e, s),
      t = { module: { uri: s }, exports: d, require: o };
    i[s] = Promise.all(r.map((e) => t[e] || o(e))).then((e) => (c(...e), d));
  };
}
define(["./workbox-1ef09536"], function (e) {
  "use strict";
  (self.addEventListener("message", (e) => {
    e.data && "SKIP_WAITING" === e.data.type && self.skipWaiting();
  }),
    e.precacheAndRoute(
      [
        {
          url: "landing-route-grid.js",
          revision: "68b329da9893e34099c7d8ad5cb9c940",
        },
        { url: "app.js", revision: "5d31b9ec21e54d943bcda6a5a8ed59a0" },
        { url: "app.css", revision: "dd1180e5562e3f254c6348822f2109b5" },
        {
          url: "chunks/workbox-window.prod.es5-BIl4cyR9.js",
          revision: "07d1c6099570f23c79273d95d440dd66",
        },
        {
          url: "apple-touch-icon.png",
          revision: "c8b07bf814f6c9c90a49f49f894bef44",
        },
        { url: "favicon.svg", revision: "d0be0d9a6969671060e026aecfccec8f" },
        {
          url: "pwa-192x192.png",
          revision: "b33479d94ad942ccc9ca0ce8e5e125e5",
        },
        {
          url: "pwa-512x512.png",
          revision: "6f655867fba8d215d875956961b651bc",
        },
        {
          url: "manifest.webmanifest",
          revision: "f0ee9d9b165d1dd689ea48e7172bf29c",
        },
      ],
      {},
    ),
    e.cleanupOutdatedCaches(),
    e.registerRoute(
      new e.NavigationRoute(e.createHandlerBoundToURL("index.html")),
    ));
});
