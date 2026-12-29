import SwiftUI
import UniformTypeIdentifiers

/// The text of the book itself. It is never part of the app: he brings his
/// own copy once, as a file, and it stays on his phone.
struct BookText: Codable {
    var format: String
    var title: String
    var chapters: [Chapter]
    var figures: [String: String]

    struct Chapter: Codable {
        var number: Int
        var title: String
        var body: [Block]
        var notes: [String]

        var words: Int { body.reduce(0) { $0 + ($1.k == .img ? 0 : $1.t.split(separator: " ").count) } }
    }

    struct Block: Codable, Identifiable {
        var id: String
        var k: Kind
        var t: String
        /// The caption of a figure, and a description of what it shows.
        var cap: String?
        var note: String?
    }

    enum Kind: String, Codable { case p, li, h, img }
}

/// Where the book stands once it was brought in: one file per chapter, and
/// the figures beside them.
@MainActor
final class BookShelf: ObservableObject {
    static let shared = BookShelf()

    struct Entry: Codable, Identifiable {
        var number: Int
        var title: String
        var words: Int
        var id: Int { number }
    }

    enum Trouble: LocalizedError {
        case strange, unreadable
        var errorDescription: String? {
            switch self {
            case .strange: "זה לא קובץ הספר. שם הקובץ הנכון הוא kahneman.safrabook"
            case .unreadable: "הקובץ לא נפתח. נסה לשמור אותו קודם באפליקציית הקבצים ולבחור אותו משם."
            }
        }
    }

    @Published private(set) var index: [Entry] = []
    /// Said once after a file arrived from outside the app.
    @Published var news: String?

    private var kept: [Int: BookText.Chapter] = [:]
    private let home: URL

    var stands: Bool { !index.isEmpty }

    private init() {
        let staged = Stagehand.screen == "book"
        home = URL.applicationSupportDirectory.appending(path: staged ? "book-sample" : "book")
        if staged {
            try? FileManager.default.removeItem(at: home)
            if Stagehand.demo { bringSample() }
        }
        index = (try? Data(contentsOf: home.appending(path: "index.json"))).flatMap { try? JSONDecoder().decode([Entry].self, from: $0) } ?? []
    }

    func has(_ number: Int) -> Bool { index.contains { $0.number == number } }

    func chapter(_ number: Int) -> BookText.Chapter? {
        if let chapter = kept[number] { return chapter }
        guard let data = try? Data(contentsOf: home.appending(path: "\(number).json")),
              let chapter = try? JSONDecoder().decode(BookText.Chapter.self, from: data) else { return nil }
        kept[number] = chapter
        return chapter
    }

    func figure(_ name: String) -> UIImage? { UIImage(contentsOfFile: home.appending(path: name).path(percentEncoded: false)) }

    /// A file that was handed over by another app.
    func arrive(_ url: URL) {
        guard url.isFileURL else { return }
        do {
            try bring(url)
            news = "הספר כולו נמצא עכשיו באפליקציה, ונשאר רק בטלפון שלך. הוא מחכה במסך ״החוט״."
        } catch { news = error.localizedDescription }
    }

