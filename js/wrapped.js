/* DxDrill Wrapped 2026: account-synced annual learning recap. */
(function () {
  var DX = window.DX, app = document.getElementById("app"), W = { data: null, slide: 0, loading: false, error: "" };
  function topicMap() {
    var map = {};
    (DX.questions || []).forEach(function (q) {
      if (!q || !q.id || !q.topic) return;
      (map[q.topic] = map[q.topic] || []).push(String(q.id));
    });
    return map;
  }
  function number(n) { return (Number(n) || 0).toLocaleString(); }
  function pct(a,b) { return b ? Math.round(100*a/b) : 0; }
  function load() {
    if (!DX.cloud || !DX.cloud.ok || !DX.cloud.user) { W.error = "Sign in to see the learning activity saved to your DxDrill account."; paint(); return; }
    W.loading = true; W.error = ""; paint();
    DX.cloud.sb.rpc("my_wrapped_2026", { p_map: topicMap() }).then(function (r) {
      W.loading = false;
      if (r.error) { W.error = /my_wrapped_2026|schema cache|does not exist|PGRST202|42883/i.test(String(r.error.message || r.error)) ?
        "The Wrapped database update has not been applied yet. Ask the DxDrill admin to run supabase/update-48.sql in Supabase." :
        "We could not load your account activity. Please try again.";
      } else W.data = Array.isArray(r.data) ? r.data[0] : r.data;
      paint();
    }).catch(function () { W.loading = false; W.error = "We could not reach DxDrill. Check your connection and try again."; paint(); });
  }
  function slides(d) {
    var mcq = Number(d.mcq_responses)||0, tf = Number(d.tf_responses)||0, total = mcq+tf;
    var topics = (d.topics||[]).filter(function(x){return x.topic_id!=="Unmapped";});
    var best = topics[0], days = Number(d.active_days)||0;
    var first = d.first_day ? new Date(d.first_day+"T12:00:00") : null;
    var last = d.last_day ? new Date(d.last_day+"T12:00:00") : null;
    var dateRange = first ? first.toLocaleDateString(undefined,{day:"numeric",month:"short"})+" – "+last.toLocaleDateString(undefined,{day:"numeric",month:"short"}) : "No recorded activity yet";
    return [
      {k:"YOUR YEAR IN DXDRILL",h:"2026, one question at a time.",p:"A look back at the learning activity saved to your account."},
      {k:"YOU SHOWED UP",n:number(total),h:"responses recorded",p:number(days)+" active days · "+dateRange+". Every recorded MCQ response and T/F statement is counted."},
      {k:"YOUR PRACTICE MIX",n:number(mcq),h:"MCQ responses",p:number(tf)+" True / False statements answered across "+number(d.tf_stems)+" recorded T/F stem attempts."},
      {k:"YOUR TOPIC SPOTLIGHT",h:best ? (DX.curriculum && DX.curriculum.topics && DX.curriculum.topics[best.topic_id] ? DX.curriculum.topics[best.topic_id].name : best.topic_id) : "Your next chapter starts here",p:best ? number(best.responses)+" recorded responses in this topic." : "Your account has no mapped topic activity yet."},
      {k:"KEEP THE MOMENTUM",n:pct(Number(d.mcq_correct)+Number(d.tf_correct),total)+"%",h:"overall recorded accuracy",p:"Based on recorded correct responses divided by all recorded MCQ and T/F responses. Repeated attempts count as responses."}
    ];
  }
  function paint() {
    if (!app || location.hash !== "#wrapped") return;
    if (W.loading) { app.innerHTML='<div class="wrap stack"><p class="lede">Putting your 2026 recap together…</p></div>'; return; }
    if (W.error) { app.innerHTML='<div class="wrap stack"><header><p class="eyebrow">DxDrill Wrapped 2026</p><h1>Your year in learning</h1><p class="lede">'+DX.esc(W.error)+'</p></header><div class="row"><button class="btn primary" data-wrapped="retry">Try again</button>'+(W.error.indexOf("Sign in")===0?'<a class="btn" href="#account">Sign in</a>':'')+'</div></div>'; return; }
    if (!W.data) return;
    var list=slides(W.data), s=list[W.slide]||list[0];
    app.innerHTML='<div class="wrap stack wrapped-page"><header><p class="eyebrow">DxDrill Wrapped · 2026</p><h1>Your year in learning</h1><p class="lede">A personal recap of the activity synced to your account.</p></header><section class="wrapped-story" aria-live="polite"><div class="wrapped-progress">'+list.map(function(_,i){return '<i class="'+(i<=W.slide?'done':'')+'"></i>';}).join('')+'</div><p class="eyebrow">'+DX.esc(s.k)+'</p>'+(s.n?'<div class="wrapped-number">'+DX.esc(s.n)+'</div>':'')+'<h2>'+DX.esc(s.h)+'</h2><p>'+DX.esc(s.p)+'</p><div class="row wrapped-controls"><button class="btn" data-wrapped="prev" '+(W.slide===0?'disabled':'')+'>Back</button><button class="btn primary" data-wrapped="next">'+(W.slide===list.length-1?'Start again':'Next')+'</button></div></section><p class="muted wrapped-note">Account-synced activity only. Device-only practice that has not synced is not included. MCQ responses count each submitted answer; T/F responses count each statement answered. Repeat attempts are included in response totals; unique questions are counted separately in the database recap.</p><div class="row"><button class="btn" data-wrapped="share">Share recap</button><a class="btn" href="#practice">Keep practising</a></div></div>';
  }
  DX.wrapped = { render:function(a){app=a; W.slide=0; W.data=null; load();}, leave:function(){} };
  document.addEventListener("click",function(e){
    var b=e.target.closest("[data-wrapped]"); if(!b)return;
    var act=b.getAttribute("data-wrapped");
    if(act==="retry"){load();return;}
    if(act==="prev"){W.slide=Math.max(0,W.slide-1);paint();return;}
    if(act==="next"){W.slide=(W.slide+1)%slides(W.data).length;paint();return;}
    if(act==="share" && W.data){
      var d=W.data, total=(Number(d.mcq_responses)||0)+(Number(d.tf_responses)||0);
      var msg="My DxDrill Wrapped 2026: "+number(total)+" learning responses across "+number(d.active_days)+" active days. Keep drilling! https://oasis-blue.github.io/dxdrill/#wrapped";
      if(navigator.share){navigator.share({title:"My DxDrill Wrapped 2026",text:msg}).catch(function(){});}
      else if(navigator.clipboard && navigator.clipboard.writeText){navigator.clipboard.writeText(msg).then(function(){if(DX.toast)DX.toast("Recap copied to clipboard.","success");});}
      else if(DX.toast)DX.toast("Sharing is not available in this browser.","warning");
    }
  });
})();