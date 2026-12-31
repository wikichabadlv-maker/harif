import SwiftUI

/// The game tab. Outside a run it is a lobby; inside one it is the table.
struct ChronicleView: View {
    @EnvironmentObject private var mind: Mind
    @AppStorage("chronicle.bestEra") private var bestEra = 0
    @AppStorage("chronicle.bestScore") private var bestScore = 0
    @State private var run: Chronicle.Run?
    @State private var guide = false
    @AppStorage("chronicle.runs") private var runs = 0
    /// Leaves the game for the list of games.
    var back: (() -> Void)?

    /// A run needs enough studied cards to deal a few different hands.
    private static let minimumCards = 10

    var body: some View {
        if let table = Binding($run) {
            ChronicleTable(run: table) { finished in
                bestEra = max(bestEra, finished.stage == .won ? Chronicle.Run.eras : finished.era - 1)
                bestScore = max(bestScore, finished.total)
                runs += 1
                withAnimation(Gallery.land) { run = nil }
            }
        } else {
            lobby
                .onAppear {
                    // Photograph hook: go straight to the table.
                    if Stagehand.screen == "game", Stagehand.stage >= 1 { run = Chronicle.Run(cards: mind.cards()) }
                }
        }
    }

    private var lobby: some View {
        let cards = mind.cards()
        let ready = cards.count >= Self.minimumCards
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                if let back {
                    Button(action: back) { Image(systemName: "chevron.forward").padding(6) }.buttonStyle(.glass)
                }
                Spacer()
                Button("איך משחקים") { guide = true }.buttonStyle(.glass)
            }
            .padding(.top, 8)
            Text("כרוניקה")
                .font(Gallery.display(76, light: true))
                .foregroundStyle(Gallery.ochre)
                .padding(.top, 70)
            Text("הנח עד חמישה קלפים על ציר הזמן, בסדר שבו הדברים קרו. ככל שהזיכרון חזק יותר, הקלף שווה יותר. קלף שהונח לא במקומו נסדק וחוזר ללימוד.")
                .foregroundStyle(Gallery.quiet)
            Spacer()
            HStack(spacing: -34) {
                ForEach(Array(cards.sorted { $0.strength > $1.strength }.prefix(5).enumerated()), id: \.element.id) { index, card in
                    ChronicleCard(card: card)
                        .frame(width: 112, height: 160)
                        .rotationEffect(.degrees(Double(index - 2) * 8), anchor: .bottom)
                        .offset(y: abs(Double(index - 2)) * 10)
                        .zIndex(Double(index))
                        .shadow(color: .black.opacity(0.3), radius: 14, y: 10)
                }
            }
            .frame(maxWidth: .infinity)
            Spacer()
            HStack {
                Text(bestEra > 0 ? "שיא: עידן \(bestEra) · \(bestScore) נק׳ · \(runs) ריצות" : "עוד לא שיחקת")
                Spacer()
                Text("\(cards.count) קלפים")
            }
            .font(.subheadline)
            .foregroundStyle(Gallery.quiet)
            Button {
                withAnimation(Gallery.land) { run = Chronicle.Run(cards: cards) }
            } label: {
                Text(ready ? "ריצה חדשה" : "עוד \(Self.minimumCards - cards.count) פריטים עם תאריך ונפתח")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .prominent(Gallery.accent, text: Gallery.onAccent)
            .disabled(!ready)
        }
        .padding(22)
        .padding(.bottom, 70)
        .foregroundStyle(.white)
        .background {
            ZStack {
                Color(hex: 0x100D09)
                if Juice.has("game-table") { Image("game-table").resizable().scaledToFill() }
                LinearGradient(colors: [.black.opacity(0.35), .black.opacity(0.1), .black.opacity(0.6)],
                               startPoint: .top, endPoint: .bottom)
            }
            .ignoresSafeArea()
        }
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $guide) { ChronicleGuide() }
    }
}

