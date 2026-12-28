import SwiftUI

/// The map of the book, drawn as yarn. Three thin threads come down and are
/// tied into one knot at chapter 9, and from it the branches fall, each in
/// the shape of what it says.
struct LoomMap: View {
    /// Chapters that are already tied, and those whose knot has gone slack.
    var tied: Set<Int>
    var slack: Set<Int> = []
    var next: Int?
    /// One crossing idea to light up; the rest dims.
    var idea: Int?
    /// On a blank map the words are hidden, except those already recalled.
    var blank = false
    var recalled: Set<Int> = []
    var tap: ((Int) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var still

    static let height: CGFloat = 1130

    // MARK: Where things hang

    /// Across as a share of the width, down in points. Drawn from the left.
    struct Strand {
        var points: [(x: CGFloat, y: CGFloat, chapter: Int?)]
        var color: Color
        var taut = false
    }

    static let strands: [Strand] = [
        Strand(points: [(0.84, -30, nil), (0.80, 100, 1), (0.88, 215, 2), (0.76, 330, 3), (0.72, 440, nil), (0.5, 540, 9)], color: Loom.gold),
        Strand(points: [(0.30, -30, nil), (0.34, 90, 4), (0.15, 190, 5), (0.32, 295, 6), (0.16, 400, 7), (0.30, 490, nil), (0.5, 540, 9)], color: Loom.coral),
        Strand(points: [(0.56, -30, nil), (0.60, 170, nil), (0.52, 300, nil), (0.54, 410, 8), (0.5, 540, 9)], color: Loom.mint),
    ]

    static let branches: [Strand] = [
        // Judging: it meanders by chance, and then pulls itself straight, too sure.
        Strand(points: [(0.5, 540, 9), (0.70, 610, nil), (0.88, 680, 10), (0.74, 712, 11), (0.90, 744, 12), (0.76, 776, 13), (0.90, 808, 14), (0.78, 838, 15),
                        (0.90, 864, 16), (0.80, 900, 17), (0.88, 946, 18)], color: Loom.sky),
        Strand(points: [(0.88, 946, 18), (0.858, 975, 19), (0.836, 1004, 20), (0.814, 1033, 21), (0.792, 1062, 22), (0.770, 1091, 23), (0.75, 1118, 24)], color: Loom.sky, taut: true),
        // Choosing: level at first, and then a steep fall below zero.
        Strand(points: [(0.5, 540, 9), (0.50, 640, nil), (0.57, 690, 25), (0.52, 712, 26), (0.47, 760, 27), (0.455, 806, 28), (0.45, 852, 29), (0.45, 898, 30),
                        (0.45, 944, 31), (0.45, 990, 32), (0.45, 1036, 33), (0.45, 1082, 34)], color: Loom.lilac),
        // Two selves: one thread that parts in two.
        Strand(points: [(0.5, 540, 9), (0.32, 640, nil), (0.18, 720, nil), (0.18, 790, 35), (0.09, 890, 36), (0.08, 1010, nil)], color: Loom.coral),
        Strand(points: [(0.18, 790, 35), (0.27, 890, 37), (0.28, 1010, 38)], color: Loom.mint),
    ]

    static func place(_ chapter: Int, width: CGFloat) -> CGPoint {
        for strand in strands + branches {
            if let spot = strand.points.first(where: { $0.chapter == chapter }) { return CGPoint(x: spot.x * width, y: spot.y) }
        }
        return .zero
    }

    var body: some View {
        GeometryReader { box in
            let width = box.size.width
            ZStack(alignment: .topLeading) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { clock in
                    let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3_600)
                    Canvas { context, _ in draw(&context, width: width, time: time) }
                }
                .accessibilityHidden(true)
                titles(width)
                ForEach(Book.shared.chapters) { chapter in
                    knot(chapter).position(Self.place(chapter.number, width: width))
                }
            }
        }
        .frame(height: Self.height)
        // The map is a picture: it does not turn around with the language.
        .environment(\.layoutDirection, .leftToRight)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    // MARK: Yarn

    private func draw(_ context: inout GraphicsContext, width: CGFloat, time: Double) {
        for strand in Self.branches {
            yarn(&context, strand, width: width, time: time, woven: strand.points.contains { $0.chapter == 17 } && tied.contains(17) ? 0.95 : 0)
            for spot in strand.points {
                guard let number = spot.chapter, Book.shared.chapter(number) == nil else { continue }
                let later = Book.shared.later.first { $0.number == number }
                let lit = idea != nil && later?.idea == idea
                let radius: CGFloat = lit ? 6 : 3.4
                let color = lit ? Loom.ideas[later?.idea ?? 0] : Loom.quiet.opacity(idea == nil ? 0.75 : 0.25)
                context.fill(Path(ellipseIn: CGRect(x: spot.x * width - radius, y: spot.y - radius, width: radius * 2, height: radius * 2)), with: .color(color))
            }
        }
        for strand in Self.strands {
            // The thread is woven down to the last tied chapter on it.
            let own = strand.points.enumerated().filter { $0.element.chapter != nil && $0.element.chapter != 9 }
            let reached = own.prefix { tied.contains($0.element.chapter ?? 0) }.last?.offset
            let all = own.allSatisfy { tied.contains($0.element.chapter ?? 0) }
            let end = all ? strand.points.count - 1 : (reached ?? 0)
            yarn(&context, strand, width: width, time: time, woven: Double(end) / Double(strand.points.count - 1))
        }
    }

