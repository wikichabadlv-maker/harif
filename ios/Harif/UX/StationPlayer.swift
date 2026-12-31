import SwiftUI

/// Walks through one station, step by step. What was recalled at its end
/// goes to the shared memory, which brings it back in the daily sittings.
struct StationPlayer: View {
    var station: Chapter.Station

    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var index = Stagehand.course && Stagehand.stage >= 100 ? Stagehand.stage % 10 : 0
    /// What was got right on a first try, by atom. Recall overrules a pick.
    @State private var picked: [String: Bool] = [:]
    @State private var recalled: [String: Bool] = [:]
    @State private var saved = false

    init(station: Chapter.Station) {
        self.station = station
        CourseTrack.open = station.track
    }

    var body: some View {
        VStack(spacing: 0) {
            bar
            if index < station.steps.count {
                step(station.steps[index])
                    .id(index)
                    .transition(still ? .opacity : .asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)))
            } else {
                StationEnd(station: station, held: Stagehand.course ? station.atoms.compactMap(mind.atom) : held, slipped: slipped) { dismiss() }
                    .transition(.opacity)
            }
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
    }

    private var bar: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                .buttonStyle(.glass)
                .accessibilityLabel("יציאה מהתחנה")
            HStack(spacing: 4) {
                ForEach(station.steps.indices, id: \.self) { step in
                    Capsule().fill(step < index ? Gallery.green : (step == index ? Gallery.course : Gallery.quiet.opacity(0.25)))
                        .frame(height: 7)
                }
            }
            .animation(Gallery.land, value: index)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("שלב \(min(index + 1, station.steps.count)) מתוך \(station.steps.count)")
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }

    @ViewBuilder
    private func step(_ step: Chapter.Step) -> some View {
        switch step.kind {
        case .idea: IdeaStep(step: step, art: step.art ?? station.art, next: advance)
        case .sort: SortStep(step: step, next: advance)
        case .order: OrderStep(step: step, next: advance)
        case .case: CaseStep(step: step) { right in
            if let atom = step.atom { picked[atom] = right }
            advance()
        }
        case .recall: RecallStep(step: step) { ticks in
            recalled.merge(ticks) { _, new in new }
            advance()
        }
        case .interview: InterviewStep(step: step, next: advance)
        case .levers: LeversStep(step: step, next: advance)
        case .gauge: GaugeStep(step: step, next: advance)
        case .sprint: SprintStep(step: step, next: advance)
        case .tune: TuneStep(step: step, next: advance)
        case .blind: BlindStep(step: step, next: advance)
        case .race: RaceStep(step: step, next: advance)
        case .lesson: LessonStep(step: step, station: station.id, art: step.art ?? station.art, source: station.source.flatMap(URL.init), next: advance)
        case .desk: DeskStep(step: step, next: advance)
        case .critique: CritiqueStep(step: step, next: advance)
        case .lab: LabStep(step: step, next: advance)
        }
    }

    private var results: [String: (right: Bool, probe: Probe)] {
        var all = picked.mapValues { (right: $0, probe: Probe.recognize) }
        for (atom, right) in recalled { all[atom] = (right, .recall) }
        return all
    }

    private var held: [Atom] { station.atoms.filter { results[$0]?.right == true }.compactMap(mind.atom) }
    private var slipped: [Atom] { station.atoms.filter { results[$0]?.right == false }.compactMap(mind.atom) }

    private func advance() {
        Juice.tap()
        withAnimation(Gallery.land) { index += 1 }
        if index >= station.steps.count { save() }
    }

    /// Each fact is marked once for the whole station. A station walked
    /// again is practice, and does not push the schedule ahead.
    private func save() {
        guard !saved, !Stagehand.course else { return }
        saved = true
        let again = CourseProgress.shared.done.contains(station.id) || station.isMix
        // Ticking a list says nothing about speed, so his usual pace is reported.
        for (atom, result) in results where mind.atom(atom) != nil {
            _ = mind.answer(atom, correct: result.right, latency: mind.personal.medianLatency[result.probe] ?? 6, probe: result.probe, inGame: again)
        }
        if !station.isMix { CourseProgress.shared.finish(station.id) }
    }
}

/// The closing page: what is held, what will come back sooner, and one thing
/// to look for outside.
private struct StationEnd: View {
    var station: Chapter.Station
    var held: [Atom]
    var slipped: [Atom]
    var close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = 0

