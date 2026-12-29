import UserNotifications
import Cocoa
import WebKit
import UniformTypeIdentifiers
let fm = FileManager.default
let title = "研究生生存日记"
func js(_ str:String)->String { String(data:try! JSONEncoder().encode(str),encoding:.utf8)! }
class FloatWindow:NSPanel { override var canBecomeKey:Bool { true } }
class Host:NSObject,NSApplicationDelegate,NSWindowDelegate,WKScriptMessageHandler,WKUIDelegate {
 var root = fm.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("GradGuide")
 var local:URL {root.appendingPathComponent("data.json")}
 var lookup:Task<Void,Never>?
 var cached:String = ""
 var web:WKWebView!
 var main:NSWindow!
 var pill:FloatWindow!
 let face=PillView(frame:NSRect(x:0,y:0,width:108,height:38))
 var preferences:UserDefaults { UserDefaults.standard }
 var opacity:Int { max(25,min(100,preferences.object(forKey:"miniAlpha") as? Int ?? 76)) }
 var mainOpacity:Int { max(50,min(100,preferences.object(forKey:"mainAlpha") as? Int ?? 100)) }
 var compact=false,ready=false,busy=false,running=false
 var timer:Timer?
 var lastMenuIcon=""
 var menuTimer:NSStatusItem?
 func run(_ code:String,_ result:((Any?)->Void)?=nil){
  web.evaluateJavaScript(code){ value,error in
   if let err=error { NSLog("JS %@",err.localizedDescription) }
   result?(value)
  }
 }
 func say(_ msg:String){run("message("+js(msg)+")")}
 func ask(_ text:String,_ opts:[String]=["好"])->Int{
  let a=NSAlert();a.messageText=text
  opts.forEach{a.addButton(withTitle:$0)}
  return a.runModal().rawValue-1000
 }
 func applicationDidFinishLaunching(_ note:Notification){
  NSApp.appearance=NSAppearance(named:.darkAqua)
  let bar=NSMenu(),menu=NSMenu()
  bar.addItem(NSMenuItem());bar.items.last!.submenu=menu
  menu.addItem(withTitle:"关于"+title,action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)),keyEquivalent:"")
  menu.addItem(withTitle:"设置…",action:#selector(timerPrefs),keyEquivalent:",").target=self
  menu.addItem(.separator())
  menu.addItem(withTitle:"隐藏"+title,action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
  menu.addItem(withTitle:"退出"+title,action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
  let edit=NSMenu(title:"编辑");bar.addItem(NSMenuItem());bar.items.last!.submenu=edit
  for (t,s,k) in [("撤销","undo:","z"),("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")]{edit.addItem(withTitle:t,action:NSSelectorFromString(s),keyEquivalent:k)}
  let wm=NSMenu(title:"窗口");bar.addItem(NSMenuItem());bar.items.last!.submenu=wm
  wm.addItem(withTitle:"切换计时胶囊",action:#selector(switchView),keyEquivalent:"m").target=self
  wm.addItem(withTitle:"关闭窗口",action:#selector(closeCurrent),keyEquivalent:"w").target=self
  wm.addItem(withTitle:"设置…",action:#selector(timerPrefs),keyEquivalent:"").target=self
  NSApp.mainMenu=bar
  do {try fm.createDirectory(at:root,withIntermediateDirectories:true)
   if fm.fileExists(atPath:local.path){cached=try String(contentsOf:local,encoding:.utf8)}
  }catch{_=ask("无法读取本机数据。为保护原记录，应用将退出。");NSApp.terminate(nil);return}
  let frame=NSScreen.main?.visibleFrame ?? NSRect(x:0,y:0,width:1200,height:800)
  main=NSWindow(contentRect:NSRect(x:0,y:0,width:min(1210,frame.width-60),height:min(900,frame.height-75)),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
  main.title=title;main.minSize=NSSize(width:860,height:570);main.center();main.setFrameAutosaveName("GradMain")
  main.delegate=self;main.isReleasedWhenClosed=false
  setupPill(frame);setupMenuTimer()
  let cfg=WKWebViewConfiguration();cfg.websiteDataStore = .nonPersistent()
  cfg.userContentController.add(self,name:"host")
  web=WKWebView(frame:.zero,configuration:cfg);web.uiDelegate=self;web.autoresizingMask=[.width,.height];web.wantsLayer=true
  main.contentView=web;main.alphaValue=CGFloat(mainOpacity)/100;pill.alphaValue=CGFloat(opacity)/100
  let u=Bundle.main.url(forResource:"index",withExtension:"html")!
  web.loadFileURL(u,allowingReadAccessTo:u)
  main.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)

  NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(didWake),name:NSWorkspace.didWakeNotification,object:nil)
  NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(willSleep),name:NSWorkspace.willSleepNotification,object:nil)
  UNUserNotificationCenter.current().delegate=self
  // TEST
 }
 @objc func wake(){if ready{run("tick()")}}
 func applicationDidBecomeActive(_ note:Notification){wake()}
 func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool{expand();return false}
 func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply {
  guard ready,running else{return .terminateNow}
  run("(()=>{if(db.timer.link&&db.timer.start){settle();return JSON.stringify(db)}return ''})()"){[self] result in
   if let raw=result as? String,!raw.isEmpty{save(raw)}
   sender.reply(toApplicationShouldTerminate:true)
  }
  return .terminateLater
 }
 @objc func closeCurrent(){if compact{pill.orderOut(nil)}else{main.performClose(nil)}}
 @objc func switchView(){if compact{expand()}else{main.miniaturize(nil)}}
 func windowShouldClose(_ sender:NSWindow)->Bool{sender.orderOut(nil);return false}
 func windowDidMiniaturize(_ n:Notification){small()}
 func windowDidDeminiaturize(_ n:Notification){expand()}
 func small(){
  if compact{return};compact=true
  pill.ignoresMouseEvents=false;pill.alphaValue=CGFloat(opacity)/100
  run("setCompact(true)");if !menuOnly{face.snap();pill.orderFrontRegardless()}
 }
 func expand(){
  if compact{compact=false;face.fold();pill.ignoresMouseEvents=false;pill.orderOut(nil);face.click?.invalidate();run("setCompact(false)")}
  if main.isMiniaturized{main.deminiaturize(nil)}
  main.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
 }
 func webView(_ webView:WKWebView,runJavaScriptConfirmPanelWithMessage msg:String,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping(Bool)->Void){completionHandler(ask(msg,["确定","取消"])==0)}
 func schedule(_ raw:String,known:Bool?=nil){
  if let known=known{scheduleTimer(known);return}
  let obj=(try? JSONSerialization.jsonObject(with:Data(raw.utf8))) as? [String:Any]
  let state=obj?["timer"] as? [String:Any]
  let active=(state?["start"] as? Double ?? 0)>0
  scheduleTimer(active)
 }
 func scheduleTimer(_ active:Bool){
  if timer != nil && running==active{return}
  running=active;timer?.invalidate()
  timer=Timer.scheduledTimer(withTimeInterval:active ? 1:30,repeats:true){[weak self] _ in self?.run("tick()")}
  timer?.tolerance=active ? 0.06:2
 }
 func userContentController(_ u:WKUserContentController,didReceive msg:WKScriptMessage){
  guard msg.frameInfo.isMainFrame,let args=msg.body as? [String:String],let action=args["action"] else{return}
  let data=args["data"] ?? ""
  switch action{
  case "skin":
   face.night=data=="night"
   NSApp.appearance=NSAppearance(named:face.night ? .darkAqua : .aqua)
   face.needsDisplay=true
  case "scenePrefs":preferences.set(data,forKey:"scenePrefs")
  case "weather":
   lookup?.cancel()
   if data.isEmpty {preferences.removeObject(forKey:"locationKey");preferences.removeObject(forKey:"place")}
   else {lookup=Task { @MainActor in await self.weather(data) }}
  case "alerts":setAlerts(data)
  case "bell":bell(data)
  case "daily":
   do{try daily(data)}catch{say("自动备份失败，请检查磁盘空间并手动导出")}
  case "copies":
   do{
    let names=try JSONEncoder().encode(copies())
    run("backupList("+String(decoding:names,as:UTF8.self)+")")
   }catch{say("无法读取备份目录")}
  case "revealCopies":NSWorkspace.shared.open(copiesURL)
  case "restoreCopy":
   do{
    guard try copies().contains(data),!busy else{return}
    let raw=try String(contentsOf:copiesURL.appendingPathComponent(data),encoding:.utf8)
    loadSnapshot(raw)
   }catch{say("无法读取备份，当前数据未变")}
  case "desktop":configureDesktop(data)
  case "ready":
   desktopPrefs()
   let banners=preferences.bool(forKey:"alertBanner"),sound=preferences.bool(forKey:"alertSound")
   run("alertBanner=\(banners);alertSound=\(sound)")
   run("loadScene("+js(preferences.string(forKey:"scenePrefs") ?? "{}")+")")
   run("boot("+js(cached)+")"){[self] ok in
    guard ok as? Bool==true else{_=ask("本地数据异常，未覆盖原记录。请在设置中导入备份。");return}
    ready=true;schedule(cached);run("mainOpacity(\(mainOpacity));setOpacity(\(opacity))")
    if compact{run("setCompact(true)")}
   }
  case "opacity":
   if let n=Int(data){preferences.set(n,forKey:"miniAlpha");pill.alphaValue=CGFloat(opacity)/100}
  case "mainAlpha":
   if let n=Int(data){preferences.set(n,forKey:"mainAlpha");main.alphaValue=CGFloat(mainOpacity)/100}
  case "save":save(data,known:args["running"].map{$0=="1"})
  case "mini":main.miniaturize(nil)
  case "display":face.display(data);refreshMenu()
  case "expand":expand()
  case "copyWeek":
   let board=NSPasteboard.general
   board.clearContents()
   let copied=board.setString(data,forType:.string)
   run("copyWeekDone(\(copied))")
  case "export":
   let dlg=NSSavePanel();dlg.nameFieldStringValue="研究生生存日记-备份.json";dlg.allowedContentTypes=[.json]
   if dlg.runModal() == .OK,let file=dlg.url{do{try write(data,file);say("备份已导出")}catch{_=ask(error.localizedDescription)}}
  case "import":
   let dlg=NSOpenPanel();dlg.allowedContentTypes=[.json]
   if dlg.runModal() == .OK,let file=dlg.url{
    do{let text=try String(contentsOf:file,encoding:.utf8);loadSnapshot(text)}catch{_=ask(error.localizedDescription)}
   }
  default:break
  }
 }
 func write(_ raw:String,_ url:URL)throws{try raw.write(to:url,atomically:true,encoding:.utf8)}
 func save(_ raw:String,known:Bool?=nil){
  schedule(raw,known:known);if cached==raw{return}
  do{try write(raw,local);cached=raw}
  catch{run("setLocalStatus('本地保存失败，请导出备份')");say("本机写入失败")}
 }
 func loadSnapshot(_ raw:String){
  guard !busy else{return}
  let before=cached;busy=true
  run("receive("+js(raw)+",false)"){[self] v in
   guard v as? Bool==true else{busy=false;_=ask("文件格式或时间无效，原数据未替换。");return}
   if ask("将替换当前记录。应用会在本机保留恢复前的副本。",["继续","取消"]) != 0 {busy=false;return}
   do{
    guard cached==before else{busy=false;return}
    if !cached.isEmpty {try write(cached,root.appendingPathComponent("before-replace.json"))}
    try write(raw,local);cached=raw
    schedule(raw);run("receive("+js(raw)+",true)"){[self] _ in busy=false;say("数据已载入")}
   }catch{busy=false;_=ask(error.localizedDescription)}
  }
 }
}
let app=NSApplication.shared
let host=Host()
app.setActivationPolicy(.regular);app.delegate=host;app.run()
class PillView:NSView {
 var night=true
 var context="自由专注",isCounting=false,dragging=false
 var hoverArea:NSTrackingArea?
 var pendingHover:Timer?
 var foldedFrame:NSRect?
 var leftShift:CGFloat=0
 let captionFont=NSFont.systemFont(ofSize:12,weight:.medium)
 var extra:CGFloat {
  min(176,ceil((context as NSString).size(withAttributes:[.font:captionFont]).width)+12)
 }
 weak var host:Host?
 var value="25:00" {didSet{needsDisplay=true}}
 var origin=NSPoint.zero, mouse=NSPoint.zero
 var moved=false
 var click:Timer?
 override func acceptsFirstMouse(for event:NSEvent?)->Bool{true}
 var fraction:CGFloat=1
 var countUp=false,pausedTask=false
 var rest=false
 func display(_ data:String){
  let a=data.split(separator:"|",maxSplits:4,omittingEmptySubsequences:false)
  guard a.count>=3,let n=Double(a[2]),n.isFinite else{return}
  if a.count==5{isCounting=a[3]=="1";let label=String(a[4]);if label != context{fold();context=label}}
  countUp=a[1]=="2" || a[1]=="3";pausedTask=a[1]=="3";fraction=max(0,min(1,n));rest=a[1]=="1";value=String(a[0])
  setAccessibilityLabel((countUp ? "任务正计时 " : rest ? "休息 ":"专注 ")+value)
 }
 override func draw(_ rect:NSRect){
  let ctx=NSGraphicsContext.current!.cgContext
  let b=bounds.insetBy(dx:1.65,dy:1.65),r=b.height/2
  let ink = night ? (rest ? NSColor(red:0.38,green:0.92,blue:0.79,alpha:1) : NSColor(red:0.75,green:0.67,blue:1,alpha:1)) : rest ? NSColor(red:0.02,green:0.49,blue:0.41,alpha:1):NSColor(red:0.42,green:0.24,blue:0.88,alpha:1)
  let bg = night ? NSColor(red:0.07,green:0.09,blue:0.17,alpha:1) : rest ? NSColor(red:0.91,green:1,blue:0.96,alpha:1):NSColor(red:0.975,green:0.96,blue:1,alpha:1)
  let path=CGMutablePath()
  path.move(to:CGPoint(x:b.midX,y:b.maxY))
  path.addLine(to:CGPoint(x:b.maxX-r,y:b.maxY))
  path.addArc(center:CGPoint(x:b.maxX-r,y:b.midY),radius:r,startAngle:.pi/2,endAngle: -.pi/2,clockwise:true)
  path.addLine(to:CGPoint(x:b.minX+r,y:b.minY))
  path.addArc(center:CGPoint(x:b.minX+r,y:b.midY),radius:r,startAngle: -.pi/2,endAngle: -3 * .pi/2,clockwise:true)
  path.closeSubpath()
  ctx.setFillColor(bg.cgColor);ctx.addPath(path);ctx.fillPath()
  ctx.setLineWidth(2.7);ctx.setStrokeColor(ink.withAlphaComponent(0.16).blended(withFraction:0.8,of:bg)!.cgColor)
  ctx.addPath(path);ctx.strokePath()
  if fraction>0 {
   ctx.saveGState()
   let length=2*(b.width-2*r)+2*CGFloat.pi*r
   ctx.setLineCap(.round);ctx.setStrokeColor(ink.cgColor)
   if fraction<1 {ctx.setLineDash(phase:0,lengths:[length*fraction,length*1.1])}
   ctx.addPath(path);ctx.strokePath();ctx.restoreGState()
  }
  ctx.saveGState();ctx.setLineCap(.round);ctx.setLineJoin(.round);ctx.setLineWidth(1.8);ctx.setStrokeColor(ink.cgColor);ctx.setFillColor(ink.cgColor)
  ctx.translateBy(x:leftShift,y:0)
  if countUp {
   if pausedTask {
    for x in [18,24]{ctx.fill(CGRect(x:x,y:13,width:3,height:12))}
   } else {
    ctx.move(to:CGPoint(x:21,y:12));ctx.addLine(to:CGPoint(x:21,y:26))
    ctx.move(to:CGPoint(x:15,y:20));ctx.addLine(to:CGPoint(x:21,y:26));ctx.addLine(to:CGPoint(x:27,y:20));ctx.strokePath()
   }
  }else if rest{
   ctx.fillEllipse(in:CGRect(x:13,y:11,width:16,height:16));ctx.setFillColor(bg.cgColor)
   ctx.fillEllipse(in:CGRect(x:18,y:15,width:14,height:14))
   ctx.setFillColor(ink.cgColor);ctx.fillEllipse(in:CGRect(x:25,y:21,width:3.5,height:3.5))
  }else{
   ctx.strokeEllipse(in:CGRect(x:13.5,y:11.5,width:15,height:15))
   ctx.strokeEllipse(in:CGRect(x:17,y:15,width:8,height:8))
   ctx.fillEllipse(in:CGRect(x:19.5,y:17.5,width:3,height:3))
  }
  ctx.restoreGState()
  let a:[NSAttributedString.Key:Any]=[.font:NSFont.monospacedDigitSystemFont(ofSize:value.count>6 ? min(15,112/CGFloat(value.count)) : value.count>5 ? 16:18,weight:.semibold),.foregroundColor:night ? NSColor.white : NSColor(calibratedRed:0.11,green:0.12,blue:0.17,alpha:1)]
  if foldedFrame != nil {
   let style=NSMutableParagraphStyle();style.lineBreakMode = .byTruncatingTail
   let text=NSAttributedString(string:context,attributes:[.paragraphStyle:style,.font:captionFont,.foregroundColor:ink])
   text.draw(in:NSRect(x:leftShift>0 ? 13:104,y:10,width:extra-9,height:18))
  }
  let s=value as NSString,z=s.size(withAttributes:a)
  s.draw(at:NSPoint(x:leftShift+64-z.width/2,y:(bounds.height-z.height)/2),withAttributes:a)
 }
 override func mouseDown(with event:NSEvent){
  dragging=true;fold();click?.invalidate();mouse=NSEvent.mouseLocation;origin=window!.frame.origin;moved=false
 }
 override func mouseDragged(with event:NSEvent){
  let pos=NSEvent.mouseLocation,x=pos.x-mouse.x,y=pos.y-mouse.y
  if hypot(x,y)>3{moved=true}
  if moved,let w=window{
   let proposal=NSRect(origin:NSPoint(x:origin.x+x,y:origin.y+y),size:w.frame.size)
   let screen=NSScreen.screens.first{$0.frame.contains(pos)} ?? w.screen ?? NSScreen.main
   w.setFrameOrigin(screen.map{docked(proposal,$0.visibleFrame).origin} ?? proposal.origin)
  }
 }
 override func mouseUp(with event:NSEvent){
  dragging=false;if moved{snap();return}
  if event.clickCount>=2{host?.expand();return}
  click=Timer.scheduledTimer(withTimeInterval:NSEvent.doubleClickInterval,repeats:false){[weak self] _ in self?.host?.run("toggle()")}
 }
 @objc func toggle(){host?.run("toggle()")}
 @objc func full(){host?.expand()}
 @objc func pass(){fold();if let w=window{w.ignoresMouseEvents=true;w.alphaValue=0.45}}
 override func rightMouseDown(with event:NSEvent){
  click?.invalidate()
  let m=NSMenu()
  for (name,action) in [("开始 / 暂停",#selector(toggle)),("展开主窗口",#selector(full)),("鼠标穿透（点击 Dock 恢复）",#selector(pass))] {m.addItem(withTitle:name,action:action,keyEquivalent:"").target=self}
  NSMenu.popUpContextMenu(m,with:event,for:self)
 }
}
extension Host{
 func setupPill(_ frame:NSRect){
  pill=FloatWindow(contentRect:NSRect(x:frame.maxX-140,y:frame.maxY-88,width:108,height:38),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
  pill.isReleasedWhenClosed=false;pill.hidesOnDeactivate=false;pill.isOpaque=false;pill.backgroundColor = .clear;pill.level = .floating;pill.hasShadow=true
  pill.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle];pill.setFrameAutosaveName("TinyTimer");pill.setContentSize(NSSize(width:108,height:38))
  face.host=self;face.toolTip="单击开始或暂停 · 双击展开 · 右键更多 · 拖动移位";pill.contentView=face
 }
}

extension Host {
 struct Place:Codable {let latitude,longitude:Double;let name:String}
 struct Search:Decodable {let results:[Place]?}
 struct Forecast:Decodable {struct Current:Decodable {let weather_code:Int};let current:Current}
 @MainActor func weather(_ city:String) async {
  func fetch<T:Decodable>(_ url:URL,_ type:T.Type) async throws -> T {
   let (data,_) = try await URLSession.shared.data(for:URLRequest(url:url,timeoutInterval:12))
   return try JSONDecoder().decode(type,from:data)
  }
  do {
   let place:Place
   if city==preferences.string(forKey:"locationKey"),let data=preferences.data(forKey:"place"),let p=try? JSONDecoder().decode(Place.self,from:data){place=p}
   else {
    var u=URLComponents(string:"https://geocoding-api.open-meteo.com/v1/search")!
    u.queryItems=[URLQueryItem(name:"name",value:city),URLQueryItem(name:"count",value:"1"),URLQueryItem(name:"language",value:"zh")]
    guard let url=u.url,let p=try await fetch(url,Search.self).results?.first else{run("gotWeather("+js(city)+",null,'未找到城市')");return}
    guard !Task.isCancelled else{return}
    place=p
    preferences.set(try JSONEncoder().encode(p),forKey:"place")
    preferences.set(city,forKey:"locationKey")
   }
   let url=URL(string:"https://api.open-meteo.com/v1/forecast?latitude=\(place.latitude)&longitude=\(place.longitude)&current=weather_code")!
   let code=try await fetch(url,Forecast.self).current.weather_code
   if !Task.isCancelled {run("gotWeather("+js(city)+",\(code),"+js(place.name)+",\(place.latitude))")}
  } catch {if !Task.isCancelled {run("gotWeather("+js(city)+",null,'暂时无法更新')")}}
 }
}

extension Host: UNUserNotificationCenterDelegate {
 var copiesURL:URL { root.appendingPathComponent("DailyBackups",isDirectory:true) }
 func copies() throws -> [String] {
  try fm.createDirectory(at:copiesURL,withIntermediateDirectories:true)
  return try fm.contentsOfDirectory(atPath:copiesURL.path).filter{$0.range(of:"^[0-9]{4}-[0-9]{2}-[0-9]{2}\\.json$",options:.regularExpression) != nil}.sorted(by:>)
 }
 func daily(_ text:String, date:Date=Date()) throws {
  let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX");f.dateFormat="yyyy-MM-dd"
  let name=f.string(from:date)+".json"
  let list=try copies()
  if !list.contains(name){try write(text,copiesURL.appendingPathComponent(name))}
  for n in try copies().dropFirst(7){try fm.removeItem(at:copiesURL.appendingPathComponent(n))}
 }
 @objc func willSleep(){
  if ready {run("suspendClock(\(Int(Date().timeIntervalSince1970*1000)))")}
 }
 @objc func didWake(){
  if ready {run("wakeClock()")}
 }
 func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler done:@escaping (UNNotificationPresentationOptions)->Void){done([.banner,.list])}
 func userNotificationCenter(_ center:UNUserNotificationCenter,didReceive response:UNNotificationResponse,withCompletionHandler done:@escaping ()->Void){
  DispatchQueue.main.async{self.expand()};done()
 }
 func setAlerts(_ data:String){
  preferences.set(data.hasSuffix("|1"),forKey:"alertSound")
  let enabled=data.hasPrefix("1|")
  preferences.set(enabled,forKey:"alertBanner")
  if enabled{
   UNUserNotificationCenter.current().requestAuthorization(options:[.alert]){ok,_ in
    if !ok{DispatchQueue.main.async {
     self.preferences.set(false,forKey:"alertBanner")
     self.run("alertBanner=false;message('系统通知未启用，可在系统设置的通知中允许')")
    }}
   }
  }
 }
 func bell(_ text:String){
  if preferences.bool(forKey:"alertSound"){NSSound(named:"Tink")?.play()}
  if preferences.bool(forKey:"alertBanner"){
   let note=UNMutableNotificationContent();note.title=title;note.body=text
   UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:"GradGuideTimer",content:note,trigger:nil)){err in
    if err != nil{DispatchQueue.main.async{self.say("通知发送失败，请检查系统通知设置")}}
   }
  }
 }
}

extension Host {
 var menuEnabled:Bool { !preferences.bool(forKey:"hideMenuTimer") }
 var menuOnly:Bool { menuEnabled && preferences.bool(forKey:"menuOnly") }
 var snapping:Bool { !preferences.bool(forKey:"noSnap") }
 var hover:Bool { !preferences.bool(forKey:"noHover") }
 func desktopPrefs(){
  run("desktopPrefs=[\(menuEnabled),\(menuOnly),\(hover),\(snapping)]")
 }
 func configureDesktop(_ bits:String){
  let a=bits.split(separator:"|")
  guard a.count==4 else{return}
  preferences.set(a[0]=="0",forKey:"hideMenuTimer")
  preferences.set(a[1]=="1" && a[0]=="1",forKey:"menuOnly")
  preferences.set(a[2]=="0",forKey:"noHover")
  preferences.set(a[3]=="0",forKey:"noSnap")
  setupMenuTimer();desktopPrefs()
  if compact {if menuOnly{face.fold();pill.orderOut(nil)}else{pill.orderFrontRegardless()}}
 }
 func setupMenuTimer(){
  if !menuEnabled {
   if let item=menuTimer { NSStatusBar.system.removeStatusItem(item);menuTimer=nil }
   return
  }
  if menuTimer == nil {
   let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
   menuTimer=item
   item.button?.font=NSFont.monospacedDigitSystemFont(ofSize:13,weight:.medium)
   let menu=NSMenu()
   let name=NSMenuItem(title:title,action:nil,keyEquivalent:"");menu.addItem(name)
   for (label,sel) in [("开始 / 暂停",#selector(menuToggle)),("结束计时",#selector(menuFinish)),("打开主窗口",#selector(expandFromMenu)),("显示桌面胶囊",#selector(menuPill)),("设置…",#selector(timerPrefs))]{
    if label=="打开主窗口"{menu.addItem(.separator())}
    menu.addItem(withTitle:label,action:sel,keyEquivalent:"").target=self
   }
   item.menu=menu
  }
  refreshMenu()
 }
 @objc func menuToggle(){run("toggle()")}
 @objc func menuFinish(){run("finish()")}
 @objc func expandFromMenu(){expand()}
 @objc func timerPrefs(){expand();run("if(!$('modal').open) backup()")}
 @objc func menuPill(){
  preferences.set(false,forKey:"menuOnly");desktopPrefs()
  if compact{pill.ignoresMouseEvents=false;pill.alphaValue=CGFloat(opacity)/100;pill.orderFrontRegardless()}else{main.miniaturize(nil)}
 }
 func refreshMenu(){
  guard let item=menuTimer else{return}
  let symbol = !face.isCounting ? "pause.circle.fill" : face.countUp ? "arrow.up.circle.fill" : face.rest ? "moon.fill" : "clock.fill"
  if lastMenuIcon != symbol || item.button?.image==nil {
   lastMenuIcon=symbol
   let image=NSImage(systemSymbolName:symbol,accessibilityDescription:symbol)?.withSymbolConfiguration(.init(pointSize:17,weight:.semibold))
   image?.isTemplate=true
   item.button?.image=image
   item.button?.imagePosition = .imageLeading
   item.button?.imageScaling = .scaleProportionallyDown
  }
  let next=face.value
  if item.button?.title != next {item.button?.title=next}
  if item.button?.toolTip==face.context && item.menu?.item(at:1)?.title==(face.isCounting ? "暂停计时":"开始 / 继续"){return}
  item.button?.toolTip=face.context
  item.menu?.item(at:0)?.title=String(face.context.prefix(32))
  item.menu?.item(at:1)?.title=face.isCounting ? "暂停计时":"开始 / 继续"
 }
}
extension PillView {
 func fold(){
  pendingHover?.invalidate()
  if let old=foldedFrame {foldedFrame=nil;leftShift=0;window?.setFrame(old,display:true);needsDisplay=true}
 }
 func unfold(){
  guard let w=window,w.isVisible,host?.hover==true,!w.ignoresMouseEvents,foldedFrame==nil,!dragging else{return}
  let f=w.frame,screen=w.screen?.visibleFrame ?? f
  let size=extra
  var target=f;target.size.width+=size
  leftShift=0
  if target.maxX>screen.maxX{target.origin.x-=size;leftShift=size}
  foldedFrame=f;w.setFrame(target,display:true);needsDisplay=true
 }
 override func updateTrackingAreas(){
  super.updateTrackingAreas()
  if let t=hoverArea{removeTrackingArea(t)}
  let area=NSTrackingArea(rect:.zero,options:[.mouseEnteredAndExited,.activeAlways,.inVisibleRect],owner:self,userInfo:nil)
  hoverArea=area;addTrackingArea(area)
 }
 override func mouseEntered(with event:NSEvent){
  pendingHover?.invalidate()
  pendingHover=Timer.scheduledTimer(withTimeInterval:0.28,repeats:false){[weak self] _ in self?.unfold()}
 }
 override func mouseExited(with event:NSEvent){
  pendingHover?.invalidate()
  pendingHover=Timer.scheduledTimer(withTimeInterval:0.12,repeats:false){[weak self] _ in
   guard let self=self,let w=self.window,!w.frame.contains(NSEvent.mouseLocation) else{return}
   self.fold()
  }
 }
 func docked(_ frame:NSRect,_ screen:NSRect)->NSRect{
  let r=screen.insetBy(dx:5,dy:5)
  var f=frame
  let magnet:CGFloat = host?.snapping==true ? 48:0
  if f.minX<=r.minX+magnet{f.origin.x=r.minX}
  else if f.maxX>=r.maxX-magnet{f.origin.x=r.maxX-f.width}
  if f.minY<=r.minY+magnet{f.origin.y=r.minY}
  else if f.maxY>=r.maxY-magnet{f.origin.y=r.maxY-f.height}
  return f
 }
 func snap(){
  guard let w=window,let screen=w.screen ?? NSScreen.main else{return}
  let f=docked(w.frame,screen.visibleFrame)
  w.setFrame(f,display:true)
  w.saveFrame(usingName:"TinyTimer")
 }
}
