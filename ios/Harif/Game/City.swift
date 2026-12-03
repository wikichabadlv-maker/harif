import SwiftUI
import Combine

/// "עיר הדורות": a city builder, plainly a game. Houses bring people, shops
/// and workshops bring coins, wells and gardens keep everyone cheerful, and
/// a great landmark opens the next age. The city keeps earning while the
/// app is closed, and a town crier comments on everything.
enum CityRole: String, Codable { case home, trade, joy, craft, green, wonder }

struct CityKind: Identifiable, Hashable {
    let id: String
    let name: String
    let era: Int
    let role: CityRole
    let cost: Double
    let people: Int
    let coins: Double
    let joy: Int
    let workers: Int

    var art: String { "city-" + id }

    private static func make(_ id: String, _ name: String, _ era: Int, _ role: CityRole, scale: Double = 1) -> CityKind {
        let money = [1.0, 6, 36, 220][era]
        let crowd = [1, 2, 4, 8][era]
        switch role {
        case .home:
            return CityKind(id: id, name: name, era: era, role: role, cost: 40 * money * scale * scale,
                            people: Int(4 * scale) * crowd, coins: 0.3 * money * scale, joy: 0, workers: 0)
        case .trade:
            return CityKind(id: id, name: name, era: era, role: role, cost: 90 * money * scale * scale,
                            people: 0, coins: 1.2 * money * scale, joy: scale > 1 ? crowd : 0, workers: 4 * crowd)
        case .joy:
            return CityKind(id: id, name: name, era: era, role: role, cost: 70 * money,
                            people: 0, coins: 0, joy: 4 * crowd, workers: 0)
        case .craft:
            return CityKind(id: id, name: name, era: era, role: role, cost: 160 * money,
                            people: 0, coins: 3 * money, joy: -2 * crowd, workers: 6 * crowd)
        case .green:
            return CityKind(id: id, name: name, era: era, role: role, cost: 35 * money,
                            people: 0, coins: 0, joy: 2 * crowd, workers: 0)
        case .wonder:
            return CityKind(id: id, name: name, era: era, role: role, cost: 900 * money,
                            people: 0, coins: 6 * money, joy: 8 * crowd, workers: 0)
        }
    }

    static let all: [CityKind] = [
        make("a-house", "בית לבנים", 0, .home),
        make("a-villa", "בית חצר", 0, .home, scale: 1.8),
        make("a-market", "דוכן שוק", 0, .trade),
        make("a-temple", "בית האוצר", 0, .trade, scale: 1.8),
        make("a-well", "באר", 0, .joy),
        make("a-kiln", "בית היוצר", 0, .craft),
        make("a-palms", "גן דקלים", 0, .green),
        make("a-gate", "שער העיר", 0, .wonder),

        make("m-house", "בית קורות", 1, .home),
        make("m-market", "אולם השוק", 1, .trade),
        make("m-fountain", "מזרקה", 1, .joy),
        make("m-forge", "נפחייה", 1, .craft),
        make("m-garden", "גן תבלינים", 1, .green),
        make("m-castle", "המצודה", 1, .wonder),

        make("i-house", "בית לבנים אדומות", 2, .home),
        make("i-shop", "חנות ברחוב", 2, .trade),
        make("i-bandstand", "בימת התזמורת", 2, .joy),
        make("i-factory", "בית חרושת", 2, .craft),
        make("i-park", "גן העיר", 2, .green),
        make("i-station", "תחנת הרכבת", 2, .wonder),

        make("n-flats", "בניין דירות", 3, .home),
        make("n-super", "מרכול", 3, .trade),
        make("n-playground", "גן שעשועים", 3, .joy),
        make("n-office", "מגדל משרדים", 3, .craft),
        make("n-plaza", "כיכר", 3, .green),
        make("n-tower", "מגדל התצפית", 3, .wonder),
    ]

    static let byId = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    static let eras = ["עיר קדומה", "עיר של ימי הביניים", "עיר התעשייה", "עיר של ימינו"]
    /// People needed, with the landmark, to open the age after this one.
    static let gates = [30, 110, 380]
}

struct CityState: Codable {
    struct Lot: Codable, Equatable {
        var kind: String
        var level: Int
    }

    var coins: Double = 130
    var era = 0
    var lots: [String: Lot] = [:]
    var quest = 0
    var seen = Date.now
    var visits = 0
    /// How the town took the mayor's latest rulings. Fades over minutes.
    var spirit: Double?
    /// Events already lived through, and kinds of building ever raised.
    var events: [String]?
    var known: [String]?
}

