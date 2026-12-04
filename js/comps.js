/* Window competitions: ranked, timed, marked on the server. Questions come from a hidden bank that students cannot read. */
(function () {
  var DX = window.DX, esc = DX.esc, app = null;
  var K = { loaded: false, loading: false, comps: [], mine: {}, bank: [], view: "list", cur: null, st: null, res: null, review: null,
            err: "", msg: "", busy: false, form: {}, poolSearch: "", confirm: null, timer: null, cardTicker: null, deadline: 0, sent: false, analytics: { loaded: false, loading: false, rows: [], error: "" } };

  /* Home-page Daily Challenge: a curated competition named "Daily Challenge: …".
     It reuses the existing server-marked competition engine and never exposes questions or scores. */
  DX.comps = { render: render, onClick: onClick, onInput: onInput, onKey: onKey, leave: leave,
    homeHtml: function () {
      var cloud = C();
      if (!cloud || !cloud.ok || !cloud.user || !cloud.sb) return "";
      return '<section class="section daily-challenge" id="daily-challenge"><p class="eyebrow">Daily challenge</p><p class="muted">Checking today’s challenge…</p></section>';
    },
    loadHomeCard: function () {
      var cloud = C(), host = document.getElementById("daily-challenge");
      if (!host || !cloud || !cloud.ok || !cloud.user || !cloud.sb) return;
      var now = new Date().toISOString();
      cloud.sb.from("competitions")
        .select("id,name,opens_at,closes_at,n_questions,seconds_per_q")
        .ilike("name", "Daily Challenge:%")
        .order("opens_at", { ascending: false })
        .limit(10)
        .then(function (r) {
          if (!host.isConnected || r.error) return;
          var rows = r.data || [], stamp = Date.now();
          if (!rows.length) {
            host.innerHTML = '<p class="eyebrow">Daily challenge</p><h2>Nothing scheduled yet</h2><p class="muted">The next daily challenge will appear here when it is published.</p><a class="btn" href="#competitions" style="text-decoration:none">View competitions</a>';
            return;
          }
          var c = rows.filter(function (x) { return new Date(x.closes_at).getTime() > stamp; })[0] || rows[0];
          cloud.sb.from("competition_entries").select("competition_id,finished_at,current_idx")
            .eq("user_id", cloud.user.id).eq("competition_id", c.id).maybeSingle()
            .then(function (entryResult) {
              if (!host.isConnected || entryResult.error) return;
              var entry = entryResult.data, opens = new Date(c.opens_at).getTime(), closes = new Date(c.closes_at).getTime();
              var state = stamp < opens ? "upcoming" : stamp >= closes ? "closed" : "open";
              var statusText = state === "closed" ? (entry ? "Challenge closed" : "Closed") : entry && entry.finished_at ? "Completed" : entry ? "In progress" : state === "upcoming" ? "Coming up" : "Ready when you are";
              var action = state === "closed" ? (entry ? "View results" : "View competitions") : state === "upcoming" ? "Opens soon" : entry && entry.finished_at ? "Attempt completed" : entry ? "Resume challenge" : "Take daily challenge";
              var detail = state === "closed" ? (entry ? "Your result and the competition leaderboard are ready." : "This challenge has closed. See other competitions.") : state === "upcoming" ? "Opens " + when(c.opens_at) : "Closes " + when(c.closes_at);
              host.innerHTML = '<div class="daily-challenge-head"><p class="eyebrow">Daily challenge</p><span class="daily-challenge-state">' + esc(statusText) + '</span></div>' +
                '<h2>' + esc(c.name.replace(/^Daily Challenge:\\s*/i, "")) + '</h2>' +
                '<p class="muted">' + Number(c.n_questions) + ' questions · ' + Number(c.seconds_per_q) + ' seconds each · one attempt</p>' +
                '<p class="daily-challenge-time">' + esc(detail) + '</p>' +
                '<a class="btn primary" href="#competitions" style="text-decoration:none">' + action + '</a>';
              if (state !== "closed") {
                var timer;
                function updateDailyCountdown() {
                  if (!host.isConnected) { clearInterval(timer); return; }
                  var node = host.querySelector(".daily-challenge-time");
                  if (!node) { clearInterval(timer); return; }
                  var left = (state === "upcoming" ? opens : closes) - Date.now();
                  if (left <= 0) {
                    clearInterval(timer);
                    node.textContent = "Updating challenge status…";
                    setTimeout(function () { if (host.isConnected) DX.comps.loadHomeCard(); }, 500);
                    return;
                  }
                  var total = Math.floor(left / 1000), days = Math.floor(total / 86400);
                  var hours = Math.floor((total % 86400) / 3600), mins = Math.floor((total % 3600) / 60), secs = total % 60;
                  node.textContent = (state === "upcoming" ? "Opens in " : "Closes in ") +
                    (days ? days + "d " : "") + (hours || days ? hours + "h " : "") +
                    mins + "m " + String(secs).padStart(2, "0") + "s";
                }
                updateDailyCountdown();
                timer = setInterval(updateDailyCountdown, 1000);
              }
            });
        });
    }
  };


  var css = document.createElement("style");
  css.textContent =
    ".cmp{background:var(--surface);border:1.5px solid var(--line);border-radius:12px;padding:16px;display:flex;flex-direction:column;gap:10px;min-width:0}" +
    ".cmp-invited{border-color:var(--accent);box-shadow:0 0 0 2px color-mix(in srgb,var(--accent) 18%,transparent)}.cmp-invited>p:first-child strong{color:var(--accent)}" +
    ".cmp-countdown{display:grid;gap:7px;padding:17px 16px;border:1px solid color-mix(in srgb,var(--accent) 45%,var(--line));border-radius:14px;background:linear-gradient(135deg,color-mix(in srgb,var(--accent) 17%,var(--surface)),color-mix(in srgb,var(--accent) 5%,var(--surface)))}.cmp-countdown-label{font-size:11px;font-weight:800;letter-spacing:.16em;color:var(--accent)}.cmp-countdown-time{font-family:var(--font-display);font-size:clamp(25px,6vw,34px);font-weight:800;line-height:1.18;letter-spacing:-.035em;font-variant-numeric:tabular-nums;overflow-wrap:anywhere}.cmp-countdown-caption{font-size:12px;color:var(--muted)}.cmp-countdown.closed{display:block;background:var(--surface2);border-color:var(--line)}.cdetails{padding:13px 14px;border:1px solid var(--line);border-radius:12px;background:var(--surface2)}.cdetails dl{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.35fr);gap:10px 14px;margin:0}.cdetails dt{font-size:13px;color:var(--muted)}.cdetails dd{margin:0;min-width:0;text-align:right;font-size:14px;font-weight:650;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}@media(max-width:420px){.cdetails dl{grid-template-columns:minmax(0,.85fr) minmax(0,1.15fr);gap:10px}.cdetails dd{font-size:13px}.cmp-countdown{padding:15px 13px}}" +
    ".cmp h3{font-family:var(--font-body);font-size:clamp(20px,5vw,22px);font-weight:600;line-height:1.4;letter-spacing:-.01em;overflow-wrap:anywhere}.cmp .tag{font-size:13px;color:var(--muted)}" +
    ".copt{display:block;width:100%;text-align:left;border:1.5px solid var(--line);background:var(--bg);border-radius:10px;padding:12px;min-height:48px;overflow-wrap:anywhere}" +
    ".copt:disabled{opacity:.6}.copt b{display:inline-block;min-width:22px;color:var(--muted)}" +
    ".copt.right{border-color:var(--accent);background:color-mix(in srgb,var(--accent) 16%,var(--bg))}.copt.mine:not(.right){border-style:dashed}" +
    ".cbar{height:8px;border-radius:99px;background:var(--surface2);overflow:hidden}.cbar i{display:block;height:100%;background:var(--accent);transition:width .25s linear}" +
    ".cbar.low i{background:#c0392b}.ctime{font-family:var(--font-display);font-weight:700;font-variant-numeric:tabular-nums}" +
    ".cform input[type=text],.cform input[type=number],.cform input[type=datetime-local],.cform select,.cform textarea{width:100%;border:1.5px solid var(--line);border-radius:10px;padding:10px;background:var(--bg)}" +
    ".cform textarea{min-height:110px;resize:vertical;font-family:ui-monospace,Menlo,monospace;font-size:13px}" +
    ".ctable{width:100%;border-collapse:collapse;font-size:14px}.ctable th,.ctable td{text-align:left;padding:8px 6px;border-bottom:1px solid var(--line)}.ctable td.n,.ctable th.n{text-align:right;font-variant-numeric:tabular-nums}" +
    ".cscroll{overflow-x:auto}" +".cmp-archive{border:1px solid var(--line);border-radius:12px;background:var(--surface2);padding:0 13px;margin-top:4px}.cmp-archive>summary{cursor:pointer;list-style:none;display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 2px;font-size:14px;font-weight:650;color:var(--muted)}.cmp-archive>summary::-webkit-details-marker{display:none}.cmp-archive>summary:after{content:\"+\";font-size:18px;font-weight:500}.cmp-archive[open]>summary:after{content:\"−\"}.cmp-archive-count{font-size:12px;font-weight:500;color:var(--muted)}.cmp-archive-list{display:grid;gap:10px;padding:0 0 13px}.cmp-archive-list .cmp{padding:13px;gap:8px}.cmp-archive-list .cmp-countdown{padding:10px 12px}.cmp-archive-list .cmp-countdown-label{font-size:10px}" +
    ".daily-challenge{background:linear-gradient(135deg,color-mix(in srgb,var(--accent) 13%,var(--surface)),var(--surface));border:1.5px solid var(--line);border-radius:16px;padding:18px;display:flex;flex-direction:column;gap:10px;margin:4px 0 8px}" +
    ".daily-challenge h2{font-size:clamp(20px,4vw,26px);margin:0}.daily-challenge .eyebrow{margin:0}.daily-challenge-head{display:flex;align-items:center;justify-content:space-between;gap:12px}.daily-challenge-state{font-size:12px;font-weight:700;border:1px solid var(--line);border-radius:99px;padding:5px 9px;color:var(--accent)}" +
    ".daily-challenge-time{font-weight:700;font-variant-numeric:tabular-nums;margin:0}" +
    ".pool-manager{border:1px solid var(--line);border-radius:12px;background:var(--surface2);padding:0 12px}.pool-manager>summary{cursor:pointer;list-style:none;padding:12px 2px;font-weight:650}.pool-manager>summary::-webkit-details-marker{display:none}.pool-manager>summary:after{content:\"+\";float:right}.pool-manager[open]>summary:after{content:\"−\"}.pool-manager-list{display:grid;gap:8px;padding:0 0 12px}.pool-manager-row{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;border-top:1px solid var(--line);padding-top:9px}.pool-manager-row>span{min-width:0;overflow-wrap:anywhere}.pool-search{margin:4px 0 8px}.pool-choice-list{display:grid;gap:8px;max-height:230px;overflow:auto;padding:10px;border:1px solid var(--line);border-radius:10px;background:var(--surface2)}.pool-choice{display:flex;align-items:center;gap:9px;padding:5px 2px}.pool-choice input{width:auto!important;flex:0 0 auto}.pool-choice span{overflow-wrap:anywhere}.pool-choice small{margin-left:auto;color:var(--muted);white-space:nowrap}.pool-selection-count{font-size:13px;color:var(--muted);margin:6px 0 0}";
  document.head.appendChild(css);

  function C() { return DX.cloud; }
  function admin() { return !!(C().profile && C().profile.is_admin); }
  function when(s) { try { return new Date(s).toLocaleString([], { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" }); } catch (e) { return String(s); } }
  function clsLabel(id) { var c = DX.curriculum.classes.filter(function (x) { return x.id === id; })[0]; return c ? c.label : (id || ""); }
  function mmss(ms) { var s = Math.round(Number(ms) / 1000), m = Math.floor(s / 60); return m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }
  function status(c) { var n = Date.now(); return n < new Date(c.opens_at).getTime() ? "soon" : n > new Date(c.closes_at).getTime() ? "closed" : "open"; }
  function competitionPoolsLabel(c) { return Array.isArray(c.pools) && c.pools.length ? c.pools.join(", ") : c.pool || "Whole bank"; }
  function fail(e, fb) {
    var m = (e && e.message) || "";
    if (C().isDown(e)) return "DxDrill’s online part is not answering. It may be waking up, so try again in a minute.";
    if (/not open yet/i.test(m)) return "This competition has not opened yet.";
    if (/too late to start/i.test(m)) return "It is too late to start. A full attempt needs to finish before the competition closes.";
    if (/not enough questions/i.test(m)) return "The hidden bank does not have enough questions for that. " + (/have (\d+)/.test(m) ? "It has " + m.match(/have (\d+)/)[1] + "." : "");
    if (/results not open/i.test(m)) return "Results open when the competition closes.";
    if (/4 options/i.test(m)) return m.replace(/^.*question/i, "Question");
    if (/admin_create_competition_multi|admin_update_competition_multi/i.test(m) && /schema cache|does not exist|could not find|function/i.test(m)) return "Run supabase/update-57.sql in Supabase to enable multi-pool competitions.";
    if (/admin_create_competition|admin_daily_challenge_analytics|review_while_open/i.test(m) && /schema cache|does not exist|could not find|function/i.test(m)) return "Run supabase/update-55.sql in Supabase to enable the new challenge settings and analytics.";
    if (/schema cache|does not exist|comp_state|competitions/i.test(m)) return "Competitions are not switched on yet. Run supabase/update-4.sql in Supabase.";
    if (/not allowed/i.test(m)) return "Only the admin can do that.";
    return fb;
  }
  function stopTimer() { if (K.timer) { clearInterval(K.timer); K.timer = null; } }
  function leave() { stopTimer(); K.loaded = false; K.loading = false; K.confirm = null; if (K.view === "play") K.view = "list"; }
  function repaint() { if ((location.hash || "").split("?")[0] === "#competitions" && app) render(app); }
  function sharedCompetitionId() {
    var hash = location.hash || "", q = hash.indexOf("?");
    if (q < 0) return 0;
    var params = new URLSearchParams(hash.slice(q + 1));
    var id = Number(params.get("challenge"));
    return Number.isSafeInteger(id) && id > 0 ? id : 0;
  }
  function shareCompetition(id, name) {
    var url = location.origin + location.pathname + location.search + "#competitions?challenge=" + encodeURIComponent(id);
    var title = "Join this DxDrill challenge";
    var message = "You're invited to " + name + " on DxDrill. Open this link to view the challenge and join if it is still open: " + url;
    if (navigator.share) {
      navigator.share({ title: title, text: message, url: url }).catch(function (e) {
        if (e && e.name !== "AbortError") K.msg = "Could not open the share sheet. You can copy the challenge link instead: " + url;
        repaint();
      });
      return;
    }
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(url).then(function () { K.msg = "Challenge link copied. Share it with your classmates!"; repaint(); })
        .catch(function () { K.msg = "Copy this challenge link: " + url; repaint(); });
    } else {
      K.msg = "Copy this challenge link: " + url; repaint();
    }
  }
  function focusSharedCompetition() {
    var id = sharedCompetitionId();
    if (!id || K.view !== "list" || !K.loaded || !app) return;
    var card = app.querySelector('[data-competition-card="' + id + '"]');
    if (card) {
      card.classList.add("cmp-invited");
      card.scrollIntoView({ behavior: "smooth", block: "center" });
    } else if (!K.msg) {
      K.msg = "That challenge isn't in the current list. It may have ended or is no longer available.";
      repaint();
    }
  }

  function load() {
    var sb = C().sb;
    Promise.all([
      sb.from("competitions").select("*").order("opens_at", { ascending: false }).limit(20),
      sb.from("competition_entries").select("competition_id,finished_at").eq("user_id", C().user.id),
      admin() ? sb.rpc("admin_comp_bank") : Promise.resolve({ data: [] }),
      sharedCompetitionId() ? sb.from("competitions").select("*").eq("id", sharedCompetitionId()).maybeSingle() : Promise.resolve({ data: null })
    ]).then(function (r) {
      if (r[0].error) throw r[0].error;
      if (r[1].error) throw r[1].error;
      if (r[3] && r[3].error) throw r[3].error;
      K.comps = r[0].data || [];
      if (r[3] && r[3].data && !K.comps.some(function (x) { return Number(x.id) === Number(r[3].data.id); })) K.comps.unshift(r[3].data);
      K.mine = {};
      (r[1].data || []).forEach(function (x) { K.mine[x.competition_id] = { finished: !!x.finished_at }; });
      K.bank = (r[2] && r[2].data) || [];
      K.loaded = true; K.loading = false; K.err = ""; repaint();
    }).catch(function (e) { K.err = fail(e, "Could not load the competitions."); K.down = C().isDown(e); K.loaded = true; K.loading = false; repaint(); });
  }
  function act(p, ok) {
    K.busy = true; K.err = ""; K.msg = ""; repaint();
    return p.then(function (r) {
      if (r && r.error) throw r.error;
      if (ok) ok(r);
      if (K.msg && DX.toast) DX.toast(K.msg, "success");
    }).then(function () { K.busy = false; repaint(); })
      .catch(function (e) {
        K.busy = false; K.err = fail(e, "That did not work. Try again.");
        if (DX.toast) DX.toast(K.err, "error");
        repaint();
      });
  }

  /* ---------- playing ---------- */
  function setState(r) {
    var row = (r.data && r.data[0]) || null; K.st = row; K.sent = false; stopTimer();
    if (row && row.state === "question") {
      K.deadline = performance.now() + Number(row.secs_left) * 1000;
      K.timer = setInterval(tick, 200);
    }
    if (row && row.state === "finished" && K.cur) K.mine[K.cur.id] = { finished: true };
  }
  function tick() {
    var left = Math.max(0, K.deadline - performance.now()), per = K.cur ? K.cur.seconds_per_q * 1000 : 30000;
    var t = document.getElementById("cd-t"), bar = document.getElementById("cd-b");
    if (t) t.textContent = Math.ceil(left / 1000) + "s";
    if (bar) { bar.firstChild.style.width = Math.min(100, left * 100 / per) + "%"; bar.className = "cbar" + (left < 6000 ? " low" : ""); }
    if (left <= 0 && !K.sent && K.st && K.st.state === "question") { K.sent = true; send(-1); }
  }
  function recoverAnswerState(previousIndex, reason) {
    K.busy = true; K.err = ""; K.msg = "Checking your saved challenge progress…"; repaint();
    var recovery = C().sb.rpc("comp_state", { p_comp: K.cur.id });
    var recoveryTimeout = new Promise(function (_, reject) {
      setTimeout(function () { reject(new Error("Challenge state recovery timed out")); }, 12000);
    });
    Promise.race([recovery, recoveryTimeout]).then(function (r) {
      if (r.error) throw r.error;
      setState(r); K.busy = false; K.retry = false; K.err = "";
      var currentIndex = K.st && K.st.state === "question" ? Number(K.st.q_idx) : -1;
      K.msg = K.st && K.st.state === "finished"
        ? "Your challenge has been safely completed."
        : currentIndex > previousIndex
          ? "Your previous answer was received. We restored your next question."
          : "Your saved progress is safe. You can continue from the current question.";
      repaint();
    }).catch(function (e) {
      K.busy = true; K.retry = true;
      K.err = fail(e, reason || "We couldn't confirm whether your answer was received. Tap Try again to safely restore your challenge.");
      K.msg = ""; repaint();
    });
  }
  function send(choice) {
    if (!K.st || K.st.state !== "question" || K.busy) return;
    var previousIndex = Number(K.st.q_idx), settled = false, timeoutId;
    K.sent = true; stopTimer(); K.busy = true; K.err = ""; K.msg = "Sending your answer…"; repaint();
    var request = C().sb.rpc("comp_answer", { p_comp: K.cur.id, p_idx: previousIndex, p_choice: choice });
    var timeout = new Promise(function (_, reject) {
      timeoutId = setTimeout(function () {
        var e = new Error("Answer submission timed out");
        e.code = "DX_ANSWER_TIMEOUT"; reject(e);
      }, 12000);
    });
    Promise.race([request, timeout]).then(function (r) {
      if (r.error) throw r.error;
      settled = true; clearTimeout(timeoutId);
      K.busy = false; K.msg = ""; K.retry = false; setState(r); repaint();
    }).catch(function (e) {
      if (settled) return;
      settled = true; clearTimeout(timeoutId);
      /* The server may have committed the answer even if the response was lost.
         Always read authoritative state before allowing another answer. */
      if (DX.errors && DX.errors.capture) DX.errors.capture("COMP-SUBMIT-001", e, "Timed competition answer submission · " + (e && e.code === "DX_ANSWER_TIMEOUT" ? "client wait limit reached" : "RPC rejected or connection interrupted"), false);
      recoverAnswerState(previousIndex, e && e.code === "DX_ANSWER_TIMEOUT"
        ? "The answer request took too long. We're checking whether the server saved it."
        : fail(e, "The answer request was interrupted. We're checking your saved progress."));
    });
  }
  function begin(c) {
    K.cur = c; K.view = "play"; K.st = null;
    act(C().sb.rpc("comp_start", { p_comp: c.id }), function (r) { setState(r); if (K.st && K.st.state === "question") K.mine[c.id] = { finished: false }; })
      .then(function () { if (K.err) K.view = "list"; repaint(); });
  }

  function playHtml() {
    var s = K.st, c = K.cur;
    if (!s) return DX.loadingHtml("Starting your challenge", "Preparing your first question…", 2);
    if (s.state === "finished") return '<section class="cmp"><h3>You have finished</h3><p>Your answers are saved. Your provisional score is available now. ' + (c.review_while_open ? "You can review your answers now; the leaderboard remains hidden until the challenge closes." : "The full answer review and leaderboard will be available when the challenge closes.") + '</p><div class="row tight"><button class="btn primary" data-act="provisional">View your result</button><button class="btn ghost" data-act="back">Back to competitions</button></div></section>';
    if (s.state !== "question") return DX.loadingHtml("Loading the next question", "Your answer is being checked and the next question is being prepared.", 2);
    var letters = ["A", "B", "C", "D"];
    return '<section class="cmp"><div class="row tight" style="justify-content:space-between"><span class="tag">Question ' + (Number(s.q_idx) + 1) + ' of ' + s.q_total + '</span><span class="ctime" id="cd-t" aria-live="off"></span></div>' +
      '<div class="cbar" id="cd-b"><i style="width:100%"></i></div><h3>' + esc(s.q_text) + '</h3>' +
      s.q_options.map(function (o, i) { return '<button class="copt" data-act="pick" data-i="' + i + '"' + (K.busy ? " disabled" : "") + '><b>' + letters[i] + '</b> ' + esc(o) + '</button>'; }).join("") +
      '<p class="tag">Answers are not shown until the competition closes. Your time per question counts as a tiebreaker.</p></section>';
  }

  /* ---------- results ---------- */
  function openResults(c) {
    K.cur = c; K.view = "results"; K.res = null; K.review = null; K.err = ""; var sb = C().sb;
    K.busy = true; repaint();
    Promise.all([sb.rpc("comp_my_result", { p_comp: c.id }), sb.rpc("comp_leaderboard", { p_comp: c.id }), sb.rpc("comp_class_board", { p_comp: c.id })]).then(function (r) {
      var er = r[0].error || r[1].error || r[2].error; if (er) throw er;
      K.res = { me: (r[0].data || [])[0] || null, lb: r[1].data || [], cls: r[2].data || [] }; K.busy = false; repaint();
    }).catch(function (e) { K.busy = false; K.err = fail(e, "Could not load the results."); K.view = "list"; repaint(); });
  }
  function openProvisional(c) {
    K.cur = c; K.view = "provisional"; K.res = null; K.review = null; K.err = ""; K.busy = true; repaint();
    C().sb.rpc("comp_my_provisional_result", { p_comp: c.id }).then(function (r) {
      if (r.error) throw r.error;
      K.res = (r.data || [])[0] || null; K.busy = false; repaint();
    }).catch(function (e) { K.busy = false; K.err = fail(e, "Could not load your provisional score."); repaint(); });
  }
  function provisionalHtml() {
    var c = K.cur, R = K.res;
    var head = '<div class="row tight"><button class="btn ghost small" data-act="back">Back to competitions</button></div><header><p class="eyebrow">Provisional result</p><h1>' + esc(c.name) + '</h1></header>';
    if (K.busy || !R) return head + DX.loadingHtml("Loading your score", "Retrieving your saved competition result…", 2);
    var score = '<section class="cmp"><h3>Your provisional score: ' + R.score + ' of ' + R.q_total + '</h3><p class="tag">Time taken: ' + mmss(R.total_ms) + '</p><p class="muted">This is your personal score only. The leaderboard and class rankings will be available when the challenge closes.</p>' +
      (c.review_while_open ? '<div class="row tight"><button class="btn primary" data-act="review"' + (K.busy ? " disabled" : "") + '>Review my answers</button></div>' : '<p class="muted">Answer review opens when the challenge closes.</p>') + '</section>';
    var review = !K.review ? "" : '<section class="section stack"><h2>Your answers</h2>' + K.review.map(function (x) {
      var L = ["A", "B", "C", "D"];
      return '<div class="cmp"><span class="tag">Question ' + (x.idx + 1) + ' · ' + (x.was_correct ? "correct" : x.your_choice < 0 ? "out of time" : "wrong") + '</span><p>' + esc(x.q_text) + '</p>' +
        x.q_options.map(function (o, i) { return '<div class="copt' + (i === x.right_answer ? " right" : "") + (i === x.your_choice ? " mine" : "") + '"><b>' + L[i] + '</b> ' + esc(o) + (i === x.your_choice ? " (your answer)" : "") + '</div>'; }).join("") +
        (x.explain ? '<p class="why">' + esc(x.explain) + '</p>' : "") + '</div>'; }).join("") + '</section>';
    return head + score + review;
  }

  function resultsHtml() {
    var c = K.cur, R = K.res;
    var head = '<div class="row tight"><button class="btn ghost small" data-act="back">Back</button></div><header><p class="eyebrow">Results</p><h1>' + esc(c.name) + '</h1></header>';
    if (!R) return head + DX.loadingHtml("Loading competition results", "Fetching your result and the class rankings…", 3);
    var me = R.me ? '<section class="cmp"><h3>Your result: ' + R.me.score + ' of ' + R.me.q_total + '</h3><p class="tag">Rank ' + R.me.my_rank + ' of ' + R.me.participants + ' · time ' + mmss(R.me.total_ms) + '</p></section>' : '<p class="muted">You did not take part in this one.</p>';
    var lb = R.lb.length ? '<section class="section stack"><h2>Top scores</h2><div class="cscroll"><table class="ctable"><thead><tr><th class="n">#</th><th>Name</th><th>Class</th><th class="n">Score</th><th class="n">Time</th></tr></thead><tbody>' +
      R.lb.slice(0, 50).map(function (x, i) { return '<tr><td class="n">' + (i + 1) + '</td><td>' + esc(x.display_name) + '</td><td>' + esc(clsLabel(x.class_id)) + '</td><td class="n">' + x.score + '/' + x.q_total + '</td><td class="n">' + mmss(x.total_ms) + '</td></tr>'; }).join("") +
      '</tbody></table></div></section>' : '<p class="muted">Nobody took part.</p>';
    var cl = R.cls.length ? '<section class="section stack"><h2>Classes</h2><p class="hint">Average score per student who took part.</p><div class="cscroll"><table class="ctable"><thead><tr><th>Class</th><th class="n">Students</th><th class="n">Average</th></tr></thead><tbody>' +
      R.cls.map(function (x) { return '<tr><td>' + esc(clsLabel(x.class_id)) + '</td><td class="n">' + x.participants + '</td><td class="n">' + Number(x.avg_score).toFixed(1) + '</td></tr>'; }).join("") + '</tbody></table></div></section>' : "";
    var rv = "";
    if (R.me) {
      if (!K.review) rv = '<div class="row tight"><button class="btn" data-act="review"' + (K.busy ? " disabled" : "") + '>Review my answers</button></div>';
      else rv = '<section class="section stack"><h2>Your answers</h2>' + K.review.map(function (x) {
        var L = ["A", "B", "C", "D"];
        return '<div class="cmp"><span class="tag">Question ' + (x.idx + 1) + ' · ' + (x.was_correct ? "correct" : x.your_choice < 0 ? "out of time" : "wrong") + '</span><p>' + esc(x.q_text) + '</p>' +
          x.q_options.map(function (o, i) { return '<div class="copt' + (i === x.right_answer ? " right" : "") + (i === x.your_choice ? " mine" : "") + '"><b>' + L[i] + '</b> ' + esc(o) + (i === x.your_choice ? " (your answer)" : "") + '</div>'; }).join("") +
          (x.explain ? '<p class="why">' + esc(x.explain) + '</p>' : "") + '</div>'; }).join("") + '</section>';
    }
    return head + me + lb + cl + rv;
  }

  /* ---------- list + admin ---------- */
  function cardHtml(c) {
    var st = status(c), mine = K.mine[c.id], btn = "", line;
    if (st === "soon") line = "Opens " + when(c.opens_at);
    else if (st === "open") line = "Open until " + when(c.closes_at);
    else line = "Closed " + when(c.closes_at);
    var countdownTarget = st === "soon" ? new Date(c.opens_at).getTime() : st === "open" ? new Date(c.closes_at).getTime() : 0;
    var countdown = st === "closed" ? '<div class="cmp-countdown closed"><span class="cmp-countdown-label">Challenge ended</span></div>' :
      '<div class="cmp-countdown"><span class="cmp-countdown-label">' + (st === "soon" ? "OPENS IN" : "CLOSING IN") + '</span><span class="cmp-countdown-time" data-countdown data-target="' + countdownTarget + '" data-mode="' + st + '">…</span><span class="cmp-countdown-caption">' + (st === "soon" ? "Get ready for the next challenge" : "Finish before the competition closes") + '</span></div>';
    if (st === "open") btn = mine ? (mine.finished ? (c.review_while_open ? '<button class="btn primary" data-act="provisional">Review your answers</button>' : '<span class="tag">Finished. Results open when it closes.</span>') : '<button class="btn primary" data-act="start" data-id="' + c.id + '"' + (K.busy ? " disabled" : "") + '>Resume</button>') : '<button class="btn primary" data-act="start" data-id="' + c.id + '"' + (K.busy ? " disabled" : "") + '>Start</button>';
    if (st === "closed" || admin()) btn += (btn ? " " : "") + '<button class="btn' + (st === "closed" ? " primary" : " ghost small") + '" data-act="results" data-id="' + c.id + '">' + (st === "closed" ? "Results" : "Results (admin)") + '</button>';
    var detailsOpen = K.details === c.id, invited = sharedCompetitionId() === Number(c.id);
    var details = detailsOpen ? '<section class="cdetails"><dl>' +
      '<dt>Status</dt><dd>' + (st === "soon" ? "Upcoming" : st === "open" ? "Open" : "Closed") + '</dd>' +
      '<dt>Opens</dt><dd>' + esc(when(c.opens_at)) + '</dd>' +
      '<dt>Closes</dt><dd>' + esc(when(c.closes_at)) + '</dd>' +
      '<dt>Questions</dt><dd>' + Number(c.n_questions) + '</dd>' +
      '<dt>Time per question</dt><dd>' + Number(c.seconds_per_q) + ' seconds</dd>' +
      '<dt>Attempts</dt><dd>One per student</dd>' +
      '<dt>Answer review</dt><dd>' + (c.review_while_open ? "Immediately after finishing" : "After closing") + '</dd>' +
      (admin() ? '<dt>Question pools</dt><dd>' + esc(competitionPoolsLabel(c)) + '</dd>' : '') +
      '</dl></section>' : "";
    var adm = !admin() ? "" : '<div class="row tight">' + (st !== "closed" ? '<button class="btn ghost small" data-act="cedit" data-id="' + c.id + '">Edit</button><button class="btn ghost small" data-act="cend" data-id="' + c.id + '">End now</button>' : "") +
      '<button class="btn ghost small" data-act="cdel" data-id="' + c.id + '">Delete</button></div>' +
      (K.confirm === c.id ? '<p class="note bad">Delete this competition and every result? This cannot be undone.</p><div class="row tight"><button class="btn small primary" data-act="cdelyes" data-id="' + c.id + '">Yes, delete</button><button class="btn ghost small" data-act="cno">Cancel</button></div>' : "");
    return '<article class="cmp' + (invited ? ' cmp-invited' : '') + '" data-competition-card="' + Number(c.id) + '"><p class="tag">' + (invited ? '<strong>Shared challenge</strong> · ' : '') + esc(line) + '</p><h3>' + esc(c.name) + '</h3><p class="tag">' + c.n_questions + ' questions · ' + c.seconds_per_q + ' seconds each · one attempt</p>' + countdown + '<div class="row tight">' + btn + '<button class="btn ghost small" data-act="details" data-id="' + c.id + '">' + (detailsOpen ? 'Hide details' : 'Details') + '</button><button class="btn ghost small" data-act="share" data-id="' + c.id + '">Share</button></div>' + details + adm + '</article>';
  }
  function fv(id, d) { return K.form[id] !== undefined ? K.form[id] : d; }
  function localDT(ms) { var d = new Date(ms - new Date().getTimezoneOffset() * 60000); return d.toISOString().slice(0, 16); }
  function poolEditorHtml() {
    if (!K.poolSelected) return "";
    var rows = K.poolQuestions || [], locked = rows.some(function(x){return x.pool_locked;});
    var items = rows.map(function(x){
      var used=x.used_in_attempt, disabled=used||locked, id=esc(x.question_id);
      return '<article class="cmp"><div class="row tight" style="justify-content:space-between"><strong>'+id+'</strong><span class="tag">'+(used?'Used in past attempt · read-only':locked?'Pool locked by scheduled/open challenge':'Editable')+'</span></div>'+
      '<div class="field"><label class="label">Question</label><textarea id="pq-q-'+id+'"'+(disabled?' disabled':'')+'>'+esc(x.question_text)+'</textarea></div>'+
      x.question_options.map(function(o,i){return '<div class="field"><label class="label">Option '+ "ABCD"[i] +'</label><input id="pq-o-'+id+'-'+i+'" type="text" value="'+esc(o)+'"'+(disabled?' disabled':'')+'></div>';}).join("")+
      '<div class="field"><label class="label">Correct answer</label><select id="pq-a-'+id+'"'+(disabled?' disabled':'')+'>'+x.question_options.map(function(o,i){return '<option value="'+i+'"'+(i===x.answer_index?' selected':'')+'>'+"ABCD"[i]+'</option>';}).join("")+'</select></div>'+
      '<div class="field"><label class="label">Explanation</label><textarea id="pq-e-'+id+'"'+(disabled?' disabled':'')+'>'+esc(x.explanation||"")+'</textarea></div>'+
      (!disabled?'<button class="btn small primary" data-act="qsave" data-qid="'+id+'">Save question</button>':'')+'</article>';
    }).join("");
    return '<section class="section stack cform"><div class="row tight" style="justify-content:space-between"><div><h3>Pool: '+esc(K.poolSelected)+'</h3><p class="hint">'+rows.length+' questions · '+(locked?'Editing locked until the assigned challenge closes.':'Questions used in attempts are read-only.')+'</p></div><button class="btn ghost small" data-act="poolclose">Close</button></div>'+
    '<div class="field"><label class="label">Rename pool</label><input id="pool-rename" maxlength="40" value="'+esc(K.poolSelected)+'"'+(locked?' disabled':'')+'></div>'+(!locked?'<button class="btn small" data-act="poolrename">Save pool name</button>':'')+(items||'<p class="muted">No questions in this pool.</p>')+'</section>';
  }
  function adminHtml() {
    var total=K.bank.reduce(function(n,b){return n+Number(b.questions);},0);
    var poolRows=K.bank.map(function(b){return '<div class="pool-manager-row" data-pool-search="'+esc(b.pool.toLowerCase())+'"><span><strong>'+esc(b.pool)+'</strong> · '+b.questions+' questions</span><div class="row tight"><button class="btn ghost small" data-act="poolview" data-pool="'+esc(b.pool)+'">View / edit</button><button class="btn ghost small" data-act="pooldel" data-pool="'+esc(b.pool)+'">Delete</button></div></div>';}).join("");
    var bank='<section class="section stack cform"><h2>Admin: hidden question bank</h2><p class="hint">View and edit pools. Questions already used in attempts are protected; pools assigned to scheduled/open challenges are locked.</p>'+
    (K.bank.length?'<p class="hint">In the bank: '+K.bank.length+' pools · '+total+' questions</p>':'<p class="hint">The bank is empty.</p>')+
    (K.bank.length?'<div class="field pool-search"><label class="label" for="pool-search">Search pools</label><input type="text" id="pool-search" placeholder="Find a pool by name" value="'+esc(K.poolSearch||"")+'"></div><details class="pool-manager"><summary>Browse question pools ('+K.bank.length+')</summary><div class="pool-manager-list" id="pool-manager-list">'+poolRows+'</div></details>':'')+
    '<div class="field"><label class="label" for="ci-pool">Import into pool</label><input type="text" id="ci-pool" maxlength="40" value="'+esc(fv("ci-pool","general"))+'"></div>'+
    '<div class="field"><label class="label" for="ci-text">Questions (JSON)</label><textarea id="ci-text" spellcheck="false">'+esc(fv("ci-text",""))+'</textarea></div>'+
    '<div class="row tight"><button class="btn small primary" data-act="import">Import questions</button></div>'+
    (K.poolConfirm?'<p class="note bad">Delete every question in “'+esc(K.poolConfirm)+'”? This is blocked while challenges or past attempts depend on it.</p><div class="row tight"><button class="btn small primary" data-act="pooldelyes">Yes, delete</button><button class="btn ghost small" data-act="cno">Cancel</button></div>':'')+'</section>';
    var now=Date.now(), analytics=dailyAnalyticsHtml(), editing=!!K.editCompId, ec=editing?K.comps.filter(function(x){return Number(x.id)===Number(K.editCompId);})[0]:null;
    var selectedPools=fv("cf-pools",ec?(Array.isArray(ec.pools)&&ec.pools.length?ec.pools:(ec.pool?[ec.pool]:[])):[]);
    var selectedLookup=Array.isArray(selectedPools)?selectedPools:[];
    var poolChoices=K.bank.map(function(b){var chosen=selectedLookup.indexOf(b.pool)>=0;return '<label class="pool-choice cf-pool-choice-row" data-pool-choice-search="'+esc(b.pool.toLowerCase())+'"><input type="checkbox" data-pool-choice value="'+esc(b.pool)+'"'+(chosen?' checked':'')+'><span>'+esc(b.pool)+'</span><small>'+b.questions+'</small></label>';}).join("");
    var create='<section class="section stack cform"><h2>'+(editing?'Edit competition':'Admin: new competition')+'</h2>'+
    '<div class="field"><label class="label" for="cf-name">Name</label><input type="text" id="cf-name" maxlength="80" value="'+esc(fv("cf-name",ec?ec.name:""))+'"></div>'+
    '<div class="teamrow"><div class="field"><label class="label" for="cf-open">Opens</label><input type="datetime-local" id="cf-open" value="'+esc(fv("cf-open",ec?localDT(new Date(ec.opens_at).getTime()):localDT(now)))+'"></div><div class="field"><label class="label" for="cf-close">Closes</label><input type="datetime-local" id="cf-close" value="'+esc(fv("cf-close",ec?localDT(new Date(ec.closes_at).getTime()):localDT(now+2*86400000)))+'"></div></div>'+
    '<div class="teamrow"><div class="field"><label class="label" for="cf-n">Questions</label><input type="number" id="cf-n" min="1" max="100" value="'+esc(fv("cf-n",ec?String(ec.n_questions):"10"))+'"></div><div class="field"><label class="label" for="cf-sec">Seconds each</label><input type="number" id="cf-sec" min="5" max="300" value="'+esc(fv("cf-sec",ec?String(ec.seconds_per_q):"30"))+'"></div></div>'+
    '<div class="field"><span class="label">Question pools</span><p class="hint">Choose one or more pools. DxDrill will draw randomly from their combined questions. Leave “Whole bank” selected to include every pool.</p>'+
    '<div class="field"><label class="pool-choice"><input type="checkbox" data-pool-all'+(selectedLookup.length?'':' checked')+'> <span>Whole bank</span></label></div>'+
    (K.bank.length?'<div class="field"><label class="label" for="cf-pool-search">Search pools</label><input type="text" id="cf-pool-search" placeholder="Filter available pools" value="'+esc(fv("cf-pool-search",""))+'"></div><div class="pool-choice-list" id="cf-pool-choice-list">'+poolChoices+'</div>':'<p class="muted">No named pools yet. The competition will use the whole bank.</p>')+
    '<p class="pool-selection-count" id="pool-selection-count">'+(selectedLookup.length?selectedLookup.length+' pools selected':'Whole bank selected')+'</p></div>'+
    '<div class="field"><label><input type="checkbox" id="cf-review-open"'+(fv("cf-review-open",ec?(ec.review_while_open?"true":"false"):"false")==="true"?' checked':'')+'> Allow students to review their own answers immediately after finishing</label><p class="hint">The leaderboard remains hidden until closing.</p></div>'+
    (editing?'<p class="hint">Only competitions with no student attempts can be edited. Once a student starts, settings are locked to protect their attempt.</p>':'<p class="hint">Students must start early enough to finish before it closes.</p>')+
    '<div class="row tight"><button class="btn small primary" data-act="'+(editing?'cupdate':'create')+'">'+(editing?'Save changes':'Create competition')+'</button>'+(editing?'<button class="btn ghost small" data-act="ceditcancel">Cancel edit</button>':'')+'</div></section>';
    return bank+poolEditorHtml()+create+analytics;
  }
  function loadDailyAnalytics(force) {
    var A = K.analytics;
    if (!admin() || A.loading || (A.loaded && !force)) return;
    A.loading = true; A.error = "";
    C().sb.rpc("admin_daily_challenge_analytics", { p_days: 90 }).then(function (r) {
      A.loading = false; A.loaded = true;
      if (r.error) { A.error = "Could not load Daily Challenge analytics. Run supabase/update-55.sql in Supabase."; A.rows = []; }
      else { A.rows = r.data || []; }
      repaint();
    }).catch(function () {
      A.loading = false; A.loaded = true; A.error = "Could not reach the server for Daily Challenge analytics."; repaint();
    });
  }
  function dailyAnalyticsHtml() {
    var A = K.analytics, rows = A.rows || [];
    if (!A.loaded && !A.loading) loadDailyAnalytics(false);
    var total = rows.reduce(function (n, x) { return n + Number(x.participants || 0); }, 0);
    var finished = rows.reduce(function (n, x) { return n + Number(x.completed || 0); }, 0);
    var pct = total ? (finished * 100 / total).toFixed(1) + "%" : "—";
    var avgRows = rows.filter(function (x) { return x.avg_score_pct != null && Number(x.completed) > 0; });
    var avg = avgRows.length ? (avgRows.reduce(function (n, x) { return n + Number(x.avg_score_pct) * Number(x.completed); }, 0) /
      avgRows.reduce(function (n, x) { return n + Number(x.completed); }, 0)).toFixed(1) + "%" : "—";
    var body = A.loading || !A.loaded ? DX.loadingHtml("Loading Daily Challenge analytics", "Summarising participation and completion over the last 90 days…", 3) :
      A.error ? '<p class="note bad">' + esc(A.error) + '</p>' :
      !rows.length ? '<p class="muted">No Daily Challenge history found in the last 90 days.</p>' :
      '<div class="statrow"><div class="stat"><b>' + total + '</b><span>Challenge entries</span></div><div class="stat"><b>' + finished + '</b><span>Completed</span></div><div class="stat"><b>' + pct + '</b><span>Completion rate</span></div><div class="stat"><b>' + avg + '</b><span>Weighted average score</span></div></div>' +
      '<div class="cscroll"><table class="ctable"><thead><tr><th>Challenge</th><th>Date</th><th class="n">Joined</th><th class="n">Finished</th><th class="n">Avg. score</th></tr></thead><tbody>' +
      rows.map(function (x) { return '<tr><td>' + esc(x.challenge_name) + '</td><td>' + esc(new Date(x.challenge_day + "T12:00:00").toLocaleDateString()) + '</td><td class="n">' + Number(x.participants) + '</td><td class="n">' + Number(x.completed) + '</td><td class="n">' + (x.avg_score_pct == null ? "—" : Number(x.avg_score_pct).toFixed(1) + "%") + '</td></tr>'; }).join("") +
      '</tbody></table></div>';
    return '<section class="section stack"><div class="row tight" style="justify-content:space-between"><div><h2>Daily Challenge analytics</h2><p class="hint">Participation and completion across the last 90 days. A participant is a student who started that challenge.</p></div><button class="btn ghost small" data-act="analytics-refresh"' + (A.loading ? " disabled" : "") + '>Refresh</button></div>' + body + '</section>';
  }

  function updateCardCountdowns() {
    if (!app || K.view !== "list") return;
    var nodes = app.querySelectorAll("[data-countdown]"), now = Date.now(), expired = false;
    Array.prototype.forEach.call(nodes, function (node) {
      var left = Number(node.getAttribute("data-target")) - now;
      if (left <= 0) {
        node.textContent = node.getAttribute("data-mode") === "soon" ? "Starting now" : "Closing now";
        expired = true;
        return;
      }
      var total = Math.floor(left / 1000), days = Math.floor(total / 86400), hours = Math.floor((total % 86400) / 3600);
      var mins = Math.floor((total % 3600) / 60), secs = total % 60, parts = [];
      if (days) parts.push(days + "d");
      if (hours || days) parts.push(hours + "h");
      parts.push(mins + "m");
      parts.push(String(secs).padStart(2, "0") + "s");
      node.textContent = parts.join(" ");
    });
    if (expired && !K.countdownRefresh) {
      K.countdownRefresh = true;
      setTimeout(function () { K.countdownRefresh = false; K.loaded = false; K.loading = false; load(); }, 1200);
    }
  }
  function syncCardTicker() {
    if (K.view === "list" && K.loaded) {
      updateCardCountdowns();
      if (!K.cardTicker) K.cardTicker = setInterval(updateCardCountdowns, 1000);
    } else if (K.cardTicker) { clearInterval(K.cardTicker); K.cardTicker = null; }
  }

  function render(a) {
    app = a; var c = C();
    if (!c || !c.ok) { a.innerHTML = '<div class="wrap stack"><h1>Challenges</h1><p class="lede">Challenges could not load. Check your connection and refresh.</p></div>'; return; }
    if (!c.user) { a.innerHTML = '<div class="wrap stack"><header><p class="eyebrow">Challenges</p><h1>Sign in to play</h1><p class="lede">Ranked, timed rounds for the whole school.</p></header><a class="btn primary" href="#account" style="text-decoration:none;align-self:flex-start">Sign in or create an account</a></div>'; return; }
    var body = "";
    if (!K.loaded && K.view === "list") { body = DX.loadingHtml("Loading challenges", "Checking current, upcoming and past competitions…", 4); if (!K.loading) { K.loading = true; load(); } }
    var note = (K.err ? '<p class="note bad" role="alert">' + esc(K.err) + '</p>' + (K.retry ? '<div class="row tight"><button class="btn small" data-act="resume">Try again</button></div>' : K.down ? '<div class="row tight"><button class="btn small" data-act="back">Try again</button></div>' : "") : "") + (K.msg ? '<p class="note">' + esc(K.msg) + '</p>' : "");
    if (K.view === "play") body = playHtml();
    else if (K.view === "provisional") body = provisionalHtml();
    else if (K.view === "results") body = resultsHtml();
    else if (K.loaded) {
      var currentComps = K.comps.filter(function (x) { return status(x) !== "closed"; });
      var pastComps = K.comps.filter(function (x) { return status(x) === "closed"; });
      var currentHtml = currentComps.length
        ? '<section class="stack"><h2>Current &amp; upcoming</h2>' + currentComps.map(cardHtml).join("") + '</section>'
        : '<section class="stack"><h2>Current &amp; upcoming</h2><p class="muted">No active or upcoming challenges.</p></section>';
      var sharedPast = pastComps.some(function (x) { return Number(x.id) === sharedCompetitionId(); });
      var pastHtml = pastComps.length
        ? '<details class="cmp-archive"' + (sharedPast ? ' open' : '') + '><summary><span>Past challenges</span><span class="cmp-archive-count">' + pastComps.length + ' closed</span></summary><div class="cmp-archive-list">' + pastComps.map(cardHtml).join("") + '</div></details>'
        : '';
      body = (K.comps.length ? currentHtml + pastHtml : '<p class="muted">No competitions yet.</p>') + (admin() ? adminHtml() : "");
    }
    var head = K.view === "list" ? '<header><p class="eyebrow">Challenges</p><h1>Challenges</h1><p class="lede">Ranked and timed. Every student gets different questions from a hidden bank, and answers stay secret until it closes.</p></header>' : "";
    a.innerHTML = '<div class="wrap stack">' + head + note + body + '</div>';
    ["ci-pool", "ci-text", "cf-name", "cf-open", "cf-close", "cf-n", "cf-sec", "cf-pool-search"].forEach(function (id) { var el = document.getElementById(id); if (el && K.form[id] !== undefined) el.value = K.form[id]; });
    var poolSearch=document.getElementById("pool-search"); if(poolSearch) poolSearch.value=K.poolSearch||"";
    var poolQuery=(K.poolSearch||"").trim().toLowerCase(); Array.prototype.forEach.call(document.querySelectorAll("[data-pool-search]"),function(row){row.hidden=!!poolQuery&&row.getAttribute("data-pool-search").indexOf(poolQuery)<0;});
    var cfPoolSearch=document.getElementById("cf-pool-search"), cfPoolQuery=cfPoolSearch?cfPoolSearch.value.trim().toLowerCase():""; Array.prototype.forEach.call(document.querySelectorAll("[data-pool-choice-search]"),function(row){row.hidden=!!cfPoolQuery&&row.getAttribute("data-pool-choice-search").indexOf(cfPoolQuery)<0;});
    if (K.view === "play" && K.st && K.st.state === "question") tick();
    syncCardTicker();
    if (K.view === "list" && K.loaded && sharedCompetitionId()) setTimeout(focusSharedCompetition, 0);
  }

  function onInput(e) {
    var target=e.target, id=target&&target.id;
    if (id && /^c[if]-/.test(id)) K.form[id] = target.type === "checkbox" ? (target.checked ? "true" : "false") : target.value;
    if (id === "pool-search") {
      K.poolSearch=target.value; var query=target.value.trim().toLowerCase();
      Array.prototype.forEach.call(document.querySelectorAll("[data-pool-search]"),function(row){row.hidden=!!query&&row.getAttribute("data-pool-search").indexOf(query)<0;});
    }
    if (id === "cf-pool-search") {
      var q=target.value.trim().toLowerCase();
      Array.prototype.forEach.call(document.querySelectorAll("[data-pool-choice-search]"),function(row){row.hidden=!!q&&row.getAttribute("data-pool-choice-search").indexOf(q)<0;});
    }
    if (target && target.hasAttribute("data-pool-all")) {
      if (target.checked) {
        K.form["cf-pools"]=[];
        Array.prototype.forEach.call(document.querySelectorAll("[data-pool-choice]"),function(input){input.checked=false;});
      } else if (!Array.isArray(K.form["cf-pools"]) || !K.form["cf-pools"].length) {
        target.checked=true;
      }
      updatePoolSelectionCount();
    } else if (target && target.hasAttribute("data-pool-choice")) {
      var selected=Array.isArray(K.form["cf-pools"])?K.form["cf-pools"].slice():[];
      var pool=target.value, at=selected.indexOf(pool);
      if (target.checked&&at<0) selected.push(pool);
      if (!target.checked&&at>=0) selected.splice(at,1);
      K.form["cf-pools"]=selected;
      var all=document.querySelector("[data-pool-all]"); if(all) all.checked=selected.length===0;
      updatePoolSelectionCount();
    }
  }
  function updatePoolSelectionCount() {
    var selected=Array.isArray(K.form["cf-pools"])?K.form["cf-pools"]:[];
    var label=document.getElementById("pool-selection-count");
    if(label) label.textContent=selected.length?selected.length+" pools selected":"Whole bank selected";
  }
  function onKey(e) {
    if (K.view !== "play" || !K.st || K.st.state !== "question") return;
    var i = "abcd".indexOf(e.key.toLowerCase()); if (i < 0) i = ["1", "2", "3", "4"].indexOf(e.key);
    if (i >= 0) send(i);
  }
  function parseItems(text) {
    var d = JSON.parse(text), arr = Array.isArray(d) ? d : (d && d.questions) || [], out = [], skipped = 0;
    arr.forEach(function (x) {
      if (x && typeof x.q === "string" && Array.isArray(x.options) && x.options.length === 4 && typeof x.answer === "number" && x.id) { var ord = DX.optOrder(x.options.map(String)); out.push({ id: String(x.id), q: x.q, options: ord.map(function (i) { return String(x.options[i]); }), answer: ord.indexOf(x.answer), explain: x.explain || "" }); }
      else skipped++;
    });
    return { items: out, skipped: skipped };
  }
  function onClick(e) {
    var b = e.target.closest("[data-act]"); if (!b || b.disabled) return;
    var a = b.getAttribute("data-act"), sb = C().sb, id = parseInt(b.getAttribute("data-id"), 10);
    var comp = function () { return K.comps.filter(function (x) { return x.id === id; })[0]; };
    if (a === "analytics-refresh") { K.analytics.loaded = false; loadDailyAnalytics(true);
    } else if (a === "details") { K.details = K.details === id ? null : id; repaint();
    } else if (a === "share") { var cs = comp(); if (cs) shareCompetition(cs.id, cs.name);
    } else if (a === "start") { var c1 = comp(); if (c1) begin(c1);
    } else if (a === "resume") { K.err = ""; K.msg = "Restoring your saved challenge…"; act(sb.rpc("comp_state", { p_comp: K.cur.id }), function (r) { setState(r); K.retry = false; K.msg = ""; });
    } else if (a === "pick") { send(parseInt(b.getAttribute("data-i"), 10));
    } else if (a === "back") { stopTimer(); K.view = "list"; K.err = ""; K.retry = false; K.loaded = false; K.loading = false; repaint();
    } else if (a === "results") { var c2 = comp(); if (c2) openResults(c2);
    } else if (a === "provisional") { if (K.cur) openProvisional(K.cur);
    } else if (a === "review") {
      act(sb.rpc("comp_review", { p_comp: K.cur.id }), function (r) { K.review = r.data || []; });
    } else if (a === "cend") { act(sb.rpc("admin_end_competition", { p_id: id }), function () { K.loaded = false; K.loading = false; K.msg = "Competition ended."; });
    } else if (a === "cdel") { K.confirm = id; repaint();
    } else if (a === "cno") { K.confirm = null; K.poolConfirm = null; repaint();
    } else if (a === "cdelyes") { K.confirm = null; act(sb.rpc("admin_delete_competition", { p_id: id }), function () { K.comps = K.comps.filter(function (x) { return x.id !== id; }); K.msg = "Competition deleted."; });
    } else if (a === "cedit") { var ce=comp(); if(ce){K.editCompId=ce.id;K.form={};K.form["cf-pools"]=Array.isArray(ce.pools)&&ce.pools.length?ce.pools.slice():(ce.pool?[ce.pool]:[]);K.form["cf-review-open"]=ce.review_while_open?"true":"false";repaint();}
    } else if (a === "ceditcancel") { K.editCompId=null;K.form={};repaint();
    } else if (a === "cupdate") {
      var ef = K.form, eid = K.editCompId;
      /* Read every editable field from the live form at submit time. The edit
         form is prefilled from the competition record, but K.form is only
         populated after an input event; untouched fields must not become empty. */
      var field = function(id, fallback) { var el = document.getElementById(id); return el ? el.value : fallback; };
      var name = String(field("cf-name", ef["cf-name"] || "")).trim();
      var eo = field("cf-open", ef["cf-open"]), ec = field("cf-close", ef["cf-close"]);
      var openMs = eo ? Date.parse(eo) : NaN, closeMs = ec ? Date.parse(ec) : NaN;
      var nQuestions = parseInt(field("cf-n", ef["cf-n"]), 10);
      var secondsPerQuestion = parseInt(field("cf-sec", ef["cf-sec"]), 10);
      var poolInputs = document.querySelectorAll("[data-pool-choice]:checked"), selectedPools = [];
      Array.prototype.forEach.call(poolInputs, function(input) { selectedPools.push(input.value); });
      var reviewEl = document.getElementById("cf-review-open");
      var reviewWhileOpen = reviewEl ? reviewEl.checked : ef["cf-review-open"] === "true";
      if (!eid || name.length < 3 || name.length > 80) {
        K.err = "Competition name must contain 3 to 80 characters.";
        if (DX.toast) DX.toast(K.err, "error");
        return repaint();
      }
      if (!isFinite(openMs) || !isFinite(closeMs) || closeMs <= openMs) {
        K.err = "Enter valid competition dates. The closing date and time must be later than the opening date and time.";
        if (DX.toast) DX.toast(K.err, "error");
        return repaint();
      }
      act(sb.rpc("admin_update_competition_multi", {
        p_id: eid, p_name: name,
        p_opens: new Date(openMs).toISOString(), p_closes: new Date(closeMs).toISOString(),
        p_n: nQuestions, p_sec: secondsPerQuestion,
        p_pools: selectedPools.length ? selectedPools : null,
        p_review_while_open: reviewWhileOpen
      }), function () {
        K.editCompId = null; K.form = {}; K.loaded = false; K.loading = false; K.msg = "Competition updated.";
      });
    } else if (a === "poolview") { var sp=b.getAttribute("data-pool");K.poolSelected=sp;K.poolQuestions=null;act(sb.rpc("admin_comp_pool_questions",{p_pool:sp}),function(r){K.poolQuestions=r.data||[];});
    } else if (a === "poolclose") { K.poolSelected=null;K.poolQuestions=null;repaint();
    } else if (a === "poolrename") { var np=(document.getElementById("pool-rename")||{}).value||"";act(sb.rpc("admin_rename_comp_pool",{p_old:K.poolSelected,p_new:np}),function(){K.poolSelected=np.trim();K.loaded=false;K.loading=false;K.msg="Pool renamed.";});
    } else if (a === "qsave") { var qid=b.getAttribute("data-qid"),get=function(id){var el=document.getElementById(id);return el?el.value:"";},opts=[0,1,2,3].map(function(i){return get("pq-o-"+qid+"-"+i);});act(sb.rpc("admin_update_comp_question",{p_id:qid,p_q:get("pq-q-"+qid),p_options:opts,p_answer:parseInt(get("pq-a-"+qid),10),p_explain:get("pq-e-"+qid)}),function(){K.msg="Question saved.";sb.rpc("admin_comp_pool_questions",{p_pool:K.poolSelected}).then(function(r){if(!r.error)K.poolQuestions=r.data||[];repaint();});});
    } else if (a === "pooldel") { K.poolConfirm = b.getAttribute("data-pool"); repaint();
    } else if (a === "pooldelyes") {
      var pl = K.poolConfirm; K.poolConfirm = null;
      act(sb.rpc("admin_delete_comp_pool", { p_pool: pl }), function (r) { K.msg = "Deleted " + r.data + " questions."; K.loaded = false; K.loading = false; });
    } else if (a === "import") {
      var txt = (K.form["ci-text"] || "").trim(), pool = (K.form["ci-pool"] || "general").trim() || "general", parsed;
      if (!txt) { K.err = "Paste the questions first."; return repaint(); }
      try { parsed = parseItems(txt); } catch (er) { K.err = "That is not valid JSON. Paste the checker’s output exactly."; return repaint(); }
      if (!parsed.items.length) { K.err = "No usable questions found. Each needs an id, q, 4 options and a numeric answer."; return repaint(); }
      var chunks = [], i; for (i = 0; i < parsed.items.length; i += 250) chunks.push(parsed.items.slice(i, i + 250));
      var chain = Promise.resolve(0);
      chunks.forEach(function (ch) { chain = chain.then(function (n) { return sb.rpc("admin_import_comp_questions", { p_items: ch, p_pool: pool }).then(function (r) { if (r.error) throw r.error; return n + Number(r.data || 0); }); }); });
      act(chain.then(function (n) { return { data: n }; }), function (r) {
        K.msg = "Imported " + r.data + " question" + (r.data === 1 ? "" : "s") + " into “" + pool + "”." + (parsed.skipped ? " Skipped " + parsed.skipped + " that did not fit." : ""); K.form["ci-text"] = ""; K.loaded = false; K.loading = false; });
    } else if (a === "create") {
      var f = K.form, name = (f["cf-name"] || "").trim();
      var openEl = document.getElementById("cf-open"), closeEl = document.getElementById("cf-close");
      var op = openEl ? openEl.value : (f["cf-open"] || localDT(Date.now()));
      var cl = closeEl ? closeEl.value : (f["cf-close"] || localDT(Date.now() + 2 * 86400000));
      var openMs = op ? Date.parse(op) : NaN, closeMs = cl ? Date.parse(cl) : NaN;
      var n = parseInt(f["cf-n"] || "10", 10), sec = parseInt(f["cf-sec"] || "30", 10);
      if (name.length < 3) { K.err = "Give the competition a name."; return repaint(); }
      if (!isFinite(openMs) || !isFinite(closeMs) || closeMs <= openMs) { K.err = "Choose valid competition dates. The closing date and time must be later than the opening date and time."; return repaint(); }
      var reviewOpen = f["cf-review-open"] === "true";
      var selectedPools = Array.isArray(f["cf-pools"]) && f["cf-pools"].length ? f["cf-pools"] : null;
      var createArgs = { p_name: name, p_opens: new Date(openMs).toISOString(), p_closes: new Date(closeMs).toISOString(), p_n: n, p_sec: sec, p_pools: selectedPools, p_review_while_open: reviewOpen };
      var createRequest = sb.rpc("admin_create_competition_multi", createArgs);
      act(createRequest, function () {
        K.form["cf-name"] = ""; K.form["cf-review-open"] = "false"; K.msg = "Competition created."; K.loaded = false; K.loading = false; });
    }
  }
})();
