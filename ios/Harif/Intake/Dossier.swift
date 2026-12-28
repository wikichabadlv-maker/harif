import CryptoKit
import Foundation

/// A closed body of material to be learnt well in a day or two, for a test:
/// chapters to read, and cards that ask it back. It is not part of the
/// long-term memory engine: its schedule is squeezed into hours, not months.
/// The material ships sealed; the learner opens it once with a code.
struct Dossier: Codable {
    var title: String
    var subtitle: String
    var about: String
    /// What to do when, as pairs of a time and an instruction.
    var plan: [[String]]
    var chapters: [Chapter]
    /// The same material cut into small stations, for the second way of learning.
    var stations: [Station]?
    /// Material that stays on paper: pointers, games and oral practice.
    var tour: Tour?

    struct Chapter: Codable, Identifiable {
        var id: String
        var icon: String
        var title: String
        var lead: String
        var blocks: [Block]
        var cards: [Card]
        /// True for a chapter that is there to enrich, not part of the source pages.
        var bonus: Bool?
    }

    /// One piece of a chapter's page. `kind` is one of: h, p, list, pairs,
    /// tree, quote, tip, note, extra. An "extra" is not from the source
    /// pages and always names where it comes from.
    struct Block: Codable {
        var kind: String
        var text: String?
        var title: String?
        var items: [String]?
        var rows: [[String]]?
        var nodes: [Node]?
        var by: String?
        var source: String?

        struct Node: Codable {
            var level: Int
            var text: String
        }
    }

    struct Card: Codable, Identifiable {
        var id: String
        var q: String
        var a: String
        var lures: [String]
        var hint: String?
        /// True when the card asks about an expansion, not about the pages.
        var extra: Bool
        /// For a card that asks to put things in order: the right order.
        var order: [String]?
        /// A badge to show with the question (see `Insignia`).
        var pic: String?
        /// For an open question: the points a full answer has to make.
        var points: [String]?
    }

    var cards: [Card] { chapters.flatMap(\.cards) }

