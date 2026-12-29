import SwiftUI

/// A third way of learning, for an oral exam: read a card, cover it, say it
/// aloud, play a few cases, answer the commander. What has to stay on paper is
/// only pointed at by its page. The next thing to do is always one button.
extension Dossier {
    struct Tour: Codable {
        var title: String
        var lead: String
        /// What may and may not be done with the paper.
        var rule: String
        /// In the order they are learnt, so that look-alike lists stay apart.
        var units: [Unit]
        var asks: [Ask]
        /// The questions of the full simulation, by id, in order.
        var exam: [String]
        /// Follow-ups an examiner adds, good after any answer.
        var probes: [String]
        var clock: [Slot]
        var scenes: [Scene]
        /// Pairs of a term and its plain meaning.
        var terms: [[String]]
        /// Things to settle with the commander before learning them by heart.
        var open: [String]
    }

    struct Unit: Codable, Identifiable {
        var id: String
        var icon: String
        var title: String
        /// Where in the paper, or nil when everything is in the app.
        var page: String?
        /// What to do, one instruction to a screen: text and minutes.
        var acts: [[String]]
        /// Places in `terms` worth a look before this unit.
        var terms: [Int]?
        /// To read, cover and say: title, memory hook, and the points by line.
        var cards: [[String]]?
        /// Short cases on this unit alone. `time` is a small heading here.
        var scenes: [Scene]?
        /// The full chapter: its name, its opening line and its text.
        var name: String?
        var lead: String?
        var pages: [Block]?

        /// The unit that is learnt by playing the whole day.
        var isDay: Bool { (cards ?? []).isEmpty && acts.isEmpty }
        /// Can be learnt with the phone alone.
        var isHere: Bool { page == nil || !(cards ?? []).isEmpty }
    }

    struct Ask: Codable, Identifiable {
        var id: String
        var unit: String
        var q: String
        /// Where to check. For paper material this is all there is.
        var page: String?
        /// Only for material that may be in the app.
        var a: String?
    }

    struct Slot: Codable {
        var what: String
        var minutes: Int
        var ask: String
        /// The right one first.
        var options: [String]
        var note: String
    }

    struct Scene: Codable {
        var time: String
        var text: String
        /// The right one first.
        var options: [String]
        var rule: String
    }

