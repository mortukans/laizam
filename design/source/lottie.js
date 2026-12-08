/* LAIŽAM! Lottie animations — generated as Bodymovin JSON (shape layers only, 60 fps).
   Fill/stroke items are named by colour role (brand, ink, go, sun, card, line, ink2) so they can be re-themed with dynamic properties. */
const hex=h=>[1,3,5].map(i=>+(parseInt(h.slice(i,i+2),16)/255).toFixed(3)).concat(1);
const C={brand:hex('#FF5A1F'),ink:hex('#1A1333'),go:hex('#5B3DF5'),sun:hex('#FFD23F'),card:hex('#FFFFFF'),line:hex('#EADFCF'),ink2:hex('#5E5873')};
const K=v=>({a:0,k:v});
const A=kf=>({a:1,k:kf.map(([t,s],n)=>n<kf.length-1?{t,s:[].concat(s),i:{x:[.2],y:[1]},o:{x:[.4],y:[0]}}:{t,s:[].concat(s)})});
const tr=(o={})=>({ty:'tr',p:o.p||K([0,0]),a:K([0,0]),s:o.s||K([100,100]),r:o.r||K(0),o:o.o||K(100)});
const fill=c=>({ty:'fl',nm:c,c:K(C[c]),o:K(100),r:1});
const stroke=(c,w)=>({ty:'st',nm:c,c:K(C[c]),o:K(100),w:K(w),lc:2,lj:2});
const path=(v,closed,i,o)=>({ty:'sh',ks:K({i:i||v.map(()=>[0,0]),o:o||v.map(()=>[0,0]),v,c:!!closed})});
const el=(p,s)=>({ty:'el',p:K(p),s:Array.isArray(s)?K(s):s});
const rc=(p,s,r)=>({ty:'rc',p:K(p),s:K(s),r:K(r||0)});
const trim=(e,s)=>({ty:'tm',s:s||K(0),e,o:K(0),m:1});
const gr=(nm,...it)=>({ty:'gr',nm,it:it[it.length-1].ty==='tr'?it:it.concat(tr())});
const ly=(nm,shapes,ks={})=>({ddd:0,ty:4,nm,sr:1,ks:{o:ks.o||K(100),r:ks.r||K(0),p:ks.p||K([0,0,0]),a:K([0,0,0]),s:ks.s||K([100,100,100])},ao:0,shapes,ip:0,st:0,bm:0});
const comp=(nm,w,h,op,layers)=>({v:'5.9.0',fr:60,ip:0,op,w,h,nm,ddd:0,assets:[],layers:layers.map((l,i)=>Object.assign({},l,{ind:i+1,op}))});
const pop=(a,b,c)=>A([[a,[0,0,100]],[b,[126,126,100]],[c,[100,100,100]]]);
const HEART=k=>path([[0,28*k],[0,-14*k]],true,[[40*k,-28*k],[-30*k,-20*k]],[[-40*k,-28*k],[30*k,-20*k]]);
const TICK=k=>path([[-24*k,-4*k],[-6*k,14*k],[26*k,-16*k]]);
const rays=(n,r1,r2,c,w,t0)=>Array.from({length:n},(_,i)=>gr('ray'+i,path([[0,-r1],[0,-r2]]),trim(A([[t0,0],[t0+12,100]]),A([[t0+4,0],[t0+22,100]])),stroke(c,w),tr({r:K(i*360/n)})));

