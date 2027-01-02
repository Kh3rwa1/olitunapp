'use strict';

// The 27 fonts, each with the poster that shows it. The drawing code is the
// original design, kept as it was made.
const FONTS = [
  {"i": 1, "name": "Bir", "native": "ᱵᱤᱨ", "style": "Flourish", "paper": "#f8e7dd", "ink": "#9a213d"},
  {"i": 2, "name": "Hamal", "native": "ᱦᱟᱢᱟᱞ", "style": "Ball serif", "paper": "#78252b", "ink": "#ffe5bd"},
  {"i": 3, "name": "Hoy", "native": "ᱦᱚᱭ", "style": "Signature", "paper": "#e4e5ed", "ink": "#302d48"},
  {"i": 4, "name": "Ipil", "native": "ᱤᱯᱤᱞ", "style": "Gothic", "paper": "#ffe8ae", "ink": "#2d2920"},
  {"i": 5, "name": "Chene", "native": "ᱪᱮᱬᱮ", "style": "Filigree", "paper": "#1b393d", "ink": "#f0dfad"},
  {"i": 6, "name": "Jiling", "native": "ᱡᱤᱞᱤᱧ", "style": "Soft condensed", "paper": "#e7dabf", "ink": "#45291d"},
  {"i": 7, "name": "Hopon", "native": "ᱦᱚᱯᱚᱱ", "style": "Bouncy brush", "paper": "#fb9067", "ink": "#481f1c"},
  {"i": 8, "name": "Serma", "native": "ᱥᱮᱨᱢᱟ", "style": "Flourished italic", "paper": "#ede6db", "ink": "#21345a"},
  {"i": 9, "name": "Sakam", "native": "ᱥᱟᱠᱟᱢ", "style": "Palm frond", "paper": "#182620", "ink": "#f8d697"},
  {"i": 10, "name": "Dharti", "native": "ᱫᱷᱟᱹᱨᱛᱤ", "style": "Victorian", "paper": "#ede1c8", "ink": "#754b19"},
  {"i": 11, "name": "Lingi", "native": "ᱞᱤᱝᱜᱤ", "style": "Flowering italic", "paper": "#d8ebda", "ink": "#064b36"},
  {"i": 12, "name": "Dare", "native": "ᱫᱟᱨᱮ", "style": "Wildflowers", "paper": "#f4ebd9", "ink": "#343528"},
  {"i": 13, "name": "Ato", "native": "ᱟᱛᱳ", "style": "Cut paper", "paper": "#ddddad", "ink": "#224426"},
  {"i": 14, "name": "Lil", "native": "ᱞᱤᱞ", "style": "Tall garden", "paper": "#293845", "ink": "#fff3db"},
  {"i": 15, "name": "Loa", "native": "ᱞᱚᱟ", "style": "Botanical line", "paper": "#f5e8e0", "ink": "#593627"},
  {"i": 16, "name": "Gate", "native": "ᱜᱟᱛᱮ", "style": "Lace serif", "paper": "#3c2458", "ink": "#f5dfbf"},
  {"i": 17, "name": "Gitil", "native": "ᱜᱤᱛᱤᱞ", "style": "Woven leaves", "paper": "#f6d7c8", "ink": "#432a25"},
  {"i": 18, "name": "Landa", "native": "ᱞᱟᱸᱫᱟ", "style": "Daisy doodle", "paper": "#daeade", "ink": "#193a37"},
  {"i": 19, "name": "Ratang", "native": "ᱨᱟᱛᱟᱝ", "style": "Frost & berries", "paper": "#e0f3ff", "ink": "#2e5394"},
  {"i": 20, "name": "Raha", "native": "ᱨᱟᱦᱟ", "style": "Split stem", "paper": "#a5472d", "ink": "#fff0d7"},
  {"i": 21, "name": "Singi", "native": "ᱥᱤᱸᱜᱤ", "style": "Ribbon leaf", "paper": "#fbe7f1", "ink": "#201623"},
  {"i": 22, "name": "Tuyu", "native": "ᱛᱩᱭᱩ", "style": "Pop comic", "paper": "#ffd13e", "ink": "#121427"},
  {"i": 23, "name": "Osar", "native": "ᱚᱥᱟᱨ", "style": "Editorial", "paper": "#dde8fa", "ink": "#143e9f"},
  {"i": 24, "name": "Sengel", "native": "ᱥᱮᱸᱜᱮᱞ", "style": "Gothic", "paper": "#200e15", "ink": "#f05f45"},
  {"i": 25, "name": "Baha", "native": "ᱵᱟᱦᱟ", "style": "Floral", "paper": "#135354", "ink": "#fce5ae"},
  {"i": 26, "name": "Nanha", "native": "ᱱᱟᱱᱦᱟ", "style": "Fine display", "paper": "#f0dfd3", "ink": "#651342"},
  {"i": 27, "name": "Marang", "native": "ᱢᱟᱨᱟᱝ", "style": "Street outline", "paper": "#2c1856", "ink": "#d2fa5c"}
];

