import Foundation

/// English through debates. A debate is heard cold, taken apart, and heard
/// again, until what was noise the first time is speech the last time.
struct Arena: Codable {
    var debates: [Debate]
    var shows: [Show]

    struct Debate: Codable, Identifiable {
        var id: String
        var title: String
        var motion: String
        var motionHe: String
        var speakers: [Speaker]
        var rounds: [Round]

        func speaker(_ id: String) -> Speaker? { speakers.first { $0.id == id } }
    }

    struct Speaker: Codable, Identifiable {
        var id: String
        var name: String
        var role: Role
        /// How he or she speaks, so the ear knows what to expect.
        var he: String
        var first: String { name.components(separatedBy: " ").first ?? name }
    }

    enum Role: String, Codable { case chair, `for`, against, guest }

    /// A few minutes of the debate, with everything needed to understand them.
    struct Round: Codable, Identifiable {
        var id: String
        var title: String
        var ask: String
        var seconds: Double
        var lines: [Line]
        var chunks: [Chunk]
        var ears: [Ear]
        var gist: Gist
        var checks: [Check]
        var claims: [Claim]
        var duel: Duel

        var audio: String { "arena-\(id)" }
        /// The short clips of the round, all in one file.
        var clips: String { "arena-\(id)-x" }
    }

    struct Line: Codable {
        var who: String
        var en: String
        var he: String
        /// When the line begins and ends, and the same for every word in it.
        var t: [Double]
        var w: [[Double]]
        var words: [String] { en.components(separatedBy: " ") }
    }

    /// An expression worth keeping, and where in the debate it is said.
    struct Chunk: Codable, Identifiable {
        var id: String
        var en: String
        var he: String
        var note: String
        var line: Int
        var w: [Int]
        var ex: String
        var exHe: String
        var say: [Double]
    }

    /// A place where the written words and the sound part ways.
    struct Ear: Codable {
        var en: String
        var heard: String
        var note: String
        var options: [String]
        var line: Int
        var w: [Int]
        var clear: [Double]
    }

    struct Gist: Codable { var q: String; var options: [String]; var right: Int }
    struct Check: Codable { var en: String; var ok: Bool; var why: String; var say: [Double] }
    struct Claim: Codable { var who: String; var en: String; var line: Int }
    struct Phrase: Codable { var en: String; var he: String }

    struct Duel: Codable {
        var line: Int
        var ask: String
        var openers: [Phrase]
        var model: String
        var modelHe: String
        var say: [Double]
    }

    /// Something to hear on the way: a podcast about the debate, or a song of its expressions.
    struct Show: Codable, Identifiable {
        enum Kind: String, Codable { case pod, song }
        var id: String
        var kind: Kind
        var debate: String
        var title: String
        var seconds: Double
        var lines: [Line]
        var audio: String { "arena-\(id)" }
    }

    static let shared: Arena = {
        guard let url = Bundle.main.url(forResource: "arena", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              var arena = try? JSONDecoder().decode(Arena.self, from: data) else { return Arena(debates: [], shows: []) }
        // Hebrew that holds English is put in reading order once, here.
        for d in arena.debates.indices {
            for s in arena.debates[d].speakers.indices { arena.debates[d].speakers[s].he = arena.debates[d].speakers[s].he.clear }
            for r in arena.debates[d].rounds.indices {
                var round = arena.debates[d].rounds[r]
                for i in round.chunks.indices {
                    round.chunks[i].he = round.chunks[i].he.clear
                    round.chunks[i].note = round.chunks[i].note.clear
                }
                for i in round.ears.indices { round.ears[i].note = round.ears[i].note.clear }
                for i in round.checks.indices { round.checks[i].why = round.checks[i].why.clear }
                round.duel.ask = round.duel.ask.clear
                arena.debates[d].rounds[r] = round
            }
        }
        return arena
    }()
}

/// One sentence of a debate: short enough to be caught again after it was lost.
struct ArenaBit: Identifiable, Equatable {
    var line: Int
    var words: Range<Int>
    var start: Double
    var end: Double
    var text: String
    var id: String { "\(line)-\(words.lowerBound)" }
}

extension Arena.Round {
    var bits: [ArenaBit] {
        var all: [ArenaBit] = []
        for (index, line) in lines.enumerated() {
            let words = line.words
            guard words.count == line.w.count else { continue }
            var from = 0
            for (at, word) in words.enumerated() where at == words.count - 1 || ".?!".contains(word.last ?? " ") {
                all.append(ArenaBit(line: index, words: from..<(at + 1), start: line.w[from][0], end: line.w[at][1],
                                    text: words[from...at].joined(separator: " ")))
                from = at + 1
            }
        }
        return all
    }

