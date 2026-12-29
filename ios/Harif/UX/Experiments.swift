import SwiftUI

/// Small experiments that belong to one idea each. What the paragraph
/// claims, the finger finds out here.

// MARK: Sample

/// The same crowd, asked again and again. A few people give a different
/// answer every time; many people hardly move.
struct SampleFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var people = 12
    @State private var rounds: [Double] = []

    private let truth = 0.6

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                ForEach([12, 100, 1000], id: \.self) { count in
                    Button {
                        Juice.tap()
                        withAnimation(still ? nil : Gallery.land) { people = count; rounds = [] }
                    } label: {
                        Text(count == 12 ? "12 אנשים" : "\(count)").font(.subheadline.weight(.heavy))
                            .foregroundStyle(people == count ? Juice.ink : .white)
                            .frame(maxWidth: .infinity, minHeight: 44).background(people == count ? Gallery.ochre : Color.white.opacity(0.18), in: .capsule)
                    }
                    .buttonStyle(Press())
                }
            }
            GeometryReader { box in
                let size = box.size
                ZStack(alignment: .topLeading) {
                    ForEach([0.0, 0.5, 1.0], id: \.self) { mark in
                        Path { $0.move(to: CGPoint(x: 0, y: size.height * (1 - mark))); $0.addLine(to: CGPoint(x: size.width, y: size.height * (1 - mark))) }
                            .stroke(.white.opacity(0.18), lineWidth: 1)
                    }
                    Path { $0.move(to: CGPoint(x: 0, y: size.height * (1 - truth))); $0.addLine(to: CGPoint(x: size.width, y: size.height * (1 - truth))) }
                        .stroke(Gallery.ochre, style: StrokeStyle(lineWidth: 3, dash: [7, 6]))
                    ForEach(rounds.indices, id: \.self) { index in
                        Circle().fill(.white).frame(width: 18, height: 18)
                            .position(x: size.width * (CGFloat(index) + 0.5) / 12, y: size.height * (1 - rounds[index]))
                            .transition(still ? .opacity : .scale.combined(with: .opacity))
                    }
                }
            }
            .frame(height: 170)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement().accessibilityLabel(rounds.map { "\(Int($0 * 100)) אחוז" }.joined(separator: ", "))
            FigureText(text: verdict, lines: 3)
            FigureButton(title: rounds.isEmpty ? "לשאול" : "לשאול אחרים", symbol: "person.2.fill", on: rounds.count < 12) { ask() }
        }
        .onAppear { if Stagehand.demo { rounds = [0.42, 0.75, 0.58, 0.83, 0.5, 0.67, 0.33, 0.67] } }
    }

    private var verdict: String {
        guard let last = rounds.last else { return "הקו המקווקו הוא האמת: 60 אחוז מהקהל היו עונים כן. במציאות לא רואים אותו." }
        let now = "הפעם יצא \(Int((last * 100).rounded())) אחוז."
        guard rounds.count > 3, let low = rounds.min(), let high = rounds.max() else { return now + " שאל שוב, אנשים אחרים מאותו קהל." }
        return now + " עד עכשיו התשובות נעו בין \(Int((low * 100).rounded())) ל־\(Int((high * 100).rounded())), והקהל לא השתנה בכלל."
    }

    private func ask() {
        let yes = (0..<people).filter { _ in Double.random(in: 0..<1) < truth }.count
        Sound.play(.coin)
        withAnimation(still ? nil : .spring(response: 0.5, dampingFraction: 0.55)) { rounds.append(Double(yes) / Double(people)) }
    }
}

// MARK: Contrast

struct ContrastFigure: View {
    @State private var grey = 0.78

