import AppKit
import SwiftUI

final class MenuBarController: NSObject, NSMenuDelegate {
    let model: EcosystemModel
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let popover = NSPopover()
    private var refreshTimer: Timer?

    init(model: EcosystemModel) {
        self.model = model
        super.init()
        if let button = statusItem.button {
            button.image = VisualTheme.menuBarIcon()
            button.imagePosition = .imageOnly
            button.toolTip = "Project Eden"
        }
        menu.delegate = self
        statusItem.menu = menu
        rebuildMenu()
        let host = NSHostingController(rootView: EdenControlView(model: model))
        host.view.frame = NSRect(x: 0, y: 0, width: 332, height: 620)
        popover.contentViewController = host
        popover.behavior = .transient
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.contentSize = NSSize(width: 332, height: 620)
    }

    func menuWillOpen(_ menu: NSMenu) {
        model.refresh()
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        let open = NSMenuItem(title: "Open Eden Controls", action: #selector(openControls), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())
        let pauseTitle = model.summary.paused ? "Resume" : "Pause"
        add(pauseTitle, #selector(togglePause))
        add("Drop Food", #selector(dropFood))
        add("Trigger Mutation", #selector(triggerMutation))
        add("Reset World…", #selector(resetWorld))
        menu.addItem(.separator())
        add("Save Now", #selector(saveNow))
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Eden", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }

    private func add(_ title: String, _ action: Selector) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
    }

    @objc private func openControls() {
        DispatchQueue.main.async { [weak self] in
            self?.showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        model.refresh()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        startRefreshing()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(popoverClosed),
            name: NSPopover.didCloseNotification,
            object: popover
        )
    }

    @objc private func popoverClosed() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    private func startRefreshing() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            self?.model.refresh()
        }
    }

    @objc private func togglePause() { model.togglePause() }
    @objc private func dropFood() { model.dropFood() }
    @objc private func triggerMutation() { model.triggerMutation() }
    @objc private func saveNow() { model.save() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func resetWorld() {
        let alert = NSAlert()
        alert.messageText = "Reset the world?"
        alert.informativeText = "The current ecosystem will be replaced with a new one. A backup of the last save is kept."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Reset World")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn {
            model.reset()
        }
    }
}
