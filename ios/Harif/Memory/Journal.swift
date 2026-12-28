import SwiftUI

/// The diary of how the app is actually used: what was opened, for how long,
/// whether it was finished or left, what was skipped as too easy. The answer
/// log says what he remembers; this says how he likes to learn. It is kept on
/// the phone only, in one file, and nothing is ever sent anywhere.
@MainActor
final class Journal: ObservableObject {
    struct Entry: Codable, Equatable {
        var at: Date
        /// "sitting", "read", "story", "film", "talk", "live", "picture",
        /// "speech", "known", "skipUnit", "tab", "open", "place".
        var kind: String
        /// What it was: an atom, a piece, a unit, a tab.
        var id: String
        /// How long it stayed on the screen.
        var seconds: Double?
        /// Whether it was taken to its end.
        var done: Bool?
        /// The world it belongs to, when it has one.
        var world: String?
        /// Free numbers: answers given, right answers, steps planned.
        var counts: [String: Int]?
    }

    static let shared = Journal()
    @Published private(set) var entries: [Entry] = []

    private let file: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("journal.json")
    }()

    private init() {
        guard !Stagehand.demo, let data = try? Data(contentsOf: file),
              let saved = try? JSONDecoder().decode([Entry].self, from: data) else { return }
        entries = saved
    }

    func note(_ kind: String, _ id: String, seconds: Double? = nil, done: Bool? = nil,
              world: Atom.World? = nil, counts: [String: Int]? = nil) {
        entries.append(Entry(at: .now, kind: kind, id: id, seconds: seconds.map { ($0 * 10).rounded() / 10 },
                             done: done, world: world?.rawValue, counts: counts))
        // Two years of heavy use stay far below this; the oldest go first.
        if entries.count > 20_000 { entries.removeFirst(entries.count - 20_000) }
        guard !Stagehand.demo, let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: file, options: .atomic)
    }

    // MARK: What the diary says

    private func recent(_ days: Double) -> [Entry] {
        let start = Date.now.addingTimeInterval(-days * 86_400)
        return entries.filter { $0.at >= start }
    }

    /// The usual length of a sitting in minutes, once there are enough to tell.
    var usualMinutes: Int? {
        let lengths = recent(21).filter { $0.kind == "sitting" && ($0.seconds ?? 0) > 60 }.compactMap(\.seconds).sorted()
        guard lengths.count >= 4 else { return nil }
        return max(5, Int((lengths[lengths.count / 2] / 60).rounded()))
    }

    /// The share of sittings left before their end.
    var quitRate: Double? {
        let sittings = recent(21).filter { $0.kind == "sitting" }
        guard sittings.count >= 4 else { return nil }
        return Double(sittings.filter { $0.done == false }.count) / Double(sittings.count)
    }

    /// Minutes spent in each kind of activity in the last three weeks, most first.
    var minutesByKind: [(kind: String, minutes: Int)] {
        var sums: [String: Double] = [:]
        for entry in recent(21) { if let seconds = entry.seconds { sums[entry.kind, default: 0] += seconds } }
        let all: [(kind: String, minutes: Int)] = sums.map { (kind: $0.key, minutes: Int(($0.value / 60).rounded())) }
        return all.filter { $0.minutes > 0 }.sorted { $0.minutes > $1.minutes }
    }

    /// Kinds that are opened and left within twenty seconds more often than not.
    var abandoned: [String] {
        var opened: [String: Int] = [:], left: [String: Int] = [:]
        for entry in recent(30) where entry.seconds != nil && entry.kind != "sitting" && entry.kind != "tab" {
            opened[entry.kind, default: 0] += 1
            if (entry.seconds ?? 0) < 20, entry.done != true { left[entry.kind, default: 0] += 1 }
        }
        return opened.filter { $0.value >= 3 && Double(left[$0.key] ?? 0) / Double($0.value) > 0.5 }.map(\.key).sorted()
    }

    /// How many new atoms of a world were waved off as already known, out of those met.
    func knownShare(_ world: Atom.World, met: Int) -> Double? {
        let known = entries.filter { $0.kind == "known" && $0.world == world.rawValue }.count
        guard known + met >= 8 else { return nil }
        return Double(known) / Double(known + met)
    }

    static func name(of kind: String) -> String {
        switch kind {
        case "sitting": "סשן לימוד"
        case "read": "קריאות"
        case "story": "העמקות"
        case "film": "סרטים"
        case "talk": "שיחות מוכנות"
        case "live": "שיחה חיה"
        case "picture": "תיאור תמונה"
        case "speech": "נאום דקה"
        case "place": "מבחן מיקום"
        case "course": "קורס חוויית משתמש"
        case "book": "לחשוב מהר, לחשוב לאט"
        case "intake": "קליטה לגדוד"
        default: kind
        }
    }
}

