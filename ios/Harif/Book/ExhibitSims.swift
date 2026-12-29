import SwiftUI

/// Small worlds that behave the way the book says the mind behaves.
struct SimLive: View {
    var name: String
    var done: Bool
    var finish: () -> Void

    var body: some View {
        switch name {
        case "fins": FinsSim(finish: finish)
        case "stroop": StroopSim(finish: finish)
        case "passes": PassesSim(finish: finish)
        case "pupil": PupilSim(finish: finish)
        case "michotte": MichotteSim(finish: finish)
        case "golf": GolfSim(finish: finish)
        case "correlate": CorrelateSim(finish: finish)
        case "fade": FadeSim(finish: finish)
        case "corridor": CorridorSim(finish: finish)
        case "match": MatchSim(finish: finish)
        case "average": AverageSim(finish: finish)
        case "walk": WalkCard(finish: finish)
        default: EmptyView()
        }
    }
}

/// A felt table on which the small worlds stand, always left to right.
private struct Stage<Content: View>: View {
    var height: CGFloat
    var light = false
    @ViewBuilder var content: Content
    var body: some View {
        content.frame(maxWidth: .infinity).frame(height: height)
            .background(light ? Loom.cream : Loom.cream.opacity(0.07), in: .rect(cornerRadius: 22)).clipShape(.rect(cornerRadius: 22))
            .environment(\.layoutDirection, .leftToRight)
    }
}

private extension View {
    /// Nothing moves on a table that is scrolled away.
    func awake(_ on: Binding<Bool>) -> some View {
        onScrollVisibilityChange(threshold: 0.05) { on.wrappedValue = $0 }
    }
}

/// The same crowd of numbers every time.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func normal() -> Double {
        let u = Double.random(in: 0.0001...1, using: &self), v = Double.random(in: 0...1, using: &self)
        return (-2 * log(u)).squareRoot() * cos(2 * .pi * v)
    }
}

// MARK: Two lines

private struct FinsSim: View {
    var finish: () -> Void
    @State private var fins = 1.0

    var body: some View {
        VStack(spacing: 12) {
            Stage(height: 210) {
                Canvas { context, size in
                    let half: CGFloat = size.width * 0.27
                    let long: CGFloat = 34 * CGFloat(fins)
                    let rows: [(CGFloat, Bool, Color)] = [(size.height * 0.3, true, Loom.coral), (size.height * 0.7, false, Loom.gold)]
                    for (y, out, color) in rows {
                        var path = Path()
                        path.move(to: CGPoint(x: size.width / 2 - half, y: y))
                        path.addLine(to: CGPoint(x: size.width / 2 + half, y: y))
                        for side: CGFloat in [-1, 1] {
                            let end = CGPoint(x: size.width / 2 + side * half, y: y)
                            let way = (out ? side : -side) * long * 0.8
                            for up: CGFloat in [-1, 1] {
                                path.move(to: end)
                                path.addLine(to: CGPoint(x: end.x + way, y: end.y + up * long * 0.6))
                            }
                        }
                        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    }
                    if fins < 0.05 {
                        for side: CGFloat in [-1, 1] {
                            var rule = Path()
                            rule.move(to: CGPoint(x: size.width / 2 + side * half, y: 20))
                            rule.addLine(to: CGPoint(x: size.width / 2 + side * half, y: size.height - 20))
                            context.stroke(rule, with: .color(Loom.mint), style: StrokeStyle(lineWidth: 2, dash: [4, 6]))
                        }
                    }
                }
            }
            .accessibilityLabel("שני קווים שווים. לאחד כנפיים החוצה ולשני פנימה")
            Slider(value: $fins, in: 0...1).tint(Loom.gold).accessibilityLabel("אורך הכנפיים")
            Text(fins < 0.05 ? "שווים. עכשיו החזר את הכנפיים והבט שוב" : "החלק כדי להוציא את הכנפיים").font(.subheadline.weight(.bold)).foregroundStyle(Loom.quiet)
        }
        .onChange(of: fins < 0.05) { if fins < 0.05 { Juice.success(); finish() } }
    }
}

// MARK: Two columns

/// Both columns, both tasks, against the clock. A column whose words belong
/// to the family of the answer is the one that holds him back.
private struct StroopSim: View {
    var finish: () -> Void
    private struct Item { var bold: Bool; var right: Bool; var first: Bool }
    /// Which words stand in the column, and what he is asked about them.
    private struct Round { var places: Bool; var askPlace: Bool }
    private let rounds = [Round(places: true, askPlace: false), Round(places: false, askPlace: false), Round(places: false, askPlace: true), Round(places: true, askPlace: true)]
    private let length = 8

    @State private var step = -1
    @State private var start = Date.now
    @State private var times: [Double] = []
    @State private var slip = 0

    private static let items: [Item] = {
        var dice = Seeded(state: 11)
        return (0..<32).map { _ in Item(bold: Bool.random(using: &dice), right: Bool.random(using: &dice), first: Bool.random(using: &dice)) }
    }()
    private var over: Bool { times.count >= rounds.count }
    private var round: Round { rounds[min(times.count, rounds.count - 1)] }
    private var item: Item { Self.items[min(31, times.count * length + max(step, 0))] }
    private var word: String { round.places ? (item.first ? "ימין" : "שמאל") : (item.first ? "מודגש" : "רגיל") }

