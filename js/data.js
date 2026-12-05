/* Shared helpers and data loading for DxDrill. */
window.DX = window.DX || {};
(function () {
  var DX = window.DX, storageFailureLogged = false;

  DX.store = {
    get: function (k, d) {
      try { var v = localStorage.getItem(k); return v ? JSON.parse(v) : d; } catch (e) { if (DX.errors && !storageFailureLogged) { storageFailureLogged = true; DX.errors.capture("STORAGE-001", e, "Reading local device storage", false); } return d; }
    },
    set: function (k, v) {
      try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch (e) { if (DX.errors && !storageFailureLogged) { storageFailureLogged = true; DX.errors.capture("STORAGE-001", e, "Writing local device storage", false); } return false; }
    }
  };

  DX.esc = function (s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  };

  /* A shuffled order for a question's options (a list of indexes). Options that point at each other
     ("All of the above", "Both A and B") would stop making sense after a shuffle, so those questions keep their order. */
  DX.optOrder = function (opts) {
    var idx = opts.map(function (_, i) { return i; });
    var fixed = opts.some(function (o) { return /\b(all|none|both|neither)\b[^.]{0,20}\b(above|these|of the)\b|\b(option|choice)s? [A-D]\b|\b[A-D] (and|&|or) [A-D]\b/i.test(String(o)); });
    return fixed ? idx : DX.shuffle(idx);
  };
  /* A picture for a question. "image" is a file name inside data/img/histo/ (as before), or a path with a folder such as
     "gross/upper-limb-01.jpg" or "clinical/froment-sign.jpg", which lives in data/img/. An optional "credit" is shown under it. */
  DX.imgSrc = function (name) {
    name = String(name || "");
    if (!/^[A-Za-z0-9][A-Za-z0-9._'\/-]*\.(jpg|jpeg|png|webp)$/i.test(name) || name.indexOf("..") > -1 || name.indexOf("//") > -1) return "";
    /* Encode each segment so valid filenames containing apostrophes load reliably. */
    return "data/img/" + (name.indexOf("/") > -1 ? "" : "histo/") + name.split("/").map(function (part) { return encodeURIComponent(part).replace(/\x27/g, "%27"); }).join("/");
  };
  DX.qImg = function (q, cls) {
    var src = q && q.image ? DX.imgSrc(q.image) : ""; if (!src) return "";
    var e = DX.esc || function (s) { return String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    return '<figure class="qimg ' + (cls || "") + '"><img src="' + e(src) + '" alt="' + e(q.alt || "Picture for this question") + '" loading="lazy" decoding="async">' +
      (q.credit && cls !== "small" ? '<figcaption>' + e(q.credit) + '</figcaption>' : "") + '</figure>';
  };

  /* If a picture cannot load (weak connection, missing file), show a clear note with a retry button instead of a blank gap. */
  document.addEventListener("error", function (e) {
    var img = e.target;
    if (!img || img.tagName !== "IMG" || !img.closest || !img.closest(".qimg") || img.getAttribute("data-failed")) return;
    img.setAttribute("data-failed", "1");
    var fig = img.closest(".qimg"), box = document.createElement("div");
    box.className = "qimgfail"; box.setAttribute("role", "status");
    box.innerHTML = '<span>The picture could not load.</span> <button type="button" class="btn small">Try again</button>';
    box.querySelector("button").onclick = function () {
      var src = img.getAttribute("src").split("?")[0];
      box.parentNode.removeChild(box); img.removeAttribute("data-failed"); img.hidden = false;
      img.src = src + "?r=" + Date.now();
    };
    img.hidden = true; fig.insertBefore(box, img);
  }, true);
  DX.shuffle = function (a) {
    a = a.slice();
    for (var i = a.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1));
      var t = a[i]; a[i] = a[j]; a[j] = t;
    }
    return a;
  };

  DX.pct = function (n, d) { return d ? Math.round(100 * n / d) : 0; };

  /* Honest, shared loading feedback. Remote requests do not expose reliable progress. */
  DX.loadingHtml = function (title, detail, rows) {
    var count = Math.max(0, Math.min(5, Number(rows) || 0)), e = DX.esc;
    return '<section class="dx-loading" role="status" aria-live="polite" aria-atomic="true">' +
      '<span class="dx-loading-mark" aria-hidden="true"></span><div class="dx-loading-copy"><b>' + e(title || "Loading") + '</b>' +
      (detail ? '<p>' + e(detail) + '</p>' : '') + '</div></section>' +
      (count ? '<div class="dx-skeleton-list" aria-hidden="true">' + Array.from({ length: count }).map(function (_, i) {
        return '<div class="dx-skeleton-row"><i></i><span style="--dx-skeleton-width:' + (58 + (i % 3) * 13) + '%"></span></div>';
      }).join('') + '</div>' : '');
  };

  /* Per-question history on this device: { id: {n: attempts, c: correct, last: 1|0} } */
  DX.stats = function () { return DX.store.get("dx.stats", {}); };
  DX.record = function (items) {
    var st = DX.stats();
    items.forEach(function (it) {
      var s = st[it.id] || { n: 0, c: 0, last: 0 };
      s.n++; if (it.ok) s.c++; s.last = it.ok ? 1 : 0; s.lastAt = Date.now();
      st[it.id] = s;
    });
    DX.store.set("dx.stats", st);
  };

  /* Retry transient CDN/edge failures with backoff; report a useful timeout instead of
     the browser's opaque "signal is aborted" message. */
  function getJSON(url, tries) {
    tries = tries || 3;
    var ctl = window.AbortController ? new AbortController() : null, timedOut = false;
    var timer = setTimeout(function () { timedOut = true; if (ctl) ctl.abort(); }, 20000);
    return fetch(url, ctl ? { signal: ctl.signal } : undefined).then(function (r) {
      clearTimeout(timer);
      if (!r.ok) throw new Error(url + " (" + r.status + ")");
      return r.json();
    }).catch(function (e) {
      clearTimeout(timer);
      if (timedOut) e = new Error("Timed out after 20 seconds loading " + url);
      if (tries > 1) {
        var delay = (4 - tries) * 700;
        return new Promise(function (resolve) { setTimeout(resolve, delay); }).then(function () { return getJSON(url, tries - 1); });
      }
      throw e;
    });
  }
  function pool(tasks, n) {
    var i = 0;
    return Promise.all(new Array(Math.min(n, tasks.length)).fill(0).map(function () {
      return (function nx() { if (i >= tasks.length) return Promise.resolve(); return tasks[i++]().then(nx); })();
    }));
  }

  DX.load = function () {
    DX.dataLoad = { questionFilesFailed: [], termFilesFailed: [], questionFilesLoaded: 0, questionFilesTotal: 0, termFilesLoaded: 0, termFilesTotal: 0, complete: false, incomplete: false };
    DX.questions = []; DX.tfStems = []; DX.terms = []; DX.topicById = {}; DX.areaById = {}; DX.subjectById = {};
    var manP = getJSON("data/manifest.json");   /* fetched at the same time as the curriculum */
    manP.catch(function () { });
    return getJSON("data/curriculum.json").then(function (cur) {
      DX.curriculum = cur;
      cur.subjects.forEach(function (s) {
        DX.subjectById[s.id] = s;
        s.areas.forEach(function (a) {
          a.subject = s.id; DX.areaById[a.id] = a;
          a.topics.forEach(function (t) {
            t.area = a.id; t.subject = s.id; t.count = 0; DX.topicById[t.id] = t;
          });
        });
      });
      return manP;
    }).then(function (man) {
      var questionJobs = [], termJobs = [];
      DX.questionsReady = false;
      DX.questionsLoading = true;
      DX.questionFilesLoaded = 0;
      DX.questionFilesTotal = (man.questions || []).length;
      DX.dataLoad.questionFilesTotal = DX.questionFilesTotal;
      DX.dataLoad.termFilesTotal = (man.terms || []).length;
      /* Start True/False files first so that mode can become usable before the full bank finishes. */
      var questionFiles = (man.questions || []).slice().sort(function (a, b) {
        return (String(b).indexOf("tf-") === 0 ? 1 : 0) - (String(a).indexOf("tf-") === 0 ? 1 : 0);
      });
      questionFiles.forEach(function (f) {
        questionJobs.push(function () { return getJSON("data/questions/" + f + ".json").then(function (d) {
          /* One topic for the whole file ("topic"), or a "topic" on each question to mix topics in one file. A question's own topic wins. */
          var beforeTf = DX.tfStems.length;
          var fileT = DX.topicById[d.topic], bad = 0;
          if (!fileT && !d.questions.some(function (q) { return DX.topicById[q.topic]; })) {
            var topicError = new Error("Question file has no topic mapped to the curriculum: " + f);
            console.warn(topicError.message);
            DX.dataLoad.questionFilesFailed.push({ file: f, reason: "unknown-topic" });
            DX.questionFilesLoaded++; DX.dataLoad.questionFilesLoaded = DX.questionFilesLoaded;
            if (DX.errors && DX.errors.capture) DX.errors.capture("DATA-LOAD-001", topicError, "Question bank topic mapping: " + f, false);
            return;
          }
          d.questions.forEach(function (q) {
            var t = DX.topicById[q.topic] || fileT;
            if (!t) { bad++; return; }
            q.topic = t.id; q.area = t.area; q.subject = t.subject; q.file = f;
            if (q.type === "tf") {
              /* Keep true/false stems separate from every existing question mode. */
              var okTf = q.id && q.q && Array.isArray(q.items) && q.items.length >= 4 && q.items.length <= 5 &&
                q.items.every(function (x) { return x && x.text && typeof x.answer === "boolean" && x.explain; });
              if (!okTf) { console.warn("Skipped a malformed true/false stem: " + q.id); return; }
              if (DX.tfStems.some(function (x) { return x.id === q.id; })) { console.warn("Duplicate true/false id: " + q.id); return; }
              DX.tfStems.push(q); t.tfCount = (t.tfCount || 0) + 1;
              return;
            }
            DX.questions.push(q); t.count++;
          });
          if (DX.tfStems.length > beforeTf && DX.onTfProgress) DX.onTfProgress();
          if (bad) console.warn(bad + " question(s) in " + f + " have no known topic and were skipped");
          DX.questionFilesLoaded++;
          DX.dataLoad.questionFilesLoaded = DX.questionFilesLoaded;
          if (!DX.questionsReady && DX.questions.length) {
            DX.questionsReady = true;
            if (DX.onQuestionsReady) DX.onQuestionsReady();
          } else if (DX.questionsReady && DX.onQuestionsProgress) DX.onQuestionsProgress();
        }).catch(function (e) {
          DX.dataLoad.questionFilesFailed.push({ file: f, reason: String(e && e.message || e).slice(0, 180) });
          DX.questionFilesLoaded++; DX.dataLoad.questionFilesLoaded = DX.questionFilesLoaded;
          console.warn("Could not load question file", f, e.message);
          if (DX.errors && DX.errors.capture) DX.errors.capture("DATA-LOAD-001", e, "Loading question bank: " + f, false);
        }); });
      });
      (man.terms || []).forEach(function (f) {
        termJobs.push(function () { return getJSON("data/" + f + ".json").then(function (d) {
          d.terms.forEach(function (x) {
            var t = DX.topicById[x.topic];
            if (!t) return;
            x.area = t.area; x.subject = t.subject;
            DX.terms.push(x);
          });
          DX.dataLoad.termFilesLoaded++;
        }).catch(function (e) {
          DX.dataLoad.termFilesFailed.push({ file: f, reason: String(e && e.message || e).slice(0, 180) });
          DX.dataLoad.termFilesLoaded++;
          console.warn("Could not load terms file", f, e.message);
          if (DX.errors && DX.errors.capture) DX.errors.capture("DATA-LOAD-001", e, "Loading term bank: " + f, false);
        }); });
      });
      /* Let the app shell open as soon as the curriculum and manifest are ready.
         The question and term files continue loading in the background. Pages that
         need the bank wait for DX.loadingQuestions to become false. */
      DX.loadingQuestions = true;
      DX.questionsReady = false;
      DX.partial = true;
      /* Question-bank readiness is independent of the optional terminology bank. */
      var connection = typeof navigator !== "undefined" ? (navigator.connection || navigator.mozConnection || navigator.webkitConnection) : null;
      var concurrentLoads = 8;
      if (connection && (connection.saveData || connection.effectiveType === "2g" || (Number(connection.downlink) > 0 && Number(connection.downlink) <= 0.5))) concurrentLoads = 1;
      else if (connection && (connection.effectiveType === "3g" || (Number(connection.downlink) > 0 && Number(connection.downlink) < 1))) concurrentLoads = 2;
      var questionLoad = pool(questionJobs, concurrentLoads).then(function () {
        DX.loadingQuestions = false;
        DX.questionsLoading = false;
        DX.questionsReady = true;
        if (DX.onTfProgress) DX.onTfProgress();
        if (DX.onMore) DX.onMore();
      });
      var termLoad = pool(termJobs, Math.min(4, concurrentLoads));
      DX.loadComplete = Promise.all([questionLoad, termLoad]).then(function () {
        DX.dataLoad.complete = true;
        DX.dataLoad.incomplete = DX.dataLoad.questionFilesFailed.length > 0 || DX.dataLoad.termFilesFailed.length > 0;
        DX.partial = false;
        if (DX.onMore) DX.onMore();
      });
      return;
    });
  };

  /* Same-origin, local-only bridge from DxDrill attempts back to MB Exam Tracker. */
  DX.trackerBridge = { key: "mb-tracker-results-v1", record: function (context, result) {
    if (!context || !context.trackerId || !result) return false;
    try { var key = "mb-tracker-results-v1", rows = JSON.parse(window.localStorage.getItem(key) || "[]"); if (!Array.isArray(rows)) rows = [];
      var row = Object.assign({ id: "dx-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 8), trackerId: String(context.trackerId), createdAt: Date.now(), schemaVersion: 1 }, result);
      if (rows.some(function (x) { return x.id === row.id; })) return true; rows.unshift(row); window.localStorage.setItem(key, JSON.stringify(rows.slice(0, 200))); return true;
    } catch (e) { console.warn("Could not return this result to MB Exam Tracker", e); return false; }
  }};

  DX.areaCount = function (areaId) {
    return DX.areaById[areaId].topics.reduce(function (n, t) { return n + t.count; }, 0);
  };
  DX.subjectCount = function (subId) {
    return DX.subjectById[subId].areas.reduce(function (n, a) { return n + DX.areaCount(a.id); }, 0);
  };
})();