    /// Opens the sealed material with the learner's code. The file holds
    /// nonce, ciphertext and tag (AES-GCM) in base64; the key is the SHA-256
    /// of the code's letters and digits in capitals.
    static func open(code: String, bundle: Bundle = .main) -> Dossier? {
        let clean = String(code.uppercased().filter { $0.isLetter || $0.isNumber })
        guard !clean.isEmpty,
              let url = bundle.url(forResource: "dossier", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8),
              let sealed = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)),
              let box = try? AES.GCM.SealedBox(combined: sealed) else { return nil }
        let key = SymmetricKey(data: Data(SHA256.hash(data: Data(clean.utf8))))
        guard let plain = try? AES.GCM.open(box, using: key) else { return nil }
        return try? JSONDecoder().decode(Dossier.self, from: plain)
    }

    /// A harmless stand-in with every kind of block, for the build machine's photographs.
    static let sample: Dossier = {
        func card(_ id: String, _ q: String, _ a: String, _ lures: [String], order: [String]? = nil) -> Card {
            Card(id: id, q: q, a: a, lures: lures, hint: "רמז לדוגמה", extra: false, order: order)
        }
        let blocks: [Block] = [
            Block(kind: "h", text: "כותרת משנה"),
            Block(kind: "p", text: "פסקה לדוגמה שמסבירה את הנושא בשפה פשוטה, בשתיים או שלוש שורות, כדי לראות איך נראה טקסט רץ."),
            Block(kind: "pairs", title: "טבלה", rows: [["מרקורי", "הקרוב ביותר לשמש"], ["נוגה", "החם ביותר"], ["ארץ", "הבית"]]),
            Block(kind: "tree", title: "עץ", nodes: [.init(level: 0, text: "השמש"), .init(level: 1, text: "כוכבי לכת סלעיים"), .init(level: 2, text: "מאדים"), .init(level: 1, text: "ענקי גז")]),
            Block(kind: "quote", text: "ואף על פי כן, נוע תנוע", by: "מיוחס לגלילאו"),
            Block(kind: "tip", text: "משפט קצר שעוזר לזכור את הסדר."),
            Block(kind: "list", items: ["פריט ראשון", "פריט שני", "פריט שלישי"]),
            Block(kind: "note", text: "הערה על משהו שלא נקרא היטב במקור."),
            Block(kind: "extra", text: "פרט שאינו מהדפים עצמם, ולכן הוא מסומן.", source: "אנציקלופדיה לדוגמה"),
            Block(kind: "ranks", title: "סולם", rows: [["rank-rabat|bars:2", "ראשון", "תנאי"], ["rank-samal|bars:3", "שני", "תנאי"], ["rank-samar|bars:3:leaf", "שלישי", "תנאי"], ["rank-rasal|chev:1", "רביעי", "תנאי"], ["rank-rasar|chev:2", "חמישי", "תנאי"], ["rank-rasam|chev:1:star", "שישי", "תנאי"], ["rank-rasab|chev:2:star", "שביעי", "תנאי"], ["rank-ranag|chev:3:star", "שמיני", "תנאי"], ["rank-sagam|obar:1", "א", "תנאי"], ["rank-segen|obar:2", "ב", "תנאי"], ["rank-seren|obar:3", "ג", "תנאי"], ["rank-rasan|leaf:1", "ד", "תנאי"], ["rank-saal|leaf:2", "ה", "תנאי"], ["rank-alam|leaf:3", "ו", "תנאי"], ["rank-taal|cross:0", "ז", "תנאי"], ["rank-aluf|cross:1", "ח", "תנאי"], ["rank-raal|cross:2", "ט", "תנאי"]]),
            Block(kind: "steps", title: "מדרגות", rows: [["קטן", "תיאור קצר", "דוגמה"], ["בינוני", "תיאור קצר", "דוגמה"], ["גדול", "תיאור קצר", "דוגמה"]]),
            Block(kind: "strip", title: "רצועה", rows: [["line", "גבול עליון", ""], ["band", "חלק ראשון", "פרטים"], ["line", "קו מפריד", ""], ["band", "חלק שני", "פרטים"], ["line", "קו מפריד", ""], ["band", "חלק שלישי", "פרטים"], ["line", "קצה", ""]]),
            Block(kind: "map", title: "מפה", rows: [["פריז", "48.8566", "2.3522", "city", "בירה"], ["מון בלאן", "45.8326", "6.8652", "peak", "פסגה"], ["מרסיי", "43.2965", "5.3698", "water", "נמל"]]),
            Block(kind: "tree", title: "עץ שני", nodes: [.init(level: 0, text: "כדור הארץ"), .init(level: 1, text: "יבשות"), .init(level: 2, text: "אסיה"), .init(level: 2, text: "אפריקה"), .init(level: 1, text: "אוקיינוסים"), .init(level: 2, text: "השקט")]),
        ]
        let cards = [
            Card(id: "s-p", q: "איזה סמל זה?", a: "השביעי", lures: ["השישי", "השמיני", "הרביעי"], hint: nil, extra: false, order: nil, pic: "rank-rasab|chev:2:star"),
            Card(id: "s-o", q: "תאר במילים שלך את מערכת השמש.", a: "שמש אחת במרכז, ושמונה כוכבי לכת סביבה: ארבעה סלעיים קרובים וארבעה ענקים רחוקים.", lures: [], hint: nil, extra: false, order: nil, pic: nil, points: ["שמש במרכז", "שמונה כוכבי לכת", "ארבעה סלעיים קרובים", "ארבעה ענקים רחוקים"]),
            card("s-0", "איזה כוכב לכת הוא הקרוב ביותר לשמש?", "מרקורי", ["נוגה", "מאדים", "ארץ"]),
            card("s-1", "סדר מהקרוב לרחוק", "מרקורי ← נוגה ← ארץ ← מאדים", [], order: ["מרקורי", "נוגה", "ארץ", "מאדים"]),
            card("s-2", "איזה כוכב לכת הוא החם ביותר?", "נוגה", ["מרקורי", "צדק", "מאדים"]),
            card("s-3", "כמה כוכבי לכת יש במערכת השמש?", "שמונה", ["תשעה", "שבעה", "עשרה"]),
        ]
        let aids: [Block] = [
            Block(kind: "plain", text: "הסבר פשוט: השמש במרכז, והכול סובב סביבה.\nכוכב לכת = גוף גדול שמקיף שמש\nירח = גוף שמקיף כוכב לכת", source: "הסבר לדוגמה"),
            Block(kind: "fact", text: "יום אחד בנוגה ארוך משנה שלמה בנוגה.", source: "דוגמה"),
            Block(kind: "extra", text: "מרקורי: הקרוב ביותר לשמש.\nנוגה: החם ביותר.\nקיצור = פירוש הקיצור", source: "מקור לדוגמה"),
            Block(kind: "chain", title: "מי מעל מי", items: ["קו ראשון", "קו שני", "כאן שני הקווים נפגשים"], rows: [["t", "הראש", "מעל כולם", "rank-raal"], ["a", "ראשון", "נותן הוראות", "rank-aluf"], ["a", "שני", "עוזר לו", "rank-taal"], ["b", "מומחה", "קובע איך עושים", "rank-aluf"], ["m", "המפגש", "מקבל משני הקווים", "rank-alam"], ["m", "הבא", "מתחתיו", "rank-saal"]], source: "דוגמה"),
            Block(kind: "cards", title: "אריחים", rows: [["house.fill", "ראשון", "מה שהוא עושה, במילים פשוטות.", "למשל: דוגמה קטנה.", ""], ["antenna.radiowaves.left.and.right", "שני", "עוד הסבר פשוט.", "", ""]], source: "דוגמה"),
        ]
        let chapters = (1...4).map { n in
            Chapter(id: "s\(n)", icon: ["sun.max.fill", "globe", "moon.fill", "sparkles"][n - 1],
                    title: ["מערכת השמש", "כדור הארץ", "הירח", "הכוכבים"][n - 1],
                    lead: "שורת פתיחה קצרה שאומרת מה יש בפרק.",
                    blocks: [Stagehand.stage == 12 ? aids : blocks, [blocks[9]], [blocks[3], blocks[10]], [blocks[11], blocks[12], blocks[13]]][n - 1],
                    cards: cards.map { Card(id: "\(n)-" + $0.id, q: $0.q, a: $0.a, lures: $0.lures, hint: $0.hint, extra: false, order: $0.order, pic: $0.pic, points: $0.points) })
        }
        return Dossier(title: "תיק לדוגמה", subtitle: "חומר למבחן", about: "כל החומר, מסודר לפרקים קצרים.",
                       plan: [["היום", "קריאה אחת של הכול, ותרגול אחרי כל פרק."], ["לפני השינה", "סבב קצר של חזרה חכמה."], ["מחר בבוקר", "מבחן דמה, בלי להציץ."]],
                       chapters: chapters, stations: Dossier.sampleStations, tour: Dossier.sampleTour)
    }()
}

