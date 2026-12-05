/* DxDrill service worker: lets the site open and run with no connection.
   Bump VERSION whenever you change files in js/, css/ or index.html so phones pick up the new code. */
var VERSION = "dxdrill-v16.16";
var IMG = "dxdrill-img";   /* pictures live in their own cache that is kept when VERSION changes, so a bad connection after an update does not lose them */
var SHELL = [
  "./", "index.html", "help.html", "checker.html", "tf-checker.html", "mb-tracker/mb-tracker.html", "mb-tracker/topic-practice-map.js", "manifest.webmanifest", "css/style.css",
  "js/errors.js", "js/data.js", "js/streak.js", "js/truefalse.js", "js/nuggets.js", "js/media.js", "js/practice.js", "js/exam.js", "js/fx.js", "js/hall.js", "js/tips.js", "js/screen.js", "js/remote.js", "js/spotter.js", "js/features.js", "js/library.js", "js/library-workflows.js", "js/cloud.js", "js/library-catalogue.js", "js/library-media.js", "js/reminders.js", "js/polls.js", "js/about.js", "js/start.js", "js/feedback.js", "js/comps.js", "js/rooms.js", "js/debates.js", "js/study-groups.js", "js/cards.js", "js/wrapped.js", "js/app.js",
  "data/curriculum.json", "data/manifest.json",
  "icons/icon-192.png", "icons/icon-512.png", "icons/apple-touch-icon.png", "icons/favicon-32.png"
];
var CDN = /^https:\/\/(cdn\.jsdelivr\.net|fonts\.googleapis\.com|fonts\.gstatic\.com)\//;
var NETWORK_WAIT = 1500; /* on a slow connection, use the saved copy after 4 seconds */

self.addEventListener("install", function (e) {
  e.waitUntil(caches.open(VERSION).then(function (cache) {
    /* Keep install traffic small enough for mobile connections. */
    function runLimited(items, limit, worker) {
      var next = 0;
      return Promise.all(new Array(Math.min(limit, items.length)).fill(0).map(function () {
        return (function run() {
          if (next >= items.length) return Promise.resolve();
          var item = items[next++];
          return Promise.resolve(worker(item)).then(run);
        })();
      }));
    }
    /* Do not activate a new app shell if one of its scripts failed to cache. Otherwise the
       router can load without a page module (for example js/exam.js) and show a false
       "file missing" error. Download shell files in a small queue, not all at once. */
    var shell = runLimited(SHELL, 3, function (u) {
      return cache.add(new Request(u, { cache: "reload" })).catch(function (err) {
        if (/\\.js$/i.test(u) || u === "index.html" || u === "css/style.css") throw err;
      });
    });
    /* Question and term files are cached lazily by networkFirst() as the app loads them.
       Pre-downloading all 518 files during install overwhelms slow mobile connections and
       delays service-worker activation. */
    /* The scripts and fonts from other sites are saved on a best-effort basis. */
    var cdn = Promise.all([
      "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.45.4/dist/umd/supabase.js",
      "https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=Space+Grotesk:wght@500;700&display=swap"
    ].map(function (u) { return fetch(u).then(function (r) { if (r.ok) return cache.put(u, r); }).catch(function () {}); }));
    return Promise.all([shell, cdn]);
  }).then(function () { return self.skipWaiting(); }).catch(function (err) {
    return self.clients.matchAll({ includeUncontrolled: true }).then(function (clients) {
      clients.forEach(function (client) {
        client.postMessage({ type: "DX_ERROR", code: "CACHE-UPDATE-001", detail: err && err.message ? String(err.message).slice(0, 180) : "App shell installation failed" });
      });
    }).then(function () { throw err; });
  }));
});

self.addEventListener("activate", function (e) {
  e.waitUntil(caches.keys().then(function (keys) {
    return Promise.all(keys.filter(function (k) { return k !== VERSION && k !== IMG; }).map(function (k) { return caches.delete(k); }));
  }).then(function () { return self.clients.claim(); }));
});

/* Versioned question, curriculum and term JSON is immutable within an app-shell
   version. Serve cached copies immediately; fetch and cache on first use. A version bump
   invalidates these files cleanly when a release changes the content. */
function dataCacheFirst(req) {
  return caches.open(VERSION).then(function (cache) {
    return cache.match(req, { ignoreSearch: true }).then(function (hit) {
      if (hit) return hit;
      return fetch(req).then(function (res) {
        if (res && res.ok) cache.put(req, res.clone()).catch(function () {});
        return res;
      });
    });
  });
}