    /// A harmless stand-in for the build machine's photographs.
    static let sampleTour: Tour = {
        let names = ["השמש", "הקרובים", "הרחוקים", "ארץ", "הירח", "מאדים", "צדק", "שבתאי", "שביטים", "כוכבים", "גלקסיות"]
        let units = names.enumerated().map { index, name in
            let acts = [["קרא את העמוד פעם אחת, ואמור במילים שלך על מה הוא.", "3"], ["הפוך את הדף וצייר את המבנה מהזיכרון.", "4"]]
            var unit = Unit(id: "u\(index + 1)", icon: "globe", title: name, page: index == 2 || index == 3 ? nil : "ספר לדוגמה, עמ׳ \(index + 1)",
                            acts: index == 2 || index == 3 ? [] : acts, terms: index == 0 ? [0, 1] : nil)
            if index == 3 {
                unit.cards = [["כדור הארץ", "הבית שלנו, השלישי בתור.", "השלישי מהשמש\nרוב פני השטח הם מים\nיש לו ירח אחד\nמקיף את השמש בשנה אחת, ומסתובב סביב עצמו ביממה אחת"]]
                unit.scenes = [Scene(time: "מי זה?", text: "מהחלון רואים ימים כחולים וירח אחד. איפה אתה?", options: ["ליד ארץ", "ליד מאדים", "ליד צדק"], rule: "לארץ יש ירח אחד.")]
            }
            if index == 3 {
                unit.name = "הבית השלישי מהשמש"
                unit.lead = "למה דווקא כאן יש אוקיינוסים, ומה הירח עושה בשבילנו."
                unit.pages = [Block(kind: "h", text: "מרחק נכון"),
                              Block(kind: "p", text: "ארץ מקיפה את השמש במרחק שבו מים יכולים להישאר נוזליים. קרוב יותר הם היו מתאדים, ורחוק יותר היו קופאים. המרחק לבדו לא מספיק: האטמוספרה שומרת על החום, ובלעדיה הלילות היו קרים בהרבה."),
                              Block(kind: "pairs", rows: [["נוגה", "קרובה יותר, עם אטמוספרה סמיכה. חם מאוד."], ["מאדים", "רחוק יותר, עם אטמוספרה דלילה. קר ויבש."]]),
                              Block(kind: "think", text: "אם המרחק מהשמש הוא מה שקובע, למה נוגה חמה ממרקורי?", by: "כי לנוגה יש אטמוספרה סמיכה שלוכדת חום, ולמרקורי כמעט אין."),
                              Block(kind: "side", text: "כך נראית הערה שמסבירה את העניין מהצד של הלומד עצמו."),
                              Block(kind: "tip", text: "לא רק כמה קרוב, אלא גם מה עוטף."),
                              Block(kind: "origin", items: ["שורה ראשונה מהמקור לדוגמה.", "שורה שנייה מהמקור לדוגמה."])]
            }
            return unit
        }
        let asks = units.flatMap { unit in
            (1...3).map { n in
                Ask(id: "\(unit.id)-\(n)", unit: unit.id, q: "מה אתה יודע לספר על \(unit.title)?", page: unit.page, a: unit.page == nil ? "תשובה לדוגמה, במשפט אחד." : nil)
            }
        }
        return Tour(title: "מסע לדוגמה", lead: "שורה קצרה שמסבירה את הדרך.", rule: "הערה לדוגמה על הדף.", units: units, asks: asks,
                    exam: asks.filter { $0.id.hasSuffix("-1") }.map(\.id), probes: ["תן דוגמה.", "ומה עוד?"],
                    clock: [Slot(what: "הזריחה", minutes: 570, ask: "באיזה צד?", options: ["במזרח", "במערב"], note: "במזרח מתחילים."),
                            Slot(what: "השקיעה", minutes: 1020, ask: "באיזה צד?", options: ["במערב", "במזרח"], note: "במערב מסיימים.")],
                    scenes: [Scene(time: "09:30", text: "החללית שלך מתקרבת לכוכב החם ביותר. לאן הגעת?", options: ["לנוגה", "למרקורי", "למאדים", "לצדק"], rule: "נוגה הוא החם ביותר."),
                             Scene(time: "12:00", text: "אתה רואה טבעות גדולות מהחלון. איפה אתה?", options: ["ליד שבתאי", "ליד ארץ", "ליד הירח", "ליד השמש"], rule: "הטבעות הבולטות הן של שבתאי.")],
                    terms: [["כוכב לכת", "גוף גדול שמקיף שמש."], ["ירח", "גוף שמקיף כוכב לכת."]], open: ["שאלה לדוגמה שכדאי לברר?"])
    }()
}

// MARK: What the tour remembers, and what comes next

extension DossierStore {
    enum Standing: Int { case fresh, met, ready, lasting }

    /// Hours between learning a unit and a recall that proves something.
    private static let cold: TimeInterval = 3 * 3600

    func last(_ id: String) -> Recall? { recalls[id]?.last }

    /// A question whose last answer was not full.
    func fell(_ ask: Dossier.Ask) -> Bool { (last(ask.id)?.score ?? 2) < 2 }

    func standing(_ unit: Dossier.Unit, in tour: Dossier.Tour) -> Standing {
        guard let met = recalls["u:" + unit.id]?.first?.at else { return .fresh }
        let asks = tour.asks.filter { $0.unit == unit.id }
        let good = asks.filter { ask in
            (recalls[ask.id] ?? []).contains { $0.score == 2 && $0.at.timeIntervalSince(met) >= Self.cold }
        }
        guard good.count >= min(2, asks.count), !asks.contains(where: { fell($0) }) else { return .met }
        let days = Set(asks.flatMap { recalls[$0.id] ?? [] }.filter { $0.score == 2 }.map { Calendar.current.startOfDay(for: $0.at) })
        return days.count >= 2 ? .lasting : .ready
    }