/// The open dossier and how well each of its cards is known. A card climbs
/// one box with every right answer and comes back after a growing pause:
/// minutes at first, then hours, then a day. A miss sends it to the start.
@MainActor
final class DossierStore: ObservableObject {
    static let shared = DossierStore()

    @Published private(set) var dossier: Dossier?
    @Published private(set) var marks: [String: Mark] = [:]
    @Published private(set) var read: Set<String> = []
    /// The days on which each station earned a star, as "2026-12-13".
    @Published private(set) var starDays: [String: [String]] = [:]
    /// How each question, unit and game of the tour went, oldest first.
    /// Only an id, a score and a time: never an answer.
    @Published private(set) var recalls: [String: [Recall]] = [:]

    struct Recall: Codable {
        var score: Int
        var at: Date
    }

    struct Mark: Codable {
        var box = 0
        var due = Date.distantPast
        var seen = 0
        var missed = 0
    }

    private struct Saved: Codable {
        var marks: [String: Mark]
        var read: Set<String>
        var stars: [String: [String]]?
        var recalls: [String: [Recall]]?
    }

    /// The pause before a card returns, by the box it has reached.
    static let pauses: [TimeInterval] = [0, 600, 3600, 4 * 3600, 12 * 3600, 24 * 3600, 72 * 3600]
    /// From this box on a card counts as held.
    static let held = 3

