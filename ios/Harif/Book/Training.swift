import SwiftUI

/// What comes after the reading, and has to happen in his head and not on the
/// page: to recognise an idea in the wild, to build the proof, and to hold an
/// argument against someone who answers back.
struct Training {
    var scenes: [Scene]
    var bench: [Bench]
    var tables: [Table]

    struct Scene: Codable, Identifiable {
        var id: String
        var needs: [Int]
        var t: String
        var ideas: [String]
        /// 3 means that nothing is wrong here.
        var right: Int
        var key: String
        var why: String
        var near: String
        var flip: Flip
        struct Flip: Codable { var t: String; var right: Int; var why: String }
    }

    struct Bench: Codable, Identifiable {
        var id: String
        var needs: [Int]
        var study: String
        var claim: String
        var build: [Choice]
        var guess: Guess
        var found: String
        var bears: Int
        var bearsWhy: String
        var objections: [Objection]
        var today: String
        var stands: String
        struct Choice: Codable { var ask: String; var options: [String]; var right: Int; var why: String }
        struct Guess: Codable { var q: String; var unit: String; var max: Double; var rows: [Exhibit.Row] }
        struct Objection: Codable { var t: String; var strong: Bool; var why: String }
    }

    struct Table: Codable, Identifiable {
        var id: String
        var needs: [Int]
        var title: String
        var who: String
        var says: String
        var claims: [Card]
        var proofs: [Card]
        var gives: [Card]
        var twist: String
        var repairs: [Card]
        var swap: Swap
        var end: String
        struct Card: Codable { var t: String; var ok: Int; var reply: String }
        struct Swap: Codable { var q: String; var a: String }
    }

    @MainActor static let shared: Training = {
        func load<T: Decodable>(_ name: String, _ type: [T].Type) -> [T] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
            return Book.read(type, data) ?? []
        }
        return Training(scenes: load("train-scenes", [Scene].self), bench: load("train-bench", [Bench].self), tables: load("train-table", [Table].self))
    }()
}

/// One thing in a round. Its chapter is never named before he answered.
enum BookDrill: Hashable, Identifiable {
    case scene(String), bench(String), table(String), master(String), situation(Int)
    var id: String {
        switch self {
        case .scene(let id), .bench(let id), .table(let id), .master(let id): id
        case .situation(let number): "situation\(number)"
        }
    }
}

@MainActor
enum DailyMix {
    /// A chapter counts once he read it to its end, or tied it on the map.
    static var taught: Set<Int> { Set(Guide.numbers.filter { BookDesk.shared.finished($0) || BookProgress.shared.tied($0) }) }
    static func open(_ needs: [Int]) -> Bool { taught.isSuperset(of: needs) }

    /// Those whose day has come first, then those he never met, then none.
    private static func ready(_ list: [(id: String, needs: [Int])]) -> [String] {
        let cards = BookDesk.shared.state.cards
        let mine = list.filter { open($0.needs) }
        let due = mine.filter { (cards[$0.id]?.due ?? .distantFuture) <= .now }.sorted { (cards[$0.id]?.due ?? .now) < (cards[$1.id]?.due ?? .now) }
        return (due + mine.filter { cards[$0.id] == nil }).map(\.id)
    }

    static var scenes: [String] { ready(Training.shared.scenes.map { ($0.id, $0.needs) }) }
    static var bench: [String] { ready(Training.shared.bench.map { ($0.id, $0.needs) }) }
    static var tables: [String] { ready(Training.shared.tables.map { ($0.id, $0.needs) }) }

