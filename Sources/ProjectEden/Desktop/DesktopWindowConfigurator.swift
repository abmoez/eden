import AppKit
import CoreGraphics

enum DesktopPlacement: String {
    case behindIcons = "Behind desktop icons"
    case fallbackWindow = "Fallback window"
}

enum DesktopWindowConfigurator {
    static func apply(_ window: NSWindow, on screen: NSScreen, placement: DesktopPlacement) {
        window.styleMask = [.borderless]
        window.isOpaque = true
        window.backgroundColor = VisualTheme.background
        window.hasShadow = false
        window.isMovable = false
        window.ignoresMouseEvents = true
        window.hidesOnDeactivate = false
        window.canHide = false
        window.isReleasedWhenClosed = false
        window.isExcludedFromWindowsMenu = true
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.animationBehavior = .none
        switch placement {
        case .behindIcons:
            let level = Int(CGWindowLevelForKey(.desktopIconWindow)) - 1
            window.level = NSWindow.Level(rawValue: level)
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        case .fallbackWindow:
            window.level = .normal
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        }
        window.setFrame(screen.frame, display: true)
    }

    static func verify(_ window: NSWindow) -> DesktopPlacement {
        let ours = window.level.rawValue
        let iconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
        let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow))
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        var finderIconLayer: Int?
        var wallpaperLayer: Int?
        for entry in info {
            let owner = entry[kCGWindowOwnerName as String] as? String ?? ""
            let name = entry[kCGWindowName as String] as? String ?? ""
            let layer = entry[kCGWindowLayer as String] as? Int ?? 0
            if owner == "Finder", layer == iconLevel {
                finderIconLayer = layer
            }
            if owner == "Wallpaper" || name == "Wallpaper" {
                wallpaperLayer = max(wallpaperLayer ?? layer, layer)
            }
        }
        let aboveWallpaper = wallpaperLayer.map { ours > $0 } ?? (ours > desktopLevel)
        if let finderIconLayer, ours < finderIconLayer, aboveWallpaper {
            return .behindIcons
        }
        return .fallbackWindow
    }
}

final class DesktopWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override var acceptsFirstResponder: Bool { false }
}
