import SwiftUI
import EdenCore

struct OrganismInspectorView: View {
    let organisms: [OrganismSummary]
    @Binding var selectedID: UUID?
    let selected: OrganismSummary?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Specimen")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if organisms.isEmpty {
                Text("Nothing is moving in the water.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Picker("Organism", selection: $selectedID) {
                    Text("Choose").tag(Optional<UUID>.none)
                    ForEach(organisms) { organism in
                        Text("\(organism.species.displayName)  \(formatAge(organism.age))  \(Int(organism.energy))")
                            .tag(Optional(organism.id))
                    }
                }
                .labelsHidden()
                if let selected {
                    detail(selected)
                }
            }
        }
    }

    private func detail(_ organism: OrganismSummary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            labeled("Species", organism.species.displayName)
            labeled("State", organism.state.displayName)
            labeled("Age", formatAge(organism.age))
            labeled("Energy", String(format: "%.0f", organism.energy))
            labeled("Speed", String(format: "%.0f", organism.speed))
            labeled("Size", String(format: "%.1f", organism.size))
            labeled("Generation", "\(organism.generation)")
            labeled("Lineage", "#\(organism.lineageID)")
            labeled("Perception", String(format: "%.0f", organism.perception))
            labeled("Efficiency", String(format: "%.2f", organism.efficiency))
            labeled("Glow", String(format: "%.2f", organism.glow))
            labeled("Hue shift", String(format: "%+.3f", organism.hueShift))
        }
        .font(.caption.monospacedDigit())
        .padding(.top, 2)
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
    }
}

func formatAge(_ seconds: Double) -> String {
    let total = max(0, Int(seconds))
    let hours = total / 3600
    let minutes = (total / 60) % 60
    let secs = total % 60
    if hours > 0 {
        return String(format: "%d:%02d:%02d", hours, minutes, secs)
    }
    return String(format: "%d:%02d", minutes, secs)
}
