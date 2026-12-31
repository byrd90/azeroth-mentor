(function(){
  // WoW Forever classes and in-game colours; one is picked at random per visit and kept while browsing (the addon's accent is your class colour).
  var C=[["Warrior","#C69B6D"],["Paladin","#F48CBA"],["Hunter","#AAD372"],["Rogue","#FFF468"],["Priest","#FFFFFF"],["Shaman","#0070DD"],["Mage","#3FC7EB"],["Warlock","#8788EE"],["Druid","#FF7C0A"]];
  function lum(h){var n=parseInt(h.slice(1),16),r=n>>16,g=n>>8&255,b=n&255;function f(c){c/=255;return c<=.03928?c/12.92:Math.pow((c+.055)/1.055,2.4)}return .2126*f(r)+.7152*f(g)+.0722*f(b)}
  function mix(h,t){var n=parseInt(h.slice(1),16),r=n>>16,g=n>>8&255,b=n&255;function m(c){return Math.round(c+(255-c)*t)}return "rgb("+m(r)+","+m(g)+","+m(b)+")"}
  function get(){try{return sessionStorage.getItem("b90class")}catch(e){return null}}
  function put(v){try{sessionStorage.setItem("b90class",v)}catch(e){}}
  function idx(n){for(var i=0;i<C.length;i++)if(C[i][0]===n)return i;return -1}
  function apply(i){var c=C[i],s=document.documentElement.style;
    s.setProperty("--acc",c[1]);s.setProperty("--on",lum(c[1])>.28?"#111318":"#ffffff");s.setProperty("--acct",lum(c[1])<.2?mix(c[1],.35):c[1]);
    var m=document.getElementById("me");if(m){m.querySelector(".nm").textContent=c[0];m.title=c[0]+" colour. Click for another class."}}
  function roll(){var j=idx(get()),k;do{k=Math.floor(Math.random()*C.length)}while(k===j);put(C[k][0]);apply(k)}
  var i=idx(get());if(i<0){i=Math.floor(Math.random()*C.length);put(C[i][0])}apply(i);
  document.addEventListener("DOMContentLoaded",function(){apply(idx(get()));
    fetch("/api/stats").then(function(r){return r.ok?r.json():{}}).then(function(d){if(/^\d+\.\d+\.\d+$/.test(d.version||""))document.querySelectorAll("[data-ver]").forEach(function(e){e.textContent=d.version})}).catch(function(){});      // the version on CurseForge
    ["roll","me"].forEach(function(id){var b=document.getElementById(id);if(b)b.addEventListener("click",roll)});});
})();
