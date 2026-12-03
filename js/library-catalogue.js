/* Learner-facing shared source library catalogue.
   Reads are restricted by the library RLS policies; this page never requests drafts. */
(function () {
  var DX = window.DX;
  var S = { userId: "", loading: false, loadingStage: "collections", loaded: false, error: "", collections: [], items: [], parts: [], answers: [], rubrics: [], derivatives: [], filters: { q: "", type: "all", origin: "all", year: "all", session: "all", subject: "all" }, revealed: {}, quiz: {}, activeCollection: "", activeItem: "", collectionListScrollTop: 0 };
  var app = null;
  function C() { return DX.cloud; }
  function esc(v) { return DX.esc(String(v == null ? "" : v)); }
  function reset(id) {
    S.userId = id || ""; S.loading = false; S.loaded = false; S.error = "";
    S.collections = []; S.items = []; S.parts = []; S.answers = []; S.rubrics = []; S.derivatives = []; S.revealed = {}; S.quiz = {}; S.activeCollection = ""; S.activeItem = ""; S.collectionListScrollTop = 0;
  }
  function load(force) {
    var c = C();
    if (!c || !c.user || !c.sb) { reset(""); return Promise.resolve(S); }
    if (S.userId !== c.user.id) reset(c.user.id);
    if (S.loading || (S.loaded && !force)) return Promise.resolve(S);
    S.loading = true; S.loadingStage = "collections"; S.error = ""; render();
    return c.sb.from("library_collections")
      .select("id,source_institution_label,collection_type,title,cohort_label,academic_year,session_label,sitting_date,subject_id,source_attribution,status")
      .eq("status", "published").order("created_at", { ascending: false })
      .then(function (cr) {
        if (cr.error) throw cr.error;
        S.collections = cr.data || [];
        S.loadingStage = "questions"; render();
        var collectionIds = S.collections.map(function (x) { return x.id; });
        if (!collectionIds.length) { S.items = []; return null; }
        return c.sb.from("library_items")
          .select("id,collection_id,sort_order,item_format,prompt,subject_id,topic_id,status")
          .in("collection_id", collectionIds).eq("status", "published").order("sort_order", { ascending: true })
          .then(function (ir) {
            if (ir.error) throw ir.error;
            S.items = ir.data || [];
            S.loadingStage = "details"; render();
            var ids = S.items.map(function (x) { return x.id; });
            if (!ids.length) { S.parts = []; S.answers = []; S.rubrics = []; S.derivatives = []; return null; }
            return Promise.all([
              c.sb.from("library_item_parts").select("id,item_id,sort_order,part_type,heading,body,reveal_order,status").in("item_id", ids).eq("status", "published").order("sort_order", { ascending: true }),
              c.sb.from("library_answers").select("id,item_id,answer_kind,body,source_attribution,status").in("item_id", ids).in("answer_kind", ["proposed_model","official_key"]).eq("status", "published"),
              c.sb.from("library_rubric_criteria").select("id,item_id,sort_order,criterion,descriptor,marks,status").in("item_id", ids).eq("status", "published").order("sort_order", { ascending: true }),
              c.sb.from("library_derivatives").select("id,source_item_id,derivative_format,content,generation_method,provenance_notes,review_status,reviewed_at").in("source_item_id", ids).eq("review_status", "approved").order("created_at", { ascending: false })
            ]).then(function (rows) {
              rows.forEach(function (r) { if (r.error) throw r.error; });
              S.parts = rows[0].data || []; S.answers = rows[1].data || [];
              S.rubrics = rows[2].data || []; S.derivatives = rows[3].data || [];
            });
          });
      }).then(function () {
        S.loading = false; S.loadingStage = "complete"; S.loaded = true; render(); return S;
      }).catch(function (e) {
        S.loading = false; S.loadingStage = "error"; S.loaded = true;
        S.error = e && e.message ? e.message : "The shared library could not be loaded.";
        render(); return S;
      });
  }
  function topicLabel(item) {
    var found = null;
    (DX.curriculum.subjects || []).some(function (s) {
      return (s.areas || []).some(function (a) {
        return (a.topics || []).some(function (t) {
          if (String(t.id) === String(item.topic_id || "")) {
            found = (s.name || s.id) + " · " + (t.name || t.id); return true;
          }
          return false;
        });
      });
    });
    return found || item.topic_id || item.subject_id || "";
  }
  function collectionFor(item) {
    return S.collections.filter(function (x) { return x.id === item.collection_id; })[0] || {};
  }
  function labelType(type) {
    return type === "pbl" ? "Class PBL" : type === "mb" ? "MB examination" : type === "incourse" ? "Incourse" : "Other formal assessment";
  }
  function filteredCollections() {
    var f = S.filters, q = f.q.toLowerCase();
    return S.collections.filter(function (c) {
      if (f.type === "past_questions" && c.collection_type === "pbl") return false;
      if (f.type !== "all" && f.type !== "past_questions" && c.collection_type !== f.type) return false;
      if (f.origin !== "all" && (c.source_institution_label || c.source_attribution || "Unspecified") !== f.origin) return false;
      if (f.year !== "all" && (c.academic_year || "Unspecified") !== f.year) return false;
      if (f.session !== "all" && (c.session_label || "Unspecified") !== f.session) return false;
      var items = S.items.filter(function (x) { return x.collection_id === c.id; });
      if (f.subject !== "all" && !items.some(function (x) { return String(x.subject_id || "") === f.subject || String(x.topic_id || "") === f.subject; }) && String(c.subject_id || "") !== f.subject) return false;
      if (q) {
        var hay = [c.title,c.cohort_label,c.academic_year,c.session_label,c.source_institution_label,c.source_attribution]
          .concat(items.map(function (x) { return x.prompt + " " + topicLabel(x) + " " + x.item_format; })).join(" ").toLowerCase();
        if (hay.indexOf(q) < 0) return false;
      }
      return true;
    });
  }
  function options(values, selected, allLabel) {
    return '<option value="all">' + esc(allLabel) + '</option>' + values.map(function (v) {
      return '<option value="' + esc(v.value) + '"' + (selected === v.value ? " selected" : "") + '>' + esc(v.label) + '</option>';
    }).join("");
  }
  function filterValues(key) {
    var map = {};
    S.collections.forEach(function (c) {
      var v = key === "origin" ? (c.source_institution_label || c.source_attribution || "Unspecified") : key === "year" ? (c.academic_year || "Unspecified") : (c.session_label || "Unspecified");
      map[v] = true;
    });
    return Object.keys(map).sort().map(function (v) { return { value: v, label: v }; });
  }
  function subjectValues() {
    var map = {};
    (DX.curriculum.subjects || []).forEach(function (s) { map[String(s.id)] = s.name || s.id; });
    S.collections.forEach(function (c) { if (c.subject_id && !map[String(c.subject_id)]) map[String(c.subject_id)] = String(c.subject_id); });
    S.items.forEach(function (i) {
      if (i.subject_id && !map[String(i.subject_id)]) map[String(i.subject_id)] = String(i.subject_id);
      if (i.topic_id) map[String(i.topic_id)] = topicLabel(i);
    });
    return Object.keys(map).sort().map(function (v) { return { value: v, label: map[v] }; });
  }
  function richText(value) {
    /* Render the small, safe Markdown subset used by source questions and model answers.
       Escape all source text before adding only the HTML elements generated below. */
    function inline(text) {
      var s = esc(text);
      s = s.replace(/`([^`]+)`/g, "<code>$1</code>");
      s = s.replace(/\*\*([^*\n]+)\*\*/g, "<strong>$1</strong>");
      s = s.replace(/__([^_\n]+)__/g, "<strong>$1</strong>");
      s = s.replace(/(^|[^*])\*([^*\n]+)\*(?!\*)/g, "$1<em>$2</em>");
      s = s.replace(/(^|[^_])_([^_\n]+)_(?!_)/g, "$1<em>$2</em>");
      return s;
    }
    var lines = String(value == null ? "" : value).replace(/\r/g, "").split("\n");
    var out = "", paragraph = [], list = [], ordered = false;
    function fp() { if (paragraph.length) { out += "<p>" + paragraph.map(inline).join("<br>") + "</p>"; paragraph = []; } }
    function fl() { if (list.length) { out += (ordered ? "<ol>" : "<ul>") + list.map(function (x) { return "<li>" + inline(x) + "</li>"; }).join("") + (ordered ? "</ol>" : "</ul>"); list = []; } }
    function cells(line) { return line.trim().replace(/^\|/,"").replace(/\|$/,"").split("|").map(function (x){return x.trim();}); }
    function isRule(line) { return /^\s*\|?\s*:?-{3,}:?\s*(?:\|\s*:?-{3,}:?\s*)+\|?\s*$/.test(line); }
    for (var i = 0; i < lines.length; i++) {
      var raw = lines[i], t = raw.trim(), m;
      if (!t) { fp(); fl(); continue; }
      if (i + 1 < lines.length && /^\s*\|/.test(raw) && isRule(lines[i+1])) {
        fp(); fl();
        var heads = cells(raw), j = i + 2, rows = [];
        while (j < lines.length && /^\s*\|/.test(lines[j]) && lines[j].trim()) { rows.push(cells(lines[j])); j++; }
        out += "<div class=\"catalogue-table-wrap\"><table class=\"catalogue-answer-table\"><thead><tr>" +
          heads.map(function (h) { return "<th>" + inline(h) + "</th>"; }).join("") +
          "</tr></thead><tbody>" + rows.map(function (r) { return "<tr>" + heads.map(function (_, k) { return "<td>" + inline(r[k] || "") + "</td>"; }).join(""); }).join("") +
          "</tbody></table></div>";
        i = j - 1; continue;
      }
      m = t.match(/^(#{1,4})\s+(.+)$/);
      if (m) { fp(); fl(); out += "<h" + (m[1].length + 2) + " class=\"library-text-subhead\">" + inline(m[2]) + "</h" + (m[1].length + 2) + ">"; continue; }
      m = t.match(/^(?:([0-9]+)[.)]|[-*•])\s+(.*)$/);
      if (m) { fp(); var isOrdered = !!m[1]; if (list.length && ordered !== isOrdered) fl(); ordered = isOrdered; list.push(m[2]); continue; }
      if (/^>\s?/.test(t)) { fp(); fl(); out += "<blockquote>" + inline(t.replace(/^>\s?/, "")) + "</blockquote>"; continue; }
      fl();
      if (/^(?:question|answer|part|section)\s+[A-Z0-9]/i.test(t) || /^\([a-z0-9]+\)/i.test(t)) {
        fp(); out += '<h4 class="library-text-subhead">' + inline(t) + "</h4>"; continue;
      }
      paragraph.push(t);
    }
    fp(); fl();
    return out || "<p></p>";
  }
  function quizKey(id,index){return id+":"+index;}
  function normalizeDerivative(d){
    var x=d.content||{};
    if(d.derivative_format==="mcq"){
      var opts=Array.isArray(x.options)?x.options:[],raw=x.answer_index!=null?x.answer_index:(x.correct_answer!=null?x.correct_answer:x.answer);
      var ans=Number.isInteger(Number(raw))?Number(raw):opts.findIndex(function(o,i){return String(o).trim().toLowerCase()===String(raw).trim().toLowerCase()||String.fromCharCode(65+i)===String(raw).trim().toUpperCase();});
      return {format:"mcq",stem:x.question||x.stem||"",options:opts,answer:ans,explanation:x.explanation||""};
    }
    var sts=Array.isArray(x.statements)?x.statements:[];
    if(!sts.length&&(x.correct_answer!=null||x.answer!=null)){var a=x.correct_answer!=null?x.correct_answer:x.answer,truth=typeof a==="boolean"?a:/^(true|t|yes|1)$/i.test(String(a).trim());sts=[{text:x.statement||x.stem||x.question||"",answer:truth,explanation:x.explanation||""}];}
    /* Older imports used `statement` and string answers (`"true"`/`"false"`),
       while the learner renderer expects `text` and Boolean answers. Normalize
       both shapes here so legacy reviewed sets remain readable and score correctly. */
    sts=sts.map(function(stm){var raw=stm&&stm.answer;return {
      text:stm&&(stm.text||stm.statement||stm.stem)||"",
      answer:typeof raw==="boolean"?raw:/^(true|t|yes|1)$/i.test(String(raw==null?"":raw).trim()),
      explanation:stm&&stm.explanation||""
    };});
    return {format:"true_false",stem:x.stem||x.question||"",statements:sts};
  }
  function answersHtml(item) {
    var rows = S.answers.filter(function (x) { return x.item_id === item.id; });
    var rubrics = S.rubrics.filter(function (x) { return x.item_id === item.id; });
    var out = "";
    if (rows.length) out += '<details class="catalogue-answer"><summary>View answers and facilitator notes (' + rows.length + ')</summary>' +
      rows.map(function (a) {
        var title = a.answer_kind === "official_key" ? "Official answer key" : a.answer_kind === "facilitator_notes" ? "Facilitator notes" : "Proposed model answer";
        return '<article class="catalogue-answer-block"><span class="label">' + esc(title) + '</span>' + richText(a.body) +
          (a.source_attribution ? '<p class="hint">Source: ' + esc(a.source_attribution) + '</p>' : '') + '</article>';
      }).join("") + '</details>';
    if (rubrics.length) out += '<details class="catalogue-answer"><summary>Marking rubric (' + rubrics.length + ' criteria)</summary><ol class="catalogue-rubric">' +
      rubrics.map(function (r) { return '<li><b>' + esc(r.criterion) + '</b>' + (r.marks == null ? '' : ' <span class="hint">(' + esc(r.marks) + ' marks)</span>') + (r.descriptor ? '<p>' + esc(r.descriptor) + '</p>' : '') + '</li>'; }).join("") + '</ol></details>';
    return out;
  }
  function derivativeHtml(d) {
    var x=normalizeDerivative(d),html='<article class="catalogue-answer-block interactive-derivative" data-derivative-id="'+esc(d.id)+'"><span class="label">Reviewed '+(x.format==="mcq"?"MCQ":"True / False")+'</span>';
    if(x.format==="mcq"){
      var key=quizKey(d.id,0),st=S.quiz[key]||{},valid=x.options.length>1&&x.answer>=0&&x.answer<x.options.length;
      html+='<p class="derivative-stem"><b>'+esc(x.stem)+'</b></p><div class="derivative-options">'+x.options.map(function(o,i){
        return '<button type="button" class="derivative-option'+(st.selected===i?' is-selected':'')+(st.submitted&&i===x.answer?' is-correct':'')+'" data-catalogue-act="quiz-select" data-id="'+esc(d.id)+'" data-index="0" data-choice="'+i+'"'+(st.submitted?' disabled':'')+'><span>'+String.fromCharCode(65+i)+'</span>'+esc(o)+'</button>';
      }).join("")+'</div>';
      html+=st.submitted?'<p class="derivative-feedback '+(st.selected===x.answer?'is-correct':'is-wrong')+'">'+(st.selected===x.answer?'Correct.':'Not quite. Correct answer: '+esc(x.options[x.answer]||''))+'</p>'+richText(x.explanation):
        '<button type="button" class="btn small primary" data-catalogue-act="quiz-submit" data-id="'+esc(d.id)+'" data-index="0"'+(st.selected==null||!valid?' disabled':'')+'>Check answer</button>';
    }else{
      html+=(x.stem?'<p class="derivative-stem"><b>'+esc(x.stem)+'</b></p>':'');
      html+=x.statements.map(function(stm,i){var state=S.quiz[quizKey(d.id,i)]||{},ans=stm.answer===true;
        return '<div class="derivative-tf-row"><p>'+esc(stm.text||'')+'</p><div class="derivative-tf-actions">'+['True','False'].map(function(v){
          var selected=state.selected===(v==='True');return '<button type="button" class="btn small '+(selected?'primary':'ghost')+'" data-catalogue-act="quiz-select" data-id="'+esc(d.id)+'" data-index="'+i+'" data-choice="'+(v==='True'?'true':'false')+'"'+(state.submitted?' disabled':'')+'>'+v+'</button>';
        }).join("")+'</div>'+(state.submitted?'<p class="derivative-feedback '+(state.selected===ans?'is-correct':'is-wrong')+'">'+(state.selected===ans?'Correct.':'Incorrect. The answer is '+(ans?'True.':'False.'))+'</p>'+richText(stm.explanation||''):
        '<button type="button" class="btn small" data-catalogue-act="quiz-submit" data-id="'+esc(d.id)+'" data-index="'+i+'"'+(state.selected==null?' disabled':'')+'>Check statement</button>')+'</div>';
      }).join("");
    }
    return html+'</article>';
  }
  function derivativesHtml(item) {
    var rows=S.derivatives.filter(function(x){return x.source_item_id===item.id;});
    return rows.length?'<details class="catalogue-answer"><summary>Practice questions ('+rows.length+')</summary><p class="hint">Quick practice preview. Answers here are not saved to your account progress or learning analytics.</p>'+rows.map(derivativeHtml).join("")+'</details>':"";
  }
  function itemHtml(item) {
    var parts = S.parts.filter(function (p) { return p.item_id === item.id && p.part_type !== "instruction"; });
    var staged = parts.filter(function (p) { return p.reveal_order != null; }).sort(function (a,b) { return a.reveal_order - b.reveal_order || a.sort_order - b.sort_order; });
    var always = parts.filter(function (p) { return p.reveal_order == null; });
    var stages = [], seen = {};
    staged.forEach(function (p) {
      var key = String(p.reveal_order);
      if (!seen[key]) { seen[key] = true; stages.push({ order: Number(p.reveal_order), parts: [] }); }
      stages.filter(function (g) { return g.order === Number(p.reveal_order); })[0].parts.push(p);
    });
    stages.sort(function (a,b) { return a.order - b.order; });
    var revealed = Number(S.revealed[item.id]) || 0;
    var stageHtml = always.map(function (p) { return '<div class="catalogue-case-part"><span class="label">' + esc(p.part_type.replace(/_/g," ")) + '</span>' + (p.heading ? '<h4>' + esc(p.heading) + '</h4>' : '') + '' + richText(p.body) + '</div>'; }).join("");
    stages.forEach(function (g, i) {
      if (i < revealed) stageHtml += '<div class="catalogue-case-part"><span class="label">Stage ' + esc(g.order) + '</span>' + g.parts.map(function (p) { return (p.heading ? '<h4>' + esc(p.heading) + '</h4>' : '') + richText(p.body); }).join("") + '</div>';
    });
    var next = stages[revealed];
    var revealButton = next ? '<button type="button" class="btn small" data-catalogue-act="reveal" data-id="' + esc(item.id) + '">Reveal next case stage</button>' : "";
    var c = collectionFor(item);
    return '<article class="catalogue-item" data-library-item-id="' + esc(item.id) + '"><div class="catalogue-item-head"><span class="label">' + esc(item.item_format.replace(/_/g," ")) + '</span><span class="catalogue-topic">' + esc(topicLabel(item)) + '</span></div>' +
      '<div class="catalogue-source-prompt">' + richText(item.prompt) + '</div>' +
      (parts.length ? '<section class="catalogue-case-parts">' + stageHtml + revealButton + '</section>' : '') +
      answersHtml(item) + derivativesHtml(item) + '</article>';
  }
  function filteredItems(c) {
    var items = S.items.filter(function (x) { return x.collection_id === c.id; });
    var q = S.filters.q.toLowerCase(), f = S.filters;
    if (f.subject !== "all" && String(c.subject_id || "") !== f.subject) {
      items = items.filter(function (x) { return String(x.subject_id || "") === f.subject || String(x.topic_id || "") === f.subject; });
    }
    if (q) {
      var meta = [c.title,c.cohort_label,c.academic_year,c.session_label,c.source_institution_label,c.source_attribution].join(" ").toLowerCase();
      if (meta.indexOf(q) < 0) items = items.filter(function (x) { return (x.prompt + " " + topicLabel(x) + " " + x.item_format).toLowerCase().indexOf(q) > -1; });
    }
    return items;
  }
  function collectionHtml(c) {
    var items = filteredItems(c);
    return '<article class="catalogue-collection"><header><div><p class="eyebrow">' + esc(labelType(c.collection_type)) + '</p><h2>' + esc(c.title) + '</h2></div>' +
      '<span class="catalogue-count">' + items.length + ' item' + (items.length === 1 ? '' : 's') + '</span></header>' +
      '<p class="hint">' + esc([c.source_institution_label || c.source_attribution,c.cohort_label,c.academic_year,c.session_label].filter(Boolean).join(" · ")) + '</p>' +
      (c.sitting_date ? '<p class="hint">Sitting date: ' + esc(c.sitting_date) + '</p>' : '') +
      '<button type="button" class="btn small catalogue-open-collection" data-catalogue-act="open-collection" data-id="' + esc(c.id) + '">Browse questions →</button></article>';
  }
  function resourceModal() {
    if (!S.activeCollection) return "";
    var collection = S.collections.filter(function (x) { return x.id === S.activeCollection; })[0];
    if (!collection) { S.activeCollection = ""; S.activeItem = ""; return ""; }
    var rows = filteredItems(collection);
    var item = S.activeItem ? rows.filter(function (x) { return x.id === S.activeItem; })[0] : null;
    var body = item ?
      '<button type="button" class="btn ghost small catalogue-back" data-catalogue-act="back-collection">← Back to ' + esc(collection.title) + '</button>' +
      '<div class="catalogue-detail-content">' + itemHtml(item) + '</div>' :
      '<p class="hint">Choose a question to open it. Your place in the collection is kept while you browse.</p><div class="catalogue-modal-list">' +
      (rows.length ? rows.map(function (x) {
        return '<article class="catalogue-modal-row"><div><span class="label">' + esc(x.item_format.replace(/_/g," ")) + ' · ' + esc(topicLabel(x)) + '</span><p>' + esc(x.prompt.slice(0,220)) + (x.prompt.length>220?'…':'') + '</p></div><button type="button" class="btn small" data-catalogue-act="open-item" data-id="' + esc(x.id) + '">Open question</button></article>';
      }).join("") : '<p class="muted">No questions match the current filters in this collection.</p>') + '</div>';
    return '<div class="catalogue-modal-backdrop" role="presentation"><section class="catalogue-modal" role="dialog" aria-modal="true" aria-label="' + esc(item ? "Resource question" : collection.title) + '"><header class="catalogue-modal-head"><div><p class="eyebrow">' + esc(labelType(collection.collection_type)) + '</p><h2>' + esc(item ? "Question" : collection.title) + '</h2></div><button type="button" class="btn ghost small" data-catalogue-act="close-modal">Close ✕</button></header>' + body + '</section></div>';
  }
  function renderQuizPreservingView() {
    var scrollX = window.scrollX || 0, scrollY = window.scrollY || 0;
    var modal = app && app.querySelector(".catalogue-modal");
    var modalScrollTop = modal ? modal.scrollTop : 0;
    var detailStates = modal ? Array.prototype.map.call(modal.querySelectorAll("details"), function (node) { return node.open; }) : [];
    render();
    window.requestAnimationFrame(function () {
      window.scrollTo(scrollX, scrollY);
      var nextModal = app && app.querySelector(".catalogue-modal");
      if (!nextModal) return;
      nextModal.scrollTop = modalScrollTop;
      Array.prototype.forEach.call(nextModal.querySelectorAll("details"), function (node, index) {
        if (index < detailStates.length) node.open = detailStates[index];
      });
    });
  }
  function render() {
    if (!app) return;
    var c = C();
    if (!c || !c.ok) {
      app.innerHTML = '<div class="wrap stack"><header><p class="eyebrow">Shared learning library</p><h1>Resources</h1><p class="lede">The online library is unavailable right now. Try again when DxDrill reconnects.</p></header><button class="btn small" data-catalogue-act="retry">Try again</button></div>';
      return;
    }
    if (!c.user) {
      app.innerHTML = '<div class="wrap stack"><header><p class="eyebrow">Shared learning library</p><h1>Resources</h1><p class="lede">Sign in to explore published past questions, class PBLs and reviewed practice material shared across participating institutions.</p></header><a class="btn primary" href="#account" style="text-decoration:none;align-self:flex-start">Sign in or create an account</a></div>';
      return;
    }
    if (S.loading) {
      var stages = [
        { id: "collections", label: "Finding published collections" },
        { id: "questions", label: "Loading questions" },
        { id: "details", label: "Loading answers and practice material" }
      ];
      var activeIndex = stages.findIndex(function (x) { return x.id === S.loadingStage; });
      app.innerHTML = '<div class="wrap stack catalogue-loading"><header><p class="eyebrow">Shared learning library</p><h1>Resources</h1><p class="lede">Getting your learning resources ready…</p></header>' +
        '<section class="catalogue-loading-panel" role="status" aria-live="polite" aria-atomic="true">' +
        '<div class="catalogue-loading-track" role="progressbar" aria-label="Loading published resources" aria-valuetext="' + esc(stages[Math.max(0,activeIndex)].label) + '"><span></span></div>' +
        '<p class="catalogue-loading-current">' + esc(stages[Math.max(0,activeIndex)].label) + '…</p>' +
        '<ol class="catalogue-loading-steps">' + stages.map(function (x,i) {
          var state = i < activeIndex ? "done" : i === activeIndex ? "active" : "waiting";
          return '<li class="' + state + '"><span aria-hidden="true">' + (i < activeIndex ? "✓" : i === activeIndex ? "●" : "○") + '</span>' + esc(x.label) + '</li>';
        }).join("") + '</ol><p class="catalogue-loading-note">This can take a little while on a slow connection. Keep this page open; we’ll show the resources as soon as they’re ready.</p></section></div>';
      return;
    }
    if (S.error) {
      app.innerHTML = '<div class="wrap stack"><header><p class="eyebrow">Shared learning library</p><h1>Resources</h1><p class="note bad">' + esc(S.error) + '</p></header><button class="btn small" data-catalogue-act="retry">Try again</button></div>';
      return;
    }
    var types = [{value:"past_questions",label:"Past Questions · all formal assessments"},{value:"mb",label:"MB examinations"},{value:"incourse",label:"Incourses"},{value:"other_assessment",label:"Other formal assessments"},{value:"pbl",label:"Class PBLs"}];
    var f = S.filters, found = filteredCollections();
    var formal = found.filter(function (x) { return x.collection_type !== "pbl"; });
    var pbl = found.filter(function (x) { return x.collection_type === "pbl"; });
    var results = "";
    if (formal.length) results += '<section class="section catalogue-group"><header><h2>Past Questions</h2><p class="hint">MB examinations, incourses and other formal assessments</p></header>' + formal.map(collectionHtml).join("") + '</section>';
    if (pbl.length) results += '<section class="section catalogue-group"><header><h2>Class PBLs</h2><p class="hint">Case-based learning resources, with staged reveals where provided</p></header>' + pbl.map(collectionHtml).join("") + '</section>';
    app.innerHTML = '<div class="wrap wide stack catalogue-page"><header><p class="eyebrow">Shared learning library</p><h1>Resources</h1><p class="lede">Explore published, rights-cleared questions and learning cases from across DxDrill. Institution of origin is shown for attribution, not as an access boundary.</p></header>' +
      '<section class="catalogue-filters"><div class="field catalogue-search"><label class="label" for="catalogue-q">Search questions and collections</label><input id="catalogue-q" type="search" value="' + esc(f.q) + '" placeholder="Search a topic, question, cohort or school" data-catalogue-filter="q"></div>' +
      '<div class="catalogue-filter-grid"><div class="field"><label class="label" for="catalogue-type">Resource type</label><select id="catalogue-type" data-catalogue-filter="type">' + options(types,f.type,"All resources") + '</select></div>' +
      '<div class="field"><label class="label" for="catalogue-origin">Institution of origin</label><select id="catalogue-origin" data-catalogue-filter="origin">' + options(filterValues("origin"),f.origin,"All institutions") + '</select></div>' +
      '<div class="field"><label class="label" for="catalogue-year">Academic year</label><select id="catalogue-year" data-catalogue-filter="year">' + options(filterValues("year"),f.year,"All years") + '</select></div>' +
      '<div class="field"><label class="label" for="catalogue-session">Session / sitting</label><select id="catalogue-session" data-catalogue-filter="session">' + options(filterValues("session"),f.session,"All sessions") + '</select></div>' +
      '<div class="field"><label class="label" for="catalogue-subject">Subject / topic</label><select id="catalogue-subject" data-catalogue-filter="subject">' + options(subjectValues(),f.subject,"All subjects and topics") + '</select></div></div>' +
      '<div class="row tight"><button class="btn ghost small" data-catalogue-act="clear">Clear filters</button><button class="btn small" data-catalogue-act="retry">Refresh catalogue</button></div></section>' +
      '<p class="hint">' + found.length + ' collection' + (found.length === 1 ? '' : 's') + ' found</p>' +
      '<section class="catalogue-results">' + (found.length ? results : '<div class="empty-note">No published resources match those filters yet. Try a broader search or clear the filters.</div>') + '</section></div>' + resourceModal();
  }
  DX.libraryCatalogue = {
    render: function (a) {
      app = a;
      if (C() && C().user) {
        if (S.loaded && S.userId === C().user.id) render();
        else load();
      } else render();
    },
    onClick: function (e) {
      var b = e.target.closest("[data-catalogue-act]");
      if (!b && e.target.classList && e.target.classList.contains("catalogue-modal-backdrop")) { S.activeCollection = ""; S.activeItem = ""; render(); return true; }
      if (!b) return false;
      var action = b.getAttribute("data-catalogue-act");
      if (action === "retry") { load(true); return true; }
      if (action === "open-collection") { S.activeCollection = b.getAttribute("data-id"); S.activeItem = ""; render(); return true; }
      if (action === "open-item") {
        var currentModal = app && app.querySelector(".catalogue-modal");
        S.collectionListScrollTop = currentModal ? currentModal.scrollTop : 0;
        S.activeItem = b.getAttribute("data-id"); render();
        window.requestAnimationFrame(function () {
          var nextModal = app && app.querySelector(".catalogue-modal");
          if (nextModal) nextModal.scrollTop = 0;
        });
        return true;
      }
      if (action === "back-collection") {
        S.activeItem = ""; render();
        window.requestAnimationFrame(function () {
          var nextModal = app && app.querySelector(".catalogue-modal");
          if (nextModal) nextModal.scrollTop = S.collectionListScrollTop || 0;
        });
        return true;
      }
      if (action === "close-modal") { S.activeCollection = ""; S.activeItem = ""; render(); return true; }
      if (action === "clear") { S.filters = { q:"",type:"all",origin:"all",year:"all",session:"all",subject:"all" }; render(); return true; }
      if(action==="quiz-select"||action==="quiz-submit"){
        var qid=b.getAttribute("data-id"),idx=Number(b.getAttribute("data-index"))||0,choice=b.getAttribute("data-choice"),qkey=quizKey(qid,idx),state=S.quiz[qkey]||{};
        if((action==="quiz-select"&&!state.submitted)||(action==="quiz-submit"&&state.selected!=null&&!state.submitted)){
          if(action==="quiz-select")state.selected=choice==="true"?true:choice==="false"?false:Number(choice);
          else state.submitted=true;
          S.quiz[qkey]=state;
          var derivative=S.derivatives.filter(function(d){return d.id===qid;})[0];
          var currentCard=app.querySelector('[data-derivative-id="'+qid+'"]');
          if(derivative&&currentCard) currentCard.outerHTML=derivativeHtml(derivative);
        }
        return true;
      }
      if (action === "reveal") {
        var id = b.getAttribute("data-id");
        S.revealed[id] = (Number(S.revealed[id]) || 0) + 1; render(); return true;
      }
      return false;
    },
    onInput: function (e) {
      var key = e.target.getAttribute("data-catalogue-filter");
      if (!key) return;
      S.filters[key] = e.target.value;
      var pos = e.target.selectionStart;
      render();
      if (key === "q") {
        var input = document.getElementById("catalogue-q");
        if (input) { input.focus(); try { input.setSelectionRange(pos,pos); } catch (_) {} }
      }
    },
    leave: function () { app = null; S.activeCollection = ""; S.activeItem = ""; }
  };
})();
