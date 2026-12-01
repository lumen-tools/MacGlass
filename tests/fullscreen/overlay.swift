import AppKit
// usage: overlay <panel 0/1> <nonactivating at init 0/1> <nonactivating added later 0/1> <activate self first 0/1> <titled first 0/1>
let a = CommandLine.arguments.dropFirst().map { $0 == "1" }
let (panel, nonInit, nonLater, activate, titled) = (a[0], a[1], a[2], a[3], a[4])
let app = NSApplication.shared
app.setActivationPolicy(.regular)
final class P: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
let rect = NSRect(x: 100, y: 100, width: 400, height: 300)
var style: NSWindow.StyleMask = titled ? [.titled, .closable, .miniaturizable, .resizable] : [.borderless, .resizable]
if nonInit { style.insert(.nonactivatingPanel) }
let w: NSWindow = panel ? P(contentRect: rect, styleMask: style, backing: .buffered, defer: false)
                        : NSWindow(contentRect: rect, styleMask: style, backing: .buffered, defer: false)
if let p = w as? NSPanel { p.hidesOnDeactivate = false }
w.backgroundColor = .red
w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .fullScreenNone]
w.level = .floating
w.makeKeyAndOrderFront(nil)
if activate { app.activate(ignoringOtherApps: true) }
DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
    if nonLater { w.styleMask = [.borderless, .resizable, .nonactivatingPanel] }
    else if titled { w.styleMask = [.borderless, .resizable] }
    w.ignoresMouseEvents = true
}
Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in if !w.isVisible { w.orderFront(nil) } }
app.run()