/// Notes in the diary how long a screen stayed open and whether it was finished.
private struct Tracked: ViewModifier {
    var kind: String
    var id: String
    var world: Atom.World?
    var done: () -> Bool
    @State private var opened = Date.now

    func body(content: Content) -> some View {
        content
            .onAppear { opened = .now }
            .onDisappear {
                Journal.shared.note(kind, id, seconds: Date.now.timeIntervalSince(opened), done: done(), world: world)
            }
    }
}

extension View {
    func tracked(_ kind: String, _ id: String, world: Atom.World? = nil, done: @escaping () -> Bool = { false }) -> some View {
        modifier(Tracked(kind: kind, id: id, world: world, done: done))
    }
}

extension Mind {
    /// Hours of the day in which most answers are given, e.g. "21:00 עד 23:00".
    var favouriteHours: String? {
        let recent = log.suffix(1500)
        guard recent.count >= 60 else { return nil }
        var hours = Array(repeating: 0, count: 24)
        for event in recent { hours[Calendar.current.component(.hour, from: event.at)] += 1 }
        // The best window of three hours in a row.
        var best = 20
        var most = -1
        for start in 0..<24 {
            let sum: Int = hours[start] + hours[(start + 1) % 24] + hours[(start + 2) % 24]
            if sum > most {
                most = sum
                best = start
            }
        }
        let share: Double = Double(most) / Double(recent.count)
        return String(format: "%02d:00 עד %02d:00 (%d%% מהתשובות)", best, (best + 3) % 24, Int(share * 100))
    }

    /// Right answers out of all in the last 30 days, by world. Only worlds with enough answers.
    var accuracyByWorld: [(world: Atom.World, share: Double, count: Int)] {
        let start = Date.now.addingTimeInterval(-30 * 86_400)
        let worlds = Dictionary(uniqueKeysWithValues: atoms.map { ($0.id, $0.world) })
        var right: [Atom.World: Int] = [:], all: [Atom.World: Int] = [:]
        for event in log where event.at >= start && !event.inGame {
            guard let world = worlds[event.atom] else { continue }
            all[world, default: 0] += 1
            if event.recall != .again { right[world, default: 0] += 1 }
        }
        var out: [(world: Atom.World, share: Double, count: Int)] = []
        for world in Atom.World.allCases {
            guard let count = all[world], count >= 15 else { continue }
            out.append((world: world, share: Double(right[world] ?? 0) / Double(count), count: count))
        }
        return out
    }

    /// Right answers out of all, by the kind of question.
    var accuracyByProbe: [(probe: Probe, share: Double, count: Int)] {
        var out: [(probe: Probe, share: Double, count: Int)] = []
        for probe in Probe.allCases {
            let events = log.suffix(2000).filter { $0.probe == probe && !$0.inGame }
            guard events.count >= 15 else { continue }
            out.append((probe: probe, share: Double(events.filter { $0.recall != .again }.count) / Double(events.count), count: events.count))
        }
        return out
    }

    /// In a world where the first, easy question is almost never missed, it is
    /// only a delay: new atoms there start one rung up, at recall.
    func skipsEasyRung(_ world: Atom.World) -> Bool {
        let worlds = Dictionary(uniqueKeysWithValues: atoms.map { ($0.id, $0.world) })
        let easy = log.suffix(3000).filter { $0.probe == .recognize && !$0.inGame && worlds[$0.atom] == world }
        guard easy.count >= 25 else { return false }
        return Double(easy.filter { $0.recall != .again }.count) / Double(easy.count) >= 0.92
    }

