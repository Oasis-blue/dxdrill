/* Feature switches: the admin shows or hides features from students (Account > admin). The admin always sees everything. */
(function () {
  var DX = window.DX, esc = DX.esc;
  /* What to show if the switches cannot be loaded (first visit while offline, or the online part is paused). */
  var FALLBACK = { cards: true, polls: true, competitions: false, live: false, debates: false, friends: false, wrapped: true };
  var LIST = [
    ["cards", "Flashcards", "Recall mode inside Play."],
    ["polls", "Polls", "The Polls page in the menu."],
    ["competitions", "Challenges", "Ranked quizzes that stay open for a few days."],
    ["live", "Quizmaster-led Live Rooms", "A host runs a shared quiz for students joining with a room code. Separate from student-led peer challenges."],
    ["debates", "Debates", "Claims with sides, reasons and reactions."],
    ["friends", "Peer challenges", "Students create their own topic-based live challenges and invite friends. Uses the Live Rooms page but has its own student-hosted flow."],
    ["wrapped", "Annual Wrapped", "The yearly student learning recap, including the Academic Age story."]
  ];
  var SETTINGS = [["friend_max_players", "Players per friend room", 150], ["friend_active_rooms", "Friend rooms in play at once", 500], ["friend_rooms_per_day", "Rooms one student can make per day", 500], ["wrapped_year", "Annual Wrapped year", 2100]];
  var F = { settings: null, saved: "", map: DX.store.get("dx.features", null) || FALLBACK, loaded: false, err: "", busy: false, reviewId: null, tab: "features" };
  var app = null;
  function C() { return DX.cloud; }
  function isAdmin() { return !!(C() && C().profile && C().profile.is_admin); }
  DX.features = {
    list: LIST,
    on: function (k) { return isAdmin() || F.map[k] !== false && (F.map[k] === true || !!FALLBACK[k]); },
    visibleToStudents: function (k) { return F.map[k] === true || (F.map[k] === undefined && !!FALLBACK[k]); },
    load: function () {
      if (!C() || !C().sb) return;
      C().sb.rpc("site_features").then(function (r) {
        if (r.error || !r.data) return;
        var m = {}; r.data.forEach(function (x) { m[x.key] = x.enabled; });
        F.map = m; F.loaded = true; DX.store.set("dx.features", m);
        if (DX.features.onChange) DX.features.onChange();
      }).catch(function () { });
    },
    render: render, onClick: onClick, leave: function () { }, qualityHtml: function () { return qualityHtml(); }
  };
  function repaint() { if ((location.hash || "") === "#features" && app) render(app); }
  var WORKSPACE_TABS = [
    ["features", "Feature switches"],
    ["activity", "Activity"],
    ["quality", "Question quality"],
    ["visitors", "Visitors"]
  ];
  function workspaceTabsHtml(active) {
    return '<nav class="admin-tabs" aria-label="Workspace sections">' + WORKSPACE_TABS.map(function (t) {
      return '<button type="button" class="admin-tab' + (active === t[0] ? " on" : "") + '" data-act="wtab" data-v="' + t[0] + '"' + (active === t[0] ? ' aria-current="page"' : "") + '>' + t[1] + '</button>';
    }).join("") + '</nav>';
  }
  function workspaceTabBody(tab) {
    if (tab === "features") {
      var switches = '<section class="stack">' + LIST.map(function (x) {
        var on = F.map[x[0]] === true || (F.map[x[0]] === undefined && !!FALLBACK[x[0]]);
        return '<article class="card"><h2>' + esc(x[1]) + '</h2><p>' + esc(x[2]) + '</p><p><b>' + (on ? "Shown to students" : "Hidden from students") + '</b></p><button class="btn ' + (on ? "ghost" : "primary") + '" data-act="set" data-key="' + x[0] + '" data-on="' + (on ? "0" : "1") + '"' + (F.busy ? " disabled" : "") + '>' + (on ? "Hide" : "Show to students") + '</button></article>';
      }).join("") + '</section>';
      return switches + settingsHtml() + '<p class="hint">Practice, Hall mode, Leaderboards, accounts, How to start, Feedback and About are always on.</p>';
    }
    if (tab === "activity") return activityHtml();
    if (tab === "quality") return qualityHtml();
    if (tab === "visitors") return visitsHtml();
    return "";
  }
  function render(a) {
    app = a;
    if (!isAdmin()) { a.innerHTML = '<div class="wrap stack"><h1>Not available</h1><p class="lede">This page is for the admin.</p></div>'; return; }
    if (WORKSPACE_TABS.every(function (t) { return t[0] !== F.tab; })) F.tab = "features";
    a.innerHTML = '<div class="wrap stack admin-workspace"><header><p class="eyebrow">Admin workspace</p><h1>Features, analytics and quality</h1><p class="lede">Manage what students can see, understand how DxDrill is being used, and spot content that needs review.</p></header>' +
      (F.err ? '<p class="note bad" role="alert">' + esc(F.err) + '</p>' : "") +
      workspaceTabsHtml(F.tab) + workspaceTabBody(F.tab) +
      '<p class="hint">Members, question reports and incidents live on the <a href="#account">account page</a>; student feedback on the <a href="#feedback">feedback page</a>.</p></div>';
  }
  /* Activity: who answers a lot, and which topics students are finishing. Real data from the answers table; admin accounts are left out. */
  function topicMap() {
    var m = {}; (DX.questions || []).forEach(function (q) { (m[q.topic] = m[q.topic] || []).push(String(q.id)); });
    return m;
  }
  function activityHtml() {
    var sb = C().sb;
    if (F.act === undefined) {
      F.act = null;
      Promise.all([sb.rpc("admin_activity_summary"), sb.rpc("admin_active_people", { p_days: 7, p_limit: 20 }), sb.rpc("admin_topic_coverage", { p_map: topicMap() }), sb.rpc("admin_missed_questions", { p_days: 30, p_min: 5, p_limit: 15 }), sb.rpc("admin_tf_active_people", { p_days: 7, p_limit: 20 }), sb.rpc("admin_tf_topic_activity", { p_days: 30 })]).then(function (r) {
        F.act = (r[0].error || r[1].error || r[2].error || r[4].error || r[5].error) ? { err: true } : {
          sum: (r[0].data || [])[0] || {}, people: r[1].data || [], topics: r[2].data || [],
          missed: r[3].error ? null : (r[3].data || []), tfpeople: r[4].data || [], tftopics: r[5].data || []
        };
        repaint();
      }, function () { F.act = { err: true }; repaint(); });
    }
    var a = F.act;
    if (!a) return '<section class="section stack"><h2>Activity</h2>' + DX.loadingHtml("Loading activity", "Gathering recent participation data…", 3) + '</section>';
    if (a.err) return '<section class="section stack"><h2>Activity</h2><p class="note bad">Run supabase/update-20.sql in Supabase first.</p></section>';
    var s = a.sum, ppl = a.people.map(function (x) {
      return '<tr><td>' + esc(x.display_name || "?") + '</td><td>' + esc(x.class_id || "") + '</td><td class="n">' + x.answers + '</td><td class="n">' + x.distinct_questions + '</td><td class="n">' + x.repeat_pct + '%</td></tr>'; }).join("");
    var shown = F.actAll ? a.topics : a.topics.slice(0, 12);
    var tfp = a.tfpeople.map(function (x) {
      return '<tr><td>' + esc(x.display_name || "?") + '</td><td>' + esc(x.class_id || "") + '</td><td class="n">' + x.stems_attempted + '</td><td class="n">' + x.stems_completed + '</td><td class="n">' + x.statements + '</td><td class="n">' + x.accuracy + '%</td></tr>';
    }).join("");
    var tft = a.tftopics.map(function (x) {
      var t = DX.topicById && DX.topicById[x.topic]; var nm = t ? t.name : x.topic;
      return '<tr><td>' + esc(nm) + '</td><td class="n">' + x.people + '</td><td class="n">' + x.stems_attempted + '</td><td class="n">' + x.statements + '</td><td class="n">' + (x.accuracy == null ? "-" : x.accuracy + "%") + '</td></tr>';
    }).join("");
    var tps = shown.map(function (x) {
      var t = DX.topicById && DX.topicById[x.topic]; var nm = t ? t.name : x.topic;
      return '<tr><td>' + esc(nm) + '</td><td class="n">' + x.questions + '</td><td class="n">' + x.people + '</td><td class="n">' + x.finished + '</td><td class="n">' + x.answers + '</td><td class="n">' + (x.accuracy == null ? "-" : x.accuracy + "%") + '</td></tr>'; }).join("");
    var qById = null;
    function missedHtml(list) {
      if (list === null) return '<p class="hint">Run supabase/update-19.sql to see the questions students miss most.</p>';
      if (!qById) { qById = {}; (DX.questions || []).forEach(function (q) { qById[String(q.id)] = q; }); }
      var rows = list.map(function (x) {
        var q = qById[x.question_id], t = q && DX.topicById[q.topic];
        var txt = q ? String(q.q || "") : "(question no longer in the bank)";
        return '<tr><td class="n">' + x.right_pct + '%</td><td class="n">' + x.answers + '</td><td class="n">' + x.people + '</td><td>' + esc(t ? t.name : "") + '</td><td>' + esc(txt.length > 110 ? txt.slice(0, 107) + "…" : txt) + '<br><small class="muted">' + esc(x.question_id) + '</small></td></tr>';
      }).join("");
      return '<h3>Most-missed questions, last 30 days</h3><p class="hint">Questions with at least 5 answers, lowest percentage right first. A very low number can mean the question is hard, or that it is wrong or unclear. Read it before you add more on that topic.</p>' +
        (rows ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th class="n">Right</th><th class="n">Answers</th><th class="n">People</th><th>Topic</th><th>Question</th></tr></thead><tbody>' + rows + '</tbody></table></div>' : '<p class="muted">No question has 5 answers yet.</p>');
    }
    return '<section class="section stack" id="admin-activity"><div class="admin-section-head"><div><h2>Activity and learning analytics</h2><p class="hint">Signed-in activity only; offline practice without an account remains on the device. Admin accounts are excluded.</p></div><div class="row tight"><button class="btn ghost small" data-act="refall">Refresh dashboard</button><button class="btn small" data-act="export-activity">Export activity CSV</button></div></div><p class="hint">Exports include learner names and class details. Keep downloaded files private and share them only with authorised reviewers.</p>' +
      '<div class="statrow admin-kpis"><div class="stat"><b>' + (s.answers_today || 0).toLocaleString() + '</b><span>Responses today</span></div><div class="stat"><b>' + (s.people_today || 0).toLocaleString() + '</b><span>Active learners today</span></div><div class="stat"><b>' + (s.answers_7d || 0).toLocaleString() + '</b><span>Responses · 7 days</span></div><div class="stat"><b>' + (s.people_7d || 0).toLocaleString() + '</b><span>Active learners · 7 days</span></div></div>' +
      '<p class="hint">MCQ and True/False totals are combined in the response cards. Detailed breakdowns follow below.</p>' +
      '<p class="hint">MCQ answers today: <b>' + (s.mcq_answers_today || 0) + '</b> · T/F statements today: <b>' + (s.tf_statements_today || 0) + '</b> across <b>' + (s.tf_stems_today || 0) + '</b> stem attempts. In 7 days: <b>' + (s.tf_statements_7d || 0) + '</b> T/F statements across <b>' + (s.tf_stems_7d || 0) + '</b> stem attempts; accuracy <b>' + (s.tf_accuracy_7d == null ? "-" : s.tf_accuracy_7d + "%") + '</b>.</p>' +
      '<h3>Most active in MCQ practice, last 7 days</h3><p class="hint">Repeat % is the share of a person\u2019s answers that were questions they had already answered. A high number means they are running out of fresh questions.</p>' +
      (ppl ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Name</th><th>Class</th><th class="n">Answers</th><th class="n">Different questions</th><th class="n">Repeat</th></tr></thead><tbody>' + ppl + '</tbody></table></div>' : '<p class="muted">No answers yet.</p>') +
      '<h3>True/False participation, last 7 days</h3><p class="hint">A stem attempt is counted once when at least one statement is answered. Fully answered stems have no blanks. Accuracy is based on individual statements, not stems.</p>' +
      (tfp ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Name</th><th>Class</th><th class="n">Stems tried</th><th class="n">Fully answered</th><th class="n">Statements</th><th class="n">Accuracy</th></tr></thead><tbody>' + tfp + '</tbody></table></div>' : '<p class="muted">No True/False activity yet.</p>') +
      '<h3>True/False activity by topic, last 30 days</h3>' +
      (tft ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Topic</th><th class="n">People</th><th class="n">Stems tried</th><th class="n">Statements</th><th class="n">Accuracy</th></tr></thead><tbody>' + tft + '</tbody></table></div>' : '<p class="muted">No True/False activity yet.</p>') +
      '<h3>Topics students are finishing</h3><p class="hint">Finished = people who have answered at least 80% of that topic\u2019s questions. Write new questions for the topics at the top first.</p>' +
      (tps ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Topic</th><th class="n">Questions</th><th class="n">People</th><th class="n">Finished</th><th class="n">Answers</th><th class="n">Right</th></tr></thead><tbody>' + tps + '</tbody></table></div>' : '<p class="muted">Nothing yet.</p>') +
      (!F.actAll && a.topics.length > 12 ? '<div class="row tight"><button class="btn ghost small" data-act="allsubj">Show all ' + a.topics.length + ' topics</button></div>' : "") +
      missedHtml(a.missed) +
      '<div class="row tight"><button class="btn ghost small" data-act="refact">Refresh</button></div></section>';
  }
  /* ---------- question quality check (runs locally on the loaded question bank) ---------- */
  var QLABEL = { long: "Correct option is much longer than the others", weak: "A wrong option is very short next to the correct one", leak: "The question text contains the answer", stem: "Looks like an explanation inside the question", aota: "Uses all/none of the above", dup: "Two options are the same" };
  function avg(a) { return a.length ? a.reduce(function (x, y) { return x + y; }, 0) / a.length : 0; }
  function qflags(q) {
    var fl = [];
    if (!q.options || q.options.length < 2 || typeof q.answer !== "number" || q.options[q.answer] == null) return { fl: fl, longest: false, ok: false };
    var opts = q.options.map(String), L = opts.map(function (o) { return o.trim().length; }), c = L[q.answer];
    var others = L.filter(function (x, i) { return i !== q.answer; }), mean = avg(others), max = Math.max.apply(null, others), min = Math.min.apply(null, others);
    var longest = c > max;
    if (longest && c >= 1.35 * mean && c - mean >= 12) fl.push("long");
    if (!longest && min < 0.35 * c && c >= 30) fl.push("weak");
    var ans = opts[q.answer].trim().toLowerCase(), stem = String(q.q || "").toLowerCase();
    if (ans.length >= 10 && stem.indexOf(ans) > -1) fl.push("leak");
    if (/\b(explanation|rationale|answer|note)\s*:/i.test(q.q || "") || String(q.q || "").length > 380) fl.push("stem");
    if (opts.some(function (o) { return /\b(all|none) of the above\b|\bboth [a-d] and [a-d]\b/i.test(o); })) fl.push("aota");
    var seen = {}, dup = false;
    opts.forEach(function (o) { var k = o.trim().toLowerCase(); if (seen[k]) dup = true; seen[k] = 1; });
    if (dup) fl.push("dup");
    return { fl: fl, longest: longest, ok: true };
  }
  function qualityHtml() {
    var qs = DX.questions || [], tf = DX.tfStems || [];
    if (!qs.length) return "";
    var cacheKey = qs.length + ":" + tf.length;
    if (!F.qual || F.qual.key !== cacheKey) {
      var files = {}, flagged = [], tot = 0, lng = 0;
      qs.forEach(function (q) {
        var r = qflags(q); if (!r.ok) return;
        tot++; if (r.longest) lng++;
        var f = files[q.file || "?"] = files[q.file || "?"] || { n: 0, lng: 0 }; f.n++; if (r.longest) f.lng++;
        if (r.fl.length) flagged.push({ q: q, fl: r.fl });
      });
      var tfBad = tf.filter(function (s) { var t = s.items.filter(function (x) { return x.answer; }).length; return t === 0 || t === s.items.length; }).length;
      F.qual = { key: cacheKey, tot: tot, lng: lng, files: files, flagged: flagged, tfBad: tfBad };
    }
    var Q = F.qual, pct = Q.tot ? Math.round(100 * Q.lng / Q.tot) : 0;
    var fileRows = Object.keys(Q.files).map(function (k) { var f = Q.files[k]; return { k: k, n: f.n, p: Math.round(100 * f.lng / f.n) }; })
      .filter(function (x) { return x.n >= 8; }).sort(function (a, b) { return b.p - a.p; }).slice(0, 10)
      .map(function (x) { return '<tr><td>' + esc(x.k) + '</td><td class="n">' + x.n + '</td><td class="n"><b' + (x.p >= 45 ? ' style="color:var(--bad,#b3261e)"' : "") + '>' + x.p + '%</b></td></tr>'; }).join("");
    var shown = Q.flagged.slice(0, F.qualAll ? 500 : 40).map(function (x) {
      var q = String(x.q.q || ""), id = String(x.q.id);
      return '<tr><td><button type="button" class="btn ghost small" data-act="review-question" data-id="' + esc(id) + '" aria-label="Review question ' + esc(id) + '">' + esc(id) + '</button></td><td>' + x.fl.map(function (k) { return '<span class="chip">' + esc(QLABEL[k]) + '</span>'; }).join(" ") + '</td><td>' + esc(q.length > 110 ? q.slice(0, 110) + "…" : q) + '</td></tr>';
    }).join("");
    var selected = F.reviewId && Q.flagged.find(function (x) { return String(x.q.id) === String(F.reviewId); });
    var reviewHtml = "";
    if (selected) {
      var rq = selected.q, letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
      var optsHtml = (rq.options || []).map(function (o, i) {
        var correct = i === rq.answer;
        return '<li style="padding:10px 12px;margin:6px 0;border:1px solid ' + (correct ? 'var(--good,#287a45)' : 'var(--line,rgba(127,127,127,.25))') + ';border-radius:10px;' + (correct ? 'background:rgba(40,122,69,.08);' : '') + '"><b>' + letters.charAt(i) + '.</b> ' + esc(o) + (correct ? ' <span class="chip">Correct answer</span>' : '') + '</li>';
      }).join("");
      reviewHtml = '<div role="presentation" data-act="review-backdrop" style="position:fixed;inset:0;z-index:1000;background:rgba(0,0,0,.58);display:flex;align-items:center;justify-content:center;padding:16px;overflow:auto;">' +
        '<section role="dialog" aria-modal="true" aria-labelledby="quality-review-title" class="card stack" style="width:min(760px,100%);max-height:90vh;overflow:auto;background:var(--surface,Canvas);color:var(--text,CanvasText);padding:20px;">' +
        '<div class="row" style="align-items:center;justify-content:space-between;gap:12px;"><div><p class="eyebrow">Question review</p><h2 id="quality-review-title">' + esc(String(rq.id)) + '</h2></div><button type="button" class="btn ghost small" data-act="close-review" aria-label="Close question review">Close</button></div>' +
        '<p class="hint">' + esc(rq.file || "Source file unavailable") + (rq.sub ? ' · ' + esc(rq.sub) : '') + (rq.level != null ? ' · Level ' + esc(String(rq.level)) : '') + '</p>' +
        (rq.image && DX.qImg ? DX.qImg(rq, "review") : "") +
        '<h3>Question</h3><p>' + esc(rq.q || "") + '</p><h3>Options</h3><ol style="list-style:none;padding:0;margin:0;">' + optsHtml + '</ol>' +
        '<h3>Explanation</h3><p>' + esc(rq.explain || "No explanation is recorded for this question.") + '</p>' +
        (rq.verified === false ? '<p class="note">This question is not marked as verified in the source data.</p>' : '') +
        (rq.open && rq.open.q ? '<details><summary>Related open-ended prompt</summary><p>' + esc(rq.open.q) + '</p>' + (rq.open.accept && rq.open.accept.length ? '<p><b>Accepted answers:</b> ' + esc(rq.open.accept.join("; ")) + '</p>' : '') + '</details>' : '') +
        '<div class="row tight"><button type="button" class="btn primary" data-act="close-review">Done</button></div></section></div>';
    }
    return '<section class="section stack" id="admin-quality"><div class="admin-section-head"><div><h2>Question quality check</h2><p class="hint">Automated flags are review prompts, not proof of medical inaccuracy.</p></div><span class="chip">' + Q.flagged.length + ' flagged</span></div>' +
      '<p class="hint">Checks every loaded multiple-choice question for patterns that can make an answer easy to guess. It runs in this browser; nothing is sent anywhere. Treat flags as review prompts, not proof that a question is wrong.</p>' +
      '<p>The correct option is the <b>longest</b> in <b>' + pct + '%</b> of ' + Q.tot + ' eligible questions. With four evenly written options that would be about 25%; a higher rate may indicate a pattern worth reviewing.</p>' +
      (fileRows ? '<h3>Files where the correct option is most often the longest</h3><div style="overflow-x:auto"><table class="lvt"><thead><tr><th>File</th><th class="n">Questions</th><th class="n">Longest is correct</th></tr></thead><tbody>' + fileRows + '</tbody></table></div>' : "") +
      '<h3>' + Q.flagged.length + ' question' + (Q.flagged.length === 1 ? "" : "s") + ' to review</h3>' +
      (Q.flagged.length ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Id</th><th>Why</th><th>Question</th></tr></thead><tbody>' + shown + '</tbody></table></div>' +
        '<div class="row tight">' + (Q.flagged.length > 40 && !F.qualAll ? '<button class="btn ghost small" data-act="qualall">Show more</button>' : "") + '<button class="btn ghost small" data-act="copyflag">Copy the ids</button></div>' : '<p class="muted">Nothing flagged in the loaded questions.</p>') +
      (Q.tfBad ? '<p class="note bad">' + Q.tfBad + ' true/false stem' + (Q.tfBad === 1 ? ' has' : 's have') + ' only true or only false statements. Review their balance.</p>' : "") + reviewHtml + '</section>';
  }
  function pagesHtml(list) {
    if (list === null || list === undefined) return '<p class="hint">Run supabase/update-17.sql to see which pages people open.</p>';
    if (!list.length) return '<h3>Pages people open (last 14 days)</h3><p class="muted">Nothing recorded yet. This starts counting after update 17.</p>';
    return '<h3>Pages people open (last 14 days)</h3><p class="hint">Visitors = different phones or browsers. Opens = times the page was opened. Your own visits are left out.</p><div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Page</th><th class="n">Visitors</th><th class="n">Opens</th></tr></thead><tbody>' +
      list.map(function (x) { return '<tr><td>' + esc(String(x.page).charAt(0).toUpperCase() + String(x.page).slice(1)) + '</td><td class="n">' + x.visitors + '</td><td class="n">' + x.loads + '</td></tr>'; }).join("") + '</tbody></table></div>';
  }
  function visitsHtml() {
    if (F.visits === undefined) {
      F.visits = null;
      Promise.all([C().sb.rpc("admin_visit_totals"), C().sb.rpc("admin_visits", { p_days: 14 }), C().sb.rpc("admin_pages", { p_days: 14 })]).then(function (r) {
        if (r[0].error || r[1].error) { F.visits = { err: true }; } else { F.visits = { tot: (r[0].data || [])[0] || {}, days: r[1].data || [], pages: r[2].error ? null : (r[2].data || []) }; }
        repaint();
      }, function () { F.visits = { err: true }; repaint(); });
    }
    var v = F.visits;
    if (!v) return '<section class="section stack"><h2>Visitors</h2>' + DX.loadingHtml("Loading visitor statistics", "Retrieving recent page visits…", 3) + '</section>';
    if (v.err) return '<section class="section stack"><h2>Visitors</h2><p class="note bad">Run supabase/update-13.sql in Supabase first.</p></section>';
    var t = v.tot, rows = v.days.map(function (d) { return '<tr><td>' + esc(d.day) + '</td><td class="n">' + d.visitors + '</td><td class="n">' + d.signed_in + '</td><td class="n">' + d.hits + '</td></tr>'; }).join("");
    return '<section class="section stack" id="admin-visitors"><div class="admin-section-head"><div><h2>Visitors and page usage</h2><p class="hint">Each phone or browser counts once per day, signed in or not. The same person on two devices counts twice, and your own visits are left out. Counts start from the day you run update 13.</p></div><div class="row tight"><button class="btn ghost small" data-act="refvisits">Refresh</button><button class="btn small" data-act="export-visits">Export visitors CSV</button></div></div>' +
      '<p><b>' + (t.today || 0) + '</b> today · <b>' + (t.week || 0) + '</b> in 7 days · <b>' + (t.month || 0) + '</b> in 30 days (<b>' + (t.signed_month || 0) + '</b> of them signed in at some point)</p>' +
      (rows ? '<div style="overflow-x:auto"><table class="lvt"><thead><tr><th>Day</th><th class="n">Visitors</th><th class="n">Signed in</th><th class="n">Page loads</th></tr></thead><tbody>' + rows + '</tbody></table></div>' : '<p class="muted">No visits recorded yet.</p>') +
      pagesHtml(v.pages) +
      '</section>';
  }
  function settingsHtml() {
    if (F.settings === null) { F.settings = {}; C().sb.rpc("admin_site_settings").then(function (r) { if (!r.error && r.data) { r.data.forEach(function (x) { F.settings[x.key] = x.val; }); F.settings.__ok = true; repaint(); } }); }
    if (!F.settings.__ok) return "";
    return '<section class="section stack"><h2>Platform settings</h2><p class="hint">Adjust friend-room limits and choose the calendar year used by Annual Wrapped.</p>' +
      SETTINGS.map(function (s) { return '<div class="field"><label class="label" for="st-' + s[0] + '">' + esc(s[1]) + '</label><input type="number" id="st-' + s[0] + '" min="' + (s[0] === "wrapped_year" ? 2026 : 1) + '" max="' + s[2] + '" value="' + esc(F.settings[s[0]]) + '"></div>'; }).join("") +
      '<div class="row tight"><button class="btn primary" data-act="savesettings"' + (F.busy ? " disabled" : "") + '>Save settings</button></div>' + (F.saved ? '<p class="note" role="status">' + esc(F.saved) + '</p>' : "") + '</section>';
  }
  function csvCell(value) {
    var v = value == null ? "" : String(value);
    if (/^\s*[-=+@\t]/.test(v)) v = "'" + v;
    return '"' + v.replace(/"/g, '""') + '"';
  }
  function downloadCsv(filename, rows) {
    if (!rows || !rows.length) { F.err = "There is no loaded data to export yet."; repaint(); return; }
    var csv = "\uFEFF" + rows.map(function (row) { return row.map(csvCell).join(","); }).join("\r\n");
    var blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
    var url = URL.createObjectURL(blob), a = document.createElement("a");
    a.href = url; a.download = filename; document.body.appendChild(a); a.click(); a.remove();
    setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
  }
  function exportActivity() {
    var a = F.act; if (!a || a.err) return;
    var rows = [["Dataset","Name or topic","Class","Responses or answers","Distinct questions or people","Additional detail","Accuracy / right %"]];
    rows.push(["Summary","Today","",""+(a.sum.answers_today||0),""+(a.sum.people_today||0),"Active learners today",""]);
    rows.push(["Summary","Last 7 days","",""+(a.sum.answers_7d||0),""+(a.sum.people_7d||0),"Active learners in 7 days",""]);
    a.people.forEach(function(x){rows.push(["MCQ learner",x.display_name,x.class_id,x.answers,x.distinct_questions,"Repeat "+x.repeat_pct+"%",""]);});
    a.tfpeople.forEach(function(x){rows.push(["True/False learner",x.display_name,x.class_id,x.statements,x.stems_attempted,"Fully completed stems "+x.stems_completed,x.accuracy]);});
    a.topics.forEach(function(x){var t=DX.topicById&&DX.topicById[x.topic];rows.push(["MCQ topic",t?t.name:x.topic,"",x.answers,x.people,"Finished "+x.finished+" / "+x.questions+" questions",x.accuracy]);});
    a.tftopics.forEach(function(x){var t=DX.topicById&&DX.topicById[x.topic];rows.push(["True/False topic",t?t.name:x.topic,"",x.statements,x.people,"Stems attempted "+x.stems_attempted,x.accuracy]);});
    (a.missed||[]).forEach(function(x){rows.push(["Most-missed question",x.question_id,"",x.answers,x.people,"Right answers",x.right_pct]);});
    downloadCsv("dxdrill-activity-"+new Date().toISOString().slice(0,10)+".csv",rows);
  }
  function exportVisits() {
    var v=F.visits;if(!v||v.err)return;
    var rows=[["Dataset","Date or page","Visitors","Signed in","Page loads"]];
    rows.push(["Summary","Today",v.tot.today||0,"",""]);
    rows.push(["Summary","Last 7 days",v.tot.week||0,"",""]);
    rows.push(["Summary","Last 30 days",v.tot.month||0,v.tot.signed_month||0,""]);
    (v.days||[]).forEach(function(x){rows.push(["Daily",x.day,x.visitors,x.signed_in,x.hits]);});
    (v.pages||[]).forEach(function(x){rows.push(["Page",x.page,x.visitors,"",x.loads]);});
    downloadCsv("dxdrill-visitors-"+new Date().toISOString().slice(0,10)+".csv",rows);
  }
  function onClick(e) {
    var exa = e.target.closest ? e.target.closest("[data-act='export-activity']") : null;
    if (exa) { exportActivity(); return; }
    var exv = e.target.closest ? e.target.closest("[data-act='export-visits']") : null;
    if (exv) { exportVisits(); return; }
    if (e.target.closest && e.target.closest("[data-act='refall']")) { F.act = undefined; F.visits = undefined; repaint(); return; }
    var wtab = e.target.closest ? e.target.closest("[data-act='wtab']") : null;
    if (wtab) { F.tab = wtab.getAttribute("data-v") || "features"; repaint(); return; }
    var sv = e.target.closest ? e.target.closest("[data-act='savesettings']") : null;
    if (sv) {
      var changes = SETTINGS.map(function (s) { var el = document.getElementById("st-" + s[0]); return { setting: s, value: parseInt(el && el.value, 10) }; });
      F.busy = true; F.saved = ""; F.err = ""; repaint();
      Promise.all(changes.map(function (x) { var s = x.setting, v = x.value; if (!v) return null; return C().sb.rpc("admin_set_setting", { p_key: s[0], p_val: v }).then(function (r) { if (r.error) throw r.error; F.settings[s[0]] = Math.min(v, s[2]); }); }))
        .then(function () { F.busy = false; F.saved = "Saved."; if (DX.toast) DX.toast("Settings saved.", "success"); repaint(); })
        .catch(function () { F.busy = false; F.err = "Settings were not saved. Check the values and make sure the required database updates have been applied."; if (DX.toast) DX.toast(F.err, "error"); repaint(); });
      return;
    }
    var reviewBtn = e.target.closest ? e.target.closest("[data-act='review-question']") : null;
    if (reviewBtn) { F.reviewId = reviewBtn.getAttribute("data-id"); repaint(); return; }
    if (e.target.closest && (e.target.closest("[data-act='close-review']") || e.target.closest("[data-act='review-backdrop']") === e.target)) { F.reviewId = null; repaint(); return; }
    if (e.target.closest && e.target.closest("[data-act='qualall']")) { F.qualAll = true; repaint(); return; }
    var cf = e.target.closest ? e.target.closest("[data-act='copyflag']") : null;
    if (cf && F.qual) {
      var txt = F.qual.flagged.map(function (x) { return x.q.id; }).join("\n");
      var done = function () { cf.textContent = "Copied"; };
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(txt).then(done, function () { window.prompt("Copy these ids:", txt); });
      else window.prompt("Copy these ids:", txt);
      return;
    }
    if (e.target.closest && e.target.closest("[data-act='refact']")) { F.act = undefined; repaint(); return; }
    if (e.target.closest && e.target.closest("[data-act='allsubj']")) { F.actAll = true; repaint(); return; }
    if (e.target.closest && e.target.closest("[data-act='refvisits']")) { F.visits = undefined; repaint(); return; }
    var t = e.target.closest ? e.target.closest("[data-act='set']") : null; if (!t) return;
    var key = t.getAttribute("data-key"), on = t.getAttribute("data-on") === "1";
    F.busy = true; F.err = ""; repaint();
    C().sb.rpc("admin_set_feature", { p_key: key, p_on: on }).then(function (r) {
      if (r.error) throw r.error; F.map[key] = on; DX.store.set("dx.features", F.map); F.busy = false; if (DX.toast) DX.toast("Feature " + (on ? "enabled" : "disabled") + ".", "success"); repaint(); if (DX.features.onChange) DX.features.onChange();
    }).catch(function (er) {
      F.busy = false; F.err = /schema cache|does not exist|site_features|admin_set_feature/i.test((er && er.message) || "") ? "Run supabase/update-9.sql in Supabase first." : "That did not save. Try again."; if (DX.toast) DX.toast(F.err, "error"); repaint();
    });
  }
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape" && F.reviewId) { F.reviewId = null; repaint(); }
  });
})();
