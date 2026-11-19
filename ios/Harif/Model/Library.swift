import SwiftUI

/// One thing to remember: a question, its answer, and when it should return.
struct Item: Codable, Identifiable, Equatable {
    var id: String
    var realm: Realm
    var prompt: String
    var answer: String
    /// A short line shown under the answer: a source, a rule, an example.
    var note: String?
    /// English answers are laid out left to right.
    var answerIsEnglish = false
    var trace = Trace()
    var reviews = 0
}

/// Everything the app knows and how well. Saved on the phone as one file.
@MainActor
final class Library: ObservableObject {
    @Published private(set) var items: [Item] = []
    var scheduler = Scheduler()

    private let file: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("library.json")
    }()

    init() {
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([Item].self, from: data) {
            items = saved
        }
        // New sample items join without disturbing what was already learned.
        let known = Set(items.map(\.id))
        items.append(contentsOf: Samples.all.filter { !known.contains($0.id) })
    }

    func due(at now: Date = .now) -> [Item] {
        items.filter { $0.trace.due <= now }
            .sorted { $0.trace.due < $1.trace.due }
    }

    /// Items that are not due, weakest first, for when you ask for more.
    func extra(at now: Date = .now) -> [Item] {
        items.filter { $0.trace.due > now && $0.reviews > 0 }
            .sorted { scheduler.retrievability($0.trace, at: now) < scheduler.retrievability($1.trace, at: now) }
    }

    func count(in realm: Realm) -> Int { items.filter { $0.realm == realm }.count }

    func strength(of item: Item, at now: Date = .now) -> Double {
        item.reviews == 0 ? 0 : scheduler.retrievability(item.trace, at: now)
    }

    func record(_ recall: Recall, for id: String, at now: Date = .now) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].trace = scheduler.review(items[index].trace, recall, at: now)
        items[index].reviews += 1
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: file, options: .atomic)
    }
}

/// A handful of items so the shell has something real to show. The full
/// content of each realm arrives in its own stage.
enum Samples {
    static let all: [Item] = [
        Item(id: "en-1", realm: .english, prompt: "קשה לי להסביר.", answer: "It's difficult for me to explain.",
             note: "difficult for me, לא difficult to me", answerIsEnglish: true),
        Item(id: "en-2", realm: .english, prompt: "אפשר להזדהות איתו.", answer: "You can relate to him.",
             note: "relate to = להזדהות עם", answerIsEnglish: true),
        Item(id: "en-3", realm: .english, prompt: "הוא מקבל החלטות טובות.", answer: "He makes good decisions.",
             note: "he makes, ובלי a לפני רבים", answerIsEnglish: true),
        Item(id: "en-4", realm: .english, prompt: "הוא לא מת.", answer: "He didn't die.",
             note: "אחרי didn't בא הפועל בצורת הבסיס", answerIsEnglish: true),
        Item(id: "ma-1", realm: .math, prompt: "7 × 8", answer: "56"),
        Item(id: "ma-2", realm: .math, prompt: "כמה הם 25% מתוך 80?", answer: "20", note: "רבע של 80"),
        Item(id: "ma-3", realm: .math, prompt: "½ + ¼", answer: "¾", note: "חצי הוא שני רבעים"),
        Item(id: "hi-1", realm: .history, prompt: "באיזו שנה פרצה המהפכה הצרפתית?", answer: "1789"),
        Item(id: "hi-2", realm: .history, prompt: "באיזו שנה פלש נפוליאון לרוסיה?", answer: "1812"),
    ]
}
