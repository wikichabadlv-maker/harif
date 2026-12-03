import SwiftUI

/// A picture of an arithmetic idea, drawn step by step: rows of dots for a
/// product, a cut bar for a fraction or a percentage, hops on a number line
/// for adding and taking away, a tiled floor for area. A skill is first
/// seen, and only then practised.
struct MathPicture: View {
    var key: String
    @State private var step = 0

    /// True when there is a picture for this skill.
    static func has(_ key: String) -> Bool {
        key.hasPrefix("times:") || kinds[key] != nil
    }

    private enum Kind { case hops(Int, [Int]), bar(Int, Int, String), floor(Int, Int, Bool) }

    private static let kinds: [String: Kind] = [
        "add1": .hops(8, [2, 4]), "add2c": .hops(48, [2, 35]), "sub1": .hops(15, [-5, -2]),
        "sub2": .hops(38, [2, 30, 3]), "neg": .hops(3, [-3, -5]),
        "fracOf": .bar(4, 3, "שלושה רבעים מ־20 הם 15"), "fracEqual": .bar(8, 4, "ארבע שמיניות הן חצי"),
        "fracAddSame": .bar(5, 3, "חמישית ועוד שתי חמישיות"), "fracPct": .bar(4, 1, "רבע הוא 25%"),
        "pct10": .bar(10, 1, "10% הם עשירית"), "pctHalf": .bar(10, 5, "50% הם חצי"),
        "pctAny": .bar(10, 3, "30% הם שלוש עשיריות"), "pctOff": .bar(10, 8, "אחרי 20% הנחה נשארים 80%"),
        "tip": .bar(20, 3, "15% הם 10% ועוד חצי מזה"), "vat": .bar(50, 9, "18% הם 10% ועוד 8%"),
        "pctBack": .bar(10, 8, "המחיר ששולם הוא 80% מהמקורי"),
        "area": .floor(3, 4, false), "perimeter": .floor(3, 5, true), "square": .floor(4, 4, false)
    ]

    var body: some View {
        Group {
            if key.hasPrefix("times:") {
                let pair = key.dropFirst(6).split(separator: "x").compactMap { Int($0) }
                dots(pair.first ?? 2, pair.last ?? 2)
            } else if let kind = Self.kinds[key] {
                switch kind {
                case .hops(let from, let jumps): hops(from, jumps)
                case .bar(let parts, let lit, let line): bar(parts, lit, line)
                case .floor(let rows, let cols, let edge): floor(rows, cols, edge)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Gallery.raised, in: .rect(cornerRadius: 24))
        .environment(\.layoutDirection, .leftToRight)
        .task(id: key) {
            step = 0
            for next in 1...12 {
                try? await Task.sleep(for: .milliseconds(420))
                withAnimation(Gallery.land) { step = next }
            }
        }
    }

    // MARK: Pictures

    /// A product as rows of dots, one row at a time.
    private func dots(_ rows: Int, _ cols: Int) -> some View {
        VStack(spacing: 10) {
            VStack(spacing: 6) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 6) {
                        ForEach(0..<cols, id: \.self) { _ in
                            Circle().fill(Gallery.ochre).frame(width: 20, height: 20)
                        }
                        Text("\((row + 1) * cols)")
                            .font(.caption.bold()).monospacedDigit().foregroundStyle(Gallery.quiet)
                            .frame(width: 30, alignment: .leading)
                    }
                    .opacity(row < step ? 1 : 0.08)
                    .scaleEffect(row < step ? 1 : 0.9)
                }
            }
            Text("\(rows) שורות של \(cols): \(rows * cols)")
                .font(Gallery.serif(20))
                .environment(\.layoutDirection, .rightToLeft)
                .opacity(step >= rows ? 1 : 0)
        }
    }

    /// Adding and taking away as hops along a line, through the round number.
    private func hops(_ from: Int, _ jumps: [Int]) -> some View {
        var stops = [from]
        for jump in jumps { stops.append((stops.last ?? from) + jump) }
        return VStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(Array(stops.enumerated()), id: \.offset) { index, stop in
                    if index > 0 {
                        VStack(spacing: 2) {
                            Text(jumps[index - 1] > 0 ? "+\(jumps[index - 1])" : "−\(-jumps[index - 1])")
                                .font(.footnote.bold()).foregroundStyle(jumps[index - 1] > 0 ? Gallery.green : Gallery.red)
                            Image(systemName: "arrow.right").font(.footnote.bold()).foregroundStyle(Gallery.quiet)
                        }
                        .frame(maxWidth: .infinity)
                        .opacity(index <= step ? 1 : 0)
                    }
                    Text("\(stop)")
                        .font(Gallery.display(index == stops.count - 1 ? 34 : 26))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .foregroundStyle(index == stops.count - 1 ? .white : Gallery.ink)
                        .background(index == stops.count - 1 ? Gallery.ochre : Gallery.paper, in: .rect(cornerRadius: 14))
                        .opacity(index <= step ? 1 : 0)
                        .scaleEffect(index <= step ? 1 : 0.6)
                }
            }
            Text("עוברים דרך המספר העגול, בקפיצות קטנות.")
                .font(.footnote).foregroundStyle(Gallery.quiet)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }

    /// A whole cut into equal parts, some of them lit.
    private func bar(_ parts: Int, _ lit: Int, _ line: String) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: parts > 12 ? 1.5 : 4) {
                ForEach(0..<parts, id: \.self) { part in
                    RoundedRectangle(cornerRadius: parts > 12 ? 3 : 8)
                        .fill(part < min(lit, step) ? Gallery.ochre : Gallery.quiet.opacity(0.22))
                        .frame(height: 54)
                }
            }
            Text(line).font(Gallery.serif(20)).environment(\.layoutDirection, .rightToLeft)
                .opacity(step >= min(lit, 6) ? 1 : 0)
        }
    }

    /// A rectangle tiled with unit squares; with `edge`, its outline is walked.
    private func floor(_ rows: Int, _ cols: Int, _ edge: Bool) -> some View {
        VStack(spacing: 12) {
            VStack(spacing: 3) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 3) {
                        ForEach(0..<cols, id: \.self) { col in
                            let border = row == 0 || col == 0 || row == rows - 1 || col == cols - 1
                            RoundedRectangle(cornerRadius: 6)
                                .fill(edge ? (border ? Gallery.ochre : Gallery.quiet.opacity(0.18)) : Gallery.ochre)
                                .frame(width: 38, height: 38)
                                .opacity(edge || row < step ? 1 : 0.1)
                        }
                    }
                }
            }
            Text(edge ? "היקף: (\(rows) + \(cols)) × 2 = \((rows + cols) * 2)" : "\(rows) × \(cols) = \(rows * cols) משבצות")
                .font(Gallery.serif(20)).environment(\.layoutDirection, .rightToLeft)
                .opacity(step >= rows ? 1 : 0)
        }
    }
}