/// What the town crier says. He is fond of the mayor, in his way.
enum Crier {
    static let welcome = [
        "שמעו שמעו! יש לנו ראש עיר חדש. אין לנו עיר, אבל זה פרט טכני.",
        "ברוך הבא, כבוד ראש העיר. השטח ריק, הקופה כמעט ריקה, והציפיות בשמיים.",
    ]
    static let back = [
        "חזרת! בזמן שנעדרת העיר הרוויחה %@. מישהו כאן עובד, ואני לא אגיד מי.",
        "הנה הוא. הקופה גדלה ב־%@ בלעדיך. תחשוב על זה רגע.",
        "ראש העיר שב! נאספו %@ מטבעות. התושבים שאלו עליך. בעיקר הגובה.",
    ]
    static let poor = [
        "הקופה ריקה, כבודו. ניסיתי לנער אותה, יצא רק עש.",
        "אין מספיק מטבעות. אפשר לחכות, ואפשר ללחוץ על שקיקי הזהב שמרחפים שם.",
        "יפה מאוד, אבל במה נשלם? בחיוכים?",
    ]
    static let home = [
        "בית חדש! כבר עומדים בתור שלושה דודים ושכן שמתלונן.",
        "משפחה חדשה בעיר. שאלו מיד איפה חונים. אין לנו עגלות, אבל שאלו.",
        "עוד בית. עוד מעט נצטרך ועד בית.",
    ]
    static let trade = [
        "נפתח מסחר! המחירים, כרגיל, 'רק בשבילך'.",
        "עסק חדש בעיר. הבעלים כבר מתלונן על המיסים, סימן שהכול תקין.",
    ]
    static let joy = [
        "התושבים מרוצים. זה לא יחזיק הרבה, תהנה מזה.",
        "סוף־סוף משהו נחמד. מישהו כבר חרט עליו את שמו.",
    ]
    static let craft = [
        "עשן, רעש וכסף. השכנים כועסים, הגזבר מאושר.",
        "בעלי מלאכה הגיעו. הם מבטיחים שזה יהיה מוכן 'אחרי החגים'.",
    ]
    static let green = [
        "קצת ירוק בעיניים. העיזים של השכן כבר גילו את המקום.",
        "גן! עכשיו יש איפה לשבת ולהתלונן על העירייה.",
    ]
    static let wonder = [
        "שמעו שמעו! פלא נבנה בעירנו! ידברו עליו אלף שנה, ובעיקר על כמה שזה עלה.",
        "איזה יופי. שווה כל מטבע. כמעט.",
    ]
    static let upgrade = [
        "שודרג! עכשיו זה אותו דבר, רק יותר.",
        "שיפוץ הושלם בזמן ובתקציב. סתם, אבל הושלם.",
    ]
    static let sad = [
        "התושבים רוטנים, כבודו. אולי באר, גן, משהו נחמד?",
        "מצב הרוח בעיר ירוד. ראיתי אפילו חתול עם פרצוף חמוץ.",
    ]
    static let idle = [
        "אני רק מזכיר שאני עומד כאן עם פעמון ואין לי מה להכריז.",
        "שקט בעיר. חשוד.",
        "כבוד ראש העיר, המגרשים הריקים לא יבנו את עצמם. בדקתי.",
        "ידעת? ברומא העתיקה היו בנייני דירות של חמש ושש קומות. העניים גרו למעלה, כי לא הייתה מעלית.",
        "ידעת? בלונדון של ימי הביניים אסרו גגות קש אחרי שהעיר נשרפה שוב ושוב.",
        "ידעת? הרכבת הראשונה נסעה לאט יותר מסוס דוהר, ואנשים חששו שהמהירות תזיק לגוף.",
    ]
    static let age = [
        "עידן חדש! כולם להחליף בגדים, לא יפה להגיע לתקופה חדשה בסנדלים.",
        "ההיסטוריה מתקדמת! מי שלא עומד בקצב יישאר בספרים.",
    ]
    static let inspired = "ראש העיר למד היום! ההשראה מדבקת, וההכנסות כפולות לשעתיים."
    static let done = "העיר שלמה, כבודו. ארבעה עידנים ברחוב אחד. עכשיו רק נשאר לשדרג, ולהתפאר."

    static func pick(_ lines: [String]) -> String { lines.randomElement() ?? "" }
}

@MainActor
final class City: ObservableObject {
    @Published var state = CityState()
    @Published var line: String?
    @Published var bags: [String: Double] = [:]
    @Published var party = 0
    /// A treasure chest that turns up on an empty plot now and then.
    @Published var gift: Int?
    /// A messenger waiting with a dilemma, and what came of the ruling.
    @Published var pending: CityLore.Event?
    @Published var verdict: Verdict?
    /// The age whose opening card is showing.
    @Published var intro: Int?
    @Published var bursts: [Burst] = []
    private var nextEvent = 35

    struct Verdict {
        var choice: Int
        var coins: Double
    }

    struct Burst: Identifiable {
        enum Sort { case dust, sparkle, pop(String) }
        let id = UUID()
        var plot: Int
        var sort: Sort
    }

    private var lastSpoke = Date.now
    private var staged = false

    static let key = "city.state"
    static let inspiredKey = "city.inspired"
    static let columns = 3

