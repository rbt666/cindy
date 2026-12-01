import Cocoa
import ApplicationServices
guard CommandLine.arguments.count == 2, let pid=Int32(CommandLine.arguments[1]), let app=NSRunningApplication(processIdentifier:pid), app.bundleURL?.lastPathComponent=="Electron.app" else {exit(1)}
let root = AXUIElementCreateApplication(app.processIdentifier)
func attr(_ el: AXUIElement,_ key:String)->CFTypeRef? {var out:CFTypeRef?; AXUIElementCopyAttributeValue(el,key as CFString,&out); return out}
func val(_ e:AXUIElement,_ k:String)->String {attr(e,k) as? String ?? ""}

func kids(_ e:AXUIElement)->[AXUIElement]{attr(e,"AXChildren") as? [AXUIElement] ?? []}
func find(_ e:AXUIElement,_ pred:(AXUIElement)->Bool)->AXUIElement?{if pred(e){return e}; for c in kids(e){if let f=find(c,pred){return f}};return nil}
func name(_ e:AXUIElement)->String{let t=val(e,"AXTitle");return t.isEmpty ? val(e,"AXDescription"):t}
func par(_ e:AXUIElement)->AXUIElement{attr(e,"AXParent") as! AXUIElement}
AXUIElementSetAttributeValue(root,"AXManualAccessibility" as CFString,kCFBooleanTrue)
app.activate(options:[.activateAllWindows]);AXUIElementSetAttributeValue(root,"AXEnhancedUserInterface" as CFString,kCFBooleanTrue);Thread.sleep(forTimeInterval:0.5)
let names=["Local tab A","Local tab B"]
let b=find(root,{val($0,"AXRole")=="AXButton" && name($0)==names[0]})!
var panel=b
for _ in 0..<12 { if find(panel,{name($0)=="Chat file drop area"}) != nil {break};panel=par(panel) }
func marker()->String{
 guard let drop=find(panel,{name($0)=="Chat file drop area"}) else{return ""}
 let node=find(drop,{ e in
 guard val(e,"AXRole")=="AXStaticText" else{return false}
 let v=[val(e,"AXValue"),name(e)].first(where:{$0.hasPrefix("Worker ")}) ?? ""
 return v.hasPrefix("Worker A history entry") || v.hasPrefix("Worker B history entry")
 })
 guard let row = node.flatMap({e in [val(e,"AXValue"),name(e)].first(where:{$0.hasPrefix("Worker ")})}) else {return ""};return String(row.prefix(16))
}
func now()->Double{ProcessInfo.processInfo.systemUptime}
var known=[Int:String]()
// Calibrate using settled markers for each target and reject ambiguous results.
for index in [0,1,0] {
 guard let btn=find(panel,{val($0,"AXRole")=="AXButton" && name($0)==names[index]}) else {exit(4)}
 guard AXUIElementPerformAction(btn,"AXPress" as CFString) == .success else {exit(5)}
 Thread.sleep(forTimeInterval:4)
 let m=marker()
 guard m.hasPrefix(index==0 ? "Worker A history" : "Worker B history") else {print("marker mismatch",index);exit(11)}
 if m.isEmpty || (known[index] != nil && known[index] != m) {print("invalid calibration",index);exit(6)}
 known[index]=m
}
guard known[0] != known[1] else {print("ambiguous markers");exit(7)}
for round in 1...5 {for index in [1,0] {
 guard let btn=find(panel,{val($0,"AXRole")=="AXButton" && name($0)==names[index]}),marker()==known[1-index] else {print("unexpected starting tab");exit(8)}
 let epoch=Date().timeIntervalSince1970;let start=now()
 let result=AXUIElementPerformAction(btn,"AXPress" as CFString)
 var ok=false
 while now()-start < 8 {if marker()==known[index]{ok=true;break};Thread.sleep(forTimeInterval:0.015)}
 print(round,index,Int(epoch*1000),Int((now()-start)*1000),ok,result.rawValue);fflush(stdout)
 if !ok {exit(9)}
 Thread.sleep(forTimeInterval:1.6)
}}
