import CoreGraphics
import Foundation
let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
for (i, w) in l.enumerated() {
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    if ["overlay", "fsapp"].contains(owner) || i < 6 {
        print(i, owner, w[kCGWindowLayer as String] ?? "", w[kCGWindowBounds as String] ?? "")
    }
}