    /// The formula of the WCAG guidelines, for a grey on white.
    private var ratio: Double {
        let light = grey <= 0.04045 ? grey / 12.92 : pow((grey + 0.055) / 1.055, 2.4)
        return 1.05 / (light + 0.05)
    }
    private var good: Bool { ratio >= 4.5 }

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("הספר מחכה לך").font(.title2.weight(.bold))
                Text("אפשר לאסוף אותו בסניף המרכזי עד יום חמישי בשמונה בערב.").font(.body).lineSpacing(4)
            }
            .foregroundStyle(Color(white: grey))
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: .rect(cornerRadius: 20))
            Slider(value: Binding(get: { 1 - grey }, set: { grey = 1 - $0 }), in: 0.08...1).tint(Gallery.ochre)
                .accessibilityLabel("כהות הטקסט").accessibilityValue(String(format: "%.1f", ratio))
                .onChange(of: good) { Juice.tap(.heavy); Sound.play(good ? .coin : .slide) }
            HStack(spacing: 14) {
                Text(String(format: "%.1f", ratio)).font(Gallery.display(46)).monospacedDigit()
                VStack(alignment: .leading, spacing: 2) {
                    Label(good ? "עובר" : "נכשל", systemImage: good ? "checkmark.circle.fill" : "xmark.circle.fill").font(.headline)
                        .foregroundStyle(good ? Color(hex: 0x8FE3B4) : Color(hex: 0xFFB3A5))
                    Text(good ? "גם בשמש, גם בעיניים עייפות." : "הדרישה לטקסט רגיל היא 4.5 לפחות.").font(.footnote.weight(.medium))
                }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: Near

/// Not one word changes here. Only the gaps do.
struct NearFigure: View {
    @State private var close = 0.5

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(["שם", "טלפון", "כתובת"], id: \.self) { name in
                    Text(name).font(.footnote.weight(.bold)).padding(.top, name == "שם" ? 0 : 6 + 22 * close)
                    RoundedRectangle(cornerRadius: 8).fill(.white).strokeBorder(.black.opacity(0.25)).frame(height: 32).padding(.top, 28 - 22 * close)
                }
            }
            .foregroundStyle(Juice.ink).padding(20)
            .frame(maxWidth: .infinity, minHeight: 270, alignment: .top)
            .background(Juice.paper, in: .rect(cornerRadius: 22))
            Slider(value: $close, in: 0...1).tint(Gallery.ochre).accessibilityLabel("הקרבה בין תווית לשדה")
            FigureText(text: close < 0.35 ? "עכשיו כל תווית צמודה לשדה שמעליה. את הטלפון ימלאו בשדה של השם."
                       : close < 0.65 ? "הרווחים כמעט שווים. לאיזה שדה שייכת המילה טלפון?"
                       : "התווית התקרבה לשדה שלה, והזוגות התרחקו זה מזה. אין צורך בקו או במסגרת.", lines: 2)
        }
        .onAppear { if Stagehand.demo { close = 1 } }
    }
}

// MARK: Aim