    func bring(_ url: URL) throws {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw Trouble.unreadable }
        guard let text = try? JSONDecoder().decode(BookText.self, from: data), text.format == "safra-book", !text.chapters.isEmpty else { throw Trouble.strange }
        try put(text)
    }

    private func put(_ text: BookText) throws {
        let files = FileManager.default
        try files.createDirectory(at: home, withIntermediateDirectories: true)
        for var chapter in text.chapters {
            chapter.title = chapter.title.clear
            for index in chapter.body.indices where chapter.body[index].k != .img { chapter.body[index].t = chapter.body[index].t.clear }
            try JSONEncoder().encode(chapter).write(to: home.appending(path: "\(chapter.number).json"), options: .atomic)
        }
        for (name, code) in text.figures where !name.contains("/") {
            if let data = Data(base64Encoded: code) { try data.write(to: home.appending(path: name), options: .atomic) }
        }
        let entries = text.chapters.map { Entry(number: $0.number, title: $0.title, words: $0.words) }
        try JSONEncoder().encode(entries).write(to: home.appending(path: "index.json"), options: .atomic)
        kept = [:]
        index = entries
    }

    // MARK: A stand-in for photographs

    /// A harmless book with the right shape: our own filler words under the
    /// guide's paragraph numbers. It takes the same way in as the real file.
    private func bringSample() {
        let filler = [
            "כאן תעמוד פסקה מתוך הספר עצמו. זה טקסט הדגמה בלבד, שנכתב כדי לראות איך דף ארוך נראה על המסך: כמה מילים נכנסות בשורה, כמה אוויר יש בין השורות, והאם אפשר לשבת איתו חצי שעה בלי להתעייף.",
            "פסקה שנייה, ארוכה יותר, כדי שהעין תרגיש רצף. הקורא מגיע אליה אחרי שהמורה אמר לו מה לחפש, והוא כבר יודע איזו שאלה עומדת על הפרק. לכן הוא לא אוסף עובדות אלא עוקב אחר מהלך: מה נטען, מה מובא כדי לתמוך בטענה, ומה עוד נשאר פתוח. גם הפסקה הזאת אינה מהספר.",
            "שורה קצרה של הדגמה.",
            "עוד פסקת הדגמה באורך בינוני. היא מופיעה כאן רק כדי שהשוליים, הצבעים והכרטיסים שסביבה ייראו כפי שייראו בקריאה אמיתית.",
        ]
        let chapters = Guide.numbers.compactMap { number -> BookText.Chapter? in
            guard let guide = Guide.of(number), let last = guide.parts.last?.to.split(separator: ".").last.flatMap({ Int($0) }) else { return nil }
            let body = (1...last).map { step in
                step == 4 ? BookText.Block(id: "\(number).\(step)", k: .img, t: "sample.png", cap: "תרשים הדגמה", note: "ריבוע ועיגול.")
                    : BookText.Block(id: "\(number).\(step)", k: .p, t: filler[step % 4])
            }
            return BookText.Chapter(number: number, title: Book.shared.chapter(number)?.title ?? "", body: body, notes: ["הערת הדגמה."])
        }
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 300)).pngData { canvas in
            UIColor.black.setStroke()
            canvas.cgContext.setLineWidth(6)
            canvas.cgContext.stroke(CGRect(x: 60, y: 60, width: 180, height: 180))
            canvas.cgContext.strokeEllipse(in: CGRect(x: 350, y: 60, width: 180, height: 180))
        }
        let sample = BookText(format: "safra-book", title: "הדגמה", chapters: chapters, figures: ["sample.png": picture.base64EncodedString()])
        let file = URL.temporaryDirectory.appending(path: "sample.safrabook")
        try? JSONEncoder().encode(sample).write(to: file)
        try? bring(file)
    }
}

/// The teacher who sits beside him: what every paragraph does in the
/// argument, where to stop and guess, what is known today about each study,
/// and questions that need a real explanation.
struct Guide: Codable {
    var number: Int
    var open: Open
    var parts: [Part]
    var margin: [String: Margin]
    var stops: [Stop]
    var deep: [Deep]
    var outline: [Link]
    var terms: [Term]
    var master: [Question]
    /// A word the scan lost: paragraph, what stands there, what was printed.
    var fix: [[String]]?

