import SwiftUI

/// The UX course as it is taught here: chapters in the order of the real
/// course, each one a question, and each question a few short stations.
/// A station is felt first, then explained, practised and recalled.
struct Chapter: Codable, Identifiable {
    var id: String
    var number: Int
    var title: String
    /// The one question the whole chapter answers.
    var ask: String
    var art: String?
    var stations: [Station]

    struct Station: Codable, Identifiable {
        var id: String
        var title: String
        var ask: String
        var minutes: Int
        var art: String?
        var steps: [Step]
        /// Something to look for in the real world until the next time.
        var notice: String?
    }

    struct Step: Codable {
        var kind: Kind
        var title: String?
        var text: String?
        var art: String?
        var atom: String?
        var beats: [Beat]?
        var buckets: [String]?
        var items: [Item]?
        var options: [Option]?
        var who: String?
        var need: String?
        var truth: String?
        var turns: [[Option]]?
        var parts: [Part]?
    }

    /// One block of a lesson: a paragraph, a heading, a worked case, a
    /// question to stop at, a doubt, or the thread to the next station.
    struct Part: Codable {
        enum Shape: String, Codable { case text, head, story, ask, doubt, link, row, fig }
        var k: Shape
        var h: String?
        var t: String
        /// The kind of a living figure, and its rows. A case keeps the symbol of each scene in the rows.
        var f: String?
        var d: [[String]]?
    }

    enum Kind: String, Codable { case idea, sort, order, `case`, recall, interview, levers, gauge, sprint, tune, blind, race, lesson }

    /// One link in a chain of reasoning: how it joins the one before, and what it says.
    struct Beat: Codable {
        var j: String?
        var i: String
        var t: String
    }

    struct Item: Codable {
        var t: String
        var b: Int?
        var why: String?
        var atom: String?
    }

    struct Option: Codable {
        var t: String
        var ok: Bool
        var why: String
        var says: String?
    }

    static let all: [Chapter] = {
        guard let url = Bundle.main.url(forResource: "course-ux", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data),
              let tidy = try? JSONSerialization.data(withJSONObject: clear(raw)) else { return [] }
        return (try? JSONDecoder().decode([Chapter].self, from: tidy)) ?? []
    }()

    /// Every text is put in reading order once, here. Names and keys have no
    /// Hebrew in them, and pass through untouched.
    private static func clear(_ value: Any) -> Any {
        if let text = value as? String { return text.clear }
        if let list = value as? [Any] { return list.map(clear) }
        if let box = value as? [String: Any] { return box.mapValues(clear) }
        return value
    }
}

extension Chapter.Station {
    /// The facts this station hands to memory.
    var atoms: [String] {
        var seen = Set<String>()
        return steps.flatMap { [$0.atom] + ($0.items ?? []).map(\.atom) }.compactMap { $0 }.filter { seen.insert($0).inserted }
    }
}

/// Which stations were walked through to the end.
@MainActor
final class CourseProgress: ObservableObject {
    static let shared = CourseProgress()
    static let key = "ux.done"

    @Published private(set) var done: Set<String>

    private init() {
        done = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
        if Stagehand.screen == "ux", Stagehand.demo { done = ["ux1-1", "ux1-2", "ux1-3", "ux2-1", "ux2-2", "ux3-1", "ux3-2"] }
    }

    func finish(_ id: String) {
        done.insert(id)
        guard Stagehand.screen != "ux" else { return }
        UserDefaults.standard.set(Array(done), forKey: Self.key)
    }

    func next(in chapter: Chapter) -> Chapter.Station? { chapter.stations.first { !done.contains($0.id) } }

    /// A mixed round: exercises of every kind from what was already learned,
    /// in no order, so each one starts with working out what it is about.
    func mix(count: Int = 6) -> Chapter.Station? {
        let stations = Chapter.all.flatMap(\.stations).filter { done.contains($0.id) }
        let steps = stations.flatMap(\.steps).filter { [.sort, .order, .case].contains($0.kind) }.shuffled()
        guard steps.count >= 4 else { return nil }
        return Chapter.Station(id: "ux-mix", title: "ערבוב", ask: "מה שייך לאן?", minutes: 5,
                               art: "ux-market", steps: Array(steps.prefix(count)), notice: nil)
    }
}