/// Ten taps, half on small targets and half on large ones.
struct AimFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var round = 0
    @State private var spot = CGPoint(x: 0.5, y: 0.5)
    @State private var misses = [0, 0]
    @State private var going = false

    private let rounds = 12
    private var large: Bool { round >= rounds / 2 }
    private var side: CGFloat { large ? 48 : 18 }

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(.white.opacity(0.14))
                        .contentShape(.rect)
                        .onTapGesture { miss() }
                    if going {
                        Button { hit() } label: {
                            Image(systemName: "xmark").font(.system(size: large ? 20 : 9, weight: .black)).foregroundStyle(Juice.ink)
                                .frame(width: side, height: side).background(Gallery.ochre, in: .circle)
                        }
                        .buttonStyle(.plain).accessibilityLabel("מטרה")
                        .position(x: 36 + spot.x * (box.size.width - 72), y: 36 + spot.y * (box.size.height - 72))
                        .transition(.scale)
                    } else if round >= rounds {
                        HStack(spacing: 34) { score(misses[0], "קטן") ; score(misses[1], "44 ומעלה") }
                    } else {
                        Text("שש מטרות קטנות, ואחריהן שש גדולות.\nכל נגיעה מחוץ למטרה נספרת.").font(.callout.weight(.semibold)).multilineTextAlignment(.center)
                            .allowsHitTesting(false)
                    }
                }
            }
            .frame(height: 230)
            .environment(\.layoutDirection, .leftToRight)
            if going {
                Text("\(round + 1) מתוך \(rounds)").font(.subheadline.weight(.heavy)).frame(minHeight: 46)
            } else {
                FigureButton(title: round == 0 ? "להתחיל" : "שוב", symbol: "hand.tap.fill") {
                    round = 0; misses = [0, 0]
                    move(); withAnimation(Gallery.snap) { going = true }
                }
            }
        }
        .onAppear { if Stagehand.demo { round = rounds; misses = [4, 0] } }
    }

    private func score(_ value: Int, _ name: String) -> some View {
        VStack(spacing: 0) {
            CountUp(value: value, font: Gallery.display(64))
            Text("החטאות").font(.footnote.weight(.bold))
            Text(name).font(.caption)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func move() { spot = CGPoint(x: .random(in: 0...1), y: .random(in: 0...1)) }

    private func hit() {
        Juice.tap(); Sound.play(.coin)
        withAnimation(still ? nil : Gallery.snap) {
            round += 1
            if round >= rounds { going = false } else { move() }
        }
        if round >= rounds { Sound.play(.power) }
    }

    private func miss() {
        guard going else { return }
        misses[large ? 1 : 0] += 1
        Juice.failure(); Sound.play(.slide)
    }
}

// MARK: Reader

/// What the eye sees above, what is heard below. Row: kind of element, the
/// words on it, and the words that are read out.
struct ReaderFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0
    @State private var dark = false

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(rows.indices, id: \.self) { index in
                    element(rows[index])
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(6)
                        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(index == at ? Gallery.red : .clear, lineWidth: 4) }
                }
            }
            .foregroundStyle(Juice.ink).padding(14)
            .background(Juice.paper, in: .rect(cornerRadius: 24))
            .overlay { if dark { RoundedRectangle(cornerRadius: 24).fill(.black).overlay { Image(systemName: "eye.slash.fill").font(.largeTitle).foregroundStyle(.white.opacity(0.4)) } } }
            .accessibilityHidden(true)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "speaker.wave.2.fill").symbolEffect(.bounce, value: at)
                FigureText(text: rows.indices.contains(at) ? "״" + rows[at].at(2) + "״" : "", lines: 2)
            }
            .padding(14).background(.black.opacity(0.28), in: .rect(cornerRadius: 18))
            HStack {
                FigureButton(title: "הרכיב הבא", symbol: "arrow.down") {
                    Sound.play(.slide)
                    withAnimation(still ? nil : Gallery.snap) { at = (at + 1) % max(1, rows.count) }
                }
                FigureButton(title: dark ? "להדליק" : "לכבות מסך", symbol: dark ? "lightbulb.fill" : "eye.slash.fill") {
                    withAnimation(.easeInOut(duration: 0.3)) { dark.toggle() }
                }
            }
        }
        .onAppear { if Stagehand.demo { at = max(0, rows.count - 1) } }
    }

    @ViewBuilder
    private func element(_ row: [String]) -> some View {
        switch row.at(0) {
        case "head": Text(row.at(1)).font(.title3.weight(.heavy))
        case "image": RoundedRectangle(cornerRadius: 12).fill(Gallery.ochre.gradient).frame(height: 74).overlay { Glyph(name: row.at(1), size: 34).foregroundStyle(Juice.ink) }
        case "button": Text(row.at(1)).font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 42).background(Gallery.blue, in: .rect(cornerRadius: 12))
        case "field": Text(row.at(1)).font(.footnote).foregroundStyle(.black.opacity(0.5)).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 36, alignment: .leading).background(.white, in: .rect(cornerRadius: 8))
        default: Text(row.at(1)).font(.footnote)
        }
    }
}

// MARK: Wait

