import SwiftUI
import UIKit

/// The small pleasures of the games: a burst of paper confetti, a tap in
/// the hand, a number that counts up.
enum Juice {
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func failure() { UINotificationFeedbackGenerator().notificationOccurred(.error) }

    /// True when the picture was bundled; art is optional everywhere.
    /// Paper and ink that stay put in both colour schemes: game pieces are
    /// physical things on a night table, not interface surfaces.
    static let paper = Color(hex: 0xF3EEE4)
    static let ink = Color(hex: 0x17130E)

    static func has(_ image: String) -> Bool { UIImage(named: image) != nil }
}

/// Paper confetti in the colours of the app, thrown once from the top.
struct Confetti: View {
    var pieces = 90
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation) { clock in
            Canvas { context, size in
                let t = clock.date.timeIntervalSince(start)
                guard t < 3.2 else { return }
                let colors: [Color] = [Gallery.red, Gallery.blue, Gallery.ochre, Gallery.green, .white]
                for index in 0..<pieces {
                    // Every piece has its own fixed path, drawn from its number.
                    let a = Double((index * 7919) % 1000) / 1000
                    let b = Double((index * 104_729) % 1000) / 1000
                    let c = Double((index * 1_299_709) % 1000) / 1000
                    let x = size.width * (0.5 + (a - 0.5) * (0.4 + t * 0.9))
                    let y = -20 + (160 + 520 * b) * t + 260 * t * t - 180 * t * c
                    let w = 6 + 6 * c, h = 10 + 8 * a
                    var piece = context
                    piece.translateBy(x: x, y: y)
                    piece.rotate(by: .radians(t * (3 + 6 * b) + a * 6))
                    piece.opacity = max(0, 1 - t / 3.2)
                    piece.fill(Path(CGRect(x: -w / 2, y: -h / 2, width: w, height: h)), with: .color(colors[index % colors.count]))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .onAppear { start = .now }
    }
}

/// A number that runs up to its value instead of jumping there.
struct CountUp: View {
    var value: Int
    var font: Font
    @State private var shown = 0

    var body: some View {
        Text("\(shown)")
            .font(font)
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(shown)))
            .task(id: value) {
                let from = shown
                for step in 1...20 {
                    try? await Task.sleep(for: .milliseconds(28))
                    withAnimation(.snappy(duration: 0.12)) { shown = from + (value - from) * step / 20 }
                }
            }
    }
}
