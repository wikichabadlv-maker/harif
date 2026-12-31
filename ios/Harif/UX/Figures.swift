import SwiftUI

typealias Rows = [[String]]

extension Array where Element == String {
    func at(_ index: Int) -> String { indices.contains(index) ? self[index] : "" }
    func num(_ index: Int) -> Double { Double(at(index)) ?? 0 }
}

/// A living figure inside a lesson. It carries one idea of the paragraph
/// above it, and it is worked with a finger rather than looked at.
struct Figure: View {
    var part: Chapter.Part

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var still
    /// Comes to life when it is first seen, so nothing plays off the screen.
    @State private var seen = false

    private var name: String { part.f ?? "" }
    private var rows: Rows { part.d ?? [] }
    private var look: (sign: String, call: String, tint: Color) { Self.looks[name] ?? ("hand.tap.fill", "גע ובדוק", Gallery.violet) }

    private static let looks: [String: (sign: String, call: String, tint: Color)] = [
        "orbit": ("hand.tap.fill", "הקש על כל עיגול", Gallery.violet),
        "trail": ("figure.walk", "צא לדרך", Gallery.green),
        "curve": ("hand.draw.fill", "גרור לאורך הקו", Gallery.blue),
        "crowd": ("person.3.fill", "הקש כדי לראות", Gallery.red),
        "ladder": ("arrow.down", "רד עוד שלב", Color(hex: 0x24566B)),
        "scale": ("scalemass.fill", "הנח על המאזניים", Color(hex: 0x24566B)),
        "dial": ("slider.horizontal.3", "הזז את המחוון", Gallery.blue),
        "chat": ("bubble.left.and.bubble.right.fill", "שיחה", Gallery.green),
        "guess": ("questionmark", "נחש קודם", Gallery.red),
        "phone": ("magnifyingglass", "מצא את התקלות", Gallery.violet),
        "deck": ("rectangle.on.rectangle", "הקש כדי להפוך", Gallery.red),
        "quad": ("square.grid.2x2.fill", "הקש על כל משבצת", Gallery.violet),
        "toggle": ("arrow.left.arrow.right", "החלף בין השניים", Gallery.blue),
        "diamond": ("diamond.fill", "הקש על כל חלק", Gallery.violet),
        "notes": ("rectangle.3.group.fill", "קבץ את הפתקים", Color(hex: 0x24566B)),
        "flow": ("arrow.triangle.branch", "בנה את הדרך", Gallery.green),
        "venn": ("circle.grid.2x1.fill", "הקש על כל מעגל", Gallery.violet),
        "sample": ("person.2.fill", "שאל אנשים", Gallery.blue),
        "contrast": ("circle.lefthalf.filled", "הזז עד שאפשר לקרוא", Color(hex: 0x3A3A3A)),
        "near": ("arrow.up.and.down", "שנה את הרווחים", Gallery.violet),
        "aim": ("hand.point.up.left.fill", "פגע במטרות", Gallery.red),
        "reader": ("ear.fill", "עבור רכיב אחר רכיב", Color(hex: 0x24566B)),
        "wait": ("hourglass", "לחץ על שני הכפתורים", Gallery.blue),
        "klm": ("stopwatch.fill", "בנה פעולה וחשב", Color(hex: 0x24566B)),
        "peek": ("chart.xyaxis.line", "הרץ את הניסוי", Gallery.red),
        "five": ("person.crop.circle.badge.plus", "הוסף בודקים", Gallery.green),
        "average": ("person.2.fill", "הפרד את הקבוצות", Gallery.red),
        "loud": ("eye.fill", "הפעל כל עיקרון", Gallery.violet),
        "hues": ("eye.trianglebadge.exclamationmark.fill", "ראה בעיניים אחרות", Gallery.green),
        "grow": ("textformat.size", "הגדל את הטקסט", Gallery.blue),
        "wave": ("waveform", "הקשב למה שמתחת", Gallery.red),
        "squares": ("square.grid.2x2.fill", "מלא ריבוע ועוד ריבוע", Gallery.violet),
        "pot": ("fork.knife", "טעם, ערבב וטעם שוב", Color(hex: 0x24566B)),
        "seesaw": ("hand.draw.fill", "גרור את המחכה האחרון", Gallery.blue),
        "net": ("arrow.left.and.right", "הוסף אנשים למדגם", Gallery.violet),
        "shots": ("scope", "ירה בשתי הדרכים", Color(hex: 0x24566B)),
        "luck": ("dice.fill", "תן למזל לשחק", Gallery.blue),
        "rain": ("cloud.rain.fill", "גלה מי עומד מאחור", Gallery.violet),
        "states": ("gearshape.2.fill", "אתה המערכת, תחליט", Gallery.teal),
        "squint": ("eye.fill", "סדר, ואז טשטש", Color(hex: 0xB4472F)),
        "interrupt": ("phone.fill", "התחל להזמין", Gallery.teal),
        "slots": ("clock.fill", "נסה את שלוש הדרכים", Gallery.blue),
        "strike": ("strikethrough", "הקש על מה שצריך למחוק", Color(hex: 0xB4472F)),
        "zoom": ("plus.magnifyingglass", "משוך את שני הסרגלים", Gallery.teal),
        "box": ("shippingbox.fill", "הוצא והחזר", Gallery.teal),
        "rtl": ("arrow.right.arrow.left", "הזז כל מתג לבד", Gallery.blue),
        "groups": ("arrow.up.and.down", "משוך את הרווח", Gallery.teal),
        "center": ("equal.circle.fill", "שנה את הגובה", Color(hex: 0xB4472F)),
        "stretch": ("text.append", "משוך את הכתובת", Gallery.teal),
        "photo": ("camera.fill", "צלם, ואז שנה", Color(hex: 0xB4472F)),
        "gestalt": ("circle.grid.3x3.fill", "החלף את הכלל", Gallery.teal),
        "ground": ("square.2.layers.3d.fill", "הרחק את הרקע", Color(hex: 0x24566B)),
        "back": ("arrow.uturn.backward", "בחר, ואז חזור", Gallery.teal),
        "secret": ("hand.draw.fill", "מצא מה אפשר כאן", Gallery.teal),
        "sorted": ("list.bullet", "חפש פעמיים", Gallery.blue),
        "steal": ("arrow.up.and.down", "הזז את השעה", Gallery.teal),
        "nest": ("hand.draw.fill", "גרור כל מסגרת", Gallery.teal),
        "door": ("door.left.hand.closed", "פתח את הדלת", Color(hex: 0xB4472F)),
        "hick": ("stopwatch.fill", "מצא מהר", Gallery.blue),
        "fitts": ("scope", "פגע במטרה", Gallery.teal)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Label(look.call, systemImage: look.sign).font(.caption.weight(.heavy)).foregroundStyle(look.tint.mix(with: Gallery.ink, by: scheme == .dark ? 0.6 : 0.25))
                if let title = part.h, !title.isEmpty { Text(title).font(Gallery.serif(23)).lineSpacing(2).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(.horizontal, 4)
            content
                .padding(16)
                .frame(maxWidth: .infinity)
                .background {
                    LinearGradient(colors: [look.tint.mix(with: .white, by: 0.08), look.tint.mix(with: .black, by: 0.28)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
                .clipShape(.rect(cornerRadius: 26))
                .foregroundStyle(.white)
            if !part.t.isEmpty {
                Text(part.t).font(.callout.weight(.medium)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
        .padding(14)
        .background(Gallery.raised, in: .rect(cornerRadius: 34))
        .onScrollVisibilityChange(threshold: 0.3) { if $0, !seen { withAnimation(still ? nil : Gallery.land) { seen = true } } }
        .onAppear { if Stagehand.demo { seen = true } }
    }

    @ViewBuilder
    private var content: some View {
        switch name {
        case "orbit": OrbitFigure(rows: rows, seen: seen)
        case "trail": TrailFigure(rows: rows, seen: seen)
        case "curve": CurveFigure(rows: rows, seen: seen)
        case "crowd": CrowdFigure(rows: rows, seen: seen)
        case "ladder": LadderFigure(rows: rows)
        case "scale": ScaleFigure(rows: rows)
        case "dial": DialFigure(rows: rows)
        case "chat": ChatFigure(rows: rows, seen: seen)
        case "guess": GuessFigure(rows: rows)
        case "phone": PhoneFigure(rows: rows)
        case "deck": DeckFigure(rows: rows)
        case "quad": QuadFigure(rows: rows)
        case "toggle": ToggleFigure(rows: rows)
        case "diamond": DiamondFigure(rows: rows, seen: seen)
        case "notes": NotesFigure(rows: rows)
        case "flow": FlowFigure(rows: rows)
        case "venn": VennFigure(rows: rows, seen: seen)
        case "sample": SampleFigure()
        case "contrast": ContrastFigure()
        case "near": NearFigure()
        case "aim": AimFigure()
        case "reader": ReaderFigure(rows: rows)
        case "wait": WaitFigure()
        case "klm": KeystrokeFigure()
        case "peek": PeekFigure()
        case "five": FiveFigure()
        case "average": AverageFigure()
        case "loud": LoudFigure()
        case "hues": HuesFigure()
        case "grow": GrowFigure()
        case "wave": WaveFigure(rows: rows, seen: seen)
        case "squares": SquaresFigure(rows: rows)
        case "pot": PotFigure()
        case "seesaw": SeesawFigure()
        case "net": NetFigure()
        case "shots": ShotsFigure()
        case "luck": LuckFigure()
        case "rain": RainFigure()
        default: StudioFigure(name: name, rows: rows, seen: seen)
        }
    }
}

// MARK: Pieces shared by the figures

/// A symbol that never leaves a hole when its name is unknown.
struct Glyph: View {
    var name: String
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: UIImage(systemName: name) == nil ? "sparkles" : name)
            .font(.system(size: size, weight: .bold))
            .contentTransition(.symbolEffect(.replace))
            .accessibilityHidden(true)
    }
}

/// The words under a figure. They keep their place, so nothing jumps.
struct FigureText: View {
    var title: String = ""
    var text: String
    var lines = 3

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text(String(repeating: "\n", count: max(0, lines - 1))).font(.callout).lineSpacing(4).hidden()
                .padding(.top, title.isEmpty ? 0 : 26).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                if !title.isEmpty { Text(title).font(.headline) }
                Text(text).font(.callout).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            }
            .id(title + text)
            .transition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct FigureButton: View {
    var title: String
    var symbol: String?
    var on = true
    var action: () -> Void

    var body: some View {
        Button {
            Juice.tap(.medium)
            action()
        } label: {
            HStack(spacing: 8) {
                if let symbol { Image(systemName: symbol) }
                Text(title)
            }
            .font(.subheadline.weight(.heavy)).foregroundStyle(Juice.ink)
            .padding(.horizontal, 18).frame(minHeight: 46)
            .background(.white, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(Press())
        .opacity(on ? 1 : 0.35).disabled(!on)
    }
}

// MARK: Orbit

/// One idea in the middle and what belongs to it around.
private struct OrbitFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pick = 0
    @State private var met: Set<Int> = [0]

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let middle = CGPoint(x: box.size.width / 2, y: box.size.height / 2)
                let radius = min(box.size.width, box.size.height) / 2 - 34
                ZStack {
                    ForEach(rows.indices, id: \.self) { index in
                        Path { line in
                            line.move(to: middle)
                            line.addLine(to: spot(index, middle, radius))
                        }
                        .trim(from: 0, to: seen ? 1 : 0)
                        .stroke(.white.opacity(index == pick ? 0.95 : 0.3), style: StrokeStyle(lineWidth: index == pick ? 4 : 2, lineCap: .round))
                    }
                    ForEach(rows.indices, id: \.self) { index in
                        Button { choose(index) } label: {
                            Glyph(name: rows[index].at(0), size: 24)
                                .foregroundStyle(index == pick ? Juice.ink : .white)
                                .frame(width: 62, height: 62)
                                .background(index == pick ? Gallery.ochre : Color.white.opacity(met.contains(index) ? 0.34 : 0.18), in: .circle)
                                .scaleEffect(index == pick ? 1.12 : 1)
                        }
                        .buttonStyle(Press())
                        .accessibilityLabel(rows[index].at(1))
                        .position(seen ? spot(index, middle, radius) : middle)
                        .animation(still ? nil : Gallery.land.delay(Double(index) * 0.06), value: seen)
                    }
                    Text(rows.isEmpty ? "" : rows[pick].at(1)).font(Gallery.serif(18)).multilineTextAlignment(.center)
                        .foregroundStyle(Juice.ink).minimumScaleFactor(0.7).padding(10)
                        .frame(width: 112, height: 112).background(.white, in: .circle)
                        .environment(\.layoutDirection, .rightToLeft)
                        .position(middle)
                        .contentTransition(.opacity)
                }
            }
            .frame(height: 310)
            .environment(\.layoutDirection, .leftToRight)
            FigureText(text: rows.isEmpty ? "" : rows[pick].at(2))
        }
    }

    private func spot(_ index: Int, _ middle: CGPoint, _ radius: CGFloat) -> CGPoint {
        let angle = -Double.pi / 2 - Double(index) / Double(max(1, rows.count)) * 2 * .pi
        return CGPoint(x: middle.x + radius * cos(angle), y: middle.y + radius * sin(angle))
    }

    private func choose(_ index: Int) {
        Juice.tap()
        let full = met.count == rows.count
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { pick = index; _ = met.insert(index) }
        if !full, met.count == rows.count { Sound.play(.power); Juice.success() }
    }
}

// MARK: Trail

/// A winding way that opens one stop at a time.
private struct TrailFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0

    private let step: CGFloat = 104

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { box in
                ZStack {
                    way(box.size.width).stroke(.white.opacity(0.25), style: StrokeStyle(lineWidth: 8, lineCap: .round, dash: [2, 15]))
                    way(box.size.width).trim(from: 0, to: rows.count > 1 ? CGFloat(at) / CGFloat(rows.count - 1) : 1)
                        .stroke(Gallery.ochre, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    ForEach(rows.indices, id: \.self) { index in
                        let open = index <= at
                        let spot = stop(index, box.size.width)
                        Button { go(index) } label: {
                            Glyph(name: open ? rows[index].at(0) : "lock.fill", size: open ? 24 : 16)
                                .foregroundStyle(index == at ? Juice.ink : .white)
                                .frame(width: 60, height: 60)
                                .background(index == at ? Gallery.ochre : Gallery.green.mix(with: .white, by: open ? 0.35 : 0.16), in: .circle)
                                .scaleEffect(index == at ? 1.12 : 1)
                        }
                        .buttonStyle(Press())
                        .disabled(index > at + 1)
                        .accessibilityLabel(rows[index].at(1))
                        .position(spot)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(rows[index].at(1)).font(.headline).opacity(open ? 1 : 0.55)
                            if open {
                                Text(rows[index].at(2)).font(.footnote.weight(.medium)).lineSpacing(2)
                                    .minimumScaleFactor(0.85)
                                    .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        .frame(width: max(10, box.size.width - 88), height: step - 8, alignment: .leading)
                        .environment(\.layoutDirection, .rightToLeft)
                        .position(x: right(index) ? (box.size.width - 88) / 2 : 88 + (box.size.width - 88) / 2, y: spot.y)
                    }
                }
            }
            .frame(height: step * CGFloat(rows.count))
            .environment(\.layoutDirection, .leftToRight)
            FigureButton(title: at == rows.count - 1 ? "מהתחלה" : "לתחנה הבאה", symbol: at == rows.count - 1 ? "arrow.counterclockwise" : "figure.walk") {
                go(at == rows.count - 1 ? 0 : at + 1)
            }
        }
        .onAppear { if Stagehand.demo { at = max(0, rows.count - 1) } }
    }

    private func right(_ index: Int) -> Bool { index % 2 == 0 }

    private func stop(_ index: Int, _ width: CGFloat) -> CGPoint {
        CGPoint(x: right(index) ? width - 38 : 38, y: step * (CGFloat(index) + 0.5))
    }

    private func way(_ width: CGFloat) -> Path {
        Path { path in
            guard !rows.isEmpty else { return }
            path.move(to: stop(0, width))
            for index in rows.indices.dropFirst() {
                let from = stop(index - 1, width), to = stop(index, width)
                path.addCurve(to: to, control1: CGPoint(x: from.x, y: from.y + step * 0.6), control2: CGPoint(x: to.x, y: to.y - step * 0.6))
            }
        }
    }

    private func go(_ index: Int) {
        Juice.tap()
        Sound.play(index == rows.count - 1 ? .power : .jump)
        withAnimation(still ? .easeOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.75)) { at = index }
    }
}