/// Two buttons that do exactly the same work in the same four seconds.
/// One of them says so.
struct WaitFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var taps = [0, 0]
    @State private var stage = [0, 0]

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) { panel(0); panel(1) }
            FigureText(text: verdict, lines: 3)
        }
        .onAppear { if Stagehand.demo { taps = [4, 1]; stage = [2, 2] } }
    }

    private var verdict: String {
        guard stage[0] == 2, stage[1] == 2 else { return "לחץ על כל אחד מהם וחכה שהספר יישמר. שים לב מה היד רוצה לעשות." }
        return taps[0] > taps[1]
            ? "שניהם לקחו ארבע שניות. השותק קיבל ממך \(taps[0]) לחיצות, והמדבר \(taps[1])."
            : "שניהם לקחו ארבע שניות בדיוק. איזה מהם הרגיש ארוך יותר?"
    }

    private func panel(_ side: Int) -> some View {
        let talks = side == 1
        return VStack(spacing: 12) {
            Text(talks ? "עונה" : "שותק").font(.caption.weight(.heavy)).foregroundStyle(Juice.ink.opacity(0.6))
            Button { press(side) } label: {
                HStack(spacing: 6) {
                    if talks, stage[side] == 1 { ProgressView().tint(.white) }
                    if stage[side] == 2 { Image(systemName: "checkmark") }
                    Text(stage[side] == 2 ? "נשמר" : talks && stage[side] == 1 ? "שומרים..." : "לשמור")
                }
                .font(.subheadline.weight(.heavy)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(stage[side] == 2 ? Gallery.green : talks && stage[side] == 1 ? Gallery.blue.opacity(0.6) : Gallery.blue, in: .capsule)
            }
            .buttonStyle(.plain)
            Text("\(taps[side])").font(Gallery.display(38)).foregroundStyle(Juice.ink).contentTransition(.numericText())
            Text("לחיצות").font(.caption2.weight(.bold)).foregroundStyle(Juice.ink.opacity(0.6))
        }
        .padding(14).frame(maxWidth: .infinity).background(Juice.paper, in: .rect(cornerRadius: 22))
    }

    private func press(_ side: Int) {
        guard stage[side] < 2 else {
            withAnimation { stage[side] = 0; taps[side] = 0 }
            return
        }
        // Only the one that talks may be felt in the hand.
        if side == 1 { Juice.tap(.medium) }
        withAnimation(still ? nil : Gallery.snap) { taps[side] += 1 }
        guard stage[side] == 0 else { return }
        withAnimation(.easeOut(duration: 0.2)) { stage[side] = 1 }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard stage[side] == 1 else { return }
            withAnimation(still ? nil : Gallery.land) { stage[side] = 2 }
            Sound.play(.coin)
        }
    }
}

// MARK: Keystrokes

/// An action is built from its parts, and the seconds add up.
struct KeystrokeFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var steps: [Int] = []

    private let parts: [(name: String, symbol: String, time: Double, tint: Color)] = [
        ("מחשבה", "brain.fill", 1.35, Gallery.red),
        ("הצבעה", "cursorarrow", 1.1, Gallery.blue),
        ("מעבר יד", "hand.raised.fill", 0.4, Gallery.green),
        ("הקשה", "keyboard.fill", 0.2, Gallery.ochre)
    ]
    private var total: Double { steps.map { parts[$0].time }.reduce(0, +) }

    var body: some View {
        VStack(spacing: 14) {
            Text(String(format: "%.1f שניות", total)).font(Gallery.display(44)).contentTransition(.numericText())
            GeometryReader { box in
                HStack(spacing: 2) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                        RoundedRectangle(cornerRadius: 5).fill(parts[step].tint)
                            .frame(width: max(3, box.size.width * parts[step].time / max(6, total) - 2))
                            .overlay { if parts[step].time > 0.9 { Glyph(name: parts[step].symbol, size: 14) } }
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 44).padding(6).background(.black.opacity(0.25), in: .rect(cornerRadius: 12))
            .accessibilityHidden(true)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(parts.indices, id: \.self) { index in
                    Button { add([index]) } label: {
                        HStack(spacing: 8) {
                            Glyph(name: parts[index].symbol, size: 17)
                            Text(parts[index].name).font(.subheadline.weight(.bold))
                            Spacer(minLength: 0)
                            Text(String(format: "%.2f", parts[index].time)).font(.caption.weight(.heavy)).monospacedDigit()
                        }
                        .foregroundStyle(index == 3 ? Juice.ink : .white).padding(.horizontal, 12).frame(minHeight: 48)
                        .background(parts[index].tint, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(Press())
                }
            }
            HStack {
                preset("להקליד תאריך", [0, 3, 3, 3, 3, 3, 3, 3, 3])
                preset("לבחור מלוח", [0, 1, 3])
                Button { withAnimation(Gallery.land) { steps = [] } } label: { Image(systemName: "trash.fill").frame(width: 44, height: 44) }.accessibilityLabel("לנקות")
            }
        }
        .onAppear { if Stagehand.demo { steps = [0, 3, 3, 3, 3, 3, 3, 3, 3] } }
    }

    private func preset(_ name: String, _ list: [Int]) -> some View {
        Button { withAnimation(nil) { steps = [] }; add(list) } label: {
            Text(name).font(.footnote.weight(.heavy)).foregroundStyle(Juice.ink).frame(maxWidth: .infinity, minHeight: 44).background(.white, in: .capsule)
        }
        .buttonStyle(Press())
    }

    private func add(_ list: [Int]) {
        guard steps.count + list.count <= 30 else { return }
        Juice.tap(); Sound.play(.build)
        withAnimation(still ? nil : Gallery.land) { steps += list }
    }
}

