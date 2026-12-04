/* Accounts, class names and leaderboards through Supabase. If Supabase cannot be reached, the rest of DxDrill still works. */
(function () {
  var DX = window.DX, esc = DX.esc, app = null;
  var CFG = {
    url: "https://dkullruinrnwjmhlxlpl.supabase.co",
    key: "sb_publishable_azxnKz5UEbn3yuZjyqTZWQ_oYaOs92Z"   /* publishable key: safe to be public */
  };
  var C = { sb: null, user: null, profile: null, ok: false, msg: "", err: "", busy: false, mode: "in", adminTab: "library", board: { days: 7, cls: "", loaded: false, students: [], classes: [], error: "", mode: "points", academicLoaded: false, academic: [], academicError: "" } };
  DX.cloud = C;
  var INSTITUTIONS_UI_ENABLED = false; /* Controlled by platform admin setting from update-33.sql. */
  C.institutionAdmin = { loaded: false, loading: false, enabled: false, institutions: [], error: "" };
  C.institutionFeatureLoaded = false;
  C.app = null;
  C.tfStats = { loading: false, loaded: false, data: null, error: "" };
  C.tfSync = { error: "", lastError: "", syncing: false, lastSyncedAt: 0 };
  C.mcqSync = { error: "", lastError: "", syncing: false, lastSyncedAt: 0 };
  C.reviewMistakes = { loading: false, loaded: false, rows: [], error: "" };
  DX.remoteMissedIds = {};
  C.loadReviewMistakes = function (force) {
    var R = C.reviewMistakes;
    if (!C.ok || !C.user || R.loading || (R.loaded && !force)) return Promise.resolve(R.rows);
    R.loading = true; R.error = "";
    return C.sb.rpc("my_review_mistakes").then(function (res) {
      R.loading = false; R.loaded = true;
      if (res.error) { R.error = "Could not load synced mistakes. Check that supabase/update-22.sql has been run."; return R.rows; }
      R.rows = Array.isArray(res.data) ? res.data : [];
      var ids = {}, state = {};
      R.rows.forEach(function (x) {
        if (!x || !x.question_id) return;
        state[String(x.question_id)] = !x.last_attempt_correct;
        if (!x.last_attempt_correct) ids[String(x.question_id)] = true;
      });
      DX.remoteMissedIds = ids;
      DX.remoteReviewState = state;
      if (DX.practice && DX.practice.refreshProgress) DX.practice.refreshProgress();
      return R.rows;
    }).catch(function () {
      R.loading = false; R.loaded = true; R.error = "Could not reach the server.";
      if (DX.practice && DX.practice.refreshProgress) DX.practice.refreshProgress();
      return R.rows;
    });
  };

  C.syncStreak = function () {
    if (!C.ok || !C.user || !C.sb || C.streakSyncing) return Promise.resolve(false);
    var local = DX.store.get("dx.streak", null);
    if (!local || typeof local !== "object") local = { c: 0, last: "", best: 0, d: "", n: 0, days: [] };
    var days = Array.isArray(local.days) ? local.days.slice() : [];
    if (!days.length && local.last && Number(local.c) > 0) {
      for (var i = Math.max(0, Number(local.c) - 1); i >= 0; i--) {
        var dt = new Date(local.last + "T12:00:00Z"); dt.setUTCDate(dt.getUTCDate() - i);
        days.push(dt.toISOString().slice(0, 10));
      }
    }
    C.streakSyncing = true;
    return C.sb.rpc("sync_my_streak", { p_days: days, p_best: Number(local.best) || 0 }).then(function (r) {
      C.streakSyncing = false;
      if (r.error || !r.data) { C.streakSyncError = "Streak sync is temporarily unavailable."; return false; }
      var merged = Array.from(new Set(days.concat(Array.isArray(r.data.days) ? r.data.days : []))).sort();
      local.days = merged;
      local.best = Math.max(Number(local.best) || 0, Number(r.data.best) || 0);
      var latest = merged.length ? merged[merged.length - 1] : "";
      function shiftDay(day, n) { var d = new Date(day + "T12:00:00Z"); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); }
      var count = 0, cursor = latest;
      while (cursor && merged.indexOf(cursor) > -1) { count++; cursor = shiftDay(cursor, -1); }
      local.c = count; local.last = latest;
      DX.store.set("dx.streak", local);
      C.streakSyncError = "";
      if (DX.refreshHome && (location.hash || "#home") === "#home") DX.refreshHome();
      return true;
    }).catch(function () { C.streakSyncing = false; C.streakSyncError = "Streak sync is temporarily unavailable."; return false; });
  };

  function classLabel(id) {
    var c = DX.curriculum.classes.filter(function (x) { return x.id === id; })[0];
    return c ? c.label + (c.name ? " · " + c.name : "") : "";
  }
  function repaint() {
    var h = (location.hash || "").slice(1);
    if (h === "account" || h === "board" || h === "library") {
      var r = h === "account" ? DX.account : h === "board" ? DX.board : DX.libraryCatalogue;
      var target = C.app || app || document.getElementById("app");
      if (!target || !r || typeof r.render !== "function") return;
      r.render(target);
    }
  }
  /* The online part can be switched off (free projects pause when idle) or unreachable. Postgres/auth errors carry a code; a dead server does not. */
  var DOWN = "DxDrill’s online part is not answering. It may be waking up, so try again in a minute. Practice and Hall mode still work, and your scores are kept on this device until it is back.";
  C.isDown = function (e) {
    if (!e) return false;
    var m = String(e.message || e);
    if (/sending (recovery|confirmation|magic|email)|error sending/i.test(m)) return false;   /* the server answered, it just could not send the email */
    return e.name === "AuthRetryableFetchError" || e.status === 0 || e.status === 502 || e.status === 503 || e.status === 504 || e.status === 540 || (!e.code && !e.status && /failed to fetch|fetch failed|network|timeout|load failed|connection/i.test(m));
  };
  function niceError(e) {
    if (C.isDown(e)) return DOWN;
    var m = (e && e.message) || "Something went wrong.";
    if (/sending (recovery|confirmation|magic|email)|error sending/i.test(m)) return "The email could not be sent. The admin needs to finish the email setup in Supabase (custom SMTP).";
    if (/not authorized/i.test(m) && /email/i.test(m)) return "Emails can only go to the Supabase team until custom email (SMTP) is set up. The admin needs to finish that setup.";
    if (/Invalid login/i.test(m)) return "That email and password do not match.";
    if (/already registered|already been registered/i.test(m)) return "That email already has an account. Use Sign in.";
    if (/Password should/i.test(m)) return "Use a password of at least 6 characters.";
    if (/sync_question_ids|schema cache/i.test(m)) return "The database needs the latest update. Run supabase/update-1.sql in Supabase, then try again.";
    if (/not allowed/i.test(m)) return "Only the admin can do that.";
    if (/rate limit/i.test(m)) return "Too many attempts. Wait a few minutes and try again.";
    if (/fetch|network/i.test(m)) return "Could not reach the server. Check your connection.";
    return m;
  }

  function loadProfile() {
    if (!C.user) { C.profile = null; return Promise.resolve(); }
    return C.sb.from("profiles").select("display_name,class_id,is_admin").eq("id", C.user.id).maybeSingle().then(function (r) {
      C.down = C.isDown(r.error);
      C.profile = r.data || null;
    });
  }
  function learningTopicMap() {
    var map = {};
    (DX.questions || []).forEach(function (q) {
      if (!q || !q.id || !q.topic) return;
      if (!map[q.topic]) map[q.topic] = [];
      map[q.topic].push(String(q.id));
    });
    return map;
  }
  C.loadLearningProgress = function (force) { loadMyTFStats(!!force); loadMyAnalytics(!!force); };
  function learningProgressFailure(error) {
    var code = String(error && error.code || ""), message = String(error && error.message || error || "");
    if (/PGRST202|42883|my_learning_progress|schema cache|function .* does not exist/i.test(code + " " + message)) {
      return { code: "DB-RPC-001", message: "The learning-progress database function is missing or outdated. Check that supabase/update-21.sql has been applied." };
    }
    if (code === "42501" || /permission denied|not authorized|row.level security/i.test(message)) {
      return { code: "DB-PERMISSION-001", message: "The database denied access to your learning progress. Your records have not been changed; please try again later." };
    }
    if ((error && (error.status === 401 || error.status === 403)) || /jwt|token.*expired|invalid.*token/i.test(message)) {
      return { code: "AUTH-SESSION-001", message: "Your sign-in session may have expired. Sign out and sign in again, then retry." };
    }
    if (C.isDown(error) || /failed to fetch|fetch failed|network|timeout|load failed|connection/i.test(message)) {
      return { code: "NET-REQUEST-001", message: "DxDrill could not contact the server. Check your connection and retry. Your local learning data has not been deleted." };
    }
    return { code: "LEARN-PROGRESS-001", message: "DxDrill could not retrieve your synced learning progress. Please retry. Your local learning data has not been deleted." };
  }
  function showLearningProgressFailure(S, error, stage) {
    var failure = learningProgressFailure(error);
    var raw = String(error && error.message || error || "Unknown server error");
    raw = raw.replace(/https?:\/\/\S+/g, "[url]").replace(/(token|password|authorization)\s*[:=]\s*\S+/ig, "$1=[redacted]").slice(0, 220);
    S.technical = [String(error && error.code || ""), raw].filter(Boolean).join(" · ").slice(0, 240);
    S.error = failure.message;
    var incident = DX.errors ? DX.errors.capture(failure.code, error, "Learning progress: " + stage, false) : null;
    S.errorCode = incident ? incident.code : failure.code;
  }
  function refreshLearningProgressPanels() {
    function recordPanelError(error, panel) {
      try {
        if (DX.errors && DX.errors.capture) DX.errors.capture("UI-PANEL-001", error, "Learning progress triggered UI refresh: " + panel, false);
      } catch (_) {}
    }
    try { repaint(); } catch (e) { recordPanelError(e, "account repaint"); }
    try { if (DX.practice && DX.practice.refreshProgress) DX.practice.refreshProgress(); } catch (e) { recordPanelError(e, "practice progress"); }
    try { if (DX.refreshStreakPanel) DX.refreshStreakPanel(); } catch (e) { recordPanelError(e, "streak panel"); }
  }
  function loadMyTFStats(force) {
    var S = C.tfStats;
    if (!C.ok || !C.user || S.loading || (S.loaded && !force)) return;
    /* The account page can open while question files are still loading. Wait for
       the complete bank so the topic map includes every question before querying. */
    if (DX.loadingQuestions || !DX.questionsReady) {
      if (!S.waitingForBank) {
        S.waitingForBank = true;
        var previousOnMore = DX.onMore;
        DX.onMore = function () {
          if (previousOnMore) previousOnMore();
          if (S.waitingForBank) {
            S.waitingForBank = false;
            loadMyTFStats();
            loadMyAnalytics();
          }
        };
      }
      return;
    }
    S.loading = true; S.error = ""; S.errorCode = ""; S.technical = "";
    C.sb.rpc("my_learning_progress", { p_map: learningTopicMap() }).then(function (r) {
      S.loading = false; S.loaded = true;
      if (r.error) showLearningProgressFailure(S, r.error, "my_learning_progress RPC");
      else { S.data = r.data || null; S.error = ""; S.errorCode = ""; }
      refreshLearningProgressPanels();
    }).catch(function (error) {
      S.loading = false; S.loaded = true;
      showLearningProgressFailure(S, error, "my_learning_progress network/request");
      refreshLearningProgressPanels();
    });
  }
  C.analytics = { loading: false, loaded: false, data: null, error: "" };
  function loadMyAnalytics(force) {
    var A = C.analytics;
    if (!C.ok || !C.user || A.loading || (A.loaded && !force)) return;
    if (DX.loadingQuestions || !DX.questionsReady) return;
    A.loading = true; A.error = "";
    C.sb.rpc("my_learning_analytics", { p_map: learningTopicMap() }).then(function (r) {
      A.loading = false; A.loaded = true;
      if (r.error) A.error = "Could not load learning analytics. Run supabase/update-23.sql in Supabase.";
      else A.data = r.data || null;
      repaint();
    }).catch(function () { A.loading = false; A.loaded = true; A.error = "Could not reach the server for learning analytics."; repaint(); });
  }
  function analyticsHtml() {
    var A = C.analytics, d = A.data || {}, days = d.daily || [], topics = d.topics || [];
    if (!A.loaded || A.loading) return '<h3>Learning trends</h3>' + DX.loadingHtml("Loading learning trends", "Summarising your recent study activity…", 2);
    if (A.error) return '<h3>Learning trends</h3><p class="hint">' + esc(A.error) + '</p>';
    var max = days.reduce(function (m, x) { return Math.max(m, Number(x.responses || 0)); }, 0) || 1;
    var bars = days.map(function (x) {
      var n = Number(x.responses || 0), w = Math.round(n / max * 100);
      return '<div class="rep-item" style="display:grid;grid-template-columns:76px 1fr 34px;gap:8px;align-items:center"><span class="hint">' +
        esc(new Date(x.day + "T12:00:00").toLocaleDateString(undefined, { day: "numeric", month: "short" })) +
        '</span><span style="height:9px;background:var(--line);border-radius:8px;overflow:hidden"><span style="display:block;height:9px;width:' + w + '%;background:var(--accent);border-radius:8px"></span></span><b style="text-align:right">' + n + '</b></div>';
    }).join("");
    var active = topics.filter(function (t) { return Number(t.current_responses || 0) >= 3 && t.current_accuracy != null && t.previous_accuracy != null; });
    active.sort(function (a, b) { return (Number(b.current_accuracy) - Number(b.previous_accuracy)) - (Number(a.current_accuracy) - Number(a.previous_accuracy)); });
    function trendRow(t) {
      var delta = Number(t.current_accuracy) - Number(t.previous_accuracy);
      var label = delta >= 5 ? "Improving" : delta <= -5 ? "Needs attention" : "About steady";
      var sign = delta > 0 ? "+" : "";
      var name = DX.topicById[t.topic] ? DX.topicById[t.topic].name : t.topic;
      return '<div class="rep-item"><b>' + esc(name) + '</b><p class="hint">' + label + ' · ' + t.previous_accuracy + '% to ' + t.current_accuracy + '% (' + sign + delta + ' points) · ' + t.current_responses + ' recent responses</p></div>';
    }
    var improved = active.filter(function (t) { return Number(t.current_accuracy) - Number(t.previous_accuracy) >= 5; });
    var declined = active.filter(function (t) { return Number(t.current_accuracy) - Number(t.previous_accuracy) <= -5; });
    return '<h3>Learning trends</h3><p class="hint">Last 14 days · ' + (d.responses_14d || 0) + ' responses · ' + (d.responses_7d || 0) + ' in the last 7 days · active on ' + (d.active_days_14d || 0) + ' of 14 days</p>' +
      (days.length ? '<h4>Daily practice</h4>' + bars : '<p class="muted">No recent activity yet.</p>') +
      '<h4>Topic changes</h4>' +
      (active.length ? active.slice(0, 8).map(trendRow).join("") : '<p class="muted">Topic trends will appear after you have enough activity in both the current and previous 14-day periods.</p>') +
      '<p class="hint">Improving topics: ' + improved.length + ' · Topics needing attention: ' + declined.length + '. Trends compare accuracy across two 14-day periods and are shown only when each period has recorded responses.</p>';
  }
  function progressHtml() {
    var S = C.tfStats, d = S.data || {}, topics = d.topics || [], recent = d.recent || [];
    var pendingMCQ = queue() || [];
    var mcqSyncNote = (pendingMCQ.length || C.mcqSync.error) ? '<div class="note '+(C.mcqSync.error ? 'bad' : '')+'" role="status"><b>' + pendingMCQ.length + ' MCQ attempts waiting to sync</b><p class="hint">These attempts are retained on this device and have not yet been confirmed as synced to your account.</p>' + (C.mcqSync.error ? '<p class="hint">Sync issue: ' + esc(C.mcqSync.error) + '</p>' : '') + '<button class="btn small" data-act="mcq-sync-retry"' + (C.mcqSync.syncing ? ' disabled' : '') + '>' + (C.mcqSync.syncing ? 'Syncing…' : 'Retry MCQ sync') + '</button></div>' : '';
    var pendingTF = tfQueue(), pendingStatements = pendingTF.reduce(function (n, x) { return n + (Number(x.answered_count) || 0); }, 0);
    var tfSyncNote = (pendingTF.length || C.tfSync.error) ? '<div class="note '+(C.tfSync.error ? 'bad' : '')+'" role="status"><b>' + pendingStatements + ' T/F statements waiting to sync</b><p class="hint">These attempts are retained on this device and have not yet been confirmed as synced to your account.</p>' + (C.tfSync.error ? '<p class="hint">Sync issue: ' + esc(C.tfSync.error) + '</p>' + (C.tfSync.lastError ? '<p class="hint"><b>Technical detail:</b> ' + esc(C.tfSync.lastError) + '</p>' : '') : '') + '<button class="btn small" data-act="tf-sync-retry"' + (C.tfSync.syncing ? ' disabled' : '') + '>' + (C.tfSync.syncing ? 'Syncing…' : 'Retry T/F sync') + '</button></div>' : '';
    if (!S.loaded || S.loading) return '<section class="section stack"><h2>Your learning progress</h2>' + mcqSyncNote + tfSyncNote + DX.loadingHtml("Loading your learning progress", "Combining your synced MCQ and True/False activity…", 3) + '</section>';
    if (S.error) return '<section class="section stack"><h2>Your learning progress</h2>' + mcqSyncNote + tfSyncNote + '<p class="hint">' + esc(S.error) + '</p>' +
      (S.errorCode ? '<p class="hint">Reference: <b>' + esc(S.errorCode) + '</b></p>' : '') +
      (C.profile && C.profile.is_admin && S.technical ? '<p class="hint"><b>Admin diagnostic:</b> ' + esc(S.technical) + '</p>' : '') +
      '<button class="btn small" data-act="progress-retry"' + (S.loading ? ' disabled' : '') + '>Retry learning progress</button></section>';
    var pct = function (v) { return v == null ? "—" : Number(v) + "%"; };
    var topicActivity = function (t) { return Number(t.mcq_attempts || 0) + Number(t.tf_statements || 0); };
    function topicAccuracy(t) {
      var n = topicActivity(t), correct = Number(t.mcq_correct || 0) + Number(t.tf_correct || 0);
      return n ? Math.round(correct * 100 / n) : null;
    }
    var evidenced = topics.filter(function (t) { return topicActivity(t) >= 5; });
    var strongest = evidenced.slice().sort(function (a, b) { return topicAccuracy(b) - topicAccuracy(a) || topicActivity(b) - topicActivity(a); });
    var weak = evidenced.filter(function (t) { return topicAccuracy(t) < 70; })
      .sort(function (a, b) { return topicAccuracy(a) - topicAccuracy(b) || topicActivity(b) - topicActivity(a); });
    var sortedTopics = topics.slice().sort(function (a, b) { return topicActivity(b) - topicActivity(a); });
    function topicRow(t) {
      var name = DX.topicById[t.topic] ? DX.topicById[t.topic].name : t.topic;
      var drill = topicActivity(t) ? '<button type="button" class="btn ghost small" data-act="progress-drill" data-topic="' + esc(t.topic) + '">Practise this topic</button>' : "";
      return '<div class="rep-item"><b>' + esc(name) + '</b><p class="hint">MCQ: ' + (t.mcq_attempts || 0) + ' attempts · ' + (t.mcq_correct || 0) + ' correct · ' + pct(t.mcq_accuracy) +
        ' &nbsp;|&nbsp; T/F: ' + (t.tf_stems || 0) + ' stems · ' + (t.tf_statements || 0) + ' statements · ' + pct(t.tf_accuracy) + '</p>' + drill + '</div>';
    }
    function topicBar(t, rank) {
      var score = topicAccuracy(t), name = DX.topicById[t.topic] ? DX.topicById[t.topic].name : t.topic;
      return '<div class="la-topic"><div class="la-topic-head"><button type="button" class="linkbtn la-topic-link" data-act="progress-drill" data-topic="' + esc(t.topic) + '">' + esc(name) + '</button><strong>' + score + '%</strong></div>' +
        '<div class="la-track"><i style="width:' + score + '%"></i></div><p class="hint">' + topicActivity(t) + ' responses · ' + (t.mcq_attempts || 0) + ' MCQ / ' + (t.tf_statements || 0) + ' T/F</p></div>';
    }
    function recentRow(x) {
      var name = DX.topicById[x.topic] ? DX.topicById[x.topic].name : x.topic;
      var date = x.created_at ? new Date(x.created_at).toLocaleString() : "";
      return '<div class="rep-item"><b>' + (x.kind === "mcq" ? "MCQ" : "True/False") + '</b> · ' + esc(name || "Topic") +
        '<p class="hint">' + (x.kind === "mcq" ? esc(x.item_id) : "Stem " + esc(x.item_id)) + ' · ' + (x.correct || 0) + '/' + (x.answered || 0) + ' correct · ' + esc(date) + '</p></div>';
    }
    var topicPreview = sortedTopics.slice(0, 5).map(topicRow).join("");
    var topicMore = sortedTopics.slice(5).map(topicRow).join("");
    var strongHtml = strongest.length ? strongest.slice(0, 5).map(function (t, i) { return topicBar(t, i + 1); }).join("") : '<p class="muted">Strongest topics appear after at least 5 responses in a topic.</p>';
    var weakHtml = weak.length ? weak.slice(0, 5).map(function (t, i) { return topicBar(t, i + 1); }).join("") :
      '<p class="muted">No topic is currently below 70% with at least 5 combined responses. Keep practising to build reliable comparisons.</p>';
    var recentPreview = recent.slice(0, 3).map(recentRow).join("");
    var recentMore = recent.slice(3).map(recentRow).join("");
    var focusTopic = weak.length ? weak[0] : null;
    var focusName = focusTopic ? (DX.topicById[focusTopic.topic] ? DX.topicById[focusTopic.topic].name : focusTopic.topic) : "";
    var focusHtml = focusTopic ? '<div class="progress-focus"><div><p class="eyebrow">Suggested next step</p><p>Your weakest topic right now is <b>' + esc(focusName) + '</b> at ' + topicAccuracy(focusTopic) + '%.</p></div><button type="button" class="btn primary" data-act="progress-drill" data-topic="' + esc(focusTopic.topic) + '">Practise ' + esc(focusName) + '</button></div>' :
      (evidenced.length ? '<p class="hint">Every topic you have attempted is at or above 70% accuracy. Well done.</p>' : '');
    return '<section class="section stack"><h2>Your learning progress</h2><p class="hint">Synced to your account. MCQ attempts include repeat practice; leaderboard points still count each distinct correctly answered question only.</p>' + mcqSyncNote + tfSyncNote +
      '<h3>Overall</h3><div class="statrow"><div class="stat"><b>' + (d.overall_attempts || 0) + '</b><span>responses</span></div>' +
      '<div class="stat"><b>' + (d.overall_correct || 0) + '</b><span>correct</span></div><div class="stat"><b>' + pct(d.overall_accuracy) + '</b><span>accuracy</span></div>' +
      '<div class="stat"><b>' + (d.mcq_questions || 0) + '</b><span>distinct MCQs</span></div></div>' +
      '<div class="statrow"><div class="stat"><b>' + pct(d.mcq_accuracy) + '</b><span>MCQ accuracy</span></div><div class="stat"><b>' + (d.mcq_attempts || 0) + '</b><span>MCQ responses</span></div>' +
      '<div class="stat"><b>' + pct(d.tf_accuracy) + '</b><span>T/F accuracy</span></div><div class="stat"><b>' + (d.tf_statements || 0) + '</b><span>T/F statements</span></div></div>' +
      '<h3>True/False stems</h3><p class="hint">' + (d.tf_stems_attempted || 0) + ' stems attempted · ' + (d.tf_stems_completed || 0) + ' fully completed</p>' +
      focusHtml +
      '<h3>Strongest topics</h3><p class="hint">Ranked by combined MCQ and True/False accuracy, using topics with at least 5 responses.</p>' + strongHtml +
      '<h3>Topics needing attention</h3><p class="hint">Topics below 70% accuracy after at least 5 combined responses.</p>' + weakHtml +
      '<h3>Topic activity</h3>' + (topics.length ? topicPreview + (topicMore ? '<details class="rep-more"><summary>Show all ' + topics.length + ' topics</summary>' + topicMore + '</details>' : '') : '<p class="muted">No synced topic activity yet. Complete a signed-in practice session to begin.</p>') +
      '<h3>Recent practice</h3>' + (recent.length ? recentPreview + (recentMore ? '<details class="rep-more"><summary>Show all ' + recent.length + ' recent entries</summary>' + recentMore + '</details>' : '') : '<p class="muted">No recent synced activity.</p>') +
      '<details class="rep-more progress-trends"><summary><b>Detailed trends</b><span class="hint"> Daily practice and 14-day topic movements</span></summary><div class="progress-trends-body">' + analyticsHtml() + '</div></details>' + '</section>';
  }
  function loadClasses() {
    return C.sb.from("classes").select("id,name,level").then(function (r) {
      if (r.error || !r.data) return;
      r.data.forEach(function (row) {
        DX.curriculum.classes.forEach(function (k) { if (k.id === row.id) { k.name = row.name || ""; if (row.level) k.level = row.level; } });
      });
    });
  }


  /* A phone whose date or time is wrong makes sign-in fail straight away. Ask the server what time it is and warn if the phone is far off. */
  function checkClock() {
    try {
      var t0 = Date.now();
      C.sb.rpc("server_time").then(function (r) {
        if (!r || r.error || !r.data) return;
        var t1 = Date.now(), server = new Date(r.data).getTime(), diff = server - (t0 + t1) / 2;
        if (isNaN(diff) || Math.abs(diff) < 5 * 60 * 1000) return;
        var mins = Math.round(Math.abs(diff) / 60000), txt = mins >= 2880 ? Math.round(mins / 1440) + " days" : mins >= 120 ? Math.round(mins / 60) + " hours" : mins + " minutes";
        var d = document.createElement("div"); d.setAttribute("role", "alert"); d.id = "clockwarn";
        d.style.cssText = "position:relative;z-index:50;background:#fff3cd;color:#4a3800;border-bottom:2px solid #e0a800;padding:10px 16px;font-size:15px;line-height:1.4";
        d.innerHTML = "<b>Your device’s date or time looks wrong</b> (about " + txt + " " + (diff > 0 ? "behind" : "ahead") + "). DxDrill may sign you out straight away. Turn on automatic date and time in your phone or computer settings, then reload this page. " +
          '<button type="button" style="margin-left:6px;border:1.5px solid #4a3800;background:transparent;color:inherit;border-radius:8px;padding:2px 10px;font:inherit">Dismiss</button>';
        d.querySelector("button").onclick = function () { d.remove(); };
        document.body.insertBefore(d, document.body.firstChild);
      }).catch(function () { });
    } catch (e) { }
  }

  C.init = function () {
    if (!window.supabase || !window.supabase.createClient) { C.msg = "offline"; return Promise.resolve(); }
    try {
      C.sb = window.supabase.createClient(CFG.url, CFG.key);
    } catch (e) { return Promise.resolve(); }
    C.ok = true;
    if (DX.errors) setTimeout(DX.errors.sync, 0);
    window.addEventListener("online", function () { if (C.user && C.syncStreak) C.syncStreak(); if (DX.errors) DX.errors.sync(); });
    checkClock();
    if (DX.features) DX.features.load();
    C.sb.auth.onAuthStateChange(function (ev, session) {
      var priorUserId = C.user && C.user.id;
      C.user = session ? session.user : null;
      if (!C.user || priorUserId !== C.user.id) { C.tfStats = { loading: false, loaded: false, data: null, error: "" }; C.analytics = { loading: false, loaded: false, data: null, error: "" }; C.cardReviews = { loading: false, loaded: false, error: "" }; }
      F = {};
      if (ev === "PASSWORD_RECOVERY") { C.mode = "reset"; C.err = ""; C.msg = ""; if ((location.hash || "") !== "#account") location.hash = "#account"; }
      loadProfile().then(function () { flush(); if (C.user && C.syncStreak) C.syncStreak(); if (C.user && C.loadCardReviews) C.loadCardReviews(true); repaint(); if (C.user && C.loadReviewMistakes) C.loadReviewMistakes(true); });
    });
    /* The page can show as soon as we know who is signed in (read from the device). The profile and class names load behind it. */
    var got = C.sb.auth.getSession().then(function (r) {
      C.user = r.data && r.data.session ? r.data.session.user : null;
    });
    C.loading = got.then(function () { return Promise.all([loadProfile(), loadClasses()]); }).then(function () { return flush(); }).then(function () { if (C.user) { C.syncStreak(); if (C.loadCardReviews) C.loadCardReviews(true); } }).catch(function () { C.down = true; /* offline is fine */ }).then(function () { repaint(); if (C.user && C.loadReviewMistakes) C.loadReviewMistakes(true); });
    return got.catch(function () { C.down = true; });
  };

  /* Scores: attempts are persisted on-device before upload and carry stable IDs for safe retries. */
  function newMcqAttemptId() {
    return "mcq-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 14);
  }
  function queue() {
    var stored = DX.store.get("dx.pending", []);
    if (!Array.isArray(stored)) {
      C.mcqSync.error = "The saved MCQ sync queue could not be read. Your local practice history may still be available; do not clear this device's site data.";
      return null;
    }
    var changed = false, invalid = false;
    var q = stored.map(function (x) {
      if (!x || !x.id) { invalid = true; return x; }
      if (!x.attempt_id) { x = { id: String(x.id), ok: !!x.ok, attempt_id: newMcqAttemptId() }; changed = true; }
      return { id: String(x.id), ok: !!x.ok, attempt_id: String(x.attempt_id) };
    });
    if (invalid) {
      C.mcqSync.error = "One or more saved MCQ attempts are malformed. They have been retained on this device and need review.";
      return null;
    }
    if (changed && !DX.store.set("dx.pending", q)) {
      C.mcqSync.error = "DxDrill could not save retry IDs for older MCQ attempts. Free some device storage and retry; no queued attempt has been sent.";
      return null;
    }
    return q;
  }
  function tfQueue() { var q = DX.store.get("dx.tf.pending", []); return Array.isArray(q) ? q : []; }
  var tfFlushing = false, tfRetryBlocked = false;
  function flushTF() {
    if (!C.ok || !C.user || tfFlushing || tfRetryBlocked) return Promise.resolve(false);
    var q = tfQueue();
    if (!q.length) { C.tfSync.syncing = false; C.tfSync.error = ""; return Promise.resolve(true); }
    var batch = q.slice(0, 100), sent = Object.create(null);
    batch.forEach(function (x) { sent[x.attempt_id + "|" + x.stem_id] = 1; });
    tfFlushing = true; C.tfSync.syncing = true;
    return C.sb.rpc("record_tf_attempts", { p_rows: batch.map(function (x) {
      return { attempt_id: x.attempt_id, stem_id: x.stem_id, topic_id: x.topic_id,
        answered_count: x.answered_count, correct_count: x.correct_count, total_count: x.total_count };
    }) }).then(function (r) {
      tfFlushing = false;
      if (r.error) {
        var msg = String(r.error.message || "Unknown database error").replace(/https?:\/\/\S+/g, "[url]").slice(0, 220);
        C.tfSync.error = /daily limit/i.test(msg) ? "The daily T/F sync limit has been reached. Your attempts are still saved on this device; try again later." : "The server rejected the T/F sync. Your attempts are still saved on this device.";
        C.tfSync.lastError = [r.error.code || "", msg].filter(Boolean).join(" · ");
        if (/daily limit/i.test(msg)) tfRetryBlocked = true;
        C.tfSync.syncing = false; repaint();
        return false;
      }
      var remainingTF = tfQueue().filter(function (x) { return !sent[x.attempt_id + "|" + x.stem_id]; });
      if (!DX.store.set("dx.tf.pending", remainingTF)) {
        C.tfSync.error = "The server accepted these T/F attempts, but this device could not clear its local queue. Retry is safe because the server deduplicates attempt IDs.";
        C.tfSync.lastError = "";
        C.tfSync.syncing = false; repaint();
        return false;
      }
      tfRetryBlocked = false; C.tfSync.error = ""; C.tfSync.lastError = "";
      if (tfQueue().length) return flushTF();
      C.tfSync.syncing = false; C.tfSync.lastSyncedAt = Date.now();
      if (C.tfStats && C.tfStats.loaded) loadMyTFStats(true); else repaint();
      return true;
    }).catch(function (error) {
      tfFlushing = false; C.tfSync.syncing = false;
      var msg = String(error && error.message || error || "Network request failed").replace(/https?:\/\/\S+/g, "[url]").slice(0, 220);
      C.tfSync.error = "Could not reach the server to sync T/F attempts. They are still saved on this device.";
      C.tfSync.lastError = [error && error.code || "", msg].filter(Boolean).join(" · ");
      repaint(); return false;
    });
  }
  var mcqFlushing = false, mcqRetryBlocked = false;
  function flush() {
    if (!C.ok || !C.user || mcqFlushing || mcqRetryBlocked) return Promise.resolve(false);
    var q = queue();
    if (!q) { repaint(); return Promise.resolve(false); }
    if (!q.length) return flushTF();
    var batch = q.slice(0, 200), sent = Object.create(null);
    batch.forEach(function (x) { sent[x.attempt_id] = true; });
    mcqFlushing = true; C.mcqSync.syncing = true;
    return C.sb.rpc("record_mcq_attempts", { p_rows: batch.map(function (x) {
      return { attempt_id: x.attempt_id, question_id: x.id, correct: x.ok };
    }) }).then(function (r) {
      mcqFlushing = false; C.mcqSync.syncing = false;
      if (r.error) {
        var msg = String(r.error.message || "Unknown database error").replace(/https?:\/\/\S+/g, "[url]").slice(0, 220);
        C.mcqSync.error = /daily limit/i.test(msg) ? "The daily MCQ sync limit has been reached. Your attempts are still saved on this device; try again later." :
          /record_mcq_attempts|schema cache|does not exist/i.test(msg) ? "MCQ sync needs the latest database update (update 42). Your attempts remain saved on this device." :
          "The server rejected the MCQ sync. Your attempts are still saved on this device.";
        C.mcqSync.lastError = [r.error.code || "", msg].filter(Boolean).join(" · ");
        if (/daily limit/i.test(msg)) mcqRetryBlocked = true;
        repaint();
        return flushTF();
      }
      var current = queue();
      if (!current) {
        C.mcqSync.error = "The server accepted the MCQ attempts, but this device could not read the remaining queue. Retry is safe because the server deduplicates attempt IDs.";
        repaint(); return flushTF();
      }
      var remaining = current.filter(function (x) { return !sent[x.attempt_id]; });
      if (!DX.store.set("dx.pending", remaining)) {
        C.mcqSync.error = "The server accepted the MCQ attempts, but this device could not clear its local queue. Retry is safe; the server deduplicates attempt IDs.";
        repaint(); return flushTF();
      }
      mcqRetryBlocked = false; C.mcqSync.error = ""; C.mcqSync.lastError = "";
      if (remaining.length) return flush();
      C.mcqSync.lastSyncedAt = Date.now();
      repaint();
      return flushTF();
    }).catch(function (error) {
      mcqFlushing = false; C.mcqSync.syncing = false;
      var msg = String(error && error.message || error || "Network request failed").replace(/https?:\/\/\S+/g, "[url]").slice(0, 220);
      C.mcqSync.error = "Could not reach the server to sync MCQ attempts. They are still saved on this device.";
      C.mcqSync.lastError = [error && error.code || "", msg].filter(Boolean).join(" · ");
      repaint(); return flushTF();
    });
  }
  C.submit = function (items) {
    if (!Array.isArray(items) || !items.length) return false;
    var existing = queue();
    if (!existing) { repaint(); return false; }
    var q = existing.concat(items.map(function (x) {
      return { id: String(x.id), ok: !!x.ok, attempt_id: newMcqAttemptId() };
    }));
    if (!DX.store.set("dx.pending", q)) {
      C.mcqSync.error = "DxDrill could not save these MCQ sync attempts on this device. Check available storage before closing the page.";
      repaint(); return false;
    }
    C.mcqSync.error = "";
    flush();
    return true;
  };
  C.retryMCQSync = function () {
    mcqRetryBlocked = false; C.mcqSync.error = ""; C.mcqSync.lastError = "";
    return flush();
  };
  /* Spaced-repetition reviews sync across signed-in devices. The device copy remains usable offline. */
  C.cardReviews = { loading: false, loaded: false, error: "" };
  C.loadCardReviews = function (force) {
    var R = C.cardReviews;
    if (!C.ok || !C.user || R.loading || (R.loaded && !force)) return Promise.resolve(false);
    R.loading = true; R.error = "";
    return C.sb.from("card_reviews").select("card_id,card_kind,topic_id,box_no,due_date,updated_at")
      .eq("user_id", C.user.id).then(function (res) {
        R.loading = false; R.loaded = true;
        if (res.error) { R.error = "Could not sync flashcard reviews. Run supabase/update-28.sql."; return false; }
        var local = DX.store.get("dx.cards", {}), push = [];
        (res.data || []).forEach(function (row) {
          if (!row || !row.card_id) return;
          var remoteTime = Date.parse(row.updated_at || "") || 0, current = local[row.card_id];
          if (!current || remoteTime > (Number(current.u) || 0)) {
            var parts = String(row.due_date || "").split("-").map(Number);
            var due = parts.length === 3 ? Math.floor(Date.UTC(parts[0], parts[1]-1, parts[2]) / 86400000) : todayCardDay();
            local[row.card_id] = { b: Number(row.box_no) || 0, d: due, kind: row.card_kind, topic: row.topic_id, u: remoteTime };
          } else if ((Number(current.u) || 0) > remoteTime) push.push(cardReviewRow(row.card_id, current));
        });
        DX.store.set("dx.cards", local);
        if (push.length) C.sb.from("card_reviews").upsert(push, { onConflict: "user_id,card_id" });
        if (DX.cards && DX.cards.refreshProgress) DX.cards.refreshProgress();
        return true;
      }).catch(function () { R.loading = false; R.loaded = true; R.error = "Could not reach the server."; return false; });
  };
  function todayCardDay() { return Math.floor((Date.now() - new Date().getTimezoneOffset() * 60000) / 86400000); }
  function cardReviewRow(id, s) {
    var day = Number(s.d) || todayCardDay(), date = new Date(day * 86400000).toISOString().slice(0, 10);
    return { card_id: String(id), card_kind: s.kind === "term" ? "term" : "question", topic_id: String(s.topic || ""), box_no: Math.max(0, Math.min(6, Number(s.b) || 0)), due_date: date, updated_at: new Date(Number(s.u) || Date.now()).toISOString() };
  }
  C.saveCardReview = function (id, state) {
    if (!C.ok || !C.user || !state) return Promise.resolve(false);
    return C.sb.from("card_reviews").upsert([cardReviewRow(id, state)], { onConflict: "user_id,card_id" })
      .then(function (r) { if (r.error) { C.cardReviews.error = "Flashcard progress is saved on this device and will sync when available."; return false; } C.cardReviews.error = ""; return true; })
      .catch(function () { C.cardReviews.error = "Flashcard progress is saved on this device and will sync when available."; return false; });
  };
  C.submitTF = function (attempt) {
    if (!attempt || !attempt.answered_count || !attempt.stem_id) return Promise.resolve(false);
    var item = {
      attempt_id: String(attempt.attempt_id || (Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 12))),
      stem_id: String(attempt.stem_id), topic_id: String(attempt.topic_id || ""),
      answered_count: Math.max(1, Math.min(5, Number(attempt.answered_count) || 0)),
      correct_count: Math.max(0, Math.min(5, Number(attempt.correct_count) || 0)),
      total_count: Math.max(4, Math.min(5, Number(attempt.total_count) || 4))
    };
    item.answered_count = Math.min(item.answered_count, item.total_count);
    item.correct_count = Math.min(item.correct_count, item.answered_count);
    var q = tfQueue().concat([item]), seen = Object.create(null);
    q = q.filter(function (x) { var k = x.attempt_id + "|" + x.stem_id; if (seen[k]) return false; seen[k] = 1; return true; });
    if (!DX.store.set("dx.tf.pending", q)) {
      C.tfSync.error = "DxDrill could not save this T/F attempt on the device. Check available storage before closing the page.";
      C.tfSync.lastError = "";
      repaint();
      return Promise.resolve(false);
    }
    C.tfSync.error = ""; C.tfSync.lastError = "";
    return flushTF();
  };
  window.addEventListener("online", function () { mcqRetryBlocked = false; tfRetryBlocked = false; flush(); if (C.user && C.loadCardReviews) C.loadCardReviews(true); });

  /* ---------- question reports ---------- */
  C.errorReports = { loaded: false, rows: [], error: "", status: "open", search: "", codeSearch: "" };
  C.errorAnalytics = { loaded: false, data: null, error: "", days: 30, loading: false };
  function loadErrorAnalytics() {
    var A = C.errorAnalytics;
    if (A.loading) return;
    A.loading = true; A.error = "";
    C.sb.rpc("admin_error_analytics", { p_days: A.days }).then(function (r) {
      A.loading = false; A.loaded = true;
      if (r.error) {
        A.error = /admin_error_analytics|schema cache/i.test(r.error.message || "") ?
          "Run supabase/update-31.sql in Supabase to enable incident analytics." : "Could not load incident analytics.";
        A.data = null;
      } else { A.data = r.data || null; A.error = ""; }
      repaint();
    }).catch(function () { A.loading = false; A.loaded = true; A.data = null; A.error = "Could not reach the incident analytics service."; repaint(); });
  }
  function errorAnalyticsHtml() {
    var A = C.errorAnalytics, D = A.data || {}, T = D.totals || {};
    var periods = [[7,"7 days"],[30,"30 days"],[90,"90 days"]].map(function (p) {
      return '<button class="btn small' + (A.days === p[0] ? ' primary' : '') + '" data-act="err-analytics-days" data-v="' + p[0] + '">' + p[1] + '</button>';
    }).join("");
    var html = '<section class="section stack" id="admin-error-analytics"><h2>Incident analytics</h2><p class="hint">Aggregated diagnostics · No individual device identifiers are exposed here.</p><div class="row tight">' + periods + '<button class="btn ghost small" data-act="err-analytics-refresh">Refresh</button></div>';
    if (A.loading && !A.loaded) return html + DX.loadingHtml("Loading incident analytics", "Aggregating recent diagnostics…", 3) + '</section>';
    if (A.error) return html + '<p class="note bad">' + esc(A.error) + '</p><p class="hint">The existing error directory and incident reports remain available.</p></section>';
    if (!A.loaded || !A.data) return html + '<p class="muted">Incident analytics are not available yet.</p></section>';
    var codes = Array.isArray(D.codes) ? D.codes : [], modules = Array.isArray(D.modules) ? D.modules : [], trend = Array.isArray(D.trend) ? D.trend : [];
    var maxTrend = Math.max(1, ...trend.map(function (x) { return Number(x.incidents) || 0; }));
    var maxCode = Math.max(1, ...codes.map(function (x) { return Number(x.incidents) || 0; }));
    html += '<div class="teamrow"><div class="rep-item"><span class="label">Incidents</span><p class="q">' + Number(T.incidents || 0) + '</p></div><div class="rep-item"><span class="label">Open / investigating</span><p class="q">' + Number(T.open_incidents || 0) + '</p></div><div class="rep-item"><span class="label">Critical</span><p class="q">' + Number(T.critical_incidents || 0) + '</p></div></div>' +
      '<div class="teamrow"><div class="rep-item"><span class="label">Affected signed-in users</span><p class="q">' + Number(T.affected_users || 0) + '</p></div><div class="rep-item"><span class="label">Affected devices</span><p class="q">' + Number(T.affected_devices || 0) + '</p></div></div>' +
      '<h3>Daily incident trend</h3><p class="hint">Each bar represents recorded incidents on that day.</p><div class="stack">' +
      trend.map(function (x) { var n = Number(x.incidents) || 0; return '<div><div class="row tight"><span class="hint">' + esc(String(x.day || "").slice(5)) + '</span><span class="hint">' + n + '</span></div><div style="height:8px;background:var(--line,#d8dee4);border-radius:8px;overflow:hidden"><div style="height:8px;width:' + Math.max(0,Math.min(100,n/maxTrend*100)) + '%;background:var(--accent,#147d8b);border-radius:8px"></div></div></div>'; }).join("") + '</div>';
    html += '<h3>Most frequent error codes</h3>';
    html += codes.length ? codes.slice(0,10).map(function (x) { var n = Number(x.incidents) || 0; return '<div class="rep-item"><div class="row tight"><b>' + esc(x.code) + '</b><span class="label">' + n + ' incidents</span></div><p class="hint">' + Number(x.affected_users || 0) + ' signed-in users · ' + Number(x.affected_devices || 0) + ' devices</p><div style="height:8px;background:var(--line,#d8dee4);border-radius:8px;overflow:hidden"><div style="height:8px;width:' + Math.max(0,Math.min(100,n/maxCode*100)) + '%;background:var(--accent,#147d8b);border-radius:8px"></div></div></div>'; }).join("") : '<p class="muted">No incidents recorded in this period.</p>';
    html += '<h3>Incidents by module</h3>' + (modules.length ? '<p class="hint">' + modules.map(function (x) { return esc(x.module) + ' · ' + Number(x.incidents); }).join(' | ') + '</p>' : '<p class="muted">No module data yet.</p>');
    return html + '<p class="hint">A signed-in user is counted once per selected period. Device counts use anonymous device keys; no device key or email is displayed. Counts cover the selected period, not lifetime totals.</p></section>';
  }
  function loadErrorReports() {
    var R = C.errorReports; R.error = ""; R.loaded = false;
    C.sb.rpc("admin_error_reports", { p_status: R.status, p_limit: 150 }).then(function (r) {
      if (r.error) { R.error = /admin_error_reports|schema cache/i.test(r.error.message || "") ? "Run supabase/update-30.sql in Supabase to enable error reporting." : "Could not load error reports."; R.rows = []; }
      else R.rows = r.data || [];
      R.loaded = true; repaint();
    }).catch(function () { R.error = "Could not reach the error-reporting service."; R.loaded = true; repaint(); });
  }
  function errorCodeDirectoryHtml() {
    var registry = DX.errors && DX.errors.registry || {};
    var guidance = DX.errors && DX.errors.adminGuidance || {};
    var R = C.errorReports;
    var keys = Object.keys(registry).sort();
    var q = String(R.codeSearch || "").toLowerCase();
    var matching = keys.filter(function (code) {
      var def = registry[code] || [], help = guidance[code] || ["Technical meaning not documented yet.", "Review the incident details and add administrator guidance."];
      return !q || [code, def[0], def[1], def[2], help[0], help[1]].join(" ").toLowerCase().indexOf(q) >= 0;
    });
    var html = '<section class="section stack" id="admin-error-codes"><h2>Admin: error code directory</h2><p class="hint">Canonical registry · ' + keys.length + ' registered codes · Counts below reflect the reports currently loaded in the incident list, not lifetime totals.</p><div class="field"><label class="label" for="err-code-search">Search code, meaning or troubleshooting guidance</label><input id="err-code-search" type="search" maxlength="100" value="' + esc(R.codeSearch || "") + '" placeholder="e.g. database, exam, network"></div><button class="btn small" data-act="err-code-search">Search directory</button>';
    if (!matching.length) return html + '<p class="muted">No matching error codes.</p></section>';
    return html + matching.map(function (code) {
      var def = registry[code] || [], help = guidance[code] || ["Technical meaning not documented yet.", "Review the incident details and add administrator guidance."];
      var count = R.rows.filter(function (x) { return x.reference_code === code; }).length;
      return '<details class="rep-item"><summary><span class="label">' + esc(code) + '</span> <span class="label">' + esc(String(def[1] || "unknown").toUpperCase()) + '</span> · ' + esc(def[2] || "Uncategorised") + ' · ' + count + ' loaded reports</summary><p><b>Student-facing message</b><br>' + esc(def[0] || "No student message registered.") + '</p><p><b>Technical meaning</b><br>' + esc(help[0]) + '</p><p><b>Administrator action</b><br>' + esc(help[1]) + '</p></details>';
    }).join("") + '</section>';
  }
  function errorReportsAdminHtml() {
    var R = C.errorReports;
    var criticalCount = R.rows.filter(function (x) { return x.severity === "critical"; }).length;
    var highCount = R.rows.filter(function (x) { return x.severity === "high"; }).length;
    var head = errorAnalyticsHtml() + errorCodeDirectoryHtml() + '<section class="section stack" id="admin-errors"><h2>Admin: error reports</h2><p class="hint">' + R.rows.length + ' reports loaded · ' + criticalCount + ' critical · ' + highCount + ' high</p><p class="hint">Student reports and automatically captured diagnostics. Reference codes can be searched in this list. Reports exclude passwords and exam answers.</p><div class="row tight"><button class="btn small' + (R.status === "open" ? " primary" : "") + '" data-act="err-filter" data-v="open">Open</button><button class="btn small' + (R.status === "investigating" ? " primary" : "") + '" data-act="err-filter" data-v="investigating">Investigating</button><button class="btn small' + (R.status === "resolved" ? " primary" : "") + '" data-act="err-filter" data-v="resolved">Resolved</button><button class="btn small' + (R.status === "all" ? " primary" : "") + '" data-act="err-filter" data-v="all">All</button><button class="btn ghost small" data-act="err-refresh">Refresh</button></div><div class="field"><label class="label" for="err-search">Find a reference code or module</label><input id="err-search" type="search" value="' + esc(R.search) + '" maxlength="80" placeholder="e.g. EXAM-LOAD-001"></div><button class="btn small" data-act="err-search">Search reports</button>';
    if (!R.loaded) return head + DX.loadingHtml("Loading error reports", "Retrieving recent reports for review…", 3) + '</section>';
    if (R.error) return head + '<p class="note bad">' + esc(R.error) + '</p></section>';
    var visible = R.rows.filter(function (x) { var q = R.search.toLowerCase(); return !q || [x.reference_code,x.module,x.user_message,x.description].join(" ").toLowerCase().indexOf(q) >= 0; });
    if (!visible.length) return head + '<p class="muted">No matching reports in this view.</p></section>';
    return head + visible.map(function (x) {
      var ctx = x.context || {};
      return '<article class="rep-item"><div class="row tight"><span class="label">' + esc(x.reference_code) + '</span><span class="label">' + esc(String(x.severity).toUpperCase()) + '</span><span class="label">' + esc(x.status) + '</span></div><p class="q">' + esc(x.user_message) + '</p><p class="why">' + esc(x.module) + ' · ' + esc(ctx.page || "unknown page") + ' · ' + esc(ctx.version || "unknown version") + '</p>' +
        (x.description ? '<p>' + esc(x.description) + '</p>' : '') +
        '<details><summary>Technical details</summary><p class="why">' + esc(x.technical_message || "No technical detail supplied") + '</p><pre class="dx-error-context">' + esc(JSON.stringify(ctx, null, 2)) + '</pre></details><p class="hint">' + esc(new Date(x.created_at).toLocaleString()) + '</p>' +
        '<div class="row tight"><button class="btn small" data-act="err-status" data-id="' + x.id + '" data-v="investigating">Investigating</button><button class="btn small" data-act="err-status" data-id="' + x.id + '" data-v="resolved">Resolve</button><button class="btn ghost small" data-act="err-status" data-id="' + x.id + '" data-v="dismissed">Dismiss</button></div></article>';
    }).join("") + '</section>';
  }
  C.reports = { loaded: false, rows: [], error: "" };
  C.canReport = function () { return C.ok && !!C.user; };
  /* Resolves to { ok: true } or { error: "message" }. A duplicate open report counts as success. */
  C.report = function (questionId, reason, note) {
    if (!C.canReport()) return Promise.resolve({ error: "Sign in to report a problem." });
    return C.sb.from("question_reports").insert({ question_id: String(questionId), reason: reason, note: (note || "").slice(0, 500) }).then(function (r) {
      if (r.error && r.error.code !== "23505") return { error: "Could not send the report. Try again in a moment." };
      return { ok: true };
    }).catch(function () { return { error: "Could not reach the server. Check your connection and try again." }; });
  };
  var REASONS = { wrong_answer: "Wrong answer", explanation: "Explanation is wrong", unclear: "Unclear question", typo: "Typo", other: "Other" };
  C.reasons = REASONS;
  function loadReports() {
    var R = C.reports; R.error = "";
    C.sb.from("question_reports").select("question_id,reason,note,created_at").eq("status", "open").order("created_at", { ascending: false }).limit(500).then(function (r) {
      if (r.error) { R.error = "Could not load reports. If this is the first time, run the updated supabase/setup.sql."; R.rows = []; }
      else R.rows = r.data || [];
      R.loaded = true; repaint();
    }).catch(function () { R.error = "Could not reach the server."; R.loaded = true; repaint(); });
  }
  function reportsAdminHtml() {
    var R = C.reports;
    var head = '<section class="section stack" id="admin-reports"><h2>Admin: reported questions</h2><p class="hint">Open reports, most reported first. Fix the question in its JSON file, then mark it resolved.</p>';
    if (!R.loaded) return head + DX.loadingHtml("Loading reported questions", "Collecting open reports from students…", 3) + '</section>';
    if (R.error) return head + '<p class="note bad">' + esc(R.error) + '</p></section>';
    if (!R.rows.length) return head + '<p class="muted">No open reports.</p></section>';
    var by = Object.create(null), order = [];
    R.rows.forEach(function (x) { if (!by[x.question_id]) { by[x.question_id] = []; order.push(x.question_id); } by[x.question_id].push(x); });
    order.sort(function (a, b) { return by[b].length - by[a].length; });
    return head + order.map(function (id) {
      var list = by[id], q = DX.questions.filter(function (x) { return x.id === id; })[0];
      var reasons = Object.create(null); list.forEach(function (x) { reasons[x.reason] = (reasons[x.reason] || 0) + 1; });
      var rs = Object.keys(reasons).map(function (k) { return (Object.prototype.hasOwnProperty.call(REASONS, k) ? REASONS[k] : k) + " ×" + reasons[k]; }).join(", ");
      var notes = list.filter(function (x) { return x.note; }).slice(0, 3).map(function (x) { return '<p class="why">“' + esc(x.note) + '”</p>'; }).join("");
      return '<div class="rep-item"><span class="label">' + esc(id) + ' · ' + list.length + ' report' + (list.length === 1 ? "" : "s") + '</span>' +
        '<p class="q">' + (q ? esc(q.q) : "Question no longer in the bank") + '</p>' +
        (q ? '<p class="why">Marked answer: ' + esc(q.options[q.answer]) + '</p>' : "") +
        '<p class="why">' + esc(rs) + '</p>' + notes +
        '<div class="row tight"><button class="btn small" data-act="rclose" data-id="' + esc(id) + '" data-v="resolved">Resolved</button>' +
        '<button class="btn ghost small" data-act="rclose" data-id="' + esc(id) + '" data-v="dismissed">Dismiss</button></div></div>';
    }).join("") + '</section>';
  }

  /* ---------- admin: members ---------- */
  C.members = { q: "", cls: "", rows: [], counts: [], loaded: false, error: "", confirm: null, page: 0 };
  function loadMembers() {
    var M = C.members; M.error = "";
    Promise.all([C.sb.rpc("admin_members", { p_search: M.q, p_class: M.cls || null, p_limit: 50 }), C.sb.rpc("admin_class_counts")]).then(function (r) {
      if (r[0].error) { M.error = /admin_members|schema cache/i.test(r[0].error.message || "") ? "Run supabase/update-2.sql in Supabase to turn this on." : "Could not load members."; M.rows = []; }
      else { M.rows = r[0].data || []; M.counts = (r[1] && r[1].data) || []; }
      M.loaded = true; M.loading = false; repaint();
    }).catch(function () { M.error = "Could not reach the server."; M.loaded = true; M.loading = false; repaint(); });
  }
  function membersAdminHtml() {
    var M = C.members, total = 0, pageSize = 5;
    var pageCount = Math.max(1, Math.ceil(M.rows.length / pageSize));
    M.page = Math.max(0, Math.min(Number(M.page) || 0, pageCount - 1));
    var visibleRows = M.rows.slice(M.page * pageSize, (M.page + 1) * pageSize);
    M.counts.forEach(function (x) { total += Number(x.members) || 0; });
    var cc = M.counts.map(function (x) { return esc(x.class_id ? classLabel(x.class_id) || x.class_id : "No class") + " " + x.members; }).join(" · ");
    var head = '<section class="section stack" id="admin-members"><h2>Admin: members</h2>' + (M.loaded && !M.error ? '<p class="hint">' + total + ' member' + (total === 1 ? "" : "s") + (cc ? " · " + cc : "") + '</p>' : "") +
      '<div class="teamrow"><div class="field"><label class="label" for="ms-q">Search name or email</label><input type="text" id="ms-q" value="' + esc(M.q) + '" maxlength="60"></div>' +
      '<div class="field"><label class="label" for="ms-class">Class</label><select id="ms-class"><option value="">All classes</option>' + DX.curriculum.classes.map(function (k) {
        return '<option value="' + k.id + '"' + (M.cls === k.id ? " selected" : "") + '>' + esc(k.label) + '</option>'; }).join("") + '</select></div>' +
      '<button class="btn small primary" data-act="msearch">Search</button></div>';
    if (!M.loaded) return head + DX.loadingHtml("Loading members", "Retrieving student accounts and class totals…", 3) + '</section>';
    if (M.error) return head + '<p class="note bad">' + esc(M.error) + '</p></section>';
    if (!M.rows.length) return head + '<p class="muted">Nobody matches.</p></section>';
    return head + '<p class="hint">Newest first, up to 50 results. Showing ' + (M.page * pageSize + 1) + '-' + Math.min((M.page + 1) * pageSize, M.rows.length) + '. Search to find someone.</p>' + visibleRows.map(function (m) {
      var id = esc(m.user_id), cf = M.confirm && M.confirm.id === m.user_id ? M.confirm.kind : "";
      var joined = m.joined ? String(m.joined).slice(0, 10) : "";
      var acts = m.is_admin ? '<span class="muted">Admin account</span>' :
        '<button class="btn small" data-act="msave" data-id="' + id + '">Save</button>' +
        '<button class="btn ghost small" data-act="mask" data-kind="clear" data-id="' + id + '">Reset points</button>' +
        '<button class="btn ghost small" data-act="mask" data-kind="remove" data-id="' + id + '">Remove</button>';
      var box = !cf ? "" : '<p class="note bad">' + (cf === "remove" ? "Remove " + esc(m.display_name) + " and everything they have scored? This cannot be undone." : "Delete all of " + esc(m.display_name) + "’s scores? This cannot be undone.") + '</p>' +
        '<div class="row tight"><button class="btn small primary" data-act="myes" data-kind="' + cf + '" data-id="' + id + '">Yes, ' + (cf === "remove" ? "remove" : "reset") + '</button><button class="btn ghost small" data-act="mno">Cancel</button></div>';
      return '<div class="rep-item"><span class="label">' + esc(m.email || "") + ' · joined ' + esc(joined) + ' · ' + Number(m.points) + ' points · ' + Number(m.answers_total) + ' responses</span>' +
        '<div class="teamrow"><div class="field"><input type="text" id="mn-' + id + '" value="' + esc(m.display_name) + '" maxlength="40" aria-label="Name"></div>' +
        '<div class="field">' + classSelect("mc-" + id, m.class_id || "") + '</div></div>' +
        '<div class="row tight">' + acts + '</div>' + box + '</div>';
    }).join("") + (pageCount > 1 ? '<div class="row tight admin-pagination"><button class="btn ghost small" data-act="mpage" data-page="prev"' + (M.page === 0 ? ' disabled' : '') + '>Previous</button><span class="hint">Page ' + (M.page + 1) + ' of ' + pageCount + '</span><button class="btn ghost small" data-act="mpage" data-page="next"' + (M.page >= pageCount - 1 ? ' disabled' : '') + '>Next</button></div>' : '') + '</section>';
  }
  function memberRow(id) { return C.members.rows.filter(function (x) { return x.user_id === id; })[0]; }

  /* ---------- account page ---------- */
  function classSelect(id, sel) {
    return '<select id="' + id + '"><option value="">Choose your class</option>' + DX.curriculum.classes.map(function (c) {
      return '<option value="' + c.id + '"' + (sel === c.id ? " selected" : "") + '>' + esc(c.label + (c.name ? " · " + c.name : "") + " · " + c.level) + '</option>';
    }).join("") + '</select>';
  }
  function loadInstitutionData(force) {
    var I = C.institutions || (C.institutions = { loaded: false, loading: false, memberships: [], directory: [], error: "" });
    if (!INSTITUTIONS_UI_ENABLED || !C.user || I.loading || (I.loaded && !force)) return Promise.resolve(I);
    I.loading = true; I.error = "";
    return Promise.all([C.sb.rpc("my_institution_memberships"), C.sb.rpc("institution_directory")]).then(function (r) {
      I.loading = false; I.loaded = true;
      if (r[0].error || r[1].error) { I.error = "Institution options are temporarily unavailable."; return I; }
      I.memberships = Array.isArray(r[0].data) ? r[0].data : [];
      I.directory = Array.isArray(r[1].data) ? r[1].data : [];
      return I;
    }).catch(function () { I.loading = false; I.loaded = true; I.error = "Could not reach the institution service."; return I; });
  }
  function loadInstitutionFeatureFlag(force) {
    if (!C.user || (C.institutionFeatureLoaded && !force)) return Promise.resolve(INSTITUTIONS_UI_ENABLED);
    return C.sb.rpc("institution_feature_enabled").then(function (r) {
      if (r.error) return INSTITUTIONS_UI_ENABLED;
      C.institutionFeatureLoaded = true;
      INSTITUTIONS_UI_ENABLED = r.data === true;
      return INSTITUTIONS_UI_ENABLED;
    }).catch(function () { return INSTITUTIONS_UI_ENABLED; });
  }
  function loadInstitutionAdminData(force) {
    var A = C.institutionAdmin;
    if (!C.user || !C.profile || !C.profile.is_admin || A.loading || (A.loaded && !force)) return Promise.resolve(A);
    A.loading = true; A.error = "";
    return C.sb.rpc("platform_institution_admin_data").then(function (r) {
      A.loading = false; A.loaded = true;
      if (r.error) { A.error = "Institution administration is unavailable. Apply supabase/update-33.sql in Supabase."; return A; }
      var data = r.data || {};
      A.enabled = data.enabled === true;
      A.institutions = Array.isArray(data.institutions) ? data.institutions : [];
      INSTITUTIONS_UI_ENABLED = A.enabled;
      return A;
    }).catch(function () { A.loading = false; A.loaded = true; A.error = "Could not reach institution administration."; return A; });
  }
  function institutionAdminHtml() {
    if (!C.profile || !C.profile.is_admin) return "";
    var A = C.institutionAdmin, rows = A.institutions.map(function (i) {
      return '<div class="rep-item"><div class="field"><label class="label" for="inst-name-' + esc(i.id) + '">Institution name</label><input id="inst-name-' + esc(i.id) + '" maxlength="120" value="' + esc(i.name) + '"></div>' +
        '<p class="hint">Slug: ' + esc(i.slug) + ' · ' + esc(i.status) + ' · ' + (i.directory_visible ? 'Listed' : 'Private') + ' · ' + (i.open_registration ? 'Open registration' : 'Invitation only') + '</p>' +
        '<button class="btn small" data-act="inst-admin-rename" data-id="' + esc(i.id) + '">Save name</button></div>';
    }).join("");
    return '<section class="section stack" id="admin-institutions"><h2>Institution controls</h2><p class="hint">Turning this feature off hides institution options but does not delete institutions, memberships, or invitations.</p>' +
      (A.loading && !A.loaded ? '<p class="muted">Loading institution controls…</p>' : A.error ? '<p class="note bad">' + esc(A.error) + '</p>' :
      '<div class="rep-item"><b>Institution features</b><p class="hint">Currently ' + (A.enabled ? 'enabled' : 'disabled') + ' for signed-in users.</p><button class="btn small ' + (A.enabled ? 'ghost' : 'primary') + '" data-act="inst-admin-toggle" data-enabled="' + (!A.enabled) + '">' + (A.enabled ? 'Disable institution features' : 'Enable institution features') + '</button></div>' +
      '<h3>Add an institution</h3><div class="field"><label class="label" for="inst-new-name">Institution name</label><input id="inst-new-name" maxlength="120" placeholder="e.g. College of Medicine, University"></div>' +
      '<button class="btn small primary" data-act="inst-admin-create">Add institution</button><h3>Existing institutions</h3>' + (rows || '<p class="muted">No institutions have been created yet.</p>')) + '</section>';
  }
  var ADMIN_TABS = [
    ["library", "Learning library"],
    ["platform", "Classes & sync"],
    ["members", "Members"],
    ["reports", "Question reports"],
    ["incidents", "Incidents"],
    ["institutions", "Institutions"]
  ];
  function adminTabsHtml(active) {
    return '<nav class="admin-tabs" aria-label="Admin sections">' + ADMIN_TABS.map(function (t) {
      return '<button type="button" class="admin-tab' + (active === t[0] ? " on" : "") + '" data-act="atab" data-v="' + t[0] + '"' + (active === t[0] ? ' aria-current="page"' : '') + '>' + t[1] + '</button>';
    }).join("") + '</nav>';
  }
  function adminTabBody(tab, platformHtml) {
    if (tab === "library") {
      var lib = DX.library ? DX.library.render() : "";
      return lib || '<section class="section stack"><h2>Learning library</h2><p class="muted">Library tools are loading…</p></section>';
    }
    if (tab === "platform") return platformHtml;
    if (tab === "members") return membersAdminHtml();
    if (tab === "reports") return reportsAdminHtml();
    if (tab === "incidents") return errorReportsAdminHtml();
    if (tab === "institutions") return institutionAdminHtml();
    return "";
  }
  function institutionAccountHtml() {
    if (!INSTITUTIONS_UI_ENABLED || !C.user) return "";
    var I = C.institutions || { loaded: false, loading: false, memberships: [], directory: [], error: "" };
    var memberships = I.memberships.map(function (m) {
      return '<div class="rep-item"><b>' + esc(m.institution_name) + '</b><p class="hint">' + esc(m.role) + ' · member since ' + esc(String(m.joined_at || "").slice(0,10)) + '</p>' +
        (m.role === "admin" || (C.profile && C.profile.is_admin) ? '<button class="btn small" data-act="inst-make-invite" data-id="' + esc(m.institution_id) + '">Create student invitation</button>' : '') + '</div>';
    }).join("");
    var directory = I.directory.map(function (d) {
      var member = I.memberships.some(function (m) { return m.institution_id === d.id; });
      return '<div class="rep-item"><b>' + esc(d.name) + '</b><p class="hint">' + (d.open_registration ? 'Open registration' : 'Invitation required') + '</p>' +
        (member ? '<span class="label">Already joined</span>' : d.open_registration ? '<button class="btn small" data-act="inst-join" data-id="' + esc(d.id) + '">Join institution</button>' : '') + '</div>';
    }).join("");
    return '<section class="section stack" id="institution-memberships"><h2>Institutions</h2><p class="hint">Your institution membership is separate from your existing DxDrill class and does not change your MDCN curriculum access.</p>' +
      '<div class="row tight"><button class="btn ghost small" data-act="inst-refresh">Refresh</button></div>' +
      (I.loading && !I.loaded ? '<p class="muted">Loading institution options…</p>' : I.error ? '<p class="note bad">' + esc(I.error) + '</p>' :
        '<h3>Your memberships</h3>' + (memberships || '<p class="muted">You have not joined an institution.</p>') +
        '<h3>Join with an invitation</h3><div class="field"><label class="label" for="inst-code">Invitation code</label><input id="inst-code" type="text" maxlength="24" autocomplete="off" placeholder="Enter your 24-character code"></div><button class="btn small primary" data-act="inst-redeem">Redeem invitation</button>' +
        '<h3>Institution directory</h3>' + (directory || '<p class="muted">No institutions are currently listed. Ask your institution administrator for an invitation.</p>')) + '</section>';
  }
  function showPw() { return '<button type="button" class="btn ghost small" data-act="showpw" aria-pressed="' + (!!C.showpw) + '" style="margin-top:6px">' + (C.showpw ? "Hide password" : "Show password") + '</button>'; }
  function accountView() {
    var note = (C.err ? '<p class="note bad" role="alert">' + esc(C.err) + '</p>' : "") + (C.msg && C.msg !== "offline" ? '<p class="note">' + esc(C.msg) + '</p>' : "");
    if (C.ok && C.user && C.mode === "reset") {
      return '<div class="wrap stack"><header><p class="eyebrow">Account</p><h1>Choose a new password</h1><p class="lede">You opened the reset link from your email. Pick a new password for your account.</p></header>' + note +
        '<section class="section stack"><div class="field"><label class="label" for="ac-pw">New password</label><input type="password" id="ac-pw" autocomplete="new-password" aria-describedby="pwhint2"><p class="hint" id="pwhint2">At least 6 characters.</p></div>' +
        '<div class="field"><label class="label" for="ac-pw2">New password again</label><input type="password" id="ac-pw2" autocomplete="new-password">' + showPw() + '</div>' +
        '<div class="row tight"><button class="btn primary" data-act="newpw"' + (C.busy ? " disabled" : "") + '>Save new password</button></div></section></div>';
    }
    if (!C.ok) return '<div class="wrap stack"><h1>Account</h1><p class="lede">Accounts could not load. You can still practise and run hall mode. Check your connection and refresh.</p></div>';
    if (!C.user && C.mode === "forgot") {
      return '<div class="wrap stack"><header><p class="eyebrow">Account</p><h1>Reset your password</h1><p class="lede">Enter the email you signed up with. We will send you a link to choose a new password.</p></header>' + note +
        '<section class="section stack"><div class="field"><label class="label" for="ac-email">Email</label><input type="email" id="ac-email" autocomplete="email"></div>' +
        '<div class="row tight"><button class="btn primary" data-act="sendreset"' + (C.busy ? " disabled" : "") + '>Send reset link</button><button class="btn ghost" data-act="swap">Back to sign in</button></div></section></div>';
    }
    if (!C.user) {
      var up = C.mode === "up";
      return '<div class="wrap stack"><header><p class="eyebrow">Account</p><h1>' + (up ? "Create your account" : "Sign in") + '</h1>' +
        '<p class="lede">An account puts your practice on your class leaderboard. It is free, and DxDrill works without one.</p></header>' + note +
        '<section class="section stack">' +
        (up ? '<div class="field"><label class="label" for="ac-name">Name shown on the leaderboard</label><input type="text" id="ac-name" maxlength="40" autocomplete="nickname"></div>' +
              '<div class="field"><label class="label" for="ac-class">Class</label>' + classSelect("ac-class", "") + '</div>' : "") +
        '<div class="field"><label class="label" for="ac-email">Email</label><input type="email" id="ac-email" autocomplete="email"></div>' +
        '<div class="field"><label class="label" for="ac-pw">Password</label><input type="password" id="ac-pw" autocomplete="' + (up ? "new-password" : "current-password") + '" minlength="6"' + (up ? ' aria-describedby="pwhint"' : "") + '>' + (up ? '<p class="hint" id="pwhint">At least 6 characters.</p>' : "") + showPw() + '</div>' +
        '<div class="row tight"><button class="btn primary" data-act="' + (up ? "signup" : "signin") + '"' + (C.busy ? " disabled" : "") + '>' + (up ? "Create account" : "Sign in") + '</button>' +
        '<button class="btn ghost" data-act="swap">' + (up ? "I already have an account" : "Create an account") + '</button>' + (up ? "" : '<button class="btn ghost" data-act="forgot">Forgot password?</button>') + '</div></section></div>';
    }
    if (!C.profile && C.down) {
      return '<div class="wrap stack"><header><p class="eyebrow">Account</p><h1>Your account</h1></header><p class="note bad">' + esc(DOWN) + '</p><div class="row tight"><button class="btn small" data-act="retryacc">Try again</button><button class="btn ghost small" data-act="signout">Sign out</button></div></div>';
    }
    var p = C.profile || { display_name: "", class_id: "", is_admin: false };
    var admin = "";
    if (p.is_admin) {
      admin = '<section class="section stack" id="admin-classes"><h2>Classes</h2><p class="hint">Rename a class or move it to a new level (for example 300L to 400L at the start of a session). Changes are saved for everyone.</p>' + DX.curriculum.classes.map(function (c) {
        return '<div class="teamrow"><div class="field"><label class="label" for="cn-' + c.id + '">' + esc(c.label) + ' name</label><input type="text" id="cn-' + c.id + '" value="' + esc(c.name) + '" maxlength="30" placeholder="Not set yet"></div>' +
          '<div class="field"><label class="label" for="cl-' + c.id + '">Level</label><input type="text" id="cl-' + c.id + '" value="' + esc(c.level) + '" maxlength="8" placeholder="300L"></div>' +
          '<button class="btn small" data-act="clsave" data-id="' + c.id + '">Save</button></div>';
      }).join("") + '</section>';
    }
    if (p.is_admin) {
      admin += '<section class="section stack" id="admin-question-list"><h2>Question list sync</h2><p class="hint">Only questions on this list count towards leaderboards. After you upload new questions to GitHub and the site has updated, open the site and press this once.</p>' +
        '<div class="row tight"><button class="btn small primary" data-act="qsync"' + (C.busy ? " disabled" : "") + '>Sync ' + DX.questions.length + ' questions</button></div></section>';
    }
    var adminPanel = "";
    if (p.is_admin) {
      if (ADMIN_TABS.every(function (t) { return t[0] !== C.adminTab; })) C.adminTab = "library";
      adminPanel = '<section class="section stack admin-account-tools" id="admin-workspace"><div class="admin-section-head"><div><h2>Admin workspace</h2><p class="hint">Everything you manage, one tab at a time. Site analytics live on the <a href="#features">workspace page</a>.</p></div><div class="row tight"><a class="btn ghost small" href="#features">Analytics &amp; visitors</a><a class="btn ghost small" href="#feedback">Student feedback</a></div></div>' + adminTabsHtml(C.adminTab) + adminTabBody(C.adminTab, admin) + '</section>';
    }
    return '<div class="wrap stack"><header><p class="eyebrow">Account</p><h1>' + esc(p.display_name || "Your account") + '</h1><p class="lede">' + esc(C.user.email || "") + (p.is_admin ? " · admin" : "") + '</p></header>' + note +
      '<section class="section stack"><div class="field"><label class="label" for="ac-name">Name shown on the leaderboard</label><input type="text" id="ac-name" maxlength="40" value="' + esc(p.display_name) + '"></div>' +
      '<div class="field"><label class="label" for="ac-class">Class</label>' + classSelect("ac-class", p.class_id || "") + '</div>' +
      '<div class="row tight"><button class="btn primary" data-act="psave">Save</button><button class="btn ghost" data-act="signout">Sign out</button><a class="btn" href="#board" style="text-decoration:none">Open leaderboards</a></div></section>' + institutionAccountHtml() + (DX.library && !p.is_admin ? DX.library.render() : "") + (DX.reminders ? DX.reminders.html() : "") + progressHtml() + adminPanel + '</div>';
  }
  /* What the person has typed on the account form is remembered, so an error message does not wipe their fields. Passwords stay in memory only. */
  var F = {}, FIELDS = ["ac-name", "ac-class", "ac-email", "ac-pw", "ac-pw2"];
  function restoreForm() {
    FIELDS.forEach(function (id) { var el = document.getElementById(id); if (el && F[id] !== undefined) el.value = F[id]; });
    ["ac-pw", "ac-pw2"].forEach(function (id) { var el = document.getElementById(id); if (el && C.showpw) el.type = "text"; });
  }
  function val(id) { var e = document.getElementById(id); return e ? e.value.trim() : ""; }
  function run(p, ok) {
    C.busy = true; C.err = ""; C.msg = "";
    return p.then(function (r) {
      C.busy = false;
      if (r && r.error) {
        C.err = niceError(r.error);
        if (DX.toast) DX.toast(C.err, "error");
      } else {
        if (ok) ok(r);
        if (C.msg && DX.toast) DX.toast(C.msg, "success");
      }
      repaint();
    }).catch(function (e) {
      C.busy = false; C.err = niceError(e);
      if (DX.toast) DX.toast(C.err, "error");
      repaint();
    });
  }
  function accountClick(e) {
    var b = e.target.closest("[data-act]"); if (!b || b.disabled || !C.ok) return;
    if (DX.library && DX.library.onClick && DX.library.onClick(e)) return;
    var a = b.getAttribute("data-act");
    if (a === "inst-admin-toggle") {
      var nextEnabled = b.getAttribute("data-enabled") === "true";
      run(C.sb.rpc("admin_set_institutions_enabled", { p_enabled: nextEnabled }), function () {
        C.institutionAdmin.loaded = false; C.institutions = { loaded: false, loading: false, memberships: [], directory: [], error: "" };
        loadInstitutionAdminData(true).then(function () { if (INSTITUTIONS_UI_ENABLED) loadInstitutionData(true).then(repaint); else repaint(); });
        C.msg = "Institution features " + (nextEnabled ? "enabled" : "disabled") + ".";
      }); return;
    } else if (a === "inst-admin-create") {
      var newName = val("inst-new-name");
      if (newName.length < 2 || newName.length > 120) { C.err = "Enter an institution name between 2 and 120 characters."; return repaint(); }
      var slug = newName.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60).replace(/-+$/g, "");
      if (slug.length < 3) { C.err = "Use a name containing at least three letters or numbers so a slug can be created."; return repaint(); }
      run(C.sb.rpc("admin_create_institution", { p_name: newName, p_slug: slug, p_settings: { directory_visible: false, open_registration: false } }), function () {
        C.msg = "Institution created. It is private and invitation-only by default.";
        C.institutionAdmin.loaded = false; loadInstitutionAdminData(true).then(repaint);
      }); return;
    } else if (a === "inst-admin-rename") {
      var renameId = b.getAttribute("data-id"), renameName = val("inst-name-" + renameId);
      if (renameName.length < 2 || renameName.length > 120) { C.err = "Enter an institution name between 2 and 120 characters."; return repaint(); }
      run(C.sb.rpc("admin_update_institution_name", { p_institution_id: renameId, p_name: renameName }), function () {
        C.msg = "Institution name updated. Its slug, memberships, and invitations are unchanged.";
        C.institutionAdmin.loaded = false; loadInstitutionAdminData(true).then(function () { C.institutions = { loaded: false, loading: false, memberships: [], directory: [], error: "" }; if (INSTITUTIONS_UI_ENABLED) loadInstitutionData(true).then(repaint); else repaint(); });
      }); return;
    }
    if (a === "inst-refresh") { loadInstitutionData(true).then(repaint); return; }
    else if (a === "inst-redeem") {
      var code = val("inst-code").toUpperCase();
      if (!/^[A-F0-9]{24}$/.test(code)) { C.err = "Enter a valid 24-character invitation code."; return repaint(); }
      run(C.sb.rpc("redeem_institution_invite", { p_code: code }), function () { C.msg = "Institution joined successfully."; C.institutions.loaded = false; loadInstitutionData(true).then(repaint); });
    } else if (a === "inst-join") {
      var institutionId = b.getAttribute("data-id");
      run(C.sb.rpc("join_open_institution", { p_institution_id: institutionId }), function () { C.msg = "Institution joined successfully."; C.institutions.loaded = false; loadInstitutionData(true).then(repaint); });
    } else if (a === "inst-make-invite") {
      var inviteInstitutionId = b.getAttribute("data-id");
      run(C.sb.rpc("admin_create_institution_invite", { p_institution_id: inviteInstitutionId, p_role: "student", p_expires_days: 7, p_max_uses: 1 }), function (r) { C.msg = "Share this one-use invitation code: " + r.data; });
    } else if (a === "atab") {
      C.adminTab = b.getAttribute("data-v") || "library";
      repaint(); return;
    } else if (a === "progress-retry") {
      C.loadLearningProgress(true);
      return;
    } else if (a === "tf-sync-retry") {
      tfRetryBlocked = false; C.tfSync.error = ""; C.tfSync.lastError = ""; C.tfSync.syncing = true; repaint();
      flushTF();
      return;
    } else if (a === "mcq-sync-retry") {
      C.retryMCQSync();
      return;
    } else if (a === "progress-drill") {
      var drillTopic = b.getAttribute("data-topic");
      if (DX.practiceTopic && DX.practiceTopic(drillTopic)) { location.hash = "#practice"; }
      return;
    } else if (a === "remsave") {
      if (!DX.reminders) return;
      DX.reminders.save().then(function () { if (DX.toast) DX.toast("Reminder schedule saved."); }).catch(function (e) { if (DX.toast) DX.toast(e.message || "Could not save reminder settings."); }); return;
    } else if (a === "remon") {
      if (!DX.reminders) return;
      DX.reminders.enable().then(function () { if (DX.toast) DX.toast("Study reminders enabled on this device."); }).catch(function (e) { if (DX.toast) DX.toast(e.message || "Could not enable notifications."); }); return;
    } else if (a === "remtest") {
      if (!DX.reminders) return;
      DX.reminders.test().catch(function (e) { if (DX.toast) DX.toast(e.message || "Could not send a test notification."); }); return;
    } else if (a === "remlocaltest") {
      if (!DX.reminders) return;
      DX.reminders.localTest().catch(function (e) { if (DX.toast) DX.toast(e.message || "Device notification test failed."); }); return;
    } else if (a === "remoff") {
      if (!DX.reminders) return;
      DX.reminders.disable().then(function () { if (DX.toast) DX.toast("Study reminders turned off in this browser."); }).catch(function (e) { if (DX.toast) DX.toast(e.message || "Could not turn off notifications."); }); return;
    }
    if (a === "showpw") {
      C.showpw = !C.showpw;
      ["ac-pw", "ac-pw2"].forEach(function (id) { var el = document.getElementById(id); if (el) el.type = C.showpw ? "text" : "password"; });
      b.textContent = C.showpw ? "Hide password" : "Show password"; b.setAttribute("aria-pressed", String(!!C.showpw)); return;
    }
    if (a === "swap") { C.mode = C.mode === "up" ? "in" : "up"; C.err = ""; C.msg = ""; F = { "ac-email": F["ac-email"] }; repaint(); }
    else if (a === "signin") {
      if (!val("ac-email") || !val("ac-pw")) { C.err = "Enter your email and password."; return repaint(); }
      run(C.sb.auth.signInWithPassword({ email: val("ac-email"), password: val("ac-pw") }), function (r) {
        if (r && r.data && r.data.session) {
          F = {};
          var destination = DX.getSignInReturnRoute ? DX.getSignInReturnRoute() : "home";
          location.hash = "#" + (destination || "home");
        }
      });
    } else if (a === "signup") {
      if (val("ac-name").length < 2) { C.err = "Enter the name to show on the leaderboard."; return repaint(); }
      if (!val("ac-class")) { C.err = "Choose your class."; return repaint(); }
      if (!val("ac-email") || val("ac-pw").length < 6) { C.err = "Enter your email and a password of at least 6 characters."; return repaint(); }
      run(C.sb.auth.signUp({ email: val("ac-email"), password: val("ac-pw"), options: { emailRedirectTo: location.origin + location.pathname, data: { display_name: val("ac-name"), class_id: val("ac-class") } } }), function (r) {
        if (!r.data.session) C.msg = "Account created. Check your email for a confirmation link, then sign in.";
      });
    } else if (a === "signout") { run(C.sb.auth.signOut(), function () { C.profile = null; C.user = null; }); }
    else if (a === "psave") {
      if (val("ac-name").length < 2) { C.err = "Enter a name of at least 2 characters."; return repaint(); }
      run(C.sb.from("profiles").update({ display_name: val("ac-name"), class_id: val("ac-class") || null }).eq("id", C.user.id), function () {
        C.profile.display_name = val("ac-name"); C.profile.class_id = val("ac-class") || null; C.msg = "Saved."; F = {};
      });
    } else if (a === "err-analytics-days") {
      var analyticsDays = Number(b.getAttribute("data-v"));
      if ([7,30,90].indexOf(analyticsDays) >= 0) { C.errorAnalytics.days = analyticsDays; C.errorAnalytics.loaded = false; C.errorAnalytics.loading = false; repaint(); loadErrorAnalytics(); }
    } else if (a === "err-analytics-refresh") {
      C.errorAnalytics.loaded = false; C.errorAnalytics.loading = false; repaint(); loadErrorAnalytics();
    } else if (a === "err-filter") {
      C.errorReports.status = b.getAttribute("data-v"); loadErrorReports();
    } else if (a === "err-code-search") {
      C.errorReports.codeSearch = val("err-code-search"); repaint();
    } else if (a === "err-search") {
      C.errorReports.search = val("err-search"); repaint();
    } else if (a === "err-refresh") {
      loadErrorReports();
    } else if (a === "err-status") {
      C.sb.rpc("admin_update_error_report", { p_id: Number(b.getAttribute("data-id")), p_status: b.getAttribute("data-v") }).then(function (r) {
        if (r.error) throw r.error; C.msg = "Error report updated."; loadErrorReports();
      }).catch(function () { C.err = "Could not update this error report."; repaint(); });
    } else if (a === "rclose") {
      var qid = b.getAttribute("data-id"), st = b.getAttribute("data-v");
      run(C.sb.from("question_reports").update({ status: st }).eq("question_id", qid).eq("status", "open"), function () {
        C.reports.rows = C.reports.rows.filter(function (x) { return x.question_id !== qid; });
        C.msg = "Report closed.";
      });
    } else if (a === "retryacc") { run(loadProfile().then(function () { return loadClasses(); }).then(function () { return flush(); }), null);
    } else if (a === "forgot") { C.mode = "forgot"; C.err = ""; C.msg = ""; repaint();
    } else if (a === "sendreset") {
      var em = val("ac-email"); if (!em) { C.err = "Enter your email."; return repaint(); }
      run(C.sb.auth.resetPasswordForEmail(em, { redirectTo: location.origin + location.pathname }), function () {
        C.msg = "If that email has an account, a reset link is on its way. Check your spam folder too.";
      });
    } else if (a === "newpw") {
      if (val("ac-pw").length < 6) { C.err = "Use a password of at least 6 characters."; return repaint(); }
      if (val("ac-pw") !== val("ac-pw2")) { C.err = "The two passwords do not match."; return repaint(); }
      run(C.sb.auth.updateUser({ password: val("ac-pw") }), function () { C.mode = "in"; C.msg = "Password changed. You are signed in."; });
    } else if (a === "mpage") {
      C.members.page = Math.max(0, C.members.page + (b.getAttribute("data-page") === "next" ? 1 : -1));
      repaint();
    } else if (a === "msearch") {
      C.members.q = val("ms-q"); C.members.cls = val("ms-class"); C.members.page = 0; C.members.confirm = null; C.members.loaded = false; C.members.loading = true; repaint(); loadMembers();
    } else if (a === "msave") {
      var mid = b.getAttribute("data-id"), mnm = val("mn-" + mid), mcl = val("mc-" + mid);
      if (mnm.length < 2) { C.err = "A name needs at least 2 characters."; return repaint(); }
      run(C.sb.from("profiles").update({ display_name: mnm, class_id: mcl || null }).eq("id", mid), function () {
        var row = memberRow(mid); if (row) { row.display_name = mnm; row.class_id = mcl || null; }
        C.msg = "Saved " + mnm + ".";
      });
    } else if (a === "mask") { C.members.confirm = { id: b.getAttribute("data-id"), kind: b.getAttribute("data-kind") }; repaint();
    } else if (a === "mno") { C.members.confirm = null; repaint();
    } else if (a === "myes") {
      var yid = b.getAttribute("data-id"), kind = b.getAttribute("data-kind");
      C.members.confirm = null;
      run(C.sb.rpc(kind === "remove" ? "admin_remove_member" : "admin_clear_points", { p_id: yid }), function () {
        if (kind === "remove") C.members.rows = C.members.rows.filter(function (x) { return x.user_id !== yid; });
        else { var r2 = memberRow(yid); if (r2) { r2.points = 0; r2.answers_total = 0; } }
        C.msg = kind === "remove" ? "Member removed." : "Scores reset.";
      });
    } else if (a === "qsync") {
      var ids = DX.questions.map(function (x) { return String(x.id); });
      run(C.sb.rpc("sync_question_ids", { p_ids: ids }), function (r) {
        C.msg = "Synced. " + (r && typeof r.data === "number" ? r.data : ids.length) + " questions are now counted on the leaderboards.";
      });
    } else if (a === "clsave") {
      var id = b.getAttribute("data-id"), nm = val("cn-" + id), lv = val("cl-" + id).toUpperCase();
      if (!/^[0-9A-Z ]{2,8}$/.test(lv)) { C.err = "Write the level like 300L."; return repaint(); }
      run(C.sb.from("classes").update({ name: nm, level: lv }).eq("id", id), function () {
        DX.curriculum.classes.forEach(function (k) { if (k.id === id) { k.name = nm; k.level = lv; } });
        C.msg = "Class saved.";
      });
    }
  }
  document.addEventListener("keydown", function (e) {
    if (e.key !== "Enter" || !e.target || !e.target.id) return;
    var map = { "ms-q": "msearch", "ac-pw": null };
    if (e.target.id === "ms-q") { var bt = document.querySelector('[data-act="msearch"]'); if (bt) bt.click(); }
  });
  /* Load institution context once per account view. Repaint only when its first load
     changes the rendered state; repainting unconditionally here creates a render loop. */
  var institutionAccountLoad = null;
  function loadAccountInstitutionData() {
    if (!C.user) return Promise.resolve();
    if (institutionAccountLoad) return institutionAccountLoad;
    var wasFeatureLoaded = C.institutionFeatureLoaded;
    var wasFeatureEnabled = INSTITUTIONS_UI_ENABLED;
    var wasAdminLoaded = C.institutionAdmin.loaded;
    var wasInstitutionLoaded = !!(C.institutions && C.institutions.loaded);
    institutionAccountLoad = loadInstitutionFeatureFlag().then(function () {
      if (C.profile && C.profile.is_admin) return loadInstitutionAdminData();
    }).then(function () {
      if (INSTITUTIONS_UI_ENABLED) return loadInstitutionData();
    }).then(function () {
      var changed = wasFeatureLoaded !== C.institutionFeatureLoaded ||
        wasFeatureEnabled !== INSTITUTIONS_UI_ENABLED ||
        (C.profile && C.profile.is_admin && wasAdminLoaded !== C.institutionAdmin.loaded) ||
        (INSTITUTIONS_UI_ENABLED && wasInstitutionLoaded !== !!(C.institutions && C.institutions.loaded));
      if (changed && location.hash === "#account") repaint();
    }).catch(function () {
      /* The account page remains usable if optional institution services are offline. */
    }).then(function () {
      institutionAccountLoad = null;
    });
    return institutionAccountLoad;
  }
  function refreshAccountProgress() {
    if (!app || location.hash !== "#account") return;
    var y = window.scrollY, focused = document.activeElement, focusId = focused && focused.id;
    var open = [];
    Array.prototype.forEach.call(app.querySelectorAll("details"), function (d, i) { if (d.open) open.push(i); });
    /* render() restores account form values from F; keep disclosure state and focus too. */
    DX.account.render(app);
    var details = app.querySelectorAll("details");
    Array.prototype.forEach.call(details, function (d, i) { d.open = open.indexOf(i) > -1; });
    if (focusId) { var next = document.getElementById(focusId); if (next) next.focus(); }
    window.scrollTo(0, y);
  }
  DX.account = { render: function (a) { app = a; C.app = a; a.innerHTML = accountView(); restoreForm(); if (C.user && DX.library) DX.library.load(); if (C.user) loadAccountInstitutionData(); if (C.ok && C.user) { if (DX.reminders) DX.reminders.load(); loadMyTFStats(); loadMyAnalytics(); } if (C.ok && C.user && C.profile && C.profile.is_admin) { if (!C.reports.loaded) loadReports(); if (!C.members.loaded && !C.members.loading) { C.members.loading = true; loadMembers(); } if (!C.errorReports.loaded) loadErrorReports(); if (!C.errorAnalytics.loaded && !C.errorAnalytics.loading) loadErrorAnalytics(); } }, refreshProgress: refreshAccountProgress, onClick: accountClick, onKey: function () { }, onInput: function (e) { var id = e.target && e.target.id; if (id && FIELDS.indexOf(id) >= 0) F[id] = e.target.value; }, leave: function () { C.reports.loaded = false; C.members.loaded = false; if (C.mode === "forgot") C.mode = "in"; } };

  /* ---------- leaderboards ---------- */
  function loadBoard() {
    var B = C.board; B.error = "";
    Promise.all([C.sb.rpc("student_leaderboard", { p_days: B.days, p_class: B.cls || null }), C.sb.rpc("class_leaderboard", { p_days: B.days })]).then(function (r) {
      var er = r[0].error || r[1].error;
      if (er) { B.error = C.isDown(er) ? DOWN : "Could not load the leaderboards. If this is the first time, the database setup may not have been run."; B.down = C.isDown(er); } else B.down = false;
      B.students = r[0].data || []; B.classes = r[1].data || []; B.loaded = true; repaint();
    }).catch(function () { B.error = DOWN; B.down = true; B.loaded = true; repaint(); });
  }
  function loadAcademicAgeBoard() {
    var B=C.board; B.academicError="";
    C.sb.rpc("academic_age_leaderboard").then(function(r){B.academicLoaded=true;if(r.error)B.academicError="Run supabase/update-51.sql in Supabase.";else B.academic=r.data||[];repaint();}).catch(function(){B.academicLoaded=true;B.academicError="Could not reach the server.";repaint();});
  }
  function boardView() {
    var B = C.board;
    if (!C.ok) return '<div class="wrap stack"><h1>Leaderboards</h1><p class="lede">Leaderboards could not load. Check your connection and refresh.</p></div>';
    if (!C.user) return '<div class="wrap stack"><header><p class="eyebrow">Leaderboards</p><h1>Sign in to see the leaderboards</h1><p class="lede">Create a free account, pick your class, and your practice counts for it.</p></header><a class="btn primary" href="#account" style="text-decoration:none;align-self:flex-start">Sign in or create an account</a></div>';
    var tabs='<div class="row tight"><button class="btn small" data-act="board-mode" data-v="points">Practice points</button><button class="btn small" data-act="board-mode" data-v="age">Academic Age</button></div>';
    if(B.mode==="age"){
      var ar=B.academic.map(function(x,i){return '<div class="r'+(i===0?' first':'')+'"><span class="pos">'+(i+1)+'</span><span class="nm">'+esc(x.display_name)+' <span class="muted">· '+esc(classLabel(x.class_id))+' · '+esc(x.age_title)+'</span></span><span class="pt">'+Number(x.academic_age)+(Number(x.academic_age)===1?' yr':' yrs')+'</span></div>';}).join("");
      return '<div class="wrap stack"><header><p class="eyebrow">Leaderboards</p><h1>Academic Age</h1><p class="lede">A separate 2026 ranking based on account tenure and learning activity. It does not change practice points or competition results.</p></header>'+tabs+(B.academicError?'<p class="note bad">'+esc(B.academicError)+'</p>':'')+'<section class="section"><h2>Students</h2><div class="rank">'+(B.academicLoaded?(ar||'<p class="muted">No rankings yet.</p>'):DX.loadingHtml("Loading Academic Age", "Calculating the current student ranking…", 3))+'</div></section></div>';
    }
    var periods = [[-1, "Today"], [7, "This week"], [30, "This month"], [0, "All time"]].map(function (p) {
      return '<button class="btn small' + (B.days === p[0] ? " primary" : "") + '" data-act="days" data-v="' + p[0] + '">' + p[1] + '</button>';
    }).join("");
    var cls = '<label class="label" for="bd-class">Students from</label><select id="bd-class" data-bd="cls"><option value="">All classes</option>' + DX.curriculum.classes.map(function (c) {
      return '<option value="' + c.id + '"' + (B.cls === c.id ? " selected" : "") + '>' + esc(c.label + (c.name ? " · " + c.name : "")) + '</option>';
    }).join("") + '</select>';
    var rows = function (list, fn) { return list.length ? list.map(fn).join("") : '<p class="muted">Nothing here yet. Answer some practice questions to get on the board.</p>'; };
    var cl = rows(B.classes, function (x, i) {
      return '<div class="r' + (i === 0 ? " first" : "") + '"><span class="pos">' + (i + 1) + '</span><span class="nm">' + esc(classLabel(x.class_id)) + ' <span class="muted">· ' + x.players + ' player' + (x.players === 1 ? "" : "s") + '</span></span><span class="pt">' + x.per_player + '</span></div>';
    });
    var st = rows(B.students, function (x, i) {
      return '<div class="r' + (i === 0 ? " first" : "") + '"><span class="pos">' + (i + 1) + '</span><span class="nm">' + esc(x.display_name) + ' <span class="muted">· ' + esc(classLabel(x.class_id)) + '</span></span><span class="pt">' + x.points + '</span></div>';
    });
    return '<div class="wrap stack"><header><p class="eyebrow">Leaderboards</p><h1>Who is drilling</h1><p class="lede">Each different MCQ answered correctly or True/False stem completed with at least 60% correct earns one point. Repeating a question or stem does not add points.</p></header>' +
      tabs + '<div class="row tight">' + periods + '</div>' + (B.error ? '<p class="note bad">' + esc(B.error) + '</p>' + (B.down ? '<div class="row tight"><button class="btn small" data-act="retry">Try again</button></div>' : "") : "") +
      '<section class="section"><h2>Classes</h2><p class="hint">Average points per player, so a bigger class has no advantage.</p><div class="rank">' + (B.loaded ? cl : DX.loadingHtml("Loading class leaderboard", "Fetching class averages…", 2)) + '</div></section>' +
      '<section class="section"><h2>Students</h2><div class="field">' + cls + '</div><div class="rank">' + (B.loaded ? st : DX.loadingHtml("Loading student leaderboard", "Fetching student rankings…", 3)) + '</div></section></div>';
  }
  DX.board = {
    render: function (a) { app = a; a.innerHTML = boardView(); if (C.ok && C.user && !C.board.loaded) loadBoard(); },
    onClick: function (e) {
      var mt=e.target.closest('[data-act="board-mode"]'); if(mt){C.board.mode=mt.getAttribute("data-v");repaint();if(C.board.mode==="age"&&!C.board.academicLoaded)loadAcademicAgeBoard();return;}
      var rt = e.target.closest('[data-act="retry"]'); if (rt) { C.board.loaded = false; C.board.error = ""; repaint(); loadBoard(); return; }
      var b = e.target.closest('[data-act="days"]'); if (!b) return;
      C.board.days = parseInt(b.getAttribute("data-v"), 10); C.board.loaded = false; repaint(); loadBoard();
    },
    onInput: function (e) { if (e.target.getAttribute("data-bd") === "cls") { C.board.cls = e.target.value; C.board.loaded = false; repaint(); loadBoard(); } },
    leave: function () { C.board.loaded = false; },
    onKey: function () { }
  };
})();
