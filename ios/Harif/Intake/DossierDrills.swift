import AVFoundation
import Combine
import SwiftUI

/// Four quick games built from the dossier itself, with no content of their
/// own: which badge is higher, matching pairs, the missing box in a chart,
/// and a minute of true-or-false against the clock.
enum Drill: String, Identifiable, CaseIterable {
    case senior, match, chart, sprint

    var id: String { rawValue }

    var title: String {
        switch self {
        case .senior: "מי בכיר?"
        case .match: "התאמות"
        case .chart: "השלם את העץ"
        case .sprint: "דקה על השעון"
        }
    }

    var detail: String {
        switch self {
        case .senior: "שני סמלים, הקש על הגבוה"
        case .match: "סמל לשם, מונח לפירוש"
        case .chart: "איזו משבצת חסרה במבנה"
        case .sprint: "נכון או לא נכון, כמה שיותר"
        }
    }

    var icon: String {
        switch self {
        case .senior: "arrow.up.arrow.down"
        case .match: "rectangle.on.rectangle.angled"
        case .chart: "point.3.connected.trianglepath.dotted"
        case .sprint: "stopwatch.fill"
        }
    }

    var tint: Color {
        switch self {
        case .senior: Gallery.blue
        case .match: Gallery.green
        case .chart: Color(hex: 0x7A4BC2)
        case .sprint: Gallery.red
        }
    }
}

/// What the games draw on, pulled out of the open dossier.
struct DrillMaterial {
    struct Pair: Identifiable {
        var id: Int
        var key: String
        var picture: Bool
        var value: String
    }

    struct Tree {
        var title: String
        var nodes: [Dossier.Block.Node]
    }

    /// Each ladder is a list of rows: badge, name, condition; lowest first.
    var ladders: [[[String]]] = []
    var pairs: [Pair] = []
    var trees: [Tree] = []
    var cards: [Dossier.Card] = []

    init(_ dossier: Dossier?, extras: Bool) {
        guard let dossier else { return }
        var number = 0
        for chapter in dossier.chapters {
            for block in chapter.blocks {
                switch block.kind {
                case "ranks":
                    let rows = (block.rows ?? []).filter { $0.count > 1 }
                    if rows.count > 1 { ladders.append(rows) }
                    for row in rows {
                        pairs.append(Pair(id: number, key: row[0], picture: true, value: Self.short(row[1])))
                        number += 1
                    }
                case "pairs":
                    for row in block.rows ?? [] where row.count > 1 && row[0].count <= 26 && row[1].count <= 34 {
                        pairs.append(Pair(id: number, key: row[0], picture: false, value: row[1]))
                        number += 1
                    }
                case "tree":
                    let nodes = block.nodes ?? []
                    if nodes.count >= 4 { trees.append(Tree(title: block.title ?? chapter.title, nodes: nodes)) }
                default:
                    break
                }
            }
        }
        cards = dossier.cards.filter { (extras || !$0.extra) && $0.order == nil && !$0.lures.isEmpty }
    }

    /// "רס״ן · רב סרן" becomes "רס״ן": the short name is what is asked.
    static func short(_ name: String) -> String {
        String(name.split(separator: "·").first ?? Substring(name)).trimmingCharacters(in: .whitespaces)
    }

    func has(_ drill: Drill) -> Bool {
        switch drill {
        case .senior: !ladders.isEmpty
        case .match: pairs.count >= 4
        case .chart: !trees.isEmpty
        case .sprint: cards.count >= 6
        }
    }
}

/// The row of games on the dossier's home.
struct DrillShelf: View {
    var material: DrillMaterial
    var open: (Drill) -> Void

