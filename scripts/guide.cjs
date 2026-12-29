const fs=require('node:fs'),{chromium}=require('playwright')
const pages=[
['第一天，从到岗开始','home','打开今日概览','安装包解压后，将应用拖入「应用程序」。首次打开后点「到达实验室」，离开时点「离开实验室」。午休后可再次到达，系统只累计在岗时段。','学习趋势左侧显示今日时长，柱形比较本周每天的记录。点日历日期看明细。','初次使用时，点击右上角毕业倒计时设置日期。'],
['今天的时间花在哪里？','tasks','不确定要多久，用任务正计时','点「＋ 新任务」填写名称、分类和计划日期。点 ▶ 开始，换任务自动分段。勾选代表完成，已记录的时间会保留。','计划日期在明天以后的任务收在「未来计划」。点击任务旁的用时可看分日记录。','clock','只想先做一会儿，用番茄钟','选「专注」或「休息」，点圆盘选择或输入分钟数。改时长后重新倒计时，已记时间保留。任务正计时没有时长上限，图中 1:15:00 是这项任务已累计的 75 分钟。点「结束」保存本次用时。'],
['收起窗口，留住节奏','settings','按 ⌘M 最小化','在「设置 → 菜单栏与胶囊」选择仅保留菜单栏，或让胶囊悬浮在桌面。单击暂停或继续，双击展开，拖到屏幕边缘松手可吸附。','悬停查看任务名。要听到提醒，请到「计时与提醒」开启提示音。切换设置页后可统一保存。','backup','备份留在本机','「设置 → 本地备份」可导出 JSON。自动备份保留最近 7 个使用日。导入或恢复会替换现有记录，建议先导出一份。'],
['把一周整理成一份周报','week','从学习趋势打开「周报」','点箭头切换周次。左侧显示各类任务占比，右侧列出完成事项。本周还会列出待办和已排期的下周任务。','展开「预览与编辑周报正文」，补上实验结论，再点「复制周报」。只会复制到剪贴板，编辑不会修改原记录。','专注和在岗比较到上周同一时刻，任务完成数按日期比较。未关联任务包含自由专注和旧版记录。'],
['从开题走到答辩','goals','点击毕业倒计时','选择「编辑学程日期」，再从模板添加里程碑或自定义目标。每项等权，勾选只改变目标进度。','点击铅笔可以补录实际完成日期。','badges','回顾成长等级','在「成长等级」查看经验值和徽章。每累计专注 1 分钟获得 1 XP，每项完成的科研任务获得 30 XP。徽章根据历史记录更新，不额外加分。']]
let md='# 研究生生存日记 · 使用手册\n\n适用于 macOS 13 及以上的 Apple Silicon Mac。所有截图均为模拟数据。\n'
let html='<meta charset=utf-8><style>@page{size:A4;margin:0}body{margin:0;color:#182440;font:15px/1.65 "PingFang SC",sans-serif}section{padding:44px 54px;break-before:page;height:1122px;box-sizing:border-box;position:relative;background:linear-gradient(#edf0ff,#fff 30%)}header{font-weight:700;letter-spacing:2px;color:#6652b7}h1{font-size:32px;margin:9px 0 22px}h2{font-size:19px;margin:14px 0 4px}p{margin:4px 0}img{display:block;max-width:100%;margin:14px auto;border-radius:10px;box-shadow:0 4px 20px #13205715}footer{position:absolute;bottom:32px;left:54px;right:54px;border-top:1px solid #dddfee;padding-top:10px;font-size:12px;color:#697698}aside{color:#315c69;background:#e8f7f5;padding:13px;margin-top:16px;border-radius:10px}</style>'
pages.forEach(([title,img,heading,p,q,next,h2,r],i)=>{
const two=!!r
md+='\n## '+(i+1)+' · '+title+'\n\n'
html+='<section><header>GRAD DIARY　 /　 操作手册</header><h1>'+title+'</h1>'
function block(a,b,c,d='',height=500){
md+='### '+b+'\n\n![示例界面](images/'+a+'.png)\n\n'+c+'\n\n'+d+'\n\n'
html+='<h2>'+b+'</h2><p>'+c+'</p><img style="max-height:'+height+'px" src="data:image/png;base64,'+fs.readFileSync('docs/images/'+a+'.png').toString('base64')+'"><p>'+d+'</p>'
}
block(img,heading,p,q,two?280:540)
if(two)block(next,h2,r,'',288);else{md+=next+'\n';html+='<aside>'+next+'</aside>'}
html+='<footer>研究生生存日记　 /　 示例数据　 ·　 '+(i+1)+'　/　05</footer></section>'
})
fs.writeFileSync('docs/guide.md',md)
;(async()=>{let b=await chromium.launch({channel:'chrome'})
try{let p=await b.newPage({viewport:{width:794,height:1122}});await p.setContent(html)
if(await p.evaluate(()=>Array.from(document.querySelectorAll('footer')).some(f=>f.previousElementSibling.getBoundingClientRect().bottom>f.getBoundingClientRect().top)))throw Error('page overflow')
await p.pdf({path:'docs/GradDiary.pdf',preferCSSPageSize:true,printBackground:true})
}finally{await b.close()}})()
