import Foundation

/// Everything the app knows about the learner's memory: every atom, its state,
/// the full answer log and the personal model. Saved on the phone as one file.
@MainActor
final class Mind: ObservableObject {
    @Published private(set) var atoms: [Atom] = []
    @Published private(set) var units: [StudyUnit] = []
    /// Deep dives whose story was read to the end. Their atoms join the
    /// daily sittings only from then on.
    @Published private(set) var read: Set<String> = []
    @Published private(set) var states: [String: AtomState] = [:]
    @Published private(set) var log: [ReviewEvent] = []
    @Published private(set) var personal = Personal()
    /// Memory aids the learner made up himself, by atom.
    @Published private(set) var notes: [String: String] = [:]
    /// Atoms made from the learner's own mistakes in live conversation.
    @Published private(set) var own: [Atom] = []

    private struct Saved: Codable {
        var states: [String: AtomState]
        var log: [ReviewEvent]
        var personal: Personal
        var read: Set<String>?
        var notes: [String: String]?
        var own: [Atom]?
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
        units = StudyUnit.bundled()
        atoms = units.flatMap(\.atoms)
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            states = saved.states
            log = saved.log
            personal = saved.personal
            read = saved.read ?? []
            notes = saved.notes ?? [:]
            own = saved.own ?? []
            // His own mistakes come before the book's sentences.
            atoms = own + atoms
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
            state.bestProbe = index % 2 == 0 ? .recall : .place
            state.lapses = index % 4 == 1 ? 2 : 0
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
    /// worlds take turns, so a sitting never gets stuck on one subject. The
    /// atoms of a deep dive wait until its story has been read.
    func fresh(limit: Int) -> [Atom] {
        let waiting = Set(units.filter { $0.isDeep && !read.contains($0.id) }.flatMap { $0.atoms.map(\.id) })
        // What belongs to the course arrives through its stations, and only then comes back here.
        let worlds = Atom.World.allCases.filter { !$0.isCourse }
        var queues = worlds.map { world in
            atoms.filter { $0.world == world && state($0.id).mastery == .new && !waiting.contains($0.id) && heard($0)
                // An expression from a debate is first met on its stage.
                && !$0.id.hasPrefix("ar-") }
        }
        // A world he is struggling in (under 70% right this month) brings new
        // material at half the pace: its reviews need the room first.
        let slow = Set(accuracyByWorld.filter { $0.share < 0.7 }.map(\.world))
        var picked: [Atom] = []
        var round = 0
        while picked.count < limit, queues.contains(where: { !$0.isEmpty }) {
            let only = queues.indices.filter { !queues[$0].isEmpty }
            let resting = round % 2 == 1 && only.contains { !slow.contains(worlds[$0]) }
            for index in only where picked.count < limit {
                if resting, slow.contains(worlds[index]) { continue }
                picked.append(queues[index].removeFirst())
            }
            round += 1
        }
        return picked
    }

    /// A sitting of about the given length: what is due first, most overdue
    /// first, then new material. Ten minutes hold about thirty questions.
    func plan(minutes: Int) -> [Atom] {
        let room = minutes * 3
        let due = Array(self.due().filter(heard).prefix(room * 3 / 4))
        return due + fresh(limit: max(room - due.count, 0) / 3 + 4)
    }

    /// What to study from one unit now: its due atoms, then its new ones.
    func plan(for unit: StudyUnit, limit: Int = 12) -> [Atom] {
        let ids = Set(unit.atoms.map(\.id))
        let due = self.due().filter { ids.contains($0.id) }
        let new = unit.atoms.filter { state($0.id).mastery == .new }
        return Array((due + new).prefix(limit))
    }

    /// Free practice in one world: things already studied, weakest first,
    /// and for arithmetic every skill met so far. Nothing new is taught.
    func practice(_ world: Atom.World, limit: Int = 12) -> [Atom] {
        let known = atoms.filter { $0.world == world && state($0.id).mastery > .new }
        return Array(known.sorted { strength($0.id) < strength($1.id) }.prefix(limit * 2).shuffled().prefix(limit))
    }

    /// Pure repetition: only what was already met, the weakest first, and
    /// nothing new. It can go on for as long as the learner likes.
    func drill(limit: Int = 12, skipping recent: Set<String> = []) -> [Atom] {
        let known = atoms.filter { state($0.id).mastery > .new && !recent.contains($0.id) && heard($0) }
        return Array(known.sorted { strength($0.id) < strength($1.id) }.prefix(limit * 2).shuffled().prefix(limit))
    }

    /// In quiet mode, what has to be listened to waits.
    private func heard(_ atom: Atom) -> Bool { atom.audio == nil || !Sound.quiet }

    func markRead(_ unit: StudyUnit) {
        read.insert(unit.id)
        save()
    }

    /// How much of a set of atoms was studied and how much is locked, 0 to 1.
    func progress(_ atoms: [Atom]) -> (studied: Double, locked: Double) {
        guard !atoms.isEmpty else { return (0, 0) }
        let studied = atoms.filter { state($0.id).mastery > .new }.count
        let locked = atoms.filter { state($0.id).mastery == .locked }.count
        return (Double(studied) / Double(atoms.count), Double(locked) / Double(atoms.count))
    }

