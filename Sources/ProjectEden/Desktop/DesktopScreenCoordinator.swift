import AppKit

final class DesktopScreenCoordinator {
    var onChange: ((NSScreen) -> Void)?
    private var observer: NSObjectProtocol?

    func start() {
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let screen = NSScreen.screens.first ?? NSScreen.main else { return }
            self?.onChange?(screen)
        }
    }

    func stop() {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        observer = nil
    }

    static var primaryScreen: NSScreen? {
        NSScreen.screens.first ?? NSScreen.main
    }
}
