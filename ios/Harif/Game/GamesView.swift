import SwiftUI

/// The games tab: Chronicle, the big one, and three quick ones. Every game
/// is played with what was already studied, so playing is also remembering.
struct GamesView: View {
    enum Game: String, Identifiable {
        case chronicle, duel, sprint, builder, quartet, memory, year, rain, letters, blocks, city, runner
        var id: String { rawValue }
    }

    @EnvironmentObject private var mind: Mind
    @State private var chronicle = Stagehand.screen == "game"
    @State private var playing: Game?
    @AppStorage("duel.best") private var duelBest = 0
    @AppStorage("sprint.best") private var sprintBest = 0
    @AppStorage("builder.best") private var builderBest = 0
    @AppStorage("chronicle.bestEra") private var bestEra = 0
    @AppStorage("quartet.best") private var quartetBest = 0
    @AppStorage("memory.best") private var memoryBest = 0
    @AppStorage("year.best") private var yearBest = 0
    @AppStorage("rain.best") private var rainBest = 0
    @AppStorage("letters.best") private var lettersBest = 0
    @AppStorage("blocks.best") private var blocksBest = 0
    @AppStorage("runner.best") private var runnerBest = 0

    var body: some View {
        if chronicle {
            ChronicleView(back: { withAnimation(Gallery.land) { chronicle = false } })
        } else {
            hub
        }
    }