    /// Four things of different kinds, from different chapters, once a day.
    static func today() -> [BookDrill] {
        var situations = BookProgress.shared.due().filter { (BookProgress.shared.knots[$0]?.stage ?? 0) < 2 }.map(BookDrill.situation)
        var masters = spread(BookDesk.shared.due().filter { BookDesk.question($0) != nil }).map(BookDrill.master)
        var short = scenes.map(BookDrill.scene), long = bench.map(BookDrill.bench) + tables.map(BookDrill.table)
        // Bench and table take turns from day to day.
        if Calendar.current.ordinality(of: .day, in: .era, for: .now).map({ $0 % 2 == 1 }) == true { long = tables.map(BookDrill.table) + bench.map(BookDrill.bench) }
        var list: [BookDrill] = []
        func take(_ pool: inout [BookDrill]) { if !pool.isEmpty { list.append(pool.removeFirst()) } }
        take(&short); take(&masters); take(&situations); take(&long)
        while list.count < 4 && !(short.isEmpty && situations.isEmpty && masters.isEmpty) {
            take(&situations)
            if list.count < 4 { take(&short) }
            if list.count < 4 { take(&masters) }
        }
        return list
    }

    /// Never two questions of the same chapter one after the other.
    private static func spread(_ keys: [String]) -> [String] {
        var groups = Dictionary(grouping: keys) { $0.split(separator: ".").first.map(String.init) ?? "" }
        var order: [String] = [], seen: Set<String> = []
        for key in keys { let head = key.split(separator: ".").first.map(String.init) ?? ""; if seen.insert(head).inserted { order.append(head) } }
        var out: [String] = []
        while out.count < keys.count {
            for head in order { if var group = groups[head], !group.isEmpty { out.append(group.removeFirst()); groups[head] = group } }
        }
        return out
    }
}

// MARK: The round

struct DailyRound: View {
    var items: [BookDrill]
    var daily = true
    var close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var index = 0
    @State private var done = false

    var body: some View {
        VStack(spacing: 0) {
            RoundBar(index: index, count: items.count, close: close)
            if let item = items[safe: index] {
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            drill(item)
                            Color.clear.frame(height: 1).id("foot")
                        }
                        .padding(20)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: done) { if done { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } } }
                }
                .id(index)
                .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
                if done { CourseButton(title: index + 1 < items.count ? "הלאה" : "לסיום") { next() } }
            } else {
                BookRoundEnd(title: daily ? "זהו להיום" : "עד כאן", text: "מה שהחזיק יחזור רחוק יותר. מה שלא החזיק יחזור מחר, במצב אחר.", close: close)
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
        .environment(\.colorScheme, .dark)
    }

    private func next() {
        Juice.tap()
        if index + 1 == items.count && daily { BookDesk.shared.rounded() }
        withAnimation(still ? nil : Gallery.land) { index += 1; done = false }
    }

    private func finish() { withAnimation(still ? nil : Gallery.land) { done = true } }

    @ViewBuilder
    private func drill(_ item: BookDrill) -> some View {
        switch item {
        case .scene(let id): if let scene = Training.shared.scenes.first(where: { $0.id == id }) { SceneDrill(scene: scene, done: finish) }
        case .bench(let id): if let bench = Training.shared.bench.first(where: { $0.id == id }) { BenchDrill(bench: bench, done: finish) }
        case .table(let id): if let table = Training.shared.tables.first(where: { $0.id == id }) { TableDrill(table: table, done: finish) }
        case .master(let key):
            if let (number, question) = BookDesk.question(key) {
                AskCard(question: question, id: key, paper: Paper(dark: true), graded: true, done: finish)
                if done { Text("זה היה פרק \(number) · \(Book.shared.chapter(number)?.title ?? "")").font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold) }
            }
        case .situation(let number): if let chapter = Book.shared.chapter(number) { SituationDrill(chapter: chapter, done: finish) }
        }
    }
}

/// The name of the drill, small and always in the same place.
private struct DrillHead: View {
    var symbol: String
    var name: String
    var color: Color
    var body: some View {
        Label(name, systemImage: symbol).font(.subheadline.weight(.heavy)).foregroundStyle(color)
    }
}

/// An answer to choose. After the choice the right one is lit.
private struct Pick: View {
    var text: String
    var mine: Bool
    /// Nil until the answer is open.
    var right: Bool?
    var tap: () -> Void