    var body: some View {
        VStack(spacing: 14) {
            Stage(height: 150, light: true) { table }
                .modifier(Shake(turns: CGFloat(slip))).animation(.linear(duration: 0.3), value: slip)
            if over {
                Button("שוב") { step = -1; times = [] }.font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold)
            } else {
                HStack(spacing: 10) {
                    side(round.askPlace ? "שמאל" : "רגיל", false)
                    side(round.askPlace ? "ימין" : "מודגש", true)
                }
                .environment(\.layoutDirection, .leftToRight).opacity(step >= 0 ? 1 : 0.35)
            }
        }
    }

    @ViewBuilder
    private var table: some View {
        if over { score } else if step >= 0 {
            HStack {
                if item.right { Spacer() }
                Text(word).font(.system(size: 34, weight: item.bold ? .black : .light)).foregroundStyle(Loom.night)
                if !item.right { Spacer() }
            }
            .padding(.horizontal, 30).id(step)
        } else {
            Button { step = 0; start = .now; Juice.tap(.medium) } label: {
                VStack(spacing: 6) {
                    Text(round.askPlace ? "איפה היא עומדת, ימין או שמאל?" : "איך היא מודפסת, מודגש או רגיל?").font(Gallery.serif(21))
                    Text("סיבוב \(times.count + 1) מתוך 4. אל תתייחס למה שכתוב").font(.subheadline.weight(.semibold))
                    Text("להתחיל").font(.headline).padding(.top, 4)
                }
                .multilineTextAlignment(.center).foregroundStyle(Loom.night).padding().frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
            }
        }
    }

    private var score: some View {
        VStack(spacing: 10) {
            line("איך מודפסת", easy: times[0], hard: times[1])
            line("איפה עומדת", easy: times[2], hard: times[3])
            Text("בשניות. האדום: המילים באותו טור הן מאותה משפחה כמו התשובה").font(.caption).foregroundStyle(Loom.night.opacity(0.7))
        }
        .multilineTextAlignment(.center).padding(10).environment(\.layoutDirection, .rightToLeft)
    }

    private func line(_ name: String, easy: Double, hard: Double) -> some View {
        HStack(spacing: 16) {
            Text(name).font(.subheadline.weight(.bold)).foregroundStyle(Loom.night)
            Spacer()
            Text(String(format: "%.1f", easy)).font(Gallery.serif(28)).foregroundStyle(Color(hex: 0x19705A))
            Text(String(format: "%.1f", hard)).font(Gallery.serif(28)).foregroundStyle(Color(hex: 0xB23A1E))
        }
        .padding(.horizontal, 12)
    }

    private func side(_ name: String, _ yes: Bool) -> some View {
        Button { answer(yes) } label: { Text(name).font(.headline).foregroundStyle(Loom.sky).frame(maxWidth: .infinity, minHeight: 58).background(Loom.sky.opacity(0.16), in: .rect(cornerRadius: 18)) }
            .buttonStyle(Press()).allowsHitTesting(step >= 0)
    }

    private func answer(_ yes: Bool) {
        guard yes == (round.askPlace ? item.right : item.bold) else { slip += 1; Juice.failure(); return }
        Juice.tap()
        if step < length - 1 { step += 1; return }
        times.append(Date.now.timeIntervalSince(start))
        step = -1
        if over { Sound.play(.build); finish() }
    }
}

// MARK: Count the passes