    /// Called when a study sitting ends: the city doubles its income for two hours.
    static func inspire() { UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: inspiredKey) }

    /// Coins picked up in the running game land in the treasury, worth more in later ages.
    static func deposit(coins: Int) {
        guard coins > 0 else { return }
        var state = UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(CityState.self, from: $0) } ?? CityState()
        state.coins += Double(coins) * [1.0, 6, 36, 220][min(3, state.era)]
        if let data = try? JSONEncoder().encode(state) { UserDefaults.standard.set(data, forKey: key) }
    }

    var inspired: Bool {
        Date.now.timeIntervalSince1970 - UserDefaults.standard.double(forKey: Self.inspiredKey) < 7200
    }

    init() {
        if Stagehand.screen == "city" { stage(); return }
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(CityState.self, from: data) {
            state = saved
            let away = min(Date.now.timeIntervalSince(saved.seen), 4 * 3600)
            let gain = rate * away * 0.5
            state.spirit = (state.spirit ?? 0) * pow(0.997, Date.now.timeIntervalSince(saved.seen))
            state.known = Array(Set(state.known ?? []).union(saved.lots.values.map(\.kind))).sorted()
            if gain >= 1 {
                state.coins += gain
                line = String(format: Crier.pick(Crier.back), Self.short(gain))
            }
        } else {
            line = Crier.pick(Crier.welcome)
            intro = 0
        }
        state.visits += 1
        if inspired, state.visits > 1, line == nil { line = Crier.inspired }
    }

    // MARK: The numbers

    var plots: Int { 12 + 6 * state.era }

    func kind(at plot: Int) -> CityKind? { state.lots[String(plot)].flatMap { CityKind.byId[$0.kind] } }
    func level(at plot: Int) -> Int { state.lots[String(plot)]?.level ?? 0 }

    private var built: [(CityKind, Int)] {
        state.lots.values.compactMap { lot in CityKind.byId[lot.kind].map { ($0, lot.level) } }
    }

    var people: Int { built.reduce(0) { $0 + $1.0.people * $1.1 } }
    var jobs: Int { built.reduce(0) { $0 + $1.0.workers * $1.1 } }
    var joy: Int { built.reduce(0) { $0 + $1.0.joy * $1.1 } }
    var staffing: Double { jobs == 0 ? 1 : min(1, Double(people) / Double(jobs)) }

    /// Between 0.2 and 1: how the town feels about its mayor.
    var mood: Double {
        let need = Double(people) / 8
        return min(1, max(0.2, 0.55 + (Double(joy) - need) * 0.05 + (state.spirit ?? 0)))
    }

    /// Coins a second.
    var rate: Double {
        var sum = 0.0
        for (kind, level) in built {
            let coins = kind.coins * Double(level)
            sum += kind.workers > 0 ? coins * staffing : coins
        }
        return sum * (0.6 + 0.8 * mood) * (inspired ? 2 : 1)
    }

    func count(_ role: CityRole, era: Int? = nil) -> Int {
        built.filter { $0.0.role == role && (era == nil || $0.0.era == era) }.count
    }

    func count(of kind: CityKind) -> Int { built.filter { $0.0.id == kind.id }.count }

    /// Every further copy of a building costs a little more.
    func price(of kind: CityKind) -> Double { (kind.cost * pow(1.18, Double(count(of: kind)))).rounded() }
    func upgradePrice(at plot: Int) -> Double? {
        guard let kind = kind(at: plot), level(at: plot) < 3 else { return nil }
        return (kind.cost * pow(2.4, Double(level(at: plot)))).rounded()
    }

    var hasWonder: Bool { count(.wonder, era: state.era) > 0 }
    var canAdvance: Bool { state.era < 3 && hasWonder && people >= CityKind.gates[state.era] }
    var finished: Bool { state.era == 3 && hasWonder }

    static func short(_ value: Double) -> String {
        switch value {
        case 1_000_000...: String(format: "%.1fM", value / 1_000_000)
        case 10_000...: String(format: "%.0fK", value / 1000)
        case 1000...: String(format: "%.1fK", value / 1000)
        default: String(Int(value))
        }
    }

    // MARK: Quests

    struct Quest {
        var text: String
        var reward: Double
        var done: Bool
    }

    var quest: Quest? {
        let era = state.era
        let money = [1.0, 6, 36, 220][era]
        func name(_ role: CityRole) -> String {
            CityKind.all.first { $0.era == era && $0.role == role }?.name ?? ""
        }
        let first = [8, 40, 150, 500][era], second = [20, 80, 280, 900][era]
        let list: [Quest] = [
            Quest(text: "בנה \(name(.home))", reward: 30 * money, done: count(.home, era: era) >= 1),
            Quest(text: "שמח את התושבים: \(name(.joy))", reward: 40 * money, done: count(.joy, era: era) >= 1),
            Quest(text: "פתח מסחר: \(name(.trade))", reward: 50 * money, done: count(.trade, era: era) >= 1),
            Quest(text: "הגע ל־\(first) תושבים", reward: 60 * money, done: people >= first),
            Quest(text: "הבא בעלי מלאכה: \(name(.craft))", reward: 80 * money, done: count(.craft, era: era) >= 1),
            Quest(text: "קצת ירוק: \(name(.green))", reward: 40 * money, done: count(.green, era: era) >= 1),
            Quest(text: "שדרג בניין לשני כוכבים", reward: 90 * money, done: state.lots.values.contains { $0.level >= 2 }),
            Quest(text: "הגע ל־\(second) תושבים", reward: 120 * money, done: people >= second),
            Quest(text: "בנה את הפלא: \(name(.wonder))", reward: 300 * money, done: hasWonder),
        ]
        return state.quest < list.count ? list[state.quest] : nil
    }

    private func settle() {
        while let quest, quest.done {
            state.coins += quest.reward
            state.quest += 1
            party += 1
            Juice.success()
            Sound.play(.cheer)
            say("משימה הושלמה! \(Self.short(quest.reward)) מטבעות לקופה. " + (self.quest.map { "הבא בתור: \($0.text)." } ?? ""))
        }
        save()
    }

    // MARK: Actions

    func say(_ text: String) {
        withAnimation(Gallery.snap) { line = text }
        lastSpoke = .now
        if !staged { Sound.announce(text) }
    }

    func build(_ kind: CityKind, at plot: Int) -> Bool {
        let cost = price(of: kind)
        guard state.coins >= cost else {
            Juice.failure()
            say(Crier.pick(Crier.poor))
            return false
        }
        state.coins -= cost
        withAnimation(.spring(response: 0.42, dampingFraction: 0.58)) { state.lots[String(plot)] = .init(kind: kind.id, level: 1) }
        if !(state.known ?? []).contains(kind.id) { state.known = (state.known ?? []) + [kind.id] }
        burst(plot, .dust, after: 0.22)
        Juice.tap(.heavy)
        Sound.play(kind.role == .wonder ? .cheer : .build)
        switch kind.role {
        case .home: say(Crier.pick(Crier.home))
        case .trade: say(Crier.pick(Crier.trade))
        case .joy: say(Crier.pick(Crier.joy))
        case .craft: say(Crier.pick(Crier.craft))
        case .green: say(Crier.pick(Crier.green))
        case .wonder:
            party += 1
            say(Crier.pick(Crier.wonder))
        }
        settle()
        if finished { say(Crier.done) }
        return true
    }

    func upgrade(_ plot: Int) {
        guard let cost = upgradePrice(at: plot) else { return }
        guard state.coins >= cost else {
            Juice.failure()
            say(Crier.pick(Crier.poor))
            return
        }
        state.coins -= cost
        withAnimation(Gallery.land) { state.lots[String(plot)]?.level += 1 }
        burst(plot, .sparkle)
        Juice.tap(.heavy)
        Sound.play(.power)
        say(Crier.pick(Crier.upgrade))
        settle()
    }

    func clear(_ plot: Int) {
        guard let kind = kind(at: plot) else { return }
        state.coins += (kind.cost * 0.5).rounded()
        withAnimation(Gallery.snap) { state.lots[String(plot)] = nil }
        bags[String(plot)] = nil
        save()
    }

    func advance() {
        guard canAdvance else { return }
        withAnimation(Gallery.land) {
            state.era += 1
            state.quest = 0
        }
        party += 1
        Juice.success()
        Sound.play(.cheer)
        say(Crier.pick(Crier.age) + " נפתחו בניינים חדשים ושישה מגרשים.")
        intro = state.era
        nextEvent = ticks + 60
        save()
    }

    func burst(_ plot: Int, _ sort: Burst.Sort, after delay: Double = 0) {
        guard !staged else { return }
        Task {
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            let item = Burst(plot: plot, sort: sort)
            bursts.append(item)
            try? await Task.sleep(for: .seconds(1.3))
            bursts.removeAll { $0.id == item.id }
        }
    }

    // MARK: Events

    /// What a ruling is worth in coins: a few minutes of the town's income.
    func stake(_ choice: CityLore.Choice) -> Double {
        let worth = (choice.coins * max(rate * 180, 60 * [1.0, 6, 36, 220][state.era])).rounded()
        // A ruling never empties the treasury: at most six coins in ten.
        return worth < 0 ? max(worth, -(state.coins * 0.6).rounded()) : worth
    }

    func decide(_ index: Int) {
        guard let event = pending, verdict == nil, event.choices.indices.contains(index) else { return }
        let choice = event.choices[index]
        let coins = stake(choice)
        state.coins = max(0, state.coins + coins)
        state.spirit = min(0.5, max(-0.5, (state.spirit ?? 0) + choice.spirit))
        state.events = (state.events ?? []) + [event.id]
        withAnimation(Gallery.land) { verdict = Verdict(choice: index, coins: coins) }
        if choice.spirit >= 0 { Juice.success() } else { Juice.failure() }
        Sound.play(choice.spirit >= 0 ? .cheer : .crash)
        if !staged { Sound.announce(choice.outcome) }
        nextEvent = ticks + 150
        save()
    }

    func dismissEvent() {
        withAnimation(Gallery.snap) {
            pending = nil
            verdict = nil
        }
        Sound.hush()
    }

    var knownCount: Int { Set(state.known ?? []).count }

    func collect(_ plot: Int) {
        guard let amount = bags[String(plot)] else { return }
        state.coins += amount
        burst(plot, .pop("+" + Self.short(amount)))
        withAnimation(Gallery.snap) { bags[String(plot)] = nil }
        Juice.tap(.medium)
        Sound.play(.bag)
        settle()
    }

    func openGift() {
        guard gift != nil else { return }
        let prize = (rate * 150 + 60 * [1.0, 6, 36, 220][state.era]).rounded()
        state.coins += prize
        withAnimation(Gallery.snap) { gift = nil }
        party += 1
        Juice.success()
        Sound.play(.cheer)
        say("אוצר! \(Self.short(prize)) מטבעות. מישהו שכח אותו כאן, ואנחנו לא שואלים שאלות.")
        settle()
    }

    private var ticks = 0

    func tick() {
        state.coins += rate
        ticks += 1
        if let spirit = state.spirit { state.spirit = abs(spirit) < 0.004 ? nil : spirit * 0.997 }
        if pending == nil, intro == nil, state.lots.count >= 3, ticks >= nextEvent {
            let lived = Set(state.events ?? [])
            let open = CityLore.events.filter { $0.era <= state.era && !lived.contains($0.id) }
            if let pick = open.filter({ $0.era == state.era }).randomElement() ?? open.randomElement() {
                withAnimation(Gallery.land) { pending = pick }
                Sound.play(.power)
                Juice.tap(.heavy)
                say("שליח בשער, כבודו! \(pick.title). מחכים להחלטה שלך.")
            }
            nextEvent = ticks + 150
        }
        // Every few seconds one of the earning buildings holds out a bag of gold.
        if ticks % 5 == 0, bags.count < 3 {
            let earning = state.lots.filter { CityKind.byId[$0.value.kind].map { $0.coins > 0 } ?? false }
                .filter { bags[$0.key] == nil }
            if let pick = earning.randomElement(), let kind = CityKind.byId[pick.value.kind] {
                withAnimation(Gallery.land) { bags[pick.key] = (kind.coins * Double(pick.value.level) * 25).rounded() + 5 }
            }
        }
        if ticks % 45 == 20, gift == nil {
            let empty = (0..<plots).filter { state.lots[String($0)] == nil }
            if let spot = empty.randomElement() { withAnimation(Gallery.land) { gift = spot } }
        }
        if Date.now.timeIntervalSince(lastSpoke) > 11, line != nil { withAnimation(Gallery.snap) { line = nil } }
        if Date.now.timeIntervalSince(lastSpoke) > 80 {
            say(mood < 0.4 ? Crier.pick(Crier.sad) : Crier.pick(Crier.idle))
        }
        if ticks % 10 == 0 { save() }
    }

    func save() {
        guard !staged else { return }
        state.seen = .now
        if let data = try? JSONEncoder().encode(state) { UserDefaults.standard.set(data, forKey: Self.key) }
    }

    /// A grown city for the build machine's photographs. Never saved.
    private func stage() {
        staged = true
        let big = Stagehand.stage == 2
        state.era = big ? 3 : 1
        state.coins = big ? 184_300 : 2460
        state.quest = 4
        let early = ["a-house", "a-market", "a-well", "a-villa", "a-gate", "a-kiln", "a-palms", "a-house", "a-temple",
                     "m-house", "m-fountain", "m-market", "m-forge", "m-house", "m-garden"]
        let late = ["m-castle", "i-house", "i-shop", "i-station", "i-park", "i-factory", "i-bandstand",
                    "n-flats", "n-super", "n-tower", "n-playground", "n-office", "n-plaza"]
        for (index, id) in (big ? early + late : early).enumerated() {
            state.lots[String(index)] = .init(kind: id, level: 1 + (index * 7) % 3)
        }
        bags = ["2": 40, "8": 95]
        gift = (big ? 28 : 16)
        line = "שמעו שמעו! " + Crier.pick(Crier.trade)
        state.known = Array(Set(state.lots.values.map(\.kind))).sorted()
        state.events = ["caravan", "well"]
        switch Stagehand.stage {
        case 3, 4:
            pending = CityLore.events.first { $0.id == "plague" }
            if Stagehand.stage == 4, let pending { verdict = Verdict(choice: 0, coins: stake(pending.choices[0])) }
            line = nil
        case 7:
            intro = 1
            line = nil
        default: break
        }
    }
}