    var body: some View {
        let color: Color = right == true ? Loom.mint : (mine && right == false ? Loom.coral : Loom.cream)
        Button(action: tap) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if right == true { Image(systemName: "checkmark.circle.fill").foregroundStyle(Loom.mint) }
                if mine && right == false { Image(systemName: "xmark.circle.fill").foregroundStyle(Loom.coral) }
                Text(text).font(.body.weight(.semibold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 16).padding(.vertical, 14)
            .background(right == true ? Loom.mint.opacity(0.16) : Loom.table, in: .rect(cornerRadius: 18))
            .opacity(right == false && !mine ? 0.5 : 1)
        }
        .buttonStyle(Press()).allowsHitTesting(right == nil)
        .accessibilityAddTraits(mine ? .isSelected : [])
    }
}

private struct Said: View {
    var title: String
    var text: String
    var color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption.weight(.heavy)).foregroundStyle(color)
            Text(text).font(.body).lineSpacing(6)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: .rect(cornerRadius: 22))
    }
}

// MARK: Which idea is this

/// A moment from life. He names the idea, puts a finger on the words that
/// decided it, and then one detail changes.
struct SceneDrill: View {
    var scene: Training.Scene
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var picked: Int?
    @State private var touched: Int?
    @State private var again: Int?

    private var names: [String] { scene.ideas + ["אין כאן טעות"] }
    /// The scene in clauses, so that a finger can rest on one of them.
    private var clauses: [String] {
        var out: [String] = [], now = ""
        for letter in scene.t {
            now.append(letter)
            if ",.?!:;".contains(letter) { out.append(now); now = "" }
        }
        if !now.trimmingCharacters(in: .whitespaces).isEmpty { out.append(now) }
        return out
    }

    /// Without the marks that keep Hebrew and numbers in order: the key and the scene carry different ones.
    private func bare(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { !(0x200E...0x200F).contains($0.value) && !(0x202A...0x202E).contains($0.value) && !(0x2066...0x2069).contains($0.value) }))
    }

    private func decides(_ index: Int) -> Bool {
        let whole = bare(scene.t)
        guard let spot = whole.range(of: bare(scene.key)) else { return false }
        let from = clauses.prefix(index).reduce(0) { $0 + bare($1).count }
        let to = from + bare(clauses[index]).count
        let first = whole.distance(from: whole.startIndex, to: spot.lowerBound), last = whole.distance(from: whole.startIndex, to: spot.upperBound)
        return from < last && to > first
    }

    private var words: AttributedString {
        var all = AttributedString()
        for (index, clause) in clauses.enumerated() {
            var piece = AttributedString(clause)
            if picked != nil && touched == nil { piece.link = URL(string: "clause:\(index)") }
            if let touched {
                if decides(index) { piece.backgroundColor = Loom.mint.opacity(0.35) } else if touched == index { piece.backgroundColor = Loom.coral.opacity(0.3) }
            }
            all += piece
        }
        return all
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            DrillHead(symbol: "magnifyingglass", name: "איזה רעיון פועל כאן?", color: Loom.sky)
            Text(words).font(Gallery.serif(25)).lineSpacing(7).tint(Loom.cream)
                .fixedSize(horizontal: false, vertical: true)
                .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                .background(Loom.table, in: .rect(cornerRadius: 28))
                .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Loom.gold.opacity(picked != nil && touched == nil ? 0.8 : 0), lineWidth: 2) }
                .environment(\.openURL, OpenURLAction { url in
                    if touched == nil, let index = Int(url.absoluteString.replacingOccurrences(of: "clause:", with: "")) { touch(index) }
                    return .handled
                })
            if picked == nil { choices(picked: nil, right: nil) { choose($0) } } else if touched == nil {
                Text("בחרת: \(names[picked ?? 0]). עכשיו שים אצבע על המילים בסיפור שהכריעו.").font(.headline).lineSpacing(4).foregroundStyle(Loom.gold)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                choices(picked: picked, right: scene.right) { _ in }
                Said(title: "למה", text: scene.why, color: Loom.mint)
                Said(title: "ולמה לא הרעיון הקרוב", text: scene.near, color: Loom.lilac)
                flip
            }
        }
        .onAppear {
            guard Stagehand.screen == "book", UserDefaults.standard.integer(forKey: "page") > 0 else { return }
            picked = scene.right
            if UserDefaults.standard.integer(forKey: "page") > 1 { touched = clauses.indices.first(where: decides) ?? 0 }
        }
    }

    private func choices(picked: Int?, right: Int?, tap: @escaping (Int) -> Void) -> some View {
        VStack(spacing: 8) {
            ForEach(names.indices, id: \.self) { index in
                Pick(text: names[index], mine: picked == index, right: right.map { $0 == index }) { tap(index) }
            }
        }
    }

    private var flip: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("ופרט אחד משתנה", systemImage: "arrow.triangle.2.circlepath").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.coral)
            Text(scene.flip.t).font(Gallery.serif(22)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
            choices(picked: again, right: again == nil ? nil : scene.flip.right) { settle($0) }
            if again != nil { Said(title: "מה השתנה", text: scene.flip.why, color: Loom.mint) }
        }
        .padding(.top, 10)
    }

    private func choose(_ index: Int) {
        Juice.tap(.medium)
        withAnimation(still ? nil : Gallery.land) { picked = index }
    }

    private func touch(_ index: Int) {
        if picked == scene.right { Sound.play(.coin); Juice.success() } else { Juice.failure() }
        withAnimation(still ? nil : Gallery.land) { touched = index }
    }

    private func settle(_ index: Int) {
        guard again == nil else { return }
        let held = index == scene.flip.right
        if held { Sound.play(.coin); Juice.success() } else { Juice.failure() }
        withAnimation(still ? nil : Gallery.land) { again = index }
        BookDesk.shared.mark(scene.id, picked == scene.right ? (held ? 2 : 1) : 0)
        done()
    }
}