// MARK: Peek

/// Two versions that are truly the same, and a line that says who leads.
/// Whoever stops at the first lead finds a winner that is not there.
struct PeekFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var path: [Double] = [0]
    @State private var run = 0
    @State private var stopped: Double?

    private let days = 60

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let size = box.size
                ZStack {
                    Path { $0.move(to: CGPoint(x: 0, y: size.height / 2)); $0.addLine(to: CGPoint(x: size.width, y: size.height / 2)) }
                        .stroke(.white.opacity(0.45), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
                    Path { line in
                        for index in path.indices {
                            let spot = CGPoint(x: size.width * CGFloat(index) / CGFloat(days), y: size.height * (0.5 - path[index] * 0.45))
                            if index == 0 { line.move(to: spot) } else { line.addLine(to: spot) }
                        }
                    }
                    .stroke(Gallery.ochre, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    VStack { Text("B מובילה"); Spacer(); Text("A מובילה") }.font(.caption.weight(.heavy)).opacity(0.7).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .frame(height: 180)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            FigureText(text: verdict, lines: 3)
            HStack {
                FigureButton(title: path.count > 1 ? "להריץ שוב" : "להריץ", symbol: "play.fill", on: run == 0 || path.count > days || stopped != nil) {
                    stopped = nil; path = [0]; run += 1
                }
                FigureButton(title: "לעצור ולהכריז", symbol: "hand.raised.fill", on: path.count > 2 && path.count <= days && stopped == nil) {
                    stopped = path.last; Sound.play(.crash)
                }
            }
        }
        .task(id: run) {
            guard run > 0 else { return }
            // An early lead is large only because few people were counted.
            var lead = 0.0
            for day in 1...days {
                try? await Task.sleep(for: .milliseconds(still ? 15 : 90))
                if Task.isCancelled || stopped != nil { return }
                lead += Double.random(in: -1...1)
                path.append(max(-1, min(1, lead / (Double(day).squareRoot() * 0.5 + Double(day) * 0.12))))
            }
            Sound.play(.power)
        }
        .onAppear { if Stagehand.demo { path = (0...days).map { sin(Double($0) * 0.5) / (1 + Double($0) * 0.08) } } }
    }

    private var verdict: String {
        if let stopped { return abs(stopped) < 0.06 ? "עצרת כשהן כמעט שוות. הרץ שוב ונסה לעצור ברגע של הובלה ברורה." : "הכרזת על \(stopped > 0 ? "B" : "A"). אבל שתי הגרסאות זהות לחלוטין, וההובלה הייתה מזל." }
        if path.count > days { return "אחרי מספיק אנשים הקו חזר אל האמצע. אין מנצחת, וזו התשובה הנכונה." }
        return "שתי הגרסאות כאן זהות לגמרי. הרץ, ועצור ברגע שנדמה לך שיש מנצחת."
    }
}

// MARK: Five