private struct PassesSim: View {
    var finish: () -> Void
    @State private var start: Date?
    @State private var guess: Int?
    @State private var noticed: Bool?
    @State private var awake = true
    private let length = 15.0
    /// Who holds the bright ball after each pass.
    private let hands = [0, 2, 1, 2, 0, 1, 0, 2, 0, 1, 2, 1, 0]
    private let others = [3, 5, 4, 3, 4, 5, 3, 5, 4, 5, 3, 4, 3]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Stage(height: 230, light: true) {
                if let start {
                    TimelineView(.animation(paused: !awake)) { clock in
                        Canvas { context, size in draw(&context, size, min(length, clock.date.timeIntervalSince(start))) }
                    }
                } else {
                    Button { begin() } label: {
                        VStack(spacing: 8) {
                            Image(systemName: guess == nil ? "play.fill" : "arrow.counterclockwise").font(.largeTitle)
                            Text(guess == nil ? "ספור רק את המסירות של הכדור האדום" : "לצפות שוב").font(.headline)
                        }
                        .foregroundStyle(Loom.night).padding().frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
                    }
                }
            }
            .awake($awake)
            if start == nil, let guess {
                if guess < 0 {
                    Text("כמה מסירות ספרת?").font(.headline)
                    HStack(spacing: 8) {
                        ForEach([10, 11, 12, 13], id: \.self) { count in
                            Button("\(count)") { withAnimation(Gallery.land) { self.guess = count } }.font(.title3.weight(.bold)).foregroundStyle(Loom.sky)
                                .frame(maxWidth: .infinity, minHeight: 50).background(Loom.sky.opacity(0.16), in: .rect(cornerRadius: 16))
                        }
                    }
                } else {
                    Text(guess == 12 ? "נכון, 12." : "היו 12.").font(.headline)
                    if noticed == nil {
                        Text("ראית משהו שלא קשור למשחק?").font(.title3.weight(.semibold))
                        HStack(spacing: 10) {
                            ExhibitButton(title: "כן") { noticed = true; finish() }
                            ExhibitButton(title: "לא. מה היה שם?") { noticed = false; finish() }
                        }
                    } else {
                        Text("ארנבת אפורה חצתה את המגרש לאט, מצד לצד, ונעצרה באמצע. צפה שוב בלי לספור.").font(.body).lineSpacing(5)
                    }
                }
            }
        }
    }

    private func begin() {
        start = .now
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(length + 0.4))
            withAnimation(Gallery.land) { start = nil; if guess == nil { guess = -1 } }
        }
    }

    private func player(_ index: Int, _ time: Double, _ size: CGSize) -> CGPoint {
        let turn = Double(index) * 2 * .pi / 6 + time * 0.35 + sin(time * 0.9 + Double(index)) * 0.35
        let reach = 0.3 + 0.08 * sin(time * 1.3 + Double(index) * 2)
        let across: Double = 0.5 + reach * 1.15 * cos(turn), down: Double = 0.5 + reach * sin(turn)
        return CGPoint(x: size.width * CGFloat(across), y: size.height * CGFloat(down))
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double) {
        // It walks through the middle, slowly, and stops there for a moment.
        var walk: Double = -0.1
        if time > 8.7 { walk = 0.5 + (time - 8.7) / 4 } else if time > 7.5 { walk = 0.5 } else if time > 5 { walk = -0.1 + (time - 5) * 0.24 }
        let moving = time < 7.5 || time > 8.7
        let hop: CGFloat = moving ? CGFloat(abs(sin(time * 6))) * 5 : 0
        hare(&context, CGPoint(x: size.width * CGFloat(walk), y: size.height * 0.56 - hop), sits: !moving)
        for index in 0..<6 {
            felt(&context, player(index, time, size), red: index < 3, step: sin(time * 5 + Double(index) * 1.3))
        }
        let balls: [([Int], Color, Double)] = [(hands, Color(hex: 0xE0321C), 0), (others, Color(hex: 0x2A5DB0), 0.4)]
        for (chain, color, lag) in balls {
            let beat = max(0, (time - lag) / 1.15)
            let index = min(chain.count - 1, Int(beat)), part = CGFloat(min(1, max(0, (beat - Double(index)) * 2 - 1)))
            let from = player(chain[index], time, size), to = player(chain[min(chain.count - 1, index + 1)], time, size)
            let arc: CGFloat = sin(part * .pi) * 22
            let ball = CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part - arc + 6)
            context.fill(Path(ellipseIn: CGRect(x: ball.x - 8, y: ball.y - 8, width: 16, height: 16)), with: .color(color))
        }
    }

    /// A doll of felt: a round body with a stitched edge, a head, two feet.
    private func felt(_ context: inout GraphicsContext, _ spot: CGPoint, red: Bool, step: Double) {
        let cloth = red ? Color(hex: 0xB23A1E) : Color(hex: 0x2B2D42)
        let face = red ? Color(hex: 0xF0C9A4) : Color(hex: 0xC98F63)
        var doll = context
        doll.translateBy(x: spot.x, y: spot.y)
        doll.rotate(by: .degrees(step * 4))
        for side: CGFloat in [-1, 1] {
            let lift: CGFloat = max(0, side * CGFloat(step)) * 3
            doll.fill(Path(ellipseIn: CGRect(x: side * 6 - 5, y: 17 - lift, width: 10, height: 7)), with: .color(Loom.night))
            let arm = CGRect(x: side * 13 - 3.5, y: -3 + side * CGFloat(step) * 2, width: 7, height: 14)
            doll.fill(Path(roundedRect: arm, cornerRadius: 3.5), with: .color(cloth))
        }
        let body = CGRect(x: -12, y: -7, width: 24, height: 28)
        doll.fill(Path(roundedRect: body, cornerRadius: 11), with: .color(cloth))
        let thread = StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2.5, 3])
        doll.stroke(Path(roundedRect: body.insetBy(dx: 2.5, dy: 2.5), cornerRadius: 8.5), with: .color(Loom.cream.opacity(0.8)), style: thread)
        let head = CGRect(x: -8.5, y: -23, width: 17, height: 17)
        doll.fill(Path(ellipseIn: head), with: .color(face))
        doll.stroke(Path(ellipseIn: head.insetBy(dx: 1.5, dy: 1.5)), with: .color(cloth.opacity(0.5)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 2.5]))
        for side: CGFloat in [-1, 1] {
            doll.fill(Path(ellipseIn: CGRect(x: side * 3 - 1.1, y: -16, width: 2.2, height: 2.6)), with: .color(Loom.night))
        }
    }

    /// Grey as the floor of the game, and larger than anyone in it. Whoever
    /// counts looks past it; whoever knows cannot miss it.
    private func hare(_ context: inout GraphicsContext, _ spot: CGPoint, sits: Bool) {
        let wool = Color(hex: 0x9B9484), dark = Color(hex: 0x6E685B)
        var doll = context
        doll.translateBy(x: spot.x, y: spot.y)
        let thread = StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2.5, 3])
        for (lean, back) in [(-22.0, true), (-6.0, false)] {
            var ear = doll
            ear.translateBy(x: back ? 13 : 18, y: -14)
            ear.rotate(by: .degrees(sits ? lean + 10 : lean - 14))
            let shape = CGRect(x: -4, y: -25, width: 8, height: 27)
            ear.fill(Path(ellipseIn: shape), with: .color(back ? dark : wool))
            ear.stroke(Path(ellipseIn: shape.insetBy(dx: 1.8, dy: 2.5)), with: .color(Loom.cream.opacity(0.7)), style: thread)
        }
        doll.fill(Path(ellipseIn: CGRect(x: -31, y: -5, width: 13, height: 13)), with: .color(Loom.cream))
        doll.stroke(Path(ellipseIn: CGRect(x: -31, y: -5, width: 13, height: 13)), with: .color(dark), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
        for x: CGFloat in [-18, 6] {
            doll.fill(Path(roundedRect: CGRect(x: x, y: 11, width: 15, height: 7), cornerRadius: 3.5), with: .color(dark))
        }
        let body = CGRect(x: -25, y: -13, width: 44, height: 29)
        doll.fill(Path(ellipseIn: body), with: .color(wool))
        doll.stroke(Path(ellipseIn: body.insetBy(dx: 2.5, dy: 2.5)), with: .color(Loom.cream.opacity(0.75)), style: thread)
        let head = CGRect(x: 7, y: -19, width: 23, height: 19)
        doll.fill(Path(ellipseIn: head), with: .color(wool))
        doll.stroke(Path(ellipseIn: head.insetBy(dx: 2, dy: 2)), with: .color(Loom.cream.opacity(0.6)), style: thread)
        doll.fill(Path(ellipseIn: CGRect(x: 20, y: -13, width: 3.4, height: 3.8)), with: .color(Loom.night))
        doll.fill(Path(ellipseIn: CGRect(x: 28, y: -10, width: 3, height: 3)), with: .color(dark))
    }
}

// MARK: The pupil

private struct PupilSim: View {
    var finish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var digits = 1.0
    @State private var awake = true

