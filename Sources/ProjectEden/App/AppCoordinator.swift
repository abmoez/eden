import AppKit
import ServiceManagement
import EdenCore

final class AppCoordinator {
    let engine: SimulationEngine
    let model: EcosystemModel
    let wallpaper = DesktopWallpaperController()
    let store = EcosystemStore.applicationSupport()
    private let menu: MenuBarController
    private var saveTimer: Timer?
    private var sleepObservers: [NSObjectProtocol] = []
    private let defaults = UserDefaults.standard
    private let saveQueue = DispatchQueue(label: "com.projecteden.save")
    private let cursorTracker = CursorTracker()
    private let audioTap = SystemAudioTap()
    private var cursorShy: Bool
    private var followMusic: Bool

    init() {
        let screen = DesktopScreenCoordinator.primaryScreen
        let width = Double(screen?.frame.width ?? 1440)
        let height = Double(screen?.frame.height ?? 900)
        let loaded = store.load()
        switch loaded {
        case .success(let file):
            engine = SimulationEngine(ecosystem: file.ecosystem)
            engine.speed = Self.allowedSpeed(file.speed)
            engine.lowPower = file.lowPower
            EdenLog.info(EdenLog.app, "Restored ecosystem age \(Int(file.ecosystem.age))s with \(file.ecosystem.organisms.count) organisms")
        case .failure(let failure):
            engine = SimulationEngine.makeNewWorld(width: width, height: height)
            engine.speed = Self.allowedSpeed(defaults.object(forKey: Keys.speed) as? Double ?? 1)
            engine.lowPower = defaults.bool(forKey: Keys.lowPower)
            if failure != .missing {
                EdenLog.error(EdenLog.app, "Save could not be used (\(failure)). Started a new world.")
            }
        }
        engine.resize(width: width, height: height)
        model = EcosystemModel()
        menu = MenuBarController(model: model)
        cursorShy = defaults.object(forKey: Keys.cursorShy) as? Bool ?? true
        followMusic = defaults.object(forKey: Keys.followMusic) as? Bool ?? true
        model.coordinator = self
        if case .failure(let failure) = loaded, failure != .missing {
            model.statusMessage = Self.message(for: failure)
        }
        model.refresh()
    }

