/* Small, private study groups built on DxDrill accounts. */
(function () {
  var DX = window.DX, app = null, state = { groups: [], selected: null, detail: null, loading: false, error: "", message: "" };
  function cloud() { return DX.cloud; }
  function esc(v) { return DX.esc(v == null ? "" : v); }
  function active() { return (location.hash || "").split(/[?\/]/)[0] === "#studygroups"; }
  function notify(message, kind) { if (message && DX.toast) DX.toast(message, kind || "success"); }
  function note() { return (state.error ? '<p class="note bad" role="alert">' + esc(state.error) + '</p>' : "") + (state.message ? '<p class="note" role="status">' + esc(state.message) + '</p>' : ""); }
  function loadGroups() {
    var c = cloud(); if (!c || !c.user || !c.sb) return;
    state.loading = true; state.error = ""; paint();
    c.sb.rpc("study_group_dashboard").then(function (r) {
      state.loading = false;
      if (r.error) { state.error = "Could not load study groups. Check that supabase/update-29.sql has been run."; notify(state.error, "error"); }
      else state.groups = Array.isArray(r.data) ? r.data : [];
      if (state.selected && !state.groups.some(function (g) { return g.id === state.selected; })) { state.selected = null; state.detail = null; }
      paint();
      if (state.selected) loadDetail(state.selected);
    }).catch(function () { state.loading = false; state.error = "Could not reach the server."; notify(state.error, "error"); paint(); });
  }
  function loadDetail(id) {
    var c = cloud(); if (!c || !c.user) return;
    state.selected = id; state.detail = null; state.error = ""; paint();
    c.sb.rpc("study_group_detail", { p_group_id: id }).then(function (r) {
      if (r.error) { state.error = r.error.message || "Could not load this group."; notify(state.error, "error"); }
      else state.detail = r.data || null;
      paint();
    }).catch(function () { state.error = "Could not reach the server."; notify(state.error, "error"); paint(); });
  }
  function topicChoices(selected) {
    var out = [], subjects = DX.curriculum && DX.curriculum.subjects || [], questions = DX.questions || [];
    subjects.forEach(function (subject) {
      (subject.areas || []).forEach(function (area) {
        var options = (area.topics || []).map(function (topic) {
          var ids = questions.filter(function (q) { return q && q.topic === topic.id && q.id; }).map(function (q) { return String(q.id); });
          return ids.length ? '<option value="' + esc(topic.id) + '"' + (selected === topic.id ? ' selected' : '') + '>' + esc(topic.name) + ' (' + ids.length + ' MCQs)</option>' : '';
        }).join('');
        if (options) out.push('<optgroup label="' + esc(subject.name + ' · ' + area.name) + '">' + options + '</optgroup>');
      });
    });
    return out.join('');
  }
  function groupList() {
    if (state.loading) return DX.loadingHtml("Loading your study groups", "Checking your groups and shared study goals…", 3);
    if (!state.groups.length) return '<p class="muted">You have not joined a study group yet. Create one or enter an invite code from a classmate.</p>';
    return '<div class="sg-list">' + state.groups.map(function (g) {
      var target = Number(g.goal_target) || 0, progress = Number(g.weekly_correct) || 0;
      return '<button class="sg-card" type="button" data-sg="open" data-id="' + esc(g.id) + '"><span class="sg-card-main"><b>' + esc(g.name) + '</b><small>' + Number(g.member_count) + ' members · ' + (target ? progress + ' / ' + target + ' correct this week' : 'No weekly goal set') + '</small></span><span class="sg-arrow">Open →</span></button>';
    }).join("") + '</div>';
  }
  function detailView() {
    var d = state.detail;
    if (!d) return DX.loadingHtml("Opening study group", "Loading group members, topics and progress…", 3);
    var target = Number(d.goal_target) || 0, progress = Number(d.weekly_correct) || 0, pct = target ? Math.min(100, Math.round(progress / target * 100)) : 0;
    var topicName = "";
    (DX.curriculum.subjects || []).forEach(function (s) { (s.areas || []).forEach(function (a) { (a.topics || []).forEach(function (t) { if (t.id === d.goal_topic) topicName = t.name; }); }); });
    var members = Array.isArray(d.members) ? d.members : [];
    return '<section class="sg-detail"><div class="row tight"><button class="btn ghost small" data-sg="back">← All groups</button><span class="sg-owner">' + (d.is_owner ? 'Group creator' : 'Member') + '</span></div>' +
      '<h2>' + esc(d.name) + '</h2>' + (d.description ? '<p>' + esc(d.description) + '</p>' : '') +
      '<div class="sg-invite"><div><span class="label">Invite code</span><b>' + esc(d.invite_code) + '</b></div><button class="btn small" data-sg="copy" data-code="' + esc(d.invite_code) + '">Copy invite</button></div>' +
      '<section class="sg-goal"><h3>Shared weekly goal</h3>' + (target ? '<p class="hint">Topic: <b>' + esc(topicName || d.goal_topic) + '</b></p><div class="sg-progress"><b>' + progress + ' / ' + target + '</b><span>correct responses in this topic over the last 7 days</span></div><div class="sg-track"><i style="width:' + pct + '%"></i></div>' : '<p class="muted">No goal yet. The group creator can choose a curriculum topic and set a shared weekly target.</p>') +
      (d.is_owner ? '<div class="sg-setgoal"><label class="field"><span class="label">Curriculum topic</span><select id="sg-topic"><option value="">Choose a topic</option>' + topicChoices(d.goal_topic) + '</select></label><div class="row tight"><label class="field"><span class="label">Weekly target</span><input id="sg-target" type="number" min="1" max="10000" step="1" value="' + (target || 100) + '"></label><button class="btn small primary" data-sg="goal">Save goal</button></div></div>' : '') + '</section>' +
      '<h3>Member contributions · last 7 days</h3><div class="sg-members">' + members.map(function (m) { return '<div class="sg-member"><span><b>' + esc(m.name) + '</b><small>' + (m.role === 'owner' ? 'Group creator' : 'Member') + '</small></span><strong>' + Number(m.weekly_correct) + '</strong></div>'; }).join('') + '</div>' +
      '<p class="hint">Progress counts correct MCQ responses from group members during the rolling last 7 days. Only group members can see this group’s details and contributions.</p></section>';
  }
  function view() {
    var c = cloud();
    if (!c || !c.ok) return '<div class="wrap stack"><h1>Study groups</h1><p class="lede">Accounts are temporarily unavailable. Try again when the connection returns.</p></div>';
    if (!c.user) return '<div class="wrap stack"><header><p class="eyebrow">Study together</p><h1>Study groups</h1><p class="lede">Sign in to create a group, join classmates and work towards a shared weekly goal.</p></header><a class="btn primary" href="#account" style="text-decoration:none;align-self:flex-start">Sign in or create an account</a></div>';
    return '<div class="wrap wide stack"><header><p class="eyebrow">Study together</p><h1>Study groups</h1><p class="lede">Create a small group, share its invite code, and see how everyone is contributing to your shared weekly practice goal.</p></header>' + note() +
      (state.selected ? detailView() : '<section class="section stack"><h2>Your groups</h2>' + groupList() + '</section><section class="section stack"><h2>Create a group</h2><div class="field"><label class="label" for="sg-name">Group name</label><input id="sg-name" maxlength="50" minlength="3" placeholder="e.g. Anatomy revision circle"></div><div class="field"><label class="label" for="sg-description">Short description (optional)</label><input id="sg-description" maxlength="240" placeholder="What are you working on?"></div><button class="btn primary" data-sg="create">Create study group</button></section><section class="section stack"><h2>Join a group</h2><p class="hint">Ask a group member for their 8-character invite code.</p><div class="row tight"><label class="field"><span class="label" for="sg-code">Invite code</span><input id="sg-code" maxlength="8" autocapitalize="characters" placeholder="AB12CD34"></label><button class="btn" data-sg="join">Join group</button></div></section>') + '</div>';
  }
  function paint() { if (app && active()) app.innerHTML = view(); }
  function fail(r, fallback) { state.error = r && r.error ? (r.error.message || fallback) : fallback; notify(state.error, "error"); paint(); }
  function click(e) {
    var b = e.target.closest("[data-sg]"); if (!b || b.disabled) return;
    var act = b.getAttribute("data-sg"), c = cloud();
    if (act === "open") { loadDetail(b.getAttribute("data-id")); return; }
    if (act === "back") { state.selected = null; state.detail = null; state.error = ""; state.message = ""; paint(); return; }
    if (act === "copy") {
      var code = b.getAttribute("data-code"), text = "Join my DxDrill study group with invite code " + code + ". Open DxDrill → Play → Study groups.";
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(function () { state.message = "Invite copied."; paint(); }).catch(function () { state.message = text; paint(); });
      else { state.message = text; paint(); }
      return;
    }
    state.error = ""; state.message = "";
    if (act === "create") {
      var name = (document.getElementById("sg-name") || {}).value || "", desc = (document.getElementById("sg-description") || {}).value || "";
      if (name.trim().length < 3) { state.error = "Give your group a name of at least 3 characters."; notify(state.error, "error"); return paint(); }
      b.disabled = true;
      c.sb.rpc("create_study_group", { p_name: name.trim(), p_description: desc.trim() }).then(function (r) {
        if (r.error) return fail(r, "Could not create the group. Run the latest database update.");
        state.message = "Study group created. Share its invite code with classmates."; notify(state.message);
        state.selected = r.data; loadGroups();
      }).catch(function () { state.error = "Could not reach the server."; notify(state.error, "error"); paint(); });
    } else if (act === "join") {
      var code = ((document.getElementById("sg-code") || {}).value || "").trim().toUpperCase();
      if (!/^[A-Z0-9]{8}$/.test(code)) { state.error = "Enter the 8-character invite code."; notify(state.error, "error"); return paint(); }
      b.disabled = true;
      c.sb.rpc("join_study_group", { p_code: code }).then(function (r) {
        if (r.error) return fail(r, "Could not join that group.");
        state.message = "You have joined the study group."; notify(state.message);
        state.selected = r.data; loadGroups();
      }).catch(function () { state.error = "Could not reach the server."; notify(state.error, "error"); paint(); });
    } else if (act === "goal") {
      var target = Number((document.getElementById("sg-target") || {}).value), topicId = (document.getElementById("sg-topic") || {}).value;
      var questionIds = (DX.questions || []).filter(function (q) { return q && q.topic === topicId && q.id; }).map(function (q) { return String(q.id); });
      if (!topicId || !questionIds.length) { state.error = "Choose a curriculum topic that has MCQs."; notify(state.error, "error"); return paint(); }
      if (questionIds.length > 2000) { state.error = "This topic has too many questions for a group goal."; notify(state.error, "error"); return paint(); }
      if (!Number.isInteger(target) || target < 1 || target > 10000) { state.error = "Set a whole-number target from 1 to 10,000."; notify(state.error, "error"); return paint(); }
      b.disabled = true;
      c.sb.rpc("set_study_group_goal", { p_group_id: state.selected, p_topic_id: topicId, p_question_ids: questionIds, p_target: target }).then(function (r) {
        if (r.error) return fail(r, "Could not save the goal.");
        state.message = "Shared weekly goal saved."; notify(state.message); loadGroups();
      }).catch(function () { state.error = "Could not reach the server."; notify(state.error, "error"); paint(); });
    }
  }
  DX.studyGroups = {
    render: function (el) { app = el; state.error = ""; state.message = ""; paint(); if (cloud() && cloud().user && !state.groups.length && !state.loading) loadGroups(); else if (state.selected) loadDetail(state.selected); },
    onClick: click,
    onInput: function () {},
    leave: function () { app = null; }
  };
})();