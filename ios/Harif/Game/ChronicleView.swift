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
                .foregroundStyle(Gallery.accent)
            Text("הנח עד חמישה קלפים על ציר הזמן, בסדר שבו הדברים קרו. ככל שהזיכרון חזק יותר, הקלף שווה יותר. קלף שהונח לא במקומו נסדק וחוזר ללימוד.")
                .foregroundStyle(Gallery.quiet)
            Spacer()
            HStack(spacing: -28) {
                ForEach(Array(cards.sorted { $0.strength > $1.strength }.prefix(3).enumerated()), id: \.element.id) { index, card in
                    ChronicleCard(card: card)
                        .frame(width: 124, height: 172)
                        .rotationEffect(.degrees(Double(index - 1) * 9))
                        .offset(y: index == 1 ? -16 : 0)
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
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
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

/// The face of one card. The year is drawn only after the card was played.
struct ChronicleCard: View {
    var card: Chronicle.Card
    var showsYear = false
    /// After scoring: was the card in its place.
    var verdict: Bool?

    private var ink: Color { card.world == .math ? Color(hex: 0x17130E) : .white }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                Text("\(card.power)").font(Gallery.display(22))
                Spacer(minLength: 0)
                if card.cracked { Image(systemName: "bolt.fill").font(.caption2) }
                if let verdict {
                    Image(systemName: verdict ? "checkmark.circle.fill" : "xmark.circle.fill").font(.footnote)
                }
            }
            Spacer(minLength: 0)
            Text(card.title)
                .font(Gallery.serif(15, black: false))
                .lineLimit(showsYear ? 3 : 4)
                .minimumScaleFactor(0.6)
            if showsYear, let year = card.year {
                Text(year.yearLabel).font(Gallery.serif(17)).lineLimit(1).minimumScaleFactor(0.5)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(ink)
        .background(Gallery.color(of: card.world), in: .rect(cornerRadius: 14))
        .overlay {
            if verdict == false {
                RoundedRectangle(cornerRadius: 14).strokeBorder(Gallery.ink, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }
        }
        .saturation(card.cracked || verdict == false ? 0.45 : 1)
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
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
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
                            .onTapGesture { withAnimation(Gallery.snap) { _ = chain.remove(at: slot) } }
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Gallery.quiet.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                    }
                }
            }
            .frame(height: 132)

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
                HStack(spacing: 8) {
                    ForEach(run.hand.filter { card in !chain.contains { $0.id == card.id } }) { card in
                        ChronicleCard(card: card)
                            .frame(width: 108, height: 150)
                            .onTapGesture {
                                guard chain.count < 5 else { return }
                                withAnimation(Gallery.land) { chain.append(card) }
                            }
                    }
                }
                .padding(.vertical, 4)
            }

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
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    ChronicleCard(card: card, showsYear: true, verdict: result.correct[index])
                }
            }
            .frame(height: 124)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("כוח הקלפים")
                    Spacer()
                    Text("\(result.base)").bold()
                }
                ForEach(Array(result.combos.enumerated()), id: \.offset) { _, combo in
                    HStack {
                        Text(combo.name)
                        Spacer()
                        Text(combo.multiplier == 1 ? "+\(combo.bonus)" : "×\(combo.multiplier.formatted())")
                            .bold()
                            .foregroundStyle(Gallery.accent)
                    }
                }
                if !result.misplaced.isEmpty {
                    Text("\(result.misplaced.count) קלפים לא במקומם. הם נסדקו ויחזרו ללימוד.")
                        .font(.footnote)
                        .foregroundStyle(Gallery.quiet)
                }
            }
            .padding(16)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))

            Spacer(minLength: 0)
            Text("\(result.score)").font(Gallery.display(88))
            Spacer(minLength: 0)

            Button {
                withAnimation(Gallery.land) { run.proceed() }
                dealt = .now
                hand += 1
            } label: {
                Text("המשך").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.ink, text: Gallery.onInk)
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