    /// Questions for one round: what fell first, then what was asked longest
    /// ago, and never two in a row from one unit when it can be helped.
    func draw(_ count: Int, from pool: [Dossier.Ask]) -> [Dossier.Ask] {
        let ranked = pool.shuffled().sorted { one, two in
            if fell(one) != fell(two) { return fell(one) }
            return (last(one.id)?.at ?? .distantPast) < (last(two.id)?.at ?? .distantPast)
        }
        var left = Array(ranked.prefix(count))
        var out: [Dossier.Ask] = []
        while !left.isEmpty {
            let place = left.firstIndex { $0.unit != out.last?.unit } ?? 0
            out.append(left.remove(at: place))
        }
        return out
    }

    /// The one thing to do now.
    func next(in tour: Dossier.Tour, paper: Bool, exam: Date?, at now: Date = .now) -> TourRound {
        let calendar = Calendar.current
        let days = exam.map { calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: $0)).day ?? 0 }
        let met = tour.units.filter { recalls["u:" + $0.id] != nil }
        let known = tour.asks.filter { ask in met.contains { $0.id == ask.unit } && (paper || ask.a != nil) }
        let fallen = known.filter { fell($0) && now.timeIntervalSince(last($0.id)?.at ?? now) > 600 }

        if last("g:clock") == nil { return TourRound(.clock, title: "היום לפי השעון", why: "מתחילים במשחק. בלי דף ובלי הכנה.", minutes: 3) }
        if days == 0 {
            return TourRound(.commander(draw(8, from: known)), title: "בוקר המבחן", why: "רק מה שנפל ומה שלא נשאל מזמן. ואז סוגרים, לפחות שעה לפני.", minutes: 15)
        }
        if let days, days < 0 {
            return TourRound(.commander(draw(10, from: known)), title: "שומרים על הידע", why: "עשר שאלות. כדאי אחרי 3 ימים, שבוע, שבועיים וחודש.", minutes: 15)
        }
        if fallen.count >= 3 {
            return TourRound(.commander(draw(5, from: fallen)), title: "סוגרים חורים", why: "\(fallen.count) שאלות מחכות בדף הטעויות. עדיף היום מאשר מול המפקד.", minutes: 8)
        }
        let waiting = met.filter { unit in
            standing(unit, in: tour) == .met && now.timeIntervalSince(recalls["u:" + unit.id]?.first?.at ?? now) >= Self.cold
        }
        let cold = known.filter { ask in waiting.contains { $0.id == ask.unit } && (last(ask.id).map { now.timeIntervalSince($0.at) > 3600 } ?? true) }
        if cold.count >= 3 {
            return TourRound(.commander(draw(5, from: cold)), title: "המפקד שואל", why: "עברו כמה שעות. עכשיו השליפה באמת מקבעת.", minutes: 8)
        }
        // A unit that was practised before its full chapter existed.
        if let unit = met.first(where: { !($0.pages ?? []).isEmpty && !read.contains("t-" + $0.id) }) {
            return TourRound.reading(unit)
        }
        // Units still to meet, spread over the days that are left.
        let today = met.filter { unit in calendar.isDate(recalls["u:" + unit.id]?.first?.at ?? .distantPast, inSameDayAs: now) }.count
        let span = max(1, days ?? 3)
        let quota = max(1, Int((Double(tour.units.count - met.count + today) / Double(span)).rounded(.up)))
        if today < quota, let unit = tour.units.first(where: { recalls["u:" + $0.id] == nil && (paper || $0.isHere) }) {
            return TourRound.unit(unit)
        }
        let newest = met.compactMap { recalls["u:" + $0.id]?.first?.at }.max() ?? .distantPast
        let lastExam = last("g:exam")?.at ?? .distantPast
        if met.count == tour.units.count, now.timeIntervalSince(newest) >= Self.cold, now.timeIntervalSince(lastExam) > 12 * 3600 {
            return TourRound(.exam, title: "סימולציה מלאה", why: "כל השאלות ברצף, כמו במבחן.", minutes: 45)
        }
        if known.count >= 3 {
            return TourRound(.commander(draw(5, from: known)), title: "המפקד שואל", why: "חמש שאלות מעורבבות ממה שכבר למדת.", minutes: 8)
        }
        return TourRound(.shift, title: "יום במחלקה", why: "מצבים קצרים. מה אתה עושה?", minutes: 7)
    }
}