// MARK: Curve

/// A line that rises and falls, and a finger that walks along it.
private struct CurveFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { box in
                let size = box.size
                ZStack {
                    area(size).fill(LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                        .opacity(seen ? 1 : 0)
                    line(size).trim(from: 0, to: seen ? 1 : 0)
                        .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                        .animation(still ? nil : .easeInOut(duration: 1.4), value: seen)
                    ForEach(rows.indices, id: \.self) { index in
                        Circle().fill(index == at ? Gallery.ochre : .white).frame(width: index == at ? 14 : 9)
                            .position(point(index, size))
                    }
                    if rows.indices.contains(at) {
                        let spot = point(at, size)
                        Path { $0.move(to: CGPoint(x: spot.x, y: spot.y)); $0.addLine(to: CGPoint(x: spot.x, y: size.height)) }
                            .stroke(Gallery.ochre, style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                        Glyph(name: rows[at].at(3), size: 20).foregroundStyle(Juice.ink)
                            .frame(width: 48, height: 48).background(Gallery.ochre, in: .circle)
                            .position(x: spot.x, y: max(24, spot.y - 34))
                    }
                }
                .contentShape(.rect)
                .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { move(to: $0.location.x, size) })
                .onTapGesture { move(to: $0.x, size) }
            }
            .frame(height: 210)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement()
            .accessibilityLabel(rows.map { $0.at(0) }.joined(separator: ", "))
            .accessibilityAdjustableAction { way in
                at = min(rows.count - 1, max(0, at + (way == .increment ? 1 : -1)))
            }
            if rows.indices.contains(at) { FigureText(title: rows[at].at(0), text: rows[at].at(2)) }
        }
        .onAppear { if Stagehand.demo { at = rows.count / 2 } }
    }

    /// Hebrew time runs from the right.
    private func point(_ index: Int, _ size: CGSize) -> CGPoint {
        let part = rows.count > 1 ? CGFloat(index) / CGFloat(rows.count - 1) : 0.5
        return CGPoint(x: size.width - 26 - part * (size.width - 52), y: 56 + (1 - rows[index].num(1)) * (size.height - 76))
    }

    private func line(_ size: CGSize) -> Path {
        Path { path in
            guard !rows.isEmpty else { return }
            path.move(to: point(0, size))
            for index in rows.indices.dropFirst() {
                let from = point(index - 1, size), to = point(index, size), middle = (from.x + to.x) / 2
                path.addCurve(to: to, control1: CGPoint(x: middle, y: from.y), control2: CGPoint(x: middle, y: to.y))
            }
        }
    }

    private func area(_ size: CGSize) -> Path {
        var path = line(size)
        guard !rows.isEmpty else { return path }
        path.addLine(to: CGPoint(x: point(rows.count - 1, size).x, y: size.height))
        path.addLine(to: CGPoint(x: point(0, size).x, y: size.height))
        path.closeSubpath()
        return path
    }

    private func move(to x: CGFloat, _ size: CGSize) {
        let near = rows.indices.min { abs(point($0, size).x - x) < abs(point($1, size).x - x) } ?? 0
        guard near != at else { return }
        Juice.tap()
        withAnimation(still ? nil : Gallery.snap) { at = near }
    }
}

