import SwiftUI

/// The hall: curtains, two lecterns, a chair between them, and heads in the
/// dark. Whoever is speaking stands in the light, and speaks with the sound.
struct StageScene: View {
    var debate: Arena.Debate
    var who: String?
    var level: Double
    var height: CGFloat = 270
    var names = true

    @Environment(\.accessibilityReduceMotion) private var still

    private var cast: [Arena.Speaker] {
        // The one against stands on the left, the one for on the right, the chair between.
        let order: [Arena.Role] = [.against, .chair, .for]
        return order.compactMap { role in debate.speakers.first { $0.role == role } }
    }
    private var guest: Arena.Speaker? { debate.speakers.first { $0.role == .guest && $0.id == who } }

    var body: some View {
        TimelineView(.animation(minimumInterval: level > 0 || who != nil ? 1 / 30 : 1 / 12, paused: still)) { clock in
            let t = clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                paint(&context, size, t)
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            HStack(spacing: 0) {
                ForEach(names ? cast : []) { speaker in
                    VStack(spacing: 1) {
                        Text(speaker.first).font(.footnote.weight(.heavy))
                        Text(label(speaker.role)).font(.caption2.weight(.semibold)).opacity(0.75)
                    }
                    .opacity(who == nil || who == speaker.id ? 1 : 0.45)
                    .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(.white)
            .padding(.top, 12)
            .environment(\.layoutDirection, .leftToRight)
        }
        .environment(\.layoutDirection, .leftToRight)
        .animation(.easeOut(duration: 0.3), value: who)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(who.flatMap(debate.speaker).map { "על הבמה: \($0.name), \(label($0.role))" } ?? "במת הדיבייט")
    }

    private func label(_ role: Arena.Role) -> String {
        switch role {
        case .for: "בעד"
        case .against: "נגד"
        case .chair: "מנחה"
        case .guest: "קהל"
        }
    }

    private func paint(_ context: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, h = size.height
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(colors: [Color(hex: 0x2A1430), Color(hex: 0x140B1C)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        // The curtain hangs in folds that breathe a little.
        for fold in 0..<14 {
            let x = w * CGFloat(fold) / 13
            let sway = CGFloat(sin(t * 0.7 + Double(fold) * 0.9)) * 2.5
            var path = Path()
            path.move(to: CGPoint(x: x - 9, y: 0))
            path.addQuadCurve(to: CGPoint(x: x - 7 + sway, y: h * 0.74), control: CGPoint(x: x - 15 + sway, y: h * 0.4))
            path.addLine(to: CGPoint(x: x + 9 + sway, y: h * 0.74))
            path.addQuadCurve(to: CGPoint(x: x + 7, y: 0), control: CGPoint(x: x + 2 + sway, y: h * 0.4))
            context.fill(path, with: .color(Color(hex: 0x7E1F34).opacity(0.55)))
        }
        // The floor of the stage.
        context.fill(Path(CGRect(x: 0, y: h * 0.74, width: w, height: h * 0.26)), with: .linearGradient(
            Gradient(colors: [Color(hex: 0x6B4326), Color(hex: 0x2B1A12)]), startPoint: CGPoint(x: 0, y: h * 0.74), endPoint: CGPoint(x: 0, y: h)))

        let spots = cast.enumerated().map { (index, speaker) in (speaker, w * (CGFloat(index) + 0.5) / CGFloat(max(1, cast.count))) }
        for (speaker, x) in spots where speaker.id == who {
            var cone = Path()
            cone.move(to: CGPoint(x: w / 2 + (x - w / 2) * 0.55 - 8, y: -10))
            cone.addLine(to: CGPoint(x: w / 2 + (x - w / 2) * 0.55 + 8, y: -10))
            cone.addLine(to: CGPoint(x: x + w * 0.17, y: h * 0.8))
            cone.addLine(to: CGPoint(x: x - w * 0.17, y: h * 0.8))
            cone.closeSubpath()
            context.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.5), Color(hex: 0xFFE9B0).opacity(0.1)]),
                                                     startPoint: CGPoint(x: x, y: 0), endPoint: CGPoint(x: x, y: h * 0.8)))
            context.fill(Path(ellipseIn: CGRect(x: x - w * 0.17, y: h * 0.755, width: w * 0.34, height: h * 0.1)), with: .color(Color(hex: 0xFFE9B0).opacity(0.28)))
        }
        for (speaker, x) in spots {
            let talking = speaker.id == who
            var layer = context
            let lean = talking ? CGFloat(sin(t * 2.1)) * 1.6 : 0
            layer.translateBy(x: x + lean, y: h * (speaker.role == .chair ? 0.47 : 0.45))
            let scale = h / 270 * (speaker.role == .chair ? 0.86 : 1)
            layer.scaleBy(x: scale, y: scale)
            layer.opacity = who == nil || talking ? 1 : 0.62
            Figure.of(speaker.id).draw(&layer, mouth: talking ? level : 0, t: t + Double(x))
            lectern(&layer, chair: speaker.role == .chair, tint: speaker.role == .for ? Gallery.blue : (speaker.role == .against ? Gallery.coral : Gallery.ochre))
        }
        // Heads in the dark; one stands up when the audience is given a word.
        for row in 0..<2 {
            let count = 9 + row
            for head in 0..<count {
                let x = w * (CGFloat(head) + (row == 0 ? 0.5 : 0)) / CGFloat(count - row)
                let nod = CGFloat(sin(t * 1.1 + Double(head * 3 + row))) * 1.2
                let y = h * (row == 0 ? 0.9 : 0.985) + nod
                let r: CGFloat = row == 0 ? 11 : 14
                let shade = row == 0 ? Color(hex: 0x1F1226) : Color(hex: 0x0D0713)
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2.2)), with: .color(shade))
                context.fill(Path(ellipseIn: CGRect(x: x - r * 1.9, y: y + r * 0.9, width: r * 3.8, height: r * 3)), with: .color(shade))
            }
        }
        if let guest {
            var layer = context
            layer.translateBy(x: w * 0.5, y: h * 0.74)
            layer.scaleBy(x: h / 270 * 0.9, y: h / 270 * 0.9)
            layer.fill(Path(ellipseIn: CGRect(x: -62, y: -58, width: 124, height: 130)), with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.5), .clear]), center: .zero, startRadius: 4, endRadius: 66))
            Figure.of(guest.id).draw(&layer, mouth: level, t: t)
        }
    }

    private func lectern(_ context: inout GraphicsContext, chair: Bool, tint: Color) {
        var top = Path()
        top.move(to: CGPoint(x: -33, y: 40)); top.addLine(to: CGPoint(x: 33, y: 40))
        top.addLine(to: CGPoint(x: 27, y: 49)); top.addLine(to: CGPoint(x: -27, y: 49)); top.closeSubpath()
        context.fill(Path(roundedRect: CGRect(x: -25, y: 46, width: 50, height: chair ? 42 : 46), cornerRadius: 4), with: .color(Color(hex: 0x4A2C1A)))
        context.fill(top, with: .color(Color(hex: 0x7A4B2B)))
        context.fill(Path(roundedRect: CGRect(x: -14, y: 56, width: 28, height: 20), cornerRadius: 4), with: .color(tint))
        // The microphone.
        var neck = Path()
        neck.move(to: CGPoint(x: 17, y: 41)); neck.addQuadCurve(to: CGPoint(x: 9, y: 22), control: CGPoint(x: 19, y: 28))
        context.stroke(neck, with: .color(.black.opacity(0.8)), lineWidth: 2)
        context.fill(Path(ellipseIn: CGRect(x: 4, y: 16, width: 9, height: 9)), with: .color(Color(hex: 0x222222)))
    }

    /// A paper figure: a face, hair, a jacket, and a mouth that opens with the voice.
    struct Figure {
        enum Hair { case bun, short, bob, swept, curly, long, cap }
        var skin: UInt32, hair: UInt32, style: Hair, coat: UInt32, shirt: UInt32
        var glasses = false, beard = false

        static func of(_ id: String) -> Figure {
            switch id {
            case "nora": Figure(skin: 0x8D5A3B, hair: 0x2A1C18, style: .bun, coat: 0x2E5E52, shirt: 0xF6EFE2, glasses: true)
            case "theo": Figure(skin: 0xEDBE98, hair: 0x6A3B1F, style: .swept, coat: 0x2F4F8F, shirt: 0xF2C14E)
            case "imogen": Figure(skin: 0xF3CDB0, hair: 0xC9C3BC, style: .bob, coat: 0x8C2F4B, shirt: 0xFFFFFF, glasses: true)
            case "reed": Figure(skin: 0xE8B690, hair: 0xDAD6CF, style: .short, coat: 0x3B3B46, shirt: 0xFFFFFF, glasses: true, beard: true)
            case "adam": Figure(skin: 0xD9A27A, hair: 0x1E1613, style: .curly, coat: 0x23507A, shirt: 0xDCE8F2, beard: true)
            case "claire": Figure(skin: 0xF0C5A4, hair: 0xA4481F, style: .long, coat: 0xB5533C, shirt: 0xF6EFE2)
            case "guest2": Figure(skin: 0xC98F66, hair: 0x2B1B14, style: .long, coat: 0x1E8C5A, shirt: 0xF6EFE2)
            case "sam": Figure(skin: 0xE8B690, hair: 0x3A2416, style: .cap, coat: 0x12707A, shirt: 0xF2C14E, beard: true)
            case "jess": Figure(skin: 0x9C6644, hair: 0x1B1210, style: .curly, coat: 0x7A4BA8, shirt: 0xF6EFE2)
            case "mc": Figure(skin: 0xC98F66, hair: 0x1B1210, style: .cap, coat: 0xE8452C, shirt: 0xFFFFFF, glasses: true)
            default: Figure(skin: 0xEDBE98, hair: 0xB98A4A, style: .short, coat: 0x6B604F, shirt: 0xFFFFFF)
            }
        }

        func draw(_ c: inout GraphicsContext, mouth: Double, t: Double) {
            let face = Color(hex: skin), dark = Color(hex: hair)
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path { Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)) }
            // Hair that falls behind.
            switch style {
            case .long: c.fill(Path(roundedRect: CGRect(x: -25, y: -32, width: 50, height: 62), cornerRadius: 22), with: .color(dark))
            case .bob: c.fill(Path(roundedRect: CGRect(x: -25, y: -32, width: 50, height: 46), cornerRadius: 18), with: .color(dark))
            case .bun: c.fill(oval(0, -36, 20, 18), with: .color(dark))
            default: break
            }
            // Shoulders, collar and neck.
            c.fill(Path(roundedRect: CGRect(x: -36, y: 20, width: 72, height: 56), cornerRadius: 22), with: .color(Color(hex: coat)))
            var collar = Path()
            collar.move(to: CGPoint(x: -11, y: 19)); collar.addLine(to: CGPoint(x: 11, y: 19)); collar.addLine(to: CGPoint(x: 0, y: 44)); collar.closeSubpath()
            c.fill(collar, with: .color(Color(hex: shirt)))
            c.fill(Path(roundedRect: CGRect(x: -7, y: 8, width: 14, height: 16), cornerRadius: 6), with: .color(face))
            c.fill(Path(roundedRect: CGRect(x: -7, y: 12, width: 14, height: 6), cornerRadius: 3), with: .color(.black.opacity(0.14)))
            // The head lifts a little on loud words.
            c.translateBy(x: 0, y: -CGFloat(mouth) * 1.6)
            c.fill(oval(-20, -7, 8, 11), with: .color(face)); c.fill(oval(20, -7, 8, 11), with: .color(face))
            c.fill(oval(0, -8, 40, 46), with: .color(face))
            if beard {
                var b = Path()
                b.move(to: CGPoint(x: -20, y: -5))
                b.addQuadCurve(to: CGPoint(x: 20, y: -5), control: CGPoint(x: 0, y: 46))
                b.addQuadCurve(to: CGPoint(x: -20, y: -5), control: CGPoint(x: 0, y: 6))
                c.fill(b, with: .color(dark))
            }
            var top = Path()
            switch style {
            case .short, .bun, .cap:
                top.move(to: CGPoint(x: -21, y: -10)); top.addQuadCurve(to: CGPoint(x: 21, y: -10), control: CGPoint(x: 0, y: -50))
                top.addQuadCurve(to: CGPoint(x: -21, y: -10), control: CGPoint(x: 0, y: -24))
            case .swept:
                top.move(to: CGPoint(x: -21, y: -8)); top.addQuadCurve(to: CGPoint(x: 24, y: -20), control: CGPoint(x: -6, y: -54))
                top.addQuadCurve(to: CGPoint(x: -21, y: -8), control: CGPoint(x: -4, y: -18))
            case .bob, .long:
                top.move(to: CGPoint(x: -23, y: -2)); top.addQuadCurve(to: CGPoint(x: 23, y: -2), control: CGPoint(x: 0, y: -62))
                top.addQuadCurve(to: CGPoint(x: -4, y: -24), control: CGPoint(x: 18, y: -18)); top.addQuadCurve(to: CGPoint(x: -23, y: -2), control: CGPoint(x: -16, y: -18))
            case .curly:
                for curl in 0..<8 {
                    let a = Double.pi * (1.06 + 0.88 * Double(curl) / 7)
                    top.addPath(oval(CGFloat(cos(a)) * 20, -12 + CGFloat(sin(a)) * 20, 17, 17))
                }
            }
            c.fill(top, with: .color(dark))
            if style == .cap {
                var cap = Path()
                cap.move(to: CGPoint(x: -22, y: -18)); cap.addQuadCurve(to: CGPoint(x: 22, y: -18), control: CGPoint(x: 0, y: -52)); cap.closeSubpath()
                cap.addRoundedRect(in: CGRect(x: -4, y: -21, width: 36, height: 6), cornerSize: CGSize(width: 3, height: 3))
                c.fill(cap, with: .color(Color(hex: coat)))
            }
            // Eyes blink every few seconds.
            let shut = t.truncatingRemainder(dividingBy: 3.7) < 0.13
            for x in [CGFloat(-8), 8] {
                c.fill(oval(x, -8, 4.6, shut ? 1 : 5.6), with: .color(Color(hex: 0x17130E)))
                let brow = CGFloat(mouth) * 2.4
                c.stroke(Path { $0.move(to: CGPoint(x: x - 5, y: -16 - brow)); $0.addQuadCurve(to: CGPoint(x: x + 5, y: -16 - brow), control: CGPoint(x: x, y: -19 - brow)) },
                         with: .color(dark), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                if glasses { c.stroke(oval(x, -8, 14, 13), with: .color(Color(hex: 0x17130E).opacity(0.85)), lineWidth: 1.6) }
            }
            if glasses { c.stroke(Path { $0.move(to: CGPoint(x: -1.5, y: -9)); $0.addLine(to: CGPoint(x: 1.5, y: -9)) }, with: .color(Color(hex: 0x17130E)), lineWidth: 1.6) }
            c.stroke(Path { $0.move(to: CGPoint(x: 0, y: -5)); $0.addQuadCurve(to: CGPoint(x: -1, y: 1), control: CGPoint(x: -4, y: 0)) },
                     with: .color(.black.opacity(0.25)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            if mouth > 0.08 {
                c.fill(oval(0, 7, 11 - CGFloat(mouth) * 2, 2 + CGFloat(mouth) * 9), with: .color(Color(hex: 0x6B1F22)))
            } else {
                c.stroke(Path { $0.move(to: CGPoint(x: -5, y: 6)); $0.addQuadCurve(to: CGPoint(x: 5, y: 6), control: CGPoint(x: 0, y: 9)) },
                         with: .color(Color(hex: 0x6B1F22)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
    }
}

/// The speech as running text: the word that is heard now is lit, and
/// what is not to be read yet stays covered.
struct RunningLine: View {
    var line: Arena.Line
    var time: Double
    var covered: Set<Int> = []
    var font: Font = .title3.weight(.semibold)

    var body: some View {
        Text(marked).font(font).lineSpacing(6)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.layoutDirection, .leftToRight)
    }

    private var marked: AttributedString {
        var all = AttributedString()
        for (index, word) in line.words.enumerated() {
            let hidden = covered.contains(index)
            var piece = AttributedString(hidden ? String(repeating: "▁", count: max(2, min(6, word.count))) : word)
            if line.w.indices.contains(index), !hidden {
                let now = line.w[index][0] <= time + 0.03 && time < line.w[index][1] + 0.05
                if now { piece.swiftUI.backgroundColor = Gallery.ochre.opacity(0.55) }
                else if time < line.w[index][0] { piece.swiftUI.foregroundColor = Gallery.quiet }
            }
            if hidden { piece.swiftUI.foregroundColor = Gallery.red }
            all += piece + AttributedString(" ")
        }
        return all
    }
}

/// How the understanding rose and fell along the round: the first hearing, and over it the last.
struct UnderstandingCurve: View {
    var first: Understanding
    var last: Understanding?
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var drawn = false

    var body: some View {
        GeometryReader { box in
            ZStack {
                shape(first, box.size, closed: true).fill(Gallery.coral.opacity(0.28))
                shape(first, box.size, closed: false).stroke(Gallery.coral, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: last == nil ? [] : [2, 7]))
                if let last {
                    shape(last, box.size, closed: true).fill(Gallery.green.opacity(drawn ? 0.25 : 0))
                    shape(last, box.size, closed: false).trim(from: 0, to: drawn ? 1 : 0)
                        .stroke(Gallery.green, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .task {
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(still ? nil : .easeOut(duration: 1.6)) { drawn = true }
        }
        .accessibilityHidden(true)
    }

    private func shape(_ value: Understanding, _ size: CGSize, closed: Bool) -> Path {
        let points = value.curve(points: 48)
        return Path { path in
            for (index, share) in points.enumerated() {
                let at = CGPoint(x: size.width * CGFloat(index) / 47, y: size.height * (0.96 - 0.9 * CGFloat(share)))
                if index == 0 { path.move(to: at) } else { path.addLine(to: at) }
            }
            if closed {
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                path.addLine(to: CGPoint(x: 0, y: size.height))
                path.closeSubpath()
            }
        }
    }
}