struct TourRound: Identifiable {
    enum Kind {
        case clock, shift, exam, terms([Int])
        case paper(Dossier.Unit), read(Dossier.Unit)
        case commander([Dossier.Ask])
    }

    let id = UUID()
    var kind: Kind
    var title: String
    var why: String
    var minutes: Int
    var page: String?

    init(_ kind: Kind, title: String, why: String, minutes: Int, page: String? = nil) {
        self.kind = kind
        self.title = title
        self.why = why
        self.minutes = minutes
        self.page = page
    }

    /// The chapter alone.
    static func reading(_ unit: Dossier.Unit) -> TourRound {
        TourRound(.read(unit), title: unit.name ?? unit.title, why: "הפרק המלא, עם ההסבר וההיגיון. בלי שאלות בסוף.", minutes: unit.readingMinutes)
    }

    @MainActor static func unit(_ unit: Dossier.Unit) -> TourRound {
        let cards = unit.cards ?? []
        if !(unit.pages ?? []).isEmpty {
            let unread = !DossierStore.shared.read.contains("t-" + unit.id)
            let minutes = (unread ? unit.readingMinutes : 0) + cards.count + ((unit.scenes ?? []).count + 1) / 2 + 3
            return TourRound(.paper(unit), title: unit.title, why: unread ? "קודם קוראים את הפרק המלא. אחר כך אומרים בקול, פותרים מצבים ועונים למפקד." : "את הפרק כבר קראת. עכשיו אומרים בקול, פותרים מצבים ועונים למפקד.", minutes: minutes)
        }
        if !cards.isEmpty {
            let minutes = cards.count + ((unit.scenes ?? []).count + 1) / 2 + (unit.terms == nil ? 3 : 5)
            return TourRound(.paper(unit), title: unit.title, why: "כרטיס, מכסים, אומרים בקול. ואז כמה מצבים ושלוש שאלות.", minutes: minutes)
        }
        guard let page = unit.page else {
            return TourRound(.shift, title: unit.title, why: "יום שלם במחלקה, מצב אחרי מצב. הכול בטלפון.", minutes: 7)
        }
        let minutes = unit.acts.compactMap { $0.last.flatMap(Int.init) }.reduce(0, +) + (unit.terms == nil ? 3 : 5)
        return TourRound(.paper(unit), title: unit.title, why: "פותחים את הדף, וכמה דקות אחר כך סוגרים אותו.", minutes: minutes, page: page)
    }
}

// MARK: Home

struct TourHome: View {
    var tour: Dossier.Tour
    @ObservedObject private var store = DossierStore.shared
    @AppStorage("dossier.paper.near") private var paper = false
    @AppStorage("dossier.exam") private var examStamp = 0.0
    @State private var round: TourRound?
    @State private var asking = false
    @State private var shelving = false
    @State private var staged = false