    private let file: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("dossier-progress.json")
    }()

    private init() {
        if Stagehand.screen == "dossier" {
            dossier = Dossier.sample
            return
        }
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            marks = saved.marks
            read = saved.read
            starDays = saved.stars ?? [:]
            recalls = saved.recalls ?? [:]
        }
        if let code = UserDefaults.standard.string(forKey: "dossier.code") {
            dossier = Dossier.open(code: code)
        }
    }

    /// True when the code opened the material. The code is then kept on the phone.
    func unlock(_ code: String) -> Bool {
        guard let opened = Dossier.open(code: code) else { return false }
        dossier = opened
        UserDefaults.standard.set(code, forKey: "dossier.code")
        return true
    }

    func mark(_ id: String) -> Mark { marks[id] ?? Mark() }

    func answer(_ card: Dossier.Card, right: Bool, at now: Date = .now) {
        var mark = self.mark(card.id)
        mark.seen += 1
        if right {
            mark.box = min(mark.box + 1, Self.pauses.count - 1)
            mark.due = now.addingTimeInterval(Self.pauses[mark.box])
        } else {
            mark.box = 0
            mark.missed += 1
            mark.due = now
        }
        marks[card.id] = mark
        save()
    }

    /// An answer given in a station, for the card of the reading way it matches.
    func answer(id: String, right: Bool) {
        guard let card = dossier?.cards.first(where: { $0.id == id }) else { return }
        answer(card, right: right)
    }

    // MARK: Stations

    private static func day(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func stars(_ station: String) -> Int { starDays[station]?.count ?? 0 }

    func starredToday(_ station: String, at now: Date = .now) -> Bool {
        starDays[station]?.contains(Self.day(now)) ?? false
    }

    /// A good blank page earns the station a star, one a day. True when the
    /// star is new. The open cards the station covers are strengthened too.
    func earn(_ station: Dossier.Station, at now: Date = .now) -> Bool {
        for id in station.cards ?? [] { answer(id: id, right: true) }
        guard !starredToday(station.id, at: now) else { return false }
        starDays[station.id, default: []].append(Self.day(now))
        save()
        return true
    }

    // MARK: The tour

    func recall(_ id: String, score: Int, at now: Date = .now) {
        recalls[id, default: []].append(Recall(score: score, at: now))
        save()
    }

    /// Ticks a thing off, or back on.
    func settle(_ id: String) {
        if recalls[id] == nil { recalls[id] = [Recall(score: 2, at: .now)] } else { recalls[id] = nil }
        save()
    }

    func finish(_ chapter: String) {
        guard !read.contains(chapter) else { return }
        read.insert(chapter)
        save()
    }

    private func save() {
        guard Stagehand.screen != "dossier" else { return }
        if let data = try? JSONEncoder().encode(Saved(marks: marks, read: read, stars: starDays, recalls: recalls)) {
            try? data.write(to: file, options: .atomic)
        }
    }

    // MARK: What the screens ask

    func cards(extras: Bool) -> [Dossier.Card] {
        (dossier?.cards ?? []).filter { extras || !$0.extra }
    }

    /// Cards already met whose pause has passed, the longest waiting first.
    func due(extras: Bool, at now: Date = .now) -> [Dossier.Card] {
        cards(extras: extras)
            .filter { mark($0.id).seen > 0 && mark($0.id).due <= now }
            .sorted { mark($0.id).due < mark($1.id).due }
    }

    func fresh(extras: Bool) -> [Dossier.Card] {
        cards(extras: extras).filter { mark($0.id).seen == 0 }
    }

    /// One round of review: what is due, then new cards, about twenty in all.
    func round(extras: Bool) -> [Dossier.Card] {
        let due = Array(self.due(extras: extras).prefix(20))
        let room = max(20 - due.count, due.isEmpty ? 12 : 0)
        return due + Array(fresh(extras: extras).prefix(room))
    }

    /// When the next card comes back, if nothing is due now.
    func nextDue(extras: Bool) -> Date? {
        cards(extras: extras).filter { mark($0.id).seen > 0 }.map { mark($0.id).due }.min()
    }

    func heldCount(in cards: [Dossier.Card]) -> Int {
        cards.filter { mark($0.id).box >= Self.held }.count
    }

    /// The cards that fell most often, for a last look before the test.
    func weak(extras: Bool) -> [Dossier.Card] {
        cards(extras: extras)
            .filter { mark($0.id).missed > 0 && mark($0.id).box < Self.held }
            .sorted { mark($0.id).missed > mark($1.id).missed }
    }
}
