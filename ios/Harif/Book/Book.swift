import SwiftUI

/// "Thinking, Fast and Slow" as it is taught here: one thread that is woven
/// chapter by chapter. A chapter leaves three things behind: what it adds,
/// the one proof that carries it, and how it is tied to what came before.
struct Book: Codable {
    var chapters: [Chapter]
    var later: [Later]
    var opening: Opening
    var debates: [Debate]
    /// Five ideas that cross the whole book, each with its own colour.
    var ideas: [String]

    struct Chapter: Codable, Identifiable {
        var number: Int
        var word: String
        var title: String
        var minutes: Int
        var ideas: [Int]
        var ask: String
        var gain: String
        var story: [Beat]
        var proof: Proof
        var studies: [Study]
        var stranger: Stranger
        var points: [String]
        var habit: String?
        var situations: [Situation]
        /// The open question that pulls towards the next chapter.
        var next: String
        var id: Int { number }
    }

    struct Beat: Codable { var t: String; var j: String?; var i: String }
    struct Proof: Codable { var name: String; var text: String; var shows: String; var limit: String }
    struct Study: Codable { var name: String; var text: String; var status: Status }
    /// How a study stands today. `carry` is the one the chapter rests on.
    enum Status: String, Codable { case carry, holds, limits, open, fell }
    struct Stranger: Codable { var says: String; var fix: String }
    struct Situation: Codable { var t: String; var a: String }
    struct Later: Codable { var number: Int; var title: String; var idea: Int }
    struct Opening: Codable {
        var title: String
        var lines: [Line]
        var bottom: String
        var note: String
        struct Line: Codable { var n: Int; var word: String; var t: String }
    }
    struct Debate: Codable, Identifiable {
        var id: String
        var title: String
        var who: String
        var claim: String
        var steel: String
        var defend: [[String]]
        var twist: String
        var mind: String
    }

    static let shared: Book = {
        guard let url = Bundle.main.url(forResource: "book-kahneman", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data),
              let tidy = try? JSONSerialization.data(withJSONObject: clear(raw)),
              let book = try? JSONDecoder().decode(Book.self, from: tidy) else {
            return Book(chapters: [], later: [], opening: Opening(title: "", lines: [], bottom: "", note: ""), debates: [], ideas: [])
        }
        return book
    }()

    static func read<T: Decodable>(_ type: T.Type, _ data: Data) -> T? {
        guard let raw = try? JSONSerialization.jsonObject(with: data),
              let tidy = try? JSONSerialization.data(withJSONObject: clear(raw)) else { return nil }
        return try? JSONDecoder().decode(type, from: tidy)
    }

    private static func clear(_ value: Any) -> Any {
        if let text = value as? String { return text.clear }
        if let list = value as? [Any] { return list.map(clear) }
        if let box = value as? [String: Any] { return box.mapValues(clear) }
        return value
    }

    static let trunk = Array(1...9)
    func chapter(_ number: Int) -> Chapter? { chapters.first { $0.number == number } }
}

/// The colours of the book: a night table, and threads lit by a lamp.
enum Loom {
    static let night = Color(hex: 0x12121F)
    static let table = Color(hex: 0x1D1D2E)
    static let cream = Color(hex: 0xF3EEE4)
    static let quiet = Color(hex: 0xA6A2B5)
    static let gold = Color(hex: 0xF2C14E)
    static let coral = Color(hex: 0xFF8468)
    static let mint = Color(hex: 0x63D2B4)
    static let sky = Color(hex: 0x7FB2FF)
    static let lilac = Color(hex: 0xC79BFF)
    static let ideas = [gold, coral, mint, sky, lilac]
}

/// What was woven and when. Everything is one line in a log, kept as plain
/// text, and the state of every chapter is read off it.
@MainActor
final class BookProgress: ObservableObject {
    static let shared = BookProgress()
    static let key = "book.log"
    private static let likingKey = "book.liking"

    /// Days to wait after each good recall. The first two bring a new
    /// situation; from the third on the chapter comes back as part of the map.
    static let gaps: [Double] = [2, 7, 21, 45, 90, 180]

    struct Knot {
        var stage = 0
        var due: Date
        var situations = 0
        var tied: Date
    }

