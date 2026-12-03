import Foundation

/// Everything the app knows about the learner's memory: every atom, its state,
/// the full answer log and the personal model. Saved on the phone as one file.
@MainActor
final class Mind: ObservableObject {
    @Published private(set) var atoms: [Atom] = []
    @Published private(set) var states: [String: AtomState] = [:]
    @Published private(set) var log: [ReviewEvent] = []
    @Published private(set) var personal = Personal()

    private struct Saved: Codable {
        var states: [String: AtomState]
        var log: [ReviewEvent]
        var personal: Personal
    }

    private let file: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("mind.json")
    }()

    var scheduler: Scheduler {
        var scheduler = Scheduler()
        if let weights = personal.weights { scheduler.w = weights }
        return scheduler
    }

    init() {
        atoms = StudyUnit.bundled().flatMap(\.atoms)
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            states = saved.states
            log = saved.log
            personal = saved.personal
        }
        if Stagehand.demo { stageDemo() }
    }

    /// For the build machine's photographs only: pretends that the history
    /// atoms were studied a few days ago, so the game and the harder probes
    /// have something to show. Nothing is saved.
    private func stageDemo() {
        let past = Date.now.addingTimeInterval(-3 * 86_400)
        for (index, atom) in atoms.filter({ $0.year != nil }).prefix(40).enumerated() {
            var state = AtomState()
            state.mastery = .consolidating
            state.bestProbe = .recall
            state.successDays = ["a", "b"]
            state.trace.stage = .review
            state.trace.step = nil
            state.trace.stability = 4 + Double(index % 7) * 6
            state.trace.difficulty = 5
            state.trace.lastReview = past
            state.trace.due = Date.now.addingTimeInterval(Double(index % 3 == 0 ? -1 : 5) * 86_400)
            states[atom.id] = state
        }
    }

    // MARK: Questions the screens ask

    func state(_ id: String) -> AtomState { states[id] ?? AtomState() }

    func atom(_ id: String) -> Atom? { atoms.first { $0.id == id } }

    /// Studied atoms whose review time has come, most overdue first.
    func due(at now: Date = .now) -> [Atom] {
        atoms.filter { states[$0.id].map { $0.mastery > .new && $0.trace.due <= now } ?? false }
            .sorted { state($0.id).trace.due < state($1.id).trace.due }
    }

    /// Atoms never studied. Each world keeps the order of its units, and the
    /// worlds take turns, so a sitting never gets stuck on one subject.
    func fresh(limit: Int) -> [Atom] {
        var queues = Atom.World.allCases.map { world in
            atoms.filter { $0.world == world && state($0.id).mastery == .new }
        }
        var picked: [Atom] = []
        while picked.count < limit, queues.contains(where: { !$0.isEmpty }) {
            for index in queues.indices where !queues[index].isEmpty && picked.count < limit {
                picked.append(queues[index].removeFirst())
            }
        }
        return picked
    }

    var lockedCount: Int { states.values.filter { $0.mastery == .locked }.count }
    var studiedCount: Int { states.values.filter { $0.mastery > .new }.count }

    /// Recall chance of an atom right now, 0 for an atom never studied.
    func strength(_ id: String, at now: Date = .now) -> Double {
        guard let state = states[id], state.mastery > .new else { return 0 }
        return scheduler.retrievability(state.trace, at: now)
    }

    /// The average chance of recalling everything studied so far, right now.
    func forecast(at now: Date = .now) -> Double {
        let studied = states.filter { $0.value.mastery > .new }
        guard !studied.isEmpty else { return 0 }
        let total = studied.values.reduce(0) { $0 + scheduler.retrievability($1.trace, at: now) }
        return total / Double(studied.count)
    }

    /// The studied atoms that can be played as cards: those with a year.
    func cards(at now: Date = .now) -> [Chronicle.Card] {
        atoms.compactMap { atom in
            guard atom.year != nil, state(atom.id).mastery > .new else { return nil }
            return Chronicle.Card(id: atom.id, title: atom.title ?? atom.answer, year: atom.year,
                                  world: atom.world, tags: atom.tags, strength: strength(atom.id, at: now))
        }
    }

    /// Atoms with a year from the same world, to place another atom between.
    func anchors(for atom: Atom, count: Int = 4) -> [Atom] {
        guard let year = atom.year else { return [] }
        let pool = atoms.filter { $0.id != atom.id && $0.world == atom.world && $0.year != nil && $0.year != year }
        let known = pool.filter { state($0.id).mastery > .new }
        var seen = Set<Int>()
        let distinct = (known.count >= count ? known : pool).shuffled().filter { seen.insert($0.year ?? 0).inserted }
        return distinct.prefix(count).sorted { ($0.year ?? 0) < ($1.year ?? 0) }
    }

    // MARK: Recording

    /// Records one answer: grades it from speed, moves the schedule and the
    /// mastery ladder, and keeps it in the log for the personal model.
    @discardableResult
    func answer(_ id: String, correct: Bool, latency: Double, probe: Probe,
                inGame: Bool = false, at now: Date = .now) -> Recall {
        var state = self.state(id)
        let recall = personal.grade(correct: correct, latency: latency, probe: probe)
        let predicted = state.mastery == .new ? 0 : scheduler.retrievability(state.trace, at: now)
        let gap = state.trace.lastReview.map { now.timeIntervalSince($0) / 86_400 } ?? 0

        // In the game an answer is always logged, but it only moves the
        // schedule and the mastery ladder when the memory was due anyway or
        // when it failed, so play never spoils the spacing or fakes mastery.
        if !inGame || state.trace.due <= now || recall == .again {
            state.trace = scheduler.review(state.trace, recall, at: now)
            state.advance(recall: recall, probe: probe, gapDays: gap, day: Self.dayKey(now))
        }
        states[id] = state
        log.append(ReviewEvent(atom: id, at: now, probe: probe, recall: recall,
                               latency: latency, predicted: predicted, inGame: inGame))
        if log.count % 50 == 0 { personal.learnSpeed(from: log) }
        save()
        return recall
    }

    /// Weekly: refit the personal model if there is enough history.
    func maintain(now: Date = .now) {
        let week: TimeInterval = 7 * 86_400
        guard personal.fittedAt.map({ now.timeIntervalSince($0) > week }) ?? true else { return }
        let start = personal
        let history = log
        Task {
            let fitted = await Task.detached(priority: .background) { () -> Personal in
                var next = start
                next.refit(log: history, now: now)
                return next
            }.value
            personal = fitted
            save()
        }
    }

    private func save() {
        let saved = Saved(states: states, log: log, personal: personal)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: file, options: .atomic)
    }

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