// MARK: Crowd

/// People as people, and not as a percentage. The first row says how many
/// one figure stands for in all; each row after it is one look at them.
private struct CrowdFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0

    private var looks: Rows { Array(rows.dropFirst()) }
    private var all: Int { max(1, Int(rows.first?.num(0) ?? 1)) }
    private var columns: Int { all <= 12 ? 6 : 10 }

    var body: some View {
        let count = seen && looks.indices.contains(at) ? Int(looks[at].num(0)) : 0
        VStack(spacing: 14) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: columns), spacing: all <= 12 ? 14 : 6) {
                ForEach(0..<all, id: \.self) { index in
                    Image(systemName: "figure.stand").font(.system(size: all <= 12 ? 40 : 21, weight: .bold))
                        .foregroundStyle(index < count ? Gallery.ochre : .white.opacity(0.3))
                        .scaleEffect(index < count ? 1.08 : 0.9)
                        .animation(still ? nil : Gallery.land.delay(Double(index % 30) * 0.012), value: count)
                }
            }
            .accessibilityHidden(true)
            if looks.indices.contains(at) {
                HStack(spacing: 14) {
                    Text(looks[at].at(1)).font(Gallery.display(44)).contentTransition(.numericText())
                    FigureText(text: looks[at].at(2), lines: 2)
                }
            }
            if looks.count > 1 {
                FigureButton(title: at == looks.count - 1 ? "מהתחלה" : "ואז?", symbol: at == looks.count - 1 ? "arrow.counterclockwise" : "arrow.down") {
                    withAnimation(still ? nil : Gallery.land) { at = (at + 1) % looks.count }
                    Sound.play(.slide)
                }
            }
        }
    }
}

