import SwiftUI

/// One round of the tour, full screen. The phone stays awake while it runs.
struct TourStage: View {
    var tour: Dossier.Tour
    var round: TourRound
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            switch round.kind {
            case .clock: ClockGame(slots: tour.clock) { dismiss() }
            case .shift: ShiftGame(scenes: tour.scenes) { dismiss() }
            case .terms(let places): TermDeck(terms: places.filter(tour.terms.indices.contains).map { tour.terms[$0] }) { dismiss() }
            case .paper(let unit): PaperRound(tour: tour, unit: unit) { dismiss() }
            case .read(let unit):
                TourUnitReader(unit: unit, button: "סיימתי לקרוא") {
                    DossierStore.shared.finish("t-" + unit.id)
                    dismiss()
                }
            case .commander(let asks): CommanderRound(asks: asks, probes: tour.probes, exam: false) { dismiss() }
            case .exam:
                CommanderRound(asks: tour.exam.compactMap { id in tour.asks.first { $0.id == id } }, probes: tour.probes, exam: true) { dismiss() }
            }
        }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.headline).padding(12).background(.ultraThinMaterial, in: .circle)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .accessibilityLabel("סגירה")
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

private struct WideButton: View {
    var title: String
    var tint: Color = Gallery.red
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.clear).font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 9)
        }
        .prominent(tint)
    }
}

private struct RoundEnd: View {
    var icon: String
    var title: String
    var text: String
    var button = "סיימתי"
    var done: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: icon).font(.system(size: 62, weight: .bold)).foregroundStyle(Gallery.ochre)
            Text(title.clear).font(Gallery.serif(36)).multilineTextAlignment(.center)
            Text(text.clear).font(.title3).multilineTextAlignment(.center).opacity(0.8).lineSpacing(4)
            Spacer()
            WideButton(title: button, action: done)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Answer choices with the right one first in the source, shown shuffled.
private struct Choices: View {
    var options: [String]
    var picked: String?
    var pick: (String) -> Void
    @State private var order: [String]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(order, id: \.self) { option in
                Button { pick(option) } label: { row(option) }
                    .buttonStyle(.plain)
                    .allowsHitTesting(picked == nil)
            }
        }
    }

    init(options: [String], picked: String?, pick: @escaping (String) -> Void) {
        self.options = options
        self.picked = picked
        self.pick = pick
        _order = State(initialValue: options.shuffled())
    }

    private func row(_ option: String) -> some View {
        let right = option == options.first
        var fill = Gallery.raised
        if picked != nil, right { fill = Gallery.green }
        if picked == option, !right { fill = Gallery.red }
        let lit = picked != nil && (right || picked == option)
        return Text(option.clear)
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.leading)
            .foregroundStyle(lit ? .white : Gallery.ink)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(fill, in: .rect(cornerRadius: 20))
    }
}

// MARK: The commander asks

/// Oral practice: a question in large type, an answer aloud, now and then a
/// follow-up, and only then the check. Nothing is recorded or typed.
struct CommanderRound: View {
    var asks: [Dossier.Ask]
    var probes: [String]
    var exam: Bool
    var done: () -> Void

    private enum Phase { case enter, answer, probe, check, react, end }

    @ObservedObject private var store = DossierStore.shared
    @AppStorage("dossier.voice") private var aloud = true
    @AppStorage("quiet") private var quiet = false
    @AppStorage("dossier.voice.over") private var overQuiet = false
    @StateObject private var voice = ReelVoice()
    @State private var hasVoice = true
    @State private var phase = Phase.enter
    @State private var index = 0
    @State private var total = 0
    @State private var probe = ""
    @State private var fill = 0.0
    @State private var missed = 0
    @State private var word = ""

    private var ask: Dossier.Ask? { asks.indices.contains(index) ? asks[index] : nil }

