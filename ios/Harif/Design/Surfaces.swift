import SwiftUI

/// A button that presses in under the finger and springs back.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .rotation3DEffect(.degrees(configuration.isPressed ? 7 : 0), axis: (x: 1, y: 0, z: 0))
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(duration: 0.3, bounce: 0.5), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}

extension View {
    /// A floating pane of liquid glass.
    func glassPane(cornerRadius: CGFloat = 28, tint: Color? = nil) -> some View {
        glassEffect(tint.map { Glass.regular.tint($0.opacity(0.28)) } ?? Glass.regular,
                    in: .rect(cornerRadius: cornerRadius))
    }

    /// Swings up into place, a beat after the one before it.
    func arrives(_ shown: Bool, order: Int) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 60)
            .scaleEffect(shown ? 1 : 0.8)
            .rotation3DEffect(.degrees(shown ? 0 : 38), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.6)
            .blur(radius: shown ? 0 : 8)
            .animation(.spring(duration: 0.75, bounce: 0.32).delay(0.08 * Double(order)), value: shown)
    }

    /// Bobs gently, each view on its own beat, so the screen never sits dead still.
    func floats(_ seed: Double) -> some View {
        modifier(Floating(seed: seed))
    }
}

private struct Floating: ViewModifier {
    let seed: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var up = false

    func body(content: Content) -> some View {
        content
            .offset(y: reduceMotion ? 0 : (up ? -4 : 4))
            .onAppear {
                withAnimation(.easeInOut(duration: 2.6 + seed.truncatingRemainder(dividingBy: 1.3)).repeatForever(autoreverses: true)
                    .delay(seed.truncatingRemainder(dividingBy: 1.1))) {
                    up = true
                }
            }
    }
}

/// A row of capsules showing how far along a sequence is, like a film strip.
struct Strip: View {
    var count: Int
    var current: Int
    /// From 0 to 1, how much of the current part is done.
    var fill: Double
    var color: Color = .white

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                GeometryReader { box in
                    Capsule()
                        .fill(color.opacity(0.22))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(color)
                                .frame(width: box.size.width * share(index))
                                .shadow(color: color.opacity(0.9), radius: index == current ? 6 : 0)
                        }
                }
                .frame(height: 5)
            }
        }
        .animation(.smooth(duration: 0.4), value: current)
    }

    private func share(_ index: Int) -> Double {
        if index < current { return 1 }
        if index == current { return max(0, min(1, fill)) }
        return 0
    }
}

/// Rings that spread out from behind a symbol, like a signal.
struct Pulse: View {
    var color: Color = .white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { moment in
            let time = moment.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                for ring in 0..<4 {
                    let phase = (time * 0.45 + Double(ring) / 4).truncatingRemainder(dividingBy: 1)
                    let radius = phase * min(size.width, size.height) / 2
                    let rect = CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(color.opacity(0.55 * (1 - phase))),
                                   lineWidth: 2.5 * (1 - phase) + 0.5)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Headline type with light running through it.
struct Shine: ViewModifier {
    var tones: [Color]

    func body(content: Content) -> some View {
        content
            .foregroundStyle(LinearGradient(colors: [.white, tones[2], .white], startPoint: .topLeading, endPoint: .bottomTrailing))
            .shadow(color: tones[1].opacity(0.8), radius: 18)
    }
}

extension View {
    func shine(_ tones: [Color] = Palette.night) -> some View { modifier(Shine(tones: tones)) }
}