// MARK: Ladder

/// Going down from what is seen to what makes it happen. The first row is
/// the word on the button.
private struct LadderFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var depth = 1

    private var steps: Rows { Array(rows.dropFirst()) }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<min(depth, steps.count), id: \.self) { index in
                let part = Double(index) / Double(max(1, steps.count - 1))
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)").font(Gallery.display(26)).frame(width: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(steps[index].at(0)).font(.headline).fixedSize(horizontal: false, vertical: true)
                        if !steps[index].at(1).isEmpty {
                            Text(steps[index].at(1)).font(.footnote.weight(.medium)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .foregroundStyle(index == steps.count - 1 ? Juice.ink : .white)
                .background(index == steps.count - 1 ? Gallery.ochre : Color.black.opacity(0.12 + part * 0.4), in: .rect(cornerRadius: 18))
                .padding(.horizontal, CGFloat(steps.count - 1 - index) * 5)
                .transition(still ? .opacity : .move(edge: .top).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
            FigureButton(title: depth >= steps.count ? "לעלות בחזרה" : (rows.first?.at(0) ?? "עוד"), symbol: depth >= steps.count ? "arrow.up" : "arrow.down") {
                let last = depth + 1 >= steps.count && depth < steps.count
                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { depth = depth >= steps.count ? 1 : depth + 1 }
                Sound.play(last ? .power : .slide)
            }
            .padding(.top, 6)
        }
        .onAppear { if Stagehand.demo { depth = steps.count } }
    }
}

// MARK: Scale

/// Two sides that pull. The first row names them; every other row is a
/// weight: its words, its side (R or L) and how heavy it is.
private struct ScaleFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var on: Set<Int> = []

    private var weights: Rows { Array(rows.dropFirst()) }
    private func total(_ side: String) -> Double { weights.indices.filter { on.contains($0) && weights[$0].at(1) == side }.map { weights[$0].num(2) }.reduce(0, +) }
    private var tilt: Double { max(-15, min(15, (total("R") - total("L")) * 4)) }

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let middle = box.size.width / 2, arm = box.size.width * 0.31
                let drop = arm * sin(tilt * .pi / 180)
                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: middle, y: 34)); path.addLine(to: CGPoint(x: middle, y: 158))
                        path.move(to: CGPoint(x: middle - 44, y: 160)); path.addLine(to: CGPoint(x: middle + 44, y: 160))
                    }
                    .stroke(.white.opacity(0.7), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    Capsule().fill(.white).frame(width: arm * 2 + 16, height: 9).rotationEffect(.degrees(tilt)).position(x: middle, y: 36)
                    Circle().fill(Gallery.ochre).frame(width: 22).position(x: middle, y: 36)
                    pan("L").position(x: middle - arm, y: 96 - drop)
                    pan("R").position(x: middle + arm, y: 96 + drop)
                }
            }
            .frame(height: 172)
            .environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 8) {
                ForEach(weights.indices, id: \.self) { index in
                    let lit = on.contains(index)
                    Button {
                        Juice.tap(.heavy)
                        Sound.play(.build)
                        withAnimation(still ? .easeOut(duration: 0.2) : .spring(response: 0.7, dampingFraction: 0.45)) { if !on.insert(index).inserted { on.remove(index) } }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: lit ? "checkmark.circle.fill" : "plus.circle").font(.title3)
                            Text(weights[index].at(0)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Text(weights[index].at(1) == "R" ? (rows.first?.at(0) ?? "") : (rows.first?.at(1) ?? "")).font(.caption2.weight(.heavy)).opacity(0.75)
                        }
                        .foregroundStyle(lit ? Juice.ink : .white)
                        .padding(.horizontal, 14).frame(minHeight: 46)
                        .background(lit ? Color.white : Color.white.opacity(0.16), in: .rect(cornerRadius: 16))
                    }
                    .buttonStyle(Press())
                }
            }
        }
        .onAppear { if Stagehand.demo { on = [0, 1, 2] } }
    }

    private func pan(_ side: String) -> some View {
        VStack(spacing: 0) {
            Path { path in
                path.move(to: CGPoint(x: 50, y: 0)); path.addLine(to: CGPoint(x: 8, y: 44))
                path.move(to: CGPoint(x: 50, y: 0)); path.addLine(to: CGPoint(x: 92, y: 44))
            }
            .stroke(.white.opacity(0.6), lineWidth: 2).frame(width: 100, height: 44)
            Text((side == "R" ? rows.first?.at(0) : rows.first?.at(1)) ?? "").font(.footnote.weight(.heavy)).multilineTextAlignment(.center)
                .foregroundStyle(Juice.ink).minimumScaleFactor(0.7).lineLimit(2)
                .frame(width: 112, height: 42).background(.white, in: .rect(topLeadingRadius: 6, bottomLeadingRadius: 21, bottomTrailingRadius: 21, topTrailingRadius: 6))
        }
        .frame(width: 112, height: 90)
    }
}

// MARK: Dial

