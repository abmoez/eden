import AppKit
import SpriteKit
import EdenCore

final class DesktopWallpaperController {
    private(set) var placement: DesktopPlacement = .behindIcons
    private(set) var placementDetail = "Not started"
    private var window: DesktopWindow?
    private var view: SKView?
    private(set) var scene: EdenScene?
    var windowFrame: CGRect { window?.frame ?? .zero }
    private let screens = DesktopScreenCoordinator()
    private var engine: SimulationEngine?

    func start(engine: SimulationEngine) {
        self.engine = engine
        guard let screen = DesktopScreenCoordinator.primaryScreen else {
            placementDetail = "No display is available."
            EdenLog.error(EdenLog.app, placementDetail)
            return
        }
        let window = DesktopWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        DesktopWindowConfigurator.apply(window, on: screen, placement: .behindIcons)
        let skView = SKView(frame: window.contentView?.bounds ?? screen.frame)
        skView.autoresizingMask = [.width, .height]
        skView.preferredFramesPerSecond = engine.lowPower ? 12 : 30
        skView.ignoresSiblingOrder = true
        skView.shouldCullNonVisibleNodes = true
        skView.allowsTransparency = false
        skView.showsFPS = false
        skView.showsNodeCount = false
        let scene = EdenScene(size: skView.bounds.size, engine: engine)
        scene.scaleMode = .resizeFill
        skView.presentScene(scene)
        window.contentView = skView
        window.orderFrontRegardless()
        self.window = window
        self.view = skView
        self.scene = scene

        placement = DesktopWindowConfigurator.verify(window)
        if placement != .behindIcons {
            let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow))
            window.level = NSWindow.Level(rawValue: desktopLevel + 19)
            window.orderFrontRegardless()
            placement = DesktopWindowConfigurator.verify(window)
        }
        if placement != .behindIcons {
            DesktopWindowConfigurator.apply(window, on: screen, placement: .fallbackWindow)
            window.orderBack(nil)
            placement = .fallbackWindow
            placementDetail = "Public desktop levels did not sit between the wallpaper and Finder icons. Eden is using a click-through window behind normal apps."
        } else {
            placementDetail = "Window level \(window.level.rawValue) is above the system wallpaper and below Finder's desktop icons."
        }
        EdenLog.info(EdenLog.app, "Desktop placement: \(placement.rawValue). \(placementDetail)")
        writeReport()

        screens.onChange = { [weak self] screen in
            self?.layout(on: screen)
        }
        screens.start()
        layout(on: screen)
    }

    func stop() {
        screens.stop()
        view?.presentScene(nil)
        window?.orderOut(nil)
        window?.close()
        window = nil
        view = nil
        scene = nil
    }

    func setLowPower(_ enabled: Bool) {
        view?.preferredFramesPerSecond = enabled ? 12 : 30
        scene?.setLowPower(enabled)
    }

    func setRenderingPaused(_ paused: Bool) {
        scene?.isPaused = paused
    }

    func noteReset() {
        scene?.noteReset()
    }

    private func layout(on screen: NSScreen) {
        guard let window, let view, let scene, let engine else { return }
        window.setFrame(screen.frame, display: true)
        view.frame = window.contentView?.bounds ?? CGRect(origin: .zero, size: screen.frame.size)
        let bounds = view.bounds.size
        guard bounds.width > 100, bounds.height > 100 else { return }
        scene.size = bounds
        engine.resize(width: bounds.width, height: bounds.height)
    }

    private func writeReport() {
        let directory = EcosystemStore.applicationSupport().directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let report = """
        placement: \(placement.rawValue)
        detail: \(placementDetail)
        level: \(window?.level.rawValue ?? 0)
        frame: \(String(describing: window?.frame ?? .zero))
        """
        let url = directory.appendingPathComponent("placement.txt")
        try? report.write(to: url, atomically: true, encoding: .utf8)
    }
}