    private var exam: Date? { examStamp > 0 ? Date(timeIntervalSince1970: examStamp) : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            nextCard
            if tour.units.contains(where: { !$0.acts.isEmpty }) { paperSwitch }
            map
            Text("מה בא לך עכשיו?").font(Gallery.serif(24)).padding(.horizontal, 6).padding(.top, 4)
            shelf
            dateCard
            openCard
            Label { Text(tour.rule.clear) } icon: { Image(systemName: "lock.shield.fill").foregroundStyle(Gallery.red) }
                .font(.footnote).foregroundStyle(Gallery.quiet)
                .padding(.horizontal, 6)
        }
        .fullScreenCover(item: $round) { TourStage(tour: tour, round: $0) }
        .sheet(isPresented: $asking) { TourOpenList(items: tour.open) }
        .sheet(isPresented: $shelving) { TourShelf(tour: tour) }
        .onAppear(perform: stage)
    }

    /// Photograph hooks: `-screen dossier -stage 22..31`.
    private func stage() {
        guard Stagehand.screen == "dossier", !staged else { return }
        staged = true
        switch Stagehand.stage {
        case 23: round = TourRound(.clock, title: "שעון", why: "", minutes: 3)
        case 24: round = TourRound(.commander(tour.asks), title: "המפקד שואל", why: "", minutes: 3)
        case 25: round = TourRound.unit(tour.units[1])
        case 26: round = TourRound(.shift, title: "יום", why: "", minutes: 3)
        case 27: round = TourRound(.terms([0, 1]), title: "מילון", why: "", minutes: 3)
        case 28: asking = true
        case 29:
            var unit = tour.units[3]
            unit.pages = nil
            round = TourRound.unit(unit)
        case 30: round = TourRound.reading(tour.units[3])
        case 31: shelving = true
        case 32...38:
            var unit = tour.units[3]
            unit.pages = Dossier.sampleLive(Stagehand.stage - 32)
            round = TourRound.reading(unit)
        default: break
        }
    }

    private var nextCard: some View {
        let next = store.next(in: tour, paper: paper, exam: exam)
        return VStack(alignment: .leading, spacing: 12) {
            Text("הסבב הבא · \(next.minutes) דק׳").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.ochre)
            Text(next.title.clear).font(Gallery.serif(34)).foregroundStyle(Juice.paper)
            Text(next.why.clear).font(.body).foregroundStyle(Juice.paper.opacity(0.8)).lineSpacing(3)
            if let page = next.page {
                Label(page.clear, systemImage: "doc.text.fill").font(.subheadline.weight(.bold)).foregroundStyle(Gallery.ochre)
            }
            Button { round = next } label: {
                Text("יאללה, מתחילים").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .prominent(Gallery.red)
            .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Juice.ink, in: .rect(cornerRadius: 30))
    }

    private var paperSwitch: some View {
        Picker("הדף", selection: $paper) {
            Text("הדף לידי").tag(true)
            Text("בלי הדף").tag(false)
        }
        .pickerStyle(.segmented)
    }

    private var map: some View {
        let ready = tour.units.filter { store.standing($0, in: tour).rawValue >= DossierStore.Standing.ready.rawValue }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(ready)").font(Gallery.display(46))
                Text("מתוך \(tour.units.count) מוכנות למבחן").font(.subheadline).foregroundStyle(Gallery.quiet)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(tour.units) { unit in
                    Button { round = TourRound.unit(unit) } label: { tile(unit) }.buttonStyle(.plain)
                }
            }
            Text("אפור: עוד לא נגעת. כחול: נלמד. ירוק: עלה מהזיכרון גם אחרי כמה שעות. מסגרת זהב: גם ביום אחר, וזה כבר לטווח ארוך.")
                .font(.caption).foregroundStyle(Gallery.quiet)
        }
        .padding(16)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
    }

    private func tile(_ unit: Dossier.Unit) -> some View {
        let standing = store.standing(unit, in: tour)
        let fill: Color = [Gallery.quiet.opacity(0.14), Gallery.blue, Gallery.green, Gallery.green][standing.rawValue]
        return VStack(spacing: 7) {
            Image(systemName: unit.icon).font(.title3.weight(.bold))
            Text(unit.title.clear).font(.caption.weight(.bold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }
        .foregroundStyle(standing == .fresh ? Gallery.ink : .white)
        .padding(6)
        .frame(maxWidth: .infinity, minHeight: 84)
        .background(fill, in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(standing == .lasting ? Gallery.ochre : .clear, lineWidth: 3) }
    }

    private var shelf: some View {
        let pool = tour.asks.filter { ask in (paper || ask.a != nil) && store.recalls["u:" + ask.unit] != nil }
        let asks = pool.isEmpty ? tour.asks.filter { $0.a != nil } : pool
        return VStack(spacing: 10) {
            if tour.units.contains(where: { !($0.pages ?? []).isEmpty }) { chapters }
            choice("person.fill.questionmark", "המפקד שואל", "חמש שאלות בעל פה, עם שאלת המשך") {
                TourRound(.commander(store.draw(5, from: asks)), title: "המפקד שואל", why: "", minutes: 8)
            }
            let holes = pool.filter { store.fell($0) }
            if !holes.isEmpty {
                choice("bandage.fill", "דף הטעויות", "\(holes.count) שאלות שעוד לא ישבו") {
                    TourRound(.commander(store.draw(8, from: holes)), title: "דף הטעויות", why: "", minutes: 8)
                }
            }
            choice("sun.horizon.fill", "יום במחלקה", "מצבים מהשטח: מה אתה עושה?") {
                TourRound(.shift, title: "יום במחלקה", why: "", minutes: 7)
            }
            choice("clock.fill", "היום לפי השעון", "מסובבים את המחוג לשעה הנכונה") {
                TourRound(.clock, title: "היום לפי השעון", why: "", minutes: 3)
            }
            choice("text.book.closed.fill", "מילון בפשטות", "\(tour.terms.count) מונחים, קלף אחרי קלף") {
                TourRound(.terms(Array(tour.terms.indices)), title: "מילון בפשטות", why: "", minutes: 5)
            }
            choice("checklist", "סימולציה מלאה", "\(tour.exam.count) שאלות, ציון מתוך 100" + best) {
                TourRound(.exam, title: "סימולציה מלאה", why: "", minutes: 45)
            }
        }
    }

    private var chapters: some View {
        Button { shelving = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "books.vertical.fill").font(.title3.weight(.bold)).foregroundStyle(Gallery.red).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("הפרקים המלאים").font(.headline)
                    Text("לקרוא ולהבין, בלי שאלות").font(.caption).foregroundStyle(Gallery.quiet)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
            }
            .padding(14)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }

    private var best: String {
        guard let last = store.last("g:exam") else { return "" }
        return ". בפעם האחרונה: \(last.score)"
    }

    private func choice(_ icon: String, _ title: String, _ detail: String, make: @escaping () -> TourRound) -> some View {
        Button { round = make() } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title3.weight(.bold)).foregroundStyle(Gallery.red).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail.clear).font(.caption).foregroundStyle(Gallery.quiet)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
            }
            .padding(14)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }

    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if exam == nil {
                Button { examStamp = Date.now.addingTimeInterval(3 * 86_400).timeIntervalSince1970 } label: {
                    Label("מתי המבחן? קבע תאריך", systemImage: "calendar").font(.headline)
                }
                .buttonStyle(.plain)
                Text("עד אז הקצב הוא של שלושה ימים.").font(.caption).foregroundStyle(Gallery.quiet)
            } else {
                DatePicker("המבחן", selection: Binding(get: { exam ?? .now }, set: { examStamp = $0.timeIntervalSince1970 }), displayedComponents: .date)
                    .font(.headline)
                Text("היחידות מתחלקות מעצמן על הימים שנשארו.").font(.caption).foregroundStyle(Gallery.quiet)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private var openCard: some View {
        let left = tour.open.indices.filter { store.recalls["c:\($0)"] == nil }.count
        return Button { asking = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "questionmark.bubble.fill").font(.title3).foregroundStyle(Gallery.blue).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("לברר עם המפקד").font(.headline)
                    Text(left == 0 ? "הכול בורר." : "\(left) דברים. עדיף לברר ביום הראשון, לפני שמשננים.").font(.caption).foregroundStyle(Gallery.quiet)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }
}

