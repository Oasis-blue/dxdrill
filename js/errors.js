/* DxDrill diagnostics: student-safe messages, copyable codes, local capture and optional server reports. */
(function () {
  "use strict";
  var DX = window.DX = window.DX || {};
  var KEY = "dx.error.queue.v1", DEVICE = "dx.error.device";
  var recent = Object.create(null);
  var registry = {
    "APP-ROUTE-001": ["A page could not be opened.", "high", "Application"],
    "APP-START-001": ["DxDrill could not finish starting.", "critical", "Application"],
    "APP-SCRIPT-001": ["A part of DxDrill could not load.", "critical", "Application"],
    "APP-JS-001": ["A page encountered an unexpected problem.", "high", "Application"],
    "DATA-LOAD-001": ["Some learning content could not be loaded.", "high", "Question bank"],
    "EXAM-LOAD-001": ["Your examination could not be prepared.", "high", "Examination"],
    "EXAM-SUBMIT-001": ["Your examination could not be submitted yet.", "critical", "Examination"],
    "NET-REQUEST-001": ["DxDrill could not complete an online request.", "medium", "Network"],
    "COMP-SUBMIT-001": ["Your challenge answer needed a connection check.", "high", "Daily Challenge"],
    "LEARN-PROGRESS-001": ["Your synced learning progress could not be loaded.", "high", "Learning progress"],
    "UI-PANEL-001": ["A page section could not refresh correctly.", "high", "Interface"],
    "DB-RPC-001": ["A learning service is not available in the database yet.", "high", "Database"],
    "DB-PERMISSION-001": ["The database did not allow a learning-progress request.", "high", "Database"],
    "AUTH-SESSION-001": ["Your sign-in session needs refreshing.", "medium", "Authentication"],
    "REMINDER-TEST-001": ["The test notification could not be sent.", "medium", "Study reminders"],
    "CACHE-UPDATE-001": ["DxDrill could not finish an application update.", "high", "Offline support"],
    "STORAGE-001": ["This device could not save some local information.", "high", "Storage"],
    "USER-REPORT-001": ["A problem was reported by a student.", "low", "User report"]
  };
  /* Administrator guidance is kept beside the canonical registry so the
     directory cannot silently drift from the codes students receive. */
  var adminGuidance = {
    "APP-ROUTE-001": ["The requested hash route has no registered page module.", "Check route registration, navigation links and the page module export."],
    "APP-START-001": ["The application bootstrap sequence did not complete.", "Inspect startup console errors, dependency order, configuration and required assets."],
    "APP-SCRIPT-001": ["A JavaScript asset failed to load or returned an unusable response.", "Check the asset URL, deployment contents, case-sensitive path, cache version and service-worker precache."],
    "APP-JS-001": ["An uncaught JavaScript exception interrupted page behaviour.", "Inspect the sanitized technical detail and reproduce on the reported page and app version."],
    "DATA-LOAD-001": ["Question-bank data could not be retrieved, parsed or made usable.", "Check question JSON paths, response status, schema validity and content bundle deployment."],
    "EXAM-LOAD-001": ["The examination module failed before a usable exam session was ready.", "Check exam.js and its dependencies, question availability, session setup and browser console."],
    "EXAM-SUBMIT-001": ["The exam submission workflow did not complete successfully.", "Verify authentication, submission RPC/API response, duplicate-submit handling and whether an attempt was persisted before retrying."],
    "NET-REQUEST-001": ["An asynchronous request failed; the code alone does not prove whether the cause is network, server or request handling.", "Inspect online status, HTTP/RPC response, timeout and server logs; identify the originating module before classifying root cause."],
    "COMP-SUBMIT-001": ["A timed competition answer submission failed or exceeded the client wait limit; the answer may or may not have committed before the response was lost.", "Check the competition_entries current_idx and competition_answers row for the affected user/attempt, correlate the timestamp and device context, and inspect Supabase RPC/network latency. The client performs a comp_state reconciliation before allowing another answer."],
    "LEARN-PROGRESS-001": ["The learner's synced progress request failed after the app classified the failure.", "Check my_learning_progress and my_learning_analytics RPCs, migration state, RLS permissions and network/auth status."],
    "UI-PANEL-001": ["A UI panel refresh threw an exception independently of the data request that triggered the refresh.", "Inspect the named panel/module, verify its DOM root exists before rendering, and keep UI refresh failures separate from network/RPC error handling."],
    "DB-RPC-001": ["A required Postgres RPC is missing, renamed or absent from the PostgREST schema cache.", "Verify the function name/signature, migration deployment and schema-cache refresh."],
    "DB-PERMISSION-001": ["Postgres rejected the request under grants or row-level security policies.", "Review authenticated-role grants, RLS policies and function security mode; do not disable RLS as a workaround."],
    "AUTH-SESSION-001": ["The current authentication token/session is invalid, expired or rejected.", "Check session refresh, JWT validity and Supabase auth status; ask the learner to sign in again if needed."],
    "REMINDER-TEST-001": ["The test-push workflow failed or the server did not confirm push-service acceptance.", "Inspect the swift-action invocation logs, HTTP response, VAPID configuration, subscription validity and delivered count."],
    "CACHE-UPDATE-001": ["The service worker could not install or complete an application cache update.", "Inspect service-worker install/activate logs, precache URLs, asset availability and cache version consistency."],
    "STORAGE-001": ["A local browser storage operation failed or storage was unavailable.", "Check quota, private-browsing restrictions, browser storage support and serialization errors; preserve server-side data."],
    "USER-REPORT-001": ["A learner submitted a general report; this code is a reporting category, not a confirmed technical root cause.", "Read the learner description and attached page/version context, then classify or link the underlying incident."]
  };
  function read(key, fallback) { try { var v = localStorage.getItem(key); return v ? JSON.parse(v) : fallback; } catch (_) { return fallback; } }
  function write(key, value) { try { localStorage.setItem(key, JSON.stringify(value)); return true; } catch (_) { return false; } }
  function device() {
    var id = ""; try { id = localStorage.getItem(DEVICE) || ""; } catch (_) {}
    if (!id) { id = "d" + Math.random().toString(36).slice(2, 10) + Date.now().toString(36); try { localStorage.setItem(DEVICE, id); } catch (_) {} }
    return id;
  }
  function version() { var m = ""; try { m = (document.cookie.match(/(?:^|;\\s*)dxv=([^;]+)/) || [])[1] || ""; var meta = document.querySelector('meta[name="dx-version"]'); if (!m && meta) m = meta.getAttribute("content") || ""; } catch (_) {} return m || (window.DX_VERSION || "unknown"); }
  function codeFor(code) { return registry[code] ? code : "APP-JS-001"; }
  function safeMessage(e) {
    var m = String(e && (e.message || e.reason) || e || "Unexpected error");
    return m.replace(/https?:\/\/\S+/g, "[url]").replace(/(token|password|authorization)\s*[:=]\s*\S+/ig, "$1=[redacted]").slice(0, 240);
  }
  function context(extra) {
    return {
      page: String((location.hash || "#home").slice(1, 32)),
      version: version(),
      browser: String(navigator.userAgent || "").slice(0, 180),
      language: String(navigator.language || "").slice(0, 16),
      online: navigator.onLine !== false,
      device: device(),
      detail: extra || ""
    };
  }
  function queue() { var q = read(KEY, []); return Array.isArray(q) ? q : []; }
  function store(record) {
    var q = queue(); q.push(record); if (q.length > 30) q = q.slice(-30); write(KEY, q);
  }
  function show(record) {
    var msg = record.userMessage + " Reference: " + record.code;
    if (DX.toast) DX.toast(msg, "error");
    else {
      var region = document.getElementById("toast-region");
      if (region) { var p = document.createElement("p"); p.className = "note bad"; p.textContent = msg; region.appendChild(p); }
    }
  }
  function capture(code, error, extra, notify) {
    code = codeFor(code);
    var def = registry[code], technical = safeMessage(error), fingerprint = code + "|" + technical;
    if (code !== "USER-REPORT-001" && recent[fingerprint] && Date.now() - recent[fingerprint].at < 60000) return recent[fingerprint].record;
    var rec = {
      code: code, module: def[2], severity: def[1], userMessage: def[0],
      technical: technical, context: context(extra), at: new Date().toISOString()
    };
    store(rec);
    if (code !== "USER-REPORT-001") recent[fingerprint] = { at: Date.now(), record: rec };
    if (notify) show(rec);
    setTimeout(trySync, 0);
    return rec;
  }
  function trySync() {
    if (!navigator.onLine) return;
    var cloud = DX.cloud, q = queue();
    if (!cloud || !cloud.ok || !cloud.sb || !q.length || trySync.busy) return;
    trySync.busy = true;
    var batch = q.slice(0, 8), sent = [];
    Promise.all(batch.map(function (r) {
      return cloud.sb.rpc("submit_error_report", {
        p_code: r.code, p_module: r.module, p_severity: r.severity,
        p_message: r.userMessage, p_description: r.description || "",
        p_context: Object.assign({}, r.context, { detail: r.technical }), p_device: device()
      }).then(function (x) { if (!x.error) sent.push(r.at); });
    })).then(function () {
      if (sent.length) write(KEY, queue().filter(function (r) { return sent.indexOf(r.at) < 0; }));
    }).catch(function () {}).then(function () { trySync.busy = false; });
  }
  function report(code, description) {
    var rec = capture(code || "USER-REPORT-001", "Student submitted a problem report", "Student-submitted report", false);
    rec.description = String(description || "").trim().slice(0, 800);
    var q = queue(); q[q.length - 1] = rec; write(KEY, q);
    trySync();
    return rec;
  }
  function copyCode(code) {
    var value = String(code || "");
    function fallback() {
      var t = document.createElement("textarea"); t.value = value; t.setAttribute("readonly", ""); t.style.position = "fixed"; t.style.opacity = "0";
      document.body.appendChild(t); t.select(); try { document.execCommand("copy"); } catch (_) {} t.remove();
      if (DX.toast) DX.toast("If copying did not work, you can select the code manually.");
    }
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(value).then(function () { if (DX.toast) DX.toast("Error code copied."); }).catch(fallback);
    else fallback();
  }
  function openReport(prefill) {
    var old = document.getElementById("dx-error-dialog"); if (old) old.remove();
    var d = document.createElement("div"); d.id = "dx-error-dialog"; d.className = "dx-error-backdrop";
    var last = prefill || queue().slice(-1)[0] || null;
    var code = last ? last.code : "USER-REPORT-001";
    d.innerHTML = '<section class="dx-error-dialog" role="dialog" aria-modal="true" aria-labelledby="dx-error-title"><button type="button" class="dx-error-close" aria-label="Close">×</button><p class="eyebrow">DxDrill support</p><h2 id="dx-error-title">Report a problem</h2><p class="lede">Tell us what happened. You do not need to wait for an administrator to come online.</p><p class="dx-error-code"><span>Reference code</span><b id="dx-err-code"></b><button type="button" class="btn small" data-copy>Copy code</button></p><label class="label" for="dx-err-desc">What were you trying to do?</label><textarea id="dx-err-desc" maxlength="800" rows="4" placeholder="Describe what happened (optional)"></textarea><p class="hint">We attach the page, app version, browser and a short technical diagnostic. We do not attach passwords or exam answers.</p><div class="row tight"><button type="button" class="btn primary" data-send>Send report</button><button type="button" class="btn ghost" data-cancel>Cancel</button></div><p class="hint" data-result role="status"></p></section>';
    d.querySelector("#dx-err-code").textContent = code;
    d.addEventListener("click", function (e) {
      if (e.target === d || e.target.closest(".dx-error-close") || e.target.closest("[data-cancel]")) { d.remove(); return; }
      if (e.target.closest("[data-copy]")) { copyCode(code); return; }
      if (e.target.closest("[data-send]")) {
        var b = d.querySelector("[data-send]"), result = d.querySelector("[data-result]");
        b.disabled = true; b.textContent = "Sending…";
        var rec = report(code, d.querySelector("#dx-err-desc").value);
        result.textContent = "Report saved on this device. " + (navigator.onLine ? "It will sync when the reporting service is available." : "It will be sent when you are back online.") + " Keep reference " + rec.code + ".";
        b.textContent = "Report saved"; b.disabled = true;
      }
    });
    document.body.appendChild(d);
    d.querySelector("textarea").focus();
  }
  function installButton() {
    if (document.getElementById("dx-report-trigger")) return;
    var b = document.createElement("button"); b.id = "dx-report-trigger"; b.type = "button"; b.textContent = "Report a problem";
    b.setAttribute("aria-label", "Report a problem to DxDrill support");
    b.addEventListener("click", function () { openReport(); });
    document.body.appendChild(b);
  }
  window.addEventListener("error", function (e) {
    if (e && e.target && (e.target.src || e.target.href)) {
      var url = String(e.target.src || e.target.href);
      if (/\.js(?:[?#]|$)/i.test(url)) capture("APP-SCRIPT-001", new Error("Script resource failed to load: " + url), url.split("/").slice(-2).join("/"), true);
      return;
    }
    capture("APP-JS-001", e && (e.error || e.message), (e && e.filename ? e.filename.split("/").slice(-1)[0] + ":" + e.lineno : ""), true);
  }, true);
  function classifyUnhandled(reason) {
    var m = safeMessage(reason).toLowerCase(), code = String(reason && reason.code || ""), status = Number(reason && reason.status) || 0;
    if (/failed to fetch|fetch failed|networkerror|network request|\bnetwork\b|timeout|load failed|connection/i.test(m) || reason && reason.name === "AuthRetryableFetchError" || status === 0 || [502, 503, 504, 540].indexOf(status) > -1) return "NET-REQUEST-001";
    if (/pgrst202|42883|schema cache|function .* does not exist/i.test(code + " " + m)) return "DB-RPC-001";
    if (code === "42501" || /permission denied|row.level security/i.test(m)) return "DB-PERMISSION-001";
    if (status === 401 || status === 403 || /jwt|token.*expired|invalid.*token/i.test(m)) return "AUTH-SESSION-001";
    return "APP-JS-001";
  }
  window.addEventListener("unhandledrejection", function (e) {
    var reason = e && e.reason, code = classifyUnhandled(reason);
    /* Do not label every rejected promise as a network failure; preserve the real category. */
    capture(code, reason, "Unhandled promise rejection · " + (reason && reason.name ? reason.name : "unknown type"), code === "APP-JS-001");
  });
  window.addEventListener("online", trySync);
  if (navigator.serviceWorker && navigator.serviceWorker.addEventListener) {
    navigator.serviceWorker.addEventListener("message", function (e) {
      var data = e && e.data;
      if (data && data.type === "DX_ERROR") capture(codeFor(data.code || "CACHE-UPDATE-001"), data.detail || "Service worker update failed", "Service worker installation", true);
    });
  }
  window.addEventListener("load", function () { installButton(); setTimeout(trySync, 1800); });
  window.addEventListener("hashchange", function () { installButton(); });
  DX.errors = {
    registry: registry, adminGuidance: adminGuidance, capture: capture, report: report, openReport: openReport,
    copyCode: copyCode, sync: trySync, showPageUnavailable: function (page) {
      var rec = capture("APP-ROUTE-001", "No registered module for route " + page, page, false);
      return '<div class="wrap stack dx-error-page"><p class="eyebrow">Something went wrong</p><h1>We couldn’t open this page.</h1><p class="lede">Try reloading DxDrill. If the problem continues, send us the reference code below.</p><p class="dx-error-code"><b>' + rec.code + '</b><button class="btn small" type="button" data-dx-copy="' + rec.code + '">Copy code</button><button class="btn small primary" type="button" data-dx-report="' + rec.code + '">Report problem</button></p></div>';
    }
  };
  document.addEventListener("click", function (e) {
    var c = e.target.closest && e.target.closest("[data-dx-copy]"); if (c) { copyCode(c.getAttribute("data-dx-copy")); return; }
    var r = e.target.closest && e.target.closest("[data-dx-report]"); if (r) { var code = r.getAttribute("data-dx-report"); var matches = queue().filter(function (x) { return x.code === code; }); openReport(matches.length ? matches[matches.length - 1] : { code: code }); }
  });
  setTimeout(installButton, 0);
})();