    var body: some View {
        ZStack {
            Juice.ink.ignoresSafeArea()
            content.transition(.opacity).id("\(index)-\(phase)")
        }
        .foregroundStyle(Juice.paper)
        .environment(\.colorScheme, .dark)
        .onDisappear {
            voice.hush()
            if aloud { Sound.release() }
        }
        .onAppear {
            hasVoice = ReelVoice.hebrew != nil
            guard Stagehand.screen == "dossier" else { return }
            if Stagehand.demo { phase = .check } else { begin() }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .enter: entrance
        case .answer: answering
        case .probe: probing
        case .check: checking
        case .react: reaction
        case .end: ending
        }
    }

    private var entrance: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "figure.stand").font(.system(size: 84, weight: .semibold)).foregroundStyle(Gallery.ochre)
            Text("עמוד. המפקד נכנס.").font(Gallery.serif(38)).multilineTextAlignment(.center)
            Text("עונים בקול, בעמידה: משפט פתיחה, כמה סעיפים יש, פירוט, דוגמה. נתקעת? ״את זה אני לא זוכר בוודאות. מה שאני כן יודע הוא…״".clear)
                .font(.body).multilineTextAlignment(.center).opacity(0.8).lineSpacing(4)
            Toggle("המפקד שואל בקול", isOn: $aloud).tint(Gallery.red).font(.headline).padding(.top, 10)
            if aloud { voiceCheck }
            Spacer()
            WideButton(title: "אני מוכן") { begin() }
        }
        .padding(28)
    }

    /// Why nothing would be heard, with the way out, or else a line to try.
    @ViewBuilder private var voiceCheck: some View {
        if !hasVoice {
            Text("אין באייפון קול בעברית, ולכן המפקד שותק. להורדה: הגדרות, נגישות, הקראה ודיבור, קולות, עברית.")
                .font(.subheadline).foregroundStyle(Gallery.ochre).multilineTextAlignment(.center)
        } else if quiet, !overQuiet {
            VStack(spacing: 10) {
                Text("מצב שקט דולק באפליקציה, ולכן המפקד שותק.").font(.subheadline).foregroundStyle(Gallery.ochre).multilineTextAlignment(.center)
                Button("השמע רק את המפקד") {
                    overQuiet = true
                    speak("עמוד. המפקד נכנס.")
                }
                .font(.headline).foregroundStyle(Gallery.ochre)
            }
        } else {
            Button { speak("עמוד. המפקד נכנס.") } label: { Label("בדיקת קול", systemImage: "speaker.wave.2.fill") }
                .font(.headline).foregroundStyle(Gallery.ochre)
        }
    }

    private func speak(_ line: String) {
        voice.overQuiet = overQuiet
        voice.say(line) {}
    }

    private var answering: some View {
        VStack(spacing: 26) {
            Text("\(index + 1) מתוך \(asks.count)").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.ochre).padding(.top, 18)
            Spacer()
            Text((ask?.q ?? "").clear).font(Gallery.serif(34)).multilineTextAlignment(.center).lineSpacing(6).minimumScaleFactor(0.6)
            ring
            if aloud, hasVoice, !quiet || overQuiet {
                Button { speak(ask?.q ?? "") } label: { Label("שוב", systemImage: "speaker.wave.2.fill") }
                    .font(.headline).foregroundStyle(Gallery.ochre)
            }
            Spacer()
            WideButton(title: "עניתי") { answered() }
        }
        .padding(28)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Juice.paper.opacity(0.15), lineWidth: 8)
            Circle().trim(from: 0, to: fill).stroke(Gallery.ochre, style: StrokeStyle(lineWidth: 8, lineCap: .round)).rotationEffect(.degrees(-90))
            Image(systemName: "waveform").font(.title.weight(.bold)).opacity(0.7)
        }
        .frame(width: 96, height: 96)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private var probing: some View {
        VStack(spacing: 26) {
            Spacer()
            Text("המפקד מרים גבה.").font(.headline).foregroundStyle(Gallery.ochre)
            Text(probe.clear).font(Gallery.serif(36)).multilineTextAlignment(.center).lineSpacing(6)
            ring
            Spacer()
            WideButton(title: "עניתי גם על זה") { go(.check) }
        }
        .padding(28)
    }

    private var checking: some View {
        VStack(spacing: 18) {
            Spacer()
            if let answer = ask?.a {
                Text("התשובה").font(.headline).foregroundStyle(Gallery.ochre)
                let long = answer.contains("\n")
                ScrollView {
                    Text(answer.clear).font((long ? Font.title3 : .title2).weight(.semibold))
                        .multilineTextAlignment(long ? .leading : .center).lineSpacing(6)
                        .frame(maxWidth: .infinity, alignment: long ? .leading : .center)
                }
                .frame(maxHeight: 380)
            } else {
                Image(systemName: "doc.text.magnifyingglass").font(.system(size: 50, weight: .bold)).foregroundStyle(Gallery.ochre)
                Text("עכשיו לדף").font(.headline)
                Text((ask?.page ?? "").clear).font(Gallery.serif(34)).multilineTextAlignment(.center)
            }
            Text((ask?.q ?? "").clear).font(.footnote).opacity(0.6).multilineTextAlignment(.center)
            Spacer()
            Text("יש ספק? הציון הנמוך.").font(.subheadline).opacity(0.7)
            if exam {
                HStack(spacing: 10) {
                    WideButton(title: "מלא", tint: Gallery.green) { score(2, points: 5) }
                    WideButton(title: "חסר פרט", tint: Gallery.blue) { score(1, points: 4) }
                }
                HStack(spacing: 10) {
                    WideButton(title: "חסר עיקר", tint: Color(hex: 0xC98A12)) { score(1, points: 2) }
                    WideButton(title: "לא עלה", tint: Gallery.red) { score(0, points: 0) }
                }
            } else {
                HStack(spacing: 10) {
                    WideButton(title: "ישב", tint: Gallery.green) { score(2, points: 5) }
                    WideButton(title: "חלקי", tint: Color(hex: 0xC98A12)) { score(1, points: 3) }
                    WideButton(title: "לא עלה", tint: Gallery.red) { score(0, points: 0) }
                }
            }
        }
        .padding(28)
    }

    private var reaction: some View {
        VStack(spacing: 20) {
            Spacer()
            Text(word.clear).font(Gallery.serif(34)).multilineTextAlignment(.center).lineSpacing(6)
            Spacer()
            WideButton(title: index + 1 < asks.count ? "השאלה הבאה" : "לסיכום") {
                if index + 1 < asks.count {
                    index += 1
                    begin()
                } else {
                    finish()
                }
            }
        }
        .padding(28)
    }

    private var ending: some View {
        let top = max(1, asks.count * 5)
        let grade = Int((Double(total) / Double(top) * 100).rounded())
        return ZStack {
            RoundEnd(icon: missed == 0 ? "star.fill" : "checkmark.seal.fill",
                     title: exam ? "\(grade) מתוך 100" : (missed == 0 ? "הכול ישב." : "\(asks.count - missed) מתוך \(asks.count) ישבו."),
                     text: exam
                        ? (grade >= 90 ? "אתה מוכן. עכשיו רק לשמור על זה." : "כל מה שנפל כבר בדף הטעויות, ויחזור מעצמו. מכוונים ל־90, כדי שיישאר מרווח.")
                        : (missed == 0 ? "זהו להפעם. נתראה בעוד כמה שעות." : "מה שנפל יחזור בעוד כעשר דקות, רק הוא ולא כל היחידה."),
                     done: done)
            if missed == 0 || (exam && grade >= 90) { Confetti() }
        }
    }

    private func go(_ next: Phase) { withAnimation(Gallery.land) { phase = next } }

    private func begin() {
        guard let ask else { go(.end); return }
        go(.answer)
        run(90)
        if aloud, Stagehand.screen != "dossier" { speak(ask.q) }
    }

    private func run(_ seconds: Double) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { fill = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.linear(duration: seconds)) { fill = 1 }
        }
    }

    private func answered() {
        voice.hush()
        Juice.tap(.medium)
        if exam || index % 2 == 1, let more = probes.randomElement() {
            probe = more
            go(.probe)
            run(30)
            if aloud { speak(more) }
        } else {
            go(.check)
        }
    }

    private func score(_ value: Int, points: Int) {
        guard let ask else { return }
        voice.hush()
        let before = store.last(ask.id)?.score
        store.recall(ask.id, score: value)
        total += points
        if value == 2 {
            Juice.success()
            word = (before ?? 2) < 2 ? "ירד מדף הטעויות." : ["ישב.", "מצוין. הלאה.", "ככה עונים."].randomElement() ?? "ישב."
        } else {
            Juice.tap(.rigid)
            missed += 1
            word = value == 1 ? "כמעט. אמור עכשיו בקול רק את מה שחסר." : "מצאנו חור. עדיף היום מאשר מול המפקד. קרא את הסעיף ואמור אותו פעם אחת בקול."
        }
        go(.react)
    }

    private func finish() {
        if exam { store.recall("g:exam", score: Int((Double(total) / Double(max(1, asks.count * 5)) * 100).rounded())) }
        go(.end)
    }
}

// MARK: The phone goes down, the paper comes up

struct PaperRound: View {
    var tour: Dossier.Tour
    var unit: Dossier.Unit
    var done: () -> Void

    @ObservedObject private var store = DossierStore.shared
    @State private var step = 0
    @State private var began = Date.now
    @State private var termsLeft = true
    @State private var cardsLeft = true
    @State private var scenesLeft = true
    @State private var asking = false
    @AppStorage("dossier.paper.near") private var paper = false

    private var terms: [[String]] { (unit.terms ?? []).filter(tour.terms.indices.contains).map { tour.terms[$0] } }

    var body: some View {
        Group {
            if !(unit.pages ?? []).isEmpty, !store.read.contains("t-" + unit.id) {
                TourUnitReader(unit: unit) { withAnimation(Gallery.land) { store.finish("t-" + unit.id) } }
            } else if termsLeft, !terms.isEmpty {
                TermDeck(terms: terms) { withAnimation(Gallery.land) { termsLeft = false; began = .now } }
            } else if asking {
                CommanderRound(asks: store.draw(3, from: tour.asks.filter { $0.unit == unit.id }), probes: tour.probes, exam: false, done: done)
            } else if cardsLeft, let cards = unit.cards, !cards.isEmpty {
                CoverDeck(cards: cards) { withAnimation(Gallery.land) { cardsLeft = false } }
            } else if scenesLeft, let scenes = unit.scenes, !scenes.isEmpty {
                ShiftGame(scenes: scenes, whole: false) { withAnimation(Gallery.land) { scenesLeft = false; began = .now } }
            } else if unit.acts.indices.contains(step), paper || (unit.cards ?? []).isEmpty && (unit.pages ?? []).isEmpty {
                act(unit.acts[step])
            } else {
                handover
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear { if Stagehand.screen == "dossier" { termsLeft = false } }
    }

    private func act(_ act: [String]) -> some View {
        let minutes = Double(act.last ?? "") ?? 3
        return VStack(spacing: 20) {
            Text(unit.title.clear).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet).padding(.top, 18)
            HStack(spacing: 6) {
                ForEach(unit.acts.indices, id: \.self) { place in
                    Capsule().fill(place <= step ? Gallery.red : Gallery.quiet.opacity(0.2)).frame(height: 6)
                }
            }
            Label((unit.page ?? "").clear, systemImage: "doc.text.fill")
                .font(.title3.weight(.heavy))
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(Gallery.ochre.opacity(0.35), in: .capsule)
            Spacer()
            Text((act.first ?? "").clear).font(Gallery.serif(31)).multilineTextAlignment(.center).lineSpacing(7).minimumScaleFactor(0.65)
            Countdown(began: began, minutes: minutes).id(step)
            Spacer()
            Text("לא מצלמים, לא מקליטים ולא מקלידים. טיוטה נשארת עם הדף.").font(.caption).foregroundStyle(Gallery.quiet)
            WideButton(title: "עשיתי, הלאה") {
                Juice.tap(.medium)
                withAnimation(Gallery.land) {
                    step += 1
                    began = .now
                }
            }
        }
        .padding(24)
    }

    private var handover: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "rectangle.portrait.and.arrow.forward").font(.system(size: 54, weight: .bold)).foregroundStyle(Gallery.red)
            Text("עכשיו בלי להציץ.").font(Gallery.serif(38))
            Text("שלוש שאלות קצרות על מה שעשית עכשיו, ובזה נסגר הסבב.").font(.title3).multilineTextAlignment(.center).foregroundStyle(Gallery.quiet)
            Spacer()
            WideButton(title: "אני מוכן") {
                store.recall("u:" + unit.id, score: 2)
                withAnimation(Gallery.land) { asking = true }
            }
        }
        .padding(28)
    }
}

/// Read a card, cover it, say it aloud, and look at what was missed. While it
/// is covered a tap opens a single line, so a stuck point costs one hint.
private struct CoverDeck: View {
    var cards: [[String]]
    var done: () -> Void
    private enum Phase { case read, say, check }
    @State private var index = 0
    @State private var phase = Phase.read
    @State private var hints: Set<Int> = []

    private var card: [String] { cards.indices.contains(index) ? cards[index] : [] }
    private var lines: [String] { (card.last ?? "").components(separatedBy: "\n") }

    var body: some View {
        VStack(spacing: 16) {
            Text("כרטיס \(min(index + 1, cards.count)) מתוך \(cards.count)").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet).padding(.top, 18)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text((card.first ?? "").clear).font(Gallery.serif(32))
                    if phase != .say, card.count > 2 {
                        Label { Text(card[1].clear) } icon: { Image(systemName: "lightbulb.fill") }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Gallery.ochre.opacity(0.3), in: .rect(cornerRadius: 16))
                    }
                    ForEach(lines.indices, id: \.self) { place in row(place) }
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 30))
                .id(index)
            }
            Text(note).font(.subheadline).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
            WideButton(title: button) { advance() }
        }
        .padding(24)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear { if Stagehand.screen == "dossier", Stagehand.demo { phase = .say; hints = [1] } }
    }

    private func row(_ place: Int) -> some View {
        let shown = phase != .say || hints.contains(place)
        return HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(place + 1)").font(.headline).foregroundStyle(Gallery.red).frame(width: 22)
            Text(lines[place].clear).font(.title3).lineSpacing(4)
                .opacity(shown ? 1 : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { if !shown { RoundedRectangle(cornerRadius: 10).fill(Gallery.quiet.opacity(0.16)) } }
        }
        .contentShape(.rect)
        .onTapGesture {
            guard !shown else { return }
            Juice.tap()
            withAnimation(Gallery.snap) { _ = hints.insert(place) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shown ? lines[place] : "סעיף \(place + 1), מכוסה")
    }

    private var note: String {
        switch phase {
        case .read: "קרא פעם אחת לאט, ומצא את ההיגיון."
        case .say: "אמור בקול. נתקעת? הקש על סעיף אחד."
        case .check: "מה פספסת? אמור רק את זה שוב."
        }
    }

    private var button: String {
        switch phase {
        case .read: "כסה, אני אומר בקול"
        case .say: "אמרתי, הראה לי"
        case .check: index + 1 < cards.count ? "הכרטיס הבא" : "למצבים"
        }
    }

    private func advance() {
        Juice.tap(.medium)
        if phase == .check, index + 1 == cards.count { done(); return }
        withAnimation(Gallery.land) {
            switch phase {
            case .read: phase = .say
            case .say: phase = .check
            case .check:
                index += 1
                hints = []
                phase = .read
            }
        }
    }
}

/// Minutes and seconds running down, with one knock in the hand at the end.
private struct Countdown: View {
    var began: Date
    var minutes: Double

    var body: some View {
        TimelineView(.periodic(from: began, by: 1)) { clock in
            let left = max(0, Int((minutes * 60 - clock.date.timeIntervalSince(began)).rounded(.up)))
            Text(left == 0 ? "הזמן עבר. אפשר לסיים בנחת." : String(format: "%d:%02d", left / 60, left % 60))
                .font(left == 0 ? .headline : Gallery.display(54))
                .monospacedDigit()
                .foregroundStyle(left == 0 ? Gallery.green : Gallery.ink)
                .onChange(of: left == 0) { _, over in if over { Juice.success() } }
        }
        .frame(height: 70)
    }
}

// MARK: Terms, card after card

struct TermDeck: View {
    var terms: [[String]]
    var done: () -> Void
    @State private var index = 0
    @State private var open = false

    var body: some View {
        VStack(spacing: 22) {
            Text("מילון · \(min(index + 1, terms.count)) מתוך \(terms.count)").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet).padding(.top, 18)
            Spacer()
            if terms.indices.contains(index) {
                VStack(spacing: 18) {
                    Text((terms[index].first ?? "").clear).font(Gallery.serif(36)).multilineTextAlignment(.center)
                    if open {
                        Text((terms[index].last ?? "").clear).font(.title3).multilineTextAlignment(.center).lineSpacing(5)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        Text("נחש בקול, ואז הקש").font(.subheadline).foregroundStyle(Gallery.quiet)
                    }
                }
                .padding(26)
                .frame(maxWidth: .infinity, minHeight: 300)
                .background(Gallery.raised, in: .rect(cornerRadius: 34))
                .contentShape(.rect)
                .onTapGesture { reveal() }
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .leading), removal: .opacity))
            }
            Spacer()
            WideButton(title: open ? (index + 1 < terms.count ? "הבא" : "סיימתי") : "הראה") {
                if !open { reveal() } else if index + 1 < terms.count {
                    withAnimation(Gallery.land) {
                        index += 1
                        open = false
                    }
                } else {
                    done()
                }
            }
        }
        .padding(24)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear { if Stagehand.screen == "dossier" { open = true } }
    }

    private func reveal() {
        Juice.tap()
        withAnimation(Gallery.land) { open = true }
    }
}