    private var load: Int { Int(digits.rounded()) }
    private var open: Double { load <= 7 ? 0.24 + Double(load) * 0.058 : max(0.3, 0.64 - Double(load - 7) * 0.12) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 200) {
                TimelineView(.animation(paused: !awake || still)) { clock in
                    let time = clock.date.timeIntervalSinceReferenceDate
                    let hole = CGFloat(132 * open * (1 + 0.025 * sin(time * 3)))
                    let blink = max(0.06, 1 - pow(max(0, sin(time * 0.9)), 90) * 0.95)
                    ZStack {
                        Eye().fill(Loom.cream)
                        Circle().fill(RadialGradient(colors: [Loom.sky, Color(hex: 0x25477F)], center: .center, startRadius: 10, endRadius: 66)).frame(width: 132, height: 132)
                        Circle().fill(.black).frame(width: hole, height: hole)
                        Circle().fill(.white.opacity(0.85)).frame(width: 15, height: 15).offset(x: 24, y: -26)
                    }
                    .clipShape(Eye()).frame(width: 260, height: 140).scaleEffect(y: blink)
                }
            }
            .awake($awake)
            .animation(.spring(response: 0.5, dampingFraction: 0.6), value: load)
            HStack(alignment: .firstTextBaseline) {
                Text("\(load)").font(Gallery.display(46)).foregroundStyle(load > 7 ? Loom.coral : Loom.gold).contentTransition(.numericText())
                Text(load > 7 ? "ספרות. הוא ויתר" : (load > 5 ? "ספרות. קרוב לקצה" : "ספרות להחזיק")).font(.headline).foregroundStyle(Loom.quiet)
            }
            Slider(value: $digits, in: 1...10, step: 1).tint(load > 7 ? Loom.coral : Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("כמה ספרות לזכור")
        }
        .onChange(of: load) {
            Juice.tap(load > 7 ? .heavy : .soft)
            if load > 8 { finish() }
        }
    }

    private struct Eye: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.42))
                path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY), control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.42))
            }
        }
    }
}

// MARK: One ball meets another

private struct MichotteSim: View {
    var finish: () -> Void
    @State private var delay = 0.0
    @State private var start = Date.distantPast
    @State private var tried: Set<Int> = []
    @State private var running = false
    @State private var awake = true
    @State private var beats: Task<Void, Never>?
    /// Seconds from the launch to the touch.
    private let reach = 0.7

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 130, light: true) {
                TimelineView(.animation(paused: !running || !awake)) { clock in
                    Canvas { context, size in
                        let time: Double = running ? clock.date.timeIntervalSince(start) : 60
                        let meet: CGFloat = size.width * 0.5, r: CGFloat = 17
                        let first = CGFloat(min(1, max(0, time / reach)))
                        let second = CGFloat(min(1, max(0, (time - reach - delay) / reach)))
                        let a: CGFloat = 24 + (meet - r - 24) * first
                        let b: CGFloat = meet + r + (size.width - 24 - meet - r) * second
                        let pair: [(CGFloat, Color)] = [(a, Color(hex: 0xB23A1E)), (b, Color(hex: 0x2A5DB0))]
                        for (x, color) in pair {
                            context.fill(Path(ellipseIn: CGRect(x: x - r, y: size.height / 2 - r, width: r * 2, height: r * 2)), with: .color(color))
                        }
                    }
                }
            }
            .awake($awake)
            .accessibilityLabel("כדור אדום מגיע אל כדור כחול, והכחול יוצא לדרך")
            HStack {
                ExhibitButton(title: "לשגר") { launch() }
                Spacer()
                Text("השהיה \(Int(delay * 1000)) אלפיות").font(.subheadline.weight(.bold)).foregroundStyle(Loom.quiet).monospacedDigit()
            }
            Slider(value: $delay, in: 0...1, step: 0.05) { editing in if !editing { launch() } }.tint(Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("השהיה אחרי המגע")
        }
        .onDisappear { beats?.cancel() }
    }

    private func launch() {
        // The ear is stricter than the eye about when two things touch.
        Sound.warm()
        start = .now
        running = true
        tried.insert(Int(delay * 4))
        let enough = tried.count >= 3 || (tried.contains(0) && delay > 0.3)
        let wait = delay
        beats?.cancel()
        beats = Task { @MainActor in
            try? await Task.sleep(for: .seconds(reach))
            guard !Task.isCancelled else { return }
            Sound.play(.tock)
            Juice.tap(.rigid)
            if wait > 0 {
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                Sound.play(.tock, volume: 0.7)
                Juice.tap(.soft)
            }
            try? await Task.sleep(for: .seconds(reach + 0.2))
            guard !Task.isCancelled else { return }
            running = false
            if enough { finish() }
        }
    }
}

// MARK: Two days of golf

/// A tray that can be shaken. Every player is a felt peg, and its height is
/// skill: it stays where it is. The glass beads on it are the luck of the day.
private struct GolfSim: View {
    var finish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var day = 0
    /// How many beads lie on every peg: on the first day, before the last shake, and now.
    @State private var first: [Int] = []
    @State private var before: [Int] = []
    @State private var beads: [Int] = []
    @State private var luckShare = 0.6
    @State private var seed: UInt64 = 40
    @State private var began: Date?
    @State private var shaker = Shaker()

    private static let count = 24
    private static let skill: [Double] = {
        var people = Seeded(state: 7)
        return (0..<GolfSim.count).map { _ in min(2.2, max(-2.2, people.normal())) }
    }()
    /// The beads rattle for this long, and then the new ones land.
    private let rattle = 0.65
    private let whole = 1.5

    /// Steps above the average player, in skill and in beads together.
    private func worth(_ index: Int, _ luck: [Int]) -> Double {
        let own: Double = Self.skill[index] * (1 - luckShare).squareRoot()
        let lucky: Double = (Double(luck[safe: index] ?? 4) - 4) * 0.6 * luckShare.squareRoot()
        return own + lucky
    }

