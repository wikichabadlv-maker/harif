import SwiftUI

/// Your knowledge as a galaxy. Every item you are learning is a star in the
/// colour of its realm: bright when it is held firmly, pulsing when it is due.
/// The faint stars around them are what is still to come. The whole galaxy
/// turns slowly and leans with the phone.
struct Sky: View {
    let items: [Item]
    let strength: (Item) -> Double
    var now: Date = .now

    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var born = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: reduceMotion)) { moment in
            let time = moment.date.timeIntervalSince(born)
            Canvas { context, size in
                draw(&context, size, time)
            }
        }
        .allowsHitTesting(false)
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double) {
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height * 1.5) * 0.56
        let spin = time * 0.10
        // The galaxy is a disc seen from above and to the side; tilting the
        // phone changes the angle it is seen from.
        let pitch = 1.05 + tilt.y * 0.25
        let roll = tilt.x * 0.35
        context.blendMode = .plusLighter

        func project(_ r: Double, _ angle: Double, _ lift: Double) -> (CGPoint, Double) {
            let x = cos(angle + spin) * r
            let z = sin(angle + spin) * r
            let y = lift
            let y2 = y * cos(pitch) - z * sin(pitch)
            let z2 = y * sin(pitch) + z * cos(pitch)
            let x2 = x * cos(roll) - y2 * sin(roll)
            let y3 = x * sin(roll) + y2 * cos(roll)
            let depth = 1 / (1.9 - z2 * 0.55)
            return (CGPoint(x: centre.x + x2 * radius * depth * 1.7, y: centre.y + y3 * radius * depth * 1.7), depth)
        }

        // A glowing core.
        let core = radius * 0.5
        context.fill(Path(ellipseIn: CGRect(x: centre.x - core, y: centre.y - core * 0.6, width: core * 2, height: core * 1.2)),
                     with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9C9).opacity(0.55), Palette.night[2].opacity(0.30), .clear]),
                                           center: centre, startRadius: 0, endRadius: core))

        // The stars to come: two spiral arms of dust.
        for index in 0..<420 {
            let seed = Double(index)
            let along = unit(seed * 12.9898)
            let arm = Double(index % 2) * .pi
            let r = 0.12 + 0.88 * along
            let angle = arm + along * 5.2 + (unit(seed * 78.233) - 0.5) * 0.9
            let lift = (unit(seed * 39.425) - 0.5) * 0.10
            let (point, depth) = project(r, angle, lift)
            let glow = 0.45 + 0.45 * (0.5 + 0.5 * sin(time * (0.5 + along) + seed))
            let dot = 0.8 + 1.9 * depth * unit(seed * 3.3)
            context.fill(Path(ellipseIn: CGRect(x: point.x - dot, y: point.y - dot, width: dot * 2, height: dot * 2)),
                         with: .color(.white.opacity(glow * depth)))
        }

        // Your stars.
        for (index, item) in items.enumerated() {
            let seed = Double(abs(item.id.hashValue % 10_000)) + Double(index) * 13
            let along = unit(seed * 12.9898)
            let r = 0.22 + 0.62 * along
            let angle = Double(index) * 2.399 + along * 2.0
            let lift = (unit(seed * 39.425) - 0.5) * 0.14
            let (point, depth) = project(r, angle, lift)
            let held = strength(item)
            let due = item.trace.due <= now
            let pulse = due ? 0.5 + 0.5 * sin(time * 2.4 + seed) : 1
            let color = item.realm.tones[2]
            let halo = (10 + 16 * held + (due ? 10 * pulse : 0)) * depth * 1.5
            context.fill(Path(ellipseIn: CGRect(x: point.x - halo, y: point.y - halo, width: halo * 2, height: halo * 2)),
                         with: .radialGradient(Gradient(colors: [color.opacity(0.55 + 0.25 * pulse), color.opacity(0)]),
                                               center: point, startRadius: 0, endRadius: halo))
            let body = (2.2 + 2.6 * held) * depth * 1.5
            context.fill(Path(ellipseIn: CGRect(x: point.x - body, y: point.y - body, width: body * 2, height: body * 2)),
                         with: .color(.white))
            if due {
                // Four thin rays mark a star that is waiting for you.
                let ray = halo * (0.9 + 0.5 * pulse)
                var cross = Path()
                cross.move(to: CGPoint(x: point.x - ray, y: point.y))
                cross.addLine(to: CGPoint(x: point.x + ray, y: point.y))
                cross.move(to: CGPoint(x: point.x, y: point.y - ray))
                cross.addLine(to: CGPoint(x: point.x, y: point.y + ray))
                context.stroke(cross, with: .color(.white.opacity(0.5 * pulse)), lineWidth: 0.8)
            }
        }
    }

    private func unit(_ value: Double) -> Double {
        let raw = sin(value) * 43_758.5453
        return raw - floor(raw)
    }
}
