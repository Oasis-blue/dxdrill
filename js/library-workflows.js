/* Structured PBL stages and reviewed practice derivatives.
   This module extends the existing library workspace without changing its data model. */
(function () {
  var DX = window.DX;
  if (!DX.library) return;
  var baseLoad = DX.library.load, baseRender = DX.library.render, baseClick = DX.library.onClick, baseReload = DX.library.reload;
  var S = { userId: "", editor: false, loading: false, loaded: false, error: "", items: [], collections: [], parts: [], derivatives: [] };
  function C() { return DX.cloud; }
  function esc(v) { return DX.esc(String(v == null ? "" : v)); }
  function val(id) { var el = document.getElementById(id); return el ? el.value.trim() : ""; }
  function notify(message, bad) { if (DX.toast) DX.toast(message, bad ? "error" : "success"); }
  function repaint() {
    var cloud = C(), root = cloud && cloud.app;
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
  function reset(id) {
    S.userId = id || ""; S.editor = false; S.loading = false; S.loaded = false; S.error = "";
    S.items = []; S.collections = []; S.parts = []; S.derivatives = [];
  }
  function loadExtra(force) {
    var cloud = C();
    if (!cloud || !cloud.user || !cloud.sb) { reset(""); return Promise.resolve(S); }
    if (S.userId !== cloud.user.id) reset(cloud.user.id);
    if (S.loading || (S.loaded && !force)) return Promise.resolve(S);
    S.loading = true; S.error = "";
    return cloud.sb.rpc("is_library_editor").then(function (role) {
      if (role.error) throw role.error;
      S.editor = role.data === true || !!(cloud.profile && cloud.profile.is_admin);
      if (!S.editor) { S.items = []; S.collections = []; S.parts = []; S.derivatives = []; return null; }
      return cloud.sb.from("library_collections").select("id,title,collection_type")
        .then(function (cr) {
          if (cr.error) throw cr.error;
          S.collections = cr.data || [];
          if (!S.collections.length) { S.items = []; S.parts = []; S.derivatives = []; return null; }
          return cloud.sb.from("library_items").select("id,collection_id,prompt,item_format,status")
            .in("collection_id", S.collections.map(function (x) { return x.id; }))
            .order("sort_order", { ascending: true }).then(function (ir) {
              if (ir.error) throw ir.error;
              S.items = ir.data || [];
              var ids = S.items.map(function (x) { return x.id; });
              if (!ids.length) { S.parts = []; S.derivatives = []; return null; }
              return Promise.all([
                cloud.sb.from("library_item_parts").select("id,item_id,sort_order,part_type,heading,body,reveal_order,status").in("item_id", ids).order("sort_order", { ascending: true }),
                cloud.sb.from("library_derivatives").select("id,source_item_id,derivative_format,content,generation_method,provenance_notes,review_status,created_by,reviewed_by,reviewed_at,approved_live_question_id").in("source_item_id", ids).order("created_at", { ascending: false })
              ]).then(function (rows) {
                if (rows[0].error) throw rows[0].error;
                if (rows[1].error) throw rows[1].error;
                S.parts = rows[0].data || [];
                S.derivatives = rows[1].data || [];
              });
            });
        });
    }).then(function () {
      S.loading = false; S.loaded = true; repaint(); return S;
    }).catch(function (e) {
      S.loading = false; S.loaded = true;
      S.error = e && e.message ? e.message : "Structured PBL and derivative content could not be loaded.";
      repaint(); return S;
    });
  }
  function itemCollection(item) {
    return S.collections.filter(function (x) { return x.id === item.collection_id; })[0] || {};
  }
  function partHtml(item) {
    var parts = S.parts.filter(function (x) { return x.item_id === item.id; });
    var rows = parts.map(function (p) {
      return '<div class="rep-item"><div class="row tight"><span class="label">' + esc(p.part_type.replace(/_/g, " ")) + ' · ' + esc(p.status) + '</span>' +
        (p.reveal_order == null ? '' : '<span class="label">Reveal ' + esc(p.reveal_order) + '</span>') + '</div>' +
        (p.heading ? '<b>' + esc(p.heading) + '</b>' : '') + '<p>' + esc(p.body) + '</p><button class="btn small" data-act="libx-part-edit" data-id="' + esc(p.id) + '">Edit section</button> ' + (p.status === 'published' ? '<button class="btn small ghost" data-act="libx-part-state" data-state="unpublish" data-id="' + esc(p.id) + '">Unpublish</button>' : (p.status === 'archived' ? '<button class="btn small primary" data-act="libx-part-state" data-state="restore" data-id="' + esc(p.id) + '">Restore</button>' : '<button class="btn small ghost" data-act="libx-part-state" data-state="archive" data-id="' + esc(p.id) + '">Archive</button>')) + '</div>';
    }).join("");
    return '<section class="library-workflow-block"><h5>Structured case stages and learning content</h5>' +
      (rows || '<p class="muted">No structured parts yet. Add staged reveals, learning objectives, context or instructions without flattening the case into one prompt.</p>') +
      '<div class="library-item-form"><div class="field"><label class="label" for="libx-part-type-' + esc(item.id) + '">Part type</label><select id="libx-part-type-' + esc(item.id) + '">' +
      '<option value="pbl_stage">PBL stage / reveal</option><option value="learning_objective">Learning objective</option><option value="context">Case context</option><option value="prompt">Discussion prompt</option><option value="instruction">Facilitator instruction</option><option value="other">Other</option></select></div>' +
      '<div class="field"><label class="label" for="libx-part-heading-' + esc(item.id) + '">Heading (optional)</label><input id="libx-part-heading-' + esc(item.id) + '" maxlength="180" placeholder="e.g. Stage 1 — Initial presentation"></div>' +
      '<div class="field"><label class="label" for="libx-part-body-' + esc(item.id) + '">Content</label><textarea id="libx-part-body-' + esc(item.id) + '" rows="4" placeholder="Enter this section of the case or learning content"></textarea></div>' +
      '<div class="field"><label class="label" for="libx-part-reveal-' + esc(item.id) + '">Reveal order (optional)</label><input id="libx-part-reveal-' + esc(item.id) + '" type="number" min="1" step="1" placeholder="1"></div>' +
      '<button class="btn small" data-act="libx-part-create" data-id="' + esc(item.id) + '">Save part as draft</button></div></section>';
  }
  function derivativeHtml(item) {
    var rows = S.derivatives.filter(function (x) { return x.source_item_id === item.id; });
    var admin = !!(C().profile && C().profile.is_admin);
    var list = rows.map(function (d) {
      var author = d.created_by === S.userId;
      var content;
      try { content = JSON.stringify(d.content, null, 2); } catch (_) { content = "{}"; }
      var reviewActions = d.review_status === "pending_review" ?
        ((!author || admin) ? '<button class="btn small primary" data-act="libx-derivative-approve" data-id="' + esc(d.id) + '">Approve derivative</button><button class="btn small ghost" data-act="libx-derivative-reject" data-id="' + esc(d.id) + '">Reject</button>' :
          '<p class="hint">Awaiting another editor to review this derivative. Authors cannot approve their own work.</p>') : "";
      var submit = (d.review_status === "draft" || d.review_status === "rejected") ?
        '<button class="btn small" data-act="libx-derivative-submit" data-id="' + esc(d.id) + '">Submit for review</button>' : "";
      return '<div class="rep-item"><div class="row tight"><span class="label">' + esc(d.derivative_format.replace(/_/g, " ")) + ' · ' + esc(d.review_status) + '</span>' +
        (d.approved_live_question_id ? '<span class="label">Linked to live bank</span>' : '') + '</div>' +
        '<details><summary>View structured practice content</summary><pre class="library-json-preview">' + esc(content) + '</pre></details>' +
        (d.generation_method ? '<p class="hint">Method: ' + esc(d.generation_method) + '</p>' : '') +
        (d.provenance_notes ? '<p class="hint">Provenance: ' + esc(d.provenance_notes) + '</p>' : '') +
        (d.reviewed_at ? '<p class="hint">Reviewed ' + esc(new Date(d.reviewed_at).toLocaleString()) + '</p>' : '') +
        submit + reviewActions + '</div>';
    }).join("");
    return '<section class="library-workflow-block"><h5>MCQ / True–False practice derivatives</h5>' +
      '<p class="hint">These are separate practice drafts linked to the original source. Approval does not insert them into the live question bank.</p>' +
      (list || '<p class="muted">No practice derivatives have been created for this source item.</p>') +
      '<div class="library-item-form"><div class="field"><label class="label" for="libx-derivative-format-' + esc(item.id) + '">Derivative format</label><select id="libx-derivative-format-' + esc(item.id) + '">' +
      '<option value="mcq">MCQ</option><option value="true_false">True / False stem</option></select></div>' +
      '<div class="field"><label class="label" for="libx-derivative-content-' + esc(item.id) + '">Structured content (JSON)</label><textarea id="libx-derivative-content-' + esc(item.id) + '" rows="9" spellcheck="false">' +
      '{\n  "question": "Write the MCQ question",\n  "options": ["Option A", "Option B", "Option C", "Option D"],\n  "answer_index": 0,\n  "explanation": "Explain the correct answer"\n}</textarea><p class="hint">MCQ: question, 4 options, answer_index (0–3), explanation. T/F: stem and statements [{ text, answer, explanation }].</p></div>' +
      '<div class="field"><label class="label" for="libx-derivative-method-' + esc(item.id) + '">Generation method</label><input id="libx-derivative-method-' + esc(item.id) + '" maxlength="120" placeholder="e.g. Adapted from source essay"></div>' +
      '<div class="field"><label class="label" for="libx-derivative-notes-' + esc(item.id) + '">Provenance / adaptation notes</label><textarea id="libx-derivative-notes-' + esc(item.id) + '" rows="2"></textarea></div>' +
      '<button class="btn small" data-act="libx-derivative-create" data-id="' + esc(item.id) + '">Save derivative as draft</button></div></section>';
  }
  function derivativeReviewQueueHtml() {
    var admin = !!(C().profile && C().profile.is_admin);
    var active = S.derivatives.filter(function (d) { return d.review_status === "draft" || d.review_status === "pending_review" || d.review_status === "rejected"; });
    var pending = active.filter(function (d) { return d.review_status === "pending_review"; }).length;
    var drafts = active.filter(function (d) { return d.review_status === "draft"; }).length;
    var rejected = active.filter(function (d) { return d.review_status === "rejected"; }).length;
    var rows = active.map(function (d) {
      var item = S.items.filter(function (x) { return x.id === d.source_item_id; })[0] || {};
      var col = itemCollection(item), author = d.created_by === S.userId, content = d.content || {};
      var question = content.question || content.stem || content.statement || item.prompt || "Practice derivative";
      var actions = "";
      if (d.review_status === "draft" || d.review_status === "rejected") {
        actions = '<button class="btn small primary" data-act="libx-derivative-submit" data-id="' + esc(d.id) + '">Send for review</button>';
      } else if (d.review_status === "pending_review") {
        actions = ((!author || admin) ? '<button class="btn small primary" data-act="libx-derivative-approve" data-id="' + esc(d.id) + '">Approve</button><button class="btn small ghost" data-act="libx-derivative-reject" data-id="' + esc(d.id) + '">Reject</button>' : '<p class="hint">Another editor must review this derivative; authors cannot approve their own work.</p>');
      }
      return '<article class="rep-item"><div class="row tight"><b>' + esc(d.derivative_format.replace(/_/g, " ").toUpperCase()) + '</b><span class="label">' + esc(d.review_status.replace(/_/g, " ")) + '</span></div><p class="hint">' + esc(col.title || "Source collection") + '</p><p>' + esc(String(question).slice(0, 260)) + '</p><details><summary>Inspect full practice content</summary><pre class="library-json-preview">' + esc(JSON.stringify(content, null, 2)) + '</pre></details>' + (d.provenance_notes ? '<p class="hint">' + esc(d.provenance_notes) + '</p>' : "") + actions + '</article>';
    }).join("");
    var eligibleApproval = active.filter(function (d) { return d.review_status === "pending_review" && (d.created_by !== S.userId || admin); }).length;
    var submitCount = drafts + rejected;
    return '<details class="section stack library-derivative-review"><summary><b>MCQ / True–False review queue</b><span class="hint"> ' + pending + ' awaiting approval · ' + drafts + ' drafts · ' + rejected + ' rejected</span></summary><div class="library-derivative-review-body"><p class="hint">Review and manage practice derivatives here. Approval makes a derivative available in the learner library; it does not add it to the live question bank.</p><div class="row tight"><span class="label">' + pending + ' awaiting approval</span><span class="label">' + drafts + ' drafts</span><span class="label">' + rejected + ' rejected</span></div><div class="row tight library-derivative-bulk-actions">' +
      '<button class="btn small" data-act="libx-derivative-submit-all"' + (submitCount ? '' : ' disabled') + '>Send all eligible for review (' + submitCount + ')</button>' +
      '<button class="btn small primary" data-act="libx-derivative-approve-all"' + (eligibleApproval ? '' : ' disabled') + '>Approve all eligible (' + eligibleApproval + ')</button></div>' +
      '<p class="hint">Bulk approval excludes your own submissions unless you are an administrator. Individual review controls remain available below.</p>' +
      (rows || '<p class="muted">No MCQ or True/False derivatives need review.</p>') + '</div></details>';
  }
  function workflowHtml() {
    if (!S.editor) return "";
    if (S.loading) return '<section class="section stack"><h3>Structured PBL and practice workflows</h3><p class="muted">Loading stages and derivatives…</p></section>';
    if (S.error) return '<section class="section stack"><h3>Structured PBL and practice workflows</h3><p class="note bad">' + esc(S.error) + '</p><button class="btn small" data-act="libx-refresh">Retry workflow data</button></section>';
    var html = '<section class="section stack library-workflows"><h3>Structured PBL and practice workflows</h3><p class="hint">Build PBL cases in ordered, separately publishable sections. Create MCQ and True/False derivatives for review while preserving the original source item.</p>';
    html += derivativeReviewQueueHtml();
    S.items.forEach(function (item) {
      var col = itemCollection(item);
      html += '<article class="card library-workflow-card"><div class="row tight"><div><p class="eyebrow">' + esc(col.collection_type === "pbl" ? "Class PBL" : "Source item") + '</p><b>' + esc(item.prompt.slice(0, 150)) + (item.prompt.length > 150 ? "…" : "") + '</b></div><span class="label">' + esc(item.status) + '</span></div>' +
        (col.collection_type === "pbl" || item.item_format === "case" ? partHtml(item) : '') +
        derivativeHtml(item) + '</article>';
    });
    return html + '</section>';
  }
  function refresh(force) { return loadExtra(!!force); }
  DX.library.load = function (force) {
    return baseLoad(force).then(function () { return loadExtra(!!force); });
  };
  DX.library.reload = function () {
    return baseReload().then(function () { return loadExtra(true); });
  };
  DX.library.hasDraftWorkflowContent = function (collectionId) {
    var ids = S.items.filter(function (item) {
      var collection = itemCollection(item);
      return collection && collection.id === collectionId;
    }).map(function (item) { return item.id; });
    return S.parts.some(function (part) {
      return ids.indexOf(part.item_id) > -1 && (part.status === "draft" || part.status === "pending_review");
    });
  };
  DX.library.workflowReviewQueueHtml = function () { return S.editor && !S.loading && !S.error ? derivativeReviewQueueHtml() : ""; };
  DX.library.workflowItemHtml = function (item) {
    var col = itemCollection(item);
    var content = (col && (col.collection_type === "pbl" || item.item_format === "case") ? partHtml(item) : "") + derivativeHtml(item);
    return '<details class="library-workflow-item"><summary><b>Case stages and practice derivatives</b><span class="hint"> Edit staged PBL content or manage MCQ / T-F review</span></summary>' + content + '</details>';
  };
  DX.library.render = function () { return baseRender(); };
  function validDerivative(format, obj) {
    if (!obj || typeof obj !== "object" || Array.isArray(obj)) return "Enter a JSON object.";
    if (format === "mcq") {
      if (typeof obj.question !== "string" || !obj.question.trim()) return "MCQ needs a question.";
      if (!Array.isArray(obj.options) || obj.options.length !== 4 || obj.options.some(function (x) { return typeof x !== "string" || !x.trim(); })) return "MCQ needs exactly four non-empty options.";
      if (!Number.isInteger(obj.answer_index) || obj.answer_index < 0 || obj.answer_index > 3) return "MCQ answer_index must be 0, 1, 2 or 3.";
      if (typeof obj.explanation !== "string" || !obj.explanation.trim()) return "Add an explanation for the MCQ answer.";
    } else {
      if (typeof obj.stem !== "string" || !obj.stem.trim()) return "True/False content needs a stem.";
      if (!Array.isArray(obj.statements) || !obj.statements.length) return "Add at least one True/False statement.";
      if (obj.statements.some(function (x) { return !x || typeof x.text !== "string" || !x.text.trim() || typeof x.answer !== "boolean" || typeof x.explanation !== "string" || !x.explanation.trim(); })) return "Each True/False statement needs text, a boolean answer and an explanation.";
    }
    return "";
  }
  function click(e) {
    var b = e.target.closest("[data-act]");
    if (!b) return false;
    var action = b.getAttribute("data-act");
    if (action.indexOf("libx-") !== 0) return baseClick(e);
    if (b.disabled) return true;
    var cloud = C(), id = b.getAttribute("data-id");
    if (!cloud || !cloud.user || !cloud.sb || !S.editor) return true;
    function finish(p, success) {
      b.disabled = true;
      p.then(function (r) { if (r && r.error) throw r.error; notify(success); return refresh(true); })
        .catch(function (err) { notify(err && err.message ? err.message : "The change could not be saved.", true); b.disabled = false; });
    }
    if (action === "libx-derivative-submit-all" || action === "libx-derivative-approve-all") {
      var isSubmitAll = action === "libx-derivative-submit-all";
      var adminBulk = !!(cloud.profile && cloud.profile.is_admin);
      var eligible = S.derivatives.filter(function (d) {
        if (isSubmitAll) return d.review_status === "draft" || d.review_status === "rejected";
        return d.review_status === "pending_review" && (d.created_by !== cloud.user.id || adminBulk);
      });
      if (!eligible.length) { notify(isSubmitAll ? "There are no drafts or rejected derivatives to submit." : "There are no derivatives eligible for bulk approval.", true); return true; }
      var verb = isSubmitAll ? "send " + eligible.length + " derivatives for independent review" : "approve " + eligible.length + " pending derivatives and make them available in the learner library";
      if (!window.confirm("Are you sure you want to " + verb + "? This will not add questions to the live question bank.")) return true;
      b.disabled = true;
      var ids = eligible.map(function (d) { return d.id; });
      var batchSize = 50, changed = 0;
      function updateBatch(offset) {
        if (offset >= ids.length) {
          notify(changed + " of " + ids.length + " derivatives " + (isSubmitAll ? "sent for review." : "approved."));
          return refresh(true);
        }
        var batch = ids.slice(offset, offset + batchSize);
        return cloud.sb.from("library_derivatives")
          .update({ review_status: isSubmitAll ? "pending_review" : "approved" })
          .in("id", batch).select("id")
          .then(function (r) {
            if (r.error) throw r.error;
            changed += (r.data || []).length;
            return updateBatch(offset + batch.length);
          });
      }
      updateBatch(0).catch(function (err) {
        notify(changed + " of " + ids.length + " derivatives were updated before the request failed. " +
          (err && err.message ? err.message : "The remaining batches could not be completed.") +
          " Refreshing the queue so you can safely retry.", true);
        b.disabled = false;
        return refresh(true);
      });
      return true;
    }
    if (action === "libx-refresh") { refresh(true); return true; }
    if (action === "libx-part-edit") {
      var partRow = S.parts.filter(function(x){return x.id===id;})[0]; if(!partRow)return true;
      var heading = window.prompt("Section heading",partRow.heading || ""); if(heading===null)return true;
      var bodyText = window.prompt("Section content",partRow.body); if(bodyText===null)return true;
      var revealText = window.prompt("Reveal order (leave blank for none)",partRow.reveal_order == null ? "" : String(partRow.reveal_order)); if(revealText===null)return true;
      var revealValue = revealText.trim()==="" ? null : Number(revealText);
      if(revealValue!==null && (!Number.isInteger(revealValue)||revealValue<1)){notify("Reveal order must be a positive whole number.",true);return true;}
      finish(cloud.sb.rpc("library_stage_revision",{p_entity_type:"part",p_entity_id:id,p_payload:{heading:heading,body:bodyText,reveal_order:revealValue}}),"PBL section edit saved or submitted for review.");
      return true;
    }
    if (action === "libx-part-state") {
      finish(cloud.sb.rpc("library_set_content_state",{p_entity_type:"part",p_entity_id:id,p_action:b.getAttribute("data-state")}),"PBL section status updated.");
      return true;
    }
    if (action === "libx-part-create") {
      var body = val("libx-part-body-" + id), revealText = val("libx-part-reveal-" + id);
      var reveal = revealText === "" ? null : Number(revealText);
      if (!body) { notify("Enter the content for this case section.", true); return true; }
      if (reveal !== null && (!Number.isInteger(reveal) || reveal < 1)) { notify("Reveal order must be a positive whole number.", true); return true; }
      var count = S.parts.filter(function (x) { return x.item_id === id; }).length;
      finish(cloud.sb.from("library_item_parts").insert({
        item_id: id, sort_order: count + 1, part_type: val("libx-part-type-" + id),
        heading: val("libx-part-heading-" + id) || null, body: body, reveal_order: reveal, status: "draft"
      }), "Structured case section saved as a draft.");
      return true;
    }
    if (action === "libx-part-publish") {
      var part = S.parts.filter(function (x) { return x.id === id; })[0];
      var source = part && S.items.filter(function (x) { return x.id === part.item_id; })[0];
      if (!part || !source || source.status !== "published") { notify("Publish the source item before publishing its case sections.", true); return true; }
      finish(cloud.sb.from("library_item_parts").update({ status: "published" }).eq("id", id), "Case section published.");
      return true;
    }
    if (action === "libx-derivative-create") {
      var format = val("libx-derivative-format-" + id), parsed;
      try { parsed = JSON.parse(val("libx-derivative-content-" + id)); }
      catch (_) { notify("The derivative content is not valid JSON.", true); return true; }
      var problem = validDerivative(format, parsed);
      if (problem) { notify(problem, true); return true; }
      finish(cloud.sb.from("library_derivatives").insert({
        source_item_id: id, derivative_format: format, content: parsed,
        generation_method: val("libx-derivative-method-" + id) || null,
        provenance_notes: val("libx-derivative-notes-" + id) || null, review_status: "draft"
      }), "Practice derivative saved separately as a draft.");
      return true;
    }
    if (action === "libx-derivative-submit") {
      var draft = S.derivatives.filter(function (x) { return x.id === id; })[0];
      if (!draft || (draft.review_status !== "draft" && draft.review_status !== "rejected")) return true;
      finish(cloud.sb.from("library_derivatives").update({ review_status: "pending_review" }).eq("id", id), "Derivative submitted for independent review.");
      return true;
    }
    if (action === "libx-derivative-approve" || action === "libx-derivative-reject") {
      var target = S.derivatives.filter(function (x) { return x.id === id; })[0];
      var admin = !!(cloud.profile && cloud.profile.is_admin);
      if (!target || target.review_status !== "pending_review") return true;
      if (target.created_by === cloud.user.id && !admin) { notify("Authors cannot approve their own derivatives.", true); return true; }
      var next = action === "libx-derivative-approve" ? "approved" : "rejected";
      finish(cloud.sb.from("library_derivatives").update({ review_status: next }).eq("id", id),
        next === "approved" ? "Derivative approved. It remains separate from the live question bank." : "Derivative rejected.");
      return true;
    }
    return true;
  }
  DX.library.onClick = click;
})();
