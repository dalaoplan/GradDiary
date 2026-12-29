// Original pixel illustration, generated locally with Canvas. Requires Playwright and Chrome.
const {chromium}=require('playwright')
;(async()=>{const browser=await chromium.launch({channel:'chrome'})
try{
const p=await browser.newPage({viewport:{width:1600,height:800}})
await p.setContent('<body style="margin:0"><canvas width="1600" height="800"></canvas>')
await p.evaluate(()=>{
const out=document.querySelector('canvas').getContext('2d'),c=document.createElement('canvas')
c.width=400;c.height=200
const g=c.getContext('2d')
let seed=74
const rnd=()=>((seed=seed*16807%2147483647)/2147483647)
function r(x,y,w,h,k){g.fillStyle=k;g.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h))}
function disk(x,y,n,k){for(let j=-n;j<=n;j++){let a=Math.floor(Math.sqrt(n*n-j*j));r(x-a,y+j,2*a+1,1,k)}}
let sky=g.createLinearGradient(0,0,0,164)
;['#0c102d','#24205a','#6b55b1','#f89caa'].forEach((s,i)=>sky.addColorStop(i/3,s))
r(0,0,400,200,sky)
for(let i=0;i<360;i++){
let x=400*rnd(),y=120*rnd()
r(x,y,1,1,'#eeeaff96')
if(i%22===0){r(x-1,y,3,1,'#faf2ff');r(x,y-2,1,5,'#fff5f8')}
}
for(let j=6;j>0;j--)disk(321,48,18+j*5,'#fff3da0b')
disk(321,48,19,'#ffefc7');disk(314,44,4,'#ffdeb5');disk(324,59,3,'#ffdeb5')
for(let i=0;i<44;i++)r(400*rnd(),72+50*rnd(),6+36*rnd(),1+rnd()*2,'#fdbbc845')
for(let j=0;j<3;j++)for(let x=0;x<400;x++){
let y=119+j*14+9*Math.sin(x/33+j)+7*Math.sin(x/15+j*2)+2*Math.cos(x/4)
r(x,y,1,85,['#534590','#302e69','#171937'][j])
}
for(let x=0;x<400;x+=3+Math.floor(rnd()*9)){
 const h=8+24*rnd()
 for(let i=0;i<h;i++) {let a=Math.floor(i*.16)%4;r(x-a,159-h+i,1+2*a,8,'#121433')}
}
const shade=g.createLinearGradient(0,0,316,0);shade.addColorStop(0,'#0c102bf9');shade.addColorStop(.52,'#141633d9');shade.addColorStop(1,'#0b0f2800');r(0,0,400,170,shade)
// A desk, a stack of books, and a tiny experiment.
r(0,163,400,37,'#100f29');r(0,163,400,3,'#9470b7');r(0,166,400,4,'#3d315f')
for(let i=0;i<29;i++)r(400*rnd(),171+29*rnd(),2+24*rnd(),1,'#221d40')
for(const [x,y,w,color] of [[302,152,62,'#655bc6'],[298,141,58,'#257b89'],[304,130,56,'#b46690']]){
r(x,y,w,11,color);r(x+3,y+2,w-3,7,'#ffdfbd');r(x+8,y+5,w-8,1,'#d0a1a3');r(x+3,y+7,11,2,'#efbeae')
}
r(342,142,4,13,'#ff936c')
const white='#f0eaff'
for(let a=0;a<28;a++){
 let w=7+Math.floor(a*.63)
 r(268-w,134+a,w*2+1,1,white);r(270-w,134+a,w*2-3,1,a<11?'#58458d':'#36c3ba')
}
r(247,160,43,3,white);r(261,116,15,19,white);r(263,117,11,18,'#514484');r(259,115,19,4,white)
r(257,144,23,2,'#a3ffde');r(255,152,21,6,'#5ce5c5')
for(let [x,y,n] of [[267,109,2],[275,100,3],[266,92,1],[278,84,1],[263,148,2],[276,153,1]])disk(x,y,n,'#a9fce2')
// digital tomato alarm clock
disk(324,111,18,'#ff827a');r(307,107,35,19,'#f56170');r(311,125,27,5,'#b43f66');r(302,108,44,14,'#261f49')
r(322,88,4,8,'#58ce99');r(316,92,16,3,'#86efac')
let font=['75557','22222','71747','71717','55711','74717']
;[2,5,-1,0,0].forEach((v,i)=>{let x=306+i*8;if(v<0){r(x+1,112,2,2,white);r(x+1,117,2,2,white);return}Array.from(font[v]).forEach((row,y)=>{for(let b=0;b<3;b++)if(Number(row)&(4>>b))r(x+b*2,110+y*2,2,2,white)})})
out.imageSmoothingEnabled=false;out.drawImage(c,0,0,1600,800)
function text(t,x,y,size,color,w=600){out.font=w+' '+size+'px "PingFang SC",sans-serif';out.fillStyle=color;out.fillText(t,x,y)}
text('G R A D   D I A R Y',104,165,30,'#89f3da',700)
text('研究生生存日记',98,330,115,'#fcfaff',800)
text('从第一颗番茄，到最后一次答辩。',104,430,46,'#e1dcff',500)
text('macOS    /    Apple Silicon    /    本地存储',107,581,29,'#b7b6e8')
})
await p.screenshot({path:'docs/images/cover.png'})
}finally{await browser.close()}})()
