/* Practice mode: pick a scope, choose study or exam, answer, review. */
(function () {
  var DX = window.DX, esc = DX.esc, app;
  var LETTERS = ["A", "B", "C", "D", "E", "F"];
  var LEVELS = { 1: "Core", 2: "Applied", 3: "Challenge" };
  var P = { view: "pick", scope: null, subs: [], mode: "study", count: "all", customCount: false, run: null, showAll: false, report: null, resumeAvailable: false, trackerContext: null };

  function scopeQs(sc) {
    var qs = DX.questions, st = DX.stats();
    if (sc.kind === "all") return qs;
    if (sc.kind === "subject") return qs.filter(function (q) { return q.subject === sc.id; });
    if (sc.kind === "custom") return qs.filter(function (q) { return sc.topicIds.indexOf(q.topic) > -1; });
    if (sc.kind === "area") return qs.filter(function (q) { return q.area === sc.id; });
    if (sc.kind === "topic") return qs.filter(function (q) { return q.topic === sc.id; });
    if (sc.kind === "new") return qs.filter(function (q) { return !(st[q.id] && Number(st[q.id].n) > 0); });
    if (sc.kind === "missed" || sc.kind === "adaptive") {
      var remote = DX.remoteMissedIds || {}, state = DX.remoteReviewState || {};
      var missed = qs.filter(function (q) {
        var id = String(q.id);
        if (Object.prototype.hasOwnProperty.call(state, id)) return !!state[id];
        return !!(st[q.id] && st[q.id].last === 0) || !!remote[id];
      });
      if (sc.kind === "missed") return missed;
      var topics = weakTopicScores(), topicIds = Object.keys(topics), seen = {};
      var combined = missed.concat(qs.filter(function (q) { return topicIds.indexOf(q.topic) > -1; }));
      combined.forEach(function (q) { seen[q.id] = q; });
      return Object.keys(seen).map(function (id) { return seen[id]; }).sort(function (a, b) {
        return priorityScore(b, topics) - priorityScore(a, topics);
      });
    }
    return [];
  }
  function mistakeRow(id) {
    var rows = DX.cloud && DX.cloud.reviewMistakes && DX.cloud.reviewMistakes.rows || [];
    for (var i = 0; i < rows.length; i++) if (String(rows[i].question_id) === String(id)) return rows[i];
    return null;
  }
  function weakTopicScores() {
    var out = {}, local = {}, st = DX.stats();
    DX.questions.forEach(function (q) {
      var s = st[q.id]; if (!s || !Number(s.n)) return;
      var a = local[q.topic] || (local[q.topic] = { n: 0, c: 0 });
      a.n += Number(s.n) || 0; a.c += Number(s.c) || 0;
    });
    Object.keys(local).forEach(function (id) {
      var a = local[id], pct = a.n ? 100 * a.c / a.n : 100;
      if (a.n >= 5 && pct < 70) out[id] = (70 - pct);
    });
    var rows = DX.cloud && DX.cloud.tfStats && DX.cloud.tfStats.data && DX.cloud.tfStats.data.topics || [];
    rows.forEach(function (t) {
      var n = Number(t.mcq_attempts || 0) + Number(t.tf_statements || 0);
      var correct = Number(t.mcq_correct || 0) + Number(t.tf_correct || 0);
      if (n >= 5 && correct * 100 / n < 70) out[t.topic] = Math.max(out[t.topic] || 0, 70 - correct * 100 / n);
    });
    return out;
  }
  function priorityScore(q, topics) {
    var s = DX.stats()[q.id] || {}, attempts = Number(s.n) || 0, correct = Number(s.c) || 0;
    var wrong = Math.max(0, attempts - correct), score = (topics[q.topic] || 0) * 1.5;
    if (attempts) {
      score += (wrong / attempts) * 35 + Math.min(wrong, 5) * 5;
      if (s.last === 0) score += 65;
      if (s.lastAt) {
        var age = Math.max(0, (Date.now() - Number(s.lastAt)) / 86400000);
        if (s.last === 0) score += Math.max(0, 24 - age) * 1.25;
      }
    }
    var row = mistakeRow(q.id);
    if (row) score += 90 + Number(row.wrong_attempts || 0) * 8 + Number(row.attempts || 0);
    return score;
  }
  function localCoverage() {
    var st = DX.stats(), attempted = 0;
    DX.questions.forEach(function (q) { if (st[q.id] && Number(st[q.id].n) > 0) attempted++; });
    return { attempted: attempted, total: DX.questions.length };
  }
  function scopeName(sc) {
    if (sc.kind === "all") return "All questions";
    if (sc.kind === "adaptive") return "Priority revision · mistakes and weak topics";
    if (sc.kind === "new") return "Unanswered on this device";
    if (sc.kind === "missed") return "Questions I missed last time";
    if (sc.kind === "subject") return DX.subjectById[sc.id].name;
    if (sc.kind === "custom") return "Custom subject, area and topic selection";
    if (sc.kind === "area") return DX.areaById[sc.id].name;
    if (sc.kind === "topic") return DX.topicById[sc.id].name;
    return "";
  }
  function subOf(q) { return q.sub || (DX.topicById[q.topic] && DX.topicById[q.topic].name) || "Medical topic"; }
  function mediaContext(q) {
    var topic = DX.topicById[q.topic], area = DX.areaById[q.area], subject = DX.subjectById[q.subject];
    return {
      question: q.q || "",
      correctAnswer: q.options && q.options[q.answer] || "",
      explanation: q.explain || "",
      topic: subOf(q),
      curriculumTopic: topic && topic.name || "",
      area: area && area.name || "",
      subject: subject && subject.name || ""
    };
  }
  function unique(a) { return a.filter(function (x, i) { return a.indexOf(x) === i; }); }

  function adaptiveCount() { return scopeQs({ kind: "adaptive" }).length; }
  function dailyPlanHtml() {
    var weak = weakTopicScores(), topics = Object.keys(weak).sort(function (a, b) { return weak[b] - weak[a]; });
    var adaptive = scopeQs({ kind: "adaptive" }).length, dueCards = DX.cards && DX.cards.getDueCount ? DX.cards.getDueCount() : 0;
    var fresh = scopeQs({ kind: "new" }).length, tfCount = (DX.tfStems || []).filter(function (s) { return topics.indexOf(s.topic) > -1; }).length;
    var topicNames = topics.slice(0, 3).map(function (id) { return DX.topicById[id] ? DX.topicById[id].name : id; });
    var target = Math.min(15, adaptive || fresh);
    return '<section class="section stack"><h2>Your revision plan for today</h2>' +
      '<p class="hint">A practical session assembled from your recent mistakes, topic accuracy and flashcards due today. It updates as your learning history changes.</p>' +
      '<div class="fcstats"><span>' + target + ' priority MCQs</span><span>' + dueCards + ' flashcards due</span>' +
      (tfCount ? '<span>True/False available</span>' : '') + '</div>' +
      (topicNames.length ? '<p class="hint">Focus first: ' + topicNames.map(esc).join(' · ') + '</p>' : '<p class="hint">No topic has enough evidence to be labelled weak yet. Start with unanswered questions and build your baseline.</p>') +
      '<div class="row tight">' +
      (target ? '<button class="btn primary" data-act="daily-start">' + (adaptive ? 'Start priority MCQs' : 'Start unanswered MCQs') + '</button>' : '') +
      (dueCards ? '<a class="btn" href="#cards">Review due flashcards</a>' : '<a class="btn ghost" href="#cards">Open flashcards</a>') +
      (tfCount ? '<button class="btn ghost" data-act="daily-tf">Practise weak topics in True/False</button>' : '') +
      '</div></section>';
  }

  /* ---------- picker ---------- */
  function pickView() {
    var total = DX.questions.length, missed = scopeQs({ kind: "missed" }).length;
    var adaptive = scopeQs({ kind: "adaptive" }).length, fresh = scopeQs({ kind: "new" }).length;
    var weakCount = Object.keys(weakTopicScores()).length, coverage = localCoverage();
    var resume = P.resumeAvailable ? '<section class="section resume-practice" role="status"><h2>You have an unfinished practice session</h2><p class="muted">Would you like to continue where you stopped, or start a fresh session?</p><div class="row tight"><button class="btn primary" data-act="resume">Resume previous session</button><button class="btn" data-act="fresh">Start fresh</button></div></section>' : '';
    var h = '<div class="wrap stack"><a class="backtop" href="#home">\u2190 Home</a>' + resume + '<header><p class="eyebrow">Practice</p><h1>Choose what to drill</h1>' +
      '<p class="lede">' + total + (DX.loadingQuestions ? ' questions loaded so far. More are arriving in the background.' : ' questions.') + ' Tap an area to see its topics, which follow the MDCN curriculum. Greyed-out topics have no questions yet.</p>' + (DX.tfStems && DX.tfStems.length ? '<p class="hint">Exam in true/false style? <a href="#truefalse">Practise ' + DX.tfStems.length + ' exam-style stems</a>.</p>' : '') + '</header>' +
      '<section class="row"><button class="btn primary" data-act="scope" data-kind="all">All questions · ' + total + '</button><button class="btn" data-act="custom">Choose multiple subjects</button>' +
      (missed ? '<button class="btn" data-act="scope" data-kind="missed">Review mistakes · ' + missed + '</button>' : '') +
      (adaptive ? '<button class="btn primary" data-act="scope" data-kind="adaptive">Fix my weak areas · ' + adaptive + '</button>' : '') +
      (fresh ? '<button class="btn" data-act="scope" data-kind="new">Explore unanswered here · ' + fresh + '</button>' : '') + '</section>' +
      '<p class="hint">On this device: ' + coverage.attempted + ' of ' + coverage.total + ' MCQs have a recorded attempt. “Unanswered here” is device-specific; synced topic analytics are used separately for weak-area detection.</p>' + dailyPlanHtml() +
      (DX.cloud && DX.cloud.user ? (DX.cloud.tfStats && DX.cloud.tfStats.error ? '<p class="hint">Synced learning data could not be loaded. You can still review mistakes saved on this device; weak-topic suggestions will return when account data is available.</p>' : (DX.cloud.tfStats && DX.cloud.tfStats.loaded ? (weakCount ? '<p class="hint">Priority revision combines missed questions with locally or account-identified weak topics (' + weakCount + '). Recent and repeated errors are ranked first.</p>' : '<p class="hint">No topic currently meets the weak-area threshold. Review mistakes or choose a topic below.</p>') : '<p class="hint">Sign-in learning data is still loading; weak-topic revision will appear when it is ready.</p>')) : '<p class="hint">Sign in to include your synced weak-topic analytics in priority revision. Previously missed questions on this device are still included.</p>') +
      '<div class="pkfind"><input type="search" id="pk-find" placeholder="Find a topic, e.g. nephron or brachial" autocomplete="off" aria-label="Find a topic"></div><p class="muted" id="pk-none" hidden>No topic matches that.</p>';
    DX.curriculum.subjects.forEach(function (s) {
      var sc = DX.subjectCount(s.id);
      h += '<details class="acc subj"><summary><span>' + esc(s.name) + '</span><small>' + (sc ? sc + " questions" : "empty") + '</small></summary><section class="section subjbody">' +
        (sc ? '<div class="shead"><button class="btn ghost small" data-act="scope" data-kind="subject" data-id="' + s.id + '">All ' + esc(s.name) + ' · ' + sc + '</button></div>' : '<span class="muted">No questions yet</span>');
      s.areas.forEach(function (a) {
        var ac = DX.areaCount(a.id);
        h += '<details class="acc"><summary><span>' + esc(a.name) + '</span><small>' + (ac ? ac + " questions" : "empty") + '</small></summary><div class="topics">';
        if (ac && a.topics.length > 1) h += '<button class="btn ghost small" data-act="scope" data-kind="area" data-id="' + a.id + '">Drill the whole area · ' + ac + '</button>';
        a.topics.forEach(function (t) {
          h += '<button class="topic' + (t.count ? "" : " empty") + '" data-act="scope" data-kind="topic" data-id="' + t.id + '"' + (t.count ? "" : " disabled") + '><span>' + esc(t.name) + '</span><small>' + (t.count ? t.count + " questions" : "none yet") + '</small></button>';
        });
        h += '</div></details>';
      });
      h += '</section></details>';
    });
    return h + '</div>';
  }

  /* ---------- custom subject, area and topic selection ---------- */
  function topicsForSubjects(ids) {
    var out = [];
    DX.curriculum.subjects.forEach(function (s) {
      if (ids.indexOf(s.id) < 0) return;
      s.areas.forEach(function (a) { a.topics.forEach(function (t) {
        if (t.count > 0 && out.indexOf(t.id) < 0) out.push(t.id);
      }); });
    });
    return out;
  }
  function topicIdsForArea(a) {
    return a.topics.filter(function (t) { return t.count > 0; }).map(function (t) { return t.id; });
  }
  function customView() {
    var subjects = DX.curriculum.subjects;
    if (P.customStep !== "topics") {
      var selectedCount = (P.customSubjects || []).filter(function (id) { return DX.subjectCount(id) > 0; }).length;
      var total = subjects.filter(function (s) { return DX.subjectCount(s.id) > 0; }).length;
      var rows = subjects.map(function (s) {
        var n = DX.subjectCount(s.id), on = (P.customSubjects || []).indexOf(s.id) > -1;
        return '<button type="button" class="chip toggle subject-choice' + (n ? '' : ' empty') + '" data-act="custom-sub" data-id="' + esc(s.id) + '"' +
          (n ? '' : ' disabled') + ' aria-pressed="' + on + '"><span>' + esc(s.name) + '</span><small>' + (n ? n + ' questions' : 'No questions yet') + '</small></button>';
      }).join('');
      return '<div class="wrap stack"><button class="backtop" data-act="topics" type="button">← Back to practice</button>' +
        '<header><p class="eyebrow">Custom practice · 1 of 2</p><h1>Choose your subjects</h1>' +
        '<p class="lede">Select the subjects you want to combine. You can then keep whole subjects or narrow the selection to particular areas and topics.</p></header>' +
        '<div class="row tight"><button class="btn ghost small" data-act="custom-all">Select all available</button>' +
        '<button class="btn ghost small" data-act="custom-none">Clear selection</button></div>' +
        '<section class="section"><div class="chips subject-choices">' + rows + '</div>' +
        '<p class="muted">' + selectedCount + ' of ' + total + ' subjects selected</p></section>' +
        '<section class="row stickystart"><button class="btn primary" data-act="custom-refine"' + (selectedCount ? '' : ' disabled') + '>Continue to areas and topics</button>' +
        '<button class="btn ghost" data-act="topics">Cancel</button></section></div>';
    }
    var chosen = P.customSubjects || [], selected = P.customTopicIds || [];
    var selectedQuestions = scopeQs({ kind: "custom", topicIds: selected }).length;
    var h = '<div class="wrap stack"><button class="backtop" data-act="custom-back" type="button">← Change subjects</button>' +
      '<header><p class="eyebrow">Custom practice · 2 of 2</p><h1>Choose areas and topics</h1>' +
      '<p class="lede">All available topics in your chosen subjects start included. If you only want topics you have covered in class, clear a subject or area, then tick just the topics you want. The green checkmarks show exactly what will be practised.</p></header>' +
      '<section class="row tight"><button class="btn ghost small" data-act="custom-reset">Select all topics in chosen subjects</button>' +
      '<button class="btn ghost small" data-act="custom-clear-topics">Clear every topic</button></section>';
    subjects.forEach(function (sub) {
      if (chosen.indexOf(sub.id) < 0) return;
      var subTopics = [];
      sub.areas.forEach(function (a) { subTopics = subTopics.concat(topicIdsForArea(a)); });
      var subSelected = subTopics.filter(function (id) { return selected.indexOf(id) > -1; }).length;
      var subOn = subTopics.length > 0 && subSelected === subTopics.length;
      var subStatus = !subSelected ? 'None included' : (subOn ? 'All included' : 'Partially included');
      var subQuestions = scopeQs({ kind: "custom", topicIds: subTopics.filter(function (id) { return selected.indexOf(id) > -1; }) }).length;
      h += '<details class="acc subj custom-subject" data-subject-id="' + esc(sub.id) + '"><summary><span>' + esc(sub.name) + '</span><small>' + (subOn ? '✓ All topics included' : (subSelected ? '◐ Custom selection' : '○ No topics selected')) + ' · ' + subSelected + '/' + subTopics.length + ' topics · ' + subQuestions + ' questions</small></summary>' +
        '<section class="section subjbody"><p class="hint custom-sub-help">Choose the whole subject, or clear it and pick only the topics covered in class.</p><div class="shead">' +
        '<button class="btn ghost small" data-act="custom-sub-all" data-id="' + esc(sub.id) + '" aria-pressed="' + subOn + '">Select all topics</button>' +
        '<button class="btn ghost small" data-act="custom-sub-clear" data-id="' + esc(sub.id) + '">Clear subject</button></div>';
      sub.areas.forEach(function (a) {
        var ids = topicIdsForArea(a), n = ids.filter(function (id) { return selected.indexOf(id) > -1; }).length;
        var areaOn = ids.length > 0 && n === ids.length;
        var areaStatus = !n ? 'None' : (areaOn ? 'All' : 'Some');
        var areaQuestions = scopeQs({ kind: "custom", topicIds: ids.filter(function (id) { return selected.indexOf(id) > -1; }) }).length;
        var areaChecked = ids.length > 0 && n === ids.length;
        var areaMixed = n > 0 && n < ids.length;
        h += '<div class="custom-area-row"><button type="button" class="custom-scope-check' + (areaChecked ? ' is-checked' : (areaMixed ? ' is-mixed' : '')) + '" role="checkbox" aria-checked="' + (areaMixed ? 'mixed' : areaChecked) + '" aria-label="' + (areaChecked ? 'Remove all topics from ' : 'Include all topics in ') + esc(a.name) + '" data-act="custom-area" data-id="' + esc(a.id) + '"><span aria-hidden="true">' + (areaChecked ? '✓' : (areaMixed ? '−' : '')) + '</span></button><details class="acc custom-area" data-area-id="' + esc(a.id) + '"><summary><span>' + esc(a.name) + '</span><small>' + (areaChecked ? '✓ All included' : (areaMixed ? '◐ Partially included' : '○ None included')) + ' · ' + n + '/' + ids.length + ' topics · ' + areaQuestions + ' questions</small></summary><div class="topics">';
        a.topics.forEach(function (t) {
          if (!t.count) {
            h += '<button class="topic empty" disabled><span>' + esc(t.name) + '</span><small>none yet</small></button>';
            return;
          }
          var on = selected.indexOf(t.id) > -1;
          h += '<button type="button" class="topic custom-topic-check' + (on ? ' selected' : '') + '" data-act="custom-topic" data-id="' + esc(t.id) + '" role="checkbox" aria-checked="' + on + '"><span class="custom-topic-mark" aria-hidden="true">' + (on ? '✓' : '') + '</span><span class="custom-topic-name">' + esc(t.name) + '</span><small>' + t.count + ' questions · ' + (on ? 'Included' : 'Not included') + '</small></button>';
        });
        h += '</div></details></div>';
      });
      h += '</section></details>';
    });
    var selectedNames = [];
    subjects.forEach(function (sub) {
      if (chosen.indexOf(sub.id) < 0) return;
      sub.areas.forEach(function (area) { area.topics.forEach(function (topic) {
        if (topic.count > 0 && selected.indexOf(topic.id) > -1) selectedNames.push(esc(sub.name + ' · ' + area.name + ' · ' + topic.name));
      }); });
    });
    return h + '<section class="section custom-selection-summary"><div><b>' + selected.length + ' topics selected</b><span class="muted">' + selectedQuestions + ' questions included</span></div>' +
      (selectedNames.length ? '<details><summary>Review exactly what is included</summary><ul>' + selectedNames.map(function (name) { return '<li>' + name + '</li>'; }).join('') + '</ul></details>' : '') +
      '</section>' +
      '<section class="row stickystart"><button class="btn primary" data-act="custom-finish"' + (selectedQuestions ? '' : ' disabled') + '>Continue · ' + selectedQuestions + ' questions</button>' +
      '<button class="btn ghost" data-act="custom-back">Back</button></section></div>';
  }

  /* Keep the student's place in the long topic tree while checkboxes update. */
  function renderCustomPreservingOpen() {
    var openSubjects = [], openAreas = [], y = window.scrollY;
    if (app) {
      Array.prototype.forEach.call(app.querySelectorAll("details.custom-subject[open]"), function (el) { openSubjects.push(el.getAttribute("data-subject-id")); });
      Array.prototype.forEach.call(app.querySelectorAll("details.custom-area[open]"), function (el) { openAreas.push(el.getAttribute("data-area-id")); });
    }
    render();
    if (app) {
      openSubjects.forEach(function (id) {
        var el = app.querySelector('details.custom-subject[data-subject-id="' + id + '"]');
        if (el) el.open = true;
      });
      openAreas.forEach(function (id) {
        var el = app.querySelector('details.custom-area[data-area-id="' + id + '"]');
        if (el) el.open = true;
      });
    }
    window.scrollTo(0, y);
  }

  /* ---------- setup ---------- */
  function filtered() {
    var pool = scopeQs(P.scope);
    return pool.filter(function (q) { return P.subs.indexOf(subOf(q)) > -1; });
  }
  function setupView() {
    var pool = scopeQs(P.scope);
    var subs = unique(pool.map(subOf));
    var sel = filtered().length;
    var customValid = !P.customCount || (/^\d+$/.test(String(P.count)) && Number.isInteger(Number(P.count)) && Number(P.count) >= 1);
    var counts = [["all", "All available"]];
    [5, 10, 15, 20, 30, 50].forEach(function (n) { counts.push([String(n), String(n)]); });
    var requested = P.count === "all" ? sel : Number(P.count), enough = requested > 0 && requested <= sel;
    var h = '<div class="wrap stack"><button class="backtop" data-act="topics" type="button">\u2190 Choose another topic</button><header><p class="eyebrow">Practice setup</p><h1>' + esc(scopeName(P.scope)) + '</h1>' +
      '<p class="lede">' + pool.length + ' questions available.' + (DX.loadingQuestions ? ' More questions are still loading; this list will update as they arrive.' : '') + '</p></header>';
    if (subs.length > 1) {
      var chips = '<div class="row tight"><button class="btn ghost small" data-act="suball">Select all</button><button class="btn ghost small" data-act="subnone">Clear</button></div><div class="chips">' + subs.map(function (s) {
        return '<button class="chip toggle" data-act="sub" data-v="' + esc(s) + '" aria-pressed="' + (P.subs.indexOf(s) > -1) + '">' + esc(s) + '</button>';
      }).join("") + '</div>';
      if (subs.length > 12) h += '<details class="acc secs"' + (P.secOpen ? " open" : "") + '><summary><span>Sections</span><small>' + P.subs.length + ' of ' + subs.length + ' selected</small></summary><div class="secbody">' + chips + '</div></details>';
      else h += '<section class="section"><p class="label">Sections</p>' + chips + '</section>';
    }
    h += '<section class="section"><p class="label">Mode</p><div class="seg">' +
      '<button data-act="mode" data-v="study" aria-pressed="' + (P.mode === "study") + '"><b>Study</b><span>See the explanation after every answer</span></button>' +
      '<button data-act="mode" data-v="exam" aria-pressed="' + (P.mode === "exam") + '"><b>Exam</b><span>No feedback until you finish</span></button></div></section>' +
      '<section class="section"><p class="label">How many</p><div class="chips">' + counts.map(function (c) {
        return '<button class="chip toggle" data-act="count" data-v="' + c[0] + '" aria-pressed="' + (!P.customCount && P.count === c[0]) + '">' + c[1] + '</button>';
      }).join("") + '</div><div class="field"><label class="label" for="pk-count">Or enter an exact number</label><input id="pk-count" type="number" min="1" step="1" inputmode="numeric" placeholder="e.g. 20" value="' + (P.customCount ? esc(P.count) : '') + '"><p class="hint">Enter your desired number. Starting unlocks when enough questions have loaded (' + sel + ' available so far).</p></div></section>' +
      '<section class="row stickystart"><button class="btn primary" data-act="start"' + (!enough || !customValid ? " disabled" : "") + '>Start · ' + (P.count === "all" ? sel : requested) + ' questions</button>' +
      '<button class="btn ghost" data-act="topics">Back</button></section></div>';
    return h;
  }

  /* ---------- report a problem ---------- */
  function reportHtml(q) {
    var C = DX.cloud;
    if (!C || !C.ok) return "";
    var R = P.report && P.report.id === q.id ? P.report : null;
    if (!R) {
      if (!C.canReport()) return '<a class="linkbtn" href="#account">Sign in to report a problem</a>';
      return '<button class="linkbtn" data-act="rep-open" data-id="' + esc(q.id) + '">Report a problem with this question</button>';
    }
    if (R.status === "sent") return '<p class="hint" role="status" style="padding:10px 0">Thanks. Your report was sent for review.</p>';
    var busy = R.status === "sending";
    var opts = Object.keys(C.reasons).map(function (k) {
      return '<option value="' + k + '"' + ((R.reason || "wrong_answer") === k ? " selected" : "") + '>' + esc(C.reasons[k]) + '</option>';
    }).join("");
    return '<div class="reportbox"><div class="field"><label class="label" for="rp-reason">What is wrong?</label><select id="rp-reason">' + opts + '</select></div>' +
      '<div class="field"><label class="label" for="rp-note">Details (optional)</label><textarea id="rp-note" maxlength="500" placeholder="For example: the textbook says otherwise, with the page or chapter if you have it">' + esc(R.note || "") + '</textarea></div>' +
      (R.msg ? '<p class="note bad" role="alert">' + esc(R.msg) + '</p>' : "") +
      '<div class="row tight"><button class="btn primary small" data-act="rep-send"' + (busy ? " disabled" : "") + '>' + (busy ? "Sending…" : "Send report") + '</button>' +
      '<button class="btn ghost small" data-act="rep-cancel"' + (busy ? " disabled" : "") + '>Cancel</button></div></div>';
  }
  function keepScroll() { var y = window.scrollY; render(); window.scrollTo(0, y); }
  // Keep the active question in view below the sticky site header; don't jump to document top.
  function scrollToQuestion() {
    // The question view is rendered directly into #app; it has no .practice
    // wrapper. Target the live stem so Next/Skip never preserve the old scroll.
    if (!P.run || P.run.done) return;
    var target = document.querySelector("#app .qtext");
    if (!target) return;
    var bar = document.querySelector(".bar");
    var offset = 0;
    // On mobile the site header is static and should scroll away; only offset
    // for it when CSS actually makes it sticky (e.g. wider layouts).
    if (bar && window.getComputedStyle(bar).position === "sticky") {
      offset = bar.getBoundingClientRect().height;
    }
    var y = window.pageYOffset + target.getBoundingClientRect().top - offset - 12;
    window.scrollTo(0, Math.max(0, y));
  }

  /* ---------- run ---------- */
  function startRun(list) {
    var ordered = P.scope && P.scope.kind === "adaptive" ? list.slice() : DX.shuffle(list);
    var items = ordered.map(function (q) {
      return { q: q, order: DX.optOrder(q.options), pick: null };
    });
    P.run = { items: items, i: 0, done: false, startedAt: Date.now() };
    P.showAll = false; P.view = "run"; P.report = null;
  }
  function questionView() {
    var r = P.run, it = r.items[r.i], q = it.q, study = P.mode === "study";
    var locked = study && it.pick !== null, total = r.items.length;
    var answered = r.items.filter(function (x) { return x.pick !== null; });
    var right = answered.filter(function (x) { return x.pick === x.q.answer; }).length;
    var opts = it.order.map(function (oi, k) {
      var cls = "opt";
      if (it.pick === oi) cls += " sel";
      if (locked) {
        cls = "opt";
        if (oi === q.answer) cls += " correct"; else if (it.pick === oi) cls += " wrong"; else cls += " dim";
      }
      return '<button class="' + cls + '" data-act="pick" data-oi="' + oi + '"' + (locked ? ' aria-disabled="true"' : "") + '><span class="k">' + LETTERS[k] + '</span><span>' + esc(q.options[oi]) + '</span></button>';
    }).join("");
    var explain = "";
    if (locked) {
      var ok = it.pick === q.answer;
      explain = '<div class="explain ' + (ok ? "ok" : "no") + '"><p class="verdict">' + (ok ? "Correct" : "Not quite") + '</p><p>' + esc(q.explain) + '</p></div>';
    }
    var last = r.i === total - 1;
    var nav = r.items.map(function (x, i) {
      var state = x.pick === null ? "unanswered" : "answered";
      return '<button type="button" class="practice-nav-item ' + state + (i === r.i ? ' current' : '') + '" data-act="goto" data-index="' + i + '" aria-label="Question ' + (i + 1) + ', ' + state + '">' + (i + 1) + '</button>';
    }).join("");
    return '<div class="wrap ' + (locked ? "locked" : "") + '">' +
      '<div class="top"><span>Question ' + (r.i + 1) + ' of ' + total + (study ? " · " + right + "/" + answered.length + " correct" : "") + '</span><button data-act="quit">Quit</button></div>' +
      '<div class="track"><i style="width:' + DX.pct(r.items.slice(0, r.i + 1).filter(function (x) { return x.pick !== null; }).length, total) + '%"></i></div>' +
      '<div class="practice-question-nav"><div class="practice-nav-legend"><span>Answered</span><span>Unanswered</span></div><div class="practice-nav-grid">' + nav + '</div></div>' +
      '<div class="chips" style="margin-top:18px"><span class="chip">' + esc(subOf(q)) + '</span><span class="chip">' + (LEVELS[q.level] || "Core") + '</span>' + (q.verified ? '<span class="chip">Verified</span>' : '<span class="chip warn">Unverified</span>') + '</div>' +
      DX.qImg(q) + '<h2 class="qtext">' + esc(q.q) + '</h2><div class="opts">' + opts + '</div>' + explain +
      (locked ? '<section class="dx-media-launch"><button class="btn ghost small" data-act="media">Explore visual references for this topic</button><div id="dx-media-results" aria-live="polite"></div></section>' : '') +
      '<div>' + reportHtml(q) + '</div>' +
      '<div class="actions practice-run-actions"><button class="btn ghost" data-act="previous"' + (r.i === 0 ? ' disabled' : '') + '>Previous</button><button class="btn primary" data-act="advance">' + (it.pick !== null ? (last ? "See results" : "Next question") : (last ? "Finish session" : "Skip question")) + '</button></div></div>';
  }
  function finish() {
    P.run.done = true;
    var items = P.run.items, attempted = items.filter(function (x) { return x.pick !== null && x.pick !== undefined; });
    var correct = attempted.filter(function (x) { return x.pick === x.q.answer; }).length, byTopic = {};
    items.forEach(function (x) { var id = x.q.topic || "unknown", g = byTopic[id] || (byTopic[id] = { total: 0, answered: 0, correct: 0 }); g.total++; if (x.pick !== null && x.pick !== undefined) { g.answered++; if (x.pick === x.q.answer) g.correct++; } });
    var res = attempted.map(function (x) { return { id: x.q.id, ok: x.pick === x.q.answer }; });
    if (res.length) { DX.record(res); if (DX.cloud) DX.cloud.submit(res); }
    if (P.trackerContext && DX.trackerBridge) { DX.trackerBridge.record(P.trackerContext, { source: "dxdrill", mode: P.mode, title: P.trackerContext.title || "Tracker topic", startedAt: P.run.startedAt || 0, finishedAt: Date.now(), total: items.length, answered: attempted.length, correct: correct, accuracy: items.length ? Math.round(correct / items.length * 100) : 0, byTopic: byTopic, questionFormats: { mcq: items.length, trueFalseStems: 0 } }); P.trackerContext = null; DX.store.set(TRACKER_KEY, null); }
  }
  /* After a run, offer true/false stems on the same topics, if there are any. */
  function tfOffer(items) {
    if (!DX.tfStems || !DX.tfStems.length) return "";
    var tops = {}; items.forEach(function (x) { tops[x.q.topic] = 1; });
    var n = DX.tfStems.filter(function (t) { return tops[t.topic]; }).length;
    if (!n) return "";
    var names = Object.keys(tops).filter(function (t) { return DX.tfStems.some(function (st) { return st.topic === t; }); }).map(function (t) { return DX.topicById[t] ? DX.topicById[t].name : t; });
    return '<section class="section stack"><p><b>Try it exam style.</b> There ' + (n === 1 ? "is 1 true/false stem" : "are " + n + " true/false stems") + ' on ' + (names.length > 2 ? "these topics" : esc(names.join(" and "))) + '.</p>' +
      '<div class="row"><button class="btn primary" data-act="totf">Try true/false on this</button></div></section>';
  }

  function resultsView() {
    var items = P.run.items, n = items.length;
    var attempted = items.filter(function (x) { return x.pick !== null && x.pick !== undefined; });
    var right = attempted.filter(function (x) { return x.pick === x.q.answer; });
    var missed = attempted.filter(function (x) { return x.pick !== x.q.answer; });
    var skipped = n - attempted.length;
    var p = DX.pct(right.length, attempted.length);
    var verdict = p >= 90 ? "Exam ready." : p >= 75 ? "Solid. Tighten the weak spots." : p >= 60 ? "Getting there. Review what you missed." : "Go back to your notes, then retry.";
    var by = {}, order = [];
    items.forEach(function (x) {
      var s = subOf(x.q);
      if (!by[s]) { by[s] = { c: 0, n: 0 }; order.push(s); }
      if (x.pick !== null && x.pick !== undefined) { by[s].n++; if (x.pick === x.q.answer) by[s].c++; }
    });
    var bars = order.map(function (s) {
      var b = by[s], v = DX.pct(b.c, b.n), cls = v < 60 ? "low" : v < 85 ? "mid" : ""; if (!b.n) return "";
      return '<div class="bar ' + cls + '"><div class="meta"><span>' + esc(s) + '</span><span>' + b.c + '/' + b.n + '</span></div><div class="t"><i style="width:' + v + '%"></i></div></div>';
    }).join("");
    var show = P.showAll ? items : items.filter(function (x) { return x.pick === null || x.pick === undefined || x.pick !== x.q.answer; });
    var rev = show.length ? show.map(function (x) {
      var skipped = x.pick === null || x.pick === undefined, ok = !skipped && x.pick === x.q.answer;
      return '<article><span class="st ' + (ok ? "c" : "m") + '">' + (skipped ? "Skipped" : ok ? "Correct" : "Missed") + ' · ' + esc(subOf(x.q)) + '</span>' + DX.qImg(x.q, "small") + '<p class="q">' + esc(x.q.q) + '</p><p class="ans">' +
        (skipped ? '<span class="x">You skipped this question.</span><br>' : ok ? "" : '<span class="x">Your answer: ' + esc(x.q.options[x.pick]) + '</span><br>') + '<span class="v">' + (ok ? "Answer: " : "Correct: ") + esc(x.q.options[x.q.answer]) + '</span></p><p class="why">' + esc(x.q.explain) + '</p></article>';
    }).join("") : '<div class="empty-note">No missed questions. Switch to all answers to re-read the explanations.</div>';
    return '<div class="wrap stack"><header><p class="eyebrow">Results · ' + (P.mode === "exam" ? "Exam" : "Study") + ' · ' + esc(scopeName(P.scope)) + '</p>' +
      '<div class="score" style="margin-top:8px"><span class="big">' + p + '%</span><span class="of">' + right.length + ' of ' + attempted.length + ' attempted correct</span></div><p class="lede">' + verdict + '</p><p class="hint">' + skipped + ' skipped · ' + attempted.length + ' attempted of ' + n + '</p></header>' +
      '<section class="section"><p class="label">By section</p><div class="bars">' + bars + '</div></section>' +
      '<section class="row">' + (missed.length ? '<button class="btn primary" data-act="retry">Retry the ' + missed.length + ' missed</button>' : "") +
      '<button class="btn" data-act="again">Same set, new order</button><button class="btn ghost" data-act="topics">Choose another topic</button></section>' +
      tfOffer(items) +
      '<section class="section"><div class="row" style="align-items:center"><h2 style="flex:2 1 200px">' + (P.showAll ? "All answers" : "Questions to review") + '</h2><button class="btn ghost" data-act="toggle">' + (P.showAll ? "Show missed only" : "Show all answers") + '</button></div><div class="rev">' + rev + '</div></section></div>';
  }

  /* Keep a practice run in progress on this device, so a phone call, a sleeping phone or a reloaded tab does not lose it. */
  var KEY = "dx.practice.run", TRACKER_KEY = "dx.practice.trackerContext", restored = false;
  P.trackerContext = DX.store.get(TRACKER_KEY, null);
  function saveRun() {
    try {
      if (P.view === "run" && P.run && !P.run.done && P.scope) {
        DX.store.set(KEY, { t: Date.now(), scope: P.scope, subs: P.subs, mode: P.mode, count: P.count, i: P.run.i,
          items: P.run.items.map(function (x) { return { id: x.q.id, order: x.order, pick: x.pick }; }), trackerContext: P.trackerContext, startedAt: P.run.startedAt });
      } else if (!P.resumeAvailable) DX.store.set(KEY, null);
    } catch (e) { }
  }
  function restoreRun(accept) {
    restored = true;
    try {
      var s = DX.store.get(KEY, null);
      if (!s || !s.items || !s.items.length || Date.now() - s.t > 7 * 864e5) { DX.store.set(KEY, null); P.resumeAvailable = false; return false; }
      if (!accept) { P.resumeAvailable = true; return true; }
      P.resumeAvailable = false;
      var byId = {}; DX.questions.forEach(function (q) { byId[q.id] = q; });
      var items = s.items.map(function (x) {
        var q = byId[x.id], order = x.order;
        if (!q || !Array.isArray(order) || order.length !== q.options.length) return null;
        var valid = {}, good = true;
        order.forEach(function (v) { if (!Number.isInteger(v) || v < 0 || v >= q.options.length || valid[v]) good = false; valid[v] = true; });
        if (!good || Object.keys(valid).length !== q.options.length) return null;
        var pick = x.pick;
        if (pick !== null && pick !== undefined && (!Number.isInteger(pick) || pick < 0 || pick >= q.options.length)) return null;
        return { q: q, order: order.slice(), pick: pick == null ? null : pick };
      });
      if (items.some(function (x) { return !x; })) { DX.store.set(KEY, null); return; } /* Reject stale or malformed saved questions/options safely. */
      var index = Number(s.i);
      if (!isFinite(index) || index < 0 || Math.floor(index) !== index || index >= items.length) index = 0;
      P.scope = s.scope; P.subs = Array.isArray(s.subs) ? s.subs : []; P.mode = s.mode === "exam" ? "exam" : "study"; P.count = s.count || "all";
      P.trackerContext = s.trackerContext || DX.store.get(TRACKER_KEY, null); P.run = { items: items, i: index, done: false, startedAt: Number(s.startedAt) || Number(s.t) || Date.now() }; P.view = "run"; P.resumed = true; return true;
    } catch (e) { DX.store.set(KEY, null); P.resumeAvailable = false; return false; }
  }
  function render(el) {
    if (el) app = el;
    if (P.view === "pick" && DX.cloud && DX.cloud.loadReviewMistakes) DX.cloud.loadReviewMistakes();
    if (P.view === "pick" && DX.cloud && DX.cloud.loadLearningProgress) DX.cloud.loadLearningProgress();
    if (!restored && DX.questions && DX.questions.length && !DX.loadingQuestions && !(P.run && !P.run.done)) restoreRun(false);
    var h;
    var rn = document.getElementById("rp-note"), rr = document.getElementById("rp-reason");
    if (P.report && rn) { P.report.note = rn.value; if (rr) P.report.reason = rr.value; }
    if (P.view === "custom") h = customView();
    else if (P.view === "pick" || !P.scope) h = pickView();
    else if (P.view === "setup") h = setupView();
    else if (P.run && P.run.done) h = resultsView();
    else if (P.run) h = questionView();
    else h = pickView();
    if (P.resumed && P.view === "run") { h = '<div class="wrap"><p class="note" role="status">Picked up where you left off.</p></div>' + h; P.resumed = false; }
    app.innerHTML = h; saveRun();
  }

  function pickAnswer(oi) {
    var it = P.run.items[P.run.i];
    if (P.mode === "study" && it.pick !== null) return;
    it.pick = oi;
    var y = window.scrollY; render(); if (P.mode === "study") window.scrollTo(0, y); else scrollToQuestion();
    if (P.mode === "study" && DX.fx) {   /* a quick tick or shake, and a short sound */
      var ok = oi === it.q.answer;
      DX.fx.add(document.querySelector(ok ? ".opt.correct" : ".opt.wrong"), ok ? "fx-pop" : "fx-shake");
      DX.fx.play(ok ? "ok" : "bad"); DX.fx.buzz(ok ? 15 : 40);
    }
  }
  function next() {
    var r = P.run;
    if (r.i === r.items.length - 1) finish(); else r.i++;
    render(); scrollToQuestion();
  }

  function onClick(e) {
    var b = e.target.closest("[data-act]");
    if (!b || b.disabled) return;
    var a = b.getAttribute("data-act");
    if (a === "resume") { if (restoreRun(true)) { render(); scrollToQuestion(); } else render(); }
    else if (a === "fresh") { DX.store.set(KEY, null); P.trackerContext = null; DX.store.set(TRACKER_KEY, null); P.resumeAvailable = false; restored = true; render(); }
    else if (a === "media") {
      var item = P.run && P.run.items[P.run.i], target = document.getElementById("dx-media-results");
      if (item && target && DX.media) DX.media.render(target, mediaContext(item.q));
    } else if (a === "rep-open") { P.report = { id: b.getAttribute("data-id"), status: "form", reason: "wrong_answer", note: "" }; keepScroll(); }
    else if (a === "rep-cancel") { P.report = null; keepScroll(); }
    else if (a === "rep-send") {
      var R = P.report; if (!R || R.status === "sending") return;
      var rn = document.getElementById("rp-note"), rr = document.getElementById("rp-reason");
      R.note = rn ? rn.value.trim() : ""; R.reason = rr ? rr.value : "other"; R.status = "sending"; R.msg = "";
      keepScroll();
      DX.cloud.report(R.id, R.reason, R.note).then(function (res) {
        if (P.report !== R) return;
        if (res.ok) R.status = "sent"; else { R.status = "form"; R.msg = res.error; }
        keepScroll();
      });
    }
    else if (a === "custom") {
      P.customSubjects = []; P.customStep = "subjects"; P.customTopicIds = [];
      P.view = "custom"; P.scope = null; P.run = null;
      render(); window.scrollTo(0, 0);
    } else if (a === "custom-sub" || a === "custom-all" || a === "custom-none") {
      if (!P.customSubjects) P.customSubjects = [];
      if (a === "custom-sub") {
        var sid = b.getAttribute("data-id"), si = P.customSubjects.indexOf(sid);
        if (si > -1) P.customSubjects.splice(si, 1); else if (DX.subjectCount(sid) > 0) P.customSubjects.push(sid);
      } else if (a === "custom-all") {
        P.customSubjects = DX.curriculum.subjects.filter(function (s) { return DX.subjectCount(s.id) > 0; }).map(function (s) { return s.id; });
      } else P.customSubjects = [];
      var cy = window.scrollY; render(); window.scrollTo(0, cy);
    } else if (a === "custom-refine") {
      var chosenSubjects = (P.customSubjects || []).filter(function (id) { return DX.subjectCount(id) > 0; });
      if (!chosenSubjects.length) return;
      P.customSubjects = chosenSubjects;
      P.customTopicIds = topicsForSubjects(chosenSubjects);
      P.customStep = "topics"; render(); window.scrollTo(0, 0);
    } else if (a === "custom-back") {
      P.customStep = "subjects"; render(); window.scrollTo(0, 0);
    } else if (a === "custom-reset") {
      P.customTopicIds = topicsForSubjects(P.customSubjects || []); renderCustomPreservingOpen();
    } else if (a === "custom-sub-clear") {
      var clearSub = DX.curriculum.subjects.filter(function (x) { return x.id === b.getAttribute("data-id"); })[0];
      var clearIds = [];
      if (clearSub) clearSub.areas.forEach(function (ar) { clearIds = clearIds.concat(topicIdsForArea(ar)); });
      P.customTopicIds = (P.customTopicIds || []).filter(function (id) { return clearIds.indexOf(id) < 0; });
      renderCustomPreservingOpen();
    } else if (a === "custom-clear-topics") {
      P.customTopicIds = []; renderCustomPreservingOpen();
    } else if (a === "custom-sub-all" || a === "custom-area" || a === "custom-topic") {
      var ids = [];
      if (a === "custom-sub-all") {
        var selectedSub = DX.curriculum.subjects.filter(function (x) { return x.id === b.getAttribute("data-id"); })[0];
        if (selectedSub) selectedSub.areas.forEach(function (ar) { ids = ids.concat(topicIdsForArea(ar)); });
      } else if (a === "custom-area") {
        DX.curriculum.subjects.forEach(function (x) { x.areas.forEach(function (ar) {
          if (ar.id === b.getAttribute("data-id")) ids = topicIdsForArea(ar);
        }); });
      } else ids = [b.getAttribute("data-id")];
      if (!P.customTopicIds) P.customTopicIds = [];
      var allSelected = ids.length > 0 && ids.every(function (id) { return P.customTopicIds.indexOf(id) > -1; });
      if (a === "custom-topic") {
        var topicIndex = P.customTopicIds.indexOf(ids[0]);
        if (topicIndex > -1) P.customTopicIds.splice(topicIndex, 1);
        else P.customTopicIds.push(ids[0]);
      } else if (a === "custom-area" && allSelected) {
        ids.forEach(function (id) { var ix = P.customTopicIds.indexOf(id); if (ix > -1) P.customTopicIds.splice(ix, 1); });
      } else {
        ids.forEach(function (id) { if (P.customTopicIds.indexOf(id) < 0) P.customTopicIds.push(id); });
      }
      renderCustomPreservingOpen();
    } else if (a === "custom-finish") {
      var topicIds = (P.customTopicIds || []).slice();
      if (!topicIds.length) return;
      P.scope = { kind: "custom", topicIds: topicIds };
      P.subs = unique(scopeQs(P.scope).map(subOf)); P.count = "all"; P.customCount = false; P.mode = "study";
      P.view = "setup"; P.run = null; P.secOpen = false;
      render(); window.scrollTo(0, 0);
    } else if (a === "daily-start") {
      P.scope = { kind: adaptiveCount() ? "adaptive" : "new" };
      P.subs = unique(scopeQs(P.scope).map(subOf)); P.count = scopeQs(P.scope).length > 15 ? "15" : "all"; P.customCount = false;
      P.mode = "study"; P.view = "setup"; P.run = null; render(); window.scrollTo(0, 0);
    } else if (a === "daily-tf") {
      DX.tfPreselect = Object.keys(weakTopicScores()); location.hash = "#truefalse";
    } else if (a === "scope") {
      P.scope = { kind: b.getAttribute("data-kind"), id: b.getAttribute("data-id") };
      P.subs = unique(scopeQs(P.scope).map(subOf)); P.count = "all"; P.customCount = false; P.view = "setup"; P.run = null; P.secOpen = false;
      render(); window.scrollTo(0, 0);
    } else if (a === "sub" || a === "suball" || a === "subnone") {
      if (a === "sub") {
        var v = b.getAttribute("data-v"), i = P.subs.indexOf(v);
        if (i > -1) P.subs.splice(i, 1); else P.subs.push(v);
      } else P.subs = a === "suball" ? unique(scopeQs(P.scope).map(subOf)) : [];
      P.trackerAutoSubs = false; P.secOpen = true; var y0 = window.scrollY; render(); window.scrollTo(0, y0);
    } else if (a === "mode") { P.mode = b.getAttribute("data-v"); render(); }
    else if (a === "count") { P.count = b.getAttribute("data-v"); P.customCount = false; render(); }
    else if (a === "start") {
      var list = filtered(), requested = P.count === "all" ? list.length : Number(P.count);
      if (!Number.isInteger(requested) || requested < 1 || requested > list.length) return;
      if (P.count !== "all") list = DX.shuffle(list).slice(0, requested);
      startRun(list); render(); scrollToQuestion();
    } else if (a === "pick") pickAnswer(parseInt(b.getAttribute("data-oi"), 10));
    else if (a === "next" || a === "skip" || a === "advance") next();
    else if (a === "previous") { if (P.run && P.run.i > 0) { P.run.i--; render(); scrollToQuestion(); } }
    else if (a === "goto") { var targetIndex = parseInt(b.getAttribute("data-index"), 10); if (Number.isInteger(targetIndex) && targetIndex >= 0 && targetIndex < P.run.items.length) { P.run.i = targetIndex; render(); scrollToQuestion(); } }
    else if (a === "quit" || a === "topics") { P.run = null; P.trackerContext = null; DX.store.set(TRACKER_KEY, null); P.view = "pick"; render(); window.scrollTo(0, 0); }
    else if (a === "toggle") { P.showAll = !P.showAll; var y = window.scrollY; render(); window.scrollTo(0, y); }
    else if (a === "retry") { startRun(P.run.items.filter(function (x) { return x.pick !== x.q.answer; }).map(function (x) { return x.q; })); render(); scrollToQuestion(); }
    else if (a === "totf") {
      var seen = {}; P.run.items.forEach(function (x) { seen[x.q.topic] = 1; });
      DX.tfPreselect = Object.keys(seen); location.hash = "#truefalse";
    }
    else if (a === "again") { startRun(P.run.items.map(function (x) { return x.q; })); render(); scrollToQuestion(); }
  }
  function onKey(e) {
    if (P.view !== "run" || !P.run || P.run.done) return;
    var k = LETTERS.indexOf(e.key.toUpperCase());
    var it = P.run.items[P.run.i];
    if (e.key.length === 1 && k > -1 && k < it.order.length) pickAnswer(it.order[k]);
    else if (e.key === "Enter" && it.pick !== null) next();
  }

  function onInput(e) {
    if (!e.target) return;
    if (e.target.id === "pk-count") {
      P.customCount = true; P.count = e.target.value;
      var amount = Number(P.count), available = filtered().length, valid = /^\d+$/.test(P.count) && Number.isInteger(amount) && amount >= 1;
      var startButton = app && app.querySelector('[data-act="start"]');
      if (startButton) { startButton.disabled = !valid || amount > available; startButton.textContent = !valid ? "Enter a whole number" : amount > available ? "Waiting for " + amount + " questions · " + available + " available" : "Start · " + amount + " questions"; }
      return;
    }
    if (e.target.id !== "pk-find") return;
    var q = e.target.value.trim().toLowerCase(), root = document.getElementById("app"), any = false;
    Array.prototype.forEach.call(root.querySelectorAll("details.subj"), function (sub) {
      var subHit = false;
      Array.prototype.forEach.call(sub.querySelectorAll("details.acc:not(.subj)"), function (ac) {
        var hit = false;
        Array.prototype.forEach.call(ac.querySelectorAll(".topic"), function (t) {
          var m = !q || t.textContent.toLowerCase().indexOf(q) > -1; t.hidden = !m; if (m) hit = true;
        });
        ac.hidden = !hit; if (q) ac.open = hit; if (hit) subHit = true;
      });
      sub.hidden = !subHit; if (q) sub.open = subHit; if (subHit) any = true;
    });
    var none = document.getElementById("pk-none"); if (none) none.hidden = !q || any;
  }

    function refreshProgress() {
    if (!app || (location.hash || "#home").slice(1).split(/[?\\/]/)[0] !== "practice") return;
    if ((P.view !== "pick" && P.view !== "setup") || (P.run && !P.run.done)) return;
    var root = document.getElementById("app");
    var y = window.scrollY;
    var find = document.getElementById("pk-find");
    var query = find ? find.value : "";
    var focused = find && document.activeElement === find;
    var start = focused && typeof find.selectionStart === "number" ? find.selectionStart : null;
    var end = focused && typeof find.selectionEnd === "number" ? find.selectionEnd : null;
    var countInput = document.getElementById("pk-count"), countFocused = countInput && document.activeElement === countInput;
    var countStart = countFocused && typeof countInput.selectionStart === "number" ? countInput.selectionStart : null;
    var countEnd = countFocused && typeof countInput.selectionEnd === "number" ? countInput.selectionEnd : null;
    var open = [];
    if (P.view === "pick" && root) {
      Array.prototype.forEach.call(root.querySelectorAll("details.subj"), function (sub) {
        var areas = [];
        Array.prototype.forEach.call(sub.querySelectorAll("details.acc:not(.subj)"), function (area) { areas.push(!!area.open); });
        open.push({ subject: !!sub.open, areas: areas });
      });
    }
    render();
    if (P.view === "pick" && root) {
      var subjects = root.querySelectorAll("details.subj");
      Array.prototype.forEach.call(subjects, function (sub, i) {
        var state = open[i];
        if (!state) return;
        sub.open = state.subject;
        Array.prototype.forEach.call(sub.querySelectorAll("details.acc:not(.subj)"), function (area, j) {
          if (typeof state.areas[j] === "boolean") area.open = state.areas[j];
        });
      });
      var input = document.getElementById("pk-find");
      if (input && query) {
        input.value = query;
        onInput({ target: input });
      }
      if (input && focused) {
        input.focus();
        if (start !== null && end !== null && input.setSelectionRange) input.setSelectionRange(start, end);
      }
    }
    if (countFocused) {
      var nextCount = document.getElementById("pk-count");
      if (nextCount) { nextCount.focus(); if (countStart !== null && countEnd !== null && nextCount.setSelectionRange) nextCount.setSelectionRange(countStart, countEnd); }
    }
    window.scrollTo(0, y);
  }

  /* Practice one curriculum topic directly, used by the account progress panel. */
  DX.practiceTopic = function (topicId) {
    if (!topicId || !scopeQs({ kind: "custom", topicIds: [topicId] }).length) return false;
    P.scope = { kind: "custom", topicIds: [topicId] };
    P.subs = unique(scopeQs(P.scope).map(subOf)); P.count = "all"; P.mode = "study";
    P.view = "setup"; P.run = null; P.secOpen = false;
    return true;
  };

  /* Launch a tracker topic across one or more mapped curriculum banks. The token
     makes route redraws idempotent without preventing a later deliberate relaunch. */
  var lastTrackerLaunch = "";
  DX.practiceTopics = function (topicIds, mode, token) {
    if (!Array.isArray(topicIds) || !topicIds.length || (P.run && !P.run.done) || DX.store.get(KEY, null)) return false;
    token = String(token || "");
    if (token && token === lastTrackerLaunch) { if (P.trackerAutoSubs) P.subs = unique(P.subs.concat(scopeQs(P.scope).map(subOf))); return true; }
    var ids = unique(topicIds.filter(function (id) { return !!(id && DX.topicById[id]); }));
    if (!ids.length || ids.length !== unique(topicIds).length) return false;
    P.scope = { kind: "custom", topicIds: ids };
    P.trackerContext = token && token.indexOf(":") > -1 ? { trackerId: token.split(":")[0], launchToken: token, title: ids.map(function (id) { return DX.topicById[id].name; }).join(", ") } : null;
    DX.store.set(TRACKER_KEY, P.trackerContext);
    var pool = scopeQs(P.scope);
    P.subs = unique(pool.map(subOf));
    P.trackerAutoSubs = true;
    P.count = pool.length > 30 ? "30" : pool.length ? "all" : "10";
    P.customCount = false;
    P.mode = mode === "exam" ? "exam" : "study";
    P.view = "setup"; P.run = null; P.secOpen = false;
    P.resumeAvailable = false; restored = true;
    lastTrackerLaunch = token;
    return true;
  };

  DX.practice = { render: render, onClick: onClick, onInput: onInput, onKey: onKey, leave: function () {}, isRunning: function () { return P.view === "run" && P.run && !P.run.done; }, needsDataRefresh: function () { return (P.view === "pick" || P.view === "setup") && !(P.run && !P.run.done); }, refreshProgress: refreshProgress, clearTrackerContext: function () { if (!(P.run && !P.run.done) && !DX.store.get(KEY, null)) { P.trackerContext = null; DX.store.set(TRACKER_KEY, null); } }, reset: function () { if (P.view === "run" && P.run && !P.run.done) return; P.view = "pick"; P.run = null; } };
})();
