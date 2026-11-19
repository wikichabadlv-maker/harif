import SwiftUI

/// A burst of light for a moment of success. Change `trigger` to fire it.
struct Sparks: View {
    var trigger: Int
    var colors: [Color]

    @State private var startedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let life = 1.1

    var body: some View {
        TimelineView(.animation(paused: startedAt == nil)) { moment in
            Canvas { context, size in
                guard let startedAt else { return }
                let age = moment.date.timeIntervalSince(startedAt)
                guard age < life else { return }
                let progress = age / life
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                for index in 0..<44 {
                    let seed = Double(index) + Double(trigger) * 7
                    let angle = unit(seed * 12.9898) * 2 * .pi
                    let reach = (60 + 150 * unit(seed * 78.233)) * (1 - pow(1 - progress, 3))
                    let fall = 90 * progress * progress
                    let point = CGPoint(x: centre.x + cos(angle) * reach,
                                        y: centre.y + sin(angle) * reach + fall)
                    let radius = (2 + 3.5 * unit(seed * 39.425)) * (1 - progress)
                    let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    let color = colors[index % colors.count].opacity(1 - progress)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            guard !reduceMotion else { return }
            startedAt = .now
            Task {
                try? await Task.sleep(for: .seconds(life))
                startedAt = nil
            }
        }
    }

    private func unit(_ value: Double) -> Double {
        let raw = sin(value) * 43_758.5453
        return raw - floor(raw)
    }
}