    var body: some View {
        let drills = Drill.allCases.filter { material.has($0) }
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(drills) { drill in
                Button { open(drill) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14).fill(drill.tint)
                            Image(systemName: drill.icon).font(.headline.weight(.bold)).foregroundStyle(.white)
                        }
                        .frame(width: 44, height: 44)
                        Text(drill.title).font(Gallery.serif(19))
                        Text(drill.detail).font(.caption).foregroundStyle(Gallery.quiet)
                            .multilineTextAlignment(.leading).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
                    .padding(14)
                    .background(Gallery.raised, in: .rect(cornerRadius: 24))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// One game, full screen.
struct DrillView: View {
    var drill: Drill
    var extras: Bool
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = DossierStore.shared

    var body: some View {
        let material = DrillMaterial(store.dossier, extras: extras)
        VStack(spacing: 0) {
            HStack {
                Text(drill.title).font(Gallery.serif(24))
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).frame(width: 40, height: 40)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            Group {
                switch drill {
                case .senior: SeniorDrill(ladders: material.ladders, done: { dismiss() })
                case .match: MatchDrill(all: material.pairs, done: { dismiss() })
                case .chart: ChartDrill(trees: material.trees, done: { dismiss() })
                case .sprint: SprintDrill(cards: material.cards, done: { dismiss() })
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
    }
}

/// The closing card every game ends with.
struct DrillEnding: View {
    var headline: String
    var line: String
    var again: () -> Void
    var done: () -> Void

    var body: some View {
        ZStack {
            Confetti()
            VStack(spacing: 14) {
                Spacer()
                Text(headline).font(Gallery.display(64))
                Text(line).font(.title3).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                Spacer()
                Button(action: again) {
                    Text("עוד סיבוב").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.red)
                Button(action: done) {
                    Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
            .padding(24)
        }
    }
}

// MARK: Which is higher

struct SeniorDrill: View {
    var ladders: [[[String]]]
    var done: () -> Void

    @State private var ladder = 0
    @State private var low = 0
    @State private var high = 1
    @State private var flipped = false
    @State private var picked: Int?
    @State private var round = 0
    @State private var score = 0
    static let rounds = 12

    var body: some View {
        if round >= Self.rounds {
            DrillEnding(headline: "\(score)/\(Self.rounds)", line: "זוגות שזיהית נכון מי הבכיר.", again: restart, done: done)
        } else {
            VStack(spacing: 18) {
                Text("\(round + 1) מתוך \(Self.rounds)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                Text("מי בכיר יותר?").font(Gallery.serif(30))
                HStack(spacing: 14) {
                    side(flipped ? high : low)
                    side(flipped ? low : high)
                }
                .padding(.horizontal, 20)
                if picked != nil {
                    Text(verdict.clear).font(.headline).multilineTextAlignment(.center).padding(.horizontal, 24)
                    Button(action: next) {
                        Text("הבא").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.red)
                    .padding(.horizontal, 24)
                }
                Spacer()
            }
            .padding(.top, 20)
            .onAppear { if round == 0 && picked == nil { deal() } }
        }
    }

    private var rows: [[String]] { ladders.isEmpty ? [] : ladders[min(ladder, ladders.count - 1)] }

    private func name(_ index: Int) -> String {
        index < rows.count ? DrillMaterial.short(rows[index][1]) : ""
    }

    private var verdict: String {
        "\(name(high)) בכיר מ\(name(low))" + (high - low == 1 ? ", דרגה אחת מעליו." : ", \(high - low) דרגות מעליו.")
    }

    private func side(_ index: Int) -> some View {
        let right = index == high
        let shown = picked != nil
        return Button {
            guard picked == nil else { return }
            picked = index
            if right { score += 1; Juice.success() } else { Juice.failure() }
        } label: {
            VStack(spacing: 12) {
                Insignia(spec: index < rows.count ? rows[index][0] : "", size: 84)
                Text(shown ? name(index).clear : " ").font(.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 210)
            .background(Gallery.raised, in: .rect(cornerRadius: 28))
            .overlay {
                RoundedRectangle(cornerRadius: 28)
                    .stroke(shown ? (right ? Gallery.green : (picked == index ? Gallery.red : .clear)) : .clear, lineWidth: 4)
            }
        }
        .buttonStyle(.plain)
    }

    private func deal() {
        guard !ladders.isEmpty else { return }
        ladder = Int.random(in: 0..<ladders.count)
        let count = ladders[ladder].count
        let a = Int.random(in: 0..<count)
        var b = Int.random(in: 0..<count)
        // Close neighbours are the hard ones, so most pairs are near each other.
        if Bool.random() { b = min(max(a + (Bool.random() ? 1 : -1), 0), count - 1) }
        if a == b { b = a == 0 ? 1 : a - 1 }
        low = min(a, b)
        high = max(a, b)
        flipped = Bool.random()
    }

    private func next() {
        picked = nil
        round += 1
        if round < Self.rounds { deal() }
    }

    private func restart() {
        score = 0
        round = 0
        picked = nil
        deal()
    }
}

// MARK: Matching pairs

struct MatchDrill: View {
    var all: [DrillMaterial.Pair]
    var done: () -> Void

    @State private var keys: [DrillMaterial.Pair] = []
    @State private var values: [DrillMaterial.Pair] = []
    @State private var chosenKey: Int?
    @State private var solved: Set<Int> = []
    @State private var wrong: Int?
    @State private var board = 0
    @State private var slips = 0
    static let boards = 4

    var body: some View {
        if board >= Self.boards {
            DrillEnding(headline: slips == 0 ? "נקי!" : "\(slips)",
                        line: slips == 0 ? "ארבעה לוחות בלי טעות אחת." : "טעויות בארבעה לוחות. נסה לרדת לאפס.",
                        again: restart, done: done)
        } else {
            VStack(spacing: 14) {
                Text("לוח \(board + 1) מתוך \(Self.boards)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                Text("הקש על פריט, ואז על בן הזוג שלו").font(.subheadline).foregroundStyle(Gallery.quiet)
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 10) { ForEach(keys) { keyTile($0) } }
                    VStack(spacing: 10) { ForEach(values) { valueTile($0) } }
                }
                .padding(.horizontal, 18)
                Spacer()
            }
            .padding(.top, 18)
            .onAppear { if keys.isEmpty { deal() } }
        }
    }

    private func keyTile(_ pair: DrillMaterial.Pair) -> some View {
        let gone = solved.contains(pair.id)
        return Button {
            guard !gone else { return }
            chosenKey = pair.id
            Juice.tap()
        } label: {
            Group {
                if pair.picture {
                    Insignia(spec: pair.key, size: 38)
                } else {
                    Text(pair.key.clear).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 66)
            .padding(6)
            .background(chosenKey == pair.id ? Gallery.ochre.opacity(0.45) : Gallery.raised, in: .rect(cornerRadius: 18))
            .opacity(gone ? 0.25 : 1)
        }
        .buttonStyle(.plain)
    }

    private func valueTile(_ pair: DrillMaterial.Pair) -> some View {
        let gone = solved.contains(pair.id)
        return Button {
            guard !gone, let key = chosenKey else { return }
            let match = keys.first { $0.id == key }
            if key == pair.id || match?.value == pair.value {
                solved.insert(key)
                chosenKey = nil
                Juice.success()
                if solved.count == keys.count { finishBoard() }
            } else {
                slips += 1
                wrong = pair.id
                Juice.failure()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { wrong = nil }
            }
        } label: {
            Text(pair.value.clear).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 66)
                .padding(6)
                .background(wrong == pair.id ? Gallery.red.opacity(0.3) : Gallery.raised, in: .rect(cornerRadius: 18))
                .opacity(solvedValue(pair) ? 0.25 : 1)
        }
        .buttonStyle(.plain)
    }

    /// A value tile fades once the key it belongs to has been matched.
    private func solvedValue(_ pair: DrillMaterial.Pair) -> Bool {
        keys.contains { solved.contains($0.id) && $0.value == pair.value }
    }

    private func deal() {
        // Boards alternate between badges and terms, when both exist.
        let pictures = all.filter(\.picture), words = all.filter { !$0.picture }
        var pool = board % 2 == 0 ? pictures : words
        if pool.count < 4 { pool = all }
        var seen: Set<String> = []
        var hand: [DrillMaterial.Pair] = []
        for pair in pool.shuffled() where !seen.contains(pair.value) && !seen.contains(pair.key) {
            seen.insert(pair.value)
            seen.insert(pair.key)
            hand.append(pair)
            if hand.count == 5 { break }
        }
        keys = hand
        values = hand.shuffled()
        solved = []
        chosenKey = nil
    }

    private func finishBoard() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            board += 1
            if board < Self.boards { deal() }
        }
    }

    private func restart() {
        board = 0
        slips = 0
        deal()
    }
}

// MARK: The missing box

struct ChartDrill: View {
    var trees: [DrillMaterial.Tree]
    var done: () -> Void

    @State private var tree = 0
    @State private var hidden = 0
    @State private var options: [String] = []
    @State private var picked: String?
    @State private var round = 0
    @State private var score = 0
    static let rounds = 8

    var body: some View {
        if round >= Self.rounds {
            DrillEnding(headline: "\(score)/\(Self.rounds)", line: "משבצות שהשלמת נכון במבנה.", again: restart, done: done)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(round + 1) מתוך \(Self.rounds)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                    Text("מה חסר במקום הסימון?").font(Gallery.serif(26))
                    if !trees.isEmpty {
                        Text(current.title.clear).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.blue)
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(Array(current.nodes.enumerated()), id: \.offset) { index, node in
                                row(index: index, node: node)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Gallery.raised, in: .rect(cornerRadius: 24))
                    }
                    ForEach(options, id: \.self) { option in
                        Button { choose(option) } label: {
                            Text(option.clear).font(.headline).multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(tone(option), in: .rect(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                    if picked != nil {
                        Button(action: next) {
                            Text("הבא").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .prominent(Gallery.red)
                    }
                }
                .padding(20)
            }
            .onAppear { if options.isEmpty { deal() } }
        }
    }

    private var current: DrillMaterial.Tree { trees[min(tree, trees.count - 1)] }
    private var answer: String { hidden < current.nodes.count ? current.nodes[hidden].text : "" }

    private func row(index: Int, node: Dossier.Block.Node) -> some View {
        let missing = index == hidden
        return HStack(spacing: 8) {
            if node.level > 0 {
                Rectangle().fill(Gallery.quiet.opacity(0.35)).frame(width: 2, height: 20)
                    .padding(.leading, CGFloat(node.level - 1) * 18 + 6)
            }
            Text(missing ? (picked == nil ? "  ?  " : node.text.clear) : node.text.clear)
                .font(node.level == 0 ? .headline : .subheadline.weight(node.level == 1 ? .bold : .regular))
                .padding(.horizontal, missing ? 10 : 0)
                .padding(.vertical, missing ? 4 : 0)
                .background(missing ? Gallery.ochre.opacity(0.5) : .clear, in: .rect(cornerRadius: 8))
        }
    }

    private func tone(_ option: String) -> Color {
        guard let picked else { return Gallery.raised }
        if option == answer { return Gallery.green.opacity(0.3) }
        return option == picked ? Gallery.red.opacity(0.3) : Gallery.raised
    }

    private func choose(_ option: String) {
        guard picked == nil else { return }
        picked = option
        if option == answer { score += 1; Juice.success() } else { Juice.failure() }
    }

    private func deal() {
        guard !trees.isEmpty else { return }
        tree = Int.random(in: 0..<trees.count)
        let nodes = trees[tree].nodes
        let inner = nodes.indices.filter { nodes[$0].level > 0 }
        hidden = inner.randomElement() ?? 0
        let right = nodes[hidden].text
        // Lures come first from the same depth of other charts, then from anywhere.
        let level = nodes[hidden].level
        var others = trees.enumerated().flatMap { offset, item in
            item.nodes.filter { $0.level == level && !(offset == tree) }.map(\.text)
        }
        others += trees.flatMap { $0.nodes.map(\.text) }
        var lures: [String] = []
        let present = Set(nodes.map(\.text))
        for text in others.shuffled() where text != right && !present.contains(text) && !lures.contains(text) {
            lures.append(text)
            if lures.count == 3 { break }
        }
        options = ([right] + lures).shuffled()
        picked = nil
    }

    private func next() {
        round += 1
        if round < Self.rounds { deal() }
    }

    private func restart() {
        score = 0
        round = 0
        deal()
    }
}

// MARK: A minute against the clock

struct SprintDrill: View {
    var cards: [Dossier.Card]
    var done: () -> Void

    @ObservedObject private var store = DossierStore.shared
    @AppStorage("dossier.sprint.best") private var best = 0
    @State private var card: Dossier.Card?
    @State private var shown = ""
    @State private var truth = true
    @State private var score = 0
    @State private var misses: [Dossier.Card] = []
    @State private var end = Date.now.addingTimeInterval(60)
    @State private var left = 60
    @State private var flash: Color = .clear
    @State private var started = false
    private let tick = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if !started {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "stopwatch.fill").font(.system(size: 54, weight: .bold)).foregroundStyle(Gallery.red)
                    Text("60 שניות").font(Gallery.display(56))
                    Text("מופיעה שאלה עם תשובה. החלט מהר: נכון או לא נכון. מה שתטעה בו יחזור אליך בחזרה החכמה.")
                        .font(.subheadline).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                    if best > 0 { Text("השיא שלך: \(best)").font(.headline) }
                    Spacer()
                    Button(action: start) {
                        Text("להתחיל").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.red)
                }
                .padding(24)
            } else if left <= 0 {
                ending
            } else {
                game
            }
        }
        .onReceive(tick) { _ in
            guard started, left > 0 else { return }
            left = max(Int(end.timeIntervalSinceNow.rounded(.up)), 0)
            if left == 0 { best = max(best, score) }
        }
    }

    private var game: some View {
        VStack(spacing: 16) {
            HStack {
                Label("\(left)", systemImage: "stopwatch").font(.title2.weight(.heavy).monospacedDigit())
                    .foregroundStyle(left <= 10 ? Gallery.red : Gallery.ink)
                Spacer()
                Text("\(score)").font(Gallery.display(40))
            }
            .padding(.horizontal, 24)
            VStack(alignment: .leading, spacing: 14) {
                if let pic = card?.pic {
                    Insignia(spec: pic, size: 70).frame(maxWidth: .infinity)
                }
                Text((card?.q ?? "").clear).font(.headline).foregroundStyle(Gallery.quiet)
                Text(shown.clear).font(Gallery.serif(26, black: false)).lineSpacing(3)
            }
            .frame(maxWidth: .infinity, minHeight: 260, alignment: .leading)
            .padding(20)
            .background(Gallery.raised, in: .rect(cornerRadius: 28))
            .overlay { RoundedRectangle(cornerRadius: 28).stroke(flash, lineWidth: 5) }
            .padding(.horizontal, 18)
            Spacer()
            HStack(spacing: 12) {
                Button { judge(false) } label: {
                    Label("לא נכון", systemImage: "xmark").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.glass)
                Button { judge(true) } label: {
                    Label("נכון", systemImage: "checkmark").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .prominent(Gallery.green)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
        .padding(.top, 16)
    }

    private var ending: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("\(score)").font(Gallery.display(72)).frame(maxWidth: .infinity)
                Text(score >= best && score > 0 ? "שיא חדש!" : "השיא שלך: \(best)")
                    .font(.title3).foregroundStyle(Gallery.quiet).frame(maxWidth: .infinity)
                if !misses.isEmpty {
                    Text("מה שהתבלבל").font(Gallery.serif(22)).padding(.top, 8)
                    ForEach(misses) { card in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.q.clear).font(.subheadline).foregroundStyle(Gallery.quiet)
                            Text(card.a.clear).font(.subheadline.weight(.heavy))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Gallery.raised, in: .rect(cornerRadius: 18))
                    }
                }
                Button(action: start) {
                    Text("עוד דקה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.red)
                .padding(.top, 8)
                Button(action: done) {
                    Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
            .padding(24)
        }
    }

    private func start() {
        score = 0
        misses = []
        left = 60
        end = Date.now.addingTimeInterval(60)
        started = true
        deal()
    }

    private func deal() {
        guard let next = cards.filter({ $0.id != card?.id }).randomElement() ?? cards.first else { return }
        card = next
        truth = Bool.random()
        shown = truth ? next.a : (next.lures.randomElement() ?? next.a)
        if shown == next.a { truth = true }
    }

    private func judge(_ says: Bool) {
        guard let card else { return }
        if says == truth {
            score += 1
            Juice.tap(.medium)
            flash = Gallery.green
        } else {
            Juice.failure()
            flash = Gallery.red
            if !misses.contains(where: { $0.id == card.id }) { misses.append(card) }
            // A slip pulls the card back into the smart review.
            store.answer(card, right: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { flash = .clear }
        deal()
    }
}

// MARK: Listening

/// Reads a chapter aloud in the phone's Hebrew voice, for a review with the
/// eyes closed or on the way. Silent in quiet mode.
@MainActor
final class ChapterReader: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var speaking = false
    private let synthesizer = AVSpeechSynthesizer()
    private var pending = 0

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    static var available: Bool {
        !Sound.quiet && AVSpeechSynthesisVoice.speechVoices().contains { $0.language == "he-IL" }
    }

    func toggle(_ chapter: Dossier.Chapter) {
        if speaking {
            stop()
            return
        }
        let hebrew = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "he-IL" }
        guard !Sound.quiet, let voice = hebrew.max(by: { $0.quality.rawValue < $1.quality.rawValue }) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let lines = Self.lines(of: chapter)
        pending = lines.count
        for line in lines {
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.96
            utterance.postUtteranceDelay = 0.35
            synthesizer.speak(utterance)
        }
        speaking = true
    }

    func stop() {
        guard speaking || pending > 0 else { return }
        pending = 0
        synthesizer.stopSpeaking(at: .immediate)
        speaking = false
        Sound.release()
        Sound.settle()
    }

    /// The chapter as sentences to say: headings, paragraphs, lists and tables. Sources are skipped.
    static func lines(of chapter: Dossier.Chapter) -> [String] {
        var lines = [chapter.title, chapter.lead]
        for block in chapter.blocks {
            if let title = block.title { lines.append(title) }
            switch block.kind {
            case "h", "p", "tip", "note", "quote", "side":
                lines.append(block.text ?? "")
            case "think":
                lines += ["עצור וחשוב. " + (block.text ?? ""), block.by ?? ""]
            case "extra":
                lines.append("הרחבה, לא מהדפים. " + (block.text ?? ""))
            case "list":
                lines += block.items ?? []
            case "pairs":
                lines += (block.rows ?? []).map { $0.joined(separator: ": ") }
            case "ranks", "strip":
                lines += (block.rows ?? []).map { $0.dropFirst().filter { !$0.isEmpty }.joined(separator: ", ") }
            case "steps":
                lines += (block.rows ?? []).map { $0.filter { !$0.isEmpty }.joined(separator: ", ") }
            case "tree":
                lines += (block.nodes ?? []).map(\.text)
            default:
                break
            }
        }
        return lines.map { $0.replacingOccurrences(of: "״", with: "\"").replacingOccurrences(of: "·", with: ",") }
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            guard self.pending > 0 else { return }
            self.pending -= 1
            if self.pending == 0 { self.stop() }
        }
    }
}