// MARK: - The game

struct CityGame: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var city = City()
    @State private var building: Plot?
    @State private var inspecting: Plot?
    @State private var voiced = !Sound.crierMuted
    @State private var opened = false
    @State private var book = false
    @State private var flash = false
    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    struct Plot: Identifiable { let id: Int }

    var body: some View {
        ZStack {
            backdrop
            ScrollView(.vertical) {
                board.padding(.top, 190).padding(.bottom, 150)
            }
            .scrollIndicators(.hidden)
            CityWeather().ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 10) {
                hud
                if let line = city.line { crier(line).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer()
                if let event = city.pending, !opened {
                    messenger(event).transition(.move(edge: .bottom).combined(with: .opacity))
                }
                HStack(alignment: .bottom, spacing: 8) {
                    footer
                    bookButton
                }
            }
            .padding(.horizontal, 14)
            if let event = city.pending, opened {
                CityEventCard(city: city, event: event) {
                    opened = false
                    city.dismissEvent()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
                .zIndex(5)
            }
            if let era = city.intro {
                CityEraCard(era: era) { withAnimation(Gallery.snap) { city.intro = nil } }
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .zIndex(6)
            }
            if city.party > 0 { Confetti().id(city.party).allowsHitTesting(false) }
            Color.white.opacity(flash ? 0.95 : 0).ignoresSafeArea().allowsHitTesting(false)
        }
        .onChange(of: city.state.era) {
            flash = true
            withAnimation(.easeOut(duration: 1.1)) { flash = false }
        }
        .sheet(isPresented: $book) {
            CityBook(city: city)
                .presentationDetents([.large])
                .presentationBackground(.ultraThinMaterial)
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .onReceive(clock) { _ in city.tick() }
        .onDisappear {
            city.save()
            Sound.hush()
        }
        .sheet(item: $building) { plot in
            CityShop(city: city, plot: plot.id) { building = nil }
                .presentationDetents([.height(360)])
                .presentationBackground(.ultraThinMaterial)
        }
        .sheet(item: $inspecting) { plot in
            CityDeed(city: city, plot: plot.id) { inspecting = nil }
                .presentationDetents([.height(520), .large])
                .presentationBackground(.ultraThinMaterial)
        }
        .onAppear {
            guard Stagehand.screen == "city" else { return }
            switch Stagehand.stage {
            case 1: building = Plot(id: city.plots - 1)
            case 3, 4: opened = true
            case 5: book = true
            case 6: inspecting = Plot(id: 4)
            default: break
            }
        }
    }

    private var backdrop: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xE9C877), Color(hex: 0x9DB16A), Color(hex: 0x4F7F5B)],
                           startPoint: .top, endPoint: .bottom)
            if Juice.has("city-board") {
                Color.clear.overlay { Image("city-board").resizable().scaledToFill() }.clipped()
            }
            LinearGradient(colors: [.black.opacity(0.45), .clear, .clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }

    // MARK: Board

    private var board: some View {
        let rows = Int(ceil(Double(city.plots) / Double(City.columns)))
        return GeometryReader { geo in
            let step = geo.size.width / (Double(City.columns) + 0.6)
            let size = step * 1.04
            let drop = size * 0.66
            ZStack(alignment: .topLeading) {
                ForEach(0..<city.plots, id: \.self) { plot in
                    let row = plot / City.columns, column = plot % City.columns
                    let x = step * (Double(column) + 0.55) + (row % 2 == 1 ? step * 0.5 : 0)
                    let y = drop * Double(row) + size / 2
                    lot(plot, size: size)
                        .position(x: x, y: y)
                        .zIndex(Double(row))
                }
            }
        }
        .frame(height: {
            let width = UIScreen.main.bounds.width
            let size = width / (Double(City.columns) + 0.6) * 1.04
            return size * 0.66 * Double(rows) + size
        }())
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder private func lot(_ plot: Int, size: Double) -> some View {
        if let kind = city.kind(at: plot) {
            Button { inspecting = Plot(id: plot) } label: {
                ZStack(alignment: .top) {
                    if Juice.has(kind.art) {
                        Image(kind.art).resizable().scaledToFit()
                            .scaleEffect(kind.role == .wonder ? 1.22 : 1, anchor: .bottom)
                    } else {
                        Ellipse().fill(Gallery.ochre).frame(width: size * 0.8, height: size * 0.4)
                            .overlay { Text(kind.name).font(.caption2.bold()).foregroundStyle(.black) }
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    if city.level(at: plot) > 1 {
                        HStack(spacing: 1) {
                            ForEach(0..<city.level(at: plot), id: \.self) { _ in Image(systemName: "star.fill") }
                        }
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(Gallery.ochre)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(.black.opacity(0.6), in: .capsule)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .offset(y: 4)
                    }
                }
                .frame(width: size, height: size)
            }
            .buttonStyle(.plain)
            .overlay(alignment: .top) {
                if kind.role == .craft { CitySmoke(dark: kind.era == 2).frame(width: size * 0.5, height: size * 0.6).offset(x: size * 0.1, y: -size * 0.3) }
            }
            .overlay {
                ForEach(city.bursts.filter { $0.plot == plot }) { CityBurst(sort: $0.sort, size: size) }
            }
            .overlay(alignment: .top) {
                if let bag = city.bags[String(plot)] {
                    Button { city.collect(plot) } label: { CityBag(amount: bag) }
                        .buttonStyle(.plain)
                        .offset(y: -14)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .transition(.asymmetric(insertion: .offset(y: -280).combined(with: .opacity),
                                    removal: .scale(scale: 0.2, anchor: .bottom).combined(with: .opacity)))
        } else if city.gift == plot, Juice.has("city-chest") {
            Button { city.openGift() } label: {
                Image("city-chest").resizable().scaledToFit()
                    .frame(width: size * 0.7, height: size * 0.7)
                    .frame(width: size, height: size, alignment: .bottom)
                    .overlay(alignment: .top) { CityBag(amount: 0).opacity(0) }
            }
            .buttonStyle(.plain)
            .transition(.scale(scale: 0.2, anchor: .bottom).combined(with: .opacity))
        } else {
            Button { building = Plot(id: plot) } label: {
                Ellipse()
                    .fill(.white.opacity(0.16))
                    .overlay { Ellipse().strokeBorder(.white.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])) }
                    .overlay { Image(systemName: "plus").font(.headline.bold()).foregroundStyle(.white.opacity(0.9)) }
                    .frame(width: size * 0.74, height: size * 0.34)
                    .frame(width: size, height: size, alignment: .bottom)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Chrome

    private var hud: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                VStack(alignment: .leading, spacing: 0) {
                    Text("עיר הדורות").font(Gallery.serif(22))
                    Text(CityKind.eras[city.state.era]).font(.caption.weight(.heavy)).opacity(0.8)
                }
                .shadow(color: .black.opacity(0.6), radius: 4, y: 1)
                Spacer()
                Button {
                    voiced.toggle()
                    Sound.crierMuted = !voiced
                } label: {
                    Image(systemName: voiced ? "speaker.wave.2.fill" : "speaker.slash.fill").padding(8)
                }
                .buttonStyle(.glass)
                HStack(spacing: 6) {
                    Image(systemName: "circle.hexagongrid.circle.fill").foregroundStyle(Gallery.ochre)
                    Text(City.short(city.state.coins)).font(Gallery.display(26)).monospacedDigit()
                        .contentTransition(.numericText(value: city.state.coins))
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.black.opacity(0.55), in: .capsule)
            }
            HStack(spacing: 8) {
                chip("person.2.fill", "\(city.people)", "תושבים")
                chip(city.mood > 0.7 ? "face.smiling.inverse" : (city.mood > 0.4 ? "face.dashed.fill" : "cloud.rain.fill"),
                     "\(Int(city.mood * 100))%", "שמחה", tint: city.mood > 0.7 ? Gallery.green : (city.mood > 0.4 ? Gallery.ochre : Gallery.red))
                chip("arrow.up.right.circle.fill", City.short(city.rate * 60), "לדקה", tint: Gallery.ochre)
                if city.inspired { chip("sparkles", "×2", "השראה", tint: Gallery.red) }
            }
        }
    }

    private func chip(_ icon: String, _ value: String, _ label: String, tint: Color = .white) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(value).font(.subheadline.weight(.heavy)).monospacedDigit()
            Text(label).font(.caption2).opacity(0.75)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 8).padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.5), in: .capsule)
    }

    private func crier(_ line: String) -> some View {
        Button { withAnimation(Gallery.snap) { city.line = nil } } label: {
            HStack(alignment: .bottom, spacing: 8) {
                if Juice.has("city-crier") {
                    Image("city-crier").resizable().scaledToFit().frame(width: 74, height: 86)
                } else {
                    Image(systemName: "bell.fill").font(.title).foregroundStyle(Gallery.ochre).frame(width: 50, height: 60)
                }
                Text(line)
                    .font(.callout.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(Juice.ink)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Juice.paper, in: .rect(cornerRadius: 18))
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
            }
        }
        .buttonStyle(.plain)
    }

    private func messenger(_ event: CityLore.Event) -> some View {
        Button { withAnimation(Gallery.land) { opened = true } } label: {
            HStack(spacing: 12) {
                CityPulse()
                VStack(alignment: .leading, spacing: 1) {
                    Text("שליח בשער").font(.caption2.weight(.heavy)).opacity(0.7)
                    Text(event.title).font(.headline)
                }
                Spacer()
                Text("להכריע").font(.subheadline.weight(.black))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Juice.ink.opacity(0.12), in: .capsule)
            }
            .foregroundStyle(Juice.ink)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Gallery.ochre, in: .rect(cornerRadius: 20))
            .shadow(color: .black.opacity(0.4), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
    }

    private var bookButton: some View {
        Button { book = true } label: {
            VStack(spacing: 2) {
                Image(systemName: "book.closed.fill").font(.headline).foregroundStyle(Gallery.ochre)
                Text("\(city.knownCount)/\(CityKind.all.count)").font(.caption2.weight(.heavy)).monospacedDigit()
            }
            .frame(width: 54, height: 50)
            .background(.black.opacity(0.6), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("ספר העיר")
    }

    @ViewBuilder private var footer: some View {
        if city.canAdvance {
            Button { city.advance() } label: {
                Label("לפתוח עידן חדש: \(CityKind.eras[city.state.era + 1])", systemImage: "sparkles")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .prominent(Gallery.ochre, text: Juice.ink)
        } else if let quest = city.quest {
            HStack(spacing: 10) {
                Image(systemName: "scroll.fill").foregroundStyle(Gallery.ochre)
                VStack(alignment: .leading, spacing: 1) {
                    Text("המשימה").font(.caption2.weight(.heavy)).opacity(0.7)
                    Text(quest.text).font(.subheadline.weight(.heavy))
                }
                Spacer()
                Label(City.short(quest.reward), systemImage: "circle.hexagongrid.circle.fill")
                    .font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.ochre)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(.black.opacity(0.6), in: .rect(cornerRadius: 20))
        } else if city.state.era < 3, city.hasWonder {
            Text("כדי לפתוח את העידן הבא דרושים \(CityKind.gates[city.state.era]) תושבים")
                .font(.subheadline.weight(.heavy))
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(.black.opacity(0.6), in: .rect(cornerRadius: 20))
        } else {
            Spacer(minLength: 0)
        }
    }
}

/// A bag of gold bobbing over a building, waiting for a tap.
struct CityBag: View {
    var amount: Double
    @State private var up = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "circle.hexagongrid.circle.fill")
            Text("+" + City.short(amount)).font(.caption.weight(.black)).monospacedDigit()
        }
        .foregroundStyle(Juice.ink)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(Gallery.ochre, in: .capsule)
        .overlay { Capsule().strokeBorder(.white.opacity(0.8), lineWidth: 1.5) }
        .shadow(color: .black.opacity(0.4), radius: 5, y: 3)
        .offset(y: up ? -5 : 3)
        .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { up = true } }
    }
}