    private var hub: some View {
        let dated = mind.cards().count
        let english = BuilderGame.pool(mind).count
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("משחקים").font(Gallery.display(60)).padding(.top, 30)

                Button { playing = .city } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("עיר הדורות").font(Gallery.serif(40)).shadow(color: .black.opacity(0.8), radius: 6, y: 2)
                        Text("בונים עיר מהבית הראשון ועד מגדל התצפית, ארבעה עידנים ברחוב אחד. העיר מרוויחה גם כשאתה לא שם, והכרוז לא שותק.")
                            .font(.subheadline).opacity(0.9)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 300, alignment: .bottomLeading)
                    .foregroundStyle(.white)
                    .background {
                        ZStack {
                            LinearGradient(colors: [Gallery.ochre, Gallery.green], startPoint: .top, endPoint: .bottom)
                            if Juice.has("game-city") { Image("game-city").resizable().scaledToFill() }
                            LinearGradient(colors: [.clear, .black.opacity(0.9)], startPoint: UnitPoint(x: 0.5, y: 0.4), endPoint: .bottom)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 30))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                }
                .buttonStyle(.plain)

                if Juice.has("run-a") {
                Button { playing = .runner } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("השליח").font(Gallery.serif(40)).shadow(color: .black.opacity(0.8), radius: 6, y: 2)
                        Text("ריצה סביב העולם האמיתי, מעיר לעיר: מירושלים לקהיר, לרומא, לניו יורק ועד סידני. מפה, מרחקים, ואימפריות שנעלמו. המטבעות עוברים לקופת העיר.")
                            .font(.subheadline).opacity(0.9)
                            .multilineTextAlignment(.leading)
                        if runnerBest > 0 { Text("השיא שלך: \(runnerBest)").font(.caption.bold()).padding(.top, 2) }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 260, alignment: .bottomLeading)
                    .foregroundStyle(.white)
                    .background {
                        ZStack {
                            LinearGradient(colors: [Gallery.red, Gallery.ochre], startPoint: .top, endPoint: .bottom)
                            if Juice.has("game-runner") { Image("game-runner").resizable().scaledToFill() }
                            LinearGradient(colors: [.clear, .black.opacity(0.9)], startPoint: UnitPoint(x: 0.5, y: 0.4), endPoint: .bottom)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 30))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                }
                .buttonStyle(.plain)
                }

                Text("קלפים ופאזלים").font(Gallery.serif(22)).padding(.top, 6)
                Button { withAnimation(Gallery.land) { chronicle = true } } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("כרוניקה").font(Gallery.serif(40)).shadow(color: .black.opacity(0.8), radius: 6, y: 2)
                        Text("משחק קלפים על ציר הזמן: שמונה עידנים, צירופים, שרידים והימורים על הזיכרון שלך.")
                            .font(.subheadline).opacity(0.9)
                            .multilineTextAlignment(.leading)
                        Text(bestEra > 0 ? "השיא שלך: עידן \(bestEra)" : "\(dated) קלפים בחפיסה שלך")
                            .font(.caption.bold()).padding(.top, 4)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 300, alignment: .bottomLeading)
                    .foregroundStyle(.white)
                    .background {
                        ZStack {
                            Gallery.red
                            if Juice.has("game-cover") {
                                Image("game-cover").resizable().scaledToFill()
                                LinearGradient(colors: [.clear, .black.opacity(0.92)], startPoint: UnitPoint(x: 0.5, y: 0.4), endPoint: .bottom)
                            }
                        }
                    }
                    .clipShape(.rect(cornerRadius: 30))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                }
                .buttonStyle(.plain)

                Button { playing = .blocks } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("אבני דרך").font(Gallery.serif(36)).shadow(color: .black.opacity(0.8), radius: 6, y: 2)
                        Text("פאזל בלוקים, פשוט משחק. מלא שורות וטורים, שבור חותמות בזכות הזיכרון, ושבור את השיא.")
                            .font(.subheadline).opacity(0.9)
                            .multilineTextAlignment(.leading)
                        if blocksBest > 0 { Text("השיא שלך: \(blocksBest)").font(.caption.bold()).padding(.top, 2) }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 230, alignment: .bottomLeading)
                    .foregroundStyle(.white)
                    .background {
                        ZStack {
                            LinearGradient(colors: [Gallery.blue, Color(hex: 0x1B2A5E)], startPoint: .top, endPoint: .bottom)
                            if Juice.has("game-blocks") { Image("game-blocks").resizable().scaledToFill() }
                            LinearGradient(colors: [.clear, .black.opacity(0.92)], startPoint: UnitPoint(x: 0.5, y: 0.35), endPoint: .bottom)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 30))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                }
                .buttonStyle(.plain)

                Text("חידות ומהירות").font(Gallery.serif(22)).padding(.top, 6)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    cover("רביעיות", "ארבע קבוצות נסתרות", "game-quartet", Gallery.red, quartetBest) { playing = .quartet }
                    cover("זיכרון", "שישה זוגות הפוכים", "game-memory", Gallery.blue, memoryBest) { playing = .memory }
                    cover("מטר מספרים", "תרגילים נופלים מהשמיים", "game-rain", Gallery.blue, rainBest) { playing = .rain }
                    cover("נחש את השנה", "שישה ניסיונות, ספרות צבועות", "game-year", Gallery.green, yearBest) { playing = .year }
                }
                Text("מילים וזמן").font(Gallery.serif(22)).padding(.top, 6)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    cover("אות אחר אות", "נחש את המילה החסרה", "game-letters", Gallery.ochre, lettersBest) { playing = .letters }
                    cover("מי קדם?", "שני אירועים, שישים שניות", "game-duel", Gallery.blue, duelBest,
                          locked: dated < 6 ? "ייפתח אחרי 6 פריטים עם תאריך" : nil) { playing = .duel }
                    cover("ספרינט חשבון", "שישים שניות של תרגילים", "game-sprint", Gallery.ochre, sprintBest) { playing = .sprint }
                    cover("בנה משפט", "הרכב משפט באנגלית", "game-builder", Gallery.green, builderBest,
                          locked: english < 4 ? "ייפתח אחרי 4 משפטים באנגלית" : nil) { playing = .builder }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .fullScreenCover(item: $playing) { game in
            switch game {
            case .duel: DuelGame()
            case .sprint: SprintGame()
            case .builder: BuilderGame()
            case .quartet: QuartetGame()
            case .memory: MemoryGame()
            case .year: YearGame()
            case .rain: RainGame()
            case .letters: LettersGame()
            case .blocks: BlocksGame()
            case .city: CityGame()
            case .runner: RunnerGame()
            case .chronicle: EmptyView()
            }
        }
        .onAppear {
            switch Stagehand.screen {
            case "duel": playing = .duel
            case "sprint": playing = .sprint
            case "builder": playing = .builder
            case "quartet": playing = .quartet
            case "memory": playing = .memory
            case "year": playing = .year
            case "rain": playing = .rain
            case "letters": playing = .letters
            case "blocks": playing = .blocks
            case "city": playing = .city
            case "runner": playing = .runner
            default: break
            }
        }
    }

    /// A square tile with a painted cover.
    private func cover(_ title: String, _ detail: String, _ image: String, _ color: Color, _ best: Int,
                       locked: String? = nil, start: @escaping () -> Void) -> some View {
        Button(action: start) {
            VStack(alignment: .leading, spacing: 2) {
                if locked != nil {
                    Image(systemName: "lock.fill").font(.footnote.bold())
                        .padding(8).background(.black.opacity(0.45), in: .circle)
                }
                Spacer(minLength: 0)
                Text(title).font(Gallery.serif(20))
                Text(locked ?? (best > 0 ? "שיא: \(best)" : detail)).font(.caption).opacity(0.9)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .aspectRatio(1, contentMode: .fit)
            .foregroundStyle(.white)
            .background {
                ZStack {
                    color
                    if Juice.has(image) { Image(image).resizable().scaledToFill() }
                    LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
                }
            }
            .clipShape(.rect(cornerRadius: 26))
            .shadow(color: .black.opacity(0.2), radius: 10, y: 6)
            .saturation(locked == nil ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .disabled(locked != nil)
    }

    private func tile(_ title: String, _ detail: String, _ symbol: String, _ color: Color, _ best: Int,
                      locked: String?, start: @escaping () -> Void) -> some View {
        Button(action: start) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.title2.bold())
                    .frame(width: 54, height: 54)
                    .foregroundStyle(.white)
                    .background(color, in: .rect(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(Gallery.serif(21))
                    Text(locked ?? detail).font(.footnote).foregroundStyle(Gallery.quiet)
                        .multilineTextAlignment(.leading)
                    if best > 0 { Text("שיא: \(best)").font(.caption.bold()).foregroundStyle(color) }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Gallery.raised, in: .rect(cornerRadius: 26))
            .opacity(locked == nil ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(locked != nil)
    }
}

/// The frame the quick games share: a clock that runs down, the score, and
/// an end screen with the record.
struct QuickGame<Content: View>: View {
    var title: String
    var seconds: Int
    @Binding var score: Int
    @Binding var over: Bool
    var bestKey: String
    var summary: [String]
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) private var dismiss
    @State private var ends = Date.now
    @State private var best = 0

    private var tint: Color {
        switch bestKey {
        case "duel.best", "memory.best": Gallery.blue
        case "sprint.best", "letters.best": Gallery.ochre
        case "builder.best", "year.best": Gallery.green
        default: Gallery.red
        }
    }

    private var art: String { "game-" + (bestKey.split(separator: ".").first.map(String.init) ?? "") }
    /// The number rain falls through its own night sky, so that one stays sharp.
    private var sharp: Bool { bestKey == "rain.best" && !over }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                Text(title).font(Gallery.serif(22))
                Spacer()
                if !over, seconds > 0 {
                    Text(ends, style: .timer).monospacedDigit().font(.headline)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Gallery.raised, in: .capsule)
                }
                Text("\(score)").font(Gallery.display(34)).contentTransition(.numericText())
                    .frame(minWidth: 44)
            }
            if over {
                Spacer()
                Text("\(score)").font(Gallery.display(110))
                Text(score >= best && score > 0 ? "שיא חדש" : "השיא שלך: \(best)")
                    .font(.headline).foregroundStyle(Gallery.accent)
                if !summary.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("כדאי לזכור:").font(.subheadline).foregroundStyle(Gallery.quiet)
                            ForEach(summary, id: \.self) { line in
                                Text(line).font(.subheadline)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Gallery.raised, in: .rect(cornerRadius: 16))
                            }
                        }
                    }
                    .frame(maxHeight: 260)
                }
                Spacer()
                Button { dismiss() } label: {
                    Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            } else {
                content()
            }
        }
        .padding(16)
        .foregroundStyle(Gallery.ink)
        .background {
            // Every quick game is played at night, lit in its own colour.
            ZStack {
                Color(hex: 0x100D09)
                // The game's own painting, far out of focus, sets the mood.
                if Juice.has(art) {
                    GeometryReader { box in
                        Image(art).resizable().scaledToFill()
                            .frame(width: box.size.width, height: box.size.height)
                            .clipped()
                            .blur(radius: sharp ? 2 : 26)
                            .opacity(sharp ? 0.75 : 0.45)
                    }
                    LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                }
                RadialGradient(colors: [tint.opacity(0.5), tint.opacity(0.12), .clear],
                               center: .top, startRadius: 10, endRadius: 620)
            }
            .ignoresSafeArea()
        }
        .overlay { if over, score > 0, score >= best { Confetti() } }
        .environment(\.colorScheme, .dark)
        .onChange(of: score) { old, new in
            if new > old { Juice.tap(.medium) } else { Juice.failure() }
        }
        .task {
            best = UserDefaults.standard.integer(forKey: bestKey)
            // A game without a clock ends itself, by setting `over`.
            guard seconds > 0 else { return }
            ends = Date.now.addingTimeInterval(Double(seconds))
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { finish() }
        }
        .onChange(of: over) { _, done in if done { finish() } }
    }

    private func finish() {
        if score > best { UserDefaults.standard.set(score, forKey: bestKey) }
        withAnimation(Gallery.land) { over = true }
    }
}