/// The rules on one sheet: the turn, the combinations, the bet, the twists.
struct ChronicleGuide: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("איך משחקים").font(Gallery.display(44)).padding(.top, 24)
                part("המהלך", [
                    ("ריצה", "שמונה עידנים. בכל עידן יעד נקודות, שלוש ידיים ושתי החלפות."),
                    ("יד", "בוחרים עד חמישה קלפים ומניחים אותם לפי סדר הזמן. השנים מוסתרות עד שמניחים."),
                    ("כוח", "המספר על הקלף הוא חוזק הזיכרון שלך כרגע. מה שחזרת עליו שווה יותר."),
                    ("ליטוש", "קלף שהונח במקומו מתחזק ב־4 עד סוף הריצה. קלף שהונח לא במקומו נסדק, שווה חצי, וחוזר ללימוד."),
                ])
                part("צירופים", [
                    ("אותה מאה", "שלושה קלפים ויותר מאותה מאה: פי 2."),
                    ("דור אחד", "כל השרשרת בתוך 25 שנה: פי 1.5."),
                    ("חוט משותף", "שני קלפים עם אותו אדם, מקום או נושא: 30 נקודות לכל קלף נוסף."),
                    ("סיבה ותוצאה", "אירוע שהוביל לאירוע אחר, בסדר הנכון: 80 נקודות."),
                    ("שרשרת מושלמת", "חמישה קלפים, כולם במקומם: 50 נקודות."),
                ])
                part("ההימור", [
                    ("בטוח", "לפני ההנחה אפשר להכריז שאתה בטוח. כל הקלפים במקומם: פי 2. טעות אחת: אפס על כל היד."),
                ])
                part("בין העידנים", [
                    ("שרידים", "קונים במטבעות. כל שריד מטה את הניקוד לכיוון אחר, ולכן כל ריצה נראית אחרת."),
                    ("איחוי", "שני מטבעות מאחים את כל הקלפים הסדוקים."),
                    ("עידן שלישי, שישי", "עידן קשה עם טוויסט: ערפל (בלי החלפות), שעון (40 שניות ליד) או מראה (מהמאוחר למוקדם)."),
                ])
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 40)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
    }

    private func part(_ title: String, _ rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(Gallery.serif(22))
            ForEach(rows.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 2) {
                    Text(rows[index].0).font(.subheadline.bold())
                    Text(rows[index].1).font(.subheadline).foregroundStyle(Gallery.quiet)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 24))
    }
}

/// The face of one card: cream paper, a band in the colour of its world, a
/// wax seal with its power. The year is drawn only after the card was played.
struct ChronicleCard: View {
    var card: Chronicle.Card
    var showsYear = false
    /// After scoring: was the card in its place.
    var verdict: Bool?

    private var tint: Color { Gallery.color(of: card.world) }
    private let paper = Color(hex: 0xF6F0E2)
    private let ink = Color(hex: 0x17130E)

    private var symbol: String {
        switch card.world {
        case .history: "building.columns.fill"
        case .chabad: "flame.fill"
        case .english: "text.bubble.fill"
        case .math: "function"
        case .ux: "person.and.background.dotted"
        case .studio: "pencil.and.ruler.fill"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [tint, tint.opacity(0.72)], startPoint: .top, endPoint: .bottom)
                Image(systemName: symbol)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white.opacity(0.28))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(6)
                Text("\(card.power)")
                    .font(Gallery.display(17))
                    .foregroundStyle(ink)
                    .frame(width: 34, height: 34)
                    .background(Gallery.ochre, in: .circle)
                    .overlay { Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5) }
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    .padding(5)
                if card.polish > 0 {
                    Image(systemName: "sparkles").font(.caption2.bold()).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .topTrailing).padding(6)
                }
            }
            .frame(maxHeight: .infinity)
            VStack(spacing: 1) {
                Text(card.title)
                    .font(Gallery.serif(13, black: false))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.55)
                if showsYear, let year = card.year {
                    Text(year.yearLabel).font(Gallery.display(15)).lineLimit(1).minimumScaleFactor(0.5)
                        .foregroundStyle(verdict == false ? Gallery.red : tint)
                }
            }
            .padding(.horizontal, 5).padding(.vertical, 5)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(ink)
            .background(paper)
        }
        .clipShape(.rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(paper, lineWidth: 2.5) }
        .overlay(alignment: .center) {
            if card.cracked || verdict == false {
                Image(systemName: "bolt.fill").font(.title).foregroundStyle(.white.opacity(0.85))
                    .shadow(radius: 3)
            }
        }
        .overlay(alignment: .topTrailing) {
            if let verdict {
                Image(systemName: verdict ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.title3).foregroundStyle(.white, verdict ? Gallery.green : Gallery.red)
                    .offset(x: 5, y: -5)
            }
        }
        .saturation(card.cracked || verdict == false ? 0.35 : 1)
        .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
    }
}

/// The back of a card, shown before it is turned.
struct CardBack: View {
    var body: some View {
        Group {
            if Juice.has("game-back") {
                Image("game-back").resizable().scaledToFill()
            } else {
                ZStack {
                    Color(hex: 0x1F3F8F)
                    Image(systemName: "hourglass").font(.title).foregroundStyle(Gallery.ochre)
                }
            }
        }
        .clipShape(.rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: 0xF6F0E2), lineWidth: 2.5) }
        .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
    }
}