function networkFirst(req) {
  return caches.open(VERSION).then(function (cache) {
    return cache.match(req, { ignoreSearch: true }).then(function (hit) {
      var net = fetch(req, { cache: "no-cache" }).then(function (res) {
        if (res && res.ok) cache.put(req, res.clone());
        return res;
      });
      if (!hit) {
        /* Nothing saved yet: wait for the network. For a page load that fails, show the saved app. */
        return net.catch(function () { return req.mode === "navigate" ? cache.match("index.html") : Response.error(); });
      }
      /* Something is saved: prefer fresh, but fall back to the saved copy when offline or slow. */
      return Promise.race([
        net.catch(function () { return hit; }),
        new Promise(function (resolve) { setTimeout(function () { resolve(hit); }, NETWORK_WAIT); })
      ]);
    });
  });
}

function staleWhileRevalidate(req) {
  return caches.open(VERSION).then(function (cache) {
    return cache.match(req).then(function (hit) {
      var net = fetch(req).then(function (res) {
        if (res && (res.ok || res.type === "opaque")) {
          cache.put(req, res.clone()).catch(function () { /* A cache write must not break the live response. */ });
        }
        return res;
      }).catch(function (err) {
        /* A cached response is already being served. A failed background refresh is expected
           on flaky/offline connections and must not become an unhandled rejection. */
        if (hit) return hit;
        throw err;
      });
      return hit || net;
    });
  });
}

/* Pictures: show the saved copy straight away and refresh it quietly in the background. */
function pictureCache(req) {
  return caches.open(IMG).then(function (cache) {
    return cache.match(req).then(function (hit) {
      var net = fetch(req).then(function (res) { if (res && res.ok) cache.put(req, res.clone()); return res; });
      if (hit) { net.catch(function () {}); return hit; }
      return net;
    });
  });
}


/* Push messages must always produce a visible notification (including on Safari). */
self.addEventListener("push", function (e) {
  var payload = { title: "A little DxDrill reminder", body: "A few practice questions can keep your learning moving.", url: "./#practice" };
  if (e.data) {
    try {
      var incoming = e.data.json();
      if (incoming && typeof incoming === "object") {
        if (typeof incoming.title === "string") payload.title = incoming.title.slice(0, 80);
        if (typeof incoming.body === "string") payload.body = incoming.body.slice(0, 180);
        if (typeof incoming.url === "string") payload.url = incoming.url;
      }
    } catch (err) {
      var plain = e.data.text();
      if (plain) payload.body = plain.slice(0, 180);
    }
  }
  var target;
  try {
    target = new URL(payload.url, self.registration.scope);
    if (target.origin !== self.location.origin) target = new URL("./#practice", self.registration.scope);
  } catch (err) {
    target = new URL("./#practice", self.registration.scope);
  }
  e.waitUntil(self.registration.showNotification(payload.title, {
    body: payload.body,
    icon: "./icons/icon-192.png",
    badge: "./icons/icon-192.png",
    tag: "dxdrill-study-reminder",
    renotify: false,
    data: { url: target.href }
  }));
});

self.addEventListener("notificationclick", function (e) {
  e.notification.close();
  var target = new URL("./#practice", self.registration.scope).href;
  try {
    var requested = e.notification.data && e.notification.data.url;
    var parsed = new URL(requested, self.registration.scope);
    if (parsed.origin === self.location.origin) target = parsed.href;
  } catch (err) { }
  e.waitUntil(clients.matchAll({ type: "window", includeUncontrolled: true }).then(function (list) {
    for (var i = 0; i < list.length; i++) {
      if (new URL(list[i].url).origin === self.location.origin) {
        if ("navigate" in list[i]) return list[i].navigate(target).then(function (client) { return client ? client.focus() : list[i].focus(); });
        return list[i].focus();
      }
    }
    return clients.openWindow(target);
  }));
});

self.addEventListener("fetch", function (e) {
  var req = e.request;
  if (req.method !== "GET") return;
  var url = new URL(req.url);
  if (url.origin === self.location.origin && url.pathname.indexOf("/data/img/") > -1) { e.respondWith(pictureCache(req)); return; }
  if (url.origin === self.location.origin && /\/data\/(questions\/.*\.json|[^/]+\.json)$/.test(url.pathname)) { e.respondWith(dataCacheFirst(req)); return; }
  if (url.origin === self.location.origin) { e.respondWith(networkFirst(req)); return; }
  if (CDN.test(req.url)) { e.respondWith(staleWhileRevalidate(req)); return; }
  /* anything else (Supabase accounts and leaderboards) goes straight to the network */
});
