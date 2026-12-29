import SwiftUI

/// Marks the words that a marker pen goes over.
private struct Penned: TextAttribute {}

/// Draws the pen from right to left, line after line, under the letters.
private struct Pen: TextRenderer {
    var sweep: Double
    var ink: Color

    var animatableData: Double {
        get { sweep }
        set { sweep = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var strokes: [CGRect] = []
        for line in layout {
            var stroke: CGRect?
            for run in line where run[Penned.self] != nil {
                let rect = run.typographicBounds.rect
                stroke = stroke?.union(rect) ?? rect
            }
            if let stroke { strokes.append(stroke) }
        }
        var left = strokes.reduce(0) { $0 + $1.width } * sweep
        for stroke in strokes where left > 0 {
            let width = min(left, stroke.width)
            left -= width
            let mark = CGRect(x: stroke.maxX - width - 3, y: stroke.minY + stroke.height * 0.12, width: width + 6, height: stroke.height * 0.82)
            context.fill(Path(roundedRect: mark, cornerRadius: 5), with: .color(ink))
        }
        for line in layout { context.draw(line) }
    }
}

/// A paragraph whose key words, written between « and », are marked with a
/// pen when the reader reaches them.
struct MarkedText: View {
    var text: String
    var ink: Color = Gallery.ochre.opacity(0.42)

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var sweep = 0.0

    init(_ text: String, ink: Color = Gallery.ochre.opacity(0.42)) {
        self.text = text
        self.ink = ink
    }

    static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "«", with: "").replacingOccurrences(of: "»", with: "")
    }

    private var pieces: Text {
        var whole = Text(verbatim: "")
        for (index, open) in text.components(separatedBy: "«").enumerated() {
            guard index > 0, let end = open.range(of: "»") else {
                whole = whole + Text(verbatim: open)
                continue
            }
            whole = whole + Text(verbatim: String(open[..<end.lowerBound])).customAttribute(Penned())
                + Text(verbatim: String(open[end.upperBound...]))
        }
        return whole
    }

    var body: some View {
        if text.contains("«") {
            pieces
                .textRenderer(Pen(sweep: sweep, ink: ink))
                .onScrollVisibilityChange(threshold: 0.6) { if $0 { mark() } }
                .onAppear { if Stagehand.demo || still { sweep = 1 } }
        } else {
            Text(text)
        }
    }

    private func mark() {
        guard sweep == 0 else { return }
        withAnimation(still ? nil : .easeInOut(duration: 1.1).delay(0.35)) { sweep = 1 }
    }
}

/// A case told as scenes. Each touch turns the stage to the next moment,
/// and what was already told stays on the page.
struct StoryScenes: View {
    var part: Chapter.Part
    var speaking: Bool

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var told = 1
    @State private var beat = 0

    private var lines: [String] { part.t.components(separatedBy: "\n") }
    private var count: Int { speaking ? lines.count : min(told, lines.count) }
    private var symbol: String { (part.d ?? []).indices.contains(count - 1) ? (part.d ?? [])[count - 1].at(0) : "book.fill" }
    private let tint = Gallery.blue

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            stage
            VStack(alignment: .leading, spacing: 16) {
                ForEach(0..<count, id: \.self) { index in
                    MarkedText(lines[index]).font(.body).lineSpacing(8)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .opacity(index == count - 1 || count == lines.count ? 1 : 0.62)
                        .transition(still ? .opacity : .offset(y: 28).combined(with: .opacity))
                }
                if count < lines.count {
                    Button(action: turn) {
                        Label(count == lines.count - 1 ? "איך זה נגמר?" : "ומה קרה אז?", systemImage: "arrow.down")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(tint, in: .capsule)
                    }
                    .buttonStyle(Press())
                }
            }
            .padding(20)
        }
        .background(Gallery.raised)
        .clipShape(.rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(tint.opacity(speaking ? 0.9 : 0), lineWidth: 2.5) }
        .onAppear { if Stagehand.demo { told = lines.count } }
    }

    private var stage: some View {
        ZStack {
            LinearGradient(colors: [tint.mix(with: .white, by: 0.12), tint.mix(with: .black, by: 0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
            // A light that wanders over the stage from scene to scene.
            Circle().fill(.white.opacity(0.14)).frame(width: 230, height: 230)
                .offset(x: CGFloat(count % 2 == 0 ? 70 : -70), y: CGFloat(count % 3) * 16 - 20)
            Glyph(name: symbol, size: 74)
                .foregroundStyle(.white)
                .symbolEffect(.bounce, value: beat)
                .id(symbol)
                .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                                           removal: .move(edge: .trailing).combined(with: .opacity)))
                .offset(y: -14)
            VStack(alignment: .leading, spacing: 10) {
                Spacer()
                HStack(alignment: .bottom) {
                    Text(part.h ?? "").font(Gallery.serif(23)).fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                HStack(spacing: 5) {
                    ForEach(lines.indices, id: \.self) { index in
                        Capsule().fill(.white.opacity(index < count ? 1 : 0.3)).frame(height: 4)
                    }
                }
                .accessibilityHidden(true)
            }
            .foregroundStyle(.white)
            .padding(18)
            .background(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .top, endPoint: .bottom).frame(height: 110)
            }
        }
        .frame(height: 230)
        .clipped()
        .contentShape(.rect)
        .onTapGesture(perform: turn)
    }

    private func turn() {
        guard told < lines.count else { return beat += 1 }
        Juice.tap(.medium)
        Sound.play(.slide)
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { told += 1 }
        beat += 1
    }
}

/// The heading of a new part. Its line is drawn when it arrives.
struct PartHeading: View {
    var text: String
    var tint: Color

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var seen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Capsule().fill(tint).frame(width: seen || still ? 64 : 8, height: 5)
            Text(text).font(Gallery.serif(28)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
        }
        .onScrollVisibilityChange(threshold: 0.6) { if $0 { withAnimation(Gallery.land.delay(0.15)) { seen = true } } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// Comes up into its place as the reader reaches it.
    func arrives(_ still: Bool) -> some View {
        scrollTransition(topLeading: .identity, bottomTrailing: .interactive.threshold(.visible(0.12))) { content, phase in
            content
                .opacity(phase.isIdentity || still ? 1 : 0.15)
                .offset(y: phase.isIdentity || still ? 0 : 36)
                .scaleEffect(phase.isIdentity || still ? 1 : 0.97)
        }
    }
}