/// How much of the trouble is found by how many people.
struct FiveFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var people = 0

    private let troubles = 20
    private func share(_ count: Int) -> Double { 1 - pow(0.69, Double(count)) }

    var body: some View {
        let found = Int((share(people) * Double(troubles)).rounded())
        VStack(spacing: 14) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 10), spacing: 8) {
                ForEach(0..<troubles, id: \.self) { index in
                    // Found in a mixed order, as it happens.
                    let lit = (index * 7) % troubles < found
                    Image(systemName: lit ? "ladybug.fill" : "ladybug").font(.title3).foregroundStyle(lit ? Gallery.ochre : .white.opacity(0.35))
                        .scaleEffect(lit ? 1.15 : 0.95)
                }
            }
            .accessibilityHidden(true)
            HStack(spacing: 5) {
                ForEach(0..<10, id: \.self) { index in
                    Image(systemName: "person.fill").font(.title3).foregroundStyle(index < people ? .white : .white.opacity(0.22))
                }
            }
            .accessibilityHidden(true)
            HStack(spacing: 14) {
                Text("\(Int((share(people) * 100).rounded()))%").font(Gallery.display(46)).contentTransition(.numericText())
                FigureText(text: line, lines: 2)
            }
            HStack {
                FigureButton(title: "עוד בודק", symbol: "plus", on: people < 10) {
                    Sound.play(.coin)
                    withAnimation(still ? nil : Gallery.land) { people += 1 }
                }
                FigureButton(title: "מחדש", symbol: "arrow.counterclockwise", on: people > 0) { withAnimation(still ? nil : Gallery.land) { people = 0 } }
            }
        }
        .onAppear { if Stagehand.demo { people = 5 } }
    }

    private var line: String {
        switch people {
        case 0: "עשרים תקלות מחכות. כמה אנשים צריך כדי למצוא אותן?"
        case 1: "אדם אחד כבר מצא שש. זה הבודק המשתלם מכולם."
        case 2...4: "כל בודק מוסיף פחות מקודמו, כי הוא נתקל גם במה שכבר ידוע."
        case 5: "כאן כדאי לעצור, לתקן, ולבדוק את הגרסה המתוקנת."
        default: "הבודק הזה הוסיף מעט מאוד. עדיף היה לשמור אותו לסבב הבא."
        }
    }
}

// MARK: Average

/// The average stays where it is while the people leave it.
struct AverageFigure: View {
    @State private var apart = 0.0

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let size = box.size
                ZStack {
                    ForEach(0..<24, id: \.self) { index in
                        let side: Double = index % 2 == 0 ? -1 : 1
                        let jitter = sin(Double(index) * 4.7) * 0.9
                        let minutes = 10 + side * apart * 8 + jitter
                        Image(systemName: "person.fill").font(.title3).foregroundStyle(side < 0 ? Gallery.ochre : .white)
                            .position(x: size.width * minutes / 20, y: 30 + (size.height - 74) * CGFloat(index / 2) / 11)
                    }
                    Path { $0.move(to: CGPoint(x: size.width / 2, y: 0)); $0.addLine(to: CGPoint(x: size.width / 2, y: size.height - 26)) }
                        .stroke(.white, style: StrokeStyle(lineWidth: 3, dash: [6, 5]))
                    Text("הממוצע: 10 דקות").font(.caption.weight(.heavy)).foregroundStyle(Juice.ink).padding(.horizontal, 12).padding(.vertical, 5).background(.white, in: .capsule)
                        .position(x: size.width / 2, y: size.height - 12)
                }
            }
            .frame(height: 230)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            Slider(value: $apart, in: 0...1).tint(Gallery.ochre).accessibilityLabel("המרחק בין שתי הקבוצות")
            FigureText(text: apart < 0.25 ? "כולם משתמשים במערכת כעשר דקות. הממוצע מתאר אותם היטב."
                       : apart < 0.75 ? "הקבוצות נפרדות, והממוצע לא זז."
                       : "חצי מסיימים בשתי דקות וחצי נאבקים שמונה עשרה. הממוצע עדיין עשר, ואיש לא נמצא בו.", lines: 3)
        }
        .onAppear { if Stagehand.demo { apart = 1 } }
    }
}

// MARK: Loud

