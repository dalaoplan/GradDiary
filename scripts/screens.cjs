// Run from repository root with Playwright and Chrome. The native bridge is a no-op.
const {chromium}=require('playwright'), assert=require('node:assert/strict')
;(async()=>{const browser=await chromium.launch({channel:'chrome'})
try{
const p=await browser.newPage({viewport:{width:1250,height:868},timezoneId:'Asia/Shanghai',deviceScaleFactor:1.5})
const errors=[]
p.on('pageerror',e=>errors.push(e.message))
await p.addInitScript(()=>{window.webkit={messageHandlers:{host:{postMessage(){}}}}})
await p.clock.install({time:new Date('2026-12-24T15:29:00+08:00')})
await p.clock.pauseAt(new Date('2026-12-24T15:30:00+08:00'))
await p.goto(require('node:url').pathToFileURL(process.cwd()+'/Sources/index.html').href)
await p.addStyleTag({content:'*{transition:none!important;animation:none!important;caret-color:transparent}'})
await p.evaluate(()=>{
boot('');db.grad='2028-06-01';db.enrolled='2025-09-01'
db.goals=['完成开题报告','通过中期考核','完成主要实验','提交论文初稿','通过毕业答辩'].map((name,i)=>({name,due:['2026-04-02','2026-12-20','2027-04-20','2027-10-30','2028-05-28'][i],completed:['2026-04-01','2026-12-19'][i]||''}))
db.tasks=['整理实验数据','精读两篇文献','修改引言初稿','准备组会汇报','设计对照实验'].map((name,i)=>({name,cat:[4,2,1,5,3][i],due:i===4?add(today(),5):today(),done:i===1||i===2,completed:i===1||i===2?today():''}))
for(let i=54;i>=0;i--){
 const d=add(today(),-i)
 if(new Date(at(d)).getDay()===0)continue
 db.att[d]={in:'09:00',out:i?'17:45':''}
 db.timer.link=taskID(db.tasks[i?1+i%2:0])
 recordSpan(db,at(d,'09:05'),at(d,'09:05')+(55+i*17%156)*60000)
 if(i<4){db.timer.link=taskID(db.tasks[1]);recordSpan(db,at(d,'13:00'),at(d,'13:50'));db.timer.link=taskID(db.tasks[2]);recordSpan(db,at(d,'14:00'),at(d,'14:35'))}
}
delete db.timer.link;db.dailyLines[today()]=0;save();document.getElementById('toast').hidden=true
})
const snap=(name,sel='dialog')=>p.locator(sel).screenshot({path:'docs/images/'+name+'.png'})
const ev=x=>p.evaluate(x)
await ev("prefs.mode='night';refreshScene();paint()")
await snap('home','body')
await ev("prefs.mode='day';refreshScene();beginTask(0);db.timer.start-=1200000;draw()")
await snap('tasks','#tasks')
await snap('clock','.grid>.card:first-child')
assert.equal(await ev('timer.textContent'),'1:15:00')
await ev('weekly()');await snap('week')
await ev('graduation()');await snap('goals')
await ev('levels()');await snap('badges')
await ev('backup()');await snap('settings')
await ev('localCopies()');await snap('backup')
await ev('closeBox();nav(1)');await snap('history','#history')
assert.deepEqual(errors,[])
}finally{await browser.close()}})()
