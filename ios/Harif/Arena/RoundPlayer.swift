import SwiftUI

/// One round, from the cold hearing to the learner's own answer.
struct RoundPlayer: View {
    enum Step: Int, CaseIterable {
        case cold, rescue, ear, phrases, captions, board, hot, duel, end
        var name: String {
            switch self {
            case .cold: "צפייה קרה"
            case .rescue: "המקומות שאבדו"
            case .ear: "אימון אוזן"
            case .phrases: "ביטויים"
            case .captions: "כתוביות חסרות"
            case .board: "מי טען מה"
            case .hot: "צפייה חמה"
            case .duel: "התור שלך"
            case .end: "סיום"
            }
        }
    }

    var debate: Arena.Debate
    var round: Arena.Round

    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var reel = Reel()
    @State private var step = Step.cold
    @State private var first: Understanding
    @State private var last: Understanding
    @State private var caught: [String: Bool] = [:]

    init(debate: Arena.Debate, round: Arena.Round) {
        self.debate = debate
        self.round = round
        _first = State(initialValue: Understanding(seconds: round.seconds))
        _last = State(initialValue: Understanding(seconds: round.seconds))
        if Stagehand.screen == "arena", Stagehand.stage >= 10 {
            _step = State(initialValue: Step(rawValue: Stagehand.stage % 10) ?? .cold)
            var cold = Understanding(seconds: round.seconds), hot = cold
            for index in cold.samples.indices {
                let t = Double(index)
                cold.samples[index] = sin(t / 19) + sin(t / 7) > 0.7
                hot.samples[index] = sin(t / 23) + 0.5 * sin(t / 9) > -1.05
            }
            _first = State(initialValue: cold)
            _last = State(initialValue: hot)
        }
    }

    private var spans: [(Double, Double)] { round.lines.map { ($0.t[0], $0.t[1]) } }

    var body: some View {
        VStack(spacing: 0) {
            bar
            content
                .id(step)
                .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                                           removal: .move(edge: .trailing).combined(with: .opacity)))
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
        .asksForSound(reel)
        .onDisappear { reel.close() }
    }

    private var bar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass)
                    .accessibilityLabel("יציאה מהסיבוב")
                HStack(spacing: 4) {
                    ForEach(Step.allCases.dropLast(), id: \.rawValue) { item in
                        Capsule().fill(item.rawValue < step.rawValue ? Gallery.green : (item == step ? Gallery.coral : Gallery.quiet.opacity(0.25)))
                            .frame(height: 7)
                    }
                }
                .animation(Gallery.land, value: step)
                Menu {
                    ForEach(Step.allCases.dropLast(), id: \.rawValue) { item in
                        Button(item.name) { go(item) }
                    }
                } label: { Image(systemName: "list.bullet").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass)
                    .accessibilityLabel("מעבר לשלב אחר")
            }
            if step != .end {
                Text(step.name).font(.footnote.weight(.heavy)).foregroundStyle(Gallery.quiet)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .cold: HearingStep(debate: debate, round: round, reel: reel, felt: $first, before: nil, next: forward)
        case .rescue: RescueStep(debate: debate, round: round, reel: reel, felt: first, next: forward)
        case .ear: EarStep(round: round, reel: reel, next: forward)
        case .phrases: PhraseStep(debate: debate, round: round, reel: reel, next: forward)
        case .captions: CaptionStep(debate: debate, round: round, reel: reel, caught: $caught, next: forward)
        case .board: BoardStep(debate: debate, round: round, reel: reel, next: forward)
        case .hot: HearingStep(debate: debate, round: round, reel: reel, felt: $last, before: first, next: forward)
        case .duel: DuelStep(debate: debate, round: round, reel: reel, next: forward)
        case .end: ArenaRoundEnd(round: round, first: first, last: last, from: first.share(in: spans), to: last.share(in: spans), caught: caught) { dismiss() }
        }
    }

    private func forward() { go(Step(rawValue: step.rawValue + 1) ?? .end) }

    private func go(_ next: Step) {
        reel.pause()
        Juice.tap()
        withAnimation(Gallery.land) { step = next }
        if next == .end { save() }
    }

    private func save() {
        // A hearing that was skipped says nothing, and is not written down.
        let heard = last.samples.compactMap { $0 }.count > last.samples.count / 2
        let cold = first.samples.compactMap { $0 }.count > first.samples.count / 2
        let after = last.share(in: spans)
        let again = ArenaProgress.shared.marks[round.id] != nil
        if heard { ArenaProgress.shared.finish(round.id, first: cold ? first.share(in: spans) : after, last: after) }
        guard Stagehand.screen != "arena" else { return }
        for (id, right) in caught where mind.atom(id) != nil {
            _ = mind.answer(id, correct: right, latency: mind.personal.medianLatency[.recognize] ?? 5, probe: .recognize, inGame: again)
        }
    }
}

