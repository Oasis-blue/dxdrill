/* Timed examination engine: configurable subject, topic, paper length and distribution. */
(function () {
  var DX = window.DX, esc = DX.esc, app = null;
  var KEY = "dx.exam.active", HISTORY = "dx.exam.history", CONFIG = "dx.exam.config", TRACKER_KEY = "dx.exam.trackerContext";
  var PRESETS = {
    basic: { label: "Basic sciences", subjects: ["anatomy", "physiology", "biochemistry"] },
    preclinical: { label: "Preclinical", subjects: ["anatomy", "physiology", "biochemistry", "behavioural", "pharmacology", "pathology"] },
    clinical: { label: "Clinical sciences", subjects: ["medicine", "surgery", "obgyn", "paediatrics", "psychiatry", "community", "family", "radiology", "ethics"] },
    full: { label: "Full curriculum", subjects: null }
  };
  var allSubjects = function () { return (DX.curriculum && DX.curriculum.subjects || []).map(function (s) { return s.id; }); };
  function defaultConfig() { return { subjects: allSubjects(), topics: [], count: 20, customCount: false, seconds: 90, distribution: "balanced", preset: "full", questionType: "mixed" }; }
  function readConfig() {
    var c = DX.store.get(CONFIG, null), d = defaultConfig();
    if (!c || typeof c !== "object") return d;
    d.subjects = Array.isArray(c.subjects) ? c.subjects.filter(function (id) { return allSubjects().indexOf(id) > -1; }) : d.subjects;
    d.topics = Array.isArray(c.topics) ? c.topics.filter(function (id) { return !!DX.topicById[id]; }) : [];
    d.count = c.count === "all" ? "all" : Math.max(1, Math.min(200, Number(c.count) || 20));
    d.customCount = !!c.customCount;
    d.seconds = [60, 75, 90, 120].indexOf(Number(c.seconds)) > -1 ? Number(c.seconds) : 90;
    d.distribution = c.distribution === "random" ? "random" : "balanced";
    d.questionType = ["mcq", "tf", "mixed"].indexOf(c.questionType) > -1 ? c.questionType : "mixed";
    d.preset = c.preset || "custom";
    return d;
  }
  var E = { run: null, timer: null, lastSecond: -1, config: null, openSubjects: [], historyMode: false, trackerContext: DX.store.get(TRACKER_KEY, null) };
  function fmt(seconds) {
    seconds = Math.max(0, Math.floor(seconds));
    var h = Math.floor(seconds / 3600), m = Math.floor((seconds % 3600) / 60), s = seconds % 60;
    return (h ? String(h).padStart(2, "0") + ":" : "") + String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
  }
  function byId() {
    var map = {};
    (DX.questions || []).forEach(function (q) {
      if (q && q.id && Array.isArray(q.options) && q.options.length >= 2 && Number.isInteger(q.answer) && q.answer >= 0 && q.answer < q.options.length) map["mcq:" + q.id] = q;
    });
    (DX.tfStems || []).forEach(function (q) {
      if (q && q.id && Array.isArray(q.items) && q.items.length >= 4 && q.items.length <= 5 && q.items.every(function (x) { return x && typeof x.answer === "boolean"; })) map["tf:" + q.id] = q;
    });
    return map;
  }
  function itemKey(q) { return (q.type === "tf" ? "tf:" : "mcq:") + q.id; }
  function isTF(q) { return !!(q && (q.type === "tf" || Array.isArray(q.items))); }
  function history() { var h = DX.store.get(HISTORY, []); return Array.isArray(h) ? h : []; }
  function clearTimer() { if (E.timer) clearInterval(E.timer); E.timer = null; }
  function saveConfig() { DX.store.set(CONFIG, E.config); }
  function save() {
    if (!E.run || E.run.done) { DX.store.set(KEY, null); return; }
    DX.store.set(KEY, { startedAt: E.run.startedAt, deadline: E.run.deadline, index: E.run.index, config: E.run.config, trackerContext: E.trackerContext,
      items: E.run.items.map(function (x) { return { id: x.q.id, key: itemKey(x.q), order: x.order, pick: x.pick, flagged: x.flagged }; }) });
  }
  function restore() {
    if (E.run) return true;
    var saved = DX.store.get(KEY, null);
    if (!saved || !Array.isArray(saved.items) || !saved.items.length) return false;
    var map = byId(), items = [];
    for (var i = 0; i < saved.items.length; i++) {
      var x = saved.items[i], q = map[x.key || ("mcq:" + x.id)];
      if (!q) { DX.store.set(KEY, null); return false; }
      if (isTF(q)) {
        if (x.pick !== null && x.pick !== undefined && (typeof x.pick !== "object" || Array.isArray(x.pick))) { DX.store.set(KEY, null); return false; }
        var tfPick = x.pick && typeof x.pick === "object" ? x.pick : {};
        Object.keys(tfPick).forEach(function (k) { if (!/^\d+$/.test(k) || Number(k) >= q.items.length || ["t", "f"].indexOf(tfPick[k]) < 0) delete tfPick[k]; });
        items.push({ q: q, order: q.items.map(function (_, n) { return n; }), pick: tfPick, flagged: !!x.flagged });
      } else {
        if (!Array.isArray(x.order) || x.order.length !== q.options.length) { DX.store.set(KEY, null); return false; }
        var seen = {};
        for (var j = 0; j < x.order.length; j++) { var n = x.order[j]; if (!Number.isInteger(n) || n < 0 || n >= q.options.length || seen[n]) { DX.store.set(KEY, null); return false; } seen[n] = true; }
        if (x.pick !== null && x.pick !== undefined && (!Number.isInteger(x.pick) || x.pick < 0 || x.pick >= q.options.length)) { DX.store.set(KEY, null); return false; }
        items.push({ q: q, order: x.order.slice(), pick: x.pick == null ? null : x.pick, flagged: !!x.flagged });
      }
    }
    var cfg = saved.config || defaultConfig();
    if (!cfg.label) cfg.label = scopeLabel(cfg);
    if (!cfg.distribution) cfg.distribution = "balanced";
    E.run = { items: items, index: Math.max(0, Math.min(items.length - 1, Number(saved.index) || 0)),
      startedAt: Number(saved.startedAt) || Date.now(), deadline: Number(saved.deadline) || Date.now(), config: cfg, done: false, resumed: true };
    E.trackerContext = saved.trackerContext || DX.store.get(TRACKER_KEY, null);
    return true;
  }
  function selectedPool(cfg) {
    var subjects = cfg.subjects || [], topics = cfg.topics || [], map = byId();
    return Object.keys(map).map(function (id) { return map[id]; }).filter(function (q) {
      return subjects.indexOf(q.subject) > -1 && (!topics.length || topics.indexOf(q.topic) > -1) &&
        (cfg.questionType === "mcq" ? !isTF(q) : cfg.questionType === "tf" ? isTF(q) : true);
    });
  }
  function groupedPool(pool) {
    var groups = {};
    pool.forEach(function (q) { (groups[q.topic] || (groups[q.topic] = [])).push(q); });
    Object.keys(groups).forEach(function (id) { groups[id] = DX.shuffle(groups[id]); });
    return groups;
  }
  function makePaper(pool, count, distribution, questionType) {
    var n = count === "all" ? pool.length : Math.min(pool.length, Number(count) || 20);
    var result;
    if (distribution !== "balanced") result = DX.shuffle(pool).slice(0, n);
    else {
      var groups = groupedPool(pool), keys = DX.shuffle(Object.keys(groups)); result = [];
      while (result.length < n) {
        var added = false;
        keys.forEach(function (key) { if (result.length < n && groups[key].length) { result.push(groups[key].pop()); added = true; } });
        if (!added) break;
      }
    }
    /* A mixed paper should contain both formats whenever both are available and the paper has room. */
    if (questionType === "mixed" && n >= 2) {
      var hasMCQ = result.some(function (q) { return !isTF(q); }), hasTF = result.some(isTF);
      if (!hasMCQ || !hasTF) {
        var missing = DX.shuffle(pool.filter(function (q) { return hasMCQ ? isTF(q) : !isTF(q); }));
        if (missing.length) result[result.length - 1] = missing[0];
      }
    }
    return result;
  }
  function scopeLabel(cfg) {
    var subjects = DX.curriculum.subjects.filter(function (s) { return cfg.subjects.indexOf(s.id) > -1; });
    var names = subjects.map(function (s) { return s.name; });
    if (cfg.topics.length) return cfg.topics.length + " selected topics · " + names.join(", ");
    if (subjects.length === allSubjects().length) return "Full curriculum";
    return names.join(", ");
  }
  function start() {
    var cfg = E.config, pool = selectedPool(cfg);
    var requested = cfg.count === "all" ? pool.length : Number(cfg.count);
    if (!pool.length || !Number.isInteger(requested) || requested < 1 || requested > pool.length || (cfg.customCount && !Number.isInteger(Number(cfg.count)))) return;
    var qs = makePaper(pool, cfg.count, cfg.distribution, cfg.questionType);
    if (!qs.length) return;
    var duration = qs.reduce(function (sum, q) { return sum + (isTF(q) ? q.items.length : 1) * cfg.seconds * 1000; }, 0);
    E.run = { items: qs.map(function (q) { return { q: q, order: isTF(q) ? q.items.map(function (_, i) { return i; }) : DX.optOrder(q.options), pick: isTF(q) ? {} : null, flagged: false }; }),
      index: 0, startedAt: Date.now(), deadline: Date.now() + duration, duration: duration,
      config: { subjects: cfg.subjects.slice(), topics: cfg.topics.slice(), count: cfg.count, seconds: cfg.seconds, distribution: cfg.distribution, questionType: cfg.questionType, label: scopeLabel(cfg) },
      done: false, resumed: false };
    save(); startTimer(); render();
  }
  function startTimer() {
    clearTimer();
    if (!E.run || E.run.done) return;
    tick(); E.timer = setInterval(tick, 500);
  }
  function tick() {
    if (!E.run || E.run.done) return;
    var left = Math.max(0, Math.ceil((E.run.deadline - Date.now()) / 1000));
    var node = document.getElementById("exam-clock");
    if (node && E.lastSecond !== left) { node.textContent = fmt(left); node.classList.toggle("urgent", left <= 60); E.lastSecond = left; }
    if (left <= 0) finish(true);
  }
  function summary() {
    var r = E.run, right = 0, answered = 0, flagged = 0, total = 0, net = 0, mcq = 0, tfStatements = 0;
    r.items.forEach(function (x) {
      if (isTF(x.q)) {
        x.q.items.forEach(function (st, i) { total++; tfStatements++; var p = x.pick && x.pick[i]; if (p) { answered++; if ((p === "t") === st.answer) { right++; net++; } else net--; } });
      } else { total++; mcq++; if (x.pick !== null) { answered++; if (x.pick === x.q.answer) { right++; net++; } else { net -= 1 / 3; } } }
      if (x.flagged) flagged++;
    });
    return { right: right, answered: answered, flagged: flagged, total: total, percent: total ? Math.max(0, Math.round(100 * right / total)) : 0, net: net, mcq: mcq, tfStatements: tfStatements, paperItems: r.items.length };
  }
  function finish(auto) {
    if (!E.run || E.run.done) return;
    clearTimer(); var r = E.run, s = summary(), duration = Math.max(0, Math.min(r.duration || (r.deadline - r.startedAt), Math.floor((Date.now() - r.startedAt) / 1000) * 1000));
    r.done = true; r.autoSubmitted = !!auto; r.finishedAt = Date.now(); r.summary = s;
    /* Exam answers use the same cloud activity pipeline as ordinary practice.
       The run start time is stable across a resumed exam, so a T/F stem is only
       submitted once for this exam even if the finish handler is retried. */
    var mcqAnswers = r.items.filter(function (x) {
      return !isTF(x.q) && x.pick !== null;
    }).map(function (x) { return { id: x.q.id, ok: x.pick === x.q.answer }; });
    DX.record(mcqAnswers);
    if (DX.cloud && DX.cloud.submit && mcqAnswers.length) DX.cloud.submit(mcqAnswers);

    if (DX.cloud && DX.cloud.submitTF) {
      var examAttemptId = "exam-" + Number(r.startedAt || r.finishedAt).toString(36);
      r.items.filter(function (x) { return isTF(x.q); }).forEach(function (x) {
        var answeredCount = 0, correctCount = 0;
        x.q.items.forEach(function (st, i) {
          var pick = x.pick && x.pick[i];
          if (pick !== "t" && pick !== "f") return;
          answeredCount++;
          if ((pick === "t") === st.answer) correctCount++;
        });
        if (answeredCount) DX.cloud.submitTF({
          attempt_id: examAttemptId, stem_id: x.q.id, topic_id: x.q.topic || "",
          answered_count: answeredCount, correct_count: correctCount, total_count: x.q.items.length
        });
      });
    }
    if (E.trackerContext && DX.trackerBridge) {
      var trackerTopics = {};
      r.items.forEach(function (x) { var id = x.q.topic || "unknown", g = trackerTopics[id] || (trackerTopics[id] = { total: 0, answered: 0, correct: 0 });
        if (isTF(x.q)) x.q.items.forEach(function (st, i) { g.total++; var pick = x.pick && x.pick[i]; if (pick === "t" || pick === "f") { g.answered++; if ((pick === "t") === st.answer) g.correct++; } });
        else { g.total++; if (x.pick !== null) { g.answered++; if (x.pick === x.q.answer) g.correct++; } }
      });
      DX.trackerBridge.record(E.trackerContext, { source: "dxdrill", mode: "timed_exam", title: E.trackerContext.title || r.config.label, startedAt: r.startedAt, finishedAt: r.finishedAt, total: s.total, answered: s.answered, correct: s.right, accuracy: s.percent, netMarks: s.net, autoSubmitted: !!auto, byTopic: trackerTopics, questionFormats: { mcq: s.mcq, trueFalseStems: r.items.filter(function (x) { return isTF(x.q); }).length, trueFalseStatements: s.tfStatements } });
      E.trackerContext = null; DX.store.set(TRACKER_KEY, null);
    }
    var rows = history(); rows.unshift({ id: "exam-" + r.finishedAt, date: r.finishedAt, total: s.total, answered: s.answered,
      correct: s.right, percent: s.percent, net: s.net, seconds: Math.round(duration / 1000), auto: !!auto, scope: r.config.label,
      distribution: r.config.distribution, items: r.items.map(function (x) {
        return { q: isTF(x.q) ? { id: x.q.id, type: "tf", q: x.q.q, items: x.q.items.map(function (st) { return { text: st.text, answer: st.answer, explain: st.explain || "" }; }), subject: x.q.subject || "", topic: x.q.topic || "" } : { id: x.q.id, q: x.q.q, options: x.q.options.slice(), answer: x.q.answer, explain: x.q.explain || "", subject: x.q.subject || "", topic: x.q.topic || "", image: x.q.image || "" }, pick: x.pick, flagged: !!x.flagged };
      }) });
    DX.store.set(HISTORY, rows.slice(0, 15)); DX.store.set(KEY, null); render();
  }
  function setPreset(id) {
    var p = PRESETS[id]; if (!p) return;
    E.config.subjects = p.subjects ? p.subjects.slice() : allSubjects();
    E.config.topics = []; E.config.preset = id; saveConfig(); render();
  }
  function toggleSubject(id) {
    var a = E.config.subjects.slice(), i = a.indexOf(id);
    if (i > -1) a.splice(i, 1); else a.push(id);
    E.config.subjects = a; E.config.topics = E.config.topics.filter(function (tid) {
      var t = DX.topicById[tid]; return t && a.indexOf(t.subject) > -1;
    });
    E.config.preset = "custom"; saveConfig(); render();
  }
  function toggleTopic(id) {
    var holder = app && app.querySelector(".exam-topic[data-topic=\"" + id + "\"]");
    var details = holder && holder.closest(".exam-topic-details");
    var openId = details && details.getAttribute("data-subject");
    if (openId && E.openSubjects.indexOf(openId) < 0) E.openSubjects.push(openId);
    var a = E.config.topics.slice(), i = a.indexOf(id);
    if (i > -1) a.splice(i, 1); else a.push(id);
    E.config.topics = a; E.config.preset = "custom"; saveConfig(); render();
  }
  function configView() {
    var cfg = E.config, subjects = DX.curriculum.subjects, pool = selectedPool(cfg), max = pool.length;
    var countOptions = [5, 10, 20, 30, 40, 60].map(function (n) {
      return '<option value="' + n + '"' + (String(cfg.count) === String(n) ? ' selected' : '') + '>' + n + (n > max ? ' requested · waiting for questions' : ' questions / stems') + '</option>';
    }).join("");
    countOptions += '<option value="all"' + (cfg.count === "all" ? ' selected' : '') + '>All available · ' + max + '</option>';
    countOptions += '<option value="custom"' + (cfg.customCount ? ' selected' : '') + '>Custom number…</option>';
    var customValid = !cfg.customCount || (/^\d+$/.test(String(cfg.count)) && Number.isInteger(Number(cfg.count)) && Number(cfg.count) >= 1);
    var requestedCount = cfg.count === "all" ? max : Number(cfg.count), enoughQuestions = requestedCount > 0 && requestedCount <= max;
    var subjectHtml = subjects.map(function (s) {
      var n = cfg.questionType === "tf" ? s.areas.reduce(function (sum, a) { return sum + a.topics.reduce(function (v, t) { return v + (t.tfCount || 0); }, 0); }, 0) : (DX.subjectCount(s.id) || 0);
      if (cfg.questionType === "mixed") n += s.areas.reduce(function (sum, a) { return sum + a.topics.reduce(function (v, t) { return v + (t.tfCount || 0); }, 0); }, 0);
      var chosen = cfg.subjects.indexOf(s.id) > -1;
      var topicButtons = s.areas.map(function (a) {
        var available = a.topics.filter(function (t) { return t.count > 0 || (t.tfCount || 0) > 0; });
        if (!available.length) return "";
        return '<div class="exam-config-area"><b>' + esc(a.name) + '</b><div class="exam-topic-grid">' + available.map(function (t) {
          var active = cfg.topics.indexOf(t.id) > -1, availableCount = cfg.questionType === "tf" ? (t.tfCount || 0) : cfg.questionType === "mcq" ? t.count : t.count + (t.tfCount || 0);
          return '<button type="button" class="exam-topic' + (active ? ' selected' : '') + '" data-exam="topic" data-topic="' + esc(t.id) + '" aria-pressed="' + active + '">' +
            '<span>' + esc(t.name) + '</span><small>' + availableCount + '</small></button>';
        }).join("") + '</div></div>';
      }).join("");
      return '<div class="exam-subject-block"><button type="button" class="exam-subject' + (chosen ? ' selected' : '') + '" data-exam="subject" data-subject="' + esc(s.id) + '" aria-pressed="' + chosen + '">' +
        '<span><b>' + esc(s.name) + '</b><small>' + n + ' MCQs</small></span><span class="exam-check">' + (chosen ? '✓' : '+') + '</span></button>' +
        (chosen ? '<details class="exam-topic-details" data-subject="' + esc(s.id) + '"' + (E.openSubjects.indexOf(s.id) > -1 ? ' open' : '') + '><summary>Choose topics in ' + esc(s.name) + '</summary>' + topicButtons + '</details>' : '') + '</div>';
    }).join("");
    var presets = Object.keys(PRESETS).map(function (id) {
      return '<button type="button" class="exam-preset' + (cfg.preset === id ? ' active' : '') + '" data-exam="preset" data-preset="' + id + '">' +
        '<b>' + esc(PRESETS[id].label) + '</b><small>' + (PRESETS[id].subjects ? PRESETS[id].subjects.length + ' subjects' : 'Every curriculum subject') + '</small></button>';
    }).join("");
    return '<section class="exam-config"><div class="exam-config-heading"><div><p class="eyebrow">Build your paper</p><h2>Choose your examination</h2></div><span class="exam-available">' + max + ' available ' + (cfg.questionType === "mixed" ? 'questions / stems' : cfg.questionType === "tf" ? 'True / False stems' : 'MCQs') + '</span></div>' +
      '<div class="exam-config-group"><h3>Question format</h3><div class="exam-distribution">' +
      '<button type="button" data-exam="question-type" data-value="mcq" class="' + (cfg.questionType === "mcq" ? 'active' : '') + '"><b>MCQs only</b><small>Single best answer questions.</small></button>' +
      '<button type="button" data-exam="question-type" data-value="tf" class="' + (cfg.questionType === "tf" ? 'active' : '') + '"><b>True / False only</b><small>Four or five statements per stem.</small></button>' +
      '<button type="button" data-exam="question-type" data-value="mixed" class="' + (cfg.questionType === "mixed" ? 'active' : '') + '"><b>Mixed paper</b><small>Combine MCQs and True / False stems.</small></button></div></div>' +
      '<div class="exam-config-group"><h3>Quick presets</h3><div class="exam-preset-grid">' + presets + '</div></div>' +
      '<div class="exam-config-group"><div class="exam-config-heading"><h3>Subjects</h3><button type="button" class="exam-text-btn" data-exam="all-subjects">Select all</button></div><div class="exam-subject-grid">' + subjectHtml + '</div></div>' +
      '<div class="exam-config-group"><div class="exam-config-heading"><h3>Topic selection</h3><button type="button" class="exam-text-btn" data-exam="clear-topics">Clear topic filters</button></div>' +
      '<p class="hint">' + (cfg.topics.length ? cfg.topics.length + ' selected topics. Only questions from these topics will be used.' : 'No topic filter applied: all available topics within your selected subjects are included.') + '</p></div>' +
      '<div class="exam-config-row"><label>Paper length<select id="exam-count">' + countOptions + '</select></label>' +
      '<label>Time per question<select id="exam-seconds">' + [60,75,90,120].map(function (n) { return '<option value="' + n + '"' + (cfg.seconds === n ? ' selected' : '') + '>' + n + ' seconds</option>'; }).join("") + '</select></label></div>' +
      (cfg.customCount ? '<div class="exam-config-group"><label for="exam-custom-count">Custom paper length</label><input id="exam-custom-count" type="number" min="1" step="1" inputmode="numeric" value="' + esc(String(cfg.count)) + '"><p class="hint">Enter your desired paper length. Starting unlocks when enough eligible questions have loaded (' + max + ' available now).</p></div>' : '') +
      '<div class="exam-config-group"><h3>Question distribution</h3><div class="exam-distribution">' +
      '<button type="button" data-exam="distribution" data-value="balanced" class="' + (cfg.distribution === "balanced" ? 'active' : '') + '"><b>Balanced by topic</b><small>Spread questions as evenly as possible across selected topics.</small></button>' +
      '<button type="button" data-exam="distribution" data-value="random" class="' + (cfg.distribution === "random" ? 'active' : '') + '"><b>Fully random</b><small>Randomly sample from all eligible questions.</small></button></div></div>' +
      '<div class="exam-config-summary"><div><b>' + max + '</b><span>eligible questions</span></div><div><b>' + (cfg.count === "all" ? max : Math.min(Number(cfg.count), max)) + '</b><span>in this paper</span></div><div><b>' + Math.ceil((cfg.count === "all" ? max : Math.min(Number(cfg.count), max)) * cfg.seconds / 60) + ' min</b><span>time allowed</span></div></div>' +
      (cfg.customCount && !customValid ? '<p class="note">Choose a whole number between 1 and ' + max + ' to continue.</p>' : '') +
      '<button type="button" class="btn primary exam-begin" data-exam="start"' + (!enoughQuestions || !customValid ? ' disabled' : '') + '>' + (requestedCount > max && customValid ? 'Waiting for ' + requestedCount + ' questions · ' + max + ' available' : 'Begin examination') + '</button>' +
      (!max ? '<p class="note">No eligible questions have arrived for this selection yet. You can configure your paper while the question bank continues loading.</p>' : requestedCount > max ? '<p class="note">Your selected paper length will become available as matching questions finish loading.</p>' : '') + '</section>';
  }
  function startView() {
    var saved = DX.store.get(KEY, null), hist = history();
    return '<div class="wrap stack exam-wrap"><header><p class="eyebrow">Examination hall</p><h1>Timed examination</h1><p class="lede">Build a paper from the MDCN curriculum. Choose subjects, narrow it to specific topics, set the paper length and time allowance, then begin.</p></header>' +
      (saved ? '<section class="exam-resume"><b>Unfinished examination found</b><p class="muted">Your paper, selected subjects and topics, answers and remaining time were saved on this device.</p><div class="row"><button class="btn primary" data-exam="resume">Resume examination</button><button class="btn ghost" data-exam="discard">Discard and start again</button></div></section>' : '') +
      configView() +
      '<section class="exam-rules"><h2>Candidate instructions</h2><ul><li>Your countdown starts as soon as you begin and continues if you leave the page or refresh.</li><li>There is no pause during an active paper. If time reaches zero, your answers are submitted automatically.</li><li>Choose one option per MCQ, or mark each statement True or False in a True / False stem. MCQs score +1 correct, −⅓ incorrect and 0 unanswered; True / False statements score +1 correct, −1 incorrect and 0 unanswered.</li><li>Use the question navigator to move around the paper.</li><li>Mark uncertain questions for review. Before final submission, you will see every unanswered and flagged item and can return to it.</li><li>After submission, answers cannot be changed. Your result and answer review are saved on this device.</li></ul></section>' +
      (hist.length ? '<section class="section"><div class="exam-config-heading"><h2>Examination history</h2><button class="exam-text-btn" data-exam="history">View all attempts (' + hist.length + ')</button></div><div class="exam-history">' + hist.slice(0,5).map(function (x) { return x.items && x.items.length ? '<button type="button" class="exam-history-row" data-exam="history-open" data-id="' + esc(x.id) + '"><b>' + x.percent + '%</b><span>' + esc(x.scope || 'Full curriculum') + ' · ' + x.correct + '/' + x.total + ' correct · ' + new Date(x.date).toLocaleDateString() + '</span><span class="exam-history-arrow">Review →</span></button>' : '<div class="exam-history-row"><b>' + x.percent + '%</b><span>' + esc(x.scope || 'Full curriculum') + ' · ' + x.correct + '/' + x.total + ' correct · ' + new Date(x.date).toLocaleDateString() + '</span><span class="exam-history-arrow">Score only</span></div>'; }).join('') + '</div></section>' : '') + '</div>';
  }
  function historyView() {
    var hist = history();
    return '<div class="wrap stack exam-wrap"><header><p class="eyebrow">Your records</p><h1>Examination history</h1><p class="lede">Review previous papers and compare your results over time. Records are saved on this device.</p></header>' +
      '<button class="btn" data-exam="history-back">Back to examination setup</button>' +
      (hist.length ? '<div class="exam-history-list">' + hist.map(function (x) { return x.items && x.items.length ? '<button type="button" class="exam-history-card" data-exam="history-open" data-id="' + esc(x.id) + '"><span class="exam-history-score">' + x.percent + '%</span><span class="exam-history-detail"><b>' + esc(x.scope || 'Full curriculum') + '</b><small>' + new Date(x.date).toLocaleString() + ' · ' + x.correct + '/' + x.total + ' correct · ' + x.answered + ' answered</small></span><span class="exam-history-arrow">Open review →</span></button>' : '<div class="exam-history-card"><span class="exam-history-score">' + x.percent + '%</span><span class="exam-history-detail"><b>' + esc(x.scope || 'Full curriculum') + '</b><small>' + new Date(x.date).toLocaleString() + ' · ' + x.correct + '/' + x.total + ' correct · ' + x.answered + ' answered</small></span><span class="exam-history-arrow">Score only</span></div>'; }).join('') + '</div>' : '<p class="note">No completed examinations yet.</p>') + '</div>';
  }
  function runView() {
    var r = E.run, x = r.items[r.index], q = x.q, n = r.items.length;
    var progressStats = summary(), answered = progressStats.answered;
    var options = isTF(q) ? q.items.map(function (st, i) { var pick = x.pick && x.pick[i] || ""; return '<div class="exam-tf-statement"><p><b>' + (i + 1) + '.</b> ' + esc(st.text) + '</p><div class="exam-tf-actions"><button type="button" class="exam-option' + (pick === "t" ? ' chosen' : '') + '" data-exam="tf-answer" data-statement="' + i + '" data-value="t" aria-pressed="' + (pick === "t") + '">True</button><button type="button" class="exam-option' + (pick === "f" ? ' chosen' : '') + '" data-exam="tf-answer" data-statement="' + i + '" data-value="f" aria-pressed="' + (pick === "f") + '">False</button></div></div>'; }).join('') : x.order.map(function (oi, i) { return '<button type="button" class="exam-option' + (x.pick === oi ? ' chosen' : '') + '" data-exam="answer" data-option="' + oi + '" aria-pressed="' + (x.pick === oi) + '"><span class="exam-letter">' + "ABCDEF"[i] + '</span><span>' + esc(q.options[oi]) + '</span></button>'; }).join('');
    var nav = r.items.map(function (it, i) { var done = isTF(it.q) ? Object.keys(it.pick || {}).length > 0 : it.pick !== null; return '<button type="button" class="exam-nav' + (i === r.index ? ' current' : '') + (done ? ' answered' : '') + (it.flagged ? ' flagged' : '') + '" data-exam="goto" data-index="' + i + '" aria-label="Question ' + (i + 1) + (done ? ', answered' : ', unanswered') + (it.flagged ? ', flagged' : '') + '">' + (i + 1) + '</button>'; }).join('');
    return '<div class="wrap stack exam-wrap"><div class="exam-top"><div><p class="eyebrow">Examination in progress</p><b>' + esc(r.config.label) + ' · Question ' + (r.index + 1) + ' of ' + n + '</b></div><div class="exam-clock" id="exam-clock" role="timer" aria-live="off">--:--</div></div>' +
      '<div class="exam-progress"><i style="width:' + Math.round(answered / progressStats.total * 100) + '%"></i></div>' +
      (r.resumed ? '<p class="note" role="status">Your examination has been restored.</p>' : '') +
      '<section class="exam-paper"><p class="exam-meta">' + (isTF(q) ? 'TRUE / FALSE STEM' : 'MULTIPLE-CHOICE QUESTION') + ' · ' + esc((DX.subjectById[q.subject] && DX.subjectById[q.subject].name) || 'Medical sciences') + ' · ' + esc((DX.topicById[q.topic] && DX.topicById[q.topic].name) || q.topic) + '</p>' +
      '<h2 class="exam-question">' + esc(q.q) + '</h2>' + (q.image && !isTF(q) ? DX.qImg(q, 'exam-image') : '') + '<div class="exam-options">' + options + '</div></section>' +
      '<div class="exam-actions"><button class="btn ghost" data-exam="flag">' + (x.flagged ? '★ Flagged for review' : '☆ Mark for review') + '</button><span class="muted">' + answered + ' answered · ' + (progressStats.total - answered) + ' unanswered statements / questions</span></div>' +
      '<section class="exam-navpanel"><div class="exam-navhead"><b>Question navigator</b><span class="hint">Tap a number to move</span></div><div class="exam-navgrid">' + nav + '</div><div class="exam-legend"><span><i class="answered"></i> Answered</span><span><i class="flagged"></i> Flagged</span><span><i class="current"></i> Current</span></div></section>' +
      '<p class="exam-shortcuts hint">Keyboard: A–F select an answer · ← / → move between questions</p>' +
      '<div class="row exam-footer"><button class="btn" data-exam="prev"' + (r.index === 0 ? ' disabled' : '') + '>Previous</button><button class="btn primary" data-exam="next"' + (r.index === n - 1 ? ' disabled' : '') + '>' + (isTF(q) ? (Object.keys(x.pick || {}).length < q.items.length ? 'Skip question' : 'Next question') : (x.pick === null ? 'Skip question' : 'Next question')) + '</button><button class="btn danger" data-exam="submit">Review &amp; submit</button></div></div>';
  }
  function submitReviewView() {
    var r = E.run, s = summary();
    var rows = r.items.map(function (x, i) {
      var hasAnswer = isTF(x.q) ? Object.keys(x.pick || {}).length > 0 : x.pick !== null;
      var status = hasAnswer ? "Answered" : "Unanswered";
      return '<div class="exam-submit-row"><span class="exam-submit-number">Q' + (i + 1) + '</span><span class="exam-submit-status ' + (hasAnswer ? 'done' : 'missing') + '">' + status + (x.flagged ? ' · Flagged' : '') + '</span><button type="button" class="exam-text-btn" data-exam="goto" data-index="' + i + '">Review question</button></div>';
    }).join('');
    return '<div class="wrap stack exam-wrap"><header><p class="eyebrow">Final check</p><h1>Review before submission</h1><p class="lede">Check your unanswered and flagged questions. You can still return to any question and change your answers.</p></header>' +
      '<section class="exam-submit-summary"><div><b>' + s.answered + '/' + s.total + '</b><span>answered</span></div><div><b>' + (s.total - s.answered) + '</b><span>unanswered</span></div><div><b>' + s.flagged + '</b><span>flagged</span></div></section>' +
      '<section class="exam-submit-list"><h2>Paper checklist</h2>' + rows + '</section>' +
      '<div class="row"><button class="btn" data-exam="review-back">Return to paper</button><button class="btn danger" data-exam="submit-final">Submit examination</button></div></div>';
  }
  function resultView() {
    var r = E.run, s = r.summary;
    var reviews = r.items.map(function (x, i) {
      if (isTF(x.q)) {
        var right = 0, wrong = 0;
        var statements = x.q.items.map(function (st, si) { var p = x.pick && x.pick[si] || "", ok = p && ((p === "t") === st.answer); if (ok) right++; else if (p) wrong++; return '<li><p>' + esc(st.text) + '</p><p><b>Your answer:</b> ' + (p ? (p === "t" ? "True" : "False") : "Skipped") + ' · <b>Correct:</b> ' + (st.answer ? "True" : "False") + '</p>' + (st.explain ? '<p class="why">' + esc(st.explain) + '</p>' : '') + '</li>'; }).join('');
        return '<article class="exam-review ' + (wrong ? 'incorrect' : 'correct') + '"><p class="exam-meta">Question ' + (i + 1) + ' · True / False · ' + right + ' correct · ' + wrong + ' wrong</p><h3>' + esc(x.q.q) + '</h3><ol>' + statements + '</ol></article>';
      }
      var ok = x.pick === x.q.answer;
      return '<article class="exam-review ' + (ok ? 'correct' : 'incorrect') + '"><p class="exam-meta">Question ' + (i + 1) + ' · ' + (ok ? 'Correct' : (x.pick === null ? 'Unanswered' : 'Incorrect')) + '</p><h3>' + esc(x.q.q) + '</h3><p><b>Your answer:</b> ' + esc(x.pick === null ? 'Not answered' : x.q.options[x.pick]) + '</p><p><b>Correct answer:</b> ' + esc(x.q.options[x.q.answer]) + '</p>' + (x.q.explain ? '<p class="why">' + esc(x.q.explain) + '</p>' : '') + '</article>';
    }).join('');
    var groups = {}, topicGroups = {};
    r.items.forEach(function (x) {
      var sid = x.q.subject || "other", tid = x.q.topic || "other";
      var total = isTF(x.q) ? x.q.items.length : 1, correct = isTF(x.q) ? x.q.items.filter(function (st, i) { return x.pick && x.pick[i] && ((x.pick[i] === "t") === st.answer); }).length : (x.pick === x.q.answer ? 1 : 0);
      (groups[sid] || (groups[sid] = { total: 0, correct: 0 })).total += total;
      (topicGroups[tid] || (topicGroups[tid] = { total: 0, correct: 0 })).total += total;
      groups[sid].correct += correct; topicGroups[tid].correct += correct;
    });
    var subjectRows = Object.keys(groups).map(function (id) {
      var g = groups[id], name = DX.subjectById[id] && DX.subjectById[id].name || id;
      return '<div class="exam-breakdown-row"><span>' + esc(name) + '</span><b>' + g.correct + '/' + g.total + '</b><i><em style="width:' + Math.round(g.correct / g.total * 100) + '%"></em></i><small>' + Math.round(g.correct / g.total * 100) + '%</small></div>';
    }).join('');
    var topicRows = Object.keys(topicGroups).map(function (id) {
      var g = topicGroups[id], name = DX.topicById[id] && DX.topicById[id].name || id;
      return '<div class="exam-breakdown-row"><span>' + esc(name) + '</span><b>' + g.correct + '/' + g.total + '</b><i><em style="width:' + Math.round(g.correct / g.total * 100) + '%"></em></i><small>' + Math.round(g.correct / g.total * 100) + '%</small></div>';
    }).join('');
    return '<div class="wrap stack exam-wrap"><header><p class="eyebrow">Examination result' + (r.autoSubmitted ? ' · Time expired' : '') + '</p><h1>Your result</h1><div class="exam-score"><b>' + s.percent + '%</b><span>' + s.right + ' of ' + s.total + ' statements / questions correct</span></div><p class="lede">' + s.answered + ' answered · ' + (s.total - s.answered) + ' unanswered · ' + s.flagged + ' flagged · Net marks: ' + s.net.toFixed(2) + '</p><p class="hint">' + esc(r.config.label) + ' · ' + (r.config.distribution === 'balanced' ? 'Balanced by topic' : 'Fully random') + '</p></header>' +
      (r.autoSubmitted ? '<p class="note">Time ran out, so your paper was submitted automatically.</p>' : '') +
      '<section class="row"><button class="btn primary" data-exam="review">Review answers</button><button class="btn" data-exam="' + (r.archived ? 'history' : 'new') + '">' + (r.archived ? 'Back to history' : 'Build another exam') + '</button><a class="btn ghost" href="#practice">Go to Practice</a></section>' +
      '<section class="exam-breakdown"><h2>Performance by subject</h2><div class="exam-breakdown-list">' + (subjectRows || '<p class="hint">No subject data available.</p>') + '</div><h2>Performance by topic</h2><div class="exam-breakdown-list">' + (topicRows || '<p class="hint">No topic data available.</p>') + '</div></section>' +
      (r.showReview ? '<section class="section"><h2>Answer review</h2><div class="exam-reviews">' + reviews + '</div></section>' : '') + '</div>';
  }
  function render(el) {
    if (el) app = el; if (!app) return;
    if (!E.config) E.config = readConfig();
    if (E.run && !E.run.done && E.run.reviewSubmit) { if (!E.timer) startTimer(); app.innerHTML = submitReviewView(); tick(); }
    else if (E.run && !E.run.done) { if (!E.timer) startTimer(); app.innerHTML = runView(); E.run.resumed = false; save(); tick(); }
    else if (E.run && E.run.done) app.innerHTML = resultView();
    else if (E.historyMode) app.innerHTML = historyView();
    else app.innerHTML = startView();
  }
  function onClick(e) {
    var b = e.target.closest('[data-exam]'); if (!b || b.disabled) return;
    var a = b.getAttribute('data-exam'), r = E.run;
    if (a === 'start' && !r) start();
    else if (a === 'preset' && !r) setPreset(b.getAttribute('data-preset'));
    else if (a === 'subject' && !r) toggleSubject(b.getAttribute('data-subject'));
    else if (a === 'topic' && !r) toggleTopic(b.getAttribute('data-topic'));
    else if (a === 'all-subjects' && !r) { E.config.subjects = allSubjects(); E.config.topics = []; E.config.preset = 'full'; saveConfig(); render(); }
    else if (a === 'clear-topics' && !r) { E.config.topics = []; saveConfig(); render(); }
    else if (a === 'distribution' && !r) { E.config.distribution = b.getAttribute('data-value') === 'random' ? 'random' : 'balanced'; saveConfig(); render(); }
    else if (a === 'question-type' && !r) { E.config.questionType = ["mcq", "tf", "mixed"].indexOf(b.getAttribute('data-value')) > -1 ? b.getAttribute('data-value') : "mixed"; E.config.topics = []; saveConfig(); render(); }
    else if (a === 'resume') { if (restore()) { E.run.resumed = true; startTimer(); render(); } }
    else if (a === 'discard') { clearTimer(); E.run = null; DX.store.set(KEY, null); render(); }
    else if (a === 'answer' && r && !r.done && !isTF(r.items[r.index].q)) { r.items[r.index].pick = parseInt(b.getAttribute('data-option'), 10); save(); render(); }
    else if (a === 'tf-answer' && r && !r.done && isTF(r.items[r.index].q)) { var ti = r.items[r.index], si = parseInt(b.getAttribute('data-statement'), 10), tv = b.getAttribute('data-value'); if (si >= 0 && si < ti.q.items.length && (tv === 't' || tv === 'f')) { if (ti.pick[si] === tv) delete ti.pick[si]; else ti.pick[si] = tv; save(); render(); } }
    else if (a === 'flag' && r && !r.done) { r.items[r.index].flagged = !r.items[r.index].flagged; save(); render(); }
    else if (a === 'goto' && r && !r.done) { r.index = Math.max(0, Math.min(r.items.length - 1, parseInt(b.getAttribute('data-index'), 10))); r.reviewSubmit = false; save(); render(); }
    else if (a === 'prev' && r && !r.done) { r.index = Math.max(0, r.index - 1); save(); render(); }
    else if (a === 'next' && r && !r.done) { r.index = Math.min(r.items.length - 1, r.index + 1); save(); render(); }
    else if (a === 'submit' && r && !r.done) { r.reviewSubmit = true; render(); }
    else if (a === 'review-back' && r && !r.done) { r.reviewSubmit = false; render(); }
    else if (a === 'submit-final' && r && !r.done) {
      var s = summary(), unanswered = s.total - s.answered;
      if (window.confirm('Submit this paper? You have answered ' + s.answered + ' of ' + s.total + ' questions' + (unanswered ? ' and left ' + unanswered + ' unanswered' : '') + '. You cannot change answers after submission.')) finish(false);
    } else if (a === 'review' && r && r.done) { r.showReview = !r.showReview; render(); }
    else if (a === 'history') { E.historyMode = true; E.run = null; render(); }
    else if (a === 'history-back') { E.historyMode = false; E.run = null; render(); }
    else if (a === 'history-open') {
      var record = history().filter(function (h) { return h.id === b.getAttribute('data-id'); })[0];
      if (record && Array.isArray(record.items) && record.items.length) {
        E.historyMode = false;
        E.run = { items: record.items.map(function (it) { return { q: it.q, order: isTF(it.q) ? it.q.items.map(function (_, i) { return i; }) : it.q.options.map(function (_, i) { return i; }), pick: it.pick == null ? (isTF(it.q) ? {} : null) : it.pick, flagged: !!it.flagged }; }),
          index: 0, startedAt: record.date, deadline: record.date + record.seconds * 1000, config: { label: record.scope || 'Past examination', distribution: record.distribution || 'balanced' },
          done: true, archived: true, autoSubmitted: !!record.auto, summary: { right: record.correct, answered: record.answered, flagged: record.items.filter(function (it) { return it.flagged; }).length, total: record.total, percent: record.percent, net: typeof record.net === 'number' ? record.net : record.correct }, showReview: true };
        render();
      }
    }
    else if (a === 'new') { E.run = null; E.historyMode = false; render(); }
  }
  function onInput(e) {
    if (!e.target) return;
    if (e.target.id === 'exam-count') {
      E.config.customCount = e.target.value === 'custom';
      if (e.target.value === 'all') E.config.count = 'all';
      else if (e.target.value !== 'custom') E.config.count = Number(e.target.value);
      else { var available = selectedPool(E.config).length; E.config.count = available ? Math.min(Number(E.config.count) || 10, available) : 1; }
      saveConfig(); render();
    } else if (e.target.id === 'exam-custom-count') {
      E.config.count = e.target.value;
      saveConfig();
      var max = selectedPool(E.config).length, n = Number(E.config.count), valid = /^\d+$/.test(String(E.config.count)) && Number.isInteger(n) && n >= 1;
      var begin = app && app.querySelector('[data-exam="start"]');
      if (begin) { begin.disabled = !valid || n > max; begin.textContent = !valid ? "Enter a whole number" : n > max ? "Waiting for " + n + " questions · " + max + " available" : "Begin examination"; }
      var summary = app && app.querySelector('.exam-config-summary');
      if (summary) { var cells = summary.querySelectorAll('div b'); if (cells[1]) cells[1].textContent = valid ? n : '—'; if (cells[2]) cells[2].textContent = valid ? Math.ceil(n * E.config.seconds / 60) + ' min' : '—'; }
    } else if (e.target.id === 'exam-seconds') {
      E.config.seconds = Number(e.target.value) || 90; saveConfig(); render();
    }
  }
  function onKey(e) {
    var r = E.run; if (!r || r.done) return;
    var k = e.key.toUpperCase(), pos = 'ABCDEF'.indexOf(k);
    if (r.reviewSubmit) return;
    if (!isTF(r.items[r.index].q) && pos > -1 && pos < r.items[r.index].order.length) {
      e.preventDefault();
      var oi = r.items[r.index].order[pos]; r.items[r.index].pick = oi; save(); render();
    } else if (e.key === 'ArrowRight') { e.preventDefault(); r.index = Math.min(r.items.length - 1, r.index + 1); save(); render(); }
    else if (e.key === 'ArrowLeft') { e.preventDefault(); r.index = Math.max(0, r.index - 1); save(); render(); }
  }
  function leave() { save(); clearTimer(); }
  function reset() { if (E.run && !E.run.done) return; E.run = null; clearTimer(); }
  function refreshProgress() {
    /* Only the setup view depends on newly downloaded questions. Preserve the
       user's position, expanded subjects, and any focused control. */
    if (!app || E.run || E.historyMode) return;
    var y = window.scrollY, focused = document.activeElement;
    var focusId = focused && focused.id, value = focused && "value" in focused ? focused.value : null;
    var start = focused && typeof focused.selectionStart === "number" ? focused.selectionStart : null;
    var end = focused && typeof focused.selectionEnd === "number" ? focused.selectionEnd : null;
    var opened = [];
    Array.prototype.forEach.call(app.querySelectorAll(".exam-topic-details"), function (d) {
      if (d.open) opened.push(d.getAttribute("data-subject"));
    });
    E.openSubjects = opened;
    render();
    if (focusId) {
      var next = document.getElementById(focusId);
      if (next) {
        if (value !== null) next.value = value;
        next.focus();
        if (start !== null && end !== null && next.setSelectionRange) next.setSelectionRange(start, end);
      }
    }
    window.scrollTo(0, y);
  }

  DX.examTopics = function (topicIds, trackerId, token) {
    if (!Array.isArray(topicIds) || !topicIds.length || (E.run && !E.run.done) || DX.store.get(KEY, null)) return false;
    var ids = topicIds.filter(function (id, i) { return id && DX.topicById[id] && topicIds.indexOf(id) === i; });
    if (!ids.length || ids.length !== topicIds.length) return false;
    var subjects = Array.from(new Set(ids.map(function (id) { return DX.topicById[id].subject; })));
    E.config = { subjects: subjects, topics: ids, count: 20, customCount: false, seconds: 90, distribution: "balanced", preset: "custom", questionType: "mixed" };
    var available = selectedPool(E.config); E.config.count = 20; E.config.label = scopeLabel(E.config);
    E.trackerContext = trackerId ? { trackerId: String(trackerId), launchToken: String(token || ""), title: ids.map(function (id) { return DX.topicById[id].name; }).join(", ") } : null;
    E.run = null; E.historyMode = false; DX.store.set(TRACKER_KEY, E.trackerContext); saveConfig(); return true;
  };
  DX.exam = { render: render, onClick: onClick, onInput: onInput, onKey: onKey, leave: leave, reset: reset, refreshProgress: refreshProgress, clearTrackerContext: function () { if (!(E.run && !E.run.done) && !DX.store.get(KEY, null)) { E.trackerContext = null; DX.store.set(TRACKER_KEY, null); } } };
})();