/// One screen, four levers of the eye, and what happens when all shout.
struct LoudFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var on: Set<Int> = []
    @State private var blur = false

    private let names = ["גודל", "ניגודיות", "מיקום", "משקל"]

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                if on.contains(2) { star }
                Text("הסניף המרכזי").font(.subheadline)
                Text("ההזמנה נקלטה בהצלחה במערכת").font(.subheadline)
                if !on.contains(2) { star }
                Text("מספר הזמנה 40417").font(.subheadline)
                Text("פתוח עד שמונה בערב").font(.subheadline)
            }
            .foregroundStyle(on.contains(1) ? Color.black.opacity(0.42) : Juice.ink)
            .padding(20).frame(maxWidth: .infinity, minHeight: 220, alignment: .leading)
            .background(Juice.paper, in: .rect(cornerRadius: 22))
            .blur(radius: blur ? 5 : 0)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(names.indices, id: \.self) { index in
                    let lit = on.contains(index)
                    Button {
                        Juice.tap(.medium); Sound.play(lit ? .slide : .build)
                        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { if !on.insert(index).inserted { on.remove(index) } }
                    } label: {
                        Label(names[index], systemImage: lit ? "checkmark.circle.fill" : "circle").font(.subheadline.weight(.heavy))
                            .foregroundStyle(lit ? Juice.ink : .white).frame(maxWidth: .infinity, minHeight: 46)
                            .background(lit ? Gallery.ochre : Color.white.opacity(0.18), in: .capsule)
                    }
                    .buttonStyle(Press())
                }
            }
            FigureButton(title: blur ? "לחדד" : "לצמצם עיניים", symbol: "eye.fill") { withAnimation(.easeInOut(duration: 0.35)) { blur.toggle() } }
        }
        .onAppear { if Stagehand.demo { on = [0, 1, 2, 3] } }
    }

    private var star: some View {
        Text("הספר מחכה עד יום חמישי")
            .font(.system(size: on.contains(0) ? 26 : 15, weight: on.contains(3) ? .black : .regular))
            .foregroundStyle(on.contains(1) ? Color.black : Juice.ink)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: Hues

/// The same chart with ordinary eyes, with eyes that do not part red from
/// green, and after a shape was added.
struct HuesFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var other = false
    @State private var shapes = false

    private let late = [0.75, 0.6, 0.62, 0.4, 0.3], early = [0.3, 0.45, 0.38, 0.62, 0.8]

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                ZStack {
                    series(late, box.size, other ? Color(hex: 0x8C7A2E) : Gallery.red, dashed: shapes, symbol: "xmark", name: "איחורים")
                    series(early, box.size, other ? Color(hex: 0x857B3A) : Gallery.green, dashed: false, symbol: "circle.fill", name: "בזמן")
                }
            }
            .frame(height: 170).padding(12).background(Juice.paper, in: .rect(cornerRadius: 22))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            HStack {
                FigureButton(title: other ? "ראייה רגילה" : "עיניים אחרות", symbol: "eye.fill") { withAnimation(.easeInOut(duration: 0.4)) { other.toggle() } }
                FigureButton(title: shapes ? "בלי צורות" : "להוסיף צורה", symbol: "scribble") { Sound.play(.coin); withAnimation(still ? nil : Gallery.land) { shapes.toggle() } }
            }
            FigureText(text: !other ? "קו אדום וקו ירוק. ברור לגמרי, נכון?"
                       : shapes ? "עכשיו הקווים נבדלים גם בצורה ובשם, ואף אחד לא צריך לנחש."
                       : "כך בערך זה נראה למי שלא מבחין בין אדום לירוק. איזה קו הוא האיחורים?", lines: 2)
        }
        .onAppear { if Stagehand.demo { other = true; shapes = true } }
    }

    private func series(_ values: [Double], _ size: CGSize, _ tint: Color, dashed: Bool, symbol: String, name: String) -> some View {
        let spots = values.indices.map { CGPoint(x: size.width * (0.05 + 0.75 * CGFloat($0) / CGFloat(values.count - 1)), y: size.height * (1 - values[$0])) }
        return ZStack {
            Path { path in path.addLines(spots) }.stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: dashed ? [9, 9] : []))
            if shapes {
                ForEach(spots.indices, id: \.self) { Image(systemName: symbol).font(.system(size: 15, weight: .black)).foregroundStyle(tint).position(spots[$0]) }
                Text(name).font(.caption.weight(.heavy)).foregroundStyle(tint).position(x: size.width * 0.91, y: spots.last?.y ?? 0)
            }
        }
    }
}

// MARK: Grow