/// A chain just played, turned over card by card, with the score running up.
struct ScoreReveal: View {
    var result: Chronicle.Result
    var cards: [Chronicle.Card]
    var reached: Bool
    var proceed: () -> Void
    @State private var turned = 0
    @State private var combos = 0
    @State private var total = 0
    @State private var done = false

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    ZStack {
                        if index < turned {
                            ChronicleCard(card: card, showsYear: true, verdict: result.correct[index])
                        } else {
                            CardBack()
                        }
                    }
                    .rotation3DEffect(.degrees(index < turned ? 0 : 180), axis: (x: 0, y: 1, z: 0))
                    .offset(y: index < turned && result.correct[index] ? -6 : 0)
                }
            }
            .frame(height: 150)
            .environment(\.layoutDirection, .rightToLeft)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(result.combos.prefix(combos).enumerated()), id: \.offset) { _, combo in
                    HStack {
                        Image(systemName: combo.multiplier == 0 ? "flame" : "sparkles")
                        Text(combo.name)
                        Spacer()
                        Text(combo.multiplier == 1 ? "+\(combo.bonus)" : "×\(combo.multiplier.formatted())")
                            .font(Gallery.display(20))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .foregroundStyle(Color(hex: 0x17130E))
                    .background(combo.multiplier == 0 ? Gallery.red.opacity(0.85) : Gallery.ochre, in: .capsule)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
                if done, !result.misplaced.isEmpty {
                    Text("\(result.misplaced.count) קלפים לא במקומם. הם נסדקו ויחזרו ללימוד.")
                        .font(.footnote).opacity(0.75)
                }
            }

            Spacer(minLength: 0)
            CountUp(value: total, font: Gallery.display(96))
                .scaleEffect(done ? 1 : 0.86)
                .foregroundStyle(done && reached ? Gallery.ochre : .white)
            if done, reached {
                Text("היעד הושג").font(Gallery.serif(22)).foregroundStyle(Gallery.ochre)
                    .transition(.scale.combined(with: .opacity))
            }
            Spacer(minLength: 0)

            Button(action: proceed) {
                Text("המשך").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.ochre, text: Color(hex: 0x17130E))
            .opacity(done ? 1 : 0)
            .disabled(!done)
        }
        .overlay { if done, reached { Confetti() } }
        .task {
            var running = 0
            for index in cards.indices {
                try? await Task.sleep(for: .milliseconds(380))
                withAnimation(.spring(duration: 0.45, bounce: 0.3)) { turned = index + 1 }
                if result.correct[index] {
                    running += cards[index].power
                    total = min(running, max(result.base, 0))
                    Juice.tap(.light)
                } else {
                    Juice.failure()
                }
            }
            total = result.base
            for index in result.combos.indices {
                try? await Task.sleep(for: .milliseconds(420))
                withAnimation(.spring(duration: 0.4, bounce: 0.45)) { combos = index + 1 }
                Juice.tap(.medium)
            }
            try? await Task.sleep(for: .milliseconds(350))
            total = result.score
            withAnimation(.spring(duration: 0.5, bounce: 0.5)) { done = true }
            if reached { Juice.success() }
        }
    }
}

/// The table of a run in progress.
struct ChronicleTable: View {
    @Binding var run: Chronicle.Run
    var end: (Chronicle.Run) -> Void
    @EnvironmentObject private var mind: Mind
    @State private var chain: [Chronicle.Card] = []
    @State private var dealt = Date.now
    @State private var hand = 0
    /// The bet: double if all in place, nothing if not.
    @State private var sure = false
    @Namespace private var table

    /// What can be told about the laid chain without giving any year away.
    private var hints: [String] {
        var count: [String: Int] = [:]
        for card in chain { for tag in Set(card.tags) where !tag.hasPrefix("cause:") { count[tag, default: 0] += 1 } }
        return count.filter { $0.value >= 2 }.keys.sorted().map { "חוט משותף: \($0)" }
    }