    struct Open: Codable { var q: String; var text: [String]; var carry: String }
    struct Part: Codable { var title: String; var from: String; var to: String; var lead: String; var ask: [Question] }
    struct Question: Codable { var q: String; var a: [String]; var points: [String] }
    struct Margin: Codable { var r: Role; var t: String }
    enum Role: String, Codable { case claim, proof, example, term, limit, turn, step, aside }
    struct Stop: Codable {
        var at: String
        var when: When
        var kind: Kind
        var q: String
        var options: [String]?
        var right: Int?
        var a: String
        enum When: String, Codable { case before, after }
        enum Kind: String, Codable { case guess, `try`, think }
    }
    struct Deep: Codable {
        var at: String
        var kind: Kind
        var title: String
        var text: [String]
        var facts: [[String]]?
        var src: [String]?
        enum Kind: String, Codable { case study, term, person, link, doubt, life }
    }
    struct Link: Codable { var j: String; var t: String }
    struct Term: Codable { var he: String; var en: String; var def: String; var eg: String; var mix: String }

    static let numbers = Array(1...9) + [17]
    private static var kept: [Int: Guide] = [:]

    @MainActor static func of(_ number: Int) -> Guide? {
        if let guide = kept[number] { return guide }
        guard let url = Bundle.main.url(forResource: String(format: "guide-%02d", number), withExtension: "json"),
              let data = try? Data(contentsOf: url), let guide = Book.read(Guide.self, data) else { return nil }
        kept[number] = guide
        return guide
    }
}

/// What he did at the desk: where he stopped, what he guessed, what he wrote,
/// and which of the deep questions are on their way back to him.
@MainActor
final class BookDesk: ObservableObject {
    static let shared = BookDesk()
    private static let key = "book.desk"

    struct Card: Codable { var stage: Int; var due: Date }
    /// One answer he gave on one day. They are kept, so that he can see himself change.
    struct Try: Codable { var at: Date; var text: String; var held: Int; var of: Int }
    struct State: Codable {
        /// The page of each chapter he is on, and the paragraph in it.
        var page: [Int: Int] = [:]
        var spot: [Int: String] = [:]
        var done: Set<Int> = []
        var picked: [String: Int] = [:]
        var words: [String: String] = [:]
        var cards: [String: Card] = [:]
        // Added later, so an older file may not have them.
        var tries: [String: [Try]]?
        var told: Set<String>?
        var seen: [Int: Date]?
        var round: Date?
    }

    @Published private(set) var state: State
    private let staged = Stagehand.screen == "book"
    /// For photographs: every stop answered and every card open.
    static var answered: Bool { Stagehand.screen == "book" && UserDefaults.standard.bool(forKey: "picked") }

    private init() {
        let saved = staged ? nil : UserDefaults.standard.data(forKey: Self.key)
        state = saved.flatMap { try? JSONDecoder().decode(State.self, from: $0) } ?? State()
        if Self.answered {
            for number in Guide.numbers {
                for exhibit in Exhibit.of(number).live { state.picked[exhibit.key] = 0 }
                for stop in Guide.of(number)?.stops ?? [] { state.picked["\(stop.at)|\(stop.when.rawValue)"] = stop.right ?? 0 }
            }
        }
    }

    private func change(_ edit: (inout State) -> Void) {
        edit(&state)
        if !staged, let data = try? JSONEncoder().encode(state) { UserDefaults.standard.set(data, forKey: Self.key) }
    }

    func begun(_ number: Int) -> Bool { state.page[number] != nil }
    func finished(_ number: Int) -> Bool { state.done.contains(number) }
    func turn(_ number: Int, to page: Int) { change { $0.page[number] = page; $0.spot[number] = nil } }
    func rest(_ number: Int, at spot: String) { if state.spot[number] != spot { change { $0.spot[number] = spot } } }
    func finish(_ number: Int) { change { $0.done.insert(number); $0.page[number] = 0; $0.spot[number] = nil } }
    func pick(_ key: String, _ choice: Int) { change { $0.picked[key] = choice } }
    func write(_ key: String, _ text: String) { if state.words[key, default: ""] != text { change { $0.words[key] = text } } }

