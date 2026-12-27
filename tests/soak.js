// Plays matches back to back and stops when the main loop stands still or a serpent leaves its field (c64_program run_js).
let rs=SEED,n=0;const rnd=()=>(rs=(rs*1103515245+12345)&0x7fffffff)/0x7fffffff;
const K=["","left","right","up","down","left up","left down","right up","right down"];
const steer=me=>{const a=peek(ZP.px+me),b=peek(ZP.px+1-me),c=peek(ZP.py+me),d=peek(ZP.py+1-me);
  if(rnd()<.3)return K[Math.floor(rnd()*9)];return ((a<b-2?"right ":a>b+2?"left ":"")+(c<d-3?"down ":c>d+3?"up ":"")+(rnd()<.5?"fire":"")).trim()};
run(200);let last=-1,same=0,f=0;
const stop=run(FRAMES,()=>{f++;const s=peek(ZP.state);
  if(s!=1){if(f%12==0){joy2(f%24?"fire":"");joy1("")}if(s==0)poke(ZP.mode,MODE)}else if(f%9==0){joy2(steer(0));joy1(MODE==3?steer(1):"")}
  if(s==1){let e="";for(const [n,a] of [["upper",0xc200],["lower",0xc300]])bytes(a,256).forEach((v,k)=>{if(v<58||v>125)e+=" "+n+" path "+k+" y "+v});
    if(e){log("OUTSIDE THE FIELD after",f,"frames",e.slice(0,300));shot("outside");return true}}
  const q=peek(ZP.frame);if(q==last)same++;else same=0;last=q;
  if(same==8){const seen={};for(let i=0;i<40;i++){run(1);const c=cpu();seen["$"+c.pc.toString(16)]=[c.a,c.x,c.y,c.sp].join("/")}
    log("FROZEN after",f,"frames, processor at",JSON.stringify(seen));log(Object.entries(ZP).map(([k,v])=>k+"="+peek(v)).join(" "));log("stack",bytes(0x1d0,48).map(v=>v.toString(16)).join(" "));shot("frozen");return true}});
log(stop?"STOPPED":"no freeze in "+f+" frames");