const W=1200,H=880,pi=Math.PI,DEFAULT_TEXT='ᱡᱚᱦᱟᱨ';
// These three have a second, multi-coloured version for the website.
const hasColour=f=>[12,19,21].includes(f.i);
function newCan(w,h){let c=document.createElement('canvas');c.width=Math.ceil(w);c.height=Math.ceil(h);return c}
function inkFont(f,size,col=true){return size+'px "F'+f.i+(col&&hasColour(f)?'c':'')+'", sans-serif'}
function drawPoster(canvas,f,txt,setting={}){
let {i,paper,ink,name,style}=f, ctx=canvas.getContext('2d'),C=ctx,seed=991*i+7;
const rnd=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
let custom=setting.ink||ink;
C.save();C.scale(canvas.width/W,canvas.height/H);C.textAlign='center';C.textBaseline='middle';C.fontKerning='normal';C.lineCap='round';C.lineJoin='round';
function path(d,fill,stroke,width=2){let p=new Path2D(d);if(fill){C.fillStyle=fill;C.fill(p)}if(stroke){C.strokeStyle=stroke;C.lineWidth=width;C.stroke(p)}}
function rec(x,y,w,h,c){C.fillStyle=c;C.fillRect(x,y,w,h)}
function ring(x,y,r,c,fill,w=1.7){C.beginPath();C.arc(x,y,r,0,pi*2);if(c){C.lineWidth=w;C.strokeStyle=c;C.stroke()}if(fill){C.fillStyle=fill;C.fill()}}
function group(x,y,r,k,fn,ky=k){C.save();C.translate(x,y);C.rotate(r);C.scale(k,ky);fn();C.restore()}
function star(x,y,r,c=ink){group(x,y,0,r/55,()=>path("M0-55Q4-3 44 0Q4 3 0 55Q-4 3-44 0Q-4-3 0-55Z",c))}
// A plain poster has no font name or number on it.
function t(s,x,y,font,color=ink,ls=0){if(setting.plain)return;C.font=font;C.letterSpacing=ls+'px';C.fillStyle=color;C.fillText(s,x+ls/2,y);C.letterSpacing='0px'}
function caps(s,x,y,sz=22,c=ink,ls=6){t(s.toUpperCase(),x,y,'bold '+sz+'px Arial',c,ls)}
function flower(x,y,r,n,col,disc,stroke){
group(x,y,.97,r/75,()=>{for(let j=0;j<n;j++){C.rotate(pi*2/n);path(n>6?'M0 3C-27-35-22-80 0-72C21-80 28-35 0 3Z':'M0 0C-18-17-53-53-18-69Q-6-73 0-64Q12-78 25-66C45-41 21-8 0 0Z',col,stroke,2.4)}ring(0,0,16,stroke,disc)})}
function leaf(x,y,r,z,c,stroke,vein){
group(x,y,r,z,()=>{path('M0 0C-62-40-31-108 14-152C5-102 66-63 0 0Z',c,stroke,2.1);if(vein){path('M0 5Q-8-87 14-148 M-2-35L-21-64 M0-58L19-85 M2-87L-9-104',null,vein,1.8)}})}
function branch(x,y,r,sc,c,accent,kind,flipped=false){
group(x,y,r,sc,()=>{
path('M0 0 Q72-151 252-193',null,c,3);
for(let j=0;j<6;j++){
let b=(j+.45)/6.9,X=144*b+108*b*b,Y=-302*b+109*b*b;
let a=b*.56+(j%2===1?-.26:1.46),size=.76-.37*b;
if(kind==2){leaf(X,Y,a,size,c,null,paper);if(j%2)flower(X-12,Y-size*94,29+j,7,accent,paper,null)}
if(kind==1){leaf(X,Y,a,size,null,c,c);ring(X-62*Math.sin(-a),Y-50*Math.cos(a),6,null,accent)}
if(kind==3){leaf(X,Y,a,size,c,null,null);if(j%2)ring(X+12,Y-43,8,null,accent)}
}
if(kind!=3)flower(245,-189,46,7,kind==2?accent:null,kind==2?c:paper,c);
else ring(252,-193,10,null,accent)
},flipped?-sc:sc)}
function corners(style,fg,ac=scnd){for(let side of [0,1])for(let vert of [0,1])group(side?1200:0,vert?880:0,0,side?-1:1,()=>branch(-33,234,-.01,.99,fg,ac,style),vert?-1:1)}
function label(y=764,color=ink){
let s=name;let it=[1,3,4,5,8,11,21,26].includes(i);
let mode=it?'italic 82px Georgia':'73px Georgia';
if([6,7,12,13,18,19,22,23,24,25,27].includes(i))mode='900 65px Arial';
t(s,600,y-29,mode,color,-2);
caps(style,600,y+44,18,color,4)
}
function idtext(y=105,color=ink){caps('OL CHIKI     /     '+('0'+i).slice(-2),600,y,18,color,5)}
function lineborder(z,w=1.5,c=ink){C.strokeStyle=c;C.lineWidth=w;C.strokeRect(z,z,W-2*z,H-2*z)}
function wave(x,y,x2,y2,c){C.beginPath();C.moveTo(x,y);C.lineTo(x2,y2);C.strokeStyle=c;C.lineWidth=1.4;C.stroke()}
function sun(x,y,r,c=ink,n=18){
ring(x,y,r,c,null,2.5);
for(let j=0;j<n;j++)group(x,y,j*2*pi/n,1,()=>wave(0,-r-5,0,-r-(j%2?16:26),c))
}
let scnd=({9:'#c19253',10:'#ce9b50',11:'#4e9664',12:'#de5e46',13:'#ff563d',14:'#c492b7',15:'#bf907a',16:'#cfb685',17:'#bf7466',18:'#efe3b4',19:'#d9336d',20:'#e9b790',21:'#ed6893'})[i]||ink;
let base=()=>{rec(0,0,W,H,paper);};
function deco(){
base();
if([1,3,4,5,8].includes(i)){
 if(i==1||i==8){lineborder(30,1.4);lineborder(39,.7);for(let s of [0,1])for(let v of [0,1])group(s?1159:41,v?839:41,0,s?-1:1,()=>{path('M1 180 C1-57 245 7 113 51 C-12 92 45 180 61 95 Q75 8 199 1',null,ink,2);star(73,68,12)},v?-1:1)}
 if(i==3){C.save();C.globalAlpha=.13;for(let n=0;n<20;n++)wave(0,27+46*n,1200,27+46*n,ink);C.restore();wave(82,0,82,H,'#cc938f');path('M341 630C553 669 748 572 814 617C882 657 576 691 493 660',null,ink,3)}
 if(i==4){rec(0,0,1200,28,'#e27243');rec(0,852,1200,28,'#e27243');for(let x of [95,1105])star(x,114,36,'#e27243');path('M427 679Q544 638 761 664Q542 655 437 685Z',ink)}
 if(i==5){corners(1,ink,scnd);lineborder(29);for(let x of [422,778])star(x,740,18)}
 if(i==8||i==1){path('M297 164C390 186 508 104 557 154C622 224 636 117 599 148C552 191 732 143 783 150Q845 159 903 142',null,ink,2);star(602,153,14)}
 idtext(i==5?120:102);label(760);
}else if(i==2||i==6||i==7||i==25){
 let gold=i==2?'#d4a05f':i==6?'#cf5729':i==7?'#ffefb2':'#ff9756';
 if(i==2||i==25){lineborder(31,3,gold);for(let j of [-1,1]){group(600,0,0,j,()=>{path('M-432 158L-300 158 Q-269 158-242 143 L-178 111',null,gold,3);star(-451,158,18,gold);path('M-480 689Q-326 648-214 732',null,gold,3);star(-480,690,22,gold)},1)}}
 if(i==7||i==6){for(let x of [40,1145])for(let y of [125,741]){if(i==7)flower(x,y,112,6,gold,ink);else sun(x,y,48,gold,24)}}
 if(i==6){ring(600,125,53,ink);star(600,125,31);caps('OL CHIKI',354,128,20);caps('NO. 06',846,128,20)}
 else idtext(111)
 label()
}else if(i>=9&&i<=21){
 if([9,10,16,17].includes(i)){lineborder(34,1.3);if(i!=17)lineborder(42,.7)}
 if(i==9){sun(600,109,39);caps('OL CHIKI',360,111,19);caps('NO. 09',840,111,19);for(let j of [-1,1]){group(600,0,0,j,()=>{for(let r=0;r<7;r++)leaf(-568,848,.12+r*.20,1.56-r*.08,null,ink,ink);star(-448,147,23)},1)}}
 else if(i==19){corners(3,ink,scnd);idtext();for(let n=0;n<51;n++){let x=rnd()*1200;if(x>315&&x<885)continue;let y=rnd()*201;if(n%2)y=880-y;star(x,y,3+rnd()*12,n%3?ink:scnd)}}
 else if(i==12||i==13||i==18||i==14){let g=i==12?'#778050':i==14?'#9aab72':ink;
 for(let side of [-1,1])group(600,0,0,side,()=>{branch(-542,877,.06,i==14?.83:.97,g,scnd,2);branch(-572,17,.14,i==14?.71:.88,g,scnd,2,true);flower(-502,132,58,6,scnd,paper);flower(-289,776,45,8,i==12?'#eca531':scnd,paper)},1);
 idtext();star(600,173,24,scnd)}
 else if(i==20){for(let r of [56,68,81]){C.beginPath();C.arc(600,144,r,pi,2*pi);C.lineTo(600+r,176);C.moveTo(600-r,144);C.lineTo(600-r,176);C.strokeStyle=ink;C.lineWidth=1.5;C.stroke()}star(600,131,28);caps('OL CHIKI',286,136,18);caps('NO. 20',914,136,18);lineborder(33,1)}
 else if(i==21){for(let side of [0,1])for(let vert of [0,1])group(side?1200:0,vert?880:0,0,side?-1:1,()=>{for(let j=0;j<5;j++)leaf(-12,9,1.77+j*.29,1.85-j*.13,['#efa0bb','#36b886','#a0c1f4','#f7bacc','#179773'][j],ink,ink)},vert?-1:1);idtext()}
 else {if(i==17){for(let o of [-1,1])group(600,0,0,o,()=>{branch(-561,46,.32,.87,ink,ink,3,true);branch(-561,835,.24,.92,ink,ink,3)},1)}else corners(1,ink,scnd);idtext();for(let x of [424,776])star(x,109,14);if(i==16)flower(600,188,44,10,null,paper,ink);if(i==10){star(600,183,30);wave(506,183,572,183,ink);wave(628,183,694,183,ink)}}
 label(761)
}else if(i==22||i==27){
 let ac=i==22?'#fc4246':'#a676fa';
 C.save();C.globalAlpha=.11;
 for(let j=0;j<22;j++)group(600,423,j*pi/11,1,()=>path('M0 -220L-83 -820 L74 -820Z',ac));C.restore()
 for(let a of [-1,1])for(let b of [-1,1])group(600,440,0,a,()=>{
 path('M-640-476L-152-465L-612-232Z',ac,'#171729',8)
 for(let k=0;k<17;k++)for(let q=0;q<6;q++)if(k+2*q<18)ring(-591+k*21,-430+q*23,5-(k+2*q)/5,null,ink)
 path('M-531-455L-448-451L-414-375L-402-397L-326-244L-421-327L-428-309Z',i==22?'white':'#f762a9','#15142a',7)
 },b)
 idtext();label(753)
}else if(i==23||i==26){
 if(i==23){rec(0,0,1200,114,ink);idtext(60,paper);wave(54,650,1146,650,ink);star(99,750,46);star(1101,750,46)}
 else{for(let n=-2;n<3;n++){C.beginPath();C.ellipse(600,440,551+n*13,404+n*9,0,0,pi*2);C.strokeStyle=ink+'70';C.lineWidth=1.25;C.stroke()}idtext(134)}
 label(748)
}else if(i==24){
 let red='#ffb79a';for(let s of [-1,1])group(600,0,0,s,()=>{
 path('M-600 0L-507 233L-522 93L-424 152L-458 88L-209 18L-518 35Z',ink);path('M-600 880L-503 676L-523 790L-333 745L-400 802L-170 861L-531 830Z',ink);star(-322,114,30,red)},1);
 idtext(117,red);label(761,red)
}
}

if(!setting.transparent)deco();
let words=txt.trim()||DEFAULT_TEXT,scale=setting.factor||1;
let X=600,Y=setting.transparent||setting.plain?440:421;
let tilt=setting.transparent?0:([22,27].includes(i)?-.071:[3,4,7,25].includes(i)?-.039:0);
let color=setting.color!==false;
C.font=inkFont(f,210,color);
C.textBaseline="alphabetic";
let M=C.measureText(words),tw=M.actualBoundingBoxLeft+M.actualBoundingBoxRight,th=M.actualBoundingBoxDescent+M.actualBoundingBoxAscent;
let fontsize=210*Math.min((setting.transparent?1110:i==26?921:i==14?944:1000)*scale/tw,(setting.transparent?735:i==14?312:i==26?325:369)*scale/th);
C.font=inkFont(f,fontsize,color);
let m=C.measureText(words),xx=(m.actualBoundingBoxLeft-m.actualBoundingBoxRight)*.5,yy=(m.actualBoundingBoxAscent-m.actualBoundingBoxDescent)*.5;
group(X,Y,tilt,1,()=>{
if(!setting.transparent&&[7,22,27].includes(i)){
 C.strokeStyle=i==7?'#ffdbaf':i==22?'#fc4246':'#111128';C.lineWidth=i==7?16:26;C.strokeText(words,xx+7,yy+11);
 C.strokeStyle=i==7?'#ffedbc':i==22?'#fffaf2':'#5829a1';C.lineWidth=i==7?10:17;C.strokeText(words,xx,yy)
}
C.fillStyle=custom;C.fillText(words,xx,yy)
});
C.restore()
}
