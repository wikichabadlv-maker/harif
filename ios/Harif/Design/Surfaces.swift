import SwiftUI

/// A button that presses in under the finger and springs back.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.955 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(duration: 0.28, bounce: 0.4), value: configuration.isPressed)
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

    /// Rises into place a moment after its neighbours, by its place in line.
    func arrives(_ shown: Bool, order: Int) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 26)
            .scaleEffect(shown ? 1 : 0.96)
            .animation(.spring(duration: 0.6, bounce: 0.3).delay(0.07 * Double(order)), value: shown)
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
                        .fill(color.opacity(0.25))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(color)
                                .frame(width: box.size.width * share(index))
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
