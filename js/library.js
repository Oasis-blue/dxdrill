/* Structured source library authoring for platform admins and authorised content editors. */
(function () {
  var DX = window.DX, esc = DX.esc;
  var L = {
    loading: false, loaded: false, editor: false, userId: "", collections: [], items: [], answers: [], rubrics: [],
    editors: [], revisions: [], audit: [], userResults: [], userSearch: "", collectionSearch: "", collectionType: "all", collectionStatus: "all", error: "", editorListError: "",
    busy: false
  };
  function cloud() { return DX.cloud; }
  function val(id) { var el = document.getElementById(id); return el ? el.value.trim() : ""; }
  function notify(message, bad) {
    if (DX.toast) DX.toast(message, bad ? "error" : "success");
    else if (cloud()) cloud().msg = message;
  }
  function repaint() {
    var C = cloud(), root = C && C.app;
    if (location.hash !== "#account" || !root || !DX.account) return;
    var openPaths = [], scrollTop = window.pageYOffset || document.documentElement.scrollTop || 0;
    Array.prototype.forEach.call(root.querySelectorAll("details[open]"), function (node) {
      var path = [], current = node;
      while (current && current !== root) {
        var parent = current.parentNode;
        if (!parent) break;
        path.unshift(Array.prototype.indexOf.call(parent.childNodes, current));
        current = parent;
      }
      if (current === root) openPaths.push(path);
    });
    DX.account.render(root);
    openPaths.sort(function (x, y) { return x.length - y.length; }).forEach(function (path) {
      var node = root;
      path.forEach(function (index) { node = node && node.childNodes[index]; });
      if (node && node.tagName === "DETAILS") node.open = true;
    });
    window.scrollTo(0, scrollTop);
  }
  function topicRows() {
    var rows = [];
    (DX.curriculum.subjects || []).forEach(function (s) {
      (s.areas || []).forEach(function (a) {
        (a.topics || []).forEach(function (t) {
          if (t && t.id) rows.push({ id: String(t.id), name: t.name || t.id, subjectId: s.id, subjectName: s.name || s.id, area: a.name || "" });
        });
      });
    });
    return rows;
  }
  function subjectOptions(selected) {
    return '<option value="">No subject selected</option>' + (DX.curriculum.subjects || []).map(function (s) {
      return '<option value="' + esc(s.id) + '"' + (String(selected || "") === String(s.id) ? " selected" : "") + '>' + esc(s.name || s.id) + '</option>';
    }).join("");
  }
  function topicOptions() {
    return '<option value="">Choose a curriculum topic (optional)</option>' + topicRows().map(function (t) {
      return '<option value="' + esc(t.id) + '">' + esc(t.subjectName + " · " + t.name) + '</option>';
    }).join("");
  }
  function load(force) {
    var C = cloud();
    if (!C || !C.user || !C.sb) return Promise.resolve(L);
    if (L.userId !== C.user.id) {
      L.userId = C.user.id; L.loaded = false; L.editor = false;
      L.collections = []; L.items = []; L.answers = []; L.rubrics = []; L.editors = []; L.revisions = []; L.audit = []; L.userResults = [];
      L.userSearch = ""; L.collectionSearch = ""; L.collectionType = "all"; L.collectionStatus = "all"; L.error = ""; L.editorListError = "";
    }
    if (L.loading || (L.loaded && !force)) return Promise.resolve(L);
    L.loading = true; L.error = ""; L.editorListError = "";
    return C.sb.rpc("is_library_editor").then(function (role) {
      if (role.error) throw role.error;
      L.editor = role.data === true || !!(C.profile && C.profile.is_admin);
      if (!L.editor) {
        L.collections = []; L.items = []; L.loaded = true;
        return null;
      }
      var tasks = [
        C.sb.from("library_revisions").select("id,entity_type,entity_id,payload,status,created_by,created_at").eq("status","pending_review").order("created_at",{ascending:true}),
        C.sb.from("library_collections")
          .select("id,source_institution_label,collection_type,title,cohort_label,academic_year,session_label,subject_id,source_attribution,provenance_notes,rights_status,rights_basis,audience_scope,status,created_at")
          .order("created_at", { ascending: false }),
        C.sb.from("library_audit_log").select("id,entity_type,entity_id,action,actor_id,before_data,after_data,note,created_at").order("created_at", { ascending: false }).limit(100)
      ];
      if (C.profile && C.profile.is_admin) tasks.push(C.sb.rpc("admin_list_library_content_editors"));
      return Promise.all(tasks).then(function (results) {
        L.revisions = results[0].error ? [] : (results[0].data || []);
        if (results[1].error) throw results[1].error;
        L.collections = results[1].data || [];
        L.audit = results[2] && !results[2].error ? (results[2].data || []) : [];
        if (C.profile && C.profile.is_admin) {
          if (results[3] && results[3].error) L.editorListError = "Apply supabase/update-36.sql to show the current editor list.";
          else if (results[3]) L.editors = results[3].data || [];
        }
        if (!L.collections.length) { L.items = []; return null; }
        var ids = L.collections.map(function (c) { return c.id; });
        return C.sb.from("library_items")
          .select("id,collection_id,sort_order,item_format,prompt,subject_id,topic_id,status,created_at")
          .in("collection_id", ids)
          .order("sort_order", { ascending: true })
          .then(function (items) {
            if (items.error) throw items.error;
            L.items = items.data || [];
            var itemIds = L.items.map(function (item) { return item.id; });
            if (!itemIds.length) { L.answers = []; L.rubrics = []; return null; }
            return Promise.all([
              C.sb.from("library_answers").select("id,item_id,answer_kind,body,source_attribution,status").in("item_id", itemIds),
              C.sb.from("library_rubric_criteria").select("id,item_id,sort_order,criterion,descriptor,marks,status").in("item_id", itemIds).order("sort_order", { ascending: true })
            ]).then(function (children) {
              if (children[0].error) throw children[0].error;
              if (children[1].error) throw children[1].error;
              L.answers = children[0].data || [];
              L.rubrics = children[1].data || [];
            });
          });
      });
    }).then(function () {
      L.loading = false; L.loaded = true; repaint(); return L;
    }).catch(function (error) {
      L.loading = false; L.loaded = true;
      L.error = error && error.message ? error.message : "The content library could not be loaded.";
      repaint(); return L;
    });
  }
  function editorDirectoryHtml() {
    var C = cloud();
    if (!C.profile || !C.profile.is_admin) return "";
    var active = {};
    L.editors.forEach(function (x) { active[x.user_id] = true; });
    var users = L.userResults.map(function (u) {
      var id = esc(u.user_id), isActive = !!active[u.user_id];
      return '<div class="rep-item"><b>' + esc(u.display_name || "Unnamed learner") + '</b><p class="hint">' +
        esc(u.email || "") + (u.is_admin ? " · Platform admin" : "") + '</p>' +
        (u.is_admin ? '<span class="label">Platform admin already has library access</span>' :
          '<button type="button" class="btn small ' + (isActive ? "ghost" : "primary") + '" data-act="lib-editor-toggle" data-id="' + id + '" data-enabled="' + (!isActive) + '">' +
          (isActive ? "Revoke editor access" : "Make content editor") + '</button>') + '</div>';
    }).join("");
    return '<details class="section stack library-editor-directory" id="library-editors"><summary><b>Content editor access</b><span class="hint"> Appoint and manage trusted editors</span></summary><div class="library-editor-body"><h3>Content editor access</h3>' +
      '<p class="hint">Only platform admins can appoint or revoke editors. Editors can manage source collections but cannot grant editor access or clear sharing rights.</p>' +
      (L.editorListError ? '<p class="note bad">' + esc(L.editorListError) + ' Editor assignment controls are paused until this migration is applied.</p>' :
        '<div class="field"><label class="label" for="lib-user-search">Find a registered learner by name or email</label>' +
        '<input id="lib-user-search" type="search" maxlength="80" value="' + esc(L.userSearch) + '" placeholder="Name or email"></div>' +
        '<button type="button" class="btn small" data-act="lib-user-search">Search members</button>' +
        (L.userResults.length ? '<div class="stack">' + users + '</div>' : '<p class="muted">Search for a member to grant or revoke content-editor access.</p>')) +
      '<h4>Current content editors</h4>' +
      (L.editors.length ? L.editors.map(function (x) {
        return '<div class="rep-item"><b>' + esc(x.display_name || "Unnamed learner") + '</b><p class="hint">' + esc(x.email || "") + '</p></div>';
      }).join("") : '<p class="muted">No additional content editors are appointed. Platform admins always have access.</p>') +
      '</div></details>';
  }
  function collectionItems(collection) {
    return L.items.filter(function (item) { return item.collection_id === collection.id; });
  }
  function visibleCollections() {
    var q = L.collectionSearch.toLowerCase();
    return L.collections.filter(function (c) {
      if (L.collectionType !== "all" && c.collection_type !== L.collectionType) return false;
      if (L.collectionStatus === "unpublished" && c.status !== "draft" && c.status !== "pending_review") return false;
      if (L.collectionStatus === "published" && c.status !== "published") return false;
      if (L.collectionStatus === "archived" && c.status !== "archived") return false;
      if (!q) return true;
      return [c.title,c.cohort_label,c.academic_year,c.session_label,c.source_institution_label,c.source_attribution]
        .filter(Boolean).join(" ").toLowerCase().indexOf(q) > -1;
    });
  }
  function itemHtml(item) {
    var topic = topicRows().filter(function (t) { return t.id === String(item.topic_id || ""); })[0];
    var answers = L.answers.filter(function (x) { return x.item_id === item.id; });
    var rubrics = L.rubrics.filter(function (x) { return x.item_id === item.id; });
    var answerHtml = answers.map(function (x) {
      return '<div class="rep-item"><span class="label">' + esc(x.answer_kind.replace(/_/g, " ")) + ' · ' + esc(x.status) + '</span><p>' + esc(x.body) + '</p>' +
        (x.source_attribution ? '<p class="hint">Source: ' + esc(x.source_attribution) + '</p>' : '') +
        '<button type="button" class="btn small" data-act="lib-edit" data-type="answer" data-id="' + esc(x.id) + '">Edit answer</button></div>';
    }).join("");
    var rubricHtml = rubrics.map(function (x) {
      return '<div class="rep-item"><span class="label">Criterion ' + esc(x.sort_order) + ' · ' + esc(x.status) + (x.marks == null ? '' : ' · ' + esc(x.marks) + ' marks') + '</span><b>' + esc(x.criterion) + '</b>' +
        (x.descriptor ? '<p class="hint">' + esc(x.descriptor) + '</p>' : '') +
        '<button type="button" class="btn small" data-act="lib-edit" data-type="rubric" data-id="' + esc(x.id) + '">Edit criterion</button></div>';
    }).join("");
    return '<details class="rep-item library-source-item" data-library-key="item-' + esc(item.id) + '"><summary class="library-source-summary"><span class="label">' + esc(item.item_format.replace(/_/g, " ")) + ' · ' + esc(item.status) + '</span><span class="hint">' + esc(item.prompt.slice(0, 150)) + (item.prompt.length > 150 ? "…" : "") + '</span></summary><div class="library-source-body">' +
      '<p>' + esc(item.prompt) + '</p><div class="row"><button type="button" class="btn small" data-act="lib-edit" data-type="item" data-id="' + esc(item.id) + '">Edit question</button>' + (item.status === "published" ? '<button type="button" class="btn small ghost" data-act="lib-state" data-type="item" data-state="unpublish" data-id="' + esc(item.id) + '">Unpublish</button>' : '') + (item.status === "archived" ? '<button type="button" class="btn small" data-act="lib-state" data-type="item" data-state="restore" data-id="' + esc(item.id) + '">Restore</button>' : '<button type="button" class="btn small ghost" data-act="lib-state" data-type="item" data-state="archive" data-id="' + esc(item.id) + '">Archive</button>') + '</div><p class="hint">' + esc(topic ? topic.subjectName + " · " + topic.name : item.topic_id || "Topic not mapped") + '</p>' +
      '<details class="library-child-content"><summary><b>Answers, marking rubric and practice tools (' + answers.length + ' answers · ' + rubrics.length + ' criteria)</b></summary>' +
      (answerHtml || '<p class="muted">No answer has been added.</p>') +
      '<div class="library-item-form"><h5>Add a proposed / official answer</h5>' +
      '<div class="field"><label class="label" for="lib-answer-kind-' + esc(item.id) + '">Answer type</label><select id="lib-answer-kind-' + esc(item.id) + '"><option value="proposed_model">Proposed model answer</option><option value="official_key">Official answer key</option><option value="facilitator_notes">Facilitator notes</option></select></div>' +
      '<div class="field"><label class="label" for="lib-answer-body-' + esc(item.id) + '">Answer text</label><textarea id="lib-answer-body-' + esc(item.id) + '" rows="4" placeholder="Write the answer separately from the original question"></textarea></div>' +
      '<div class="field"><label class="label" for="lib-answer-source-' + esc(item.id) + '">Answer source / author attribution (optional)</label><input id="lib-answer-source-' + esc(item.id) + '" maxlength="240"></div>' +
      '<button type="button" class="btn small" data-act="lib-answer-create" data-id="' + esc(item.id) + '">Save answer as draft</button></div>' +
      '<h5>Marking rubric</h5>' + (rubricHtml || '<p class="muted">No rubric criteria have been added.</p>') +
      '<div class="library-item-form"><div class="field"><label class="label" for="lib-rubric-criterion-' + esc(item.id) + '">Criterion</label><input id="lib-rubric-criterion-' + esc(item.id) + '" maxlength="500" placeholder="e.g. Definition and key principles"></div>' +
      '<div class="field"><label class="label" for="lib-rubric-descriptor-' + esc(item.id) + '">Expected points / descriptor</label><textarea id="lib-rubric-descriptor-' + esc(item.id) + '" rows="3"></textarea></div>' +
      '<div class="field"><label class="label" for="lib-rubric-marks-' + esc(item.id) + '">Marks (optional)</label><input id="lib-rubric-marks-' + esc(item.id) + '" type="number" min="0" step="0.5"></div>' +
      '<button type="button" class="btn small" data-act="lib-rubric-create" data-id="' + esc(item.id) + '">Save rubric criterion as draft</button></div>' +
      (DX.library.workflowItemHtml ? DX.library.workflowItemHtml(item) : "") + '</details></div></details>';
  }
  function collectionHtml(c) {
    var items = collectionItems(c);
    var admin = !!(cloud().profile && cloud().profile.is_admin);
    var hasDraftUpdates = items.some(function (x) { return x.status === "draft" || x.status === "pending_review"; }) ||
      L.answers.some(function (x) { return items.some(function (i) { return i.id === x.item_id; }) && (x.status === "draft" || x.status === "pending_review"); }) ||
      L.rubrics.some(function (x) { return items.some(function (i) { return i.id === x.item_id; }) && (x.status === "draft" || x.status === "pending_review"); }) ||
      !!(DX.library.hasDraftWorkflowContent && DX.library.hasDraftWorkflowContent(c.id));
    var canPublish = c.rights_status === "cleared" && c.status !== "archived" && (c.status !== "published" || hasDraftUpdates);
    var rights = admin ? (c.rights_status !== "cleared" ? '<div class="field"><label class="label" for="lib-rights-' + esc(c.id) + '">Rights evidence / permission basis</label><textarea id="lib-rights-' + esc(c.id) + '" rows="2" placeholder="Record the permission, licence or other basis for sharing"></textarea></div><button type="button" class="btn small" data-act="lib-rights-clear" data-id="' + esc(c.id) + '">Clear sharing rights</button>' : '<p class="hint">Sharing rights cleared · ' + esc(c.rights_basis || "Basis recorded") + '</p>') : "";
    return '<details class="card library-collection" data-library-key="collection-' + esc(c.id) + '"><summary class="library-collection-summary"><div><p class="eyebrow">' +
      esc(c.collection_type === "pbl" ? "Class PBL" : "Past Questions · " + c.collection_type.replace(/_/g, " ")) +
      '</p><h3>' + esc(c.title) + '</h3></div><span class="label">' + esc(c.status) + '</span><span class="hint">' + items.length + ' source items</span></summary><div class="library-collection-body">' +
      '<p class="hint">' + esc([c.cohort_label, c.academic_year, c.session_label, c.source_institution_label || c.source_attribution].filter(Boolean).join(" · ") || "Source details not yet recorded") + '</p>' +
      '<p class="hint">Rights: ' + esc(c.rights_status) + ' · ' + items.length + ' source item' + (items.length === 1 ? "" : "s") + '</p>' +
      rights +
      '<div class="row library-admin-actions">' + (c.status === "published" ? '<button type="button" class="btn small ghost" data-act="lib-state" data-type="collection" data-state="unpublish" data-id="' + esc(c.id) + '">Unpublish</button>' : "") + (c.status === "archived" ? '<button type="button" class="btn small" data-act="lib-state" data-type="collection" data-state="restore" data-id="' + esc(c.id) + '">Restore</button>' : '<button type="button" class="btn small ghost" data-act="lib-state" data-type="collection" data-state="archive" data-id="' + esc(c.id) + '">Archive</button>') + '<button type="button" class="btn small" data-act="lib-edit" data-type="collection" data-id="' + esc(c.id) + '">Edit details</button></div>' +
      (canPublish ? (items.length ? '<div class="library-publish-panel"><p class="hint">Publish the collection and learner-safe source content together. Facilitator-only notes stay private; practice derivatives still require independent approval.</p><button type="button" class="btn primary" data-act="lib-collection-publish" data-id="' + esc(c.id) + '">' + (c.status === "published" ? "Publish updates" : "Publish collection") + '</button></div>' : '<p class="note">Add at least one source question before publishing.</p>') : (c.status === "published" ? '<p class="library-published-state">✓ Published · visible in Resources</p>' : c.status === "archived" ? '<p class="hint">Archived · hidden from learners.</p>' : "")) +
      '<details class="library-items" data-library-key="items-' + esc(c.id) + '"><summary><b>Source items (' + items.length + ')</b></summary>' +
      (items.length ? items.map(itemHtml).join("") : '<p class="muted">No source questions or cases have been added yet.</p>') +
      '<details class="library-item-create"><summary><b>Add an original source item</b></summary><div class="library-item-form">' +
      '<div class="field"><label class="label" for="lib-item-format-' + esc(c.id) + '">Question / case format</label><select id="lib-item-format-' + esc(c.id) + '">' +
      '<option value="essay">Essay</option><option value="short_answer">Short answer</option><option value="mcq">MCQ</option><option value="true_false">True / False</option><option value="mixed">Mixed</option><option value="case">Case</option><option value="other">Other</option></select></div>' +
      '<div class="field"><label class="label" for="lib-item-prompt-' + esc(c.id) + '">Original question or case wording</label><textarea id="lib-item-prompt-' + esc(c.id) + '" rows="4" placeholder="Preserve the source wording here"></textarea></div>' +
      '<div class="field"><label class="label" for="lib-item-topic-' + esc(c.id) + '">MDCN curriculum topic</label><select id="lib-item-topic-' + esc(c.id) + '">' + topicOptions() + '</select></div>' +
      '<button type="button" class="btn small primary" data-act="lib-item-create" data-id="' + esc(c.id) + '">Save source item as draft</button>' +
      '</div></details></details></div></details>';
  }
  function revisionQueueHtml() {
    if (!L.revisions.length) return '<details class="section stack"><summary><b>Revision review queue</b><span class="hint">No pending revisions</span></summary><p class="muted">Published-content edits awaiting independent review will appear here.</p></details>';
    return '<details class="section stack" open><summary><b>Revision review queue</b><span class="hint">' + L.revisions.length + ' awaiting review</span></summary>' +
      L.revisions.map(function(r) {
        var fields = Object.keys(r.payload || {}).map(function(k) {
          var v = r.payload[k];
          return '<p><b>' + esc(k.replace(/_/g, ' ')) + '</b>: ' + esc(typeof v === 'string' ? v : JSON.stringify(v)) + '</p>';
        }).join('');
        return '<div class="rep-item"><span class="label">' + esc(r.entity_type) + ' · ' + esc(String(r.entity_id).slice(0,8)) + '</span><p class="hint">Submitted ' + esc(new Date(r.created_at).toLocaleString()) + '</p>' + fields +
          '<button type="button" class="btn small primary" data-act="lib-revision-review" data-decision="approve" data-id="' + esc(r.id) + '">Approve</button> ' +
          '<button type="button" class="btn small ghost" data-act="lib-revision-review" data-decision="reject" data-id="' + esc(r.id) + '">Reject</button></div>';
      }).join('') + '</details>';
  }
  function auditHistoryHtml() {
    var rows = L.audit.map(function (entry) {
      var details = [];
      if (entry.before_data) details.push('<p><b>Before</b>: <code>' + esc(JSON.stringify(entry.before_data)) + '</code></p>');
      if (entry.after_data) details.push('<p><b>After</b>: <code>' + esc(JSON.stringify(entry.after_data)) + '</code></p>');
      if (entry.note) details.push('<p><b>Note</b>: ' + esc(entry.note) + '</p>');
      return '<div class="rep-item"><b>' + esc(String(entry.action || '').replace(/_/g, ' ')) + '</b><p class="hint">' +
        esc(entry.entity_type) + ' · ' + esc(String(entry.entity_id || '').slice(0, 8)) + ' · ' +
        esc(new Date(entry.created_at).toLocaleString()) + '</p>' + details.join('') + '</div>';
    }).join('');
    return '<details class="section stack"><summary><b>Content audit history</b><span class="hint">Latest ' + L.audit.length + ' recorded changes</span></summary>' +
      (rows || '<p class="muted">No audit events recorded yet.</p>') + '</details>';
  }
  function render() {
    if (!L.editor) return "";
    var C = cloud(), admin = !!(C.profile && C.profile.is_admin);
    if (L.loading && !L.loaded) return '<section class="section stack"><h2>Structured learning library</h2>'+DX.loadingHtml("Loading the learning library", "Checking collections, permissions and review queues…", 4)+'</section>';
    if (L.error) return '<section class="section stack"><h2>Structured learning library</h2><p class="note bad">' + esc(L.error) + '</p><button type="button" class="btn small" data-act="lib-refresh">Retry</button></section>';
    var form = '<details class="section stack library-create library-create-collapsed"><summary><b>Create a source collection</b><span class="hint"> Add past questions, an assessment or a class PBL</span></summary><div class="library-create-body"><h3>Create a source collection</h3><p class="hint">Past Questions includes MB examinations, incourses and other formal assessments. Class PBLs remain a separate collection type. Only create MB collections for cohorts that have actually sat the examination; the currently confirmed FUHSO MB source is U20 Pioneer Set.</p>' +
      '<div class="field"><label class="label" for="lib-type">Collection type</label><select id="lib-type"><option value="mb">MB examination</option><option value="incourse">Incourse</option><option value="other_assessment">Other formal assessment</option><option value="pbl">Class PBL</option></select></div>' +
      '<div class="field"><label class="label" for="lib-title">Collection title</label><input id="lib-title" maxlength="240" placeholder="e.g. U20 Pioneer Set · MB Part I"></div>' +
      '<div class="teamrow"><div class="field"><label class="label" for="lib-cohort">Cohort / set</label><input id="lib-cohort" maxlength="80" placeholder="e.g. U20 Pioneer Set"></div>' +
      '<div class="field"><label class="label" for="lib-year">Academic year</label><input id="lib-year" maxlength="30" placeholder="e.g. 2025/2026"></div></div>' +
      '<div class="field"><label class="label" for="lib-session">Session / sitting</label><input id="lib-session" maxlength="80" placeholder="e.g. First MB examination"></div>' +
      '<div class="field"><label class="label" for="lib-sitting-date">Sitting date (optional)</label><input id="lib-sitting-date" type="date"></div>' +
      '<div class="field"><label class="label" for="lib-subject">Primary subject (optional)</label><select id="lib-subject">' + subjectOptions("") + '</select></div>' +
      '<div class="field"><label class="label" for="lib-origin">Institution / source attribution</label><input id="lib-origin" maxlength="240" placeholder="e.g. FUHSO · College of Medicine"></div>' +
      '<div class="field"><label class="label" for="lib-provenance">Source and provenance notes</label><textarea id="lib-provenance" rows="2" placeholder="Where the questions came from, source details and context"></textarea></div>' +
      '<button type="button" class="btn primary" data-act="lib-collection-create">Create draft collection</button></div></details>';
    return '<section class="section stack library-admin" id="structured-library"><header><p class="eyebrow">Content management</p><h2>Structured learning library</h2><p class="hint">Original assessment and PBL content is stored as structured text, with secure image attachments available where a source question requires them. Source items remain separate from practice-bank derivatives.</p></header>' +
      (L.error ? '<p class="note bad">' + esc(L.error) + '</p>' : "") + form +
      (DX.library && DX.library.workflowReviewQueueHtml ? DX.library.workflowReviewQueueHtml() : "") + revisionQueueHtml() + auditHistoryHtml() +
      '<details class="section stack library-collection-list"' + (L.collectionSearch || L.collectionType !== "all" || L.collectionStatus !== "all" ? ' open' : '') + '><summary><b>Source collections</b><span class="hint">' + L.collections.length + ' total</span></summary><div class="library-collection-list-body">' +
      '<div class="library-collection-filters"><div class="field"><label class="label" for="lib-collection-search">Find a collection</label><input id="lib-collection-search" type="search" value="' + esc(L.collectionSearch) + '" placeholder="Search title, cohort, year or institution"></div>' +
      '<div class="field"><label class="label" for="lib-collection-type">Resource type</label><select id="lib-collection-type"><option value="all"' + (L.collectionType === "all" ? " selected" : "") + '>All types</option><option value="mb"' + (L.collectionType === "mb" ? " selected" : "") + '>MB examinations</option><option value="incourse"' + (L.collectionType === "incourse" ? " selected" : "") + '>Incourses</option><option value="other_assessment"' + (L.collectionType === "other_assessment" ? " selected" : "") + '>Other assessments</option><option value="pbl"' + (L.collectionType === "pbl" ? " selected" : "") + '>Class PBLs</option></select></div>' +
      '<div class="field"><label class="label" for="lib-collection-status">Publication status</label><select id="lib-collection-status"><option value="all"' + (L.collectionStatus === "all" ? " selected" : "") + '>All statuses</option><option value="unpublished"' + (L.collectionStatus === "unpublished" ? " selected" : "") + '>Unpublished (draft / pending review)</option><option value="published"' + (L.collectionStatus === "published" ? " selected" : "") + '>Published</option><option value="archived"' + (L.collectionStatus === "archived" ? " selected" : "") + '>Archived</option></select></div></div>' +
      '<p class="hint">' + visibleCollections().length + ' of ' + L.collections.length + ' collections shown</p>' +
      (L.collections.length ? (visibleCollections().length ? visibleCollections().map(collectionHtml).join("") : '<p class="muted">No collections match this search. Try another term or choose All types.</p>') : '<p class="muted">No collections yet. Create the first draft above.</p>') + '</div></details>' +
      (admin ? editorDirectoryHtml() : "") + '</section>';
  }
  function reload() { return load(true); }
  function onClick(e) {
    var b = e.target.closest("[data-act]");
    if (!b || b.getAttribute("data-act").indexOf("lib-") !== 0) return false;
    if (b.disabled) return true;
    var C = cloud(), action = b.getAttribute("data-act"), id = b.getAttribute("data-id");
    if (!C || !C.sb || !C.user || !L.editor) return true;
    if (action === "lib-refresh") { reload(); return true; }
    if (action === "lib-edit") {
      var type = b.getAttribute("data-type"), row, payload = {};
      if (type === "collection") {
        row = L.collections.filter(function(x){return x.id===id;})[0]; if(!row)return true;
        var title = window.prompt("Collection title", row.title); if(title===null)return true;
        var cohort = window.prompt("Cohort / set", row.cohort_label || ""); if(cohort===null)return true;
        var session = window.prompt("Session label", row.session_label || ""); if(session===null)return true;
        var year = window.prompt("Academic year", row.academic_year || ""); if(year===null)return true;
        payload = {title:title,cohort_label:cohort,session_label:session,academic_year:year};
      } else if (type === "item") {
        row = L.items.filter(function(x){return x.id===id;})[0]; if(!row)return true;
        var promptText = window.prompt("Original question / case wording",row.prompt); if(promptText===null)return true;
        payload = {prompt:promptText};
      } else if (type === "answer") {
        row = L.answers.filter(function(x){return x.id===id;})[0]; if(!row)return true;
        var answerText = window.prompt("Answer text",row.body); if(answerText===null)return true;
        payload = {body:answerText};
      } else if (type === "rubric") {
        row = L.rubrics.filter(function(x){return x.id===id;})[0]; if(!row)return true;
        var criterionText = window.prompt("Rubric criterion",row.criterion); if(criterionText===null)return true;
        var descriptorText = window.prompt("Rubric descriptor",row.descriptor || ""); if(descriptorText===null)return true;
        payload = {criterion:criterionText,descriptor:descriptorText};
      }
      if (!payload || !Object.keys(payload).length) return true;
      b.disabled=true;
      C.sb.rpc("library_stage_revision",{p_entity_type:type,p_entity_id:id,p_payload:payload})
        .then(function(r){if(r.error)throw r.error;notify(r.data && r.data.mode==="revision" ? "Published edit submitted for independent review." : "Draft updated.");return reload();})
        .catch(function(error){notify(error.message || "Could not save this edit.",true);b.disabled=false;});
      return true;
    }
    if (action === "lib-state") {
      b.disabled = true;
      C.sb.rpc("library_set_content_state", { p_entity_type: b.getAttribute("data-type"), p_entity_id: id, p_action: b.getAttribute("data-state") })
        .then(function(r) { if (r.error) throw r.error; notify("Content status updated."); return reload(); })
        .catch(function(error) { notify(error.message || "Could not update content status.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-revision-review") {
      b.disabled = true;
      C.sb.rpc("library_review_revision", { p_revision_id: id, p_decision: b.getAttribute("data-decision"), p_note: null })
        .then(function(r) { if (r.error) throw r.error; notify("Revision decision saved."); return reload(); })
        .catch(function(error) { notify(error.message || "Could not review this revision.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-user-search") {
      if (!C.profile || !C.profile.is_admin) return true;
      L.userSearch = val("lib-user-search");
      if (!L.userSearch) { L.userResults = []; repaint(); return true; }
      b.disabled = true;
      C.sb.rpc("admin_members", { p_search: L.userSearch, p_class: null, p_limit: 50 }).then(function (r) {
        b.disabled = false;
        if (r.error) { L.error = "Could not search members for editor access."; }
        else { L.error = ""; L.userResults = r.data || []; }
        repaint();
      }).catch(function () { b.disabled = false; L.error = "Could not reach the member directory."; repaint(); });
      return true;
    }
    if (action === "lib-editor-toggle") {
      if (!C.profile || !C.profile.is_admin) return true;
      b.disabled = true;
      C.sb.rpc("admin_set_library_content_editor", { p_user_id: id, p_enabled: b.getAttribute("data-enabled") === "true" })
        .then(function (r) { if (r.error) throw r.error; notify("Content-editor access updated."); return reload(); })
        .catch(function (error) { notify(error.message || "Could not update editor access.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-collection-create") {
      var title = val("lib-title"), type = val("lib-type");
      if (title.length < 2) { notify("Enter a collection title of at least 2 characters.", true); return true; }
      b.disabled = true;
      C.sb.from("library_collections").insert({
        collection_type: type, title: title, cohort_label: val("lib-cohort") || null,
        academic_year: val("lib-year") || null, session_label: val("lib-session") || null,
        sitting_date: val("lib-sitting-date") || null, subject_id: val("lib-subject") || null,
        source_attribution: val("lib-origin") || null,
        provenance_notes: val("lib-provenance") || null, rights_status: "pending",
        audience_scope: "all_authenticated", status: "draft"
      }).select("id").single().then(function (r) {
        if (r.error) throw r.error;
        notify("Draft collection created. Add its original source items next.");
        return reload();
      }).catch(function (error) { notify(error.message || "Could not create the collection.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-rights-clear") {
      if (!C.profile || !C.profile.is_admin) return true;
      var basis = val("lib-rights-" + id);
      if (basis.length < 5) { notify("Record a clear permission or rights basis before clearing.", true); return true; }
      b.disabled = true;
      C.sb.from("library_collections").update({ rights_status: "cleared", rights_basis: basis, audience_scope: "all_authenticated" }).eq("id", id)
        .then(function (r) { if (r.error) throw r.error; notify("Sharing rights recorded. The collection is still a draft until you publish it."); return reload(); })
        .catch(function (error) { notify(error.message || "Could not save rights evidence.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-collection-publish") {
      b.disabled = true;
      C.sb.rpc("library_publish_collection", { p_collection_id: id })
        .then(function (r) { if (r.error) throw r.error; var result = r.data || {}; notify("Published together: " + (result.source_items_published || 0) + " questions, " + (result.answers_published || 0) + " answers, " + (result.rubric_criteria_published || 0) + " rubric criteria and " + (result.case_parts_published || 0) + " case sections."); return reload(); })
        .catch(function (error) { notify(error.message || "Could not publish the collection. Check rights clearance and source items.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-item-create") {
      var prompt = val("lib-item-prompt-" + id), topicId = val("lib-item-topic-" + id);
      if (!prompt) { notify("Enter the original question or case wording.", true); return true; }
      var topic = topicRows().filter(function (t) { return t.id === topicId; })[0];
      var count = collectionItems({ id: id }).length;
      b.disabled = true;
      C.sb.from("library_items").insert({
        collection_id: id, sort_order: count + 1, item_format: val("lib-item-format-" + id),
        prompt: prompt, topic_id: topicId || null, subject_id: topic ? topic.subjectId : null,
        status: "draft"
      }).then(function (r) {
        if (r.error) throw r.error;
        notify("Original source item saved as a draft.");
        return reload();
      }).catch(function (error) { notify(error.message || "Could not save the source item.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-answer-create") {
      var answerBody = val("lib-answer-body-" + id);
      if (!answerBody) { notify("Enter the proposed or official answer text.", true); return true; }
      b.disabled = true;
      C.sb.from("library_answers").insert({
        item_id: id, answer_kind: val("lib-answer-kind-" + id), body: answerBody,
        source_attribution: val("lib-answer-source-" + id) || null, status: "draft"
      }).then(function (r) {
        if (r.error) throw r.error;
        notify("Answer saved separately as a draft.");
        return reload();
      }).catch(function (error) { notify(error.message || "Could not save the answer.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-rubric-create") {
      var criterion = val("lib-rubric-criterion-" + id), descriptor = val("lib-rubric-descriptor-" + id);
      var marksText = val("lib-rubric-marks-" + id), marks = marksText === "" ? null : Number(marksText);
      if (!criterion) { notify("Enter a marking criterion.", true); return true; }
      if (marks !== null && (!isFinite(marks) || marks < 0)) { notify("Marks must be a non-negative number.", true); return true; }
      var order = L.rubrics.filter(function (x) { return x.item_id === id; }).length + 1;
      b.disabled = true;
      C.sb.from("library_rubric_criteria").insert({
        item_id: id, sort_order: order, criterion: criterion, descriptor: descriptor || null,
        marks: marks, status: "draft"
      }).then(function (r) {
        if (r.error) throw r.error;
        notify("Rubric criterion saved as a draft.");
        return reload();
      }).catch(function (error) { notify(error.message || "Could not save the rubric criterion.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-answer-publish" || action === "lib-rubric-publish") {
      b.disabled = true;
      var table = action === "lib-answer-publish" ? "library_answers" : "library_rubric_criteria";
      C.sb.from(table).update({ status: "published" }).eq("id", id)
        .then(function (r) { if (r.error) throw r.error; notify("Learning support content published."); return reload(); })
        .catch(function (error) { notify(error.message || "Could not publish this content. Publish the source item first.", true); b.disabled = false; });
      return true;
    }
    if (action === "lib-item-publish") {
      b.disabled = true;
      C.sb.from("library_items").update({ status: "published" }).eq("id", id)
        .then(function (r) { if (r.error) throw r.error; notify("Source item published."); return reload(); })
        .catch(function (error) { notify(error.message || "Could not publish the source item. Publish its collection first.", true); b.disabled = false; });
      return true;
    }
    return true;
  }
  document.addEventListener("input", function (e) {
    if (!e.target || e.target.id !== "lib-collection-search") return;
    L.collectionSearch = e.target.value;
    var pos = e.target.selectionStart;
    repaint();
    var input = document.getElementById("lib-collection-search");
    if (input) { input.focus(); try { input.setSelectionRange(pos, pos); } catch (_) {} }
  });
  document.addEventListener("change", function (e) {
    if (!e.target || e.target.id !== "lib-collection-type") return;
    L.collectionType = e.target.value || "all";
    repaint();
  });
  document.addEventListener("change", function (e) {
    if (!e.target || e.target.id !== "lib-collection-status") return;
    L.collectionStatus = e.target.value || "all";
    repaint();
  });
  DX.library = { load: load, render: render, onClick: onClick, reload: reload };
})();