/// A slider over a few situations. The first row names two gauges that
/// move with it.
private struct DialFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0.0

    private var stops: Rows { Array(rows.dropFirst()) }
    private var index: Int { min(stops.count - 1, max(0, Int(at.rounded()))) }

    var body: some View {
        VStack(spacing: 14) {
            if stops.indices.contains(index) {
                let stop = stops[index]
                Glyph(name: stop.at(0), size: 60).frame(height: 92)
                    .scaleEffect(1 + 0.12 * at / Double(max(1, stops.count - 1)))
                HStack(spacing: 14) {
                    gauge(rows.first?.at(0) ?? "", stop.num(3), Gallery.ochre)
                    gauge(rows.first?.at(1) ?? "", stop.num(4), .white)
                }
                Slider(value: $at, in: 0...Double(max(1, stops.count - 1)), step: 1)
                    .tint(Gallery.ochre)
                    .accessibilityValue(stop.at(1))
                    .onChange(of: index) { Juice.tap() }
                FigureText(title: stop.at(1), text: stop.at(2))
            }
        }
        .animation(still ? nil : Gallery.land, value: index)
        .onAppear { if Stagehand.demo { at = 1 } }
    }

    private func gauge(_ name: String, _ value: Double, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(name).font(.caption.weight(.heavy))
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule().fill(tint).frame(width: box.size.width * value)
                }
            }
            .frame(height: 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name) \(Int(value * 100)) אחוז")
    }
}

// MARK: Chat

/// A conversation that writes itself. A thought is what was not said.
private struct ChatFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = 0
    @State private var run = 0

    var body: some View {
        VStack(spacing: 10) {
            // Everything is laid out from the start, so the page never jumps.
            ForEach(rows.indices, id: \.self) { index in
                bubble(rows[index]).opacity(index < shown ? 1 : 0)
                    .scaleEffect(index < shown || still ? 1 : 0.7, anchor: rows[index].at(0) == "me" ? .leading : .trailing)
            }
            FigureButton(title: "מהתחלה", symbol: "arrow.counterclockwise", on: shown >= rows.count) { run += 1 }
        }
        .task(id: "\(seen)\(run)") {
            guard seen else { return }
            if still || Stagehand.demo { shown = rows.count; return }
            shown = 0
            for index in rows.indices {
                try? await Task.sleep(for: .milliseconds(index == 0 ? 350 : 500 + min(1900, rows[index - 1].at(1).count * 32)))
                if Task.isCancelled { return }
                withAnimation(Gallery.land) { shown = index + 1 }
                Juice.tap()
            }
        }
    }

    private func bubble(_ row: [String]) -> some View {
        let mine = row.at(0) == "me", thought = row.at(0) == "think"
        return HStack {
            if !mine { Spacer(minLength: 36) }
            HStack(alignment: .top, spacing: 8) {
                if thought { Image(systemName: "brain.fill").font(.footnote).accessibilityLabel("מחשבה") }
                Text(row.at(1)).font(thought ? .callout.italic() : .callout.weight(.medium)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .foregroundStyle(thought ? .white : Juice.ink)
            .background(mine ? AnyShapeStyle(Gallery.ochre) : thought ? AnyShapeStyle(Color.black.opacity(0.28)) : AnyShapeStyle(Color.white), in: .rect(cornerRadius: 20))
            if mine { Spacer(minLength: 36) }
        }
    }
}

// MARK: Guess

/// A number is remembered when it was guessed first. The row holds the
/// lowest, the highest, the truth, the unit, and what it means.
private struct GuessFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var guess = 0.0
    @State private var open = false

    private var row: [String] { rows.first ?? [] }
    /// A sign clings to its number, a word stands apart from it.
    private var unit: String { row.at(3).first?.isLetter == true ? " " + row.at(3) : row.at(3) }

    var body: some View {
        let low = row.num(0), high = max(row.num(0) + 1, row.num(1)), truth = row.num(2)
        VStack(spacing: 14) {
            HStack(alignment: .bottom, spacing: 26) {
                bar("ניחשת", guess, low, high, .white)
                bar("בפועל", open ? truth : low, low, high, Gallery.ochre, hidden: !open)
            }
            .frame(height: 190)
            if open {
                FigureText(text: row.at(4))
            } else {
                Slider(value: $guess, in: low...high, step: 1).tint(Gallery.ochre).accessibilityLabel("הניחוש שלך")
                FigureButton(title: "זה הניחוש שלי", symbol: "checkmark") {
                    withAnimation(still ? nil : .spring(response: 0.9, dampingFraction: 0.6)) { open = true }
                    Sound.play(abs(guess - truth) <= (high - low) * 0.12 ? .cheer : .power)
                }
            }
        }
        .onAppear {
            guess = ((low + high) / 2).rounded()
            if Stagehand.demo { open = true }
        }
    }

    private func bar(_ name: String, _ value: Double, _ low: Double, _ high: Double, _ tint: Color, hidden: Bool = false) -> some View {
        VStack(spacing: 6) {
            Text(hidden ? "?" : "\u{200F}\(Int(value))\(unit)").font(Gallery.display(34)).contentTransition(.numericText())
            GeometryReader { box in
                VStack {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 12).fill(tint.opacity(hidden ? 0.25 : 1))
                        .frame(height: max(8, box.size.height * (value - low) / (high - low)))
                }
            }
            .frame(width: 84)
            Text(name).font(.caption.weight(.heavy))
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Phone

/// A small screen with things wrong in it. Each row: the kind of thing,
/// its words, what is wrong with it, and 1 if something is.
private struct PhoneFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var found: Set<Int> = []
    @State private var last: Int?
    @State private var shake: CGFloat = 0

    private var wrong: [Int] { rows.indices.filter { rows[$0].at(3) == "1" } }

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Capsule().fill(.black.opacity(0.75)).frame(width: 74, height: 18).frame(maxWidth: .infinity)
                ForEach(rows.indices, id: \.self) { index in
                    Button { touch(index) } label: {
                        element(rows[index]).frame(maxWidth: .infinity, alignment: .leading)
                            .padding(5)
                            .overlay {
                                if found.contains(index) {
                                    RoundedRectangle(cornerRadius: 12).strokeBorder(Gallery.red, lineWidth: 3)
                                        .transition(still ? .opacity : .scale(scale: 1.4).combined(with: .opacity))
                                }
                            }
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .foregroundStyle(Juice.ink)
            .background(Juice.paper, in: .rect(cornerRadius: 32))
            .overlay { RoundedRectangle(cornerRadius: 32).strokeBorder(.black, lineWidth: 5) }
            .frame(maxWidth: 290)
            .modifier(Shake(turns: shake))
            HStack(spacing: 6) {
                ForEach(wrong.indices, id: \.self) { index in
                    Image(systemName: index < found.count ? "exclamationmark.circle.fill" : "circle").foregroundStyle(index < found.count ? Gallery.ochre : .white.opacity(0.5))
                }
            }
            .font(.title3).accessibilityElement(children: .ignore).accessibilityLabel("נמצאו \(found.count) מתוך \(wrong.count)")
            FigureText(text: last.map { rows[$0].at(2) } ?? "הקש על מה שנראה לך לא בסדר.", lines: 3)
        }
        .onAppear { if Stagehand.demo { found = Set(wrong); last = wrong.last } }
    }

    private func touch(_ index: Int) {
        let bad = rows[index].at(3) == "1"
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) {
            last = index
            if bad { found.insert(index) }
        }
        if bad {
            Juice.success(); Sound.play(found.count == wrong.count ? .cheer : .coin)
        } else {
            Juice.tap()
            if !still { withAnimation(.linear(duration: 0.35)) { shake += 0.5 } }
        }
    }

    @ViewBuilder
    private func element(_ row: [String]) -> some View {
        let text = row.at(1)
        switch row.at(0) {
        case "title": Text(text).font(.title3.weight(.heavy))
        case "small": Text(text).font(.caption2).foregroundStyle(.black.opacity(0.35))
        case "button": Text(text).font(.subheadline.weight(.bold)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 40).background(Gallery.violet, in: .capsule)
        case "ghost": Text(text).font(.subheadline.weight(.bold)).foregroundStyle(Gallery.violet).frame(maxWidth: .infinity, minHeight: 36).overlay { Capsule().strokeBorder(Gallery.violet, lineWidth: 2) }
        case "field": Text(text).font(.caption).foregroundStyle(.black.opacity(0.55)).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 34, alignment: .leading).background(.white, in: .rect(cornerRadius: 8)).overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.black.opacity(0.2)) }
        case "error": Label(text, systemImage: "xmark.octagon.fill").font(.caption.weight(.bold)).foregroundStyle(Gallery.red)
        case "banner": Text(text).font(.caption.weight(.heavy)).foregroundStyle(Juice.ink).frame(maxWidth: .infinity, minHeight: 44).background(Gallery.ochre, in: .rect(cornerRadius: 10))
        case "dots": HStack(spacing: 8) { ForEach(text.split(separator: " ").map(String.init), id: \.self) { Image(systemName: $0).font(.footnote.weight(.bold)).foregroundStyle(.white).frame(width: 26, height: 26).background(Gallery.blue, in: .circle) } }
        case "link": Text(text).font(.caption.weight(.semibold)).underline().foregroundStyle(Gallery.blue)
        default: Text(text).font(.footnote).lineSpacing(2).multilineTextAlignment(.leading)
        }
    }
}

