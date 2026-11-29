import AppKit
import SwiftUI
import EdenCore

final class EcosystemModel: ObservableObject {
    @Published var summary: EcosystemSummary = .empty
    @Published var organisms: [OrganismSummary] = []
    @Published var selectedID: UUID?
    @Published var statusMessage: String?
    @Published var launchAtLogin = false
    @Published var launchMessage: String?
    @Published var placement = DesktopPlacement.behindIcons.rawValue
    @Published var confirmReset = false
    @Published var cursorShy = true
    @Published var followMusic = true
    @Published var musicStatus = "Listening"

    weak var coordinator: AppCoordinator?

    func refresh() {
        guard let coordinator else { return }
        summary = coordinator.engine.summary
        let next = coordinator.engine.organismSummaries
        organisms = next.count > 48 ? Array(next.prefix(48)) : next
        if let selectedID, !next.contains(where: { $0.id == selectedID }) {
            self.selectedID = nil
        }
        launchAtLogin = coordinator.launchAtLoginEnabled
        placement = coordinator.wallpaper.placement.rawValue
        cursorShy = coordinator.cursorShyEnabled
        followMusic = coordinator.followMusicEnabled
        musicStatus = coordinator.musicStatusText
    }

    var selectedOrganism: OrganismSummary? {
        organisms.first { $0.id == selectedID } ?? coordinator?.engine.organismSummaries.first { $0.id == selectedID }
    }

    func togglePause() {
        coordinator?.togglePause()
        refresh()
    }

    func dropFood() {
        coordinator?.dropFood()
        refresh()
    }

    func triggerMutation() {
        coordinator?.triggerMutation()
        refresh()
    }

    func save() {
        coordinator?.saveNow()
        refresh()
    }

    func requestReset() {
        confirmReset = true
    }

    func reset() {
        coordinator?.resetWorld()
        confirmReset = false
        refresh()
    }

    func setSpeed(_ speed: Double) {
        coordinator?.setSpeed(speed)
        refresh()
    }

    func setLowPower(_ enabled: Bool) {
        coordinator?.setLowPower(enabled)
        refresh()
    }

    func setCursorShy(_ enabled: Bool) {
        coordinator?.setCursorShy(enabled)
        refresh()
    }

    func setFollowMusic(_ enabled: Bool) {
        coordinator?.setFollowMusic(enabled)
        refresh()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        coordinator?.setLaunchAtLogin(enabled)
        refresh()
    }
}
