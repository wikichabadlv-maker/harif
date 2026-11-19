import SwiftUI

/// The living backdrop of the app: a nebula computed on the graphics chip,
/// with stars at three depths. It drifts on its own and leans with the phone.
struct Aurora: View {
    var tones: [Color]
    var speed: Double = 1
    /// From 0 to 2: how much light runs through the clouds.
    var energy: Double = 1

    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var born = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: reduceMotion)) { moment in
            let time = reduceMotion ? 20 : moment.date.timeIntervalSince(born) * speed + 20
            let lean = CGPoint(x: tilt.x, y: tilt.y)
            let deep = tones[0], mid = tones[1], bright = tones[2]
            let power = energy
            Rectangle()
                .fill(.black)
                .visualEffect { content, proxy in
                    content.colorEffect(ShaderLibrary.nebula(
                        .float2(proxy.size),
                        .float(time),
                        .float2(lean),
                        .color(deep),
                        .color(mid),
                        .color(bright),
                        .float(power)
                    ))
                }
        }
        .onAppear { tilt.begin() }
        .onDisappear { tilt.end() }
    }
}

extension View {
    /// A holographic sheen over a coloured surface.
    func foil(strength: Double = 1, lean: CGSize = .zero) -> some View {
        modifier(Foil(strength: strength, lean: lean))
    }

    /// A ring of distortion that spreads from the middle each time `trigger` changes.
    func shockwave(trigger: Int) -> some View {
        modifier(Shockwave(trigger: trigger))
    }
}

private struct Foil: ViewModifier {
    var strength: Double
    var lean: CGSize

    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var born = Date.now

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: reduceMotion)) { moment in
            let time = moment.date.timeIntervalSince(born)
            let slant = CGPoint(x: tilt.x + lean.width / 160, y: tilt.y - lean.height / 160)
            let power = strength
            content.visualEffect { view, proxy in
                view.colorEffect(ShaderLibrary.foil(
                    .float2(proxy.size),
                    .float2(slant),
                    .float(time),
                    .float(power)
                ))
            }
        }
    }
}

private struct Shockwave: ViewModifier {
    var trigger: Int

    @State private var startedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let life = 1.6

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: startedAt == nil)) { moment in
            let time = startedAt.map { moment.date.timeIntervalSince($0) } ?? 0
            let active = startedAt != nil
            content.visualEffect { view, proxy in
                view.layerEffect(
                    ShaderLibrary.ripple(
                        .float2(proxy.size.width / 2, proxy.size.height * 0.46),
                        .float(time),
                        .float(18),
                        .float(16),
                        .float(5),
                        .float(1100)
                    ),
                    maxSampleOffset: CGSize(width: 24, height: 24),
                    isEnabled: active
                )
            }
        }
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
}

/// Kept for places that want a few extra drifting lights in front of a scene.
struct Fireflies: View {
    var count = 26
    var color: Color = .white

    var body: some View { Color.clear.allowsHitTesting(false) }
}