// MARK: Deck

/// Cards with two sides. The front is what one says at first; the back is
/// what works.
private struct DeckFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0
    @State private var back = false
    @State private var turned: Set<Int> = []

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                ForEach([2, 1], id: \.self) { depth in
                    if at + depth < rows.count {
                        RoundedRectangle(cornerRadius: 24).fill(.white.opacity(0.3 - Double(depth) * 0.08))
                            .frame(height: 190).scaleEffect(1 - CGFloat(depth) * 0.06).offset(y: CGFloat(depth) * 12)
                    }
                }
                if rows.indices.contains(at) { card(rows[at]).id(at).transition(still ? .opacity : .asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity))) }
            }
            .padding(.bottom, 14)
            HStack {
                step(-1, "chevron.backward", "הקלף הקודם")
                Spacer()
                HStack(spacing: 6) {
                    ForEach(rows.indices, id: \.self) { index in
                        Capsule().fill(index == at ? Gallery.ochre : .white.opacity(turned.contains(index) ? 0.9 : 0.35)).frame(width: index == at ? 22 : 8, height: 8)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                step(1, "chevron.forward", "הקלף הבא")
            }
        }
        .onAppear { if Stagehand.demo { back = true } }
    }

    private func card(_ row: [String]) -> some View {
        Button { flip() } label: {
            ZStack {
                side(row.at(0), symbol: row.at(2), front: true).opacity(back ? 0 : 1)
                side(row.at(1), symbol: "checkmark.seal.fill", front: false).opacity(back ? 1 : 0)
                    .rotation3DEffect(.degrees(still ? 0 : 180), axis: (x: 0, y: 1, z: 0))
            }
            .rotation3DEffect(.degrees(back && !still ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(back ? row.at(1) : row.at(0))
        .accessibilityHint("הקשה הופכת את הקלף")
    }

    private func side(_ text: String, symbol: String, front: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Glyph(name: symbol, size: 26).foregroundStyle(front ? Gallery.red : Gallery.green)
            Text(text).font(front ? Gallery.serif(21) : .body.weight(.medium)).lineSpacing(3).multilineTextAlignment(.leading).minimumScaleFactor(0.75)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Juice.ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading).frame(height: 200)
        .background(front ? Color.white : Color(hex: 0xE6F4EA), in: .rect(cornerRadius: 24))
    }

    private func step(_ way: Int, _ symbol: String, _ label: String) -> some View {
        let can = rows.indices.contains(at + way)
        return Button {
            Juice.tap(); Sound.play(.slide)
            withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { back = false; at += way }
        } label: {
            Image(systemName: symbol).font(.headline).foregroundStyle(Juice.ink).frame(width: 46, height: 46).background(.white, in: .circle)
        }
        .buttonStyle(Press()).disabled(!can).opacity(can ? 1 : 0.3).accessibilityLabel(label)
    }

    private func flip() {
        Juice.tap(.medium)
        withAnimation(still ? .easeOut(duration: 0.15) : .spring(response: 0.55, dampingFraction: 0.75)) { back.toggle() }
        if turned.insert(at).inserted, turned.count == rows.count { Sound.play(.cheer) }
    }
}

// MARK: Quadrant

/// Two axes and four corners. First row: the two columns, then the two rows.
private struct QuadFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pick: Int?

    var body: some View {
        let axes = rows.first ?? [], cells = Array(rows.dropFirst())
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Color.clear.frame(width: 26, height: 1)
                ForEach(0..<2, id: \.self) { Text(axes.at($0)).font(.caption.weight(.heavy)).frame(maxWidth: .infinity) }
            }
            ForEach(0..<2, id: \.self) { line in
                HStack(spacing: 8) {
                    Text(axes.at(2 + line)).font(.caption.weight(.heavy)).fixedSize().rotationEffect(.degrees(90)).frame(width: 26, height: 118)
                    ForEach(0..<2, id: \.self) { column in
                        let index = line * 2 + column
                        if cells.indices.contains(index) {
                            Button {
                                Juice.tap(); Sound.play(.jump)
                                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { pick = index }
                            } label: {
                                VStack(spacing: 8) {
                                    Glyph(name: cells[index].at(0), size: 30)
                                    Text(cells[index].at(1)).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(pick == index ? Juice.ink : .white)
                                .padding(8)
                                .frame(maxWidth: .infinity).frame(height: 118)
                                .background(pick == index ? Gallery.ochre : Color.white.opacity(0.17), in: .rect(cornerRadius: 22))
                                .scaleEffect(pick == index ? 1.04 : 1)
                            }
                            .buttonStyle(Press())
                        }
                    }
                }
            }
            FigureText(text: pick.map { cells[$0].at(2) } ?? "בכל משבצת יושב אדם אחר.", lines: 3).padding(.top, 4)
        }
        .onAppear { if Stagehand.demo { pick = 1 } }
    }
}

