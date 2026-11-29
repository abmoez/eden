import AppKit
import CoreGraphics
import EdenCore

/// Reads the pointer without taking clicks, so the wallpaper can stay behind the icons.
final class CursorTracker {
    private var lastLocation = NSEvent.mouseLocation
    private var lastTime = CACurrentMediaTime()
    private var activity = 0.0
    private var coveredCache = false
    private var coveredAt = 0.0
    private var coveredPoint = NSPoint.zero

    func sample(windowFrame: CGRect) -> (position: Vector2?, activity: Double) {
        let now = CACurrentMediaTime()
        let dt = min(0.1, max(0.001, now - lastTime))
        lastTime = now
        let mouse = NSEvent.mouseLocation
        let moved = hypot(mouse.x - lastLocation.x, mouse.y - lastLocation.y)
        lastLocation = mouse
        let speed = moved / dt
        let target = min(1, speed / 350)
        activity += (target - activity) * min(1, dt * 7)
        if activity < 0.05 { activity = 0 }

        if now - coveredAt > 0.2 || hypot(mouse.x - coveredPoint.x, mouse.y - coveredPoint.y) > 24 {
            coveredCache = Self.coveredByAppWindow(mouse)
            coveredAt = now
            coveredPoint = mouse
        }
        guard windowFrame.contains(mouse), !coveredCache else {
            return (nil, activity)
        }
        return (
            Vector2(x: mouse.x - windowFrame.minX, y: mouse.y - windowFrame.minY),
            activity
        )
    }

    /// A normal window (layer 0 or higher) hides the wallpaper, so the cursor should not push creatures there.
    private static func coveredByAppWindow(_ mouse: CGPoint) -> Bool {
        guard let screen = NSScreen.screens.first ?? NSScreen.main else { return false }
        let flippedY = screen.frame.maxY - mouse.y
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        for entry in info {
            let layer = entry[kCGWindowLayer as String] as? Int ?? 0
            guard layer >= 0 else { continue }
            let owner = entry[kCGWindowOwnerName as String] as? String ?? ""
            if owner == "Project Eden" || owner == "Window Server" { continue }
            guard let bounds = entry[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
            let rect = CGRect(
                x: bounds["X"] ?? 0,
                y: bounds["Y"] ?? 0,
                width: bounds["Width"] ?? 0,
                height: bounds["Height"] ?? 0
            )
            if rect.width < 8 || rect.height < 8 { continue }
            if rect.contains(CGPoint(x: mouse.x, y: flippedY)) { return true }
        }
        return false
    }
}