    /// The best and the worst of the first day. They are marked, and stay marked.
    private var ends: (best: [Int], worst: [Int]) {
        guard first.count == Self.count else { return ([], []) }
        let order = (0..<Self.count).sorted { a, b in
            let left = worth(a, first), right = worth(b, first)
            return left == right ? a < b : left > right
        }
        return (Array(order.prefix(5)), Array(order.suffix(5)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 250) {
                TimelineView(.animation(paused: began == nil)) { clock in
                    Canvas { context, size in
                        let time: Double = began.map { clock.date.timeIntervalSince($0) } ?? whole
                        draw(&context, size, time)
                    }
                }
            }
            .accessibilityLabel("מגש עם 24 יתדות לבד. גובה היתד הוא היכולת, וחרוזי הזכוכית שעליה הם המזל של היום")
            HStack {
                Text(day == 0 ? "יום ראשון" : (day == 1 ? "יום שני" : "יום \(day + 1)")).font(Gallery.serif(22)).foregroundStyle(Loom.gold)
                Spacer()
                ExhibitButton(title: day == 0 ? "ליום השני" : "עוד יום") { shake() }
            }
            Text(day == 0 ? "נער את הטלפון, או הקש. היתדות יישארו במקומן, והחרוזים יתחלפו." : "הקו המקווקו מעל כל יתד מסומנת הוא המקום שלה ביום הראשון.")
                .font(.subheadline).foregroundStyle(Loom.quiet)
            summary
            HStack { Text("הכול יכולת"); Spacer(); Text("הכול מזל") }.font(.footnote.weight(.bold)).foregroundStyle(Loom.quiet).environment(\.layoutDirection, .leftToRight)
            Slider(value: $luckShare, in: 0...1).tint(Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("כמה מהתוצאה היא מזל")
            if day > 0 {
                Button("מהתחלה, עם יום ראשון חדש") { deal() }.font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold)
            }
        }
        .onAppear { if beads.isEmpty { deal() } }
        .onScrollVisibilityChange(threshold: 0.4) { seen in
            if seen { shaker.start { shake() } } else { shaker.stop() }
        }
        .onDisappear { shaker.stop() }
    }

    private func roll() -> [Int] {
        var dice = Seeded(state: seed)
        seed += 1
        return (0..<Self.count).map { _ in min(8, max(0, Int((dice.normal() / 0.6 + 4).rounded()))) }
    }

    private func deal() {
        guard began == nil else { return }
        let luck = roll()
        first = luck
        before = luck
        beads = luck
        day = 0
    }

    private func shake() {
        guard began == nil, !beads.isEmpty else { return }
        before = beads
        beads = roll()
        day += 1
        Sound.play(.beads)
        Juice.tap(.rigid)
        guard !still else {
            finish()
            return
        }
        began = .now
        Task { @MainActor in
            for step in 0..<4 {
                try? await Task.sleep(for: .milliseconds(130))
                Juice.tap(step % 2 == 0 ? .light : .rigid)
            }
            try? await Task.sleep(for: .milliseconds(330))
            Sound.play(.beads, volume: 0.6)
            Juice.tap(.soft)
            try? await Task.sleep(for: .milliseconds(700))
            began = nil
            finish()
        }
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double) {
        let column: CGFloat = (size.width - 20) / CGFloat(Self.count)
        let floor: CGFloat = size.height - 14
        let unit: CGFloat = 21
        let pitch: CGFloat = unit * 0.6 * CGFloat(luckShare.squareRoot())
        let grip: CGFloat = unit * CGFloat((1 - luckShare).squareRoot())
        let base: CGFloat = 62
        let marks = ends
        let shaking = time < rattle
        let luck = shaking ? before : beads

        let middle: CGFloat = floor - base - 4 * pitch
        var line = Path()
        line.move(to: CGPoint(x: 8, y: middle))
        line.addLine(to: CGPoint(x: size.width - 8, y: middle))
        context.stroke(line, with: .color(Loom.cream.opacity(0.4)), style: StrokeStyle(lineWidth: 1.2, dash: [2, 5]))

        for index in 0..<Self.count {
            let x: CGFloat = 10 + (CGFloat(index) + 0.5) * column
            let good = marks.best.contains(index), bad = marks.worst.contains(index)
            let color: Color = good ? Loom.mint : (bad ? Loom.coral : Loom.quiet.opacity(0.6))
            let tall: CGFloat = base + CGFloat(Self.skill[index]) * grip
            peg(&context, x, floor, tall, column * 0.62, color)

            let count = luck[safe: index] ?? 0
            let wide: CGFloat = max(2, min(column - 2, pitch))
            if pitch > 1 {
                for bead in 0..<count {
                    let rest: CGFloat = floor - tall - (CGFloat(bead) + 0.5) * pitch
                    let away = shaking ? jitter(index, bead, time) : drop(index, bead, time)
                    self.bead(&context, CGPoint(x: x + away.width, y: rest + away.height), wide, good ? Loom.mint : (bad ? Loom.coral : Loom.sky))
                }
            }
            // Where the first day left the ones that are marked.
            if (good || bad) && day > 0 {
                let was: CGFloat = floor - tall - CGFloat(first[safe: index] ?? 0) * pitch
                var cap = Path()
                cap.move(to: CGPoint(x: x - column * 0.5, y: was))
                cap.addLine(to: CGPoint(x: x + column * 0.5, y: was))
                context.stroke(cap, with: .color(color), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 4]))
            }
        }
    }

    private func peg(_ context: inout GraphicsContext, _ x: CGFloat, _ floor: CGFloat, _ tall: CGFloat, _ wide: CGFloat, _ color: Color) {
        let box = CGRect(x: x - wide / 2, y: floor - tall, width: wide, height: tall)
        context.fill(Path(roundedRect: box, cornerRadius: wide * 0.4), with: .color(color))
        var seam = Path()
        seam.move(to: CGPoint(x: x, y: floor - tall + 5))
        seam.addLine(to: CGPoint(x: x, y: floor - 4))
        context.stroke(seam, with: .color(Loom.night.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
    }

    private func bead(_ context: inout GraphicsContext, _ spot: CGPoint, _ wide: CGFloat, _ color: Color) {
        let box = CGRect(x: spot.x - wide / 2, y: spot.y - wide / 2, width: wide, height: wide)
        context.fill(Path(ellipseIn: box), with: .color(color.opacity(0.55)))
        context.stroke(Path(ellipseIn: box), with: .color(color), lineWidth: 1)
        let shine = CGRect(x: spot.x - wide * 0.26, y: spot.y - wide * 0.3, width: wide * 0.28, height: wide * 0.28)
        context.fill(Path(ellipseIn: shine), with: .color(.white.opacity(0.85)))
    }

    /// Loose glass: every bead hops to its own beat, higher the higher it lies.
    private func jitter(_ index: Int, _ bead: Int, _ time: Double) -> CGSize {
        let own = Double(index * 7 + bead * 3)
        let up: Double = abs(sin(time * 24 + own)) * (4 + Double(bead) * 3)
        let side: Double = sin(time * 31 + own * 1.7) * 2.5
        return CGSize(width: side, height: -up)
    }

    /// The new ones fall from above, the lower ones first.
    private func drop(_ index: Int, _ bead: Int, _ time: Double) -> CGSize {
        let late: Double = Double(bead) * 0.035 + Double((index * 5) % 7) * 0.02
        let part: Double = min(1, max(0, (time - rattle - late) / 0.36))
        return CGSize(width: 0, height: -230 * (1 - part * part))
    }

    /// The scores change on the board only after the beads have landed.
    private var summary: some View {
        let marks = ends
        let luck = began == nil ? beads : before
        func mean(_ list: [Int]) -> String {
            guard !list.isEmpty else { return "" }
            let sum: Double = list.reduce(0.0) { $0 + worth($1, luck) }
            return String(format: "%.1f", 72 - 5 * sum / Double(list.count))
        }
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label("חמשת הראשונים \(mean(marks.best))", systemImage: "circle.fill").foregroundStyle(Loom.mint)
                Spacer()
                Label("האחרונים \(mean(marks.worst))", systemImage: "circle.fill").foregroundStyle(Loom.coral)
            }
            .font(.subheadline.weight(.bold)).monospacedDigit()
            Text("ממוצע חבטות, ובגולף מעט זה טוב. הקו לרוחב המגש הוא 72, האמצע.").font(.caption).foregroundStyle(Loom.quiet)
        }
    }
}