// MARK: Toggle

/// The same thing seen from two sides, row against row.
private struct ToggleFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @Namespace private var slide
    @State private var second = false

    var body: some View {
        let names = rows.first ?? [], lines = Array(rows.dropFirst())
        VStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach(0..<2, id: \.self) { side in
                    Button {
                        Juice.tap(.medium); Sound.play(.slide)
                        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { second = side == 1 }
                    } label: {
                        Text(names.at(side)).font(.subheadline.weight(.heavy)).minimumScaleFactor(0.75).lineLimit(1)
                            .foregroundStyle(second == (side == 1) ? Juice.ink : .white)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background { if second == (side == 1) { Capsule().fill(side == 1 ? Gallery.ochre : .white).matchedGeometryEffect(id: "thumb", in: slide) } }
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(second == (side == 1) ? .isSelected : [])
                }
            }
            .padding(4).background(.black.opacity(0.22), in: .capsule)
            ForEach(lines.indices, id: \.self) { index in
                HStack(alignment: .top, spacing: 14) {
                    Glyph(name: lines[index].at(0), size: 20).foregroundStyle(second ? Juice.ink : .white)
                        .frame(width: 44, height: 44).background(second ? Gallery.ochre : Color.white.opacity(0.2), in: .circle)
                        .rotation3DEffect(.degrees(second && !still ? 360 : 0), axis: (x: 0, y: 1, z: 0))
                    // Both sides hold the place, so switching moves nothing below.
                    ZStack(alignment: .leading) {
                        line(lines[index].at(1)).opacity(second ? 0 : 1).offset(y: second && !still ? -14 : 0)
                        line(lines[index].at(2)).opacity(second ? 1 : 0).offset(y: second || still ? 0 : 14)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .animation(still ? nil : Gallery.land.delay(Double(index) * 0.07), value: second)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(lines[index].at(second ? 2 : 1))
            }
        }
        .onAppear { if Stagehand.demo { second = true } }
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.callout.weight(.medium)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: Diamond

/// Opening and closing, twice. Four rows: name, symbol, text.
private struct DiamondFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pick = 0

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let size = box.size
                ZStack {
                    ForEach(rows.indices, id: \.self) { index in
                        wedge(index, size).fill(index == pick ? Gallery.ochre : Color.white.opacity(0.18 + 0.06 * Double(index % 2)))
                            .scaleEffect(seen ? 1 : 0.3).opacity(seen ? 1 : 0)
                            .animation(still ? nil : Gallery.land.delay(Double(index) * 0.18), value: seen)
                            .contentShape(wedge(index, size))
                            .onTapGesture { choose(index) }
                            .accessibilityElement().accessibilityLabel(rows[index].at(0)).accessibilityAddTraits(.isButton)
                        VStack(spacing: 4) {
                            Glyph(name: rows[index].at(1), size: 22)
                            Text(rows[index].at(0)).font(.caption.weight(.heavy)).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                        }
                        .frame(width: max(10, size.width / 4 - 18))
                        .foregroundStyle(index == pick ? Juice.ink : .white)
                        .allowsHitTesting(false)
                        .position(x: size.width * (1 - (CGFloat(index) + (index % 2 == 0 ? 0.62 : 0.38)) / 4), y: size.height / 2)
                    }
                }
            }
            .frame(height: 190)
            .environment(\.layoutDirection, .leftToRight)
            if rows.indices.contains(pick) { FigureText(title: rows[pick].at(0), text: rows[pick].at(2)) }
        }
    }

    /// From the right: open, close, open, close.
    private func wedge(_ index: Int, _ size: CGSize) -> Path {
        let quarter = size.width / 4, right = size.width - CGFloat(index) * quarter, left = right - quarter + 3
        let tip = index % 2 == 0 ? right : left, base = index % 2 == 0 ? left : right
        return Path { path in
            path.move(to: CGPoint(x: tip, y: size.height / 2))
            path.addLine(to: CGPoint(x: base, y: 0))
            path.addLine(to: CGPoint(x: base, y: size.height))
            path.closeSubpath()
        }
    }

    private func choose(_ index: Int) {
        Juice.tap(); Sound.play(index % 2 == 0 ? .jump : .slide)
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { pick = index }
    }
}

// MARK: Notes

/// Findings on a wall. The first row names the groups; every note says
/// which one it belongs to.
private struct NotesFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var grouped = false

    private var groups: [String] { rows.first ?? [] }
    private var notes: Rows { Array(rows.dropFirst()) }
    private let colours = [Gallery.ochre, Color(hex: 0x9ED8B8), Color(hex: 0xF6A89A), Color(hex: 0xA9C6F5)]

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let lane = box.size.width / CGFloat(max(1, groups.count))
                ZStack {
                    ForEach(groups.indices, id: \.self) { group in
                        Text(groups[group]).font(.footnote.weight(.heavy)).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                            .frame(width: lane - 8, height: 50)
                            .environment(\.layoutDirection, .rightToLeft)
                            .position(x: centre(group, lane, box.size.width), y: 26)
                            .opacity(grouped ? 1 : 0).offset(y: grouped || still ? 0 : -16)
                    }
                    ForEach(notes.indices, id: \.self) { index in
                        let group = Int(notes[index].num(1))
                        Text(notes[index].at(0)).font(.caption.weight(.semibold)).foregroundStyle(Juice.ink).multilineTextAlignment(.center).minimumScaleFactor(0.75)
                            .padding(6)
                            .frame(width: min(112, lane - 8), height: 66)
                            .environment(\.layoutDirection, .rightToLeft)
                            .background(grouped ? colours[group % colours.count] : Color(hex: 0xFFF3C4), in: .rect(cornerRadius: 4))
                            .shadow(color: .black.opacity(0.25), radius: 4, y: 3)
                            .rotationEffect(.degrees(still ? 0 : (grouped ? 1.2 : 7) * sin(Double(index) * 2.3)))
                            .position(grouped ? home(index, group, lane, box.size.width) : loose(index, box.size))
                            .animation(still ? .easeOut(duration: 0.2) : .spring(response: 0.7, dampingFraction: 0.7).delay(Double(index) * 0.05), value: grouped)
                    }
                }
            }
            .frame(height: 74 + 72 * CGFloat(max(3, tallest)))
            .environment(\.layoutDirection, .leftToRight)
            FigureButton(title: grouped ? "לפזר שוב" : "לקבץ לפי מה שמשותף", symbol: grouped ? "arrow.up.left.and.arrow.down.right" : "rectangle.3.group.fill") {
                Sound.play(grouped ? .slide : .bag)
                grouped.toggle()
            }
        }
        .onAppear { if Stagehand.demo { grouped = true } }
    }

    private var tallest: Int { groups.indices.map { group in notes.filter { Int($0.num(1)) == group }.count }.max() ?? 3 }
    private func centre(_ group: Int, _ lane: CGFloat, _ width: CGFloat) -> CGFloat { width - (CGFloat(group) + 0.5) * lane }

    private func home(_ index: Int, _ group: Int, _ lane: CGFloat, _ width: CGFloat) -> CGPoint {
        let before = notes[..<index].filter { Int($0.num(1)) == group }.count
        return CGPoint(x: centre(group, lane, width), y: 90 + CGFloat(before) * 72)
    }

    private func loose(_ index: Int, _ size: CGSize) -> CGPoint {
        let column = CGFloat((index * 2 + index / 3) % 3), line = CGFloat(index / 3)
        let rows = CGFloat((notes.count + 2) / 3)
        return CGPoint(x: size.width * (column + 0.5) / 3 + 8 * CGFloat(sin(Double(index) * 5)),
                       y: 40 + (size.height - 80) * (rows > 1 ? line / (rows - 1) : 0.5) + 10 * CGFloat(cos(Double(index) * 3)))
    }
}