// MARK: The bench of evidence

/// A claim and an experiment in pieces. He builds the study that could prove
/// the claim, bets on its result, and says how much it really carries.
struct BenchDrill: View {
    var bench: Training.Bench
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var picks: [Int] = []
    @State private var bet = false
    @State private var weight: Int?
    @State private var against: Int?
    private let weights = ["מוכיח אותה", "רומז לה", "לא נוגע בה"]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            DrillHead(symbol: "flask.fill", name: "שולחן הראיות", color: Loom.mint)
            VStack(alignment: .leading, spacing: 6) {
                Text("הטענה").font(.caption.weight(.heavy)).foregroundStyle(Loom.gold)
                Text(bench.claim).font(Gallery.serif(26)).lineSpacing(5)
                if picks.count == bench.build.count { Text(bench.study).font(.subheadline.weight(.bold)).foregroundStyle(Loom.quiet) }
            }
            .fixedSize(horizontal: false, vertical: true)
            strip
            if picks.isEmpty { Text("איזה ניסוי היה בודק אותה? בנה אותו, חלק אחרי חלק.").font(.headline).foregroundStyle(Loom.quiet) }
            ForEach(bench.build.indices.prefix(picks.count + 1), id: \.self) { part($0) }
            if picks.count == bench.build.count { result }
        }
        .onAppear {
            let page = Stagehand.screen == "book" ? UserDefaults.standard.integer(forKey: "page") : 0
            if page > 0 { picks = bench.build.map(\.right) }
            if page > 1 { bet = true; weight = bench.bears; against = bench.objections.firstIndex { $0.strong } }
        }
    }

    /// The study as it grows: three pieces of cloth sewn to one another.
    private var strip: some View {
        HStack(spacing: 0) {
            ForEach(bench.build.indices, id: \.self) { index in
                let color = [Loom.coral, Loom.gold, Loom.sky][index % 3]
                let set = index < picks.count
                ZStack {
                    RoundedRectangle(cornerRadius: 18).fill(set ? color : Loom.table)
                    RoundedRectangle(cornerRadius: 13).strokeBorder(set ? Loom.night.opacity(0.55) : Loom.quiet.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 5])).padding(6)
                    Image(systemName: ["person.2.fill", "slider.horizontal.3", "ruler.fill"][index % 3]).font(.title2.weight(.bold)).foregroundStyle(set ? Loom.night : Loom.quiet)
                }
                .frame(height: 78).rotationEffect(.degrees(set || still ? 0 : [-4, 3, -3][index % 3])).offset(y: set ? 0 : 5)
                if index < bench.build.count - 1 {
                    Capsule().fill(index + 1 < picks.count + (picks.count == bench.build.count ? 1 : 0) ? Loom.cream : .clear).frame(width: 16, height: 4)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func part(_ index: Int) -> some View {
        let choice = bench.build[index], mine = picks[safe: index]
        return VStack(alignment: .leading, spacing: 10) {
            Text(choice.ask).font(.title3.weight(.bold))
            ForEach(choice.options.indices, id: \.self) { option in
                if mine == nil || option == mine || option == choice.right {
                    Pick(text: choice.options[option], mine: mine == option, right: mine == nil ? nil : option == choice.right) { set(option) }
                }
            }
            if mine != nil { Text(choice.why).font(.callout).lineSpacing(5).foregroundStyle(Loom.cream.opacity(0.85)).fixedSize(horizontal: false, vertical: true) }
        }
        .transition(.opacity)
    }

    private func set(_ option: Int) {
        let right = bench.build[safe: picks.count]?.right == option
        if right { Sound.play(.build); Juice.tap(.rigid) } else { Juice.failure() }
        withAnimation(still ? nil : Gallery.land) { picks.append(option) }
    }

    @ViewBuilder
    private var result: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("הניסוי עומד. מה יצא?").font(Gallery.serif(24)).foregroundStyle(Loom.gold)
            Text(bench.guess.q).font(.body.weight(.semibold)).lineSpacing(4)
            BarsLive(live: exhibit, done: bet) { withAnimation(still ? nil : Gallery.land) { bet = true } }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 26))
        if bet {
            Text(bench.found).font(.body).lineSpacing(6).fixedSize(horizontal: false, vertical: true)
            Text("ומה הניסוי הזה עושה לטענה?").font(.title3.weight(.bold))
            rope
            ForEach(weights.indices, id: \.self) { index in
                Pick(text: weights[index], mine: weight == index, right: weight.map { _ in index == bench.bears }) {
                    index == bench.bears ? Juice.success() : Juice.failure()
                    withAnimation(still ? nil : .spring(response: 0.6, dampingFraction: 0.55)) { weight = index }
                }
            }
        }
        if weight != nil {
            Text(bench.bearsWhy).font(.body).lineSpacing(6).fixedSize(horizontal: false, vertical: true)
            Text("עכשיו אתה התוקף. איזו התנגדות היא החזקה ביותר?").font(.title3.weight(.bold)).fixedSize(horizontal: false, vertical: true)
            ForEach(bench.objections.indices, id: \.self) { index in
                Pick(text: bench.objections[index].t, mine: against == index, right: against.map { _ in bench.objections[index].strong }) { attack(index) }
                if against != nil && (against == index || bench.objections[index].strong) {
                    Text(bench.objections[index].why).font(.callout).lineSpacing(5).foregroundStyle(Loom.cream.opacity(0.85)).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 6)
                }
            }
        }
        if against != nil {
            Said(title: "מה מצבו היום", text: bench.today, color: Loom.lilac)
            Said(title: "אז מה נשאר מהטענה", text: bench.stands, color: Loom.gold)
        }
    }

    /// The thread between the study and the claim: thick, thin, or cut.
    private var rope: some View {
        Canvas { context, size in
            let level = weight == nil ? -1 : bench.bears
            let left = CGPoint(x: 34, y: size.height / 2), right = CGPoint(x: size.width - 34, y: size.height / 2)
            let gap: CGFloat = level == 2 ? 60 : 0
            let sides: [(CGFloat, CGFloat)] = [(left.x, size.width / 2 - gap / 2), (size.width / 2 + gap / 2, right.x)]
            for fibre in 0..<(level == 0 ? 5 : 2) {
                for (from, to) in sides {
                    var path = Path()
                    for step in 0...30 {
                        let x = from + (to - from) * CGFloat(step) / 30
                        let fray: CGFloat = level == 2 ? max(0, 1 - abs(x - size.width / 2) / 60) * CGFloat(fibre * 22 - 11) : 0
                        let y = size.height / 2 + CGFloat(sin(Double(x) * 0.09 + Double(fibre) * 1.3)) * 4 + fray
                        if step == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    context.stroke(path, with: .color((level == 2 ? Loom.coral : Loom.gold).opacity(level == -1 ? 0.4 : 0.95)), style: StrokeStyle(lineWidth: level == 0 ? 3.5 : 2, dash: level == 1 ? [7, 6] : []))
                }
            }
            let ends: [(CGPoint, String, Color)] = [(right, "flask.fill", Loom.mint), (left, "flag.fill", Loom.gold)]
            for (spot, symbol, color) in ends {
                context.fill(Path(ellipseIn: CGRect(x: spot.x - 24, y: spot.y - 24, width: 48, height: 48)), with: .color(color))
                context.draw(context.resolve(Text(Image(systemName: symbol)).font(.system(size: 20, weight: .bold)).foregroundStyle(Loom.night)), at: spot)
            }
        }
        .frame(height: 70).environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
    }

    private var exhibit: Exhibit {
        Exhibit(at: "", when: .after, kind: .bars, title: "", ask: "", note: "", unit: bench.guess.unit, rows: bench.guess.rows, max: bench.guess.max)
    }

    private func attack(_ index: Int) {
        let strong = bench.objections[index].strong
        if strong { Sound.play(.coin); Juice.success() } else { Juice.failure() }
        withAnimation(still ? nil : Gallery.land) { against = index }
        var held = zip(picks, bench.build).filter { $0.0 == $0.1.right }.count
        if weight == bench.bears { held += 1 }
        if strong { held += 1 }
        BookDesk.shared.mark(bench.id, held >= 4 ? 2 : (held >= 2 ? 1 : 0))
        done()
    }
}

