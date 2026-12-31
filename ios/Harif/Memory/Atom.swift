import Foundation

/// One fact worth remembering, small enough to be recalled in one go:
/// "The Alter Rebbe was arrested in 1798". Everything the app teaches is
/// broken into atoms, and memory is tracked per atom, not per screen.
struct Atom: Codable, Identifiable, Equatable {
    var id: String
    var world: World
    /// What kind of knowledge this is. Dates, names and phrases are forgotten
    /// at different rates, so the personal model keeps them apart.
    var kind: Kind
    /// The question side, in Hebrew unless the atom is about English.
    var cue: String
    var answer: String
    /// A short name for the atom that does not give its year away: the face
    /// of its card in the game and its label on a timeline.
    var title: String?
    /// Wrong answers that are close enough to be tempting, for recognition.
    var lures: [String] = []
    /// A year when the atom has one; it places the atom on the timeline.
    var year: Int?
    /// Free tags: a person, a court, a century, a unit. The game combines on them.
    var tags: [String] = []
    /// Why it happened or why it matters, asked in "why?" probes.
    var why: String?
    /// A vivid picture or story that makes the atom stick, shown while learning.
    var hook: String?
    /// The name of a bundled image, if one was made for this atom.
    var image: String?
    /// Where the fact was checked.
    var source: String?
    /// Weakly sourced stories are kept and marked as such.
    var weaklySourced = false
    /// Atoms this one is easily confused with. They are tested side by side.
    var confusables: [String] = []
    /// For a skill rather than a fact: the key of the exercise maker
    /// (see `MathDrill`). The answer is then made fresh at every asking.
    var generator: String?
    /// An English sentence to be heard rather than read. The cue then asks
    /// what was said, and the answer is its meaning.
    var audio: String?
    /// The same pattern in other sentences. A later recall asks one of these,
    /// so what is remembered is the pattern and not one sentence by heart.
    var variants: [Variant] = []

    struct Variant: Codable, Equatable {
        var he: String
        var en: String
    }

    enum World: String, Codable, CaseIterable {
        case history, chabad, english, math, ux, studio

        /// Taught in a course of its own: it is met there first, and only then comes back in the sittings.
        var isCourse: Bool { self == .ux || self == .studio }
    }

    enum Kind: String, Codable, CaseIterable {
        case date, person, place, event, cause, phrase, number, story, skill
    }
}

extension Atom {
    /// Content files leave out whatever an atom does not have.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(String.self, forKey: .id)
        world = try box.decode(World.self, forKey: .world)
        kind = try box.decode(Kind.self, forKey: .kind)
        cue = try box.decode(String.self, forKey: .cue)
        answer = try box.decodeIfPresent(String.self, forKey: .answer) ?? ""
        title = try box.decodeIfPresent(String.self, forKey: .title)
        lures = try box.decodeIfPresent([String].self, forKey: .lures) ?? []
        year = try box.decodeIfPresent(Int.self, forKey: .year)
        tags = try box.decodeIfPresent([String].self, forKey: .tags) ?? []
        why = try box.decodeIfPresent(String.self, forKey: .why)
        hook = try box.decodeIfPresent(String.self, forKey: .hook)
        image = try box.decodeIfPresent(String.self, forKey: .image)
        source = try box.decodeIfPresent(String.self, forKey: .source)
        weaklySourced = try box.decodeIfPresent(Bool.self, forKey: .weaklySourced) ?? false
        confusables = try box.decodeIfPresent([String].self, forKey: .confusables) ?? []
        generator = try box.decodeIfPresent(String.self, forKey: .generator)
        audio = try box.decodeIfPresent(String.self, forKey: .audio)
        variants = try box.decodeIfPresent([Variant].self, forKey: .variants) ?? []
        // Every text that mixes Hebrew with a formula or with English is put in order once, here.
        cue = cue.clear
        answer = answer.clear
        title = title?.clear
        lures = lures.map(\.clear)
        why = why?.clear
        hook = hook?.clear
    }
}

extension Atom {
    /// The atom as it is asked at its next recall: the sentence it was taught
    /// with the first time, and after that its other sentences in turn.
    func face(after reviews: Int) -> Atom {
        // A heard sentence is, every other time, written down from the ear:
        // catching each word is harder than catching the gist.
        if let audio, reviews % 2 == 1, audio.split(separator: " ").count >= 4 {
            var heard = self
            heard.cue = "הקשב, ובנה את המשפט ששמעת"
            heard.hook = answer
            heard.answer = audio
            return heard
        }
        guard !variants.isEmpty, reviews > 0 else { return self }
        let turn = reviews % (variants.count + 1)
        guard turn > 0 else { return self }
        var other = self
        other.cue = "איך אומרים באנגלית?\n" + variants[turn - 1].he
        other.answer = variants[turn - 1].en
        return other
    }
}