// MARK: A cloud of points

private struct CorrelateSim: View {
    var finish: () -> Void
    @State private var r = 0.9
    @State private var visited: Set<Int> = []
    private static let cloud: [(Double, Double)] = {
        var dice = Seeded(state: 21)
        return (0..<140).map { _ in (dice.normal(), dice.normal()) }
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 270) {
                Canvas { context, size in
                    let mid = CGPoint(x: size.width / 2, y: size.height / 2), unit = min(size.width, size.height) / 6.4
                    var axes = Path()
                    axes.move(to: CGPoint(x: 10, y: mid.y)); axes.addLine(to: CGPoint(x: size.width - 10, y: mid.y))
                    axes.move(to: CGPoint(x: mid.x, y: 10)); axes.addLine(to: CGPoint(x: mid.x, y: size.height - 10))
                    context.stroke(axes, with: .color(Loom.quiet.opacity(0.4)), lineWidth: 1)
                    let slope = CGFloat(r), rest = max(0, 1 - r * r).squareRoot()
                    for (east, noise) in Self.cloud {
                        let x = CGFloat(east), y = CGFloat(r * east + rest * noise)
                        let spot = CGPoint(x: mid.x + x * unit, y: mid.y - y * unit)
                        context.fill(Path(ellipseIn: CGRect(x: spot.x - 3.5, y: spot.y - 3.5, width: 7, height: 7)), with: .color(abs(x - 2) < 0.45 ? Loom.gold : Loom.sky.opacity(0.55)))
                    }
                    // The same person, two steps above the middle in one thing: where is he expected in the other?
                    let from = CGPoint(x: mid.x + 2 * unit, y: mid.y), to = CGPoint(x: mid.x + 2 * unit, y: mid.y - 2 * slope * unit)
                    var equal = Path()
                    equal.move(to: CGPoint(x: mid.x - 3 * unit, y: mid.y + 3 * unit)); equal.addLine(to: CGPoint(x: mid.x + 3 * unit, y: mid.y - 3 * unit))
                    context.stroke(equal, with: .color(Loom.cream.opacity(0.25)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 6]))
                    var guess = Path()
                    guess.move(to: CGPoint(x: mid.x - 3 * unit, y: mid.y + 3 * slope * unit)); guess.addLine(to: CGPoint(x: mid.x + 3 * unit, y: mid.y - 3 * slope * unit))
                    context.stroke(guess, with: .color(Loom.mint), lineWidth: 3)
                    var rise = Path()
                    rise.move(to: from); rise.addLine(to: to)
                    context.stroke(rise, with: .color(Loom.gold), lineWidth: 4)
                    context.fill(Path(ellipseIn: CGRect(x: to.x - 9, y: to.y - 9, width: 18, height: 18)), with: .color(Loom.gold))
                }
            }
            .accessibilityLabel("ענן נקודות. ככל שהמתאם יורד, הניבוי מתקרב לאמצע")
            HStack(alignment: .firstTextBaseline) {
                Text(String(format: "%.1f", r)).font(Gallery.display(44)).foregroundStyle(Loom.mint).contentTransition(.numericText())
                Text("מתאם").font(.headline).foregroundStyle(Loom.quiet)
                Spacer()
                Text("2 מעל הממוצע כאן, \(String(format: "%.1f", 2 * r)) צפוי שם").font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold)
            }
            Slider(value: $r, in: 0...1, step: 0.1).tint(Loom.mint).environment(\.layoutDirection, .leftToRight).accessibilityLabel("המתאם")
        }
        .onChange(of: r) {
            Juice.tap(.soft)
            visited.insert(Int((r * 10).rounded()))
            if visited.count >= 5 || r == 0 { finish() }
        }
    }
}

