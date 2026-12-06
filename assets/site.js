/* IT-RAT v2 - shared behaviors: stack registry, reveal, counters,
   command palette, directional page transitions. Vanilla, no deps. */
(function(){
"use strict";

/* ---- the stack registry: single source of truth for navigation ---- */
/* Order is the corridor: the rail, the left/right arrows, the dots and the
   palette all walk it. It opens on the control room, then the memory
   underneath it and the money plane it governs, then the rest of the
   planes that are running, then the two that are not yet in play, ending
   on the shared contract.

   Pocket and Trailryx sit together at the end on purpose (@decided
   2026-08-03): one is built and not connected, the other is built and
   wired to nothing, and a reader walking the corridor meets everything
   that works before meeting either. */
const CATEGORIES = [
  {id:"room",       label:"the room",   color:"#B48CFF"},
  {id:"money",      label:"money",      color:"#F4B23E"},
  {id:"guardrails", label:"guardrails", color:"#2DD4BF"},
  {id:"proof",      label:"proof",      color:"#FF7AA2"},
  {id:"ground",     label:"ground",     color:"#6C7BFF"},
];
window.CATEGORIES = CATEGORIES;

const STACK = [
  {id:"genaryx",   name:"Genaryx",    plane:"control room", cat:"room",       color:"#B48CFF", what:"The control room over all of it, in your browser on your own box", href:"genaryx.html"},
  {id:"tokenfuse", name:"TokenFuse",  plane:"money",     cat:"money",      color:"#F4B23E", what:"Runtime spend control and the in-line kill switch", href:"services/tokenfuse.html"},
  {id:"costcrew",  name:"CostCrew",   plane:"finops",    cat:"money",      color:"#7DD3A0", what:"A crew of agents takes your cloud bill apart, a person stamps every deliverable", href:"services/costcrew.html"},
  {id:"pocket",    name:"TokenFuse Pocket", plane:"out of band", cat:"money", color:"#22D3EE", what:"The kill switch on a device the agent's host never touches", href:"services/pocket.html", note:"not wired in yet"},
  {id:"wardryx",   name:"Wardryx",    plane:"policy",    cat:"guardrails", color:"#2DD4BF", what:"Policy decisions with a human in the loop",       href:"services/wardryx.html"},
  {id:"idryx",     name:"Idryx",      plane:"access",    cat:"guardrails", color:"#34D399", what:"One identity graph for humans, keys and agents",  href:"services/idryx.html"},
  {id:"scopyx",    name:"Scopyx",     plane:"egress",    cat:"guardrails", color:"#F0ABFC", what:"Agents reach the web through a decision, not around one", href:"services/scopyx.html"},
  {id:"vouchryx",  name:"Vouchryx",   plane:"delegation",cat:"guardrails", color:"#8B9DFF", what:"A delegation an agent can prove it holds, and a person can end", href:"services/vouchryx.html"},
  {id:"qryx",      name:"Qryx",       plane:"crypto",    cat:"proof",      color:"#B48CFF", what:"Cryptography inventory and post-quantum risk",    href:"services/qryx.html"},
  {id:"keyryx",   name:"Keyryx",    plane:"key custody",cat:"proof",      color:"#FDE68A", what:"Signing keys held apart from the code that uses them, and a read-only witness of the record", href:"services/keyryx.html"},
  {id:"verdryx",   name:"Verdryx",    plane:"quality",   cat:"proof",      color:"#FF7AA2", what:"Cost per correctly resolved case, not per token", href:"services/verdryx.html"},
  {id:"typryx",    name:"Typryx",     plane:"typed answers", cat:"proof",  color:"#60A5FA", what:"A typed answer with a probability, never a guess", href:"services/typryx.html", note:"optional add-on"},
  {id:"mockryx",   name:"Mockryx",    plane:"pre-prod",  cat:"proof",      color:"#FF8A5B", what:"Fire drills that prove guardrails hold",          href:"services/mockryx.html"},
  {id:"trailryx",  name:"Trailryx",   plane:"the record",cat:"proof",      color:"#E4626F", what:"A record nobody can quietly change or shorten",   href:"services/trailryx.html"},
  {id:"heraldyx",  name:"Heraldyx",   plane:"alerts",    cat:"ground",     color:"#5BC8F5", what:"The box writes to you, with a link and never a button", href:"services/heraldyx.html"},
  {id:"engram",    name:"Engram",     plane:"memory",    cat:"ground",     color:"#6C7BFF", what:"The SQLite of agent memory",                      href:"services/engram.html"},
  {id:"platform",  name:"Platform",   plane:"contract",  cat:"ground",     color:"#93A8C4", what:"Agent Passport, shared contract, Terraform",      href:"services/platform.html"},
];
window.STACK = STACK;

/* One app that is ours, has a room of its own, and has nothing to do with any
 * of this. It is NOT in STACK, and that is the whole mechanism.
 *
 * TokenFuse Pocket used to be here and moved into STACK on 2026-08-03: it is
 * the out-of-band control for the money plane, so it belongs to the stack even
 * though nothing in a running one talks to it yet. Sphere does not, and no
 * amount of shared code makes it: it borrows Engram and speaks to nothing else
 * here.
 *
 * STACK drives the corridor rail, the prev/next walk, the dot strip and the
 * jump palette. A side project in there would be walked to from Wardryx and
 * walked out of into Idryx, which is a stronger statement of membership than
 * any heading can undo. Keeping them out of it costs them the walk and buys
 * the distinction; their pages carry a band at the top saying the same thing
 * in words.
 *
 * They DO get a chip and a colour, like everything else in the footer. That was
 * argued the other way first, that a coloured chip is the stack's own grammar
 * and would undo the heading above it. The heading says "side projects" in
 * words, the explanation now lives at the top of each room where it is actually
 * read, and a footer with two kinds of link in it is noisier than it is careful
 * (@decided 2026-08-03).
 */
const SIDE = [
  {id:"sphere", name:"Sphere", color:"#A3E635", href:"services/sphere.html"},
];
window.SIDE = SIDE;

/* The people, as the footer's last shelf. Since 2026-12-06 that shelf is
 * "team", not "side project": every chip lands on team.html, which holds the
 * three of us, the videos and articles we publish, and the side work (Sphere
 * among it). Sphere keeps its page and its SIDE entry; it is reached through
 * the Team page now. One dot colour for the heading, as every shelf has. */
const TEAM_SHELF = {label:"team", color:"#93A8C4"};
const TEAM = [
  {id:"yurii", name:"Yurii", color:"#34D399", href:"team.html#yurii"},
  {id:"tania", name:"Tania", color:"#F4B23E", href:"team.html#tania"},
  {id:"anna", name:"Anna", color:"#2DD4BF", href:"team.html#anna"},
];
window.TEAM = TEAM;

const here = (document.body.dataset.service||"").trim();
const idx = STACK.findIndex(s=>s.id===here);
const root = (document.body.dataset.root||"").trim(); // "" on home, "../" inside /services/

/* ---- directional cross-document transitions ---- */
function markDir(dir){ try{sessionStorage.setItem("nav-dir",dir);}catch(e){} }
document.addEventListener("click",e=>{
  const a = e.target.closest("a[data-dir]");
  if(a) markDir(a.dataset.dir);
});
(function applyDir(){
  let dir=null; try{dir=sessionStorage.getItem("nav-dir");sessionStorage.removeItem("nav-dir");}catch(e){}
  if(!dir) return;
  const cls = dir==="back" ? "slide-back" : "slide-fwd";
  document.documentElement.classList.add(cls);
  if("onpagereveal" in window){
    addEventListener("pagereveal",()=>setTimeout(()=>document.documentElement.classList.remove(cls),450),{once:true});
  } else setTimeout(()=>document.documentElement.classList.remove(cls),450);
})();

/* ---- edge prev/next + dots, injected on service pages ---- */
if(idx>=0){
  const prev = STACK[(idx-1+STACK.length)%STACK.length];
  const next = STACK[(idx+1)%STACK.length];
  const mountEdge = document.querySelector("[data-edge-nav]");
  if(mountEdge){
    mountEdge.classList.add("edge-nav");
    mountEdge.innerHTML =
      `<a class="edge prev" data-dir="back" href="${root}${prev.href}">
         <span class="arrow">&#8592;</span><span class="dir">previous</span>
         <span class="name" style="color:${prev.color}">${prev.name}</span>
         <span class="what">${prev.what}</span></a>
       <a class="edge next" data-dir="fwd" href="${root}${next.href}">
         <span class="arrow">&#8594;</span><span class="dir">next</span>
         <span class="name" style="color:${next.color}">${next.name}</span>
         <span class="what">${next.what}</span></a>`;
  }
  const dots = document.createElement("nav");
  dots.className="dots"; dots.setAttribute("aria-label","Stack");
  dots.innerHTML = STACK.map((s,i)=>
    `<a href="${root}${s.href}" title="${s.name}" ${i===idx?'class="on"':""} data-dir="${i>idx?"fwd":"back"}"></a>`).join("");
  document.body.appendChild(dots);

  /* keyboard: page left / page right through the stack */
  addEventListener("keydown",e=>{
    if(e.metaKey||e.ctrlKey||e.altKey) return;
    if(e.defaultPrevented) return;              /* an in-page widget took the key */
    const tag=(document.activeElement&&document.activeElement.tagName)||"";
    if(/INPUT|TEXTAREA|SELECT/.test(tag)) return;
    if(e.key==="ArrowRight"){markDir("fwd");location.href=root+next.href;}
    if(e.key==="ArrowLeft"){markDir("back");location.href=root+prev.href;}
  });
}

/* ---- reveal on scroll ----
   The first screen is a special case and used to be treated as an ordinary
   one. Everything already visible intersects on the observer's very first
   callback, so eight or ten elements ran the same .7s rise in lockstep and
   the page arrived as a single lurch instead of settling. Only that first
   batch is staggered, by adding the class late rather than by setting a
   transition-delay: an inline delay stays on the element and would slow
   every later transition it has, hover included. Anything reached by
   scrolling afterwards still arrives the moment it is reached. */
let firstBatch = true;
const io = new IntersectionObserver(es=>{
  const shown = es.filter(en=>en.isIntersecting).map(en=>en.target);
  if(!shown.length) return;
  const stagger = firstBatch && shown.length > 1 && !matchMedia("(prefers-reduced-motion: reduce)").matches;
  firstBatch = false;
  shown.forEach((el,i)=>{
    io.unobserve(el);
    if(stagger) setTimeout(()=>el.classList.add("in"), Math.min(i*55, 420));
    else el.classList.add("in");
  });
},{threshold:.12, rootMargin:"0px 0px -6% 0px"});
document.querySelectorAll(".rv").forEach(el=>io.observe(el));

/* ---- tick-up counters: <span data-count="176" data-decimals="0" data-prefix="" data-suffix=""> ---- */
const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
const cio = new IntersectionObserver(es=>{
  es.forEach(en=>{
    if(!en.isIntersecting) return; cio.unobserve(en.target);
    const el=en.target, target=parseFloat(el.dataset.count), dec=+(el.dataset.decimals||0);
    const pre=el.dataset.prefix||"", suf=el.dataset.suffix||"";
    if(reduce){el.textContent=pre+target.toFixed(dec)+suf;return;}
    const t0=performance.now(), dur=1200+Math.random()*500;
    (function tick(t){
      const p=Math.min(1,(t-t0)/dur), e=1-Math.pow(1-p,3);
      el.textContent=pre+(target*e).toFixed(dec)+suf;
      if(p<1) requestAnimationFrame(tick);
    })(t0);
  });
},{threshold:.4});
document.querySelectorAll("[data-count]").forEach(el=>cio.observe(el));

/* ---- command palette ---- */
const k = document.createElement("div");
k.className="cmdk"; k.innerHTML =
  `<div class="cmdk-veil"></div>
   <div class="cmdk-box" role="dialog" aria-label="Jump to">
     <input type="text" placeholder="Jump to a service&#8230; (esc to close)" autocomplete="off" spellcheck="false">
     <div class="cmdk-list"></div>
   </div>`;
document.body.appendChild(k);
const kin = k.querySelector("input"), klist = k.querySelector(".cmdk-list");
/* Genaryx is a room in STACK now, so it needs no separate palette entry: it
   used to be appended here because the corridor did not hold it. */
const pages = [{id:"home",name:"Home",plane:"the stack",cat:"start",color:"#E9EFF6",what:"The whole control room",href:"index.html"}].concat(STACK);
/* One label per group, so a stranger reading the list learns what the stack is
   made of rather than fourteen names in a row. The label is the quiet part: a
   small dot in the group's colour and faint type, never a coloured row. */
const CAT_LABEL = Object.fromEntries(CATEGORIES.map(c=>[c.id,c]));
let ksel=0, khits=pages;
function kOpen(){k.classList.add("open");kin.value="";ksel=0;kRender("");setTimeout(()=>kin.focus(),10);}
function kClose(){k.classList.remove("open");}
function kGo(p){ if(!p) return; markDir("fwd"); location.href=root+p.href; }
function kRender(q){
  const ql=q.trim().toLowerCase();
  khits = pages.filter(p=>!ql || (p.name+" "+p.plane+" "+p.what).toLowerCase().includes(ql));
  ksel=Math.min(ksel,Math.max(0,khits.length-1));
  let last=null;
  klist.innerHTML = khits.length ? khits.map((p,i)=>{
    const c=CAT_LABEL[p.cat];
    const head = (p.cat!==last && c)
      ? `<div class="cmdk-cat"><i style="background:${c.color}"></i>${c.label}</div>` : "";
    last=p.cat;
    return head+`<div class="cmdk-item${i===ksel?" sel":""}" data-i="${i}">
       <span class="g" style="background:${p.color}"></span>
       <span class="nm">${p.name}</span><span class="ds">${p.what}</span></div>`;
  }).join("")
    : `<div class="cmdk-empty">Nothing in the stack matches that.</div>`;
}
function kSelect(i){ /* move selection without rebuilding the DOM */
  ksel=i;
  [...klist.querySelectorAll(".cmdk-item")].forEach((el,j)=>el.classList.toggle("sel",j===ksel));
}
/* delegated: hovering moves the selection, one click (or tap) navigates */
klist.addEventListener("pointermove",e=>{
  const it=e.target.closest(".cmdk-item");
  if(it && +it.dataset.i!==ksel) kSelect(+it.dataset.i);
});
klist.addEventListener("click",e=>{
  const it=e.target.closest(".cmdk-item");
  if(it) kGo(khits[+it.dataset.i]);
});
kin&&kin.addEventListener("input",()=>{ksel=0;kRender(kin.value);});
addEventListener("keydown",e=>{
  if((e.metaKey||e.ctrlKey)&&e.key.toLowerCase()==="k"){e.preventDefault();k.classList.contains("open")?kClose():kOpen();}
  else if(e.key==="/" && !k.classList.contains("open")){
    const tag=(document.activeElement&&document.activeElement.tagName)||"";
    if(!/INPUT|TEXTAREA/.test(tag)){e.preventDefault();kOpen();}
  }
  else if(!k.classList.contains("open")) return;
  else if(e.key==="Escape") kClose();
  else if(e.key==="ArrowDown"){e.preventDefault();kSelect(Math.min(khits.length-1,ksel+1));}
  else if(e.key==="ArrowUp"){e.preventDefault();kSelect(Math.max(0,ksel-1));}
  else if(e.key==="Enter") kGo(khits[ksel]);
});
k.querySelector(".cmdk-veil").addEventListener("click",kClose);
document.querySelectorAll("[data-cmdk]").forEach(b=>b.addEventListener("click",kOpen));

/* ---- hero headline: split into words for the rise-in ---- */
(function(){
  if(reduce) return;
  const h1=document.querySelector(".svc-hero h1");
  if(!h1) return;
  h1.classList.remove("rv","d1","d2","d3");
  let wi=0;
  function split(node){
    [...node.childNodes].forEach(ch=>{
      if(ch.nodeType===3){
        const frag=document.createDocumentFragment();
        ch.textContent.split(/(\s+)/).forEach(part=>{
          if(!part) return;
          if(/^\s+$/.test(part)){frag.appendChild(document.createTextNode(part));return;}
          const s=document.createElement("span");
          s.className="w";s.style.setProperty("--wi",wi++);s.textContent=part;
          frag.appendChild(s);
        });
        node.replaceChild(frag,ch);
      }else if(ch.nodeType===1) split(ch);
    });
  }
  split(h1);
  /* insurance: snap words visible even if animation frames never run */
  setTimeout(()=>h1.classList.add("w-done"),2400);
})();

/* ---- card spotlight: track the cursor with an accent glow ---- */
document.addEventListener("pointermove",e=>{
  const c=e.target.closest&&e.target.closest(".card.hover");
  if(!c) return;
  const r=c.getBoundingClientRect();
  c.style.setProperty("--mx",(e.clientX-r.left)+"px");
  c.style.setProperty("--my",(e.clientY-r.top)+"px");
});

/* ---- reading progress hairline ---- */
(function(){
  const bar=document.createElement("div");
  bar.className="progress";bar.setAttribute("aria-hidden","true");
  document.body.appendChild(bar);
  let raf=null;
  function paint(){
    raf=null;
    const max=document.documentElement.scrollHeight-innerHeight;
    bar.style.width=(max>0?Math.min(100,scrollY/max*100):0)+"%";
  }
  addEventListener("scroll",()=>{if(!raf)raf=requestAnimationFrame(paint);},{passive:true});
  paint();
})();

/* ---- horizontal rail: wheel scrolls sideways ----
   The rail no longer snaps at all (see site.css): a snapping container re-snaps
   every programmatic scroll, so it lurched one card at a time, and suspending
   snapping only for the gesture just moved the jolt to the end of it, measured
   at a 163px jump the moment the tail of a swipe ran out. It now stops where it
   was left. */
document.querySelectorAll(".rail").forEach(r=>{
  r.addEventListener("wheel",e=>{
    const dx=Math.abs(e.deltaX), dy=Math.abs(e.deltaY);
    if(!dx && !dy) return;
    /* Both axes are driven here, on purpose. Handing sideways gestures back to
       the browser left them scrolling a snapping container, which resists a
       live trackpad swipe and reads as the rail braking under your fingers,
       while up-and-down felt free because it came through this path. Same path,
       same feel, either way you push it. Preventing the default also keeps a
       sideways swipe from being taken as the back gesture. */
    const before=r.scrollLeft;
    r.scrollLeft += dx>dy ? e.deltaX : e.deltaY;
    /* The gesture is only claimed if the rail actually moved. At either end it
       has nothing left to give, so the page gets the scroll instead of it being
       swallowed, and resting the cursor on a rail that has run out of travel no
       longer makes the page feel stuck. Comparing before and after beats
       comparing against 0 and the max: the container's own padding puts its
       resting start at 4px, not 0, so a threshold here would need a magic
       number and would drift the moment that padding changed. */
    if(r.scrollLeft!==before) e.preventDefault();
  },{passive:false});
});
})();
