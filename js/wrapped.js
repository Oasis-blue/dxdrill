/* DxDrill annual Wrapped: animated, personal, account-scoped learning story. */
(function () {
  var DX = window.DX, app = document.getElementById("app");
  var W = { data: null, slide: 0, loading: false, error: "", touchX: null, year: null };
  function topicMap() {
    var map = {};
    (DX.questions || []).forEach(function (q) {
      if (!q || !q.id || !q.topic) return;
      (map[q.topic] = map[q.topic] || []).push(String(q.id));
    });
    return map;
  }
  function topicDetails(id) {
    var found = { name: id || "Unmapped", area: "", subject: "" };
    ((DX.curriculum && DX.curriculum.subjects) || []).some(function (s) {
      return (s.areas || []).some(function (a) {
        return (a.topics || []).some(function (t) {
          if (String(t.id) !== String(id)) return false;
          found = { name: t.name, area: a.name, subject: s.name };
          return true;
        });
      });
    });
    return found;
  }
  function topicPun(subject, area, topic) {
    var s=String(subject||"").toLowerCase(), a=String(area||"").toLowerCase(), t=String(topic||"").toLowerCase();
    if(s.indexOf("physiology")>=0 && (a.indexOf("cardiovascular")>=0 || t.indexOf("cardiac")>=0 || t.indexOf("cardiovascular")>=0)) return "Looks like your heart was really in CVS this year. 💓";
    if(s.indexOf("physiology")>=0 && (a.indexOf("renal")>=0 || t.indexOf("kidney")>=0 || t.indexOf("urine")>=0)) return "You really filtered out the distractions and concentrated on renal physiology. 💧";
    if(s.indexOf("anatomy")>=0 && (a.indexOf("gross")>=0 || t.indexOf("limb")>=0)) return "You clearly know your way around the body. No directions needed. 🦴";
    if(s.indexOf("biochemistry")>=0) return "You were in your element. Chemistry was clearly happening. 🧪";
    if(s.indexOf("pharmacology")>=0) return "You had a dose of dedication — and the response was significant. 💊";
    if(s.indexOf("physiology")>=0) return "You kept the systems thinking and the learning flowing. ⚡";
    if(s.indexOf("behavioural")>=0) return "You really got into the minds behind medicine. 🧠";
    return "This topic had your attention — and you gave it a healthy dose of practice. ✨";
  }
  function number(n) { return (Number(n) || 0).toLocaleString(); }
  function pct(a,b) { return b ? Math.round(100*a/b) : 0; }
  function load() {
    if (DX.features && !DX.features.on("wrapped")) { W.error = "The annual Wrapped experience is currently switched off by the DxDrill admin."; paint(); return; }
    if (!DX.cloud || !DX.cloud.ok || !DX.cloud.user) { W.error = "Sign in to see the learning activity saved to your DxDrill account."; paint(); return; }
    W.loading = true; W.error = ""; paint();
    DX.cloud.sb.rpc("wrapped_current_year").then(function (yr) {
      if (yr.error || !Number.isInteger(Number(yr.data)) || Number(yr.data) < 2026) throw yr.error || new Error("Invalid Wrapped year");
      W.year = Number(yr.data);
      return DX.cloud.sb.rpc("my_wrapped", { p_year: W.year, p_map: topicMap() });
    }).then(function (r) {
      W.loading = false;
      if (r.error) { W.error = /my_wrapped|wrapped_current_year|schema cache|does not exist|PGRST202|42883/i.test(String(r.error.message || r.error)) ?
        "The annual Wrapped database update has not been applied yet. Ask the DxDrill admin to run supabase/update-58.sql in Supabase." :
        "We could not load your account activity. Please try again."; }
      else W.data = Array.isArray(r.data) ? r.data[0] : r.data;
      paint();
    }).catch(function () { W.loading = false; W.error = "We could not reach DxDrill. Check your connection and try again."; paint(); });
  }
  function slides(d) {
    var mcq = Number(d.mcq_responses)||0, tf = Number(d.tf_responses)||0, total = mcq+tf;
    var topics = (d.topics||[]).filter(function(x){return x.topic_id!=="Unmapped";});
    var best = topics[0], days = Number(d.active_days)||0;
    var areaTotals = {}, subjectTotals = {};
    topics.forEach(function(row){ var x=topicDetails(row.topic_id), n=Number(row.responses)||0; if(x.area) areaTotals[x.area]=(areaTotals[x.area]||0)+n; if(x.subject) subjectTotals[x.subject]=(subjectTotals[x.subject]||0)+n; });
    function topEntry(o){var k=Object.keys(o).sort(function(a,b){return o[b]-o[a];});return k.length?{name:k[0],responses:o[k[0]]}:null;}
    var topArea=topEntry(areaTotals), topSubject=topEntry(subjectTotals);
    var first = d.first_day ? new Date(d.first_day+"T12:00:00") : null;
    var last = d.last_day ? new Date(d.last_day+"T12:00:00") : null;
    var range = first ? first.toLocaleDateString(undefined,{day:"numeric",month:"short"})+" – "+last.toLocaleDateString(undefined,{day:"numeric",month:"short"}) : "No recorded activity yet";
    var months = (d.months||[]).slice().sort(function(a,b){return Number(b.responses)-Number(a.responses);});
    var peak = months[0], unique = Number(d.unique_questions)||0;
    var accuracy = pct(Number(d.mcq_correct)+Number(d.tf_correct),total);
    var signup = d.account_created_at ? new Date(d.account_created_at) : null;
    var launch = new Date("2025-12-22T00:00:00Z");
    var start = signup && signup > launch ? signup : launch;
    var yearEnd = new Date(Number(d.year || W.year), 11, 31, 23, 59, 59);
    var tenureDays = Math.max(0,Math.floor((yearEnd.getTime()-start.getTime())/86400000));
    var academicPoints = tenureDays + Math.floor(total/25)*30 + days*3;
    var academicAge = Math.min(27,Math.floor(academicPoints/365));
    /* The earned academic age determines the title. Newborn/Infant are the first-year stages only. */
    var ageTitle = academicAge >= 27 ? "The Living Textbook 👑" : academicAge >= 21 ? "The Academic Legend 🏛️" : academicAge >= 11 ? "The Senior Scholar 🧠" : academicAge >= 6 ? "The Junior Clinician 🩺" : academicAge >= 3 ? "The Growing Scholar 🎓" : academicAge >= 1 ? "The Young Scholar 🌱" : tenureDays <= 7 ? "The Newborn 🍼" : tenureDays <= 30 ? "The Infant 👶" : "The Curious Learner ✨";
    var ageComment = academicAge >= 27 ? "At this point, the textbooks should be asking YOU questions. 😂" : academicAge >= 21 ? "Are you sure you aren't one of the founding professors? 😂" : academicAge >= 11 ? "That revision experience is showing. The textbooks are getting nervous." : academicAge >= 6 ? "You've put in serious academic hours. The ward knows your name." : academicAge >= 3 ? "No longer a stranger to the question bank. Look at you grow!" : academicAge >= 1 ? "Your learning muscles are developing. Keep the questions coming." : tenureDays <= 7 ? "Fresh out of the incubator. Welcome to the ward! 🍼" : tenureDays <= 30 ? "Still finding your feet, but already asking questions. Keep growing! 👶" : "Every great academic journey starts with curiosity. Your story is underway.";
    var academicAgeLabel = academicAge >= 1 ? academicAge + (academicAge === 1 ? " year" : " years") : (tenureDays < 30 ? tenureDays + (tenureDays === 1 ? " day" : " days") : "Less than 1 year");
    function monthLabel(value) {
      var match = /^(\d{4})-(\d{2})$/.exec(String(value || ""));
      return match ? new Date(Number(match[1]), Number(match[2])-1, 1).toLocaleDateString(undefined,{month:"long",year:"numeric"}) : String(value || "Unknown month");
    }
    var topic = best ? topicDetails(best.topic_id) : null;
    var consistency = days >= 100 ? "A remarkably consistent learner" : days >= 40 ? "A regular on the revision circuit" : days >= 10 ? "Building a learning rhythm" : days ? "Every study session counts" : "Your next chapter starts here";
    var breadth = topics.length >= 12 ? "You explored widely across the curriculum." : topics.length >= 5 ? "You built experience across several topics." : topics.length ? "You went deep on a focused set of topics." : "Your topic map will grow as more activity syncs.";
    return [
      {emoji:"🌯",k:"DXDRILL WRAPPED · "+(d.year || W.year),h:"Your year. Your questions. Your progress.",p:"A little look at the work you put in. Ready? Let's unwrap it.",tone:"cover"},
      {emoji:"🔥",k:"YOU SHOWED UP",n:number(total),h:"learning responses recorded",p:number(days)+" active days · "+range+". "+consistency+".",tone:"activity"},
      {emoji:"🧠",k:"YOUR LEARNING FOOTPRINT",n:number(unique),h:"different MCQs answered",p:number(topics.length)+" curriculum topics with recorded activity. "+breadth,tone:"footprint"},
      {emoji:"⚖️",k:"YOUR PRACTICE MIX",n:number(mcq),h:"MCQ responses",p:number(tf)+" True / False statements answered across "+number(d.tf_stems)+" recorded T/F stem attempts.",tone:"mix"},
      {emoji:"🏆",k:"YOUR TOPIC SPOTLIGHT",h:topic ? topic.name : "Your next chapter starts here",p:best ? number(best.responses)+" responses in "+topic.name+". Area: "+topic.area+". Subject: "+topic.subject+". "+topicPun(topic.subject,topic.area,topic.name) : "Your account has no mapped topic activity yet.",tone:"topic"},
      {emoji:"🗺️",k:"YOUR TOP AREA",n:topArea ? number(topArea.responses) : "",h:topArea ? topArea.name : "Your curriculum map is taking shape",p:topArea ? "Your most-practised curriculum area. A solid patch of the map covered. 🧭" : "More mapped activity will reveal your leading area.",tone:"area"},
      {emoji:"🎓",k:"YOUR TOP SUBJECT",n:topSubject ? number(topSubject.responses) : "",h:topSubject ? topSubject.name : "Your subject story is beginning",p:topSubject ? (topSubject.name==="Physiology" ? "Your heart was clearly in physiology. The body's systems kept you coming back. ⚡" : topSubject.name==="Anatomy" ? "You really got under the skin of this subject. 🦴" : topSubject.name==="Biochemistry" ? "You were in your element. Chemistry was clearly happening. 🧪" : topSubject.name==="Pharmacology" ? "A dose of dedication, with a significant response. 💊" : "This subject got a healthy dose of your attention. ✨") : "Your subject highlights will appear as activity syncs.",tone:"subject"},
      {emoji:"📈",k:"YOUR PEAK MONTH",n:peak ? number(peak.responses) : "—",h:peak ? monthLabel(peak.month)+" was your busiest month" : "Your story is just beginning",p:peak ? "That's when your practice activity reached its highest monthly total." : "Keep practising and your monthly story will appear here.",tone:"peak"},
      {emoji:"🎯",k:"ACCURACY CHECK",n:total ? accuracy+"%" : "—",h:"overall recorded accuracy",p:total ? "You got "+number(Number(d.mcq_correct)+Number(d.tf_correct))+" responses correct out of "+number(total)+". Every attempt is part of the learning process." : "No scored responses were recorded yet.",tone:"accuracy"},
      {emoji:"🎂",k:"YOUR ACADEMIC AGE",n:academicAgeLabel,h:ageTitle,p:"Measured in questions, not birthdays. "+ageComment+" Your account journey began "+(signup ? signup.toLocaleDateString(undefined,{day:"numeric",month:"long",year:"numeric"}) : "after DxDrill's public launch")+".",tone:"age"},
      {emoji:"🪪",k:"YOUR LEARNING PERSONALITY",h:days>=100 ? "The Consistency Champion" : days>=40 ? "The Steady Driller" : unique>=100 ? "The Question Collector" : topics.length>=8 ? "The Curriculum Explorer" : total>=50 ? "The Determined Returner" : "The Learning Starter",p:days>=100 ? "100+ active days: showing up became part of your routine. That's earned, not luck." : days>=40 ? "40+ active days: you kept returning to the work. Quiet consistency deserves applause." : unique>=100 ? "100+ different MCQs: curiosity kept moving you from one question to the next." : topics.length>=8 ? "You practised across "+topics.length+" topics. You explored the curriculum widely." : total>=50 ? "You recorded "+number(total)+" responses. Every return to practice built momentum." : "Every expert starts somewhere. Keep practising and this title can evolve with you.",tone:"personality"},
      {emoji:"✨",k:"THAT'S A WRAP",h:"Keep becoming the doctor you set out to be.",p:"Your "+(d.year || W.year)+" story is complete. Keep becoming the doctor you set out to be.",tone:"closing"}
    ];
  }
  function paint() {
    if (!app || location.hash !== "#wrapped") return;
    if (W.loading) { app.innerHTML='<div class="wrap stack wrapped-loading">'+DX.loadingHtml("Preparing your learning story", "Gathering your synced practice activity…", 3)+'</div>'; return; }
    if (W.error) { app.innerHTML='<div class="wrap stack"><header><p class="eyebrow">DxDrill Wrapped '+(W.year || 2026)+'</p><h1>Your year in learning</h1><p class="lede">'+DX.esc(W.error)+'</p></header><div class="row"><button class="btn primary" data-wrapped="retry">Try again</button>'+(W.error.indexOf("Sign in")===0?'<a class="btn" href="#account">Sign in</a>':'')+'</div></div>'; return; }
    if (!W.data) return;
    if (!wrappedOpened) { wrappedOpened=true; celebrate(); }
    var list=slides(W.data), s=list[W.slide]||list[0];
    app.innerHTML='<div class="wrap stack wrapped-page"><header class="wrapped-heading"><p class="eyebrow">🌯 DxDrill Wrapped · '+(W.year || 2026)+'</p><h1>Your year in learning</h1><p class="lede">A personal recap of the activity synced to your account.</p></header><section class="wrapped-story wrapped-'+s.tone+'" aria-live="polite" aria-label="Story '+(W.slide+1)+' of '+list.length+'"><div class="wrapped-progress">'+list.map(function(_,i){return '<i class="'+(i<=W.slide?'done':'')+'"></i>';}).join('')+'</div><div class="wrapped-slide" key="'+W.slide+'"><div class="wrapped-emoji" aria-hidden="true">'+s.emoji+'</div><p class="eyebrow">'+DX.esc(s.k)+'</p>'+(s.n?'<div class="wrapped-number">'+DX.esc(s.n)+'</div>':'')+'<h2>'+DX.esc(s.h)+'</h2><p class="wrapped-copy">'+DX.esc(s.p)+'</p></div><div class="row wrapped-controls"><button class="btn" data-wrapped="prev" '+(W.slide===0?'disabled':'')+'>← Back</button><button class="btn primary" data-wrapped="next">'+(W.slide===list.length-1?'Replay ↻':'Next →')+'</button></div><p class="wrapped-hint">Swipe or use the buttons</p></section><div class="row wrapped-actions"><button class="btn primary" data-wrapped="share-image">Share this card as an image</button><button class="btn" data-wrapped="download-image">Download this card</button><button class="btn" data-wrapped="download-recap">Download full recap</button><button class="btn" data-wrapped="download-age">Download Academic Age</button><button class="btn" data-wrapped="share">Share text</button><a class="btn" href="#practice">Keep practising</a></div><p class="muted wrapped-note">Your recap uses account-synced activity only. Device-only practice that has not synced is not included. Response totals include repeat attempts; unique MCQ questions are counted separately.</p></div>';
  }
  function renderShareImage(card,done){
    var canvas=document.createElement("canvas"),ctx=canvas.getContext("2d");canvas.width=1080;canvas.height=1350;
    var g=ctx.createLinearGradient(0,0,1080,1350);g.addColorStop(0,"#071f2b");g.addColorStop(.55,"#123e50");g.addColorStop(1,"#087f70");ctx.fillStyle=g;ctx.fillRect(0,0,1080,1350);
    ctx.fillStyle="rgba(255,255,255,.08)";ctx.beginPath();ctx.arc(930,170,280,0,Math.PI*2);ctx.fill();
    ctx.fillStyle="#a7f3d0";ctx.font="700 34px Arial";ctx.fillText("DXDRILL WRAPPED · "+(W.year || 2026),86,125);
    ctx.fillStyle="#fff";ctx.font="700 76px Arial";var words=String(card.h||"Your year in learning").split(/\\s+/),line="",y=440;
    words.forEach(function(word){var test=line?line+" "+word:word;if(ctx.measureText(test).width>900){ctx.fillText(line,86,y);y+=92;line=word;}else line=test;});if(line){ctx.fillText(line,86,y);y+=120;}
    if(card.n){ctx.fillStyle="#6ee7b7";ctx.font="700 112px Arial";ctx.fillText(String(card.n).slice(0,24),86,y+30);y+=155;}
    ctx.fillStyle="#d8f3ec";ctx.font="36px Arial";var copy=String(card.p||""),lines=[],cur="";
    copy.split(/\\s+/).forEach(function(word){var test=cur?cur+" "+word:word;if(ctx.measureText(test).width>900){lines.push(cur);cur=word;}else cur=test;});if(cur)lines.push(cur);lines.slice(0,6).forEach(function(v,i){ctx.fillText(v,86,y+i*58);});
    ctx.fillStyle="rgba(255,255,255,.72)";ctx.font="600 28px Arial";ctx.fillText("KEEP DRILLING. KEEP GROWING.",86,1210);ctx.fillStyle="rgba(255,255,255,.55)";ctx.font="24px Arial";ctx.fillText("oasis-blue.github.io/dxdrill",86,1260);
    canvas.toBlob(function(blob){if(blob)done(new File([blob],"dxdrill-wrapped-"+(W.year || 2026)+".png",{type:"image/png"}));else if(DX.toast)DX.toast("Could not create the image in this browser.","warning");},"image/png");
  }
  function downloadBlob(file){var url=URL.createObjectURL(file),a=document.createElement("a");a.href=url;a.download=file.name;document.body.appendChild(a);a.click();a.remove();setTimeout(function(){URL.revokeObjectURL(url);},1000);if(DX.toast)DX.toast("Your Wrapped image is ready.","success");}
  /* Lightweight celebratory confetti. It is decorative, never intercepts taps/swipes,
     and is skipped for visitors who request reduced motion. */
  var confettiRun = 0;
  function celebrate() {
    if (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    var canvas = document.createElement("canvas"), ctx = canvas.getContext("2d");
    if (!ctx) return;
    var run = ++confettiRun, dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.setAttribute("aria-hidden", "true");
    canvas.style.cssText = "position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:9999";
    canvas.width = Math.round(window.innerWidth*dpr); canvas.height = Math.round(window.innerHeight*dpr);
    document.body.appendChild(canvas);
    ctx.scale(dpr,dpr);
    var w=window.innerWidth,h=window.innerHeight, pieces=[];
    var palette=["#28c6d3","#f6c85f","#f27c8d","#8bdb9b","#a995f5","#ffffff"];
    for(var i=0;i<115;i++){
      pieces.push({x:Math.random()*w,y:-20-Math.random()*h*.45,
        vx:(Math.random()-.5)*5,vy:2+Math.random()*4,
        size:4+Math.random()*7,rot:Math.random()*Math.PI*2,
        spin:(Math.random()-.5)*.22,color:palette[i%palette.length],
        shape:Math.random()>.35?"rect":"circle"});
    }
    var frame=0, maxFrames=145;
    function draw(){
      if(run!==confettiRun){canvas.remove();return;}
      ctx.clearRect(0,0,w,h);
      pieces.forEach(function(p){
        p.x+=p.vx;p.y+=p.vy;p.vy+=.045;p.rot+=p.spin;
        if(p.x < -20) p.x=w+10; if(p.x>w+20) p.x=-10;
        ctx.save();ctx.translate(p.x,p.y);ctx.rotate(p.rot);ctx.fillStyle=p.color;
        if(p.shape==="circle"){ctx.beginPath();ctx.arc(0,0,p.size*.48,0,Math.PI*2);ctx.fill();}
        else ctx.fillRect(-p.size/2,-p.size/2,p.size,p.size*.65);
        ctx.restore();
      });
      frame++;
      if(frame<maxFrames) requestAnimationFrame(draw);
      else {canvas.remove();if(run===confettiRun)confettiRun=0;}
    }
    requestAnimationFrame(draw);
  }
  var wrappedOpened = false, closingCelebrated = false;
  function move(delta) {
    var last=slides(W.data).length-1, next=Math.max(0,Math.min(last,W.slide+delta));
    if(next===last && W.slide!==last && !closingCelebrated){closingCelebrated=true;celebrate();}
    W.slide=next;paint();
  }
  DX.wrapped = { render:function(a){app=a; W.slide=0; W.data=null; wrappedOpened=false; closingCelebrated=false; load();}, leave:function(){} };
  document.addEventListener("click",function(e){
    var b=e.target.closest("[data-wrapped]"); if(!b)return;
    var act=b.getAttribute("data-wrapped");
    if(act==="retry"){load();return;}
    if(act==="prev"){move(-1);return;}
    if(act==="next"){W.slide=W.slide===slides(W.data).length-1?0:W.slide+1;paint();return;}
    if((act==="share" || act==="share-image" || act==="download-image" || act==="download-recap" || act==="download-age") && W.data){
      var d=W.data, list=slides(d), total=(Number(d.mcq_responses)||0)+(Number(d.tf_responses)||0);
      var msg="My DxDrill Wrapped "+(W.year || 2026)+" 🌯: "+number(total)+" learning responses, "+number(d.unique_questions)+" different MCQs and "+number(d.active_days)+" active days. Keep drilling! https://oasis-blue.github.io/dxdrill/#wrapped";
      if(act==="share"){if(navigator.share)navigator.share({title:"My DxDrill Wrapped "+(W.year || 2026),text:msg}).catch(function(){});else if(navigator.clipboard&&navigator.clipboard.writeText)navigator.clipboard.writeText(msg);return;}
      var card=act==="download-recap"?{k:"MY DXDRILL WRAPPED · "+(W.year || 2026),h:"A year of showing up.",p:number(total)+" learning responses · "+number(d.unique_questions)+" different MCQs · "+number(d.active_days)+" active days",n:String(W.year || 2026)}:act==="download-age"?list.filter(function(x){return x.tone==="age";})[0]:list[W.slide];
      renderShareImage(card,function(file){if(act==="share-image"&&navigator.share&&navigator.canShare&&navigator.canShare({files:[file]}))navigator.share({title:"My DxDrill Wrapped "+(W.year || 2026),text:msg,files:[file]}).catch(function(){downloadBlob(file);});else downloadBlob(file);});
    }
  });
  document.addEventListener("pointerdown",function(e){if(e.target.closest(".wrapped-story") && !e.target.closest("button")) W.touchX=e.clientX;});
  document.addEventListener("pointerup",function(e){
    if(W.touchX===null)return;
    var dx=e.clientX-W.touchX; W.touchX=null;
    if(Math.abs(dx)>65 && location.hash==="#wrapped" && W.data) move(dx<0?1:-1);
  });
  document.addEventListener("keydown",function(e){if(location.hash!=="#wrapped" || !W.data || !app || !app.querySelector(".wrapped-story"))return;if(e.key==="ArrowRight")move(1);if(e.key==="ArrowLeft")move(-1);});
})();