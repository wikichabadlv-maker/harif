import SwiftUI

/// A slow, living field of colour that drifts on its own and leans with the
/// phone. It is the backdrop of every hero area.
struct Aurora: View {
    var tones: [Color]
    var speed: Double = 1

    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { moment in
            let t = reduceMotion ? 0 : moment.date.timeIntervalSinceReferenceDate * 0.35 * speed
            MeshGradient(width: 3, height: 3, points: points(t), colors: colors)
        }
        .onAppear { tilt.begin() }
        .onDisappear { tilt.end() }
    }

    private var colors: [Color] {
        let deep = tones[0], mid = tones[1], bright = tones[2]
        return [
            deep, mid, deep,
            mid, bright, mid,
            deep, mid, Palette.ink,
        ]
    }

    private func points(_ t: Double) -> [SIMD2<Float>] {
        let lean = reduceMotion ? (0.0, 0.0) : (tilt.x * 0.10, tilt.y * 0.10)
        func p(_ x: Double, _ y: Double) -> SIMD2<Float> {
            SIMD2(Float(max(0, min(1, x))), Float(max(0, min(1, y))))
        }
        return [
            p(0, 0), p(0.5 + 0.12 * sin(t * 0.9), 0), p(1, 0),
            p(0, 0.5 + 0.14 * cos(t * 0.7)),
            p(0.5 + 0.18 * sin(t) + lean.0, 0.5 + 0.18 * cos(t * 1.3) - lean.1),
            p(1, 0.5 + 0.14 * sin(t * 0.8)),
            p(0, 1), p(0.5 + 0.12 * cos(t * 1.1), 1), p(1, 1),
        ]
    }
}

/// Small lights that hang in front of an aurora and shift more than it does
/// when the phone tilts, which gives the scene depth.
struct Fireflies: View {
    var count = 26
    var color: Color = .white

    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { moment in
            let t = moment.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for index in 0..<count {
                    let seed = Double(index)
                    let depth = 0.4 + 0.6 * unit(seed * 12.9898)
                    let x = unit(seed * 78.233) * size.width + tilt.x * 26 * depth
                        + sin(t * 0.25 + seed) * 6
                    let y = unit(seed * 39.425) * size.height - tilt.y * 26 * depth
                        + cos(t * 0.2 + seed * 2) * 6
                    let glow = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (0.6 + depth) + seed * 3))
                    let radius = 0.8 + 1.8 * depth
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.75 * glow * depth)))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func unit(_ value: Double) -> Double {
        let raw = sin(value) * 43_758.5453
        return raw - floor(raw)
    }
}