    var body: some View {
        VStack(spacing: 14) {
            header
            switch run.stage {
            case .playing:
                playing
            case .scored(let result, let cards):
                scored(result, cards)
            case .shop(let offers):
                shop(offers)
            case .won, .lost:
                ending
            }
        }
        .padding(16)
        .padding(.bottom, 70)
        .foregroundStyle(.white)
        .background {
            // The table is always night, whatever the phone is set to.
            ZStack {
                Color(hex: 0x100D09)
                if Juice.has("game-table") {
                    Image("game-table").resizable().scaledToFill().opacity(0.9)
                }
                LinearGradient(colors: [.black.opacity(0.55), .black.opacity(0.15), .black.opacity(0.6)],
                               startPoint: .top, endPoint: .bottom)
            }
            .ignoresSafeArea()
        }
        .environment(\.colorScheme, .dark)
        .onAppear {
            // Photograph hook: lay a few cards, and at stage 3 play them.
            guard Stagehand.screen == "game", Stagehand.stage >= 2 else { return }
            chain = Array(run.hand.prefix(4)).sorted { ($0.year ?? 0) < ($1.year ?? 0) }
            if Stagehand.stage >= 3 {
                chain.swapAt(1, 2)
                play()
            }
        }
        .task(id: hand) {
            // The clock twist plays whatever is on the timeline when time is up.
            guard run.twist == .clock, run.stage == .playing else { return }
            try? await Task.sleep(for: .seconds(Chronicle.Run.clockSeconds))
            if !Task.isCancelled, run.stage == .playing { play() }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("עידן \(run.era)").font(Gallery.serif(24))
                Text("מתוך \(Chronicle.Run.eras)").font(.footnote).foregroundStyle(Gallery.quiet)
                Spacer()
                Label("\(run.coins)", systemImage: "circle.hexagongrid.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Gallery.ochre)
                Button { end(run) } label: { Image(systemName: "xmark").padding(4) }
                    .buttonStyle(.glass)
            }
            ProgressView(value: Double(min(run.eraScore, run.target)), total: Double(run.target))
                .tint(Gallery.accent)
            HStack {
                Text("\(run.eraScore) מתוך \(run.target)").bold()
                Spacer()
                Text("ידיים: \(run.handsLeft) · החלפות: \(run.swapsLeft)").foregroundStyle(Gallery.quiet)
            }
            .font(.footnote)
            .contentTransition(.numericText())
            if let twist = run.twist {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text("\(twist.title): \(twist.detail)")
                    if twist == .clock, run.stage == .playing {
                        Spacer()
                        Text(dealt.addingTimeInterval(Double(Chronicle.Run.clockSeconds)), style: .timer)
                            .monospacedDigit()
                    }
                }
                .font(.footnote.bold())
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.red.opacity(0.15), in: .capsule)
            }
            if !run.rules.relics.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(run.rules.relics, id: \.self) { relic in
                            Text(relic.title)
                                .font(.caption.bold())
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .glassEffect(.regular, in: .capsule)
                        }
                    }
                }
            }
        }
    }

    // MARK: Playing

    private var playing: some View {
        VStack(spacing: 12) {
            HStack {
                Text(run.twist == .mirror ? "מאוחר" : "מוקדם")
                Rectangle().frame(height: 2).opacity(0.25)
                Text(run.twist == .mirror ? "מוקדם" : "מאוחר")
            }
            .font(.caption.bold())
            .foregroundStyle(Gallery.quiet)

            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { slot in
                    if chain.indices.contains(slot) {
                        ChronicleCard(card: chain[slot])
                            .matchedGeometryEffect(id: chain[slot].id, in: table)
                            .onTapGesture {
                                Juice.tap(.soft)
                                withAnimation(Gallery.land) { _ = chain.remove(at: slot) }
                            }
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.white.opacity(0.06))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                            }
                            .overlay { Text("\(slot + 1)").font(Gallery.display(22)).opacity(0.3) }
                    }
                }
            }
            .frame(height: 150)

            Spacer(minLength: 0)
            if chain.isEmpty {
                Text("הקש על קלף כדי להניח אותו על הציר")
                    .font(.footnote).foregroundStyle(Gallery.quiet)
            } else {
                VStack(spacing: 6) {
                    Text("\(chain.reduce(0) { $0 + $1.power } * (sure ? 2 : 1))")
                        .font(Gallery.display(46))
                        .foregroundStyle(sure ? Gallery.ochre : Gallery.ink)
                        .contentTransition(.numericText())
                    Text(sure ? "כוח על הציר, מוכפל אם הכול במקום" : "כוח על הציר, לפני צירופים")
                        .font(.caption).foregroundStyle(Gallery.quiet)
                    ForEach(hints, id: \.self) { hint in
                        Text(hint).font(.caption.bold())
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Gallery.accent.opacity(0.18), in: .capsule)
                    }
                }
            }
            Spacer(minLength: 0)

            Text("היד שלך").font(.caption.bold()).foregroundStyle(Gallery.quiet)
                .frame(maxWidth: .infinity, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                let held = run.hand.filter { card in !chain.contains { $0.id == card.id } }
                HStack(spacing: -14) {
                    ForEach(Array(held.enumerated()), id: \.element.id) { index, card in
                        // The hand is held as a fan.
                        let lean = Double(index) - Double(held.count - 1) / 2
                        ChronicleCard(card: card)
                            .matchedGeometryEffect(id: card.id, in: table)
                            .frame(width: 104, height: 152)
                            .rotationEffect(.degrees(lean * 3), anchor: .bottom)
                            .offset(y: abs(lean) * 5)
                            .zIndex(Double(index))
                            .onTapGesture {
                                guard chain.count < 5 else { return }
                                Juice.tap(.light)
                                withAnimation(Gallery.land) { chain.append(card) }
                            }
                            .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollClipDisabled()

            HStack(spacing: 12) {
                Button {
                    withAnimation(Gallery.land) {
                        run.swap(chain)
                        chain = []
                    }
                } label: {
                    Text("החלף").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
                .disabled(chain.isEmpty || run.swapsLeft == 0)

                Button {
                    withAnimation(Gallery.snap) { sure.toggle() }
                } label: {
                    Label("בטוח", systemImage: sure ? "flame.fill" : "flame").padding(.vertical, 6)
                }
                .buttonStyle(.glass)
                .tint(sure ? Gallery.ochre : nil)
                .disabled(chain.count < 2)

                Button(action: play) {
                    Text("הנח על הציר").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.accent, text: Gallery.onAccent)
                .disabled(chain.count < 2)
            }
            .font(.headline)
        }
    }

    /// Scores the chain and tells the memory engine how each card went.
    private func play() {
        let laid = chain
        let seconds = Date.now.timeIntervalSince(dealt) / Double(max(laid.count, 1))
        let bet = sure
        let played = withAnimation(Gallery.land) { run.play(laid, sure: bet) }
        chain = []
        sure = false
        // A chain of two or more is real evidence about order; one card is not.
        guard played.chain.count >= 2 else { return }
        for (index, card) in played.chain.enumerated() {
            mind.answer(card.id, correct: played.result.correct[index], latency: seconds,
                        probe: .place, inGame: true)
        }
    }

    // MARK: Scored

    private func scored(_ result: Chronicle.Result, _ cards: [Chronicle.Card]) -> some View {
        ScoreReveal(result: result, cards: cards, reached: run.eraScore >= run.target) {
            withAnimation(Gallery.land) { run.proceed() }
            dealt = .now
            hand += 1
        }
    }

    // MARK: Shop

    private func shop(_ offers: [Chronicle.Relic]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("העידן נכבש").font(Gallery.display(52))
            Text("בחר שריד שילווה אותך עד סוף הריצה.").foregroundStyle(Gallery.quiet)
            ForEach(offers, id: \.self) { relic in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(relic.title).font(Gallery.serif(20))
                        Text(relic.detail).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                    Spacer()
                    Button("\(Chronicle.Run.relicPrice)") { withAnimation(Gallery.snap) { run.buy(relic) } }
                        .prominent(Gallery.ochre, text: Color(hex: 0x17130E))
                        .disabled(run.coins < Chronicle.Run.relicPrice)
                }
                .padding(16)
                .background(Gallery.raised, in: .rect(cornerRadius: 22))
            }
            if run.crackedCount > 0 {
                Button {
                    withAnimation(Gallery.snap) { run.repair() }
                } label: {
                    Text("לאחות \(run.crackedCount) קלפים סדוקים · \(Chronicle.Run.repairPrice)")
                        .frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.glass)
                .disabled(run.coins < Chronicle.Run.repairPrice)
            }
            Spacer(minLength: 0)
            Button {
                withAnimation(Gallery.land) { run.nextEra() }
                dealt = .now
                hand += 1
            } label: {
                Text("לעידן הבא").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.ink, text: Gallery.onInk)
        }
    }

    // MARK: Ending

    private var ending: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(run.stage == .won ? "ניצחת את הזמן" : "הריצה נגמרה")
                .font(Gallery.display(52))
            Text("הגעת לעידן \(run.era) עם \(run.total) נקודות.")
            if !run.missed.isEmpty {
                Text("אלה התבלבלו לך, והם יחכו לך בסשן הבא:")
                    .foregroundStyle(Gallery.quiet)
                    .padding(.top, 6)
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(run.missed, id: \.self) { id in
                            if let atom = mind.atom(id) {
                                HStack {
                                    Text(atom.title ?? atom.cue)
                                    Spacer()
                                    if let year = atom.year { Text(year.yearLabel).bold() }
                                }
                                .padding(12)
                                .background(Gallery.raised, in: .rect(cornerRadius: 16))
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
            Button { end(run) } label: {
                Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.accent, text: Gallery.onAccent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
