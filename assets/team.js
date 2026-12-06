/* IT-RAT - team.js: the person switcher and the media players on team.html.
   Progressive: with no JS the three panels stand one under another and every
   video is a plain link to YouTube. Nothing is requested from a third party
   until a reader presses play. No deps. */
(function(){
"use strict";
const reduce=matchMedia("(prefers-reduced-motion: reduce)").matches;

/* ---- person switcher: tabs over three ordinary sections ---- */
const bar=document.querySelector(".tswitch");
const panels=[...document.querySelectorAll(".tpanel")];
if(bar&&panels.length){
  document.documentElement.classList.add("js-tabs");
  const tabs=[...bar.querySelectorAll("a[data-person]")];
  bar.setAttribute("role","tablist");
  bar.setAttribute("aria-label","People");
  tabs.forEach(a=>{
    const id=a.dataset.person;
    a.setAttribute("role","tab");
    a.id="tab-"+id;
    a.setAttribute("aria-controls",id);
  });
  panels.forEach(p=>{
    p.setAttribute("role","tabpanel");
    p.setAttribute("tabindex","0");
    p.setAttribute("aria-labelledby","tab-"+p.id);
  });
  function show(id,focus){
    if(!panels.some(p=>p.id===id)) id=panels[0].id;
    tabs.forEach(a=>{
      const on=a.dataset.person===id;
      a.setAttribute("aria-selected",on?"true":"false");
      a.tabIndex=on?0:-1;
      if(on&&focus) a.focus();
    });
    panels.forEach(p=>{
      const on=p.id===id;
      p.hidden=!on;
      if(on){
        p.classList.remove("enter");void p.offsetWidth;if(!reduce) p.classList.add("enter");
        /* cards that never met the reveal observer while hidden */
        p.querySelectorAll(".rv").forEach(el=>el.classList.add("in"));
      }
    });
  }
  /* which panel a hash belongs to: a panel id, or anything inside a panel */
  function owner(hash){
    const id=decodeURIComponent((hash||"").replace(/^#/,""));
    if(!id) return null;
    const el=document.getElementById(id);
    if(!el) return null;
    const p=el.closest(".tpanel");
    return p?p.id:null;
  }
  tabs.forEach((a,i)=>{
    a.addEventListener("click",e=>{
      e.preventDefault();
      show(a.dataset.person,false);
      history.replaceState(null,"","#"+a.dataset.person);
    });
    a.addEventListener("keydown",e=>{
      let j=null;
      if(e.key==="ArrowRight") j=(i+1)%tabs.length;
      else if(e.key==="ArrowLeft") j=(i-1+tabs.length)%tabs.length;
      else if(e.key==="Home") j=0;
      else if(e.key==="End") j=tabs.length-1;
      if(j===null) return;
      e.preventDefault();
      show(tabs[j].dataset.person,true);
      history.replaceState(null,"","#"+tabs[j].dataset.person);
    });
  });
  /* links elsewhere on the page that name a person open that tab */
  document.addEventListener("click",e=>{
    const a=e.target.closest('a[href^="#"]');
    if(!a||a.closest(".tswitch")) return;
    const id=owner(a.getAttribute("href"));
    if(id){ show(id,false); }
  });
  addEventListener("hashchange",()=>{const id=owner(location.hash);if(id) show(id,false);});
  show(owner(location.hash)||panels[0].id,false);
  /* a hash that named a panel: land on the switcher, not under the top bar */
  if(owner(location.hash)){
    const land=()=>{
      const target=document.getElementById(decodeURIComponent(location.hash.slice(1)));
      if(!target) return;
      const el=target.classList.contains("tpanel")?bar:target;
      scrollTo({top:el.getBoundingClientRect().top+scrollY-(el===bar?56:140),behavior:"instant"});
    };
    if(document.readyState==="complete") setTimeout(land,0); else addEventListener("load",()=>setTimeout(land,0),{once:true});
  }
}

/* ---- playlists: a stage and a list; the stage is a drawn poster until play ---- */
document.querySelectorAll(".plist").forEach(pl=>{
  const stage=pl.querySelector(".pstage");
  const items=[...pl.querySelectorAll(".pitem")];
  if(!stage||!items.length) return;
  function select(it,play){
    items.forEach(x=>x.setAttribute("aria-current",x===it?"true":"false"));
    const id=it.dataset.yt;
    stage.querySelector(".pt-k").textContent=it.dataset.k||"";
    stage.querySelector(".pt-t").textContent=it.dataset.t||it.textContent.trim();
    const link=stage.querySelector("a.pplay");
    link.href="https://www.youtube.com/watch?v="+id;
    link.dataset.yt=id;
    link.setAttribute("aria-label","Play: "+(it.dataset.t||""));
    const old=stage.querySelector("iframe");
    if(old) old.remove();
    stage.classList.remove("playing");
    if(play) load(id,it.dataset.t||"");
  }
  function load(id,title){
    const f=document.createElement("iframe");
    f.src="https://www.youtube-nocookie.com/embed/"+encodeURIComponent(id)+(reduce?"":"?autoplay=1");
    f.title=title||"Video";
    f.allow="autoplay; encrypted-media; picture-in-picture";
    f.allowFullscreen=true;
    f.loading="lazy";
    stage.appendChild(f);
    stage.classList.add("playing");
  }
  stage.querySelector("a.pplay").addEventListener("click",e=>{
    e.preventDefault();
    const cur=items.find(x=>x.getAttribute("aria-current")==="true")||items[0];
    load(cur.dataset.yt,cur.dataset.t||"");
  });
  items.forEach(it=>{
    const a=it.querySelector("a");
    a.addEventListener("click",e=>{e.preventDefault();select(it,true);});
  });
  select(items[0],false);
});

/* ---- schematics: still under reduced motion ---- */
if(reduce) document.querySelectorAll("svg.anim").forEach(s=>{try{s.pauseAnimations();s.setCurrentTime(2);}catch(_){}});
})();
