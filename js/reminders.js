/* Account-linked Web Push study reminder controls. Permission is requested only after an explicit button tap. */
(function () {
  var DX = window.DX;
  var R = { loaded: false, loading: false, prefs: null, subscription: false, localPushSubscription: false, otherSubscriptions: 0, error: "", busy: false };
  DX.reminders = R;
  /* Supabase function was originally deployed as "swift-action" and later
     renamed in the Dashboard to "study-reminders". Its invocation URL/slug
     remains /functions/v1/swift-action, which is the endpoint used here. */
  var FN = "https://dkullruinrnwjmhlxlpl.supabase.co/functions/v1/swift-action";
  function client() { return DX.cloud && DX.cloud.sb && DX.cloud.user ? DX.cloud.sb : null; }
  function repaint() {
    if ((location.hash || "").slice(1) === "account" && DX.account && DX.cloud && DX.cloud.app) DX.account.render(DX.cloud.app); else if (((location.hash || "#home").slice(1) === "home" || location.hash === "") && DX.refreshHome) DX.refreshHome();
  }
  function normalizeTime(value) {
    if (typeof value !== "string") return "19:00";
    var match = value.match(/^([01]\d|2[0-3]):([0-5]\d)(?::[0-5]\d(?:\.\d+)?)?$/);
    return match ? match[1] + ":" + match[2] : "19:00";
  }
  function defaults() {
    var zone = "Africa/Lagos";
    try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone || zone; } catch (e) {}
    return { enabled: false, local_time: "19:00", timezone: zone, days_of_week: [1,2,3,4,5,6,7], quiet_start: null, quiet_end: null, competition_reminders: false, competition_email_enabled: false, email_enabled: false, reminder_type: "daily_practice" };
  }
  R.load = function (force) {
    var sb = client();
    if (!sb || R.loading || (R.loaded && !force)) return Promise.resolve();
    R.loading = true; repaint();
    return sb.from("study_reminder_preferences").select("*").maybeSingle().then(function (res) {
      R.loading = false; R.loaded = true;
      if (res.error) { R.error = "Reminder settings are not available yet. The database update-24.sql must be run first."; repaint(); return; }
      R.prefs = res.data || defaults();
      R.prefs.local_time = normalizeTime(R.prefs.local_time);
      return Promise.all([
        sb.from("study_push_subscriptions").select("endpoint"),
        ("serviceWorker" in navigator ? navigator.serviceWorker.getRegistration("./") : Promise.resolve(null))
          .then(function (reg) { return reg && reg.pushManager ? reg.pushManager.getSubscription() : null; })
      ]).then(function (results) {
        var rows = results[0] && !results[0].error && Array.isArray(results[0].data) ? results[0].data : [];
        var localSub = results[1];
        var localEndpoint = localSub && localSub.endpoint ? localSub.endpoint : "";
        R.localPushSubscription = !!localEndpoint;
        R.subscription = !!(localEndpoint && rows.some(function (row) { return row.endpoint === localEndpoint; }));
        R.otherSubscriptions = rows.filter(function (row) { return !localEndpoint || row.endpoint !== localEndpoint; }).length;
        repaint();
      });
    }).catch(function () { R.loading = false; R.loaded = true; R.error = "Could not load reminder settings. Check your connection."; repaint(); });
  };
  function b64url(s) {
    var p = "=".repeat((4 - s.length % 4) % 4), raw = atob((s + p).replace(/-/g, "+").replace(/_/g, "/"));
    var out = new Uint8Array(raw.length);
    for (var i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
    return out;
  }
  function authHeaders() {
    return client().auth.getSession().then(function (r) {
      var token = r.data && r.data.session && r.data.session.access_token;
      if (!token) throw new Error("Your session has expired. Sign in again.");
      return { "Authorization": "Bearer " + token, "Content-Type": "application/json", "apikey": "sb_publishable_azxnKz5UEbn3yuZjyqTZWQ_oYaOs92Z" };
    });
  }
  R.save = function () {
    var sb = client(); if (!sb) return Promise.reject(new Error("Sign in to save reminder settings."));
    var time = document.getElementById("rem-time"), zone = document.getElementById("rem-zone");
    var days = Array.prototype.slice.call(document.querySelectorAll("[data-rem-day]:checked")).map(function (x) { return Number(x.value); });
    if (!days.length) return Promise.reject(new Error("Choose at least one day."));
    var p = R.prefs || defaults();
    var row = { user_id: DX.cloud.user.id, enabled: !!p.enabled, local_time: time && time.value ? time.value : normalizeTime(p.local_time),
      timezone: zone ? zone.value.trim() : p.timezone, days_of_week: days, competition_reminders: !!document.getElementById("rem-competitions")?.checked, competition_email_enabled: !!document.getElementById("rem-competition-email")?.checked, email_enabled: !!document.getElementById("rem-email")?.checked, reminder_type: "daily_practice" };
    if (!row.local_time || !/^([01]\d|2[0-3]):[0-5]\d$/.test(row.local_time)) return Promise.reject(new Error("Choose a valid reminder time."));
    if (!row.timezone || row.timezone.length > 80) return Promise.reject(new Error("Enter a valid time zone."));
    try { new Intl.DateTimeFormat("en", { timeZone: row.timezone }).format(new Date()); } catch (e) { return Promise.reject(new Error("Use a valid IANA time zone, such as Africa/Lagos.")); }
    return sb.from("study_reminder_preferences").upsert(row, { onConflict: "user_id" }).then(function (res) {
      if (res.error) throw res.error;
      R.prefs = row; R.error = ""; return row;
    });
  };
  R.enable = function () {
    if (!("serviceWorker" in navigator) || !("PushManager" in window) || !("Notification" in window)) {
      return Promise.reject(new Error("Push reminders are not supported by this browser. Try a browser with Web Push and service-worker support."));
    }
    if (!window.isSecureContext) return Promise.reject(new Error("Push reminders require a secure HTTPS connection."));
    if (!client()) return Promise.reject(new Error("Sign in before enabling reminders."));
    if (Notification.permission === "denied") {
      return Promise.reject(new Error("Notifications are blocked for this browser. Open this site's permissions, change Notifications to Allow, then return and tap Enable again."));
    }
    R.busy = true;
    return Notification.requestPermission().then(function (permission) {
      if (permission !== "granted") throw new Error("Allow notifications for this site in your browser to enable study reminders.");
      return authHeaders();
    }).then(function (headers) {
      return fetch(FN, { method: "GET", headers: headers });
    }).then(function (res) {
      if (!res.ok) throw new Error("The reminder service is not deployed yet. Try again after setup is complete.");
      return res.json();
    }).then(function (data) {
      if (!data || !data.publicKey) throw new Error("The reminder service has no public push key configured yet.");
      return navigator.serviceWorker.register("./sw.js").then(function (reg) {
        return reg.pushManager.getSubscription().then(function (existing) {
          /* Keep a valid existing subscription. Unsubscribing first can destroy a working
             device registration if a replacement fails (for example in private browsing). */
          if (existing && existing.endpoint) return existing;
          return reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: b64url(data.publicKey) });
        });
      });
    }).then(function (sub) {
      if (!sub || typeof sub.toJSON !== "function" || !sub.endpoint) {
        throw new Error("This browser did not return a valid push subscription. Check Web Push support and this site's notification permission, then try again.");
      }
      var payload;
      try { payload = sub.toJSON(); } catch (e) {
        throw new Error("The browser created an invalid push subscription. Please try enabling reminders again.");
      }
      if (!payload || !payload.endpoint || !payload.keys || !payload.keys.p256dh || !payload.keys.auth) {
        throw new Error("The browser returned an incomplete push subscription. Remote reminders cannot be registered yet.");
      }
      return authHeaders().then(function (headers) {
        return fetch(FN, { method: "POST", headers: headers, body: JSON.stringify({ action: "subscribe", subscription: payload, userAgent: navigator.userAgent.slice(0, 500) }) });
      }).then(function (res) {
        if (!res.ok) throw new Error("Could not save this browser's push subscription.");
        return sub;
      });
    }).then(function () {
      R.subscription = true; R.busy = false; R.error = "";
      R.prefs = R.prefs || defaults(); R.prefs.enabled = true;
      return R.save().then(function () {
      repaint();
      });
    }).catch(function (e) { R.busy = false; var message = e && e.message ? e.message : "Could not enable reminders."; if (message === "Failed to fetch" || (e && e.name === "TypeError" && /fetch/i.test(message))) message = "Can’t reach the reminder service. Check the Supabase function deployment and logs."; R.error = message; if (DX.toast) DX.toast(message, "error"); repaint(); throw new Error(message); });
  };
  R.localTest = function () {
    if (!("serviceWorker" in navigator) || !("Notification" in window)) return Promise.reject(new Error("This browser does not support device notifications."));
    if (Notification.permission !== "granted") return Promise.reject(new Error("This browser does not currently have notification permission. Allow notifications for this site, then try the device test again."));
    R.busy = true; R.error = "";
    return navigator.serviceWorker.getRegistration("./").then(function (reg) {
      return reg || navigator.serviceWorker.register("./sw.js");
    }).then(function (reg) {
      return reg.showNotification("DxDrill device test", {
        body: "This notification was created directly on your phone, without the remote push service.",
        icon: "./icons/icon-192.png",
        badge: "./icons/icon-192.png",
        tag: "dxdrill-local-notification-test",
        data: { url: new URL("./#account", reg.scope).href }
      });
    }).then(function () {
      R.busy = false; R.error = ""; repaint();
      if (DX.toast) DX.toast("The browser created a local notification. Check whether it appears on your phone.");
    }).catch(function (e) {
      R.busy = false; R.error = "Device notification test failed: " + (e.message || "unknown error"); if (DX.toast) DX.toast(R.error, "error"); repaint(); throw e;
    });
  };
  R.test = function () {
    var sb = client();
    if (!sb) return Promise.reject(new Error("Sign in to test reminders."));
    if (!R.subscription) return Promise.reject(new Error("Enable reminders on this device first."));
    R.busy = true; R.error = "";
    return authHeaders().then(function (headers) {
      return fetch(FN, { method: "POST", headers: headers, body: JSON.stringify({ action: "test" }) });
    }).then(function (res) {
      return res.text().then(function (raw) {
        var data;
        try { data = raw ? JSON.parse(raw) : {}; } catch (_) { data = {}; }
        if (!res.ok) {
          var failure = new Error(data.error || ("Reminder service returned HTTP " + res.status + "."));
          failure.status = res.status;
          failure.code = res.status === 401 ? "AUTH-SESSION-001" : "REMINDER-TEST-001";
          throw failure;
        }
        if (!data || data.ok !== true || Number(data.delivered) < 1) {
          var rejected = new Error(data && data.error || "The server did not confirm that the push service accepted the test notification.");
          rejected.code = "REMINDER-TEST-001";
          throw rejected;
        }
        return data;
      });
    }).then(function (data) {
      R.busy = false; R.error = ""; repaint();
      var count = Number(data.delivered) || 1;
      if (DX.toast) DX.toast("The push service accepted the test notification for " + count + " device" + (count === 1 ? "" : "s") + ". Check your notifications; actual display depends on your browser and phone settings.");
      return data;
    }).catch(function (e) {
      R.busy = false;
      var failureCode = e.code || (/session has expired|sign in again/i.test(e.message || "") ? "AUTH-SESSION-001" : "REMINDER-TEST-001");
      var incident = DX.errors ? DX.errors.capture(failureCode, e, "Study reminder test push", false) : null;
      R.error = (e.message || "Could not send a test reminder.") + (incident ? " Reference: " + incident.code : "");
      if (DX.toast) DX.toast(R.error, "error"); repaint(); throw e;
    });
  };
  R.disable = function () {
    var sb = client(); if (!sb) return Promise.reject(new Error("Sign in to manage reminders."));
    R.busy = true;
    return navigator.serviceWorker.getRegistration("./").then(function (reg) {
      return reg && reg.pushManager ? reg.pushManager.getSubscription() : null;
    }).then(function (sub) {
      var remove = sub ? sub.endpoint : "";
      return (sub ? sub.unsubscribe() : Promise.resolve()).then(function () {
        if (!remove) return null;
        return sb.from("study_push_subscriptions").delete().eq("user_id", DX.cloud.user.id).eq("endpoint", remove);
      });
    }).then(function (res) {
      if (res && res.error) throw res.error;
      R.subscription = false; R.localPushSubscription = false; R.busy = false;
      /* Reminder preferences are account-wide. Keep the schedule enabled if another
         browser/device still has a subscription; only turn it off when none remain. */
      if (R.otherSubscriptions > 0) { repaint(); return null; }
      var off = R.prefs || defaults(); off.enabled = false; R.prefs = off;
      return sb.from("study_reminder_preferences").upsert({ user_id: DX.cloud.user.id, enabled: false, local_time: off.local_time, timezone: off.timezone, days_of_week: off.days_of_week, competition_reminders: !!off.competition_reminders, competition_email_enabled: !!off.competition_email_enabled, email_enabled: !!off.email_enabled, reminder_type: "daily_practice" }, { onConflict: "user_id" }).then(function (saved) {
        if (saved.error) throw saved.error;
        repaint();
      });
    }).catch(function (e) { R.busy = false; R.error = e.message || "Could not disable reminders."; if (DX.toast) DX.toast(R.error, "error"); repaint(); throw e; });
  };
  R.homeHtml = function () {
    var p = R.prefs || defaults(), enabled = !!(R.subscription && p.enabled);
    return '<article class="card reminder-home"><p class="eyebrow">Build a study habit</p><h2>' + (enabled ? "Your reminders are on" : "A little reminder can help") + '</h2><p>' + (enabled ? "DxDrill is set to remind you at " + DX.esc(normalizeTime(p.local_time)) + " on your selected days." : "Choose your preferred days and time, and let DxDrill nudge you to practise.") + '</p><a class="btn primary" href="#account" style="text-decoration:none">' + (enabled ? "Manage reminders" : "Set a reminder") + '</a></article>';
  };
  R.html = function () {
    if (R.loading && !R.loaded) return '<section class="section stack"><h2>Study reminders</h2>' + DX.loadingHtml("Loading reminder settings", "Checking your saved schedule and device subscription…", 3) + '</section>';
    var p = R.prefs || defaults(), days = [[1,"Mon"],[2,"Tue"],[3,"Wed"],[4,"Thu"],[5,"Fri"],[6,"Sat"],[7,"Sun"]];
    var checks = days.map(function (d) {
      return '<label class="rem-day"><input type="checkbox" data-rem-day value="' + d[0] + '"' + (p.days_of_week.indexOf(d[0]) >= 0 ? " checked" : "") + '> ' + d[1] + '</label>';
    }).join("");
    var supported = ("serviceWorker" in navigator) && ("PushManager" in window) && ("Notification" in window) && window.isSecureContext;
    var permissionBlocked = typeof Notification !== "undefined" && Notification.permission === "denied";
    var status = R.loading ? "Loading your settings…" : R.error ? R.error : !supported ? "Push reminders are not supported in this browser or context." :
      permissionBlocked ? "Notifications are blocked in this browser. Allow this site's Notifications permission before enabling reminders." :
      R.subscription && p.enabled ? "This browser is subscribed and reminders are enabled." :
      R.subscription ? "This browser is subscribed, but the schedule is currently off." :
      R.otherSubscriptions > 0 ? "Your account has " + R.otherSubscriptions + " other browser/device subscription(s), but this browser is not subscribed." :
      "Reminders are not enabled in this browser.";
    var displayTime = normalizeTime(p.local_time);
    return '<section class="section stack"><h2>Study reminders</h2><p class="hint">Choose when DxDrill should gently remind you to practise. Reminders are optional and can be switched off at any time.</p>' +
      '<p class="hint">' + DX.esc(status) + '</p>' +
      '<div class="field"><label class="label" for="rem-time">Reminder time</label><input id="rem-time" type="time" value="' + displayTime + '"></div>' +
      '<div class="field"><label class="label" for="rem-zone">Time zone (IANA)</label><input id="rem-zone" type="text" maxlength="80" value="' + DX.esc(p.timezone) + '" placeholder="Africa/Lagos"></div>' +
      '<div class="field"><span class="label">Days</span><div class="rem-days">' + checks + '</div></div>' +
      '<label class="rem-day" style="display:flex;gap:10px;align-items:flex-start"><input id="rem-competitions" type="checkbox"' + (p.competition_reminders ? " checked" : "") + '> <span><strong>Daily Challenge alerts</strong><br><span class="hint">Notify me 30 minutes before a challenge opens and, if I have not finished, 30 minutes before it closes.</span></span></label>' +
      '<label class="rem-day" style="display:flex;gap:10px;align-items:flex-start"><input id="rem-competition-email" type="checkbox"' + (p.competition_email_enabled ? " checked" : "") + '> <span><strong>Daily Challenge email alerts</strong><br><span class="hint">Email me before a challenge opens and before it closes if I have not finished.</span></span></label>' +
      '<label class="rem-day" style="display:flex;gap:10px;align-items:flex-start"><input id="rem-email" type="checkbox"' + (p.email_enabled ? " checked" : "") + '> <span><strong>Email study reminders</strong><br><span class="hint">Send one practice reminder to your verified account email at the same time and on the same days as your schedule. You can turn this off here at any time.</span></span></label>' +
      '<div class="row tight"><button class="btn small" data-act="remsave"' + (R.busy ? " disabled" : "") + '>Save schedule</button>' +
      (R.subscription ? '<button class="btn small ghost" data-act="remoff"' + (R.busy ? " disabled" : "") + '>Turn off reminders on this browser</button><button class="btn small" data-act="remtest"' + (R.busy ? " disabled" : "") + '>Send remote test notification</button>' : '<button class="btn small primary" data-act="remon"' + (R.busy ? " disabled" : "") + '>Enable notifications in this browser</button>') +
      '<button class="btn small" data-act="remlocaltest"' + (R.busy ? " disabled" : "") + '>Test notification on this browser</button></div>' +
      '<p class="hint">Your browser will ask permission only when you press Enable. On iPhone/iPad, add DxDrill to your Home Screen first. Push delivery also depends on your browser and device notification settings.</p></section>';
  };
})();