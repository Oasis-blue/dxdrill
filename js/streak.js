/* Daily streak and small cheering toasts. Local-first, counted by the Lagos calendar day.
   A day counts once at least DAY_MIN questions have been finished in practice or Spotter that day. Qualifying dates sync to the account when signed in and online. */
(function () {
  var DX = window.DX, S = DX.store, esc = DX.esc;
  var DAY_MIN = 5, KEY = "dx.streak", TDONE = "dx.topicdone";

  function dayStr(ms) { return new Date(ms + 3600000).toISOString().slice(0, 10); }   /* Lagos is UTC+1, no daylight saving */
  function today() { return dayStr(Date.now()); }
  function yesterday() { return dayStr(Date.now() - 86400000); }
  function load() { var s = S.get(KEY, null); if (!s || typeof s !== "object") s = { c: 0, last: "", best: 0, d: "", n: 0 };
    if (!Array.isArray(s.days)) {
      s.days = [];
      if (s.last && s.c > 0) {
        for (var i = Math.max(0, s.c - 1); i >= 0; i--) {
          var dt = new Date(s.last + "T12:00:00Z"); dt.setUTCDate(dt.getUTCDate() - i);
          s.days.push(dt.toISOString().slice(0, 10));
        }
      }
    }
    return s; }

  /* What the home page shows: the streak as it stands right now (a missed day resets it to zero). */
  DX.streakInfo = function () {
    var s = load(), t = today(), y = yesterday();
    var n = s.d === t ? s.n : 0;
    var alive = s.last === t || s.last === y;
    return { count: alive ? s.c : 0, doneToday: s.last === t, left: Math.max(1, DAY_MIN - n), best: s.best || 0, any: !!s.last };
  };
  DX.streakHtml = function () {
    var i = DX.streakInfo(), line;
    if (i.doneToday) line = "<b>" + i.count + "-day streak</b> · done for today";
    else if (i.count > 0) line = "<b>" + i.count + "-day streak</b> · " + i.left + " " + (i.left === 1 ? "question" : "questions") + " left today";
    else line = i.any ? "Streak ended · " + i.left + (i.left === 1 ? " question" : " questions") + " to restart" : "Answer " + DAY_MIN + " questions today to start a streak";
    return '<div class="streakchip' + (i.count > 0 ? " on" : "") + '" id="streakchip"><span class="sk-ico" aria-hidden="true">' + (i.count > 0 ? "🔥" : "○") + '</span><span class="sk-main">' + line + '</span><small>Best ' + (i.best || 0) + '</small></div><section class="sk-panel" id="streak-calendar" aria-label="Study streak calendar and milestones"></section>';
  };

  /* Student achievements: transparent milestones calculated from this device's saved MCQ history and streak. */
  var ACHIEVEMENTS = [
    { id: "first", title: "First Steps", detail: "Answer your first question correctly", test: function (x) { return x.correct >= 1; }, goal: 1, value: function (x) { return x.correct; } },
    { id: "ten", title: "Building Momentum", detail: "Get 10 questions correct", test: function (x) { return x.correct >= 10; }, goal: 10, value: function (x) { return x.correct; } },
    { id: "fifty", title: "Committed Learner", detail: "Get 50 questions correct", test: function (x) { return x.correct >= 50; }, goal: 50, value: function (x) { return x.correct; } },
    { id: "hundred", title: "Century Club", detail: "Get 100 questions correct", test: function (x) { return x.correct >= 100; }, goal: 100, value: function (x) { return x.correct; } },
    { id: "fivehundred", title: "500 Club", detail: "Get 500 questions correct", test: function (x) { return x.correct >= 500; }, goal: 500, value: function (x) { return x.correct; } },
    { id: "thousand", title: "Four-Digit Scholar", detail: "Get 1,000 questions correct", test: function (x) { return x.correct >= 1000; }, goal: 1000, value: function (x) { return x.correct; } },
    { id: "streak3", title: "Three-Day Streak", detail: "Build a 3-day study streak", test: function (x) { return x.best >= 3; }, goal: 3, value: function (x) { return x.best; } },
    { id: "streak7", title: "Week of Consistency", detail: "Build a 7-day study streak", test: function (x) { return x.best >= 7; }, goal: 7, value: function (x) { return x.best; } },
    { id: "streak14", title: "Two Weeks of Focus", detail: "Build a 14-day study streak", test: function (x) { return x.best >= 14; }, goal: 14, value: function (x) { return x.best; } },
    { id: "streak30", title: "Month of Momentum", detail: "Build a 30-day study streak", test: function (x) { return x.best >= 30; }, goal: 30, value: function (x) { return x.best; } },
    { id: "streak60", title: "Two Months Strong", detail: "Build a 60-day study streak", test: function (x) { return x.best >= 60; }, goal: 60, value: function (x) { return x.best; } },
    { id: "streak100", title: "Century of Consistency", detail: "Build a 100-day study streak", test: function (x) { return x.best >= 100; }, goal: 100, value: function (x) { return x.best; } },
    { id: "streak180", title: "Half-Year Habit", detail: "Build a 180-day study streak", test: function (x) { return x.best >= 180; }, goal: 180, value: function (x) { return x.best; } },
    { id: "streak250", title: "Unstoppable", detail: "Build a 250-day study streak", test: function (x) { return x.best >= 250; }, goal: 250, value: function (x) { return x.best; } },
    { id: "streak365", title: "Year of Excellence", detail: "Build a 365-day study streak", test: function (x) { return x.best >= 365; }, goal: 365, value: function (x) { return x.best; } },
    { id: "explorer5", title: "Curious Explorer", detail: "Practise questions in 5 topics", test: function (x) { return x.topics >= 5; }, goal: 5, value: function (x) { return x.topics; } },
    { id: "explorer10", title: "Wide-Ranging Learner", detail: "Practise questions in 10 topics", test: function (x) { return x.topics >= 10; }, goal: 10, value: function (x) { return x.topics; } },
    { id: "explorer20", title: "Medical Generalist", detail: "Practise questions in 20 topics", test: function (x) { return x.topics >= 20; }, goal: 20, value: function (x) { return x.topics; } },
    { id: "accuracy80", title: "Accuracy in Action", detail: "Reach 80% accuracy across at least 50 responses", test: function (x) { return x.attempted >= 50 && x.accuracy >= 80; }, goal: 50, value: function (x) { return Math.min(50, x.attempted); } },
    { id: "accuracy90", title: "Precision Performer", detail: "Reach 90% accuracy across at least 100 responses", test: function (x) { return x.attempted >= 100 && x.accuracy >= 90; }, goal: 100, value: function (x) { return Math.min(100, x.attempted); } }
  ];
  function achievementStats() {
    var si = DX.streakInfo(), cloud = DX.cloud, remote = cloud && cloud.ok && cloud.user && cloud.tfStats && cloud.tfStats.loaded && cloud.tfStats.data && !cloud.tfStats.error ? cloud.tfStats.data : null;
    if (remote) {
      var activeTopics = (remote.topics || []).filter(function (t) {
        return Number(t.mcq_attempts || 0) + Number(t.tf_statements || 0) > 0;
      }).length;
      var attempts = Math.max(0, Number(remote.overall_attempts) || 0);
      var correct = Math.max(0, Number(remote.overall_correct) || 0);
      return { correct: correct, attempted: attempts, accuracy: attempts ? Math.round(correct / attempts * 100) : 0,
        topics: activeTopics, best: si.best || 0, current: si.count || 0, source: "Synced account progress" };
    }
    var st = DX.stats(), localCorrect = 0, localAttempts = 0, topics = {}, topicByQuestion = {};
    (DX.questions || []).forEach(function (q) { topicByQuestion[String(q.id)] = q.topic; });
    Object.keys(st || {}).forEach(function (id) {
      var row = st[id] || {}, n = Math.max(0, Number(row.n) || 0), c = Math.max(0, Number(row.c) || 0);
      localAttempts += n; localCorrect += c;
      if (n && topicByQuestion[id]) topics[topicByQuestion[id]] = 1;
    });
    return { correct: localCorrect, attempted: localAttempts, accuracy: localAttempts ? Math.round(localCorrect / localAttempts * 100) : 0,
      topics: Object.keys(topics).length, best: si.best || 0, current: si.count || 0, source: "Practice history saved on this device" };
  }
  function achievementHtml() {
    var x = achievementStats(), unlocked = ACHIEVEMENTS.filter(function (a) { return a.test(x); }).length;
    var cards = ACHIEVEMENTS.map(function (a) {
      var yes = a.test(x), progress = Math.min(100, Math.round(a.value(x) / a.goal * 100));
      return '<article class="ach-card' + (yes ? ' earned' : '') + '"><span class="ach-icon" aria-hidden="true">' + (yes ? '★' : '◇') + '</span><div class="ach-copy"><b>' + esc(a.title) + '</b><p>' + esc(a.detail) + '</p><small>' + (yes ? 'Unlocked' : Math.min(a.value(x), a.goal) + ' / ' + a.goal) + '</small><div class="ach-track"><i style="width:' + progress + '%"></i></div>' + (yes ? '<button type="button" class="btn ghost small ach-share-one" data-ach-card="' + esc(a.id) + '">Share achievement</button>' : '') + '</div></article>';
    }).join("");
    return '<details class="achievements" id="dx-achievements"><summary class="ach-summary"><span><span class="eyebrow">Your milestones</span><strong>Achievements</strong><small>' + unlocked + ' of ' + ACHIEVEMENTS.length + ' unlocked · ' + x.correct.toLocaleString() + ' correct · ' + x.topics + ' topics explored' + (x.attempted ? ' · ' + x.accuracy + '% accuracy' : '') + '</small></span><span class="ach-expand">View achievements <b aria-hidden="true">⌄</b></span></summary><div class="ach-body"><div class="ach-head"><p class="hint">Celebrate your progress and share the milestones you have earned.</p><button type="button" class="btn small primary" data-ach-share="1">Share progress card</button></div><div class="ach-grid">' + cards + '</div><p class="ach-foot">' + esc(x.source) + '. No name, email, class or account identifier is included in the share card. Sign in and allow synced progress to load for account-wide totals; otherwise this uses this device’s saved practice history.</p></div></details>';
  }
  function shareAchievement(kind) {
    kind = kind || "progress";
    var x = achievementStats(), info = DX.streakInfo();
    var unlocked = ACHIEVEMENTS.filter(function (a) { return a.test(x); });
    var selected = ACHIEVEMENTS.filter(function (a) { return a.id === kind; })[0];
    var metric = "", eyebrow = "", detail = "", title = "My DxDrill progress";
    if (kind === "streak") {
      var days = info.count || info.best || 0;
      eyebrow = info.count ? "CURRENT STUDY STREAK" : "PERSONAL-BEST STREAK";
      metric = String(days);
      detail = days === 1 ? "DAY OF CONSISTENCY" : "DAYS OF CONSISTENCY";
      title = "My DxDrill " + days + "-day streak";
    } else if (selected) {
      eyebrow = "ACHIEVEMENT UNLOCKED";
      metric = selected.id.indexOf("accuracy") === 0 ? x.accuracy + "%" : Number(selected.value(x) || 0).toLocaleString();
      detail = selected.title;
      title = "DxDrill achievement: " + selected.title;
    } else {
      eyebrow = "MY LEARNING MILESTONES";
      metric = x.correct.toLocaleString();
      detail = "CORRECT ANSWERS";
    }
    var text = kind === "streak" ? "My DxDrill study streak: " + metric + " " + detail.toLowerCase() + ". Personal best: " + x.best + " days. Keep learning with DxDrill!" :
      selected ? "I unlocked " + selected.title + " on DxDrill: " + selected.detail + ". Keep learning with DxDrill!" :
      "My DxDrill progress: " + x.correct + " correct answers from " + x.attempted + " responses (" + x.accuracy + "% accuracy) across " + x.topics + " topics, with a " + x.best + "-day personal-best study streak. " + unlocked.length + "/" + ACHIEVEMENTS.length + " achievements unlocked. Keep learning with DxDrill!";
    var canvas = document.createElement("canvas");
    canvas.width = 1080; canvas.height = 1350;
    var ctx = canvas.getContext("2d");
    if (!ctx) { shareText(text); return; }
    var gradient = ctx.createLinearGradient(0, 0, 1080, 1350);
    gradient.addColorStop(0, "#102d35"); gradient.addColorStop(1, "#071a24");
    ctx.fillStyle = gradient; ctx.fillRect(0, 0, 1080, 1350);
    ctx.fillStyle = "#174653"; ctx.beginPath(); ctx.arc(920, 240, 250, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = "#123b45"; ctx.beginPath(); ctx.arc(120, 1120, 300, 0, Math.PI * 2); ctx.fill();
    /* Celebration confetti and a custom flame badge add energy without external images. */
    var confetti = ["#ffcc4d", "#ff795e", "#54d1c2", "#f6f0d8", "#b78cff"];
    for (var ci = 0; ci < 46; ci++) {
      var cx = 70 + ((ci * 173) % 940), cy = 285 + ((ci * 97) % 790);
      ctx.save(); ctx.translate(cx, cy); ctx.rotate((ci % 7) * 0.38);
      ctx.fillStyle = confetti[ci % confetti.length]; ctx.globalAlpha = 0.72;
      if (ci % 3 === 0) { ctx.beginPath(); ctx.arc(0, 0, 5 + ci % 4, 0, Math.PI * 2); ctx.fill(); }
      else ctx.fillRect(-4, -12, 8, 24);
      ctx.restore();
    }
    ctx.save(); ctx.translate(540, 350); ctx.shadowColor = "#ff9b38"; ctx.shadowBlur = 38;
    var flame = ctx.createLinearGradient(0, -95, 0, 100);
    flame.addColorStop(0, "#fff18a"); flame.addColorStop(0.48, "#ffb52e"); flame.addColorStop(1, "#ff633f");
    ctx.fillStyle = flame; ctx.beginPath(); ctx.moveTo(0, 92);
    ctx.bezierCurveTo(-100, 78, -102, 5, -53, -46); ctx.bezierCurveTo(-58, -4, -25, 0, -18, -90);
    ctx.bezierCurveTo(38, -38, 44, -10, 36, 18); ctx.bezierCurveTo(92, -5, 105, 62, 0, 92); ctx.fill();
    ctx.shadowBlur = 0; ctx.fillStyle = "#fff4c4"; ctx.beginPath(); ctx.moveTo(0, 68);
    ctx.bezierCurveTo(-38, 42, -17, 10, 2, -15); ctx.bezierCurveTo(8, 12, 42, 25, 0, 68); ctx.fill(); ctx.restore();
    ctx.fillStyle = "#54d1c2"; ctx.fillRect(84, 104, 912, 10);
    ctx.textAlign = "center";
    ctx.fillStyle = "#ffffff"; ctx.font = "700 66px Arial"; ctx.fillText("DxDrill", 540, 220);
    ctx.fillStyle = "#ffcf5a"; ctx.font = "700 30px Arial"; ctx.fillText("✦  MILESTONE UNLOCKED  ✦", 540, 475);
    ctx.fillStyle = "#b9d6d9"; ctx.font = "700 27px Arial"; ctx.fillText(eyebrow, 540, 525);
    var metricSize = metric.length > 7 ? 130 : metric.length > 4 ? 175 : 230;
    ctx.save(); ctx.shadowColor = "rgba(247,217,120,.55)"; ctx.shadowBlur = 28;
    ctx.fillStyle = "#fff0a6"; ctx.font = "700 " + metricSize + "px Arial";
    ctx.fillText(metric, 540, 735, 900); ctx.restore();
    ctx.fillStyle = "#ffffff"; ctx.font = "700 42px Arial"; ctx.fillText(detail, 540, 790, 900);
    if (kind === "progress") {
      ctx.fillStyle = "#d2e4e5"; ctx.font = "30px Arial";
      ctx.fillText(x.topics + " topics explored  ·  " + x.accuracy + "% accuracy", 540, 900, 900);
      ctx.fillText(x.best + "-day personal-best streak", 540, 960, 900);
      ctx.fillStyle = "#54d1c2"; ctx.font = "700 27px Arial";
      ctx.fillText(unlocked.length + " of " + ACHIEVEMENTS.length + " achievements unlocked", 540, 1050, 900);
    } else if (kind === "streak") {
      ctx.fillStyle = "#d2e4e5"; ctx.font = "30px Arial";
      ctx.fillText("Personal best: " + x.best + " days", 540, 930, 900);
      ctx.fillText("Five completed questions make a study day", 540, 990, 900);
    } else {
      ctx.fillStyle = "#d2e4e5"; ctx.font = "30px Arial";
      ctx.fillText(selected ? selected.detail : "", 540, 930, 900);
    }
    ctx.fillStyle = "#b9d6d9"; ctx.font = "26px Arial";
    ctx.fillText("CONSISTENCY  ·  CURIOSITY  ·  CLINICAL EXCELLENCE", 540, 1190, 940);
    ctx.fillStyle = "#54d1c2"; ctx.fillRect(84, 1240, 912, 5);
    ctx.fillStyle = "#ffffff"; ctx.font = "700 30px Arial"; ctx.fillText("Keep learning. Keep improving.", 540, 1300);
    canvas.toBlob(function (blob) {
      if (!blob) { shareText(text); return; }
      var filename = "dxdrill-" + (kind === "progress" ? "progress" : kind === "streak" ? "streak" : "achievement-" + kind) + ".png";
      var file = null;
      try { file = new File([blob], filename, { type: "image/png" }); } catch (e) { file = null; }
      var canShareFile = false;
      try { canShareFile = !!(file && navigator.share && navigator.canShare && navigator.canShare({ files: [file] })); } catch (e) { canShareFile = false; }
      if (canShareFile) {
        navigator.share({ files: [file], title: title, text: text }).then(function () {
          DX.toast("Achievement card shared.", "success");
        }).catch(function () { downloadCard(blob, filename); });
      } else downloadCard(blob, filename);
    }, "image/png");
  }
  function downloadCard(blob, filename) {
    try {
      var url = URL.createObjectURL(blob), link = document.createElement("a");
      link.href = url; link.download = filename; link.style.display = "none";
      document.body.appendChild(link); link.click(); link.parentNode.removeChild(link);
      setTimeout(function () { URL.revokeObjectURL(url); }, 1500);
      DX.toast("Your DxDrill card is downloading.", "success");
    } catch (e) { DX.toast("Could not create the image. Please try sharing the text summary."); }
  }
  function shareText(text) {
    if (navigator.share) navigator.share({ title: "My DxDrill progress", text: text }).catch(function () { copyText(text); });
    else copyText(text);
  }
  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(function () { DX.toast("Progress summary copied."); }, function () { DX.toast(text); });
    else DX.toast(text);
  }
  /* Home streak experience: a browsable Lagos-calendar month and lifetime milestones. */
  var streakMonth = new Date(Date.now() + 3600000);
  streakMonth = new Date(Date.UTC(streakMonth.getUTCFullYear(), streakMonth.getUTCMonth(), 1));
  var STREAK_MILESTONES = [3, 7, 14, 30, 60, 100, 180, 250, 365];
  function dateKey(y, m, d) { return new Date(Date.UTC(y, m, d, 12)).toISOString().slice(0, 10); }
  function monthLabel(y, m) { return new Date(Date.UTC(y, m, 1, 12)).toLocaleDateString("en", { month: "long", year: "numeric", timeZone: "UTC" }); }
  function renderStreakCalendar() {
    var root = document.getElementById("streak-calendar");
    if (!root) return;
    var s = load(), info = DX.streakInfo(), y = streakMonth.getUTCFullYear(), m = streakMonth.getUTCMonth();
    var first = new Date(Date.UTC(y, m, 1)).getUTCDay(), total = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
    var todayKey = today(), qualified = Object.create(null);
    s.days.forEach(function (d) { if (/^\d{4}-\d{2}-\d{2}$/.test(d)) qualified[d] = true; });
    var cells = "";
    for (var blank = 0; blank < first; blank++) cells += '<span class="sk-day empty" aria-hidden="true"></span>';
    for (var day = 1; day <= total; day++) {
      var key = dateKey(y, m, day), future = key > todayKey, done = !!qualified[key];
      cells += '<span class="sk-day' + (done ? ' qualified' : '') + (key === todayKey ? ' today' : '') + (future ? ' future' : '') + '"' +
        (done ? ' aria-label="' + key + ', qualifying study day"' : ' aria-label="' + key + (future ? ', future' : '') + '"') + '>' + day + (done ? '<i aria-hidden="true">✓</i>' : '') + '</span>';
    }
    var next = STREAK_MILESTONES.filter(function (n) { return n > info.best; })[0] || null;
    var progress = next ? Math.min(100, Math.round(Math.max(info.count, info.best) / next * 100)) : 100;
    var milestones = STREAK_MILESTONES.map(function (n) {
      var unlocked = info.best >= n;
      return '<span class="sk-milestone' + (unlocked ? ' unlocked' : '') + '"><b>' + n + '</b><small>' + (unlocked ? 'Reached' : 'days') + '</small></span>';
    }).join("");
    root.innerHTML =
      '<div class="sk-cal-head"><div><h2>Study streak</h2><p class="hint">One qualifying day = ' + DAY_MIN + ' completed questions</p></div>' +
      '<div class="sk-stats"><span><b>' + info.count + '</b><small>Current</small></span><span><b>' + info.best + '</b><small>Personal best</small></span></div></div>' +
      '<div class="sk-month"><button type="button" class="btn ghost small" data-sk-month="-1" aria-label="Previous month">‹</button><b>' + monthLabel(y, m) + '</b><button type="button" class="btn ghost small" data-sk-month="1" aria-label="Next month"' + (y === new Date(Date.now() + 3600000).getUTCFullYear() && m === new Date(Date.now() + 3600000).getUTCMonth() ? ' disabled' : '') + '>›</button></div>' +
      '<div class="sk-weekdays" aria-hidden="true">' + ["S","M","T","W","T","F","S"].map(function (x) { return '<span>' + x + '</span>'; }).join("") + '</div>' +
      '<div class="sk-days">' + cells + '</div><p class="sk-legend"><i></i> Qualifying study day</p>' +
      '<div class="sk-next"><div class="sk-next-line"><b>' + (next ? next + '-day milestone' : 'All milestones reached') + '</b><span>' + (next ? Math.max(0, next - Math.max(info.count, info.best)) + ' to go' : '365+ days') + '</span></div><div class="sk-progress"><i style="width:' + progress + '%"></i></div></div>' +
      '<div class="sk-milestones">' + milestones + '</div><div class="sk-share-row"><button type="button" class="btn small primary" data-ach-card="streak">Share streak card</button></div>' + achievementHtml();
  }
  DX.mountStreakPanel = function () {
    renderStreakCalendar();
    var root = document.getElementById("streak-calendar");
    if (!root) return;
    if (DX.cloud && DX.cloud.ok && DX.cloud.user && DX.cloud.loadLearningProgress && !(DX.cloud.tfStats && (DX.cloud.tfStats.loaded || DX.cloud.tfStats.loading))) DX.cloud.loadLearningProgress();
    if (root.getAttribute("data-bound")) return;
    root.setAttribute("data-bound", "1");
    root.addEventListener("click", function (e) {
      var share = e.target.closest("[data-ach-share]");
      if (share) { shareAchievement("progress"); return; }
      var card = e.target.closest("[data-ach-card]");
      if (card) { shareAchievement(card.getAttribute("data-ach-card")); return; }
      var btn = e.target.closest("[data-sk-month]");
      if (!btn || btn.disabled) return;
      streakMonth.setUTCMonth(streakMonth.getUTCMonth() + Number(btn.getAttribute("data-sk-month")));
      renderStreakCalendar();
    });
  };
  DX.refreshStreakPanel = renderStreakCalendar;

  /* True/false statements count toward the daily streak; signed-in stem results sync separately for admin stats and leaderboards. */
  DX.streakTick = function (count) {
    count = Math.max(0, Number(count) || 0);
    if (!count) return;
    var s = load(), t = today(), msg = "", streakJustCompleted = false;
    if (s.d !== t) { s.d = t; s.n = 0; }
    s.n += count;
    if (s.last !== t && s.n >= DAY_MIN) {
      s.c = (s.last === yesterday()) ? (s.c || 0) + 1 : 1;
      s.last = t;
      streakJustCompleted = true;
      if (s.c > (s.best || 0)) s.best = s.c;
      msg = s.c === 1 ? "Streak started. Come back tomorrow to keep it going." :
        ([3, 7, 14, 30, 60, 100, 180, 250, 365].indexOf(s.c) > -1 ? s.c + " days in a row. Well done." : s.c + "-day streak. See you tomorrow.");
    }
    if (streakJustCompleted && s.days.indexOf(t) < 0) s.days.push(t);
    S.set(KEY, s);
    if (streakJustCompleted && DX.cloud && DX.cloud.syncStreak) DX.cloud.syncStreak();
    if (msg) setTimeout(function () { DX.toast(msg); }, 700);
  };

  /* Toasts: one at a time, polite for screen readers, never blocks a tap. */
  var queue = [], showing = false;
  DX.toast = function (msg, kind) {
    var allowed = ["loading", "success", "error", "warning", "info"];
    kind = allowed.indexOf(kind) > -1 ? kind : "";
    queue.push({ message: String(msg), kind: kind });
    if (!showing) next();
  };
  function next() {
    var item = queue.shift();
    if (!item) { showing = false; return; }
    showing = true;
    var d = document.createElement("div");
    d.className = "dxtoast" + (item.kind ? " dxtoast--" + item.kind : "");
    d.setAttribute("role", item.kind === "error" ? "alert" : "status");
    if (item.kind) {
      var icon = document.createElement("span");
      icon.className = "dxtoast__icon";
      icon.setAttribute("aria-hidden", "true");
      icon.textContent = item.kind === "success" ? "✓" : item.kind === "error" ? "!" : item.kind === "warning" ? "!" : item.kind === "info" ? "i" : "";
      var copy = document.createElement("span");
      copy.className = "dxtoast__copy";
      var title = document.createElement("strong");
      title.className = "dxtoast__title";
      title.textContent = item.kind === "loading" ? "Working" : item.kind === "success" ? "Done" : item.kind === "error" ? "Something went wrong" : item.kind === "warning" ? "Needs attention" : "Notice";
      var detail = document.createElement("span");
      detail.className = "dxtoast__detail";
      detail.textContent = item.message;
      copy.appendChild(title);
      copy.appendChild(detail);
      d.appendChild(icon);
      d.appendChild(copy);
    } else {
      d.textContent = item.message;
    }
    /* Use a reserved in-flow notification area between navigation and page content. */
    var region = document.getElementById("toast-region");
    (region || document.body).appendChild(d);
    setTimeout(function () { d.classList.add("out"); }, 3600);
    setTimeout(function () { if (d.parentNode) d.parentNode.removeChild(d); next(); }, 4000);
  }

  /* Share of each topic's questions answered on this device, from the per-question history. */
  function finishedTopics() {
    var st = DX.stats(), tot = {}, got = {}, out = {};
    (DX.questions || []).forEach(function (q) {
      tot[q.topic] = (tot[q.topic] || 0) + 1;
      if (st[q.id] && st[q.id].n) got[q.topic] = (got[q.topic] || 0) + 1;
    });
    for (var t in tot) if (tot.hasOwnProperty(t) && tot[t] >= 10 && (got[t] || 0) / tot[t] >= 0.8) out[t] = 1;
    return out;
  }

  var orig = DX.record;
  DX.record = function (items) {
    var msgs = [], saved = false;
    try {
      /* Topics already finished before this batch are remembered silently the first time, so nobody gets old news as a toast. */
      var seen = S.get(TDONE, null), first = !seen;
      if (first) seen = finishedTopics();
      var beforeAchievementStats = achievementStats();
      orig(items); saved = true;

      var s = load(), t = today(), streakJustCompleted = false;
      if (s.d !== t) { s.d = t; s.n = 0; }
      s.n += items.length;
      if (s.last !== t && s.n >= DAY_MIN) {
        s.c = (s.last === yesterday()) ? (s.c || 0) + 1 : 1;
        s.last = t; streakJustCompleted = true; if (s.c > (s.best || 0)) s.best = s.c;
        if (s.c === 1) msgs.push("Streak started. Come back tomorrow to keep it going.");
        else if ([3, 7, 14, 30, 60, 100, 180, 250, 365].indexOf(s.c) > -1) msgs.push(s.c + " days in a row. Well done.");
        else msgs.push(s.c + "-day streak. See you tomorrow.");
      }
      if (streakJustCompleted && s.days.indexOf(t) < 0) s.days.push(t);
      S.set(KEY, s);
      if (streakJustCompleted && DX.cloud && DX.cloud.syncStreak) DX.cloud.syncStreak();

      var run = 0, best = 0;
      items.forEach(function (x) { run = x.ok ? run + 1 : 0; if (run > best) best = run; });
      if (best >= 10) msgs.push(best + " right in a row.");

      var now = finishedTopics(), names = [];
      for (var k in now) if (now.hasOwnProperty(k) && !seen[k]) { seen[k] = 1; var tp = DX.topicById[k]; if (tp && !first) names.push(tp.name); }
      S.set(TDONE, seen);
      var afterAchievementStats = achievementStats();
      var newlyUnlocked = ACHIEVEMENTS.filter(function (a) { return !a.test(beforeAchievementStats) && a.test(afterAchievementStats); });
      if (newlyUnlocked.length) msgs.push("Achievement unlocked: " + newlyUnlocked[0].title + (newlyUnlocked.length > 1 ? " (+" + (newlyUnlocked.length - 1) + " more)" : "") + ". Share your card from Achievements.");
      if (names.length) msgs.push("Topic finished: " + names[0] + (names.length > 1 ? " (and " + (names.length - 1) + " more)" : ""));
    } catch (e) { /* cheering must never get in the way of saving answers */ }
    if (!saved) orig(items);
    setTimeout(function () { msgs.slice(0, 2).forEach(DX.toast); }, 700);
  };
})();
