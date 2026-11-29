import SwiftUI

struct EdenControlView: View {
    @ObservedObject var model: EcosystemModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                counts
                actions
                speed
                OrganismInspectorView(
                    organisms: model.organisms,
                    selectedID: $model.selectedID,
                    selected: model.selectedOrganism
                )
                notes
                settings
                if let statusMessage = model.statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .padding(16)
        }
        .frame(width: 332)
        .frame(maxHeight: 640)
        .background(Color(red: 0.07, green: 0.08, blue: 0.12))
        .preferredColorScheme(.dark)
        .confirmationDialog(
            "Reset the world?",
            isPresented: $model.confirmReset,
            titleVisibility: .visible
        ) {
            Button("Reset World", role: .destructive) { model.reset() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The current ecosystem is replaced. A backup of the last save is kept.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Eden")
                    .font(.title2.weight(.semibold))
                Spacer()
                Text(model.summary.paused ? "Paused" : "Alive")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(model.summary.paused ? Color.orange.opacity(0.25) : Color.teal.opacity(0.28), in: Capsule())
            }
            Text("A little world, always alive.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Age \(formatAge(model.summary.age))   ·   \(speedLabel)   ·   \(model.musicStatus)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var counts: some View {
        VStack(spacing: 6) {
            countRow("Organisms", model.summary.organismCount, tint: .white)
            countRow("Gliders", model.summary.gliderCount, tint: Color(red: 0.35, green: 0.9, blue: 0.86))
            countRow("Hunters", model.summary.hunterCount, tint: Color(red: 0.72, green: 0.48, blue: 0.95))
            countRow("Bloomers", model.summary.bloomerCount, tint: Color(red: 0.35, green: 0.82, blue: 0.55))
            countRow("Nutrients", model.summary.foodCount, tint: Color(red: 0.93, green: 0.72, blue: 0.42))
        }
        .padding(10)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
    }

    private var actions: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button(model.summary.paused ? "Resume" : "Pause") { model.togglePause() }
                    .keyboardShortcut(.space, modifiers: [])
                Button("Drop Food") { model.dropFood() }
            }
            HStack(spacing: 8) {
                Button("Mutation") { model.triggerMutation() }
                Button("Reset World") { model.requestReset() }
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.regular)
    }

    private var speed: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Simulation speed")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Picker("Speed", selection: Binding(
                get: { model.summary.speed },
                set: { model.setSpeed($0) }
            )) {
                Text("0.5×").tag(0.5)
                Text("1×").tag(1.0)
                Text("2×").tag(2.0)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Field notes")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if model.summary.recentEvents.isEmpty {
                Text("Quiet, for now.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(model.summary.recentEvents.enumerated()), id: \.offset) { _, note in
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.primary.opacity(0.85))
                }
            }
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Settings")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Toggle("Avoid the cursor", isOn: Binding(
                get: { model.cursorShy },
                set: { model.setCursorShy($0) }
            ))
            .help("Creatures drift away while the pointer is moving over the desktop.")
            Toggle("Follow the music", isOn: Binding(
                get: { model.followMusic },
                set: { model.setFollowMusic($0) }
            ))
            .help("Listens for a beat in whatever is playing. Audio is not saved or sent anywhere.")
            Toggle("Low power", isOn: Binding(
                get: { model.summary.lowPower },
                set: { model.setLowPower($0) }
            ))
            .help("Renders more slowly and skips trails.")
            Toggle("Launch at login", isOn: Binding(
                get: { model.launchAtLogin },
                set: { model.setLaunchAtLogin($0) }
            ))
            if let launchMessage = model.launchMessage {
                Text(launchMessage)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Display")
                Spacer()
                Text("Primary")
                    .foregroundStyle(.secondary)
            }
            .font(.callout)
            HStack {
                Text("Layer")
                Spacer()
                Text(model.placement)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
            .font(.callout)
            HStack {
                Button("Save Now") { model.save() }
                Spacer()
                Button("Quit Eden") { NSApp.terminate(nil) }
            }
            .buttonStyle(.bordered)
        }
    }

    private var speedLabel: String {
        if abs(model.summary.speed - 0.5) < 0.01 { return "0.5×" }
        if abs(model.summary.speed - 2) < 0.01 { return "2×" }
        return "1×"
    }

    private func countRow(_ title: String, _ value: Int, tint: Color) -> some View {
        HStack {
            Circle().fill(tint).frame(width: 7, height: 7)
            Text(title)
            Spacer()
            Text("\(value)")
                .font(.body.monospacedDigit().weight(.medium))
        }
        .font(.callout)
    }
}