    /// Everything kept about the learner, as one file he can send for a deeper look.
    func export() -> URL? {
        struct Pack: Encodable {
            var exported: Date
            var build: String
            var states: [String: AtomState]
            var log: [ReviewEvent]
            var personal: Personal
            var read: [String]
            var notes: [String: String]
            var ownMistakes: [Atom]
            var journal: [Journal.Entry]
            var done: [String: [String]]
        }
        var done: [String: [String]] = [:]
        for key in ["reads.done", "missions.done", "speeches.done", "talks.done", "pictures.done", "ux.done", "book.log"] {
            done[key] = UserDefaults.standard.stringArray(forKey: key) ?? []
        }
        let pack = Pack(exported: .now, build: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "",
                        states: states, log: log, personal: personal, read: Array(read), notes: notes,
                        ownMistakes: own, journal: Journal.shared.entries, done: done)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(pack) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("safra-usage.json")
        return (try? data.write(to: url, options: .atomic)) != nil ? url : nil
    }
}

/// "What the app has learned about you": the diary and the answer log, read
/// back in plain words, with what the app changed because of each finding.
struct InsightsCard: View {
    @EnvironmentObject private var mind: Mind
    @ObservedObject private var journal = Journal.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("מה למדתי עליך").font(Gallery.serif(20))
            let lines = findings
            if lines.isEmpty {
                Text("אחרי כמה ימי שימוש יופיע כאן מה שהאפליקציה למדה עליך: באילו שעות אתה לומד, כמה זמן, מה קל לך ומה קשה, מה אתה אוהב ומה אתה נוטש, ומה היא שינתה בעקבות זה. הכול נשמר על האייפון בלבד.")
                    .font(.callout).foregroundStyle(Gallery.quiet)
            }
            ForEach(lines, id: \.what) { line in
                VStack(alignment: .leading, spacing: 3) {
                    Text(line.what).font(.subheadline.weight(.semibold))
                    if let so = line.so {
                        Label(so, systemImage: "arrow.turn.down.left").font(.footnote).foregroundStyle(Gallery.accent)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("\(mind.log.count) תשובות ו־\(journal.entries.count) רשומות שימוש נאספו עד עכשיו.")
                .font(.caption).foregroundStyle(Gallery.quiet)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }

    private var findings: [(what: String, so: String?)] {
        var out: [(what: String, so: String?)] = []
        if let hours = mind.favouriteHours { out.append((what: "השעות שלך: \(hours)", so: nil)) }
        if let minutes = journal.usualMinutes {
            out.append((what: "סשן רגיל שלך נמשך כ־\(minutes) דקות", so: "במסך הבית מוצע סשן באורך הזה"))
        }
        if let quit = journal.quitRate, quit > 0.4 {
            out.append((what: "\(Int(quit * 100))% מהסשנים נעצרים באמצע", so: "הסשן המוצע קוצר, ומה שנשאר מחכה למחר"))
        }
        for item in mind.accuracyByWorld {
            let name = Gallery.name(of: item.world)
            if mind.skipsEasyRung(item.world) {
                out.append((what: "\(name): כמעט אינך טועה בשאלות הבחירה", so: "פריטים חדשים ב\(name) מתחילים ישר משליפה, בלי שלב הבחירה"))
            } else if item.share < 0.7 {
                out.append((what: "\(name): \(Int(item.share * 100))% הצלחה בחודש האחרון, הנמוך אצלך", so: "פריטים חדשים ב\(name) נכנסים לאט יותר, והחזרות קודמות"))
            } else {
                out.append((what: "\(name): \(Int(item.share * 100))% הצלחה (\(item.count) תשובות)", so: nil))
            }
        }
        if let weak = mind.accuracyByProbe.min(by: { $0.share < $1.share }), mind.accuracyByProbe.count > 1 {
            let names: [Probe: String] = [.recognize: "בחירה", .cloze: "השלמה", .recall: "שליפה חופשית", .place: "מיקום בזמן", .explain: "הסבר"]
            out.append((what: "סוג השאלה הקשה לך ביותר: \(names[weak.probe] ?? "") (\(Int(weak.share * 100))%)", so: nil))
        }
        let kinds = journal.minutesByKind.filter { $0.kind != "sitting" && $0.kind != "tab" }
        if let top = kinds.first, top.minutes >= 3 {
            out.append((what: "מחוץ לסשן, הכי הרבה זמן הלך על \(Journal.name(of: top.kind)) (\(top.minutes) דק׳ בשלושה שבועות)", so: "זה מוצע ראשון בתוכנית היום"))
        }
        let left = journal.abandoned
        if !left.isEmpty {
            out.append((what: "נפתח ונסגר מהר: " + left.map { Journal.name(of: $0) }.joined(separator: ", "), so: "זה לא מוצע בתוכנית היום, ונשאר בספרייה"))
        }
        return out
    }
}