// MARK: Hearing

/// The whole round, with no words on the screen. A finger stays down while it
/// makes sense and lifts when it does not, and so the ear draws its own map.
struct HearingStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    @Binding var felt: Understanding
    var before: Understanding?
    var next: () -> Void

    enum Phase { case ready, playing, asking, done }

    @State private var phase = Phase.ready
    @State private var holding = false
    @State private var pressed: Date?
    @State private var question = 0
    @State private var picked: Int?
    @State private var order: [Int] = []
    @State private var right = 0

    private var spans: [(Double, Double)] { round.lines.map { ($0.t[0], $0.t[1]) } }
    private var hot: Bool { before != nil }

    var body: some View {
        VStack(spacing: 0) {
            StageScene(debate: debate, who: reel.time > 0 && phase != .ready ? round.line(at: reel.time).map { round.lines[$0].who } : nil,
                       level: reel.level)
                .clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 12)
            switch phase {
            case .ready: intro
            case .playing: listening
            case .asking: asking
            case .done: result
            }
        }
        .onAppear {
            order = round.gist.options.indices.shuffled()
            guard Stagehand.screen == "arena" else { return }
            if Stagehand.demo { phase = .done } else if UserDefaults.standard.integer(forKey: "part") == 1 { phase = .playing; holding = true; reel.pose(at: 21) }
        }
        .onChange(of: reel.time) { if phase == .playing { felt.mark(reel.time, holding) } }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(hot ? "אותו קטע, אוזן אחרת" : round.ask).font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
                    Text(hot ? "בלי טקסט ובלי עצירות. החזק את הכפתור כל עוד אתה מבין, ובסוף נשווה לפעם הראשונה."
                             : "הקשב לכל הסיבוב פעם אחת, בלי טקסט. החזק את הכפתור כל עוד אתה מבין, והרם את האצבע ברגע שאתה מאבד אותם. לאבד זה בסדר: משם נבנה השיעור.")
                        .font(.body).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                    if !hot {
                        ForEach(debate.speakers.filter { speaker in round.lines.contains { $0.who == speaker.id } }) { speaker in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(speaker.name).font(.subheadline.weight(.bold))
                                Text(speaker.he).font(.footnote).foregroundStyle(Gallery.quiet)
                            }
                        }
                    }
                }
                .padding(20)
            }
            CourseButton(title: "להאזין, \(Int(round.seconds)) שניות") { begin() }
        }
    }

    private var listening: some View {
        VStack(spacing: 14) {
            UnderstandingCurve(first: felt)
                .frame(height: 70).padding(.horizontal, 20).padding(.top, 14)
                .overlay(alignment: .bottomLeading) {
                    GeometryReader { box in
                        Capsule().fill(Gallery.ink).frame(width: 3)
                            .offset(x: 20 + (box.size.width - 40) * min(1, reel.time / max(1, round.seconds)))
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
            Spacer(minLength: 0)
            ZStack {
                Circle().fill(Gallery.green.opacity(0.18)).frame(width: 190, height: 190)
                    .scaleEffect(holding ? 1.12 + reel.level * 0.16 : 0.9)
                Circle().fill(holding ? Gallery.green : Gallery.raised).frame(width: 158, height: 158)
                    .overlay { Circle().strokeBorder(holding ? .clear : Gallery.coral, lineWidth: 4) }
                VStack(spacing: 4) {
                    Image(systemName: holding ? "ear.fill" : "ear").font(.system(size: 38, weight: .bold))
                    Text(holding ? "מבין" : "איבדתי").font(.headline)
                }
                .foregroundStyle(holding ? .white : Gallery.ink)
            }
            .animation(Gallery.snap, value: holding)
            .contentShape(.circle)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard pressed == nil else { return }
                    pressed = .now
                    // A second short touch lets go of a hold that was locked.
                    holding.toggle()
                    Juice.tap(holding ? .medium : .light)
                }
                .onEnded { _ in
                    let short = pressed.map { Date.now.timeIntervalSince($0) < 0.28 } ?? false
                    pressed = nil
                    if !short, holding { holding = false }
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(holding ? "מסומן: מבין" : "מסומן: איבדתי")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { holding.toggle() }
            Text("החזקה ארוכה, או נגיעה קצרה שנועלת").font(.footnote).foregroundStyle(Gallery.quiet)
            Spacer(minLength: 0)
            Button(reel.playing ? "השהיה" : "המשך") { reel.playing ? reel.pause() : reel.resume() }
                .buttonStyle(.glass).padding(.bottom, 16)
        }
    }

    private var asking: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if hot {
                    let check = round.checks[min(question, round.checks.count - 1)]
                    Text("נכון, או לא נאמר?").font(Gallery.serif(26))
                    HStack {
                        Text("משפט \(question + 1) מתוך \(round.checks.count)").font(.footnote.weight(.bold)).foregroundStyle(Gallery.quiet)
                        Spacer()
                        Button { reel.play(round.clips, from: check.say[0], to: check.say[1]) } label: { Label("שוב", systemImage: "speaker.wave.2.fill") }
                            .buttonStyle(.glass)
                    }
                    HStack(spacing: 10) {
                        answer("נכון", 1, good: check.ok)
                        answer("לא נכון", 0, good: !check.ok)
                    }
                    if picked != nil {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(check.en).font(.body.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                            Text(check.why).font(.callout)
                        }
                        .padding(16).background(Gallery.raised, in: .rect(cornerRadius: 20))
                        CourseButton(action: following).padding(.horizontal, -20)
                    }
                } else {
                    Text(round.gist.q).font(Gallery.serif(26)).fixedSize(horizontal: false, vertical: true)
                    ForEach(order, id: \.self) { index in
                        answer(round.gist.options[index], index, good: index == round.gist.right)
                    }
                    if picked != nil { CourseButton(title: "לראות את המפה", action: following).padding(.horizontal, -20) }
                }
            }
            .padding(20)
        }
    }

    private func answer(_ text: String, _ index: Int, good: Bool) -> some View {
        Button {
            guard picked == nil else { return }
            withAnimation(Gallery.land) { picked = index }
            if good { right += 1; Juice.success(); Sound.play(.coin) } else { Juice.failure() }
        } label: {
            HStack {
                Text(text).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if picked != nil, good || picked == index { Image(systemName: good ? "checkmark.circle.fill" : "xmark.circle.fill") }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(picked != nil && good ? .white : Gallery.ink)
            .background(picked != nil && good ? Gallery.green : Gallery.raised, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(picked == index && !good ? Gallery.red : .clear, lineWidth: 2.5) }
        }
        .buttonStyle(Press())
    }

    private var result: some View {
        let now = felt.share(in: spans)
        let then = before?.share(in: spans)
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        CountUp(value: Int((now * 100).rounded()), font: Gallery.display(84))
                            .foregroundStyle(hot ? Gallery.green : Gallery.coral)
                        Text(then.map { "אחוז הבנה. בפעם הראשונה: \(Int(($0 * 100).rounded()))" } ?? "אחוז הבנה, בשמיעה ראשונה")
                            .font(.headline).foregroundStyle(Gallery.quiet)
                    }
                    UnderstandingCurve(first: before ?? felt, last: hot ? felt : nil).frame(height: 120)
                        .padding(14).background(Gallery.raised, in: .rect(cornerRadius: 24))
                    Text(hot ? "הקו הירוק הוא עכשיו. הכתום הוא ההתחלה. ענית נכון על \(right) מתוך \(round.checks.count) משפטים ששמעת בלי לקרוא."
                             : "כל ירידה בקו היא מקום שבו הצלילים רצו מהר מהאוזן. עכשיו נחזור בדיוק לשם.")
                        .font(.body).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            CourseButton(title: hot ? "עכשיו תורך לדבר" : "להציל את מה שאבד", action: next)
        }
    }

    private func begin() {
        felt = Understanding(seconds: round.seconds)
        withAnimation(Gallery.land) { phase = .playing }
        reel.play(round.audio) {
            holding = false
            withAnimation(Gallery.land) { phase = .asking }
            if hot { sayCheck() }
        }
    }

    private func sayCheck() {
        guard round.checks.indices.contains(question) else { return }
        let say = round.checks[question].say
        reel.play(round.clips, from: say[0], to: say[1])
    }

    private func following() {
        picked = nil
        if hot, question + 1 < round.checks.count {
            question += 1
            sayCheck()
        } else {
            reel.pause()
            withAnimation(Gallery.land) { phase = .done }
        }
    }
}