/// Text that grows inside a box that was measured, and inside one that
/// was allowed to follow.
struct GrowFigure: View {
    @State private var size = 15.0

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                panel("גובה קבוע", fixed: true)
                panel("גובה גמיש", fixed: false)
            }
            .frame(height: 250, alignment: .top)
            Slider(value: $size, in: 13...26).tint(Gallery.ochre).accessibilityLabel("גודל הטקסט")
            FigureText(text: size < 18 ? "בגודל הרגיל שני הכרטיסים נראים זהים. כך הם נראו גם למעצב." : "בכרטיס הימני נעלם דווקא מה שהכי חשוב: עד מתי.", lines: 2)
        }
        .onAppear { if Stagehand.demo { size = 24 } }
    }

    private func panel(_ name: String, fixed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("הספר מחכה לך בסניף המרכזי עד יום חמישי").font(.system(size: size, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: fixed ? 78 : nil, alignment: .topLeading)
                .clipped()
                .padding(12).background(.white, in: .rect(cornerRadius: 14))
                .foregroundStyle(Juice.ink)
            Text(name).font(.caption.weight(.heavy))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: Wave

/// A sentence as it sounded and as it was written down. Row: the words,
/// how long the silence before them was, and what was heard there.
struct WaveFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pick: Int?
    @State private var heard = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("מה שכתוב בתמליל").font(.caption.weight(.heavy))
            Text(rows.map { $0.at(0) }.joined(separator: " ")).font(Gallery.serif(21)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Juice.ink).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: .rect(cornerRadius: 20))
            if heard {
                Text("מה שנשמע בחדר").font(.caption.weight(.heavy))
                TimelineView(.animation(minimumInterval: 1 / 20, paused: still)) { clock in
                    HStack(spacing: 3) {
                        ForEach(0..<42, id: \.self) { bar in
                            let part = min(rows.count - 1, bar * max(1, rows.count) / 42)
                            let quiet = bar % max(1, 42 / max(1, rows.count)) < Int(rows[part].num(1))
                            let beat = abs(sin(Double(bar) * 1.7 + clock.date.timeIntervalSinceReferenceDate * 3))
                            Capsule().fill(quiet ? Gallery.ochre : pick == part ? .white : .white.opacity(0.65)).frame(height: quiet ? 5 : 12 + 40 * beat)
                        }
                    }
                    .frame(height: 58)
                }
                .accessibilityHidden(true)
                HStack(spacing: 8) {
                    ForEach(rows.indices, id: \.self) { index in
                        Button { Juice.tap(); withAnimation(still ? nil : Gallery.snap) { pick = index } } label: {
                            Text(rows[index].at(0)).font(.footnote.weight(.heavy)).lineLimit(2).minimumScaleFactor(0.75).foregroundStyle(pick == index ? Juice.ink : .white)
                                .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 48).background(pick == index ? Gallery.ochre : Color.white.opacity(0.2), in: .rect(cornerRadius: 14))
                        }
                        .buttonStyle(Press())
                    }
                }
                FigureText(text: pick.map { rows[$0].at(2) } ?? "הפסים הצהובים הם שתיקות. הקש על כל חלק של המשפט.", lines: 2)
            } else {
                FigureButton(title: "להקשיב להקלטה", symbol: "waveform") { Sound.play(.jump); withAnimation(still ? nil : Gallery.land) { heard = true } }
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { if Stagehand.demo { heard = true; pick = rows.count - 1 } }
    }
}

// MARK: Squares

/// A sheet folded in eight. Each square opens on one more idea, and the
/// good ones are not the first.
struct SquaresFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var filled = 0

    var body: some View {
        VStack(spacing: 14) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(rows.indices, id: \.self) { index in
                    let open = index < filled
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(open ? Color.white : .white.opacity(0.14))
                        if open {
                            Glyph(name: rows[index].at(0), size: 28).foregroundStyle(index == filled - 1 ? Gallery.red : Juice.ink).transition(still ? .opacity : .scale(scale: 0.2).combined(with: .opacity))
                        } else {
                            Text("\(index + 1)").font(Gallery.display(26)).opacity(0.6)
                        }
                    }
                    .frame(height: 78)
                    .rotation3DEffect(.degrees(open || still ? 0 : 12), axis: (x: 0, y: 1, z: 0))
                }
            }
            .accessibilityHidden(true)
            FigureText(title: filled > 0 ? rows[filled - 1].at(1) : "", text: filled > 0 ? rows[filled - 1].at(2) : "השאלה: איך נוכל לעזור לנועה לא לצאת לחינם?", lines: 2)
            FigureButton(title: filled >= rows.count ? "דף חדש" : "הריבוע הבא", symbol: filled >= rows.count ? "arrow.counterclockwise" : "pencil") {
                Sound.play(filled + 1 == rows.count ? .power : .slide)
                withAnimation(still ? nil : Gallery.land) { filled = filled >= rows.count ? 0 : filled + 1 }
            }
        }
        .onAppear { if Stagehand.demo { filled = rows.count } }
    }
}
