// Plays whole matches with simulated people (c64_program run_js). CONFIG = [[mode, human1, human2 or null, matches], ...]
// A person sees the screen late (delay), decides now and then (every), and misjudges positions (error, in steps of 2 pixels).
const PEOPLE={beginner:{delay:26,every:22,error:9,sprint:.35,wit:.4},average:{delay:16,every:13,error:5,sprint:.6,wit:.7},good:{delay:10,every:8,error:2,sprint:.85,wit:.95}};
let rs=SEED;const rnd=()=>(rs=(rs*1103515245+12345)&0x7fffffff)/0x7fffffff;
const score=p=>{const a=p?0x7ca:0x40a;return (peek(a)-48)*100+(peek(a+1)-48)*10+peek(a+2)-48};
const person=(k,me)=>{const P=PEOPLE[k];const past=[];let keys="",next=0;return f=>{
  const N=EXT?6:2;const v={x:[peek(ZP.px),peek(ZP.px+1)],y:[peek(ZP.py),peek(ZP.py+1)],h:peek(ZP.hunter),en:peek(ZP.en+me),gold:[],mine:[]};
  for(let i=0;i<N;i++)(i&1?v.mine:v.gold).push([peek(ZP.ix+i),peek(ZP.iy+i)]);
  past.push(v);if(past.length>P.delay)past.shift();if(f<next)return keys;next=f+P.every*(.6+.8*rnd());
  const o=past[0],mx=v.x[me],my=v.y[me],e=()=>(rnd()*2-1)*P.error;let ox=o.x[1-me]+e(),oy=o.y[1-me]+e();
  const d=Math.abs(mx-ox)+Math.abs(my-oy)/2;let tx,ty,go=false;
  if(o.h==me){tx=ox;ty=oy;go=d>14&&rnd()<P.sprint}
  else{const near=o.gold.slice().sort((a,b)=>Math.abs(a[0]-mx)+Math.abs(a[1]-my)/2-Math.abs(b[0]-mx)-Math.abs(b[1]-my)/2)[0];
    if(d<30){ // run: best of eight directions, a clever player also avoids walls
      let best=-1e9;for(let a=0;a<8;a++){const x=Math.max(12,Math.min(160,mx+40*Math.cos(a*Math.PI/4))),y=Math.max(58,Math.min(125,my+40*Math.sin(a*Math.PI/4)));
        let q=Math.abs(x-ox)+Math.abs(y-oy)/2-(rnd()<P.wit?(x<20||x>152?15:0)+(y<64||y>119?8:0):0)+rnd()*12*(1-P.wit);if(q>best){best=q;tx=x;ty=y}}
      go=rnd()<P.sprint}
    else{tx=near[0]+e()/2;ty=near[1]+e()/2}}
  if(rnd()<P.wit)for(const m of o.mine)if(Math.abs(m[0]-mx)<14&&Math.abs(m[1]-my)<18&&(tx-mx)*(m[0]-mx)>0)ty=my+(my>m[1]?20:-20);
  keys=((tx<mx-2?"left ":tx>mx+2?"right ":"")+(ty<my-3?"up ":ty>my+3?"down ":"")+(go&&v.en>8?"fire":"")).trim();return keys}};
const press=(j,k)=>{j(k);run(6);j("");run(4)};
run(200);
for(const [mode,a,b,n] of CONFIG)for(let m=0;m<n;m++){
  if(EXT){poke(ZP.mode,mode);press(joy2,"fire")}else press(b?joy1:joy2,"fire");
  const A=person(a,0),B=b?person(b,1):null;let f=0,catches=[0,0],h=peek(ZP.hunter),lead=0,changes=0,last=0,gaps=[],hold=0,series=[],caughtAt=0;
  run(5200,()=>{f++;joy2(A(f));if(B)joy1(B(f));const nh=peek(ZP.hunter);if(nh!=h){catches[h]++;gaps.push(f-caughtAt);caughtAt=f;h=nh}
    if(peek(ZP.heat)>0)hold++;if(f%25==0){const s=score(0)-score(1);if(s&&Math.sign(s)!=lead){if(lead)changes++;lead=Math.sign(s)}}
    if(f%900==0)series.push(score(0)+":"+score(1));return peek(ZP.state)!=1});
  joy1("");joy2("");gaps.push(f-caughtAt);gaps.sort((x,y)=>x-y);
  log([["easy","medium","hard","two"][mode],a+(b?" v "+b:" v computer"),score(0)+":"+score(1),"catches "+catches.join(":"),"lead changes "+changes,"longest hunt "+(gaps.at(-1)/50).toFixed(0)+"s","median hunt "+(gaps[gaps.length>>1]/50).toFixed(1)+"s","contact "+(100*hold/f).toFixed(0)+"%",series.join(" ")].join(" | "));
  run(110)}