// MARK: The day by the clock

struct ClockGame: View {
    var slots: [Dossier.Slot]
    var done: () -> Void

    @ObservedObject private var store = DossierStore.shared
    @State private var queue: [Dossier.Slot]
    @State private var index = 0
    @State private var minutes = 720.0
    @State private var grip: Double?
    /// nil while turning; then whether the hour was right.
    @State private var hit: Bool?
    @State private var picked: String?
    @State private var clean = 0

    private var slot: Dossier.Slot? { queue.indices.contains(index) ? queue[index] : nil }
    /// The hand moves in half hours.
    private var shown: Int { Int((minutes / 30).rounded()) * 30 }

    var body: some View {
        Group {
            if let slot { play(slot) } else if !queue.isEmpty {
                ZStack {
                    RoundEnd(icon: "clock.badge.checkmark.fill", title: "\(clean) מתוך \(slots.count) על הדקה",
                             text: "עכשיו עצום עיניים וספר את היום ברצף, מהבוקר עד הלילה.", done: done)
                    if clean == slots.count { Confetti() }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear {
            guard Stagehand.screen == "dossier", Stagehand.demo, let slot else { return }
            check(slot)
            choose(slot.options[0], slot)
        }
    }

    init(slots: [Dossier.Slot], done: @escaping () -> Void) {
        self.slots = slots
        self.done = done
        _queue = State(initialValue: slots.shuffled())
    }

    private func play(_ slot: Dossier.Slot) -> some View {
        VStack(spacing: 16) {
            Text("\(index + 1) מתוך \(queue.count)").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet).padding(.top, 18)
            Text(slot.what.clear).font(Gallery.serif(30)).multilineTextAlignment(.center)
            Text(String(format: "%02d:%02d", shown / 60, shown % 60)).font(Gallery.display(52)).monospacedDigit()
                .foregroundStyle(hit == nil ? Gallery.ink : (hit == true ? Gallery.green : Gallery.red))
                .contentTransition(.numericText())
            if hit == nil {
                dial
                Text("סובב את המחוג באצבע").font(.caption).foregroundStyle(Gallery.quiet)
                Spacer(minLength: 0)
                WideButton(title: "זו השעה") { check(slot) }
            } else {
                Text(slot.ask.clear).font(.title3.weight(.bold)).multilineTextAlignment(.center)
                Choices(options: slot.options, picked: picked) { option in choose(option, slot) }.id(index)
                if picked != nil {
                    Text(slot.note.clear).font(.body).multilineTextAlignment(.center).foregroundStyle(Gallery.quiet)
                }
                Spacer(minLength: 0)
                if picked != nil { WideButton(title: "הלאה") { next() } }
            }
        }
        .padding(24)
    }

    private var dial: some View {
        GeometryReader { box in
            let side = min(box.size.width, box.size.height)
            let middle = CGPoint(x: box.size.width / 2, y: box.size.height / 2)
            ZStack {
                Circle().fill(Gallery.raised).frame(width: side, height: side)
                ForEach(1...12, id: \.self) { hour in
                    Text("\(hour)").font(.title3.weight(.heavy))
                        .position(spot(Double(hour) * 30, side * 0.41, middle))
                }
                hand(Double(shown % 60) * 6, length: side * 0.32, width: 5, color: Gallery.quiet, middle)
                hand(minutes / 2, length: side * 0.27, width: 12, color: Gallery.red, middle)
                Circle().fill(Gallery.ink).frame(width: 18, height: 18).position(middle)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag in turn(to: atan2(drag.location.x - middle.x, middle.y - drag.location.y) * 180 / .pi) }
                .onEnded { _ in
                    grip = nil
                    withAnimation(Gallery.snap) { minutes = Double(shown) }
                })
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: 300)
        .accessibilityElement()
        .accessibilityLabel("שעון")
        .accessibilityValue(String(format: "%02d:%02d", shown / 60, shown % 60))
        .accessibilityAdjustableAction { way in
            minutes = min(1410, max(420, minutes + (way == .increment ? 30 : -30)))
        }
    }

    private func spot(_ degrees: Double, _ far: CGFloat, _ middle: CGPoint) -> CGPoint {
        let angle = degrees * .pi / 180
        return CGPoint(x: middle.x + far * CGFloat(sin(angle)), y: middle.y - far * CGFloat(cos(angle)))
    }

    private func hand(_ degrees: Double, length: CGFloat, width: CGFloat, color: Color, _ middle: CGPoint) -> some View {
        Path { path in
            path.move(to: middle)
            path.addLine(to: spot(degrees, length, middle))
        }
        .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// The finger turns the short hand; half a turn is six hours, and a full
    /// one takes the morning to the evening.
    private func turn(to angle: Double) {
        let was = shown
        if let grip {
            var step = angle - grip
            if step > 180 { step -= 360 }
            if step < -180 { step += 360 }
            minutes = min(1410, max(420, minutes + step * 2))
        }
        grip = angle
        if shown != was { Juice.tap(.light) }
    }

    private func check(_ slot: Dossier.Slot) {
        let right = shown == slot.minutes
        if right { Juice.success() } else { Juice.failure() }
        withAnimation(Gallery.land) {
            minutes = Double(slot.minutes)
            hit = right
        }
    }

    private func choose(_ option: String, _ slot: Dossier.Slot) {
        guard picked == nil else { return }
        let right = option == slot.options.first
        if right { Juice.success() } else { Juice.failure() }
        if right, hit == true { if index < slots.count { clean += 1 } } else if index < slots.count { queue.append(slot) }
        withAnimation(Gallery.snap) { picked = option }
    }

    private func next() {
        if index + 1 == queue.count { store.recall("g:clock", score: clean == slots.count ? 2 : 1) }
        withAnimation(Gallery.land) {
            index += 1
            hit = nil
            picked = nil
            minutes = 720
        }
    }
}

// MARK: A day in the department

struct ShiftGame: View {
    var scenes: [Dossier.Scene]
    /// The whole day, or a few cases inside a unit's round.
    var whole = true
    var done: () -> Void

    @ObservedObject private var store = DossierStore.shared
    @State private var queue: [Dossier.Scene]
    @State private var index = 0
    @State private var picked: String?
    @State private var clean = 0

    var body: some View {
        Group {
            if queue.indices.contains(index) {
                play(queue[index])
            } else if !queue.isEmpty {
                ZStack {
                    RoundEnd(icon: whole ? "moon.stars.fill" : "checkmark.seal.fill", title: (whole ? "סוף היום. " : "") + "\(clean) מתוך \(scenes.count) מיד.",
                             text: whole ? "בפעם הבאה המפקד ישאל על אותם דברים בעל פה, בלי אפשרויות." : "עכשיו אותו חומר בעל פה, בלי אפשרויות.", button: whole ? "סיימתי" : "הלאה", done: done)
                    if clean == scenes.count { Confetti() }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear {
            guard Stagehand.screen == "dossier", Stagehand.demo, let scene = queue.first else { return }
            choose(scene.options.last ?? "", scene)
        }
    }

    init(scenes: [Dossier.Scene], whole: Bool = true, done: @escaping () -> Void) {
        self.scenes = scenes
        self.whole = whole
        self.done = done
        _queue = State(initialValue: scenes)
    }

    private func play(_ scene: Dossier.Scene) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                Text(index < scenes.count ? scene.time : "שוב").font(Gallery.display(whole ? 44 : 30)).monospacedDigit().foregroundStyle(Gallery.red)
            }
            GeometryReader { box in
                let share = min(1, Double(index + 1) / Double(max(1, queue.count)))
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.18))
                    Capsule().fill(LinearGradient(colors: [Gallery.ochre, Gallery.red, Color(hex: 0x3A2C6B)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: box.size.width * share)
                }
            }
            .frame(height: 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(scene.text.clear).font(Gallery.serif(25, black: false)).lineSpacing(5)
                    Choices(options: scene.options, picked: picked) { choose($0, scene) }.id(index)
                    if picked != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(scene.rule.clear).font(.body.weight(.semibold))
                            Text(whole ? "אמור בקול: מה הכלל, ולמה לדעתך הוא קיים?" : "אמור את זה בקול פעם אחת.").font(.subheadline).foregroundStyle(Gallery.quiet)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Gallery.ochre.opacity(0.22), in: .rect(cornerRadius: 20))
                    }
                }
            }
            if picked != nil { WideButton(title: "הלאה") { next() } }
        }
        .padding(24)
    }

    private func choose(_ option: String, _ scene: Dossier.Scene) {
        guard picked == nil else { return }
        if option == scene.options.first {
            Juice.success()
            if index < scenes.count { clean += 1 }
        } else {
            Juice.failure()
            queue.append(scene)
        }
        withAnimation(Gallery.snap) { picked = option }
    }

    private func next() {
        if whole, index + 1 == queue.count {
            store.recall("g:shift", score: clean == scenes.count ? 2 : 1)
            // The one unit that lives wholly in the app is learnt here.
            if let unit = store.dossier?.tour?.units.first(where: { $0.isDay }) { store.recall("u:" + unit.id, score: 2) }
        }
        withAnimation(Gallery.land) {
            index += 1
            picked = nil
        }
    }
}