// MARK: The table of argument

/// Someone who disagrees sits across the table. He speaks first, then lays
/// his cards, and the answer depends on the card he laid.
struct TableDrill: View {
    var table: Training.Table
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var spoke = false
    @State private var laid: [Int] = []
    @State private var other = ""
    @State private var swapped = false

    private var hands: [(ask: String, cards: [Training.Table.Card])] {
        [("הטענה שלך. איזה קלף אתה מניח?", table.claims), ("הראיה שלך.", table.proofs), ("ומה אתה מוכן לתת לו?", table.gives), ("עכשיו תקן את הטיעון.", table.repairs)]
    }
    private var score: Int { zip(laid, hands).reduce(0) { $0 + ($1.1.cards[safe: $1.0]?.ok ?? 0) } }
    private var over: Bool { laid.count == hands.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            DrillHead(symbol: "bubble.left.and.bubble.right.fill", name: "שולחן הוויכוח", color: Loom.lilac)
            Text(table.title).font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
            tug
            voice(table.says)
            if !spoke {
                Text("קודם ענה בקול, לפני שאתה רואה קלפים. חצי דקה.").font(.headline).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                EchoBar(key: table.id, ask: "להקליט את התשובה")
                ExhibitButton(title: "עניתי, לחלק קלפים") {
                    Sound.play(.slide)
                    withAnimation(still ? nil : Gallery.land) { spoke = true }
                }
            }
            if spoke {
                ForEach(hands.indices.prefix(laid.count + 1), id: \.self) { turn($0) }
            }
            if over {
                VStack(alignment: .leading, spacing: 12) {
                    Label("מחליפים כיסאות", systemImage: "arrow.left.arrow.right").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.coral)
                    Text(table.swap.q).font(.title3.weight(.semibold)).lineSpacing(5)
                    if swapped {
                        Said(title: "הצד השני, במיטבו", text: table.swap.a, color: Loom.lilac)
                        Said(title: "ומה נשאר נכון", text: table.end, color: Loom.gold)
                    } else {
                        ThoughtField(text: $other)
                        ExhibitButton(title: "אמרתי, להשוות") { swap() }
                    }
                }
                .fixedSize(horizontal: false, vertical: true).padding(.top, 8)
            }
        }
        .onAppear {
            let page = Stagehand.screen == "book" ? UserDefaults.standard.integer(forKey: "page") : 0
            if page > 0 { spoke = true }
            if page > 1 { laid = hands.map { hand in hand.cards.firstIndex { $0.ok == 2 } ?? 0 } }
        }
    }

    /// A rope between the two of them. Every card pulls it a little.
    private var tug: some View {
        let pull = CGFloat(score - laid.count) / 4
        return VStack(spacing: 4) {
            GeometryReader { box in
                let middle = box.size.width / 2 + pull * box.size.width * 0.32
                ZStack {
                    Yarn().stroke(Loom.gold, style: StrokeStyle(lineWidth: 5, lineCap: .round)).frame(width: 14, height: box.size.width - 70).rotationEffect(.degrees(90)).position(x: box.size.width / 2, y: 24)
                    Circle().fill(Loom.coral).frame(width: 24, height: 24).overlay { Circle().strokeBorder(Loom.night, lineWidth: 3) }.position(x: middle, y: 24)
                    seat("person.fill", Loom.mint).position(x: box.size.width - 22, y: 24)
                    seat("person.fill.questionmark", Loom.lilac).position(x: 22, y: 24)
                }
            }
            .frame(height: 48).environment(\.layoutDirection, .leftToRight)
            HStack { Text("אתה"); Spacer(); Text(table.who) }.font(.footnote.weight(.bold)).foregroundStyle(Loom.quiet)
        }
        .animation(still ? nil : .spring(response: 0.7, dampingFraction: 0.5), value: score)
        .accessibilityElement(children: .ignore).accessibilityLabel(pull > 0 ? "החבל נמשך אליך" : (pull < 0 ? "החבל נמשך לצד השני" : "החבל באמצע"))
    }

    private func seat(_ symbol: String, _ color: Color) -> some View {
        Image(systemName: symbol).font(.headline).foregroundStyle(Loom.night).frame(width: 44, height: 44).background(color, in: .circle)
    }

    private func voice(_ text: String) -> some View {
        Text(text).font(.title3.weight(.semibold)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
            .padding(18).background(Loom.lilac.opacity(0.22), in: .rect(topLeadingRadius: 24, bottomLeadingRadius: 24, bottomTrailingRadius: 6, topTrailingRadius: 24))
            .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 34)
    }

    @ViewBuilder
    private func turn(_ index: Int) -> some View {
        let hand = hands[index], mine = laid[safe: index]
        if index == 3 { voice(table.twist) }
        if let mine, let card = hand.cards[safe: mine] {
            Text(card.t).font(.title3.weight(.semibold)).lineSpacing(5).fixedSize(horizontal: false, vertical: true).foregroundStyle(Loom.night)
                .padding(18).background(Loom.mint, in: .rect(topLeadingRadius: 24, bottomLeadingRadius: 6, bottomTrailingRadius: 24, topTrailingRadius: 24))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.trailing, 34)
                .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            voice(card.reply)
            if card.ok < 2, let best = hand.cards.first(where: { $0.ok == 2 }) {
                Text("קלף חזק יותר היה: \(best.t)").font(.callout).lineSpacing(5).foregroundStyle(Loom.quiet).fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Text(hand.ask).font(.headline).foregroundStyle(Loom.gold).padding(.top, 4)
            ForEach(hand.cards.indices, id: \.self) { card in
                Button { lay(card, in: index) } label: {
                    Text(hand.cards[card].t).font(.body.weight(.semibold)).lineSpacing(4).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(Loom.night).padding(18).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Loom.cream, in: .rect(cornerRadius: 18))
                        .rotationEffect(.degrees(still ? 0 : [-1.2, 0.9, -0.6, 1.1][card % 4]))
                }
                .buttonStyle(Press())
            }
        }
    }

    private func lay(_ card: Int, in index: Int) {
        let ok = hands[index].cards[card].ok
        Sound.play(ok == 2 ? .build : .slide)
        if ok == 2 { Juice.success() } else if ok == 0 { Juice.failure() } else { Juice.tap(.medium) }
        withAnimation(still ? nil : Gallery.land) { laid.append(card) }
    }

    private func swap() {
        Juice.tap()
        withAnimation(still ? nil : Gallery.land) { swapped = true }
        BookDesk.shared.mark(table.id, score >= 7 ? 2 : (score >= 4 ? 1 : 0))
        done()
    }
}