/// What a building gives, as small badges.
struct CityEffects: View {
    var kind: CityKind
    var level = 1

    var body: some View {
        HStack(spacing: 6) {
            if kind.people > 0 { badge("person.2.fill", "+\(kind.people * level)", .white) }
            if kind.coins > 0 { badge("circle.hexagongrid.circle.fill", "+" + City.short(kind.coins * Double(level) * 60), Gallery.ochre) }
            if kind.joy != 0 { badge(kind.joy > 0 ? "face.smiling.inverse" : "cloud.rain.fill", (kind.joy > 0 ? "+" : "") + "\(kind.joy * level)", kind.joy > 0 ? Gallery.green : Gallery.red) }
            if kind.workers > 0 { badge("hammer.fill", "\(kind.workers * level)", .white.opacity(0.7)) }
        }
    }

    private func badge(_ icon: String, _ text: String, _ tint: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(text).monospacedDigit()
        }
        .font(.caption2.weight(.heavy))
    }
}

/// The builder's catalogue for one empty plot.
struct CityShop: View {
    @ObservedObject var city: City
    var plot: Int
    var close: () -> Void

    private var kinds: [CityKind] {
        CityKind.all.filter { $0.era <= city.state.era }
            .filter { $0.role != .wonder || city.count(of: $0) == 0 }
            .sorted { ($0.era == city.state.era ? 0 : 1, $0.cost) < ($1.era == city.state.era ? 0 : 1, $1.cost) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("מה בונים כאן?").font(Gallery.serif(24))
                Spacer()
                Label(City.short(city.state.coins), systemImage: "circle.hexagongrid.circle.fill")
                    .font(.headline).foregroundStyle(Gallery.ochre)
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(kinds) { kind in card(kind) }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            Text("אנשים גרים בבתים ועובדים במסחר ובמלאכה. בלי עובדים העסקים מרוויחים פחות, ובלי שמחה כולם מרוויחים פחות.")
                .font(.caption).opacity(0.7).padding(.horizontal, 20)
        }
        .padding(.top, 22)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }

