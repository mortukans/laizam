/* LAIŽAM! prototype — state, helpers, actions */
const LANGS=["lv","en","ru"];
const fresh=()=>({lang:"lv",theme:"light",mode:"splash",ob:0,tab:"discover",stack:[],cities:["riga"],interests:[],when:null,budget:null,loc:null,radius:25,
f:{when:"any",date:null,cities:["riga"],cats:[],price:"all",unk:true,kids:false,out:false},ft:"f",
x:{q:"",when:"any",date:null,cities:[],cats:[],price:"all",unk:true,kids:false,out:false,sort:"best",view:"list",pin:null,on:false,focus:false},recent:[],
seen:{},st:{},hist:[],front:null,toast:null,offline:false,loading:false,burst:null,
pv:"cal",pf:"all",sel:null,mo:0,sub:{step:0,f:{cat:"",ptype:"",tba:false,allday:false,rights:false,img:null,focus:50},err:{},pv:"card"},
subs:[{title:"Adventes koncerts baznīcā",st:"stPub"},{title:"Ziemas tirdziņš pagalmā",st:"stFix",why:"fixReason"},{title:"Jaungada ballīte",st:"stRej",why:"rejReason"}],
notif:{perm:null,n1:false,n2:false,n3:false,n4:false},signed:false,dt:false,rm:false,pw:393,dusk:"auto",fan:false,snd:true,flow:null,more:false,how:0});
let S=fresh();
const li=()=>LANGS.indexOf(S.lang);
function t(k,v){let s=T[k]?T[k][li()]:k;if(v)for(const p in v)s=s.replace("{"+p+"}",v[p]);return s;}
const cat=id=>CATS[id][li()],cityN=id=>CITIES[id][0];
const esc=s=>String(s==null?"":s).replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const $=s=>document.querySelector(s);
/* dates: prototype uses device-local time; production must compute in Europe/Riga */
const NOW=new Date(),D0=new Date(NOW.getFullYear(),NOW.getMonth(),NOW.getDate());
const day=n=>new Date(D0.getFullYear(),D0.getMonth(),D0.getDate()+n);
const dow=d=>(d.getDay()+6)%7; /* 0 = Monday */
const resolve=d=>typeof d==="number"?day(d):day(7-dow(D0)+(+d.slice(2)));
const dk=d=>d.getFullYear()+"-"+(d.getMonth()+1)+"-"+d.getDate();
const diff=d=>Math.round((d-D0)/864e5);
EVENTS.forEach(e=>{e.ses.forEach(s=>{s.date=resolve(s.d);if(s.until!=null)s.to=day(s.until);});if(e.was!=null)e.wasDate=day(e.was);});
const EV=id=>EVENTS.find(e=>e.id===id);
const WD=["Svētdien","Pirmdien","Otrdien","Trešdien","Ceturtdien","Piektdien","Sestdien"],MOL=["janvārī","februārī","martā","aprīlī","maijā","jūnijā","jūlijā","augustā","septembrī","oktobrī","novembrī","decembrī"],MOS=["janv.","febr.","mar.","apr.","mai.","jūn.","jūl.","aug.","sept.","okt.","nov.","dec."],MON=["Janvāris","Februāris","Marts","Aprīlis","Maijs","Jūnijs","Jūlijs","Augusts","Septembris","Oktobris","Novembris","Decembris"];
const DOWH={lv:["P","O","T","C","Pk","S","Sv"],en:["Mo","Tu","We","Th","Fr","Sa","Su"],ru:["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]};
const cap=s=>s.charAt(0).toUpperCase()+s.slice(1),LOC={en:"en-US",ru:"ru-RU"};
function fmtLong(d){if(S.lang==="lv")return WD[d.getDay()]+", "+d.getDate()+". "+MOL[d.getMonth()];return cap(d.toLocaleDateString(LOC[S.lang],S.lang==="en"?{weekday:"long",month:"short",day:"numeric"}:{weekday:"long",day:"numeric",month:"long"}));}
function fmtShort(d){if(S.lang==="lv")return d.getDate()+". "+MOS[d.getMonth()];return d.toLocaleDateString(LOC[S.lang],{day:"numeric",month:"short"});}
function monthTitle(d){if(S.lang==="lv")return MON[d.getMonth()]+" "+d.getFullYear();return cap(d.toLocaleDateString(LOC[S.lang],{month:"long",year:"numeric"}));}
const relDay=d=>{const n=diff(d);return n===0?t("today"):n===1?t("tomorrow"):fmtLong(d);};
const sesOf=(e,id)=>e.ses.find(s=>s.id===id);
const nextSes=e=>e.ses.find(s=>(s.to||s.date)>=D0)||e.ses[0];
const planSes=e=>{const p=S.st[e.id];return (p&&p.sess&&sesOf(e,p.sess))||nextSes(e);};
const sesDate=s=>s.to?fmtShort(s.date)+" – "+fmtShort(s.to):relDay(s.date);
function sesTime(s){return s.prec==="exact"?s.t+(s.end?"–"+s.end:""):s.prec==="all_day"?t("allDay"):null;}
function timeHtml(s,e){const x=sesTime(s);let h=x?"<span>"+x+"</span>":'<span class="muted">'+t("timeUnknown")+"</span>";if(e&&e.ses.length>1&&!(S.st[e.id]&&S.st[e.id].sess))h+='<span class="pill line">'+t("sessions",{n:e.ses.length})+"</span>";return h;}
function priceTxt(e){const p=e.price;return p.type==="free"?t("free"):p.type==="fixed"?p.min+" €":p.type==="from"?t("from")+" "+p.min+" €":p.type==="range"?p.min+"–"+p.max+" €":t("priceUnknown");}
const pricePill=e=>'<span class="pill '+(e.price.type==="free"?"free":e.price.type==="unknown"?"line":"")+'">'+priceTxt(e)+"</span>";
const status=e=>e.status||"scheduled";
const isTonight=e=>{const s=nextSes(e);return diff(s.date)===0&&s.prec==="exact"&&s.t>="17:00";};
/* filters */
function range(f){const w=f.when,sun=day(6-dow(D0));if(w==="today")return[D0,D0];if(w==="tomorrow")return[day(1),day(1)];if(w==="dayafter")return[day(2),day(2)];if(w==="week")return[D0,sun];if(w==="weekend")return[dow(D0)>=5?D0:day(5-dow(D0)),sun];if(w==="nextweek")return[day(7-dow(D0)),day(13-dow(D0))];if(w==="month")return[D0,new Date(D0.getFullYear(),D0.getMonth()+1,0)];if(w==="30")return[D0,day(30)];if(w==="date"&&f.date)return[f.date,f.date];return null;}
const norm=s=>s.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g,"").replace(/z/g,"s");
function hay(e){return norm([e.title,cityN(e.city),e.venue,e.sub||""].concat(e.cats.map(c=>CATS[c].join(" "))).join(" "));}
function matches(e,f,o){o=o||{};if(status(e)==="cancelled"&&!o.all)return false;if(f.cities.length&&f.cities.indexOf(e.city)<0)return false;if(f.cats.length&&!e.cats.some(c=>f.cats.indexOf(c)>=0))return false;
const p=e.price;if(f.price==="free"&&p.type!=="free")return false;if(f.price!=="all"&&f.price!=="free"){if(p.type==="unknown"){if(!f.unk)return false;}else if(p.type!=="free"&&p.min>+f.price)return false;}
if(f.kids&&!e.kids)return false;if(f.out&&!e.out)return false;const r=range(f);if(r&&!e.ses.some(s=>s.date<=r[1]&&(s.to||s.date)>=r[0]))return false;
if(f.q){const h=hay(e);if(!norm(f.q).split(/\s+/).filter(Boolean).every(w=>h.indexOf(w)>=0))return false;}return true;}
const score=e=>e.cats.filter(c=>S.interests.indexOf(c)>=0).length;
const byBest=(a,b)=>score(b)-score(a)||nextSes(a).date-nextSes(b).date;
function deck(){const l=EVENTS.filter(e=>matches(e,S.f)&&!S.seen[e.id]&&!S.st[e.id]).sort(byBest);if(S.front){const i=l.findIndex(e=>e.id===S.front);if(i>0)l.unshift(l.splice(i,1)[0]);}return l;}
function exList(){const l=EVENTS.filter(e=>matches(e,S.x));const so=S.x.sort;if(so==="soon")l.sort((a,b)=>nextSes(a).date-nextSes(b).date);else if(so==="cheap")l.sort((a,b)=>(a.price.type==="unknown"?1e6:a.price.min||0)-(b.price.type==="unknown"?1e6:b.price.min||0));else l.sort(byBest);return l;}
function plans(){return EVENTS.filter(e=>S.st[e.id]&&(S.pf==="all"||S.st[e.id].s===S.pf)).sort((a,b)=>planSes(a).date-planSes(b).date);}
const mins=x=>+x.slice(0,2)*60+ +x.slice(3);
function conflict(e,list){const a=planSes(e);if(S.st[e.id].s!=="g"||a.prec!=="exact")return null;let r=null;list.forEach(o=>{if(o===e||S.st[o.id].s!=="g")return;const b=planSes(o);if(b.prec!=="exact"||dk(a.date)!==dk(b.date))return;if(a.end&&b.end){if(mins(a.t)<mins(b.end)&&mins(b.t)<mins(a.end))r="overlap";}else if(Math.abs(mins(a.t)-mins(b.t))<180&&!r)r="maybeOverlap";});return r;}
const fLabel=f=>(f.cities.length?f.cities.map(cityN).join(", "):t("allLatvia"))+" · "+whenLabel(f);
const WHENS=[["any","anytime"],["today","today"],["tomorrow","tomorrow"],["dayafter","dayafter"],["week","thisWeek"],["weekend","weekend"],["nextweek","nextWeek"],["month","thisMonth"],["30","next30"]];
function whenLabel(f){if(f.when==="date"&&f.date)return fmtShort(f.date);const w=WHENS.find(w=>w[0]===f.when);return t(w?w[1]:"anytime");}
const tog=(a,v)=>{const i=a.indexOf(v);i<0?a.push(v):a.splice(i,1);};
/* navigation + toast */
function push(o){S.toast=null;S.stack.push(o);S._anim=true;render();}
function pop(n){for(let i=0;i<(n||1);i++)S.stack.pop();render();}
const topL=()=>S.stack[S.stack.length-1];
let toastT=null,undoFn=null;
function toast(msg,undo,icon){S.toast={msg,icon:icon||"check",undo:!!undo};undoFn=undo||null;clearTimeout(toastT);toastT=setTimeout(()=>{S.toast=null;const e=$(".toast");if(e)e.remove();},4200);}
function burst(n){S.burst=n;setTimeout(()=>{S.burst=null;const b=$(".burst");if(b)b.remove();},900);}
/* plan status */
function interested(id,quiet){if(S.st[id]){toast(t("toastAlready"));return;}S.st[id]={s:"i",sess:null};if(!quiet)toast(t("toastSaved"),()=>{delete S.st[id];toast(t("toastUndone"),null,"undo");render();},"heart");}
function going(id,sess){const e=EV(id);if(e.ses.length>1&&!sess){push({k:"sheet",t:"sess",id});return;}S.st[id]={s:"g",sess:sess||e.ses[0].id};burst("going_check");toast(t("toastGoing"),null,"check");}
function unplan(id){const prev=S.st[id];delete S.st[id];toast(t("toastRemoved"),()=>{S.st[id]=prev;toast(t("toastUndone"),null,"undo");render();},"trash");}
function swipe(dir){const d=deck()[0];if(!d)return;S.front=null;if(dir==="r"){S.st[d.id]={s:"i",sess:null};S.hist.push({id:d.id,a:"i"});burst("like_burst");toast(t("toastSaved"),null,"heart");}else{S.seen[d.id]=1;S.hist.push({id:d.id,a:"k"});}render();}
function undoSwipe(){const h=S.hist.pop();if(!h)return;if(h.a==="i")delete S.st[h.id];else delete S.seen[h.id];S.front=h.id;toast(t("toastUndone"),null,"undo");render();}
function fly(dir){const c=$(".tk.cur");if(!c||S.rm){swipe(dir);return;}c.style.transition="transform .28s ease-in";c.style.transform="translateX("+(dir==="r"?520:-520)+"px) rotate("+(dir==="r"?18:-18)+"deg)";const st=c.querySelector(dir==="r"?".stamp.i":".stamp.k");if(st)st.style.opacity=1;setTimeout(()=>swipe(dir),240);}
/* submit form validation */
const SUBSTEPS=6;
function subCheck(step){const f=S.sub.f,e={};const req=k=>{if(!f[k]||!String(f[k]).trim())e[k]="errReq";};
if(step===1){req("name");req("short");req("cat");}if(step===2){req("date");if(!f.tba&&!f.allday)req("time");}if(step===3){req("venue");req("city");}
if(step===4){req("ptype");if(f.ptype==="paid")req("pfrom");if(f.url&&!/^https?:\/\/\S+\.\S+/.test(f.url))e.url="errUrl";}
if(step===5){if(!f.img)e.img="sNoImg";else if(!f.rights)e.rights="errRights";}
if(step===6){req("org");if(!f.email)e.email="errReq";else if(!/^\S+@\S+\.\S+$/.test(f.email))e.email="errEmail";}
S.sub.err=e;return !Object.keys(e).length;}
function subEvent(){const f=S.sub.f;return {id:"sub",title:f.name||t("sName"),short:f.short||"",desc:f.short||"",cats:[f.cat||"other"],city:f.city||"riga",venue:f.venue||t("sVenue"),addr:f.addr||"",geo:0,ses:[{id:"s1",date:f.date?new Date(f.date+"T00:00"):D0,t:f.tba||f.allday?null:f.time,end:f.end||null,prec:f.tba?"tba":f.allday?"all_day":"exact"}],price:f.ptype==="free"?{type:"free"}:f.ptype==="paid"?{type:"from",min:+f.pfrom||0}:{type:"unknown"},org:f.org||"",ver:null,img:f.img,focus:f.focus};}
const DEMO_IMG=()=>"data:image/svg+xml;utf8,"+encodeURIComponent(poster({title:"DEMO",art:{ar:"p",bg:"#5B3DF5",fg:"#FFF7EC",ac:"#FFD23F",m:"sun",pt:["TAVS","PASĀKUMS"]}}));
/* actions */
const ACT={
lang(v){S.lang=v;document.documentElement.lang=v;},theme(v){S.theme=v;},
obNext(){if(S.ob>=6){S.mode="app";S.f.cities=S.cities.slice();}else S.ob++;S._anim=true;},obBack(){S.ob=Math.max(0,S.ob-1);},obSkip(){ACT.obNext();},
how(){push({k:"sheet",t:"how"});return 1;},
city(v){if(v==="all")S.cities=[];else tog(S.cities,v);},
locAsk(){push({k:"sheet",t:"loc"});return 1;},locYes(){S.loc="granted";S.stack.pop();},locNo(){S.loc="denied";S.stack.pop();},radius(v){S.radius=+v;},
interest(v){tog(S.interests,v);},intAll(){S.interests=S.interests.length===Object.keys(CATS).length?[]:Object.keys(CATS);},
when(v){S.when=S.when===v?null:v;},budget(v){S.budget=S.budget===v?null:v;},
tab(v){S.tab=v;S.stack=[];if(v==="plans"&&!S.sel)S.sel=dk(D0);},
swipeR(){fly("r");return 1;},swipeL(){fly("l");return 1;},undoSwipe(){undoSwipe();return 1;},
open(v){S.more=false;push({k:"detail",id:v});return 1;},pop(){pop();return 1;},
quick(v){const f=S.f;if(v==="free")f.price=f.price==="free"?"all":"free";else if(v==="kids")f.kids=!f.kids;else if(CATS[v])tog(f.cats,v);else f.when=f.when===v?"any":v;},
filters(v){S.ft=v||"f";push({k:"sheet",t:"filters"});return 1;},
fWhen(v){const f=S[S.ft];f.when=v;if(v!=="date")f.date=null;},fDate(v){const f=S[S.ft];f.when="date";f.date=new Date(+v);},
fCity(v){const f=S[S.ft];if(v==="all")f.cities=[];else tog(f.cities,v);},fCat(v){tog(S[S.ft].cats,v);},fPrice(v){S[S.ft].price=v;},fTog(v){const f=S[S.ft];f[v]=!f[v];},
fReset(){Object.assign(S[S.ft],{when:"any",date:null,cities:[],cats:[],price:"all",unk:true,kids:false,out:false});},
fApply(){S.stack.pop();if(S.ft==="x")S.x.on=true;},
widen(){const f=S.f;(f.cities.slice()).forEach(c=>(NEAR[c]||[]).forEach(n=>{if(f.cities.indexOf(n)<0)f.cities.push(n);}));if(!deck().length)f.cities=[];},
allLv(){S.f.cities=[];},anyDate(){S.f.when="any";S.f.date=null;},resetF(){S.ft="f";ACT.fReset();},
retry(){S.loading=true;render();setTimeout(()=>{S.loading=false;S.offline=false;if(S.st.e13)toast(t("cancelledSaved"),null,"warn");render();},1100);return 1;},
like(v){interested(v);},going(v){if(topL()&&topL().t==="status")S.stack.pop();going(v);},
sess(v){const tp=topL(),id=tp.id;if(tp.k==="sheet")S.stack.pop();going(id,v);},
status(v){push({k:"sheet",t:"status",id:v});return 1;},
backToI(v){S.st[v]={s:"i",sess:null};S.stack.pop();},unplan(v){if(topL()&&topL().k==="sheet")S.stack.pop();unplan(v);},
changeSess(v){S.stack.pop();push({k:"sheet",t:"sess",id:v});return 1;},
ext(v){push({k:"sheet",t:"ext",id:v});return 1;},report(v){push({k:"sheet",t:"report",id:v});return 1;},repPick(v){topL().pick=v;},repSend(){S.stack.pop();toast(t("repThanks"));},
share(v){push({k:"sheet",t:"share",id:v});return 1;},copy(){S.stack.pop();try{navigator.clipboard.writeText("https://laizam.example/e/demo").catch(()=>{});}catch(e){}toast(t("linkCopied"));},
calx(v){push({k:"sheet",t:"calx",id:v});return 1;},calAdd(){S.stack.pop();toast(t("calAdded"),null,"cal");},
poster(v){push({k:"poster",id:v});return 1;},more(){S.more=!S.more;},
pv(v){S.pv=v;},pf(v){S.pf=v;},sel(v){S.sel=v;},mo(v){S.mo+=+v;},
xq(v){S.x.q=T[v]?t(v):v;S.x.on=true;S.x.focus=false;if(S.recent.indexOf(S.x.q)<0)S.recent.unshift(S.x.q);},
xPreset(v){ACT.xClear();if(v==="sug1"){S.x.cats=["music"];S.x.cities=["riga"];}else if(v==="sug3")S.x.kids=true;else if(v==="tonight")S.x.when="today";else if(v==="free")S.x.price="free";else if(v==="weekend")S.x.when="weekend";else if(v==="sug2")S.x.q=t("sug2");S.x.on=true;S.x.focus=false;},
xCat(v){push({k:"cat",id:v});return 1;},xFocus(){if(S.x.focus||S.x.on)return 1;S.x.focus=true;},xGo(){S.x.on=true;S.x.focus=false;if(S.x.q&&S.recent.indexOf(S.x.q)<0)S.recent.unshift(S.x.q);},
xClear(){Object.assign(S.x,{q:"",when:"any",date:null,cities:[],cats:[],price:"all",kids:false,out:false,on:false,focus:false,pin:null,view:"list"});},
xView(v){S.x.view=v;S.x.pin=null;},xPin(v){S.x.pin=v;},xSort(){push({k:"sheet",t:"sort"});return 1;},sortBy(v){S.x.sort=v;S.stack.pop();},clearRecent(){S.recent=[];},
swipeCat(v){S.f.cats=[v];S.tab="discover";S.stack=[];},
pfp(v){push({k:"pf",p:v});return 1;},
notif(v){if(!S.notif[v]&&S.notif.perm!=="granted"){push({k:"sheet",t:"notif",n:v});return 1;}S.notif[v]=!S.notif[v];},notifYes(){const n=topL().n;S.notif.perm="granted";S.notif[n]=true;S.stack.pop();},
sign(){S.signed=!S.signed;},dt(){S.dt=!S.dt;},rm(){S.rm=!S.rm;},
prReset(){S.seen={};S.hist=[];toast(t("done"));},prDelete(){push({k:"sheet",t:"confirm"});return 1;},delYes(){const l=S.lang;S=fresh();S.lang=l;S.mode="app";toast(t("done"));},
faq(v){topL().open=topL().open===v?null:v;},fbSend(){S.stack.pop();toast(t("repThanks"));},
subStart(){S.sub.step=0;S.sub.err={};push({k:"sub"});return 1;},
subNext(){const s=S.sub;if(s.step>0&&s.step<=SUBSTEPS&&!subCheck(s.step)){render();const b=$(".fld.bad .inp,.fld.bad button");if(b){b.focus();b.scrollIntoView({block:"center"});}return 1;}s.step++;S._anim=true;},
subBack(){if(S.sub.step===0||S.sub.step===8){S.stack.pop();}else{S.sub.step--;S.sub.err={};}},
subEdit(v){S.sub.step=+v;},subSet(v){const p=v.split("=");S.sub.f[p[0]]=p[1];delete S.sub.err[p[0]];},subTog(v){S.sub.f[v]=!S.sub.f[v];if(v==="tba"&&S.sub.f.tba)S.sub.f.allday=false;if(v==="allday"&&S.sub.f.allday)S.sub.f.tba=false;delete S.sub.err[v];if(v==="tba"||v==="allday")delete S.sub.err.time;},
subDemo(){S.sub.f.img=DEMO_IMG();delete S.sub.err.img;},subPv(v){S.sub.pv=v;},
subSend(){S.subs.unshift({title:S.sub.f.name,st:"stReview"});S.sub.step=8;burst("submit_success");},
subDraft(){S.subs.unshift({title:S.sub.f.name||t("stDraft"),st:"stDraft"});S.stack.pop();toast(t("draftSaved"));},
subs(){S.stack=[{k:"pf",p:"subs"}];S.tab="profile";},
v2(v){push({k:"v2",p:v});return 1;},
toastUndo(){const f=undoFn;S.toast=null;if(f)f();},
panel(){$("#panel").classList.toggle("open");return 1;},
pw(v){S.pw=+v;},offline(){S.offline=!S.offline;},
loadDemo(){S.loading=true;render();setTimeout(()=>{S.loading=false;render();},1600);return 1;},
flow(v){startFlow(+v);return 1;},restart(){const k={lang:S.lang,theme:S.theme,pw:S.pw,dusk:S.dusk,snd:S.snd};S=fresh();Object.assign(S,k);}
};
function startFlow(n){const keep={lang:S.lang,theme:S.theme,pw:S.pw,dt:S.dt,rm:S.rm,dusk:S.dusk,snd:S.snd};S=fresh();Object.assign(S,keep);S.flow=n;if(n!==1)S.mode="app";
if(n===4)S.tab="explore";if(n===5)S.stack=[{k:"detail",id:"e03"}];if(n===7||n===10)S.tab="profile";
if(n===8){S.st={e02:{s:"i",sess:null},e04:{s:"g",sess:"s1"},e07:{s:"g",sess:"s1"},e01:{s:"g",sess:"s1"}};S.tab="plans";S.sel=dk(D0);}
if(n===9){S.st={e13:{s:"i",sess:null},e04:{s:"g",sess:"s1"}};S.offline=true;}
$("#panel").classList.remove("open");render();if(n===1)bootSplash();}
function bootSplash(){setTimeout(()=>{if(S.mode==="splash"){S.mode="ob";S.ob=0;S._anim=true;render();}},S.rm?300:1250);}
document.addEventListener("click",ev=>{const el=ev.target.closest("[data-a]");if(!el||el.disabled)return;if(window.__drag)return;const a=el.dataset.a,v=el.dataset.v;if(!ACT[a])return;const skip=ACT[a](v);if(!skip)render();});
document.addEventListener("input",ev=>{const el=ev.target;if(el.dataset.i){S.sub.f[el.dataset.i]=el.value;if(el.dataset.i==="focus"){const c=$("#crop");if(c)c.style.objectPosition="50% "+el.value+"%";}}
if(el.id==="q"){S.x.q=el.value;S.x.on=!!el.value;clearTimeout(window.__db);window.__db=setTimeout(()=>{const r=$("#res");if(r)r.innerHTML=exBody();mountLot();},180);}
if(el.id==="cq"){const q=norm(el.value);document.querySelectorAll("[data-cn]").forEach(c=>{c.style.display=c.dataset.cn.indexOf(q)>=0?"":"none";});}});
document.addEventListener("change",ev=>{const el=ev.target;if(el.id==="file"&&el.files[0]){const r=new FileReader();r.onload=()=>{S.sub.f.img=r.result;delete S.sub.err.img;render();};r.readAsDataURL(el.files[0]);}});
document.addEventListener("keydown",ev=>{if(ev.target.id==="q"&&ev.key==="Enter"){ACT.xGo();render();}});
/* deck drag: 1:1 with the finger, threshold 96px, tap opens detail */
function bindDeck(){const c=$(".tk.cur");if(!c)return;let sx=0,sy=0,dx=0,on=false,moved=false;const si=c.querySelector(".stamp.i"),sk=c.querySelector(".stamp.k");
c.addEventListener("pointerdown",e=>{on=true;moved=false;sx=e.clientX;sy=e.clientY;dx=0;c.style.transition="none";c.setPointerCapture(e.pointerId);});
c.addEventListener("pointermove",e=>{if(!on)return;dx=e.clientX-sx;if(Math.abs(dx)>8)moved=true;if(!moved)return;c.style.transform="translate("+dx+"px,"+(e.clientY-sy)*.25+"px) rotate("+dx*.05+"deg)";si.style.opacity=Math.max(0,Math.min(1,dx/90));sk.style.opacity=Math.max(0,Math.min(1,-dx/90));});
const end=()=>{if(!on)return;on=false;if(!moved){const id=c.dataset.id;setTimeout(()=>{S.more=false;push({k:"detail",id});},0);return;}window.__drag=true;setTimeout(()=>{window.__drag=false;},60);if(Math.abs(dx)>96){fly(dx>0?"r":"l");}else{c.style.transition="transform .3s cubic-bezier(.2,.9,.3,1.2)";c.style.transform="";si.style.opacity=0;sk.style.opacity=0;}};
c.addEventListener("pointerup",end);c.addEventListener("pointercancel",()=>{on=false;c.style.transform="";});
c.addEventListener("keydown",e=>{if(e.key==="ArrowRight")fly("r");if(e.key==="ArrowLeft")fly("l");if(e.key==="Enter")push({k:"detail",id:c.dataset.id});});}
/* lottie */
function lot(n,w,loop){return '<div class="lot" data-lot="'+n+'" data-loop="'+(loop?1:0)+'" style="width:'+w+'px;height:'+Math.round(w*LOT[n].h/LOT[n].w)+'px" aria-hidden="true"></div>';}
function mountLot(){document.querySelectorAll(".lot:not([data-m])").forEach(el=>{el.dataset.m=1;if(!window.lottie){el.innerHTML='<div style="height:100%;display:flex;align-items:center;justify-content:center;color:var(--brand)">'+ic("tick",56)+"</div>";return;}const loop=el.dataset.loop==="1";const an=lottie.loadAnimation({container:el,renderer:"svg",loop:loop&&!S.rm,autoplay:!S.rm,animationData:JSON.parse(JSON.stringify(LOT[el.dataset.lot]))});if(S.rm)an.goToAndStop(loop?Math.round(an.totalFrames/2):an.totalFrames-1,true);});}
function render(){const ph=$("#phone");const sc={};ph.querySelectorAll("[data-sk]").forEach(e=>{sc[e.dataset.sk]=e.scrollTop;});const hsc={};ph.querySelectorAll("[data-hk]").forEach(e=>{hsc[e.dataset.hk]=e.scrollLeft;});
ph.dataset.theme=S.theme;ph.style.setProperty("--dt",S.dt?1.3:1);ph.style.setProperty("--pw",S.pw+"px");ph.classList.toggle("rm",S.rm);ph.classList.toggle("dtx",S.dt);
ph.innerHTML=view();ph.querySelectorAll("[data-sk]").forEach(e=>{if(sc[e.dataset.sk])e.scrollTop=sc[e.dataset.sk];});ph.querySelectorAll("[data-hk]").forEach(e=>{if(hsc[e.dataset.hk])e.scrollLeft=hsc[e.dataset.hk];});
S._anim=false;mountLot();bindDeck();if(S.mode==="app"&&S.tab==="explore"&&S.x.focus&&!S.stack.length){const q=$("#q");if(q&&document.activeElement!==q){q.focus();try{q.setSelectionRange(q.value.length,q.value.length);}catch(e){}}}const p=$("#panel");if(p&&window.panelHtml)p.innerHTML=panelHtml();}