/// "Which came first?": two studied events, tap the earlier one.
struct DuelGame: View {
    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var pair: [Chronicle.Card] = []
    @State private var picked: String?
    @State private var missed: [String] = []

    var body: some View {
        QuickGame(title: "מי קדם?", seconds: 60, score: $score, over: $over, bestKey: "duel.best", summary: missed) {
            VStack(spacing: 14) {
                Text("הקש על מה שקרה קודם").font(.subheadline).foregroundStyle(Gallery.quiet)
                ForEach(pair) { card in
                    let earlier = pair.map { $0.year ?? 0 }.min() == card.year
                    Button { choose(card) } label: {
                        VStack(spacing: 8) {
                            Text(card.title).font(Gallery.serif(24)).multilineTextAlignment(.center)
                            if picked != nil, let year = card.year {
                                Text(year.yearLabel).font(Gallery.display(30))
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .foregroundStyle(.white)
                        .background(picked == nil ? Gallery.color(of: card.world) : (earlier ? Gallery.green : Gallery.red.opacity(0.6)),
                                    in: .rect(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Juice.paper, lineWidth: 5))
                        .shadow(color: .black.opacity(0.5), radius: 10, y: 8)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onAppear(perform: deal)
    }

    private func deal() {
        let cards = mind.cards().shuffled()
        guard let first = cards.first, let second = cards.first(where: { $0.year != first.year }) else { return }
        picked = nil
        pair = [first, second].shuffled()
    }

    private func choose(_ card: Chronicle.Card) {
        guard picked == nil, pair.count == 2 else { return }
        let right = pair.map { $0.year ?? 0 }.min() == card.year
        withAnimation(Gallery.snap) {
            picked = card.id
            if right { score += 1 }
        }
        if !right {
            let ordered = pair.sorted { ($0.year ?? 0) < ($1.year ?? 0) }
            missed.append(ordered.map { "\($0.title) (\(($0.year ?? 0).yearLabel))" }.joined(separator: "  ←  "))
        }
        Task {
            try? await Task.sleep(for: .milliseconds(right ? 450 : 1400))
            withAnimation(Gallery.land) { deal() }
        }
    }
}

/// Sixty seconds of arithmetic from the skills already met.
struct SprintGame: View {
    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var problem = MathProblem(text: "", answer: "")
    @State private var typed = ""
    @State private var flash: Bool?
    @State private var missed: [String] = []
    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "/"]

    var body: some View {
        QuickGame(title: "ספרינט חשבון", seconds: 60, score: $score, over: $over, bestKey: "sprint.best", summary: missed) {
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                Text(problem.text)
                    .font(Gallery.display(50)).minimumScaleFactor(0.4).lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(typed.isEmpty ? " " : typed)
                    .font(Gallery.serif(38))
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .foregroundStyle(flash == nil ? Gallery.ink : .white)
                    .background(flash == nil ? Gallery.raised : (flash == true ? Gallery.green : Gallery.red), in: .rect(cornerRadius: 22))
                Spacer(minLength: 0)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(keys, id: \.self) { key in
                        Button { press(key) } label: {
                            Text(key).font(.title2.bold()).frame(maxWidth: .infinity).padding(.vertical, 10)
                        }
                        .buttonStyle(.glass)
                    }
                }
                HStack(spacing: 10) {
                    Button { if typed.hasPrefix("-") { typed.removeFirst() } else { typed = "-" + typed } } label: {
                        Text("−").font(.title2.bold()).padding(.vertical, 4).padding(.horizontal, 12)
                    }
                    .buttonStyle(.glass)
                    Button { if !typed.isEmpty { typed.removeLast() } } label: {
                        Image(systemName: "delete.backward").font(.title3).padding(.vertical, 8).padding(.horizontal, 10)
                    }
                    .buttonStyle(.glass)
                    Button(action: check) {
                        Text("בדוק").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                    .disabled(typed.isEmpty || typed == "-")
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .onAppear(perform: deal)
    }

    private func deal() {
        // The skills already studied; before any were, the four basic ones.
        var skills = mind.atoms.filter { $0.generator != nil && mind.state($0.id).mastery > .new }.compactMap(\.generator)
        if skills.isEmpty { skills = ["add1", "sub1", "add2", "times:2x5"] }
        var rng = SystemRandomNumberGenerator()
        problem = MathDrill.problem(for: skills.randomElement() ?? "add1", using: &rng)
        typed = ""
        flash = nil
    }

    private func press(_ key: String) {
        guard flash == nil else { return }
        switch key {
        case "/", ".": if !typed.isEmpty && typed != "-" && !typed.contains("/") && !typed.contains(".") { typed.append(key) }
        default: if typed.count < 9 { typed.append(key) }
        }
    }

    private func check() {
        guard flash == nil else { return }
        let right = problem.accepts(typed)
        withAnimation(Gallery.snap) {
            flash = right
            if right { score += 1 }
        }
        if !right { missed.append("\(problem.text) = \(problem.answer)") }
        Task {
            try? await Task.sleep(for: .milliseconds(right ? 250 : 1100))
            deal()
        }
    }
}

/// An English sentence in pieces, to be put back in order.
struct BuilderGame: View {
    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var atom: Atom?
    @State private var round = 0
    @State private var missed: [String] = []

    /// English sentences already studied; with too few, the first unit.
    static func pool(_ mind: Mind) -> [Atom] {
        let all = mind.atoms.filter { $0.world == .english && $0.audio == nil && $0.answer.split(separator: " ").count >= 4 }
        let known = all.filter { mind.state($0.id).mastery > .new }
        return known.count >= 4 ? known : Array(all.prefix(20))
    }

    var body: some View {
        QuickGame(title: "בנה משפט", seconds: 90, score: $score, over: $over, bestKey: "builder.best", summary: missed) {
            if let atom {
                ScrollView {
                    BuildProbe(atom: atom) { right in
                        if right { score += 1 } else { missed.append(atom.answer) }
                        Task {
                            try? await Task.sleep(for: .milliseconds(right ? 500 : 1500))
                            withAnimation(Gallery.land) { deal() }
                        }
                    }
                    .id(round)
                }
            }
        }
        .onAppear(perform: deal)
    }

    private func deal() {
        atom = Self.pool(mind).filter { $0.id != atom?.id }.randomElement()
        round += 1
    }
}

/// Word tiles to be tapped into a sentence. Used by the builder game and,
/// inside a sitting, as another way to recall an English sentence.
struct BuildProbe: View {
    var atom: Atom
    var answered: (Bool) -> Void
    @State private var pool: [Piece] = []
    @State private var line: [Piece] = []
    @State private var verdict: Bool?

    struct Piece: Identifiable, Equatable {
        let id: Int
        var word: String
    }

    private var words: [String] { atom.answer.split(separator: " ").map(String.init) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue)
                .font(Gallery.serif(26))
                .fixedSize(horizontal: false, vertical: true)
            flow(line, placed: true)
                .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                .padding(12)
                .background(verdict == nil ? Gallery.raised : (verdict == true ? Gallery.green.opacity(0.25) : Gallery.red.opacity(0.2)),
                            in: .rect(cornerRadius: 22))
            if verdict == false {
                Text(atom.answer).font(.headline).environment(\.layoutDirection, .leftToRight)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if verdict != nil, let why = atom.why {
                Text(why).font(.callout).foregroundStyle(Gallery.quiet)
            }
            if verdict == nil {
                flow(pool, placed: false)
            }
        }
        .padding(22)
        .onAppear {
            guard pool.isEmpty, line.isEmpty else { return }
            pool = words.enumerated().map { Piece(id: $0.offset, word: $0.element) }.shuffled()
        }
    }

    private func flow(_ pieces: [Piece], placed: Bool) -> some View {
        Flow(spacing: 8) {
            ForEach(pieces) { piece in
                Button {
                    guard verdict == nil else { return }
                    withAnimation(Gallery.snap) {
                        if placed {
                            line.removeAll { $0.id == piece.id }
                            pool.append(piece)
                        } else {
                            pool.removeAll { $0.id == piece.id }
                            line.append(piece)
                        }
                    }
                    if pool.isEmpty { check() }
                } label: {
                    Text(piece.word).font(.headline)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .foregroundStyle(placed ? Gallery.onInk : Gallery.ink)
                        .background(placed ? Gallery.ink : Gallery.raised, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func check() {
        let right = line.map(\.word) == words
        withAnimation(Gallery.snap) { verdict = right }
        answered(right)
    }
}

/// Lays children out in rows, wrapping like words in a paragraph.
struct Flow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return CGSize(width: width, height: place(subviews, in: width).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let spots = place(subviews, in: bounds.width).spots
        for (index, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + spots[index].x, y: bounds.minY + spots[index].y), proposal: .unspecified)
        }
    }

    private func place(_ subviews: Subviews, in width: CGFloat) -> (spots: [CGPoint], height: CGFloat) {
        var spots: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += row + spacing
                row = 0
            }
            spots.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            row = max(row, size.height)
        }
        return (spots, y + row)
    }
}