    /// Three fibres twisted around one path. What is not woven yet is a dotted line.
    private func yarn(_ context: inout GraphicsContext, _ strand: Strand, width: CGFloat, time: Double, woven: Double) {
        let anchors = strand.points.map { CGPoint(x: $0.x * width, y: $0.y) }
        let line = Self.curve(anchors, steps: 16)
        let cut = Int(Double(line.count - 1) * woven)
        let dim = idea == nil ? 1.0 : 0.35
        if cut < line.count - 1 {
            var rest = Path()
            rest.addLines(Array(line[cut...]))
            context.stroke(rest, with: .color(strand.color.opacity(0.4 * dim)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 7]))
        }
        guard cut > 1 else { return }
        for fibre in 0..<3 {
            var path = Path()
            for index in 0...cut {
                let before = line[max(0, index - 1)], after = line[min(line.count - 1, index + 1)]
                let dx = after.x - before.x, dy = after.y - before.y
                let length = max(0.01, (dx * dx + dy * dy).squareRoot())
                // Between two knots the yarn breathes; at a knot it is held.
                let local = Double(index % 16) / 16
                let sway = strand.taut ? sin(time * 38 + Double(index)) * 0.9 : sin(time * 0.9 + Double(index) * 0.13) * 4 * sin(.pi * local)
                let twist = sin(Double(index) * 0.62 + Double(fibre) * 2.094) * 2.6
                let away = CGFloat(sway + twist)
                let point = CGPoint(x: line[index].x - dy / length * away, y: line[index].y + dx / length * away)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            context.stroke(path, with: .color(strand.color.opacity((0.95 - Double(fibre) * 0.25) * dim)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
        }
    }

    /// A smooth line through every point.
    static func curve(_ p: [CGPoint], steps: Int) -> [CGPoint] {
        guard p.count > 1 else { return p }
        var line: [CGPoint] = []
        for i in 0..<(p.count - 1) {
            let a = p[max(0, i - 1)], b = p[i], c = p[i + 1], d = p[min(p.count - 1, i + 2)]
            for step in 0..<steps {
                let t = CGFloat(step) / CGFloat(steps), t2 = t * t, t3 = t2 * t
                func mix(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                    let first = 2 * b + (c - a) * t
                    let second = (2 * a - 5 * b + 4 * c - d) * t2
                    let third = (3 * b - a - 3 * c + d) * t3
                    return 0.5 * (first + second + third)
                }
                line.append(CGPoint(x: mix(a.x, b.x, c.x, d.x), y: mix(a.y, b.y, c.y, d.y)))
            }
        }
        line.append(p[p.count - 1])
        return line
    }

    // MARK: Words

    private func titles(_ width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            title("למה לא עוצרים?", Loom.gold).position(x: width * 0.80, y: 34)
            title("למה מאמינים?", Loom.coral).position(x: width * 0.24, y: 34)
            title("איך שופטים", Loom.sky).position(x: width * 0.80, y: 642)
            title("איך בוחרים", Loom.lilac).position(x: width * 0.50, y: 662)
            title("בשביל מי", Loom.coral).position(x: width * 0.18, y: 748)
        }
    }

    private func title(_ text: String, _ color: Color) -> some View {
        Text(text).font(.caption.weight(.heavy)).foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Loom.night.opacity(0.85), in: .capsule)
            .fixedSize()
    }

    private func color(_ number: Int) -> Color {
        switch number {
        case 1...3: Loom.gold
        case 4...7: Loom.coral
        case 8: Loom.mint
        case 9: Loom.cream
        default: Loom.sky
        }
    }

    private func knot(_ chapter: Book.Chapter) -> some View {
        let number = chapter.number
        let done = tied.contains(number)
        let loose = slack.contains(number)
        let hidden = blank && !recalled.contains(number)
        let lit = idea.map { chapter.ideas.contains($0) } ?? true
        let size: CGFloat = number == 9 ? 78 : 60
        return Button { tap?(number) } label: {
            VStack(spacing: 4) {
                ZStack {
                    if number == next && !blank { Beacon(size: size) }
                    Circle().fill(done && !hidden ? color(number) : Loom.table)
                    if done && !hidden, let face = UIImage(named: Film.face(number)) {
                        Image(uiImage: face).resizable().scaledToFill().frame(width: size, height: size).clipShape(.circle)
                    }
                    Circle().strokeBorder(color(number), style: StrokeStyle(lineWidth: 2.5, dash: loose || !done || hidden ? [5, 4] : []))
                    if !(done && !hidden) {
                        Text("\(number)").font(.system(size: number == 9 ? 22 : 17, weight: .black, design: .rounded)).foregroundStyle(Loom.cream)
                    }
                }
                .frame(width: size, height: size)
                Text(hidden ? "?" : (done || number == next ? chapter.word : "עוד לא"))
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(done && !hidden ? Loom.cream : Loom.quiet)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Loom.night.opacity(0.8), in: .capsule)
                    .fixedSize()
                    .contentTransition(.opacity)
            }
            // The circle, and not the word under it, sits on the thread.
            .offset(y: 12)
            .opacity(lit ? 1 : 0.28)
            .contentShape(.rect)
        }
        .buttonStyle(Press())
        .disabled(tap == nil)
        .accessibilityLabel("פרק \(number), " + (hidden ? "מה היה בו?" : chapter.title))
        .accessibilityValue(done ? (loose ? "הקשר התרופף" : "קשור") : "עוד לא נקשר")
    }
}

/// A soft ring that calls the eye to the next knot.
private struct Beacon: View {
    var size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var wide = false

    var body: some View {
        Circle().stroke(Loom.cream.opacity(wide ? 0 : 0.8), lineWidth: 3)
            .frame(width: size, height: size)
            .scaleEffect(wide ? 1.7 : 1)
            .onAppear {
                guard !still else { return }
                withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) { wide = true }
            }
    }
}