// MARK: Flow

/// A way that is built step by step. Row: shape (oval, box, ask), words,
/// and for a question, what happens on the other answer.
private struct FlowFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var built = 1
    @State private var open: Set<Int> = []

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<min(built, rows.count), id: \.self) { index in
                VStack(spacing: 0) {
                    if index > 0 { Image(systemName: "arrow.down").font(.headline).padding(.vertical, 7).opacity(0.8) }
                    node(index)
                    if open.contains(index) {
                        HStack(alignment: .top, spacing: 8) {
                            Text("לא").font(.caption.weight(.black)).padding(.horizontal, 9).padding(.vertical, 4).background(Gallery.red, in: .capsule)
                            Text(rows[index].at(2)).font(.footnote.weight(.medium)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(12).background(.black.opacity(0.25), in: .rect(cornerRadius: 16)).padding(.top, 8)
                        .transition(still ? .opacity : .move(edge: .top).combined(with: .opacity))
                    }
                }
                .transition(still ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
            }
            FigureButton(title: built >= rows.count ? "מהתחלה" : "הצעד הבא", symbol: built >= rows.count ? "arrow.counterclockwise" : "plus") {
                Sound.play(built + 1 == rows.count ? .power : .build)
                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) {
                    if built >= rows.count { built = 1; open = [] } else { built += 1 }
                }
            }
            .padding(.top, 16)
        }
        .onAppear { if Stagehand.demo { built = rows.count; open = Set(rows.indices.filter { rows[$0].at(0) == "ask" }.prefix(1)) } }
    }

    @ViewBuilder
    private func node(_ index: Int) -> some View {
        let row = rows[index]
        switch row.at(0) {
        case "oval": Text(row.at(1)).font(.subheadline.weight(.heavy)).padding(.horizontal, 24).frame(minHeight: 44).foregroundStyle(Juice.ink).background(.white, in: .capsule)
        case "ask":
            Button {
                Juice.tap()
                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { if !open.insert(index).inserted { open.remove(index) } }
            } label: {
                ZStack {
                    FlowDiamond().fill(Gallery.ochre)
                    VStack(spacing: 2) {
                        Text(row.at(1)).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center)
                        Text("ואם לא?").font(.caption2.weight(.bold)).underline()
                    }
                    .foregroundStyle(Juice.ink).padding(.horizontal, 44)
                }
                .frame(width: 262, height: 104)
            }
            .buttonStyle(Press())
        default: Text(row.at(1)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center).padding(12).frame(minWidth: 180, minHeight: 44).background(.white.opacity(0.2), in: .rect(cornerRadius: 8))
        }
    }
}

private struct FlowDiamond: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}

// MARK: Venn

/// Circles that overlap. The last row is the place where all of them meet.
private struct VennFigure: View {
    var rows: Rows
    var seen: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pick = 0

    private let colours = [Gallery.red, Gallery.blue, Gallery.green]

    var body: some View {
        let circles = max(1, rows.count - 1)
        VStack(spacing: 14) {
            GeometryReader { box in
                let middle = CGPoint(x: box.size.width / 2, y: box.size.height / 2 + (circles == 3 ? 8 : 0))
                let wide: CGFloat = circles == 3 ? 158 : 190
                ZStack {
                    ForEach(0..<circles, id: \.self) { index in
                        let spot = place(index, circles, middle)
                        Circle().fill(colours[index % 3].opacity(pick == index ? 0.95 : 0.62)).blendMode(.screen)
                            .overlay { Circle().strokeBorder(.white.opacity(pick == index ? 1 : 0.4), lineWidth: pick == index ? 4 : 2) }
                            .frame(width: wide, height: wide)
                            .contentShape(.circle)
                            .onTapGesture { choose(index) }
                            .accessibilityElement().accessibilityLabel(rows[index].at(1)).accessibilityAddTraits(.isButton)
                            .position(seen ? spot : middle)
                        VStack(spacing: 4) {
                            Glyph(name: rows[index].at(0), size: 24)
                            Text(rows[index].at(1)).font(.footnote.weight(.heavy))
                        }
                        .allowsHitTesting(false)
                        .position(x: middle.x + (spot.x - middle.x) * 1.45, y: middle.y + (spot.y - middle.y) * 1.45)
                        .opacity(seen ? 1 : 0)
                    }
                    Button { choose(circles) } label: {
                        Image(systemName: "star.fill").font(.title2).foregroundStyle(Juice.ink).frame(width: 54, height: 54)
                            .background(pick == circles ? Gallery.ochre : .white, in: .circle)
                            .scaleEffect(pick == circles ? 1.15 : 1)
                    }
                    .buttonStyle(Press()).accessibilityLabel(rows.last?.at(1) ?? "")
                    .position(middle)
                }
                .animation(still ? nil : .spring(response: 0.9, dampingFraction: 0.65), value: seen)
            }
            .frame(height: circles == 3 ? 280 : 210)
            .environment(\.layoutDirection, .leftToRight)
            if rows.indices.contains(pick) { FigureText(title: rows[pick].at(1), text: rows[pick].at(2)) }
        }
        .onAppear { if Stagehand.demo { pick = circles } }
    }

    private func place(_ index: Int, _ count: Int, _ middle: CGPoint) -> CGPoint {
        if count == 2 { return CGPoint(x: middle.x + (index == 0 ? 62 : -62), y: middle.y) }
        let angle = -Double.pi / 2 + Double(index) * 2 * .pi / 3
        return CGPoint(x: middle.x + 62 * cos(angle), y: middle.y + 62 * sin(angle))
    }

    private func choose(_ index: Int) {
        Juice.tap(); if index == rows.count - 1 { Sound.play(.power) }
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { pick = index }
    }
}
