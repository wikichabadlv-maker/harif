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
    @State private var placed: Int?
    @State private var anchors: [Atom] = []
    /// When the learner first committed to an answer.
    @State private var committed: Date?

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
                let probe = mind.state(atom.id).nextProbe(available: available(for: atom))
                ScrollView { question(atom, probe) }
                    .id(atom.id)
                    .onAppear { anchors = mind.anchors(for: atom) }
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
            Text(probe == .place ? "איפה זה על ציר הזמן?" : atom.cue)
                .font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
            if probe == .place {
                Text(atom.title ?? atom.answer).font(.title3.bold()).foregroundStyle(Gallery.accent)
            }
            if revealed || picked != nil || placed != nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text(atom.answer).font(.title3.bold())
                    if let hook = atom.hook { Text(hook).foregroundStyle(Gallery.quiet) }
                    if let why = atom.why { Text(why).font(.callout) }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))
            }
            if probe == .place {
                let probeView = PlaceProbe(atom: atom, anchors: anchors, picked: $placed)
                probeView
                if let placed {
                    Button("הבא") { record(atom, correct: placed == probeView.answer, probe: probe) }
                        .buttonStyle(.glassProminent).tint(Gallery.ink).frame(maxWidth: .infinity)
                }
            } else if probe == .recognize {
                let options = (atom.lures.prefix(3) + [atom.answer]).sorted()
                ForEach(options, id: \.self) { option in
                    Button {
                        guard picked == nil else { return }
                        committed = .now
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
                Button {
                    committed = .now
                    withAnimation(Gallery.snap) { revealed = true }
                } label: {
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

    /// The rungs this atom can be asked at. The timeline needs a year and
    /// enough neighbours to place it between.
    private func available(for atom: Atom) -> Set<Probe> {
        var probes: Set<Probe> = [.recall]
        if atom.lures.count >= 2 { probes.insert(.recognize) }
        if atom.year != nil, mind.anchors(for: atom).count >= 3 { probes.insert(.place) }
        return probes
    }

    /// The time to the first commitment (a pick, a tap on the timeline, or
    /// asking to see the answer) is what the personal model reads as recall speed.
    private func record(_ atom: Atom, correct: Bool, probe: Probe) {
        let latency = (committed ?? .now).timeIntervalSince(shown)
        mind.answer(atom.id, correct: correct, latency: latency, probe: probe)
        withAnimation(Gallery.land) {
            index += 1
            revealed = false
            picked = nil
            placed = nil
            committed = nil
            shown = .now
        }
    }
}
