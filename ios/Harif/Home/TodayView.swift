import SwiftUI

/// The home screen of Harif 2: a full-bleed illustration, today's session on a
/// glass card, how much is locked into long-term memory, and the worlds.
struct TodayView: View {
    @EnvironmentObject private var mind: Mind
    @Environment(\.colorScheme) private var scheme
    @State private var studying: StudyPlan?

    var body: some View {
        let due = mind.due()
        let fresh = mind.fresh(limit: 8)
        ScrollView {
            ZStack(alignment: .top) {
                ArtHeader(image: scheme == .dark ? "art-c4-arrest" : "art-h4-retreat")
                VStack(alignment: .leading, spacing: 0) {
                    Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.footnote.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.top, 70)
                    Spacer(minLength: 120)
                    session(due: due.count, fresh: fresh.count) {
                        studying = StudyPlan(atoms: due + fresh)
                    }
                }
                .padding(.horizontal, 16)
            }

            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    Text("\(mind.lockedCount)")
                        .font(Gallery.display(64))
                        .foregroundStyle(scheme == .dark ? Gallery.ochre : Gallery.ink)
                        .contentTransition(.numericText())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("מקובעים לטווח ארוך").foregroundStyle(Gallery.quiet)
                        Text("תחזית זכירה \(Int((mind.forecast() * 100).rounded()))%").bold()
                    }
                    .font(.subheadline)
                }
                .padding(.horizontal, 22)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Atom.World.allCases, id: \.self) { world in
                            WorldTile(world: world, detail: detail(for: world))
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 120)
        }
        .ignoresSafeArea(edges: .top)
        .background(Gallery.paper)
        .fullScreenCover(item: $studying) { plan in
            StudyView(plan: plan)
        }
        .task { mind.maintain() }
        .onAppear {
            // Photograph hook: open straight onto one kind of question.
            guard Stagehand.screen == "study", studying == nil else { return }
            let pick: [Atom]
            switch Stagehand.stage {
            case 1: pick = mind.atoms.filter { $0.world == .math }
            case 2: pick = mind.atoms.filter { $0.world == .english }
            case 3: pick = mind.due()
            default: pick = mind.fresh(limit: 8)
            }
            studying = StudyPlan(atoms: Array(pick.prefix(8)))
        }
    }

    private func session(due: Int, fresh: Int, start: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("הסשן של היום").font(.caption.weight(.heavy)).opacity(0.7)
            Text(due + fresh == 0 ? "הכול מחוזק להיום" : "\(due) זיכרונות לחזק\nו־\(fresh) חדשים")
                .font(Gallery.serif(28))
                .lineSpacing(-2)
            HStack {
                Spacer()
                Button("התחל", action: start)
                    .font(.headline)
                    .buttonStyle(.glassProminent)
                    .tint(Gallery.red)
                    .disabled(due + fresh == 0)
            }
            .padding(.top, 6)
        }
        .foregroundStyle(Gallery.ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
    }

    private func detail(for world: Atom.World) -> String {
        let atoms = mind.atoms.filter { $0.world == world }
        if atoms.isEmpty { return "בקרוב" }
        let due = mind.due().filter { $0.world == world }.count
        return due > 0 ? "\(due) לחזרה" : "\(atoms.count) פריטים"
    }
}

/// The atoms of one sitting.
struct StudyPlan: Identifiable {
    let id = UUID()
    var atoms: [Atom]
}