    private var chapterDone: Bool {
        if Stagehand.course, Stagehand.demo { return true }
        guard let chapter = station.track.chapters.first(where: { $0.stations.contains { $0.id == station.id } }) else { return false }
        return CourseProgress.shared.next(in: chapter) == nil
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // A chapter that was just finished gets the cup. Any other station, the key.
                    Drawn(name: chapterDone ? .trophy : .unlock)
                        .scaleEffect(chapterDone ? 1.45 : 1)
                        .frame(maxWidth: .infinity).frame(height: 250)
                        .background(Color(hex: 0xF6EFE2), in: .rect(cornerRadius: 30))
                        .clipShape(.rect(cornerRadius: 30))
                    Text(station.isMix ? "ערבבת היטב" : (chapterDone ? "פרק שלם אצלך" : "זה אצלך")).font(Gallery.display(56))
                    Text(station.ask).font(.title3.weight(.medium)).foregroundStyle(Gallery.quiet)
                    if !held.isEmpty { list("נזכרת לבד", held, symbol: "checkmark.circle.fill", tint: Gallery.green, from: 0) }
                    if !slipped.isEmpty { list("יחזור אליך מוקדם יותר", slipped, symbol: "arrow.uturn.backward.circle.fill", tint: Gallery.ochre, from: held.count) }
                    if let source = station.source.flatMap(URL.init) {
                        Link(destination: source) {
                            HStack(spacing: 12) {
                                Image(systemName: "safari.fill").font(.title2).foregroundStyle(Gallery.courseWords)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("השיעור המקביל בקורס המקורי").font(.subheadline.weight(.bold))
                                    Text("נפתח בדפדפן").font(.caption).foregroundStyle(Gallery.quiet)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.forward").font(.footnote.weight(.bold)).foregroundStyle(Gallery.quiet)
                            }
                            .foregroundStyle(Gallery.ink)
                            .padding(16)
                            .background(Gallery.raised, in: .rect(cornerRadius: 22))
                        }
                    }
                    if let notice = station.notice {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("עד הפעם הבאה", systemImage: "eyes").font(.caption.weight(.heavy))
                            Text(notice).font(Gallery.serif(21)).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.white)
                        .background(Gallery.course, in: .rect(cornerRadius: 26))
                    }
                }
                .padding(20)
            }
            CourseButton(title: "סיום", action: close)
        }
        .overlay { if !still { Drawn(name: .confetti, fills: true).ignoresSafeArea() } }
        .onAppear {
            Sound.play(.cheer)
            Juice.success()
        }
        .task {
            for step in 0...(held.count + slipped.count) {
                try? await Task.sleep(for: .milliseconds(still ? 0 : 160))
                withAnimation(Gallery.land) { shown = step }
            }
        }
    }

    private func list(_ title: String, _ atoms: [Atom], symbol: String, tint: Color, from: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            ForEach(Array(atoms.enumerated()), id: \.element.id) { index, atom in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: symbol).foregroundStyle(tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(atom.title ?? atom.cue).font(.subheadline.weight(.bold))
                        Text(atom.answer).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                }
                .opacity(shown > from + index ? 1 : 0)
                .offset(y: shown > from + index ? 0 : 14)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }
}

/// The one button at the foot of every step, always in the same place.
struct CourseButton: View {
    var title = "הלאה"
    var enabled = true
    var action: () -> Void

    var body: some View {
        Group {
            if enabled {
                Button(action: action) {
                    Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .prominent(Gallery.red, text: .white)
            } else {
                // Still readable while it waits, unlike a dimmed glass button.
                Text(title).font(.headline).foregroundStyle(Gallery.quiet)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Gallery.quiet.opacity(0.16), in: .capsule)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("ייפתח אחרי שתענה")
            }
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
    }
}

/// What was right or wrong and why, in words and a symbol and not in colour alone.
struct Verdict: View {
    var right: Bool
    var title: String?
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: right ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                .font(.title2).foregroundStyle(right ? Gallery.green : Gallery.red)
            VStack(alignment: .leading, spacing: 4) {
                Text(title ?? (right ? "נכון" : "לא בדיוק")).font(.headline)
                Text(text).font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder((right ? Gallery.green : Gallery.red).opacity(0.5), lineWidth: 1.5) }
        .accessibilityElement(children: .combine)
    }
}

/// A short sideways shake for a wrong move.
struct Shake: GeometryEffect {
    var turns: CGFloat
    var animatableData: CGFloat {
        get { turns }
        set { turns = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(turns * .pi * 4), y: 0))
    }
}