// MARK: A situation, inside a round

struct SituationDrill: View {
    var chapter: Book.Chapter
    var done: () -> Void
    @State private var text = ""
    @State private var open = false
    @State private var marked: Bool?
    @State private var turn = 0

    var body: some View {
        if let item = chapter.situations[safe: turn] ?? chapter.situations.first {
            VStack(alignment: .leading, spacing: 18) {
                DrillHead(symbol: "figure.walk", name: "מצב מהחיים", color: Loom.coral)
                Text(item.t).font(Gallery.serif(27)).lineSpacing(6)
                    .padding(22).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 28))
                Text("מה פועל כאן? ואיזו הוכחה הולכת איתו?").font(.headline)
                ThoughtField(text: $text)
                if open {
                    ArtBanner(name: Film.proof(chapter.number), height: 170, corner: 22)
                    Said(title: "פרק \(chapter.number) · \(chapter.word)", text: item.a + " ההוכחה: \(chapter.proof.name).", color: Loom.gold)
                    if marked == nil {
                        HStack(spacing: 10) {
                            Button { mark(false) } label: { Text("לא עלה לי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }.buttonStyle(.glass)
                            Button { mark(true) } label: { Text("זה מה שאמרתי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }.prominent(Gallery.green)
                        }
                    }
                } else {
                    ExhibitButton(title: "אמרתי, להשוות") { withAnimation(Gallery.land) { open = true } }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .onAppear { turn = (BookProgress.shared.knots[chapter.number]?.situations ?? 0) % max(chapter.situations.count, 1) }
        }
    }

    private func mark(_ right: Bool) {
        BookProgress.shared.situation(chapter.number, right: right)
        if right { Sound.play(.coin); Juice.success() } else { Juice.tap() }
        withAnimation(Gallery.land) { marked = right }
        done()
    }
}

// MARK: The training room

/// All three, whenever he wants more than the round of the day.
struct TrainingRoom: View {
    var start: ([BookDrill]) -> Void
    var close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }.buttonStyle(.glass).accessibilityLabel("סגירה")
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("חדר האימונים").font(Gallery.display(50))
                    Text("כאן הספר עובר מהדף אל הראש. נפתח רק מה שכבר קראת.").font(.body).lineSpacing(4).foregroundStyle(Loom.quiet).padding(.bottom, 6)
                    row("magnifyingglass", "איזה רעיון זה?", "רגע מהחיים. לזהות מה פועל בו, או שאין בו טעות בכלל", Loom.sky, DailyMix.scenes.prefix(4).map(BookDrill.scene), Training.shared.scenes.count)
                    row("flask.fill", "שולחן הראיות", "לבנות את הניסוי, להמר על התוצאה, ולתקוף אותה", Loom.mint, DailyMix.bench.prefix(1).map(BookDrill.bench), Training.shared.bench.count)
                    row("bubble.left.and.bubble.right.fill", "שולחן הוויכוח", "מישהו לא מסכים, והתשובה שלו תלויה בקלף שהנחת", Loom.lilac, DailyMix.tables.prefix(1).map(BookDrill.table), Training.shared.tables.count)
                }
                .padding(20)
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
    }

    private func row(_ symbol: String, _ title: String, _ text: String, _ color: Color, _ items: [BookDrill], _ all: Int) -> some View {
        Button { Juice.tap(); start(items) } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol).font(.title.weight(.bold)).foregroundStyle(Loom.night).frame(width: 58, height: 58).background(color, in: .circle)
                Text(title).font(Gallery.serif(26))
                Text(items.isEmpty ? "כרגע אין כאן חדש. עוד יחזרו לפי הימים, ועוד ייפתחו ככל שתקרא." : text).font(.body).lineSpacing(4).foregroundStyle(Loom.cream.opacity(0.8)).multilineTextAlignment(.leading)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(Loom.table, in: .rect(cornerRadius: 28))
            .opacity(items.isEmpty ? 0.6 : 1)
        }
        .buttonStyle(Press()).disabled(items.isEmpty)
    }
}
