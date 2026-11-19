import SwiftUI

/// A burst of light for a moment of success. Change `trigger` to fire it.
struct Sparks: View {
    var trigger: Int
    var colors: [Color]

    @State private var startedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let life = 1.5

    var body: some View {
        TimelineView(.animation(paused: startedAt == nil)) { moment in
            Canvas { context, size in
                guard let startedAt else { return }
                let age = moment.date.timeIntervalSince(startedAt)
                guard age < life else { return }
                let progress = age / life
                let centre = CGPoint(x: size.width / 2, y: size.height * 0.46)
                context.blendMode = .plusLighter

                // A flash at the heart of it.
                let flash = max(0, 1 - progress * 5)
                if flash > 0 {
                    let radius = 60 + 240 * progress * 5
                    let rect = CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .radialGradient(
                        Gradient(colors: [.white.opacity(0.9 * flash), .white.opacity(0)]),
                        center: centre, startRadius: 0, endRadius: radius))
                }

                for index in 0..<90 {
                    let seed = Double(index) + Double(trigger) * 7
                    let angle = unit(seed * 12.9898) * 2 * .pi
                    let power = 0.35 + 0.65 * unit(seed * 78.233)
                    let eased = 1 - pow(1 - progress, 3)
                    let reach = 340 * power * eased
                    let fall = 220 * progress * progress * (0.4 + power)
                    let head = CGPoint(x: centre.x + cos(angle) * reach, y: centre.y + sin(angle) * reach + fall)
                    // Each spark drags a short tail behind it.
                    let back = max(0, eased - 0.10)
                    let tail = CGPoint(x: centre.x + cos(angle) * 340 * power * back,
                                       y: centre.y + sin(angle) * 340 * power * back + fall * 0.8)
                    let fade = pow(1 - progress, 1.4)
                    let color = colors[index % colors.count]
                    var streak = Path()
                    streak.move(to: tail)
                    streak.addLine(to: head)
                    context.stroke(streak, with: .color(color.opacity(0.55 * fade)),
                                   style: StrokeStyle(lineWidth: 1.5 + 2.5 * power * fade, lineCap: .round))
                    let radius = (1.5 + 3.5 * power) * fade
                    let rect = CGRect(x: head.x - radius, y: head.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(fade)))
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            guard !reduceMotion else { return }
            let stamp = Date.now
            startedAt = stamp
            Task {
                try? await Task.sleep(for: .seconds(life))
                if startedAt == stamp { startedAt = nil }
            }
        }
    }

    private func unit(_ value: Double) -> Double {
        let raw = sin(value) * 43_758.5453
        return raw - floor(raw)
    }
}