    private func card(_ kind: CityKind) -> some View {
        let price = city.price(of: kind)
        let can = city.state.coins >= price
        return Button {
            if city.build(kind, at: plot) { close() }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    if Juice.has(kind.art) { Image(kind.art).resizable().scaledToFit() }
                    else { Image(systemName: "building.2.fill").font(.largeTitle).foregroundStyle(Gallery.ochre) }
                }
                .frame(width: 110, height: 110)
                .saturation(can ? 1 : 0.3)
                Text(kind.name).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
                CityEffects(kind: kind)
                Label(City.short(price), systemImage: "circle.hexagongrid.circle.fill")
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(can ? Juice.ink : .white.opacity(0.6))
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(can ? Gallery.ochre : .white.opacity(0.12), in: .capsule)
            }
            .padding(10)
            .frame(width: 138)
            .background(.white.opacity(kind.role == .wonder ? 0.2 : 0.1), in: .rect(cornerRadius: 22))
            .overlay {
                if kind.role == .wonder { RoundedRectangle(cornerRadius: 22).strokeBorder(Gallery.ochre, lineWidth: 1.5) }
            }
        }
        .buttonStyle(.plain)
    }
}

/// One standing building: what it gives, an upgrade, and the wrecking ball.
struct CityDeed: View {
    @ObservedObject var city: City
    var plot: Int
    var close: () -> Void

