// Runs in the C64 bridge (c64_program run_js). Checks the rules of both new versions.
const Z=ZP, EXT='stage' in ZP;
const start=two=>{if(EXT)poke(Z.mode,two?3:1);const j=two&&!EXT?joy1:joy2;j('fire');run(6);j('')};
const score=p=>{const a=p?0x7ca:0x40a;return (peek(a)-48)*100+(peek(a+1)-48)*10+peek(a+2)-48};
const text=()=>{let s="";for(let i=0;i<40;i++){const v=peek(0x5e0+i);s+=v<32?String.fromCharCode(v+64):v<64?String.fromCharCode(v):"#"}return s.trim()};
let bad=0; const ok=(n,c,i)=>{if(!c)bad++;log((c?"ok   ":"FAIL ")+n+(i!==undefined?"  ["+i+"]":""))};
const away=()=>{poke(Z.ix,150);poke(Z.iy,124);poke(Z.ix+1,150);poke(Z.iy+1,68);
  if(EXT)for(const i of [2,3,4,5]){poke(Z.ix+i,150);poke(Z.iy+i,i&1?68:124)}};
const park=(x0,y0,x1,y1)=>{poke(Z.px,x0);poke(Z.px+1,x1);poke(Z.py,y0);poke(Z.py+1,y1);
  for(let i=0;i<256;i++){poke(0xc000+i,x0);poke(0xc100+i,x1);poke(0xc200+i,y0);poke(0xc300+i,y1)}};
const quiet=()=>{poke(Z.tick,250);poke(Z.pend,0);poke(Z.pend+1,0);poke(Z.loss,0);poke(Z.loss+1,0);poke(Z.heat,0);poke(Z.grace,0)};
poke(Z.hx,1);poke(Z.hy,1); // memory is not always 0 at the start
run(150); ok("title runs the demonstration",peek(Z.state)==0);
ok("starts with any memory content",peek(Z.hx)==0&&peek(Z.hy)==0);
let far=0;run(300,()=>{far=Math.max(far,peek(Z.hidx),peek(Z.hidx+1))});ok("the demonstration goes on",far>90,far);
if(EXT){poke(Z.mode,2);joy2("down");run(4);joy2("");run(2);ok("the chosen line is yellow",(peek(0xdb05)&15)==7&&(peek(0xda05)&15)!=7)}
start(true);run(4); ok("two players start",peek(Z.state)==1&&peek(Z.cpu+1)==0);
run(100); away();park(40,70,140,120);quiet();
let e=peek(Z.px); joy2("right");run(50); const plain=peek(Z.px)-e; e=peek(Z.px); joy2("left fire");run(50); const fast=e-peek(Z.px); joy2("");
ok("sprint is faster",fast>plain*1.7,plain+" and "+fast+" steps in 50 frames");
e=peek(Z.en); run(40); ok("sprint recharges",peek(Z.en)>e,e+" to "+peek(Z.en));
poke(Z.hunter,1);
for(const [d,name] of [[0,"exact"],[4,"8 px"],[10,"20 px"],[20,"40 px"]]){ away();park(60,90,60+d,90);quiet();let p=0,h0=peek(Z.pfrac),frames=0,b=score(1);poke(Z.pfrac,0);
  while(frames<400&&peek(Z.hunter)==1){run(1);frames++;poke(Z.tick,250)} log(name+": frames until caught "+frames+", hunter points "+(score(1)-b+peek(Z.pend+1)));poke(Z.hunter,1);run(20)}
away();park(60,90,60,90);quiet();run(30);const s0=score(0),s1=score(1);poke(Z.hunter,1);poke(Z.heat,250);poke(Z.grace,0);run(3);
ok("capture swaps the roles",peek(Z.hunter)==0);park(30,60,100,120);away();run(20);poke(Z.tick,250);
ok("capture pays 10",score(1)-s1>=10&&score(1)-s1<=12,score(1)-s1);ok("capture costs at most 5",s0-score(0)<=5,s0-score(0));
quiet();run(5);let b=score(0);poke(Z.ix,30);poke(Z.iy,60);run(12);ok("gold pays 5",score(0)-b==5,score(0)-b);
quiet();away();b=score(0);poke(Z.ix+1,30);poke(Z.iy+1,60);run(12);ok("mine costs 5",b-score(0)==5,b-score(0));
quiet();away();for(let i=0;i<3;i++)poke(0x40a+i,48);poke(Z.loss,5);run(8);ok("score never drops below 0",score(0)==0,score(0));
quiet();away();b=score(1);poke(Z.hunter,0);park(30,60,100,120);poke(Z.tick,1);run(3);ok("prey earns a point per second",score(1)-b==1,score(1)-b);
const end=(a,c)=>{quiet();poke(0x40a,a);poke(0x7ca,c);for(const i of [1,2]){poke(0x40a+i,48);poke(0x7ca+i,48)}poke(0x5e6,48);poke(0x5e7,49);if(a==c)poke(peek(Z.hunter)?0x7cc:0x40c,49);poke(Z.tick,1);run(4)};
end(51,49);ok("player 1 wins",peek(Z.state)==2&&/PLAYER 1 WINS/.test(text()),text());
run(110);start(false);run(3);ok("a game against the computer starts",peek(Z.state)==1&&peek(Z.cpu+1)==1);
end(49,51);ok("player 2 wins",(EXT?/COMPUTER WINS/:/PLAYER 2 WINS/).test(text()),text());
run(110);start(true);run(3);end(50,50);ok("draw, the last point counts",/DRAW/.test(text())&&!/PLAYER/.test(text()),text());
let hi=0;run(110);start(false);if(!EXT){for(let i=0;i<600;i++){run(1);hi=Math.max(hi,peek(Z.sf),peek(Z.bf))}ok("highest pitch stays low",hi<=26,"register "+hi)}
else{run(20);away();park(20,120,150,60);poke(Z.hunter,0);poke(Z.hunger,0);poke(Z.tick,1);run(3);ok("a hunter without success gets faster",peek(Z.hunger)==4,peek(Z.hunger));
 poke(Z.stage,0);poke(Z.secs,17);poke(Z.tick,1);run(3);ok("the next stage starts after 18 seconds",peek(Z.stage)==1);
 quiet();away();poke(Z.en,60);poke(Z.ix+3,20);poke(Z.iy+3,120);run(12);ok("a mine takes the sprint",peek(Z.en)<8,peek(Z.en));}
log(bad?"FAILED "+bad:"ALL OK");
