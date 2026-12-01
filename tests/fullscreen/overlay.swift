import AppKit
// usage: overlay <variant>  A=NSWindow regular  B=NSPanel nonactivating regular  C=NSWindow accessory  D=NSPanel nonactivating accessory
let v = CommandLine.arguments[1]
let app = NSApplication.shared
app.setActivationPolicy((v == "C" || v == "D") ? .accessory : .regular)
let rect = NSRect(x: 100, y: 100, width: 400, height: 300)
let w: NSWindow
if v == "B" || v == "D" || v == "E" {
    w = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel, .resizable], backing: .buffered, defer: false)
    (w as! NSPanel).hidesOnDeactivate = false
    (w as! NSPanel).isFloatingPanel = true
} else {
    w = NSWindow(contentRect: rect, styleMask: [.borderless, .resizable], backing: .buffered, defer: false)
}
w.title = "OVERLAY-\(v)"
w.backgroundColor = .red
w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .fullScreenNone]
w.level = .floating
w.ignoresMouseEvents = true
w.orderFrontRegardless()
// like MacGlass' timer: reorder if needed
Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in if !w.isVisible { w.orderFront(nil) } }
app.run()