/// The ways an atom can be asked, from easiest to hardest. Each successful
/// answer at a harder rung is stronger evidence that the memory is durable.
enum Probe: Int, Codable, CaseIterable, Comparable {
    /// Pick the answer from a few options.
    case recognize = 1
    /// Fill the gap in a sentence, with the first letter as a hint.
    case cloze
    /// Say or type the answer with no help.
    case recall
    /// Place it among other atoms: on a timeline, on a map, in a family tree.
    case place
    /// Explain why or how, aloud. Checked by the learner against the model answer.
    case explain

    static func < (a: Probe, b: Probe) -> Bool { a.rawValue < b.rawValue }

    /// How much one success at this rung says about memory, compared with free recall.
    var evidence: Double {
        switch self {
        case .recognize: 0.4
        case .cloze: 0.7
        case .recall, .place: 1
        case .explain: 1.2
        }
    }
}

/// Where an atom is on its way to long-term memory.
enum Mastery: Int, Codable, Comparable {
    /// Never studied.
    case new = 0
    /// Seen, answered at least once, still on short steps.
    case learning
    /// Recalled on separate days, not yet over a long gap.
    case consolidating
    /// Recalled on three separate days and once after a gap of 30 days or more.
    /// It keeps coming back at long intervals; it never retires.
    case locked

    static func < (a: Mastery, b: Mastery) -> Bool { a.rawValue < b.rawValue }
}

/// One answer, kept forever. The personal model is fitted on this log.
struct ReviewEvent: Codable, Equatable {
    var atom: String
    var at: Date
    var probe: Probe
    var recall: Recall
    /// Seconds from showing the question to the first answer.
    var latency: Double
    /// The chance of recall the model predicted just before this answer.
    var predicted: Double
    /// Answers given inside the game count, but with less weight.
    var inGame = false
}

/// The memory state of one atom.
struct AtomState: Codable, Equatable {
    var trace = Trace()
    var mastery = Mastery.new
    /// Calendar days (in the learner's time zone) with a successful recall.
    var successDays: [String] = []
    /// The longest gap, in days, that was bridged by a successful recall.
    var longestBridge: Double = 0
    var lapses = 0
    var reviews = 0
    /// The hardest probe answered correctly so far.
    var bestProbe: Probe?

    /// Moves the mastery ladder after an answer. The rule is the one in the plan:
    /// locked = three successful days and a bridge of 30 days or more.
    mutating func advance(recall: Recall, probe: Probe, gapDays: Double, day: String) {
        reviews += 1
        if recall == .again {
            lapses += 1
            if mastery == .locked { mastery = .consolidating }
            if mastery == .new { mastery = .learning }
            return
        }
        if !successDays.contains(day) { successDays.append(day) }
        if probe >= .recall { longestBridge = max(longestBridge, gapDays) }
        if bestProbe.map({ probe > $0 }) ?? true { bestProbe = probe }
        switch mastery {
        case .new:
            mastery = .learning
        case .learning:
            if successDays.count >= 2 { mastery = .consolidating }
        case .consolidating:
            if successDays.count >= 3 && longestBridge >= 30 { mastery = .locked }
        case .locked:
            break
        }
    }

    /// The probe to use next: one rung above the best so far, but never above
    /// free recall until the memory has been through at least one day apart.
    func nextProbe(available: Set<Probe>) -> Probe {
        let ceiling: Probe = mastery >= .consolidating ? .explain : .recall
        let wanted: Probe
        switch bestProbe {
        case nil: wanted = .recognize
        case let best?: wanted = Probe(rawValue: min(best.rawValue + 1, ceiling.rawValue)) ?? best
        }
        let sorted = available.sorted()
        // Once the hardest rung has been climbed, the hard ones take turns,
        // so the same memory is reached from different sides.
        let hard = sorted.filter { $0 >= .recall && $0 <= ceiling }
        if let best = bestProbe, let top = hard.last, best >= top { return hard[reviews % hard.count] }
        // The wanted rung, or the nearest harder one this atom has (a rung
        // it lacks must not hold it on the easy one for ever), else an easier one.
        return sorted.first(where: { $0 >= wanted && $0 <= ceiling })
            ?? sorted.last(where: { $0 <= wanted }) ?? sorted.first ?? .recall
    }
}
