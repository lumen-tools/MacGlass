import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.regular)
final class D: NSObject, NSApplicationDelegate {
    var w: NSWindow!
    func applicationDidFinishLaunching(_ n: Notification) {
        w = NSWindow(contentRect: NSRect(x: 50, y: 50, width: 600, height: 400), styleMask: [.titled, .resizable, .closable, .miniaturizable], backing: .buffered, defer: false)
        w.title = "FSAPP"
        w.backgroundColor = .blue
        w.collectionBehavior = [.fullScreenPrimary]
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.w.toggleFullScreen(nil) }
    }
}
let d = D(); app.delegate = d
app.run()