// MARK: How clear is it

private struct FadeSim: View {
    var finish: () -> Void
    @State private var clear = 1.0
    @State private var moved = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 150, light: true) {
                Text("רוב הכבישים בנורווגיה נסללו לפני 1970")
                    .font(.system(size: 19 + 8 * clear, weight: clear > 0.6 ? .bold : .light, design: .default)).italic(clear < 0.35)
                    .foregroundStyle(Color(hex: 0x231F1A).opacity(0.14 + 0.86 * clear)).blur(radius: (1 - clear) * 1.6)
                    .multilineTextAlignment(.center).padding(20)
            }
            Text(clear > 0.7 ? "כאן הוא נשמע כמו עובדה" : (clear > 0.35 ? "כאן הוא נשמע כמו טענה" : "כאן אתה כבר מתאמץ, ושואל מי אמר")).font(.headline).foregroundStyle(Loom.gold).contentTransition(.opacity)
            Slider(value: $clear, in: 0...1) { editing in if !editing { moved += 1; if moved >= 2 || clear < 0.35 { finish() } } }
                .tint(Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("בהירות המשפט")
            Text("המשפט הומצא לצורך ההדגמה. אין לנו מושג אם הוא נכון.").font(.footnote).foregroundStyle(Loom.quiet)
        }
    }
}

// MARK: Three figures in a corridor

private struct CorridorSim: View {
    var finish: () -> Void
    @State private var slide = 0.0
    @State private var wide: CGFloat = 320
    private let places: [CGFloat] = [0.2, 0.47, 0.73]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 230, light: true) {
                Canvas { context, size in
                    let gone = CGPoint(x: size.width * 0.98, y: size.height * 0.3)
                    var room = Path()
                    for y: CGFloat in [0, 0.25, 0.75, 1] { room.move(to: CGPoint(x: 0, y: size.height * (y * 1.5 - 0.2))); room.addLine(to: gone) }
                    for step in 1...7 {
                        let part = CGFloat(1 - pow(0.68, Double(step)))
                        let x = gone.x * part
                        room.move(to: CGPoint(x: x, y: size.height * -0.2 * (1 - part) + gone.y * part))
                        room.addLine(to: CGPoint(x: x, y: size.height * 1.3 * (1 - part) + gone.y * part))
                    }
                    context.stroke(room, with: .color(Loom.night.opacity(0.28)), lineWidth: 1.2)
                    let tall = size.height * 0.3
                    let feet = places.map { size.height * (0.93 - $0 * 0.45) }
                    for index in places.indices { figure(&context, CGPoint(x: size.width * places[index], y: feet[index]), tall, Loom.night) }
                    // The nearest one, on its way to the farthest.
                    let way = CGFloat(slide)
                    let x = places[0] + (places[2] - places[0]) * way, foot = feet[0] + (feet[2] - feet[0]) * way
                    figure(&context, CGPoint(x: size.width * x, y: foot), tall, Color(hex: 0xB23A1E).opacity(0.75))
                }
                .contentShape(.rect)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
                .gesture(Sideways(changed: { drag(to: $0) }))
            }
            .accessibilityLabel("שלוש דמויות שוות בגובהן במסדרון")
            Text(slide > 0.97 ? "אותו גובה בדיוק" : "החלק את הדמות האדומה אל הרחוקה").font(.headline).foregroundStyle(slide > 0.97 ? Loom.mint : Loom.gold)
            Slider(value: $slide, in: 0...1).tint(Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("מיקום הדמות")
        }
        .onChange(of: slide > 0.97) { if slide > 0.97 { Juice.success(); finish() } }
    }

    /// The red figure stands under the finger, between the nearest and the farthest.
    private func drag(to spot: CGPoint) {
        let across: CGFloat = spot.x / max(wide, 1)
        let way: CGFloat = (across - places[0]) / (places[2] - places[0])
        slide = Double(min(1, max(0, way)))
    }

    private func figure(_ context: inout GraphicsContext, _ foot: CGPoint, _ tall: CGFloat, _ color: Color) {
        let head = tall * 0.2, wide = tall * 0.26
        context.fill(Path(ellipseIn: CGRect(x: foot.x - head / 2, y: foot.y - tall, width: head, height: head)), with: .color(color))
        context.fill(Path(roundedRect: CGRect(x: foot.x - wide / 2, y: foot.y - tall + head * 1.1, width: wide, height: tall * 0.42), cornerRadius: wide * 0.3), with: .color(color))
        for side: CGFloat in [-1, 1] {
            context.fill(Path(roundedRect: CGRect(x: foot.x + side * wide * 0.25 - wide * 0.16, y: foot.y - tall * 0.42, width: wide * 0.32, height: tall * 0.42), cornerRadius: 3), with: .color(color))
        }
    }
}

// MARK: One strength, four scales