    /// How many studied atoms come due within the given number of days.
    func dueWithin(days: Double, from now: Date = .now) -> Int {
        let limit = now.addingTimeInterval(days * 86_400)
        return states.values.filter { $0.mastery > .new && $0.trace.due <= limit }.count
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

    /// Ties a dated atom to the nearest date already studied: a new fact
    /// holds better when it hangs on one that is already there.
    func link(for atom: Atom) -> String? {
        guard let year = atom.year else { return nil }
        let known = atoms.filter {
            $0.id != atom.id && $0.world == atom.world && $0.title != nil && $0.year != nil && $0.year != year
                && state($0.id).mastery > .new
        }
        guard let near = known.min(by: { abs(($0.year ?? 0) - year) < abs(($1.year ?? 0) - year) }),
              let other = near.year, let title = near.title, abs(other - year) <= 150 else { return nil }
        let gap = abs(other - year)
        let side = year > other ? "אחרי" : "לפני"
        return (gap == 1 ? "שנה אחת" : "\(gap) שנים") + " \(side): \(title) (\(other.yearLabel))"
    }

    /// The other history: what happened in Chabad near a world event, or in
    /// the world near a Chabad one. Knowledge holds better as one web than as
    /// two separate lists. Prefers what was already studied.
    func meanwhile(for atom: Atom) -> String? {
        guard let year = atom.year, year > 1600, atom.world == .history || atom.world == .chabad else { return nil }
        let other: Atom.World = atom.world == .history ? .chabad : .history
        let pool = atoms.filter { $0.world == other && $0.year != nil && $0.title != nil && abs(($0.year ?? 0) - year) <= 12 }
        guard !pool.isEmpty else { return nil }
        let known = pool.filter { state($0.id).mastery > .new }
        let near = (known.isEmpty ? pool : known).min { abs(($0.year ?? 0) - year) < abs(($1.year ?? 0) - year) }
        guard let near, let when = near.year, let title = near.title else { return nil }
        let label = other == .chabad ? "באותם ימים בחב״ד" : "באותם ימים בעולם"
        return "\(label): \(title) (\(when.yearLabel))"
    }

    /// The learner already knows this: it is not taught, and comes back for
    /// a check in a few weeks. Too easy material costs attention and teaches nothing.
    func known(_ id: String) { skip([id]) }

    /// New atoms of the same unit still waiting, for "the whole unit is easy for me".
    func unitRest(of id: String) -> [Atom] {
        guard let unit = units.first(where: { $0.atoms.contains { $0.id == id } }) else { return [] }
        return unit.atoms.filter { state($0.id).mastery == .new }
    }

    // MARK: Today and this week

    /// Answers given since the start of today.
    var answeredToday: Int {
        let start = Calendar.current.startOfDay(for: .now)
        return log.reversed().prefix { $0.at >= start }.count
    }

    /// Minutes of study today, from the time between answers (pauses longer
    /// than two minutes are not counted).
    var minutesToday: Int {
        let start = Calendar.current.startOfDay(for: .now)
        let times = log.filter { $0.at >= start }.map(\.at)
        guard times.count > 1 else { return times.isEmpty ? 0 : 1 }
        var seconds = 0.0
        for (a, b) in zip(times, times.dropFirst()) { seconds += min(b.timeIntervalSince(a), 120) }
        return Int((seconds / 60).rounded(.up))
    }

    /// Atoms met for the first time in the last seven days.
    var learnedThisWeek: Int {
        let start = Date.now.addingTimeInterval(-7 * 86_400)
        var first: [String: Date] = [:]
        for event in log where first[event.atom] == nil { first[event.atom] = event.at }
        return first.values.filter { $0 >= start }.count
    }

    /// Recall answers that were right, out of all, in the last seven days.
    var weekAccuracy: Double? {
        let start = Date.now.addingTimeInterval(-7 * 86_400)
        let week = log.filter { $0.at >= start && !$0.inGame }
        guard week.count >= 10 else { return nil }
        return Double(week.filter { $0.recall != .again }.count) / Double(week.count)
    }

    /// Keeps a memory aid of the learner's own; an empty one removes it.
    func note(_ id: String, _ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean != (notes[id] ?? "") else { return }
        notes[id] = clean.isEmpty ? nil : clean
        save()
    }

    /// Turns a sentence the learner said wrongly into something to remember:
    /// what he said, how it should be said, and why.
    func keep(said: String, better: String, why: String?) {
        let said = said.trimmingCharacters(in: .whitespacesAndNewlines)
        let better = better.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !said.isEmpty, !better.isEmpty, !own.contains(where: { $0.answer == better }) else { return }
        var code: UInt64 = 5381
        for unit in better.utf8 { code = code &* 33 &+ UInt64(unit) }
        var atom = Atom(id: "own-\(code)", world: .english, kind: .phrase,
                        cue: "כך אמרת בשיחה. איך נכון?\n" + said, answer: better)
        atom.why = why
        atom.tags = ["הטעויות שלי"]
        own.insert(atom, at: 0)
        atoms.insert(atom, at: 0)
        save()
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

    /// Marks things as already known, after a placement test: they are not
    /// taught, and come back for a check in a few weeks like any firm memory.
    func skip(_ ids: [String], at now: Date = .now) {
        for id in ids where state(id).mastery == .new {
            var state = AtomState()
            let days = Double.random(in: 14...35)
            state.trace = Trace(stage: .review, step: nil, stability: days, difficulty: 4,
                                due: now.addingTimeInterval(days * 86_400), lastReview: now)
            state.mastery = .consolidating
            state.successDays = [Self.dayKey(now)]
            state.reviews = 1
            state.bestProbe = .recall
            states[id] = state
        }
        save()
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
        let saved = Saved(states: states, log: log, personal: personal, read: read, notes: notes, own: own)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: file, options: .atomic)
    }

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