    @Published private(set) var log: [String]
    @Published private(set) var knots: [Int: Knot] = [:]
    /// The hearts he gave the six people, long before he was asked the real question.
    @Published private(set) var liking: [String: Int]

    private var staged: Bool { Stagehand.screen == "book" }

    private init() {
        log = UserDefaults.standard.stringArray(forKey: Self.key) ?? []
        liking = (UserDefaults.standard.dictionary(forKey: Self.likingKey) as? [String: Int]) ?? [:]
        if Stagehand.screen == "book" {
            log = []
            if Stagehand.demo {
                let old = Int(Date.now.timeIntervalSince1970) - 3 * 86_400
                log = ["open|0|\(old)|1"] + (1...6).map { "knot|\($0)|\($0 < 3 ? old : old + 2 * 86_400)|1" }
                if (2...3).contains(Stagehand.stage) || Stagehand.stage == 5 { log += (7...9).map { "knot|\($0)|\(old)|1" } }
            }
        }
        replay()
    }

    var opened: Bool { log.contains { $0.hasPrefix("open|") } }
    func tied(_ number: Int) -> Bool { knots[number] != nil }
    var trunkDone: Bool { Book.trunk.allSatisfy(tied) }

    /// The next chapter to weave: the trunk in order, and flight school last.
    var next: Book.Chapter? { Book.shared.chapters.first { !tied($0.number) } }

    func due(at now: Date = .now) -> [Int] {
        knots.filter { $0.value.due <= now }.sorted { $0.value.due < $1.value.due }.map(\.key)
    }

    /// The test opens two weeks after the last knot of the trunk.
    var examDate: Date? {
        guard trunkDone, let last = Book.trunk.compactMap({ knots[$0]?.tied }).max() else { return nil }
        return last.addingTimeInterval(14 * 86_400)
    }
    var examScore: Int? { log.last { $0.hasPrefix("exam|") }?.split(separator: "|").last.flatMap { Int($0) } }
    func debated(_ id: String) -> Bool { log.contains { $0.hasPrefix("debate|\(id)|") } }

    func open() { if !opened { note("open", "0", 1) } }
    func tie(_ number: Int) { if !tied(number) { note("knot", "\(number)", 1) } }
    func situation(_ number: Int, right: Bool) { note("situ", "\(number)", right ? 1 : 0) }
    /// Claim and proof are marked apart; a chapter is held only with both.
    func recall(_ number: Int, claim: Bool, proof: Bool) {
        note("map", "\(number)", (claim ? 1 : 0) + (proof ? 2 : 0))
    }
    func debate(_ id: String) { note("debate", id, 1) }
    func exam(_ score: Int) { note("exam", "0", score) }

    func like(_ marks: [String: Int]) {
        liking = marks
        if !staged { UserDefaults.standard.set(marks, forKey: Self.likingKey) }
    }

    private func note(_ kind: String, _ what: String, _ value: Int) {
        log.append("\(kind)|\(what)|\(Int(Date.now.timeIntervalSince1970))|\(value)")
        if !staged { UserDefaults.standard.set(log, forKey: Self.key) }
        replay()
    }

    private func replay() {
        var all: [Int: Knot] = [:]
        for line in log {
            let part = line.split(separator: "|").map(String.init)
            guard part.count == 4, let number = Int(part[1]), let stamp = Double(part[2]), let value = Int(part[3]) else { continue }
            let at = Date(timeIntervalSince1970: stamp)
            // A few hours early is still the right day.
            func after(_ days: Double) -> Date { at.addingTimeInterval(days * 86_400 - 6 * 3_600) }
            switch part[0] {
            case "knot":
                all[number] = Knot(due: after(Self.gaps[0]), tied: at)
            case "situ", "map":
                guard var knot = all[number] else { continue }
                if part[0] == "situ" { knot.situations += 1 }
                let held = part[0] == "situ" ? value == 1 : value == 3
                knot.stage = held ? min(knot.stage + 1, Self.gaps.count - 1) : max(knot.stage - 1, 0)
                knot.due = after(held ? Self.gaps[knot.stage] : 2)
                all[number] = knot
            default: break
            }
        }
        knots = all
    }
}
