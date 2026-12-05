/* Router, theme, sound toggle and the home page. */
(function () {
  var DX = window.DX, esc = DX.esc;
  var app = document.getElementById("app");

  /* Chrome's emulated/mobile visual viewport can be smaller and vertically
     offset from the layout viewport. Keep fixed mobile controls inside the
     actually visible area, including when browser chrome or the keyboard moves. */
  function syncMobileViewport() {
    var vv = window.visualViewport;
    var root = document.documentElement;
    var leftGap = vv ? Math.max(0, vv.offsetLeft) : 0;
    var rightGap = vv ? Math.max(0, window.innerWidth - (vv.offsetLeft + vv.width)) : 0;
    var bottomGap = vv ? Math.max(0, window.innerHeight - (vv.offsetTop + vv.height)) : 0;
    root.style.setProperty("--dx-vv-left-gap", leftGap.toFixed(2) + "px");
    root.style.setProperty("--dx-vv-right-gap", rightGap.toFixed(2) + "px");
    root.style.setProperty("--dx-vv-bottom-gap", bottomGap.toFixed(2) + "px");
  }
  syncMobileViewport();
  if (window.visualViewport) {
    window.visualViewport.addEventListener("resize", syncMobileViewport);
    window.visualViewport.addEventListener("scroll", syncMobileViewport);
  }
  window.addEventListener("resize", syncMobileViewport);
  var current = null, activeRoute = "home";

  function home() {
    var subs = DX.curriculum && Array.isArray(DX.curriculum.subjects) ? DX.curriculum.subjects : [];
    var questions = Array.isArray(DX.questions) ? DX.questions : [];
    var totalQ = questions.length;
    var totalTopics = 0, doneTopics = 0;
    subs.forEach(function (s) { s.areas.forEach(function (a) { a.topics.forEach(function (t) { totalTopics++; if (t.count) doneTopics++; }); }); });
    var cov = subs.map(function (s) {
      var n = 0, d = 0;
      s.areas.forEach(function (a) { a.topics.forEach(function (t) { n++; if (t.count) d++; }); });
      return '<div><div class="meta"><span>' + esc(s.name) + '</span><span>' + d + ' of ' + n + ' topics · ' + DX.subjectCount(s.id) + ' questions</span></div><div class="meter"><i style="width:' + DX.pct(d, n) + '%"></i></div></div>';
    }).join("");
    app.innerHTML =
      '<div class="wrap wide stack">' +
      '<header class="hero"><p class="eyebrow">For medical students</p>' +
      '<h1>Drill the basics until they <span>stick</span></h1>' +
      '<p class="lede">Practice questions with explanations and exam-style sessions. Topics follow the MDCN curriculum, and every question you study here can be added to the bank. Class activities and live quiz rounds live in Play.</p></header>' +
      (DX.comps && DX.comps.homeHtml ? DX.comps.homeHtml() : '') +
      (DX.features && DX.features.on("wrapped") ? '<article class="wrapped-promo"><a class="wrapped-promo-burrito" href="#wrapped" aria-label="Tap the burrito to unwrap your annual learning recap" title="Tap to unwrap your year"><span class="wrapped-promo-art" aria-hidden="true">🌯</span><span class="wrapped-promo-tap-hint" aria-hidden="true">Tap to unwrap!</span></a><div class="wrapped-promo-copy"><p class="eyebrow">YOUR ANNUAL RECAP</p><h2>Your year in learning, wrapped.</h2><p>See your study highlights, favourite topics and little victories from the year.</p><a class="btn primary" href="#wrapped" style="text-decoration:none">Unwrap your year <span aria-hidden="true">→</span></a></div></article>' : '') +
      '<section class="cards">' +
      '<article class="card"><h2>Practice</h2><p data-home-practice-summary>' + (DX.loadingQuestions ? 'Loading the question bank…' : totalQ + ' questions across ' + doneTopics + ' topics.') + ' Study mode explains each answer as you go. Exam mode saves the marks for the end.</p><a class="btn primary" href="#practice" style="text-decoration:none">Start practising</a></article>' +
      '<article class="card"><h2>Exam mode</h2><p>Build and sit timed, exam-style papers using the curriculum and available question bank.</p><a class="btn" href="#exam" style="text-decoration:none">Open exam mode</a></article>' +
      ((DX.tfStems && DX.tfStems.length) || DX.loadingQuestions ? '<article class="card tf-feature"><p class="eyebrow">A second way to learn</p><h2>True / False</h2><p><b>' + (DX.tfStems && DX.tfStems.length ? DX.tfStems.length + ' exam-style stems. ' : '') + '</b>Test the details that multiple-choice questions can miss. Mark four or five statements True or False, then learn from every explanation.</p><div class="row"><a class="btn primary" href="#truefalse" style="text-decoration:none">Start True / False</a></div></article>' : '') +

      (DX.reminders ? DX.reminders.homeHtml() : '<article class="card"><h2>Study reminders</h2><p>Set a daily nudge in Account settings.</p><a class="btn" href="#account" style="text-decoration:none">Set a reminder</a></article>') +
      '</section>' +
      (DX.streakHtml ? DX.streakHtml() : '') +
      '<section class="section"><h2>Curriculum coverage</h2><p class="muted" data-home-coverage-summary>' + (DX.loadingQuestions ? 'Loading question coverage…' : doneTopics + ' of ' + totalTopics + ' MDCN topics have questions so far. The rest are waiting to be filled as you study.') + '</p><div class="cov" data-home-coverage-bars>' + cov + '</div></section>' +
      '</div>';
    if (DX.mountStreakPanel) DX.mountStreakPanel();
    if (DX.comps && DX.comps.loadHomeCard) DX.comps.loadHomeCard();
    homeExtras();
    if (DX.cloud && DX.cloud.user && DX.reminders) DX.reminders.load();
  }

  function refreshHomeQuestionData() {
    if (!app.querySelector(".hero")) return;
    var totalTopics = 0, doneTopics = 0;
    (DX.curriculum.subjects || []).forEach(function (subject) {
      subject.areas.forEach(function (area) { area.topics.forEach(function (topic) { totalTopics++; if (topic.count) doneTopics++; }); });
    });
    var practice = app.querySelector("[data-home-practice-summary]");
    if (practice) practice.firstChild.textContent = DX.questions.length + " questions across " + doneTopics + " topics. ";
    var summary = app.querySelector("[data-home-coverage-summary]");
    if (summary) summary.textContent = doneTopics + " of " + totalTopics + " MDCN topics have questions so far. The rest are waiting to be filled as you study.";
    var bars = app.querySelector("[data-home-coverage-bars]");
    if (bars) (DX.curriculum.subjects || []).forEach(function (subject, i) {
      var row = bars.children[i]; if (!row) return;
      var n = 0, d = 0;
      subject.areas.forEach(function (area) { area.topics.forEach(function (topic) { n++; if (topic.count) d++; }); });
      var meta = row.querySelector(".meta span:last-child"), meter = row.querySelector(".meter i");
      if (meta) meta.textContent = d + " of " + n + " topics · " + DX.subjectCount(subject.id) + " questions";
      if (meter) meter.style.width = DX.pct(d, n) + "%";
    });
    var tf = app.querySelector(".tf-feature"), count = tf && tf.querySelector("p b");
    if (count) count.textContent = DX.tfStems.length ? DX.tfStems.length + " exam-style stems. " : "";
  }

  /* Home extras: a sign-in card for visitors without an account, and real counts. Both appear only when the online part has answered. */
  function countUp(el, to) {
    var reduce = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (reduce || to < 2) { el.textContent = to.toLocaleString(); return; }
    var t0 = Date.now(), dur = 1100;
    (function step() {
      var k = Math.min(1, (Date.now() - t0) / dur), e = 1 - Math.pow(1 - k, 3);
      el.textContent = Math.round(to * e).toLocaleString();
      if (k < 1 && el.isConnected) requestAnimationFrame(step); else el.textContent = to.toLocaleString();
    })();
  }
  function showCounts(s) {
    var hero = app.querySelector(".hero");
    if (!hero || app.querySelector("#homecounts") || !s) return;
    var tiles = [];   /* each number appears only once it is big enough to be worth showing; they are real counts, never padded */
    if (s.members >= 25) tiles.push(["students signed up", s.members]);
    if (s.answers >= 200) tiles.push(["learning responses", s.answers]);
    if (s.answers >= 200 && s.answers_today >= 20) tiles.push(["responses today", s.answers_today]);
    if (!tiles.length) return;
    var sec = document.createElement("section"); sec.id = "homecounts"; sec.className = "section";
    sec.innerHTML = '<div class="statrow">' + tiles.map(function (t) { return '<div class="stat"><b class="statn" data-to="' + t[1] + '">0</b><span>' + esc(t[0]) + '</span></div>'; }).join("") + '</div>';
    hero.parentNode.insertBefore(sec, hero.nextSibling);
    Array.prototype.forEach.call(sec.querySelectorAll(".statn"), function (n) { countUp(n, Number(n.getAttribute("data-to"))); });
  }
  function homeExtras() {
    var c = DX.cloud; if (!c || !c.ok || !c.sb || (location.hash || "#home").slice(1) !== "home" && location.hash !== "") return;
    var hero = app.querySelector(".hero"); if (!hero) return;
    var off = DX.store.get("dx.homecard.off", 0) || 0;
    if (!c.user && !app.querySelector("#homesign") && Date.now() - off > 7 * 86400000) {
      var d = document.createElement("section"); d.id = "homesign"; d.className = "homesign";
      d.innerHTML = '<p><b>Keep your progress.</b> Make a free account to save your practice across phones, join the leaderboards and play live quizzes.</p>' +
        '<div class="row tight"><a class="btn primary small" href="#account" style="text-decoration:none">Sign in or sign up</a><button type="button" class="btn ghost small" data-homeclose="1" aria-label="Hide this">Not now</button></div>';
      d.querySelector("[data-homeclose]").onclick = function () { DX.store.set("dx.homecard.off", Date.now()); d.parentNode.removeChild(d); };
      hero.parentNode.insertBefore(d, hero.nextSibling);
    }
    var cached = null; try { cached = JSON.parse(sessionStorage.getItem("dx.pubstats") || "null"); } catch (e) { }
    if (cached && Date.now() - cached.t < 300000) { showCounts(cached.s); return; }
    c.sb.rpc("public_stats").then(function (r) {
      if (r.error || !r.data || !r.data[0]) return;
      var s = { members: Number(r.data[0].members) || 0, answers: Number(r.data[0].answers) || 0, answers_today: Number(r.data[0].answers_today) || 0 };
      try { sessionStorage.setItem("dx.pubstats", JSON.stringify({ t: Date.now(), s: s })); } catch (e) { }
      if ((location.hash || "#home").slice(1) === "home") showCounts(s);
    }, function () { });
  }

  /* Play: one joined-up home for solo practice, competitions and social learning. */
  var PLAY = { truefalse: "play", competitions: "play", live: "play", cards: "play", debates: "play", studygroups: "play", hall: "play" };
  function playHub(el) {
    var F = DX.features;
    function card(c, primary) {
      var visible = c[0] === "spotter" || c[0] === "truefalse" || c[0] === "studygroups" || c[0] === "hall" ||
        F.visibleToStudents(c[0]) || (c[0] === "live" && (F.visibleToStudents("live") || F.visibleToStudents("friends")));
      return '<article class="card play-card"><div class="play-card-top"><h3>' + c[1] + '</h3>' +
        (c[5] ? '<span class="play-tag">Solo</span>' : '') + '</div>' +
        (!visible ? '<p class="play-hidden">Hidden from students · admin preview</p>' : '') +
        '<p>' + c[2] + '</p><a class="btn' + (primary ? ' primary' : '') + '" href="' + c[3] + '" style="text-decoration:none">' + c[4] + '</a></article>';
    }
    var solo = [
      ["cards", "Flashcards", "Spaced-repetition cards that bring missed facts back sooner and familiar ones back later.", "#cards", "Open flashcards", true],
      ["truefalse", "True / False", "Work through exam-style statements and review an explanation for every answer.", "#truefalse", "Start True / False", true],
      ["spotter", "Spotter", "Identify structures from images in timed stations, then move automatically to the next station.", "#spotter", "Start a spotter run", true]
    ];
    var compete = [
      ["competitions", "Timed competitions", "Take a ranked quiz during its open period. Your result and class ranking are revealed when it closes.", "#competitions", "See competitions", false]
    ];
    var social = [
      ["hall", "Hall mode", "Quizmaster-led classroom rounds for a group using one shared screen: rapid fire, question board, everyone-answers, describe-it and explain-it.", "#hall", "Open Hall mode", false],
      ["live", "Live rooms & peer challenges", "Two ways to play together: join a quizmaster-led Live Room with its room code, or create a student-led peer challenge, choose a topic and invite friends to compete on their own phones.", "#live", "Open Live Rooms", false],
      ["studygroups", "Study groups", "Create a private group, invite classmates and work towards a shared weekly goal for a curriculum topic.", "#studygroups", "Open study groups", false],
      ["debates", "Debates", "Take a side on a claim, explain your reasoning and react to classmates’ contributions.", "#debates", "Join a debate", false],
      ["polls", "Class polls", "Vote in class polls and see how the class is split on light, just-for-fun questions.", "#polls", "View polls", false]
    ];
    function available(c) {
      return c[0] === "spotter" || c[0] === "truefalse" || c[0] === "studygroups" || c[0] === "hall" ||
        F.on(c[0]) || (c[0] === "live" && (F.on("live") || F.on("friends")));
    }
    function section(title, intro, items) {
      var shown = items.filter(available);
      if (!shown.length) return "";
      return '<section class="section play-section"><div><h2>' + title + '</h2><p class="muted">' + intro + '</p></div><div class="cards">' +
        shown.map(function (c, i) { return card(c, i === 0 && title === "Study on your own"); }).join("") + '</div></section>';
    }
    el.innerHTML = '<div class="wrap wide stack play-hub"><header><p class="eyebrow">Play</p><h1>Study, compete and learn together</h1><p class="lede">Your home for solo revision, school-wide competitions and activities with classmates. Choose a way to play below.</p></header>' +
      section("Study on your own", "Build knowledge at your own pace.", solo) +
      section("Compete", "Take part in organised, ranked quizzes.", compete) +
      section("Study with classmates", "Join live activities or keep learning together between sessions.", social) +
      '<section class="play-community"><div><h2>Keep track of the class</h2><p class="muted">See how students and classes are progressing across DxDrill.</p></div><a class="btn" href="#board" style="text-decoration:none">Open leaderboards</a></section>' +
      (DX.cloud && DX.cloud.profile && DX.cloud.profile.is_admin ? '<p><a href="#features">Admin: manage feature visibility and review participation</a></p>' : '') + '</div>';
  }
  var GATE = { cards: "cards", competitions: "competitions", live: "live", debates: "debates", polls: "polls", wrapped: "wrapped" };
  var DATA_PAGES = { practice: 1, exam: 1, hall: 1, cards: 1, spotter: 1, truefalse: 1, studygroups: 1 };
  function navVisibility() {
    var F = DX.features, polls = document.querySelectorAll('[data-nav="polls"]'), play = document.querySelector('[data-nav="play"]');
    polls.forEach(function (a) { a.hidden = !F.on("polls"); });
    document.querySelectorAll('[data-nav="wrapped"]').forEach(function (a) { a.hidden = !F.on("wrapped"); });
    if (play) play.hidden = false;
  }
  var routes = {
    home: { render: home },
    play: { render: playHub },
    practice: DX.practice,
    library: DX.libraryCatalogue,
    exam: DX.exam,
    hall: DX.hall,
    board: DX.board,
    polls: DX.polls,
    about: DX.about,
    start: DX.start,
    feedback: DX.feedback,
    competitions: DX.comps,
    live: DX.rooms,
    cards: DX.cards,
    debates: DX.debates,
    studygroups: DX.studyGroups,
    features: DX.features,
    account: DX.account,
    screen: DX.screen,
    remote: DX.remote,
    spotter: DX.spotter,
    truefalse: DX.truefalse,
    wrapped: DX.wrapped
  };

  /* A small "back" link above pages that sit one level down. It lives outside #app, so live pages that repaint do not remove it. */
  var BACK = { play: ["#home", "Home"], hall: ["#play", "Play"], exam: ["#home", "Home"], truefalse: ["#play", "Play"], spotter: ["#play", "Play"], cards: ["#play", "Play"], competitions: ["#play", "Play"], live: ["#play", "Play"], debates: ["#play", "Play"], studygroups: ["#play", "Play"], polls: ["#play", "Play"], board: ["#home", "Home"], account: ["#home", "Home"], library: ["#home", "Home"] };
  function backBar(h) {
    var bar = document.getElementById("backbar"), a = document.getElementById("backlink"), b = BACK[h];
    if (!bar || !a) return;
    if (!b) { bar.hidden = true; return; }
    a.setAttribute("href", b[0]); a.textContent = "\u2190 " + b[1]; bar.hidden = false;
  }
  /* which pages people open: one anonymous note per device, page and day. Admin visits are left out. */
  var lastPing = { h: "", t: 0 };
  function pagePing(h) {
    try {
      var c = DX.cloud; if (!c || !c.ok || !c.sb || (c.profile && c.profile.is_admin) || !routes[h]) return;
      if (lastPing.h === h && Date.now() - lastPing.t < 3000) return;
      lastPing = { h: h, t: Date.now() };
      var dev = DX.store.get("dx.device", "");
      if (!dev) { dev = Math.random().toString(36).slice(2, 12) + Date.now().toString(36); DX.store.set("dx.device", dev); }
      c.sb.rpc("page_ping", { p_device: dev, p_page: h }).then(function () { }, function () { });
    } catch (e) { }
  }
  var moreDisclosure = document.getElementById("mobile-more");
  var moreToggle = moreDisclosure && moreDisclosure.querySelector("summary");
  var moreMenu = document.getElementById("mobile-more-menu");
  function closeMobileMore() {
    if (moreDisclosure) moreDisclosure.open = false;
  }
  if (moreDisclosure && moreMenu) {
    document.addEventListener("click", function (e) {
      if (moreDisclosure.open && !moreDisclosure.contains(e.target)) closeMobileMore();
    });
    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape" && moreDisclosure.open) { closeMobileMore(); moreToggle.focus(); }
    });
    moreMenu.addEventListener("click", function (e) {
      if (e.target.closest("a[data-nav]")) closeMobileMore();
    });
  }

  /* Tracker handoffs keep Study in Practice and route Test yourself to the timed Examination Hall. */
  function applyTrackerPracticeLink() {
    var routeName = (location.hash || "").slice(1).split(/[?\\/]/)[0];
    if ((routeName !== "practice" && routeName !== "exam") || !DX.practiceTopics || !DX.examTopics) return false;
    var queryText = (location.hash || "").split("?")[1] || "", params = {};
    queryText.split("&").forEach(function (part) {
      if (!part) return;
      var pair = part.split("=");
      try { params[decodeURIComponent(pair[0])] = decodeURIComponent((pair[1] || "").replace(/\+/g, " ")); } catch (e) { }
    });
    if (!params.tracker || !params.topics) return false;
    var ids = params.topics.split(",").filter(Boolean), token = params.tracker + ":" + (params.t || "");
    if (routeName === "exam" || params.mode === "exam") return DX.examTopics(ids, params.tracker, token);
    return DX.practiceTopics(ids, "study", token);
  }
  /* Preserve the current attempt attribution if a second tracker launch arrives during an active session. */
  /* Tracker return records are read by the standalone tracker from same-origin storage. */
  /* Resumed tracker-launched sessions retain their origin topic for the completion handoff. */
  /* Tracker attempt metadata is persisted until a completed or explicitly discarded session. */
  /* An unfinished saved Study run also blocks a new tracker launch until resumed or discarded. */
  function route() {
    closeMobileMore();
    var h = (location.hash || "#home").slice(1).split(/[?\/]/)[0];
    var bb = document.getElementById("backbar"); if (bb) bb.hidden = true;
    if (!routes[h]) {
      /* A menu page whose file did not load: say so, instead of silently showing Home. */
      if (/^[a-z]+$/.test(h) && document.querySelector('[data-nav="' + (PLAY[h] || h) + '"]')) {
        if (current && current.leave) current.leave();
        current = null;
        document.querySelectorAll("[data-nav]").forEach(function (a) { if (a.getAttribute("data-nav") === (PLAY[h] || h)) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
        app.innerHTML = DX.errors ? DX.errors.showPageUnavailable(h) : '<div class="wrap stack"><h1>This page could not be opened.</h1><p class="lede">Reload DxDrill and try again.</p></div>';
        return;
      }
      h = "home";
    }
    if (current && current.leave) current.leave();
    var gate = GATE[h];
    if (gate && !(DX.features.on(gate) || (h === "live" && DX.features.on("friends")))) {
      current = null;
      document.querySelectorAll("[data-nav]").forEach(function (a) { if (a.getAttribute("data-nav") === (PLAY[h] || h)) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
      app.innerHTML = '<div class="wrap stack"><h1>Coming soon</h1><p class="lede">This is not open yet. Check back soon.</p><a class="btn primary" href="#home" style="text-decoration:none">Back home</a></div>';
      navVisibility(); return;
    }
    /* Practice and exam setup can render against partial banks; only the actual start action waits for enough eligible questions. */
    if ((h === "practice" && !DX.questions.length) || (h !== "practice" && h !== "truefalse" && h !== "exam" && DX.loadingQuestions && DATA_PAGES[h]) || (h === "exam" && DX.loadingQuestions && !(DX.questions.length || DX.tfStems.length))) {
      current = null;
      app.innerHTML = '<div class="wrap stack"><h1>Getting your study session ready</h1>' + DX.loadingHtml("Loading the question bank", "The homepage is ready. Question files are still downloading; practice will open as soon as usable questions are available.", 4) + '</div>';
      return;
    }
    navVisibility();
    current = routes[h]; activeRoute = h; backBar(h); pagePing(h);
    if (h === "practice" || h === "exam") {
      var hasTrackerLink = (location.hash || "").indexOf("tracker=") > -1;
      var linked = applyTrackerPracticeLink();
      if (!linked && !hasTrackerLink) { if (h === "practice" && DX.practice.clearTrackerContext) DX.practice.clearTrackerContext(); if (h === "exam" && DX.exam.clearTrackerContext) DX.exam.clearTrackerContext(); }
    }
    document.querySelectorAll("[data-nav]").forEach(function (a) {
      if (a.getAttribute("data-nav") === (PLAY[h] || h)) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current");
    });
    try { current.render(app); }
    catch (err) {
      current = null;
      var incident = DX.errors ? DX.errors.capture(h === "exam" ? "EXAM-LOAD-001" : "APP-JS-001", err, "Module render: " + h, false) : null;
      app.innerHTML = '<div class="wrap stack dx-error-page"><p class="eyebrow">Something went wrong</p><h1>We couldn’t open this page.</h1><p class="lede">Your other DxDrill pages should remain available. Try again, or report this problem.</p>' +
        (incident ? '<p class="dx-error-code"><b>' + incident.code + '</b><button class="btn small" data-dx-copy="' + incident.code + '">Copy code</button><button class="btn small primary" data-dx-report="' + incident.code + '">Report problem</button></p>' : '') + '</div>';
    }
    if (moreToggle) {
      var moreRoutes = { play: 1, hall: 1, board: 1, polls: 1, account: 1 };
      /* Nested Play pages should keep the More destination visibly active too. */
      moreDisclosure.classList.toggle("is-active", !!moreRoutes[h] || PLAY[h] === "play");
    }
    window.scrollTo(0, 0);
    if (DX.tips) DX.tips.page(h);
  }

  DX.refreshHome = route;
  function invokePageHandler(kind, e) {
    if (!current || !current[kind]) return;
    try { current[kind](e); }
    catch (err) {
      var submit = activeRoute === "exam" && e && e.target && e.target.closest && e.target.closest('[data-exam="submit"]');
      var code = submit ? "EXAM-SUBMIT-001" : activeRoute === "exam" ? "EXAM-LOAD-001" : "APP-JS-001";
      if (DX.errors) DX.errors.capture(code, err, "Page action: " + activeRoute + " / " + kind, true);
    }
  }
  app.addEventListener("click", function (e) { invokePageHandler("onClick", e); });
  /* Clicking the link of the page you are already on returns that page to its start (practice only). */
  document.querySelector(".nav").addEventListener("click", function (e) {
    var a = e.target.closest("[data-nav]");
    if (!a) return;
    var h = (location.hash || "#home").slice(1);
    if (a.getAttribute("data-nav") === h && current && current.reset) { current.reset(); route(); }
  });
  app.addEventListener("input", function (e) { invokePageHandler("onInput", e); });
  app.addEventListener("change", function (e) { invokePageHandler("onInput", e); });
  document.addEventListener("keydown", function (e) {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    var tag = (e.target && e.target.tagName) || "";
    if (tag === "INPUT" || tag === "SELECT" || tag === "TEXTAREA") return;
    invokePageHandler("onKey", e);
  });

  /* theme: auto -> light -> dark */
  var themeBtn = document.getElementById("btn-theme");
  function applyTheme(t) {
    if (t === "light" || t === "dark") document.documentElement.setAttribute("data-theme", t);
    else document.documentElement.removeAttribute("data-theme");
    themeBtn.textContent = t === "light" ? "Light" : t === "dark" ? "Dark" : "Auto theme";
  }
  var theme = DX.store.get("dx.theme", "auto");
  applyTheme(theme);
  themeBtn.addEventListener("click", function () {
    theme = theme === "auto" ? "light" : theme === "light" ? "dark" : "auto";
    DX.store.set("dx.theme", theme); applyTheme(theme);
  });

  /* sound */
  var soundBtn = document.getElementById("btn-sound");
  DX.sound = DX.store.get("dx.sound", true);
  function paintSound() {
    soundBtn.textContent = DX.sound ? "Sound on" : "Sound off";
    soundBtn.setAttribute("aria-pressed", DX.sound ? "true" : "false");
  }
  paintSound();
  soundBtn.addEventListener("click", function () { DX.sound = !DX.sound; DX.store.set("dx.sound", DX.sound); paintSound(); });

  /* install to home screen + offline support */
  var installBtn = document.getElementById("btn-install"), installEv = null;
  window.addEventListener("beforeinstallprompt", function (e) { e.preventDefault(); installEv = e; installBtn.hidden = false; });
  installBtn.addEventListener("click", function () {
    if (!installEv) return;
    installEv.prompt();
    installEv.userChoice.then(function () { installEv = null; installBtn.hidden = true; });
  });
  window.addEventListener("appinstalled", function () { installBtn.hidden = true; });
  /* When a newer version of the site takes over while a page is open, say so. */
  if ("serviceWorker" in navigator) {
    var hadController = !!navigator.serviceWorker.controller;
    navigator.serviceWorker.addEventListener("controllerchange", function () {
      if (!hadController || document.getElementById("updbar")) { hadController = true; return; }
      var d = document.createElement("div"); d.id = "updbar"; d.setAttribute("role", "status");
      d.style.cssText = "position:fixed;left:0;right:0;bottom:0;z-index:60;background:var(--accent,#0b6b5a);color:#fff;padding:12px 16px;display:flex;gap:12px;align-items:center;justify-content:space-between;font-size:15px";
      d.innerHTML = '<span>A new version of DxDrill is ready.</span><span><button type="button" style="border:0;border-radius:8px;padding:8px 14px;font:inherit;font-weight:600;background:#fff;color:#111" id="updgo">Reload</button> <button type="button" aria-label="Dismiss" style="border:0;background:transparent;color:inherit;font:inherit;padding:8px" id="updno">\u2715</button></span>';
      document.body.appendChild(d);
      document.getElementById("updgo").onclick = function () { location.reload(); };
      document.getElementById("updno").onclick = function () { d.remove(); };
    });
  }
  if ("serviceWorker" in navigator) {
    window.addEventListener("load", function () { navigator.serviceWorker.register("sw.js").catch(function () { /* works without it */ }); });
  }

  DX.features.onChange = function () {   /* only redraw pages the switches affect, never a page someone is working in */
    navVisibility();
    var h = (location.hash || "#home").slice(1);
    if (h === "play" || h === "features" || GATE[h]) route();
  };
  var pendingSignInReturn = "";
  window.addEventListener("hashchange", function () {
    var next = (location.hash || "#home").slice(1).split(/[?\\/]/)[0];
    if (next === "account" && activeRoute && activeRoute !== "account") pendingSignInReturn = activeRoute;
    route();
  });
  DX.getSignInReturnRoute = function () {
    var destination = pendingSignInReturn || "home";
    pendingSignInReturn = "";
    return destination;
  };
  var loaded = false, nTimer = null;
  function nuggetHtml() { return DX.nugget ? '<p class="nugget"><b>Did you know?</b> <span id="nugtext">' + esc(DX.nugget()) + '</span></p>' : ""; }
  app.innerHTML = '<div class="wrap stack"><h1>Preparing DxDrill</h1>' + DX.loadingHtml("Loading question and topic files", "The first files are being prepared. This can take a little longer on a slow connection.", 4) + nuggetHtml() + '</div>';
  nTimer = setInterval(function () { var t = document.getElementById("nugtext"); if (loaded || !t) { clearInterval(nTimer); return; } t.textContent = DX.nugget(); }, 7000);
  function retryBox(title, text, code) {
    app.innerHTML = '<div class="wrap stack"><h1>' + esc(title) + '</h1><p class="lede">' + esc(text) + '</p>' + (code ? '<p class="dx-error-code"><b>' + esc(code) + '</b><button class="btn small" data-dx-copy="' + esc(code) + '">Copy code</button><button class="btn small primary" data-dx-report="' + esc(code) + '">Report problem</button></p>' : '') + '<div class="row"><button class="btn primary" id="ld-retry" type="button">Try again</button><a class="btn" href="help.html" style="text-decoration:none">Check my connection</a></div>' + nuggetHtml() + '</div>';
    var b = document.getElementById("ld-retry"); if (b) b.onclick = function () { location.reload(); };
  }
  setTimeout(function () { if (!loaded) retryBox("Still loading…", "Your connection looks slow. Wait a little longer, or tap Try again. Nothing has been lost: your scores are saved on this phone."); }, 9000);
  DX.onQuestionsReady = function () {
    var h = (location.hash || "#home").slice(1).split(/[?\\/]/)[0];
    if (h === "practice" || h === "exam") route();
  };
  DX.onQuestionsProgress = function () {
    var h = (location.hash || "#home").slice(1).split(/[?\\/]/)[0];
    if (h === "practice" && DX.practice && DX.practice.needsDataRefresh && DX.practice.needsDataRefresh() && applyTrackerPracticeLink()) {
      if (current === DX.practice && DX.practice && DX.practice.refreshProgress) DX.practice.refreshProgress();
      return;
    }
    if (h === "practice" && DX.practice && DX.practice.needsDataRefresh && DX.practice.needsDataRefresh()) {
      if (DX.practice.refreshProgress) DX.practice.refreshProgress();
      else route();
    } else if (h === "exam" && DX.exam) {
      if (current === DX.exam && DX.exam.refreshProgress) DX.exam.refreshProgress();
      else route();
    }
  };
  DX.onTfProgress = function () {
    var h = (location.hash || "#home").slice(1).split(/[?\\/]/)[0];
    if (h === "truefalse" && DX.truefalse && DX.truefalse.refreshProgress) DX.truefalse.refreshProgress();
    else if (h === "exam" && DX.tfStems.length) {
      if (current === DX.exam && DX.exam && DX.exam.refreshProgress) DX.exam.refreshProgress();
      else route();
    }
  };
  DX.load().then(function () {
    loaded = true; clearInterval(nTimer);
    if (DX.partial && DX.toast) DX.toast("You can keep exploring while we finish.", "loading");
    DX.onMore = function () {
      var loadState = DX.dataLoad || {}, failedQuestions = (loadState.questionFilesFailed || []).length, failedTerms = (loadState.termFilesFailed || []).length;
      if (DX.toast) {
        if (failedQuestions || failedTerms) DX.toast("Some content did not load (" + failedQuestions + " question banks, " + failedTerms + " term banks). Your loaded content is still available; refresh when your connection is stable.", "warning");
        else DX.toast("All questions and terms have loaded successfully.", "success");
      }
      if (DX.refreshStreakPanel) DX.refreshStreakPanel();
      /* Strip tracker query parameters before deciding which route is active.
         If the first route pass showed the loading placeholder, re-enter that route
         now that the question bank is ready; otherwise refresh the live page in place. */
      var h = (location.hash || "#home").slice(1).split(/[?\\/]/)[0];
      if (h === "home" || h === "") {
        refreshHomeQuestionData();
      } else if (h === "account" && DX.account && DX.account.refreshProgress) {
        DX.account.refreshProgress();
      } else if (h === "practice" && DX.practice) {
        if (current === DX.practice && DX.practice.refreshProgress) DX.practice.refreshProgress();
        else route();
      } else if (h === "exam" && DX.exam) {
        if (current === DX.exam && DX.exam.refreshProgress) DX.exam.refreshProgress();
        else route();
      } else if (h === "truefalse" && DX.truefalse && DX.truefalse.refreshProgress) {
        DX.truefalse.refreshProgress();
      }
      /* Other active data pages are left untouched. Newly loaded content is
         available the next time the user opens them; never tear down a live
         session just because a background file finished downloading. */
    };
    /* Pages that need the account check wait for it; everything else shows at once. */
    var CLOUDY = { screen: 1, remote: 1, board: 1, account: 1, polls: 1, feedback: 1, live: 1, debates: 1, competitions: 1, features: 1 };
    var h0 = (location.hash || "#home").slice(1).split(/[?\/]/)[0], waits = !!CLOUDY[h0];
    var initP = Promise.resolve().then(function () { return DX.cloud.init(); }).catch(function () { });
    var timedOut = false, capped = Promise.race([initP, new Promise(function (r) { setTimeout(function () { timedOut = true; r(); }, 4000); })]);
    if (waits) app.innerHTML = '<div class="wrap stack"><p class="lede">Loading\u2026</p></div>'; else route();
    function after() {
      try {   /* anonymous daily visit note: a random device id, no name, no cookie */
        var c = DX.cloud, adm = c && c.profile && c.profile.is_admin;
        if (c && c.ok && c.sb && !adm) {
          var dev = DX.store.get("dx.device", "");
          if (!dev) { dev = Math.random().toString(36).slice(2, 12) + Date.now().toString(36); DX.store.set("dx.device", dev); }
          c.sb.rpc("visit_ping", { p_device: dev, p_page: (location.hash || "#home").slice(1, 25), p_signed: !!c.user }).then(function () { }, function () { });
        }
      } catch (e) { }
      try { navVisibility(); } catch (e) { }
      var h = (location.hash || "#home").slice(1).split(/[?\/]/)[0];
      if (waits || h === "home" || h === "" || h === "play" || CLOUDY[h] || GATE[h]) route();
    }
    capped.then(after, after);
    initP.then(function () { var h = (location.hash || "#home").slice(1).split(/[?\/]/)[0]; if (timedOut && CLOUDY[h] && DX.cloud && DX.cloud.ok) route(); });
    /* Once the profile has loaded, pages that show admin or member features need a fresh draw (Account and Leaderboards redraw themselves). */
    initP.then(function () { return DX.cloud.loading; }).then(function () {
      var h = (location.hash || "#home").slice(1).split(/[?\/]/)[0];
      if (DX.cloud && DX.cloud.user && CLOUDY[h] && h !== "account" && h !== "board") route();
    });
  }).catch(function (e) {
    loaded = true; clearInterval(nTimer);
    var incident = DX.errors ? DX.errors.capture("DATA-LOAD-001", e, "Question bank initialisation", false) : null;
    retryBox("Could not load the questions", "DxDrill could not reach its question files. Check your connection and tap Try again. Your scores are saved on this phone." + (incident ? " Reference: " + incident.code : ""), incident && incident.code);
  });
})();