    var body: some View {
        ScrollView {
        VStack(spacing: 14) {
            if let kind = city.kind(at: plot) {
                let level = city.level(at: plot)
                HStack(spacing: 14) {
                    ZStack {
                        if Juice.has(kind.art) { Image(kind.art).resizable().scaledToFit() }
                    }
                    .frame(width: 120, height: 120)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(kind.name).font(Gallery.serif(26))
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { index in
                                Image(systemName: index < level ? "star.fill" : "star").foregroundStyle(Gallery.ochre)
                            }
                        }
                        .font(.footnote)
                        CityEffects(kind: kind, level: level)
                        Text(CityKind.eras[kind.era]).font(.caption).opacity(0.6)
                    }
                    Spacer()
                }
                if let lore = CityLore.building[kind.id] {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("כך זה היה", systemImage: "book.closed.fill")
                            .font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                        Text(lore).font(.callout).lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Juice.ink)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Juice.paper, in: .rect(cornerRadius: 18))
                }
                if let price = city.upgradePrice(at: plot) {
                    Button { city.upgrade(plot) } label: {
                        HStack {
                            Text("לשדרג").font(.headline)
                            Spacer()
                            Label(City.short(price), systemImage: "circle.hexagongrid.circle.fill").font(.headline)
                        }
                        .padding(.vertical, 6)
                    }
                    .prominent(Gallery.ochre, text: Juice.ink)
                    .opacity(city.state.coins >= price ? 1 : 0.5)
                } else {
                    Text("שלושה כוכבים. אין לאן לשדרג, רק להתגאות.").font(.subheadline).opacity(0.7)
                }
                Button {
                    city.clear(plot)
                    close()
                } label: {
                    Text("לפנות את המגרש (מחזיר חצי מהמחיר)").font(.footnote.weight(.semibold)).opacity(0.7)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }
}
