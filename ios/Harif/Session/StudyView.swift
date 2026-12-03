import SwiftUI

/// One sitting: each atom is asked at the rung its memory has earned. For now
/// two rungs are drawn, recognition and free recall; the others arrive with
/// their own screens (timeline, map, family tree, speech).
struct StudyView: View {
    var plan: StudyPlan
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var shown = Date.now
    @State private var revealed = false
    @State private var picked: String?

    private var atom: Atom? { plan.atoms.indices.contains(index) ? plan.atoms[index] : nil }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass)
                ProgressView(value: Double(index), total: Double(max(plan.atoms.count, 1)))
                    .tint(Gallery.ink)
            }
            .padding(16)

            if let atom {
                let probe = mind.state(atom.id).nextProbe(
                    available: atom.lures.count >= 2 ? [.recognize, .recall] : [.recall])
                question(atom, probe)
                    .id(atom.id)
                    .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                            removal: .move(edge: .trailing).combined(with: .opacity)))
            } else {
                Spacer()
                Text("סיימת להיום").font(Gallery.serif(34))
                Text("מחר בבוקר נבדוק מה נשאר.").foregroundStyle(Gallery.quiet).padding(.top, 4)
                Spacer()
                Button("סגור") { dismiss() }.buttonStyle(.glassProminent).tint(Gallery.red).padding(24)
            }
        }
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
    }

    @ViewBuilder
    private func question(_ atom: Atom, _ probe: Probe) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(Gallery.name(of: atom.world))
                .font(.caption.weight(.heavy))
                .foregroundStyle(Gallery.color(of: atom.world))
            Text(atom.cue).font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
            Spacer()
            if revealed || picked != nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text(atom.answer).font(.title3.bold())
                    if let hook = atom.hook { Text(hook).foregroundStyle(Gallery.quiet) }
                    if let why = atom.why { Text(why).font(.callout) }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))
            }
            if probe == .recognize {
                let options = (atom.lures.prefix(3) + [atom.answer]).sorted()
                ForEach(options, id: \.self) { option in
                    Button {
                        guard picked == nil else { return }
                        picked = option
                    } label: {
                        Text(option).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    .tint(picked == nil ? nil : (option == atom.answer ? Gallery.green : (option == picked ? Gallery.red : nil)))
                }
                if let picked {
                    Button("הבא") { record(atom, correct: picked == atom.answer, probe: probe) }
                        .buttonStyle(.glassProminent).tint(Gallery.ink).frame(maxWidth: .infinity)
                }
            } else if !revealed {
                Button { withAnimation(Gallery.snap) { revealed = true } } label: {
                    Text("נזכרתי, להראות").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent).tint(Gallery.ink)
            } else {
                HStack(spacing: 12) {
                    Button { record(atom, correct: false, probe: probe) } label: {
                        Text("לא ידעתי").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    Button { record(atom, correct: true, probe: probe) } label: {
                        Text("ידעתי").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent).tint(Gallery.green)
                }
            }
        }
        .padding(22)
    }

    /// The time to the first commitment (a pick, or asking to see the answer)
    /// is what the personal model reads as recall speed.
    private func record(_ atom: Atom, correct: Bool, probe: Probe) {
        mind.answer(atom.id, correct: correct, latency: Date.now.timeIntervalSince(shown), probe: probe)
        withAnimation(Gallery.land) {
            index += 1
            revealed = false
            picked = nil
            shown = .now
        }
    }
}