// MARK: The lost places

/// The sentences at which the finger was lifted, one at a time: heard again,
/// slower, then with its words, then with its meaning. Each help is asked for.
struct RescueStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    var felt: Understanding
    var next: () -> Void

    @State private var lost: [ArenaBit] = []
    @State private var index = 0
    @State private var help = 0

    var body: some View {
        VStack(spacing: 0) {
            if lost.indices.contains(index) {
                let bit = lost[index]
                let line = round.lines[bit.line]
                StageScene(debate: debate, who: line.who, level: reel.level, height: 210)
                    .clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 12)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("כאן זה אבד · \(index + 1) מתוך \(lost.count)").font(.footnote.weight(.heavy)).foregroundStyle(Gallery.coral)
                        words(bit, line)
                        if help >= 3 {
                            Text(line.he).font(.body).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Gallery.raised, in: .rect(cornerRadius: 20))
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        HStack(spacing: 10) {
                            listen("בקצב שלהם", "hare.fill", 1, bit)
                            listen("לאט", "tortoise.fill", 0.68, bit)
                        }
                        if help < 3 {
                            Button { withAnimation(Gallery.land) { help += 1 }; Juice.tap() } label: {
                                Label(["רמז: המילים הארוכות", "כל המילים", "מה זה אומר"][help], systemImage: "lightbulb.fill")
                                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                            }
                            .buttonStyle(.glass)
                        }
                    }
                    .padding(20)
                }
                CourseButton(title: index + 1 < lost.count ? "תפסתי, הבא" : "תפסתי, הלאה") { forward() }
            }
        }
        .onAppear {
            lost = pick()
            if Stagehand.screen == "arena" { help = Stagehand.demo ? 3 : 1; return }
            play(1)
        }
    }

    /// The sentences that were followed least, in their order; when nothing was lost, the densest ones.
    private func pick() -> [ArenaBit] {
        let all = round.bits.filter { $0.words.count >= 5 }
        let scored = all.map { bit in (bit, felt.share(in: [(bit.start, bit.end)])) }
        let low = scored.filter { $0.1 < 0.6 }.sorted { $0.1 < $1.1 }.prefix(5).map(\.0)
        let pool = low.isEmpty ? Array(all.sorted { pace($0) > pace($1) }.prefix(3)) : Array(low)
        return pool.sorted { $0.start < $1.start }
    }

    private func pace(_ bit: ArenaBit) -> Double { Double(bit.words.count) / max(0.2, bit.end - bit.start) }

    private func words(_ bit: ArenaBit, _ line: Arena.Line) -> some View {
        let all = line.words
        let part = Arena.Line(who: line.who, en: bit.text, he: "", t: [bit.start, bit.end], w: Array(line.w[bit.words]))
        let hidden: Set<Int> = help >= 2 ? [] : Set(bit.words.filter { help == 0 || all[$0].filter(\.isLetter).count < 5 }.map { $0 - bit.words.lowerBound })
        return RunningLine(line: part, time: reel.time, covered: hidden, font: .title2.weight(.bold))
            .padding(18).background(Gallery.raised, in: .rect(cornerRadius: 24))
            .accessibilityLabel(help >= 2 ? bit.text : "המשפט מוסתר. אפשר לבקש רמז")
    }

    private func listen(_ title: String, _ symbol: String, _ rate: Float, _ bit: ArenaBit) -> some View {
        Button { play(rate) } label: {
            Label(title, systemImage: symbol).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(Gallery.coral.opacity(0.18), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(Press())
    }

    private func play(_ rate: Float) {
        guard lost.indices.contains(index) else { return }
        reel.play(round.audio, from: max(0, lost[index].start - 0.08), to: lost[index].end + 0.15, rate: rate)
    }

    private func forward() {
        guard index + 1 < lost.count else { return next() }
        withAnimation(Gallery.land) { index += 1; help = 0 }
        play(1)
    }
}

// MARK: The ear

/// What is written and what is heard are two things. A sentence at full speed,
/// three ways it could be written, and then the sound laid bare.
struct EarStep: View {
    var round: Arena.Round
    @ObservedObject var reel: Reel
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var index = 0
    @State private var order: [Int] = [0, 1, 2]
    @State private var picked: Int?
    @State private var melted = false

    var body: some View {
        let ear = round.ears[min(index, round.ears.count - 1)]
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("מה נאמר כאן באמת?").font(Gallery.serif(28))
                    wave(ear)
                    HStack(spacing: 10) {
                        button("מהבמה", "hare.fill") { fast(ear) }
                        button("הגייה ברורה", "text.magnifyingglass") { reel.play(round.clips, from: ear.clear[0], to: ear.clear[1]) }
                            .opacity(picked == nil ? 0.35 : 1).disabled(picked == nil)
                    }
                    ForEach(order.filter { ear.options.indices.contains($0) }, id: \.self) { option in
                        choice(ear.options[option], option)
                    }
                    if picked != nil {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("כך זה נשמע").font(.caption.weight(.heavy)).opacity(0.85)
                            Text(ear.heard).font(Gallery.display(44)).lineLimit(1).minimumScaleFactor(0.5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                                .blur(radius: melted ? 0 : 9).scaleEffect(x: melted ? 1 : 1.5, anchor: .leading)
                            Text(ear.note).font(.body).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(.white)
                        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Gallery.violet, in: .rect(cornerRadius: 26))
                    }
                }
                .padding(20)
            }
            CourseButton(title: index + 1 < round.ears.count ? "המשפט הבא" : "הלאה, לביטויים", enabled: picked != nil) {
                guard index + 1 < round.ears.count else { return next() }
                withAnimation(Gallery.land) { index += 1; picked = nil; melted = false; order.shuffle() }
                fast(round.ears[index])
            }
        }
        .onAppear {
            order.shuffle()
            if Stagehand.screen == "arena" {
                if Stagehand.demo { picked = 0; melted = true }
                return
            }
            fast(ear)
        }
    }

    private func wave(_ ear: Arena.Ear) -> some View {
        // The bars keep their own rhythm and grow with the voice.
        HStack(spacing: 5) {
            ForEach(0..<30, id: \.self) { bar in
                let shape = 0.35 + 0.65 * abs(sin(Double(bar) * 1.7 + reel.time * 9))
                Capsule().fill(bar % 3 == 0 ? Gallery.coral : Gallery.violet)
                    .frame(height: 8 + 82 * (reel.playing ? reel.level * shape : 0.06))
            }
        }
        .frame(height: 96).frame(maxWidth: .infinity)
        .animation(still ? nil : .easeOut(duration: 0.09), value: reel.level)
        .padding(14).background(Gallery.raised, in: .rect(cornerRadius: 24))
        .onTapGesture { fast(ear) }
        .accessibilityHidden(true)
    }

    private func button(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(Gallery.violet.opacity(0.16), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(Press())
    }

    private func choice(_ text: String, _ option: Int) -> some View {
        let good = option == 0
        return Button {
            guard picked == nil else { return }
            withAnimation(Gallery.land) { picked = option }
            if good { Juice.success(); Sound.play(.coin) } else { Juice.failure() }
            withAnimation(still ? nil : .spring(duration: 0.9, bounce: 0.3).delay(0.25)) { melted = true }
        } label: {
            Text(text).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                .environment(\.layoutDirection, .leftToRight)
                .foregroundStyle(picked != nil && good ? .white : Gallery.ink)
                .background(picked != nil && good ? Gallery.green : Gallery.raised, in: .rect(cornerRadius: 18))
                .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(picked == option && !good ? Gallery.red : .clear, lineWidth: 2.5) }
        }
        .buttonStyle(Press())
    }

    private func fast(_ ear: Arena.Ear) {
        let span = round.span(line: ear.line, words: ear.w)
        reel.play(round.audio, from: span.from, to: span.to)
    }
}