/// The open questions, to tick off as they are settled.
private struct TourOpenList: View {
    var items: [String]
    @ObservedObject private var store = DossierStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("לברר עם המפקד").font(Gallery.serif(30)).padding(.top, 28)
                Text("בדפים יש חוסרים ואי־התאמות. מה שלא בורר, לא משננים.").font(.subheadline).foregroundStyle(Gallery.quiet)
                ForEach(items.indices, id: \.self) { index in
                    let done = store.recalls["c:\(index)"] != nil
                    Button { withAnimation(Gallery.snap) { store.settle("c:\(index)") } } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.title3)
                                .foregroundStyle(done ? Gallery.green : Gallery.quiet)
                            Text(items[index].clear).font(.body).multilineTextAlignment(.leading).opacity(done ? 0.5 : 1)
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .background(Gallery.raised, in: .rect(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
    }
}

// MARK: Photograph samples

extension Dossier {
    /// Harmless pieces about space and tea, two to a page, for the photographs.
    static func sampleLive(_ page: Int) -> [Block] {
        let all: [Block] = [
            Block(kind: "journey", title: "הדרך לירח", rows: [["flame.fill", "שיגור", "המנועים נדלקים, והטיל עוזב את הקרקע.", "המנוע לא נדלק."], ["circle.dotted", "מסלול", "מקיפים את ארץ פעם אחת.", "המסלול נמוך מדי."], ["moon.fill", "נחיתה", "נוגעים בקרקע ברכות.", "מהר מדי, והרגל נשברת."], ["house.fill", "חזרה", "שלושה ימים הביתה.", "אין מספיק דלק."]], source: "עבור בין התחנות, או שבור אחת."),
            Block(kind: "clash", title: "שניהם לוחצים באותה שנייה", source: "הפעל פעם בלי הבדיקה, ופעם איתה."),
            Block(kind: "sorter", title: "כוכב לכת או ירח?", items: ["כוכב לכת", "ירח"], rows: [["טיטאן", "1", "מקיף את שבתאי."], ["נוגה", "0", "מקיפה את השמש."]], by: "מה הוא מקיף? זו כל השאלה."),
            Block(kind: "lineup", title: "איך מכינים תה", items: ["מרתיחים מים", "שמים שקיק", "מוזגים", "מחכים", "שותים"], by: "ועכשיו לשתות."),
            Block(kind: "lanes", title: "שבוע במצפה", items: ["ראשון", "שני", "שלישי", "רביעי"], rows: [["צוות א׳", "תצפית", "0", "1.4", "מביטים בצדק."], ["צוות א׳", "סיכום", "2.2", "0.8", "כותבים מה ראינו."], ["צוות ב׳", "ניקוי עדשה", "0.6", "0.5", "בזמן שהאחרים מביטים."], ["צוות ב׳", "תצפית", "1.6", "2", "מביטים בשבתאי."]]),
            Block(kind: "keys", title: "שלושה מפתחות לשיגור", rows: [["wind", "חזאי", "אין רוח", "רוח חזקה, והטיל סוטה."], ["fuelpump.fill", "תדלוק", "המכל מלא", "הדלק נגמר באמצע."], ["person.fill", "טייס", "מוכן", "אין מי שינהג."]], by: "כולם אישרו, והוא באוויר."),
            Block(kind: "flips", title: "מי אני?", rows: [["sun.max.fill", "כולם מקיפים אותי", "השמש", "כוכב."], ["moon.fill", "אני מקיף את ארץ", "הירח", "אחד ויחיד."], ["globe", "יש בי אוקיינוסים", "ארץ", "הבית."], ["sparkles", "יש לי זנב", "שביט", "קרח ואבק."]], source: "נחש, ואז הפוך."),
            Block(kind: "chat", title: "שיחה עם אסטרונאוטית", rows: [["them", "איבדתי את המברג. הוא מרחף איפשהו."], ["pick", "תחפשי טוב.", "אני מחפשת כבר שעה.", "0"], ["pick", "מתי ראית אותו בפעם האחרונה?", "ליד החלון! מצאתי.", "1"]], by: "שאלה טובה עדיפה על עצה."),
            Block(kind: "load", title: "מה נכנס לתרמיל?", items: ["10", "מטרייה, כי יורד גשם", "3"], rows: [["אוכל", "4", "9"], ["מצלמה", "3", "5"], ["ספר עבה", "5", "2"]], by: "ויתרת על משהו, וזו הבחירה."),
            Block(kind: "dial", title: "כמה חם שם?", rows: [["נפטון", "0.1", "קפוא", "רחוק מאוד מהשמש.", "snowflake"], ["ארץ", "0.4", "נעים", "בדיוק באמצע.", "leaf.fill"], ["נוגה", "1", "לוהט", "אטמוספרה סמיכה.", "flame.fill"]]),
            Block(kind: "linked", title: "מה קורה כשמשנים שם של חדר?", source: "החלף בין שתי השיטות, ושנה את השם."),
            Block(kind: "faces", title: "מסך אחד, שישה מצבים", source: "עבור על כולם."),
            Block(kind: "ring", title: "יום במצפה", rows: [["480", "540", "קפה", "מתחילים לאט.", "cup.and.saucer.fill"], ["1200", "1380", "תצפית", "כשחשוך רואים רחוק.", "moon.stars.fill"]]),
        ]
        return [Block(kind: "h", text: "כותרת לדוגמה", by: "sparkles")] + all.dropFirst(page * 2).prefix(2)
    }
}