    func start() {
        wallpaper.start(engine: engine)
        wallpaper.setLowPower(engine.lowPower)
        wallpaper.scene?.sampleInfluence = { [weak self] in
            self?.currentInfluence() ?? .idle
        }
        audioTap.onFailure = { [weak self] message in
            DispatchQueue.main.async {
                self?.model.musicStatus = message
            }
        }
        if followMusic {
            audioTap.start()
        }
        model.placement = wallpaper.placement.rawValue
        if wallpaper.placement == .fallbackWindow {
            model.statusMessage = wallpaper.placementDetail
        }
        observeSleep()
        saveTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            self?.saveSoon()
        }
        saveSoon()
        model.refresh()
        EdenLog.info(EdenLog.app, "Project Eden is running")
    }

    func shutdown() {
        saveTimer?.invalidate()
        audioTap.stop()
        engine.suspended = true
        wallpaper.setRenderingPaused(true)
        saveBlocking()
        wallpaper.stop()
        for observer in sleepObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    func togglePause() {
        engine.paused.toggle()
        saveSoon()
    }

    func dropFood() {
        engine.dropFood()
        saveSoon()
    }

    func triggerMutation() {
        engine.triggerMutation()
        saveSoon()
    }

    func setSpeed(_ speed: Double) {
        engine.speed = Self.allowedSpeed(speed)
        defaults.set(engine.speed, forKey: Keys.speed)
        saveSoon()
    }

    func setCursorShy(_ enabled: Bool) {
        cursorShy = enabled
        defaults.set(enabled, forKey: Keys.cursorShy)
    }

    func setFollowMusic(_ enabled: Bool) {
        followMusic = enabled
        defaults.set(enabled, forKey: Keys.followMusic)
        if enabled {
            audioTap.start()
        } else {
            audioTap.stop()
            model.musicStatus = "Off"
        }
    }

    var musicStatusText: String {
        guard followMusic else { return "Off" }
        if !audioTap.running { return model.musicStatus }
        let beat = audioTap.currentBeat(dt: 0)
        if beat.audible, beat.tempo > 0 {
            return "\(Int(beat.tempo.rounded())) BPM"
        }
        return audioTap.running ? "Listening" : model.musicStatus
    }

    func setLowPower(_ enabled: Bool) {
        engine.lowPower = enabled
        defaults.set(enabled, forKey: Keys.lowPower)
        wallpaper.setLowPower(enabled)
        saveSoon()
    }

    func resetWorld() {
        store.backupCurrent()
        engine.reset()
        wallpaper.noteReset()
        saveSoon()
        EdenLog.info(EdenLog.app, "World reset")
    }

    func saveNow() {
        saveBlocking()
        model.statusMessage = nil
    }

    var cursorShyEnabled: Bool { cursorShy }
    var followMusicEnabled: Bool { followMusic }

    var launchAtLoginEnabled: Bool {
        switch SMAppService.mainApp.status {
        case .enabled, .requiresApproval:
            return true
        default:
            return false
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                model.launchMessage = "If macOS asks, allow Project Eden in Login Items."
            } else {
                try SMAppService.mainApp.unregister()
                model.launchMessage = nil
            }
            defaults.set(enabled, forKey: Keys.launchAtLogin)
        } catch {
            model.launchMessage = "Login item could not be changed. \(error.localizedDescription)"
            EdenLog.error(EdenLog.app, "Launch at login failed: \(error.localizedDescription)")
        }
    }

    private func observeSleep() {
        let center = NSWorkspace.shared.notificationCenter
        let sleepNames: [Notification.Name] = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification
        ]
        let wakeNames: [Notification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification
        ]
        for name in sleepNames {
            sleepObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.systemSleep()
            })
        }
        for name in wakeNames {
            sleepObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.systemWake()
            })
        }
    }

    private func currentInfluence() -> WorldInfluence {
        let cursor = cursorShy ? cursorTracker.sample(windowFrame: wallpaper.windowFrame) : (position: nil, activity: 0)
        let beat = followMusic ? audioTap.currentBeat(dt: 1.0 / 30.0) : (pulse: 0, tempo: 0, audible: false)
        return WorldInfluence(
            cursor: cursor.position,
            cursorActivity: cursor.activity,
            beat: beat.pulse,
            tempo: beat.tempo,
            musicAudible: beat.audible
        )
    }

    private func systemSleep() {
        audioTap.stop()
        engine.suspended = true
        wallpaper.setRenderingPaused(true)
        saveBlocking()
        EdenLog.info(EdenLog.app, "Display or system sleep; simulation suspended")
    }

    private func systemWake() {
        if followMusic { audioTap.start() }
        engine.suspended = false
        if !engine.paused {
            wallpaper.setRenderingPaused(false)
        }
        EdenLog.info(EdenLog.app, "Wake; simulation resumed without catching up idle time")
    }

    private func saveSoon() {
        let file = snapshot()
        let store = store
        saveQueue.async {
            do {
                try store.save(file)
            } catch {
                EdenLog.error(EdenLog.app, "Save failed: \(error.localizedDescription)")
            }
        }
    }

    private func saveBlocking() {
        let file = snapshot()
        saveQueue.sync {
            do {
                try store.save(file)
                DispatchQueue.main.async { [weak self] in
                    self?.model.statusMessage = nil
                }
            } catch {
                let message = "The world could not be saved. \(error.localizedDescription)"
                EdenLog.error(EdenLog.app, message)
                DispatchQueue.main.async { [weak self] in
                    self?.model.statusMessage = message
                }
            }
        }
    }

    private func snapshot() -> SaveFile {
        SaveFile(ecosystem: engine.ecosystem, speed: engine.speed, lowPower: engine.lowPower)
    }

    private static func allowedSpeed(_ speed: Double) -> Double {
        if abs(speed - 0.5) < 0.2 { return 0.5 }
        if abs(speed - 2) < 0.4 { return 2 }
        return 1
    }

    private static func message(for failure: LoadFailure) -> String {
        switch failure {
        case .missing:
            return ""
        case .corrupt, .invalid:
            return "The saved world was unreadable, so Eden started fresh. A copy was kept as ecosystem.corrupt.json."
        case .incompatible(let version):
            return "The saved world used schema \(version), so Eden started fresh."
        }
    }

    private enum Keys {
        static let speed = "eden.speed"
        static let lowPower = "eden.lowPower"
        static let launchAtLogin = "eden.launchAtLogin"
        static let cursorShy = "eden.cursorShy"
        static let followMusic = "eden.followMusic"
    }
}
