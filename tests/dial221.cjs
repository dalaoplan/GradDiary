const {chromium}=require('playwright'),assert=require('assert/strict')
;(async()=>{let b=await chromium.launch({channel:'chrome'});try{
let p=await b.newPage({viewport:{width:1200,height:1050},timezoneId:'Asia/Shanghai'})
p.setDefaultTimeout(3000)
let errors=[];p.on('pageerror',e=>{errors.push(String(e));console.log(e.message)})
await p.addInitScript(()=>{window.actions=[];window.webkit={messageHandlers:{host:{postMessage(a){actions.push(a)}}}}})
await p.clock.install({time:new Date('2028-12-31T08:59:40+08:00')});await p.clock.pauseAt(new Date('2028-12-31T09:00:00+08:00'))
await p.goto('file://'+process.cwd()+'/Sources/index.html')
let ev=x=>p.evaluate(x),click=x=>p.locator(x).first().click(),ff=n=>p.clock.fastForward(n*60000)
await ev("boot('')")
for(let [w,h,mode] of [[1177,918,'night'],[860,542,'day']]){
 await p.setViewportSize({width:w,height:h})
 await ev("prefs.mode='"+mode+"';refreshScene()")
 for(let m of [0,1]){
 await click(m?'#bmode':'#fmode')
 for(let action of ['.head .ic','.actions .line','Escape','.primary']){
 await click('#dial')
 let bounds=await p.locator('#choices22 button').evaluateAll(bs=>bs.map(el=>el.getBoundingClientRect().toJSON()))
 assert.equal(bounds.length,4)
 assert(bounds.every((r,i)=>r.y===bounds[0].y&&(!i||r.x>bounds[i-1].right)&&r.right<w))
 await click(m?'[data-min="10"]':'[data-min="60"]')
 assert.equal(await p.locator('#choices22 [aria-pressed=true]').count(),1)
 if(action==='Escape')await p.keyboard.press(action);else await click('dialog '+action)
 await p.waitForFunction("!$('modal').open&&!$('dial').classList.contains('editing')",null,{polling:25,timeout:2000})
 assert(await ev("getComputedStyle($('dial')).outlineStyle==='none'&&getComputedStyle($('dial'),'::after').content==='none'"))
 }
 }
}
assert.deepEqual(errors,[]);console.log('PASS dial')
}finally{await b.close()}})()