const LOT={
logo_tick:comp('logo_tick',200,200,60,[
 ly('dot',[gr('dot',el([0,0],[26,26]),fill('ink'))],{p:K([152,152,0]),s:pop(22,32,42)}),
 ly('tick',[gr('tick',TICK(2),trim(A([[4,0],[26,100]])),stroke('brand',22))],{p:K([96,104,0]),s:A([[0,[80,80,100]],[26,[108,108,100]],[38,[100,100,100]]])})]),
like_burst:comp('like_burst',240,240,45,[
 ly('heart',[gr('heart',HEART(1.6),fill('brand'),stroke('ink',6))],{p:K([120,124,0]),s:A([[0,[0,0,100]],[14,[128,128,100]],[22,[94,94,100]],[30,[100,100,100]]])}),
 ly('rays',rays(8,74,104,'ink',7,8),{p:K([120,120,0])}),
 ly('ring',[gr('ring',el([0,0],A([[6,[40,40]],[30,[212,212]]])),stroke('sun',8))],{p:K([120,120,0]),o:A([[6,100],[30,0]])})]),
skip_x:comp('skip_x',160,160,30,[
 ly('x',[gr('a',path([[-26,-26],[26,26]]),trim(A([[0,0],[12,100]])),stroke('ink',14)),gr('b',path([[26,-26],[-26,26]]),trim(A([[6,0],[18,100]])),stroke('ink',14))],{p:K([80,80,0]),r:A([[0,-20],[14,6],[22,0]]),s:A([[0,[60,60,100]],[14,[108,108,100]],[22,[100,100,100]]])})]),
going_check:comp('going_check',240,240,50,[
 ly('check',[gr('check',path([[-30,2],[-9,22],[32,-22]]),trim(A([[12,0],[30,100]])),stroke('card',14))],{p:K([120,120,0])}),
 ly('circle',[gr('circle',el([0,0],[124,124]),fill('go'))],{p:K([120,120,0]),s:pop(0,16,26)}),
 ly('sparks',Array.from({length:6},(_,i)=>gr('s'+i,el([0,-92],[13,13]),fill(i%2?'sun':'brand'),tr({r:K(i*60)}))),{p:K([120,120,0]),s:A([[10,[40,40,100]],[36,[116,116,100]]]),o:A([[10,0],[16,100],[32,100],[46,0]])})]),
empty_calendar:comp('empty_calendar',280,220,120,[
 ly('ticket',[gr('tick',TICK(.6),stroke('ink',7)),gr('stub',rc([0,0],[92,58],12),fill('sun'),stroke('ink',5))],{p:A([[0,[200,72,0]],[60,[200,56,0]],[120,[200,72,0]]]),r:A([[0,10],[60,17],[120,10]])}),
 ly('calendar',[gr('rings',path([[-34,-76],[-34,-56]]),path([[34,-76],[34,-56]]),stroke('ink',9)),gr('head',path([[-75,-28],[75,-28]]),stroke('ink',6)),gr('today',el([42,36],[18,18]),fill('brand')),gr('days',el([-42,2],[16,16]),el([0,2],[16,16]),el([42,2],[16,16]),el([-42,36],[16,16]),el([0,36],[16,16]),fill('line')),gr('body',rc([0,0],[150,130],22),fill('card'),stroke('ink',6))],{p:K([124,124,0])})]),
out_of_cards:comp('out_of_cards',280,220,120,[
 ly('tick',[gr('tick',TICK(1),stroke('brand',12))],{p:K([140,118,0]),s:A([[0,[100,100,100]],[30,[120,120,100]],[60,[100,100,100]],[120,[100,100,100]]])}),
 ly('top',[gr('card',rc([0,0],[96,128],18),fill('card'),stroke('ink',6))],{p:K([140,118,0])}),
 ly('left',[gr('card',rc([0,0],[96,128],18),fill('sun'),stroke('ink',6))],{p:A([[0,[128,122,0]],[60,[110,124,0]],[120,[128,122,0]]]),r:A([[0,-8],[60,-17],[120,-8]])}),
 ly('right',[gr('card',rc([0,0],[96,128],18),fill('go'),stroke('ink',6))],{p:A([[0,[152,122,0]],[60,[170,124,0]],[120,[152,122,0]]]),r:A([[0,8],[60,17],[120,8]])})]),
offline:comp('offline',240,200,90,[
 ly('slash',[gr('slash',path([[-58,-56],[62,62]]),trim(A([[0,0],[24,100],[90,100]])),stroke('ink',12))],{p:K([120,92,0])}),
 ly('cloud',[gr('cloud',el([-34,10],[64,64]),el([4,-12],[84,84]),el([44,12],[56,56]),rc([4,24],[112,38],19),fill('line'))],{p:K([120,92,0])})].concat([0,1,2].map(i=>ly('dot'+i,[gr('d',el([0,0],[12,12]),fill('ink2'))],{p:K([84+i*36,164,0]),o:A([[i*10,20],[i*10+15,100],[i*10+30,20],[90,20]])})))),
loader_tick:comp('loader_tick',160,80,60,['brand','ink','go'].map((c,i)=>ly('t'+i,[gr('tick',TICK(.5),stroke(c,8))],{p:A([[i*8,[40+i*40,46,0]],[i*8+12,[40+i*40,26,0]],[i*8+24,[40+i*40,46,0]],[60,[40+i*40,46,0]]])}))),
submit_success:comp('submit_success',280,220,72,[
 ly('rays',rays(8,96,128,'go',7,34),{p:K([140,112,0])}),
 ly('ticket',[gr('check',path([[-52,0],[-36,16],[-8,-16]]),trim(A([[28,0],[46,100]])),stroke('ink',12)),gr('perf',path([[30,-48],[30,48]]),stroke('ink',4)),gr('stub',rc([0,0],[150,96],18),fill('brand'),stroke('ink',6))],{p:A([[0,[140,280,0]],[24,[140,104,0]],[32,[140,112,0]]]),r:A([[0,-24],[24,4],[32,0]])})]),
swipe_hint:comp('swipe_hint',240,160,150,[
 ly('heart',[gr('heart',HEART(.5),fill('brand'),stroke('ink',4))],{p:K([212,84,0]),o:A([[0,0],[18,0],[30,100],[50,0],[150,0]])}),
 ly('x',[gr('x',path([[-9,-9],[9,9]]),path([[9,-9],[-9,9]]),stroke('ink',7))],{p:K([28,84,0]),o:A([[0,0],[78,0],[90,100],[110,0],[150,0]])}),
 ly('card',[gr('img',rc([0,-18],[60,52],8),fill('sun')),gr('line',path([[-28,26],[14,26]]),stroke('ink',6)),gr('card',rc([0,0],[84,112],16),fill('card'),stroke('ink',6))],{p:A([[0,[120,84,0]],[30,[162,84,0]],[60,[120,84,0]],[90,[78,84,0]],[120,[120,84,0]],[150,[120,84,0]]]),r:A([[0,0],[30,12],[60,0],[90,-12],[120,0],[150,0]])})]),
pin_drop:comp('pin_drop',120,140,40,[
 ly('pin',[gr('hole',el([0,0],[18,18]),fill('card')),gr('head',el([0,0],[56,56]),fill('brand'),stroke('ink',6)),gr('tip',path([[-16,22],[0,50],[16,22]],true),fill('brand'),stroke('ink',6))],{p:A([[0,[60,-30,0]],[14,[60,70,0]],[22,[60,58,0]],[30,[60,70,0]]])}),
 ly('shadow',[gr('shadow',el([0,0],[44,12]),fill('line'))],{p:K([60,126,0]),s:A([[0,[30,30,100]],[14,[100,100,100]]])})]),
stub_tear:comp('stub_tear',240,220,60,[
 ly('stub',[gr('tick',TICK(.55),stroke('ink',7),tr({p:K([-34,0])})),gr('stub',rc([0,0],[150,54],10),fill('card'),stroke('ink',6))],{p:A([[0,[120,131,0]],[12,[118,140,0]],[50,[164,250,0]]]),r:A([[0,0],[12,-6],[50,24]]),o:A([[0,100],[38,100],[52,0]])}),
 ly('edge',[gr('edge',path([[-66,0],[66,0]]),trim(A([[0,100],[14,0]])),stroke('ink',4))],{p:K([120,104,0])}),
 ly('top',[gr('art',el([0,-4],[46,46]),fill('brand')),gr('top',rc([0,0],[150,96],14),fill('sun'),stroke('ink',6))],{p:K([120,56,0]),r:A([[0,0],[12,2],[26,0]])})]),
stamp_ink:comp('stamp_ink',200,200,40,[
 ly('tick',[gr('tick',TICK(1.3),trim(A([[10,0],[24,100]])),stroke('go',13))],{p:K([98,104,0])}),
 ly('ring',[gr('ring',rc([0,0],[132,92],18),stroke('go',9))],{p:K([100,100,0]),r:K(-8),s:A([[0,[150,150,100]],[10,[92,92,100]],[18,[100,100,100]]]),o:A([[0,0],[8,100]])}),
 ly('ink',Array.from({length:5},(_,i)=>gr('i'+i,el([0,-86],[9,9]),fill('go'),tr({r:K(20+i*72)}))),{p:K([100,100,0]),s:A([[9,[60,60,100]],[22,[104,104,100]]]),o:A([[9,0],[11,100],[26,100],[38,0]])})])
};
/* usage metadata for the handoff */
const LOT_META={logo_tick:["Splash logo","once",1.0],like_burst:["Swipe right / Interesē confirmation","once",0.75],skip_x:["Swipe left / Izlaist confirmation","once",0.5],going_check:["Plānoju iet confirmation","once",0.83],empty_calendar:["Mani plāni empty state","loop",2.0],out_of_cards:["Deck: out of cards","loop",2.0],offline:["Offline state","loop",1.5],loader_tick:["Inline loader / pull-to-refresh","loop",1.0],submit_success:["Event submitted","once",1.2],swipe_hint:["Onboarding swipe tutorial","loop",2.5],pin_drop:["Map pin selected","once",0.67],stub_tear:["Reference for the tear-off moment (in-app the real stub view is animated)","once",1.0],stamp_ink:["Wallet: EJU stamp lands on the ticket","once",0.67]};
if(typeof module!=="undefined")module.exports={LOT,LOT_META};