    /// The time a span of words takes, with a breath on each side.
    func span(line: Int, words: [Int]) -> (from: Double, to: Double) {
        guard lines.indices.contains(line), words.count == 2, lines[line].w.indices.contains(words[0]),
              lines[line].w.indices.contains(words[1] - 1) else { return (0, 1) }
        return (max(0, lines[line].w[words[0]][0] - 0.06), lines[line].w[words[1] - 1][1] + 0.12)
    }

    func line(at time: Double) -> Int? { lines.lastIndex { $0.t[0] <= time + 0.05 } }
}

/// How much of a hearing was understood: the finger is down while it makes sense.
struct Understanding: Codable, Equatable {
    /// One sample for every quarter of a second.
    static let step = 0.25
    var samples: [Bool?]

    init(seconds: Double) { samples = Array(repeating: nil, count: max(1, Int(seconds / Self.step) + 1)) }

    mutating func mark(_ time: Double, _ held: Bool) {
        let index = Int(time / Self.step)
        if samples.indices.contains(index) { samples[index] = held }
    }

    /// The share of the speech, without the pauses around it, that was followed.
    func share(in spans: [(Double, Double)]) -> Double {
        var all = 0.0, held = 0.0
        for span in spans {
            for index in Int(span.0 / Self.step)...max(Int(span.0 / Self.step), Int(span.1 / Self.step)) where samples.indices.contains(index) {
                all += 1
                if samples[index] == true { held += 1 }
            }
        }
        return all > 0 ? held / all : 0
    }

    /// The curve, smoothed, in so many points.
    func curve(points: Int) -> [Double] {
        guard points > 1 else { return [] }
        let wide = max(2, samples.count / 24)
        return (0..<points).map { point in
            let middle = point * (samples.count - 1) / (points - 1)
            let near = samples[max(0, middle - wide)...min(samples.count - 1, middle + wide)]
            return Double(near.filter { $0 == true }.count) / Double(near.count)
        }
    }
}

/// What was reached in every round, kept on the phone.
@MainActor
final class ArenaProgress: ObservableObject {
    static let shared = ArenaProgress()

    struct Mark: Codable {
        var first: Double
        var best: Double
        var at: Date
    }

    @Published private(set) var marks: [String: Mark] = [:]
    /// Films from elsewhere that he added himself: the address and the name he gave.
    @Published var own: [TubeVideo] = [] { didSet { keep(own, "arena.own") } }

    private init() {
        marks = read("arena.marks") ?? [:]
        own = read("arena.own") ?? []
        if Stagehand.screen == "arena", Stagehand.demo {
            marks = ["ai1": Mark(first: 0.31, best: 0.84, at: .now), "ai2": Mark(first: 0.38, best: 0.79, at: .now), "il1": Mark(first: 0.46, best: 0.9, at: .now)]
        }
    }

    func finish(_ id: String, first: Double, last: Double) {
        if let old = marks[id] {
            marks[id] = Mark(first: old.first, best: max(old.best, last), at: .now)
        } else {
            marks[id] = Mark(first: first, best: last, at: .now)
        }
        guard Stagehand.screen != "arena" else { return }
        keep(marks, "arena.marks")
    }

    private func read<T: Decodable>(_ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private func keep<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: key) }
    }
}