// MARK: The expressions

/// Six expressions, each heard first where it was said, guessed from there, and only then turned over.
struct PhraseStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var index = 0
    @State private var open = false
    @State private var drag: CGFloat = 0

    var body: some View {
        let chunk = round.chunks[min(index, round.chunks.count - 1)]
        let line = round.lines[chunk.line]
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 6) {
                        ForEach(round.chunks.indices, id: \.self) { dot in
                            Circle().fill(dot == index ? Gallery.coral : Gallery.quiet.opacity(dot < index ? 0.8 : 0.3)).frame(width: 9, height: 9)
                        }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text(debate.speaker(line.who)?.name ?? "").font(.caption.weight(.heavy))
                            Spacer()
                            Image(systemName: "quote.opening").font(.title3)
                        }
                        .opacity(0.8)
                        Text(chunk.en).font(Gallery.serif(38)).minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .environment(\.layoutDirection, .leftToRight)
                        Text(sentence(chunk)).font(.callout).opacity(0.9)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .environment(\.layoutDirection, .leftToRight)
                        if open {
                            Divider().overlay(.white.opacity(0.5))
                            Text(chunk.he).font(Gallery.serif(26)).fixedSize(horizontal: false, vertical: true)
                            Text(chunk.note).font(.body).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                            Button { reel.play(round.clips, from: chunk.say[0], to: chunk.say[1]) } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(alignment: .top) {
                                        Text(chunk.ex).font(.body.weight(.bold)).multilineTextAlignment(.leading)
                                        Spacer(minLength: 4)
                                        Image(systemName: "speaker.wave.2.fill")
                                    }
                                    .environment(\.layoutDirection, .leftToRight)
                                    Text(chunk.exHe).font(.footnote).multilineTextAlignment(.leading)
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.18), in: .rect(cornerRadius: 16))
                            }
                            .buttonStyle(Press())
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: 330, alignment: .topLeading)
                    .background([Gallery.blue, Gallery.violet, Gallery.green, Gallery.red, Gallery.teal, Color(hex: 0xA8552F)][index % 6], in: .rect(cornerRadius: 32))
                    .rotation3DEffect(.degrees(still ? 0 : Double(drag / 14)), axis: (0, 1, 0))
                    .offset(x: drag)
                    .gesture(DragGesture(minimumDistance: 24).onChanged { drag = $0.translation.width }
                        .onEnded { value in
                            let far = abs(value.translation.width) > 110
                            withAnimation(Gallery.land) { drag = 0 }
                            if far, open { forward() }
                        })
                    Button { hear(chunk) } label: { Label("לשמוע מהבמה", systemImage: "theatermasks.fill").font(.headline).padding(.horizontal, 8).padding(.vertical, 4) }
                        .buttonStyle(.glass)
                }
                .padding(20)
            }
            CourseButton(title: open ? (index + 1 < round.chunks.count ? "הביטוי הבא" : "הלאה, לכתוביות") : "ניחשתי, הראה") {
                if open { forward() } else {
                    withAnimation(Gallery.land) { open = true }
                    reel.play(round.clips, from: chunk.say[0], to: chunk.say[1])
                }
            }
        }
        .onAppear {
            if Stagehand.screen == "arena" { open = Stagehand.demo; return }
            hear(chunk)
        }
    }

    private func sentence(_ chunk: Arena.Chunk) -> String {
        let bits = round.bits
        guard let at = bits.firstIndex(where: { $0.line == chunk.line && $0.words.contains(chunk.w[0]) }) else { return "" }
        // An expression that is a whole sentence is shown with the one before it.
        guard bits[at].words.count <= chunk.w[1] - chunk.w[0] + 1, at > 0, bits[at - 1].line == chunk.line else { return bits[at].text }
        return bits[at - 1].text + " " + bits[at].text
    }

    private func hear(_ chunk: Arena.Chunk) {
        guard let bit = round.bits.first(where: { $0.line == chunk.line && $0.words.contains(chunk.w[0]) }) else { return }
        reel.play(round.audio, from: max(0, bit.start - 0.08), to: bit.end + 0.15)
    }

    private func forward() {
        guard index + 1 < round.chunks.count else { return next() }
        withAnimation(Gallery.land) { index += 1; open = false }
        hear(round.chunks[index])
    }
}