private struct MatchSim: View {
    var finish: () -> Void
    @State private var force = 0.2
    @State private var held = false
    @State private var tone = Tone()
    private let heights = ["1.60 מ׳", "1.75 מ׳", "1.88 מ׳", "1.98 מ׳", "2.12 מ׳"]
    private let deeds = ["חנה במקום אסור", "גנב אופניים", "פרץ לבית", "שדד באיומים", "רצח"]
    private let sounds = ["לחישה", "שיחה", "קריאה", "צעקה", "צרחה"]
    private var step: Int { min(4, Int(force * 5)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom, spacing: 12) {
                scale("גובה", heights[step]) { Capsule().fill(Loom.sky).frame(width: 26, height: CGFloat(24 + 96 * force)) }
                scale("צבע", ["ורוד", "אדמדם", "אדום", "אדום כהה", "ארגמן"][step]) {
                    Circle().fill(Color(hue: 0.985, saturation: 0.2 + 0.8 * force, brightness: 1 - 0.45 * force)).frame(width: 72, height: 72)
                }
                scale("קול", sounds[step]) {
                    HStack(spacing: 4) { ForEach(0..<5, id: \.self) { Capsule().fill(Double($0) / 5 < force ? Loom.gold : Loom.cream.opacity(0.15)).frame(width: 7, height: 18 + CGFloat($0) * 17) } }
                }
            }
            Text(deeds[step]).font(Gallery.serif(28)).foregroundStyle(Loom.coral).frame(maxWidth: .infinity).contentTransition(.opacity)
            Slider(value: $force, in: 0...1) { editing in
                held = editing
                if editing { sing() } else {
                    tone.hush()
                    if step == 4 { finish() }
                }
            }
            .tint(Loom.coral).environment(\.layoutDirection, .leftToRight).accessibilityLabel("עוצמה").accessibilityValue(deeds[step])
        }
        .animation(Gallery.snap, value: step)
        .onChange(of: step) {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 0.2 + 0.8 * force)
            if step == 4 && !held { finish() }
        }
        .onChange(of: force) { if held { sing() } }
        .onDisappear { tone.hush() }
    }

    private func sing() { tone.sound(force, pitch: 130 + 210 * force) }

    private func scale<Picture: View>(_ name: String, _ value: String, @ViewBuilder _ picture: () -> Picture) -> some View {
        VStack(spacing: 6) {
            picture().frame(height: 124, alignment: .bottom)
            Text(value).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
            Text(name).font(.caption).foregroundStyle(Loom.quiet)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: The mean and the sum

private struct AverageSim: View {
    var finish: () -> Void
    @State private var mean = 0.3
    @State private var sum = 0.3
    @State private var part = 0
    private let lines = [0.42, 0.66, 0.31, 0.58, 0.49, 0.72, 0.38]
    private var realMean: Double { lines.reduce(0, +) / Double(lines.count) }
    private var realSum: Double { lines.reduce(0, +) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stage(height: 200) {
                Canvas { context, size in
                    for (index, length) in lines.enumerated() {
                        let angle = CGFloat(index) * 1.9, long = size.height * 0.63 * CGFloat(length)
                        let mid = CGPoint(x: size.width * (0.1 + 0.133 * CGFloat(index)), y: size.height * (index % 2 == 0 ? 0.32 : 0.55))
                        var path = Path()
                        path.move(to: CGPoint(x: mid.x - cos(angle) * long / 2, y: mid.y - sin(angle) * long / 2))
                        path.addLine(to: CGPoint(x: mid.x + cos(angle) * long / 2, y: mid.y + sin(angle) * long / 2))
                        context.stroke(path, with: .color(Loom.sky), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    }
                    // His line, drawn to the same measure; the sum is drawn in tenths of it.
                    let long: CGFloat = part < 2 ? size.height * 0.63 * CGFloat(mean) : (size.width - 40) * CGFloat(sum)
                    bar(&context, y: size.height * 0.88, size, long, Loom.gold)
                    if part == 1 || part == 3 {
                        let real: CGFloat = part == 1 ? size.height * 0.63 * CGFloat(realMean) : (size.width - 40) * CGFloat(realSum / 6)
                        bar(&context, y: size.height * 0.95, size, real, Loom.mint)
                    }
                }
            }
            .accessibilityLabel("שבעה קווים בכיוונים שונים")
            switch part {
            case 0:
                Text("אורך ממוצע: כוון את הקו הצהוב").font(.headline)
                Slider(value: $mean, in: 0.1...1).tint(Loom.gold).environment(\.layoutDirection, .leftToRight)
                ExhibitButton(title: "זה הממוצע") { part = 1; Sound.play(.coin) }
            case 1:
                Text("טעית ב־\(miss(mean, realMean)) אחוז").font(Gallery.serif(24)).foregroundStyle(Loom.mint)
                ExhibitButton(title: "ועכשיו הסכום") { part = 2 }
            case 2:
                Text("אורך כולל: מלוא הרוחב הוא שישה קווים ארוכים ברצף").font(.headline)
                Slider(value: $sum, in: 0.05...1).tint(Loom.gold).environment(\.layoutDirection, .leftToRight)
                ExhibitButton(title: "זה הסכום") { part = 3; Sound.play(.coin); finish() }
            default:
                Text("בממוצע טעית ב־\(miss(mean, realMean)) אחוז, ובסכום ב־\(miss(sum, realSum / 6)) אחוז").font(Gallery.serif(22)).foregroundStyle(Loom.mint)
            }
        }
    }

    private func miss(_ mine: Double, _ real: Double) -> Int { Int((abs(mine - real) / real * 100).rounded()) }

    private func bar(_ context: inout GraphicsContext, y: CGFloat, _ size: CGSize, _ long: CGFloat, _ color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: size.width / 2 - long / 2, y: y))
        path.addLine(to: CGPoint(x: size.width / 2 + long / 2, y: y))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 6, lineCap: .round))
    }
}

// MARK: Up from the chair

/// The one exhibit that cannot be done sitting still, though it can be done sitting.
private struct WalkCard: View {
    var finish: () -> Void
    @State private var open = false

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: "figure.walk").font(.system(size: 34, weight: .bold)).foregroundStyle(Loom.night)
                .frame(width: 72, height: 72).background(Loom.gold, in: .circle).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text("קום מהכיסא").font(Gallery.serif(22))
                Text("חצי דקה של הליכה, והטלפון סופר. אפשר גם בישיבה.").font(.subheadline).foregroundStyle(Loom.quiet)
                ExhibitButton(title: "לצאת לדרך") { open = true }
            }
            Spacer(minLength: 0)
        }
        .fullScreenCover(isPresented: $open) {
            WalkPlay {
                open = false
                finish()
            }
        }
    }
}