    func tell(_ id: String) { change { var all = $0.told ?? []; if all.remove(id) == nil { all.insert(id) }; $0.told = all } }
    func visit(_ number: Int) { change { var all = $0.seen ?? [:]; all[number] = .now; $0.seen = all } }
    /// He was here on another day, and the thread of thought has cooled.
    func away(_ number: Int) -> Bool { (state.seen?[number]).map { Date.now.timeIntervalSince($0) > 16 * 3_600 } ?? false }
    func attempt(_ key: String, _ text: String, held: Int, of: Int) {
        change { var all = $0.tries ?? [:]; all[key, default: []].append(Try(at: .now, text: text, held: held, of: of)); $0.tries = all }
    }
    func rounded() { change { $0.round = .now } }
    var roundDone: Bool { state.round.map { Calendar.current.isDateInToday($0) } ?? false }
    /// A question he did not reach comes on a day of its own.
    func plan(_ key: String, days: Double) { change { if $0.cards[key] == nil { $0.cards[key] = Card(stage: 0, due: .now.addingTimeInterval(days * 86_400 - 6 * 3_600)) } } }

    /// How well he explained: 0 not at all, 1 in part, 2 the whole of it.
    func mark(_ key: String, _ level: Int, at now: Date = .now) {
        change {
            let old = $0.cards[key]?.stage ?? -1
            let stage = level == 2 ? min(old + 1, BookProgress.gaps.count - 1) : max(old - (level == 0 ? 1 : 0), 0)
            let days = level == 0 ? 1 : BookProgress.gaps[stage]
            $0.cards[key] = Card(stage: stage, due: now.addingTimeInterval(days * 86_400 - 6 * 3_600))
        }
    }

    func due(at now: Date = .now) -> [String] { state.cards.filter { $0.value.due <= now }.sorted { $0.value.due < $1.value.due }.map(\.key) }

    static func question(_ key: String) -> (number: Int, question: Guide.Question)? {
        let bits = key.split(separator: ".").compactMap { Int($0) }
        guard bits.count == 2, let guide = Guide.of(bits[0]), guide.master.indices.contains(bits[1]) else { return nil }
        return (bits[0], guide.master[bits[1]])
    }
}

/// The one step only he can do: bring the book in.
struct BookGate: View {
    var skip: (() -> Void)?

    @ObservedObject private var shelf = BookShelf.shared
    @State private var choosing = false
    @State private var trouble: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: "books.vertical.fill").font(.system(size: 54)).foregroundStyle(Loom.gold)
            Text("הספר עצמו, כולו").font(Gallery.serif(32))
            Text("כאן קוראים את הטקסט המלא של כהנמן, עם מורה לצדך. הספר לא נמצא בתוך האפליקציה, כי האפליקציה פתוחה לכולם והוא לא. לכן טוענים אותו פעם אחת מהקובץ ששלחתי לך, והוא נשאר רק בטלפון שלך.")
                .font(.body).lineSpacing(6)
            VStack(alignment: .leading, spacing: 10) {
                line(1, "פתח את הקובץ kahneman.safrabook בשיחה, ובחר שיתוף ואז ״שמירה בקבצים״.")
                line(2, "חזור לכאן, הקש על הכפתור ובחר אותו.")
            }
            Button { choosing = true } label: {
                Text("לבחור את קובץ הספר").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.red)
            if let trouble { Text(trouble).font(.callout.weight(.semibold)).foregroundStyle(Loom.coral) }
            if let skip {
                Button("להמשיך הפעם בלי הספר", action: skip).font(.subheadline.weight(.semibold)).foregroundStyle(Loom.quiet)
                    .frame(maxWidth: .infinity).padding(.top, 4)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(24)
        .foregroundStyle(Loom.cream)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [UTType("app.harif.book") ?? .data, .json, .data]) { result in
            do {
                try shelf.bring(try result.get())
                Sound.play(.build)
                Juice.success()
                trouble = nil
            } catch { trouble = error.localizedDescription }
        }
    }

    private func line(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)").font(Gallery.serif(20)).foregroundStyle(Loom.gold)
            Text(text).font(.callout).lineSpacing(4)
        }
    }
}
