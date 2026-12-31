import SwiftUI

// MARK: Design review

/// A mock screen on the table and a pencil in the hand. Each thing on it can
/// be touched. What helps is said to help; what hinders asks for words, and
/// only a detail with its possible effect is pinned to the screen.
struct CritiqueStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = 0
    @State private var pick: Int?
    /// The groups that were pinned, in the order they were found.
    @State private var pins: [String] = []
    @State private var order: [Int] = []
    @State private var said: Int?
    @State private var shake: CGFloat = 0
    @State private var twice = false
    @State private var float = false

    private var screens: [Chapter.Screen] { step.screens ?? [] }
    private var need: Int { step.count ?? 3 }
    private var done: Bool { pins.count >= need }
    private var spot: Chapter.Spot? {
        guard let pick, screens.indices.contains(at), screens[at].spots.indices.contains(pick) else { return nil }
        return screens[at].spots[pick]
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(step.title ?? "").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.courseWords)
                        Text(step.text ?? "").font(.title3.weight(.semibold)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                        tally
                        if screens.count > 1 { tabs }
                        if screens.indices.contains(at) { phone(screens[at]) }
                        reply.id("reply")
                        if done { ending.transition(still ? .opacity : .scale(scale: 0.94).combined(with: .opacity)) }
                        Color.clear.frame(height: 10).id("foot")
                    }
                    .padding(20)
                }
                .onChange(of: pick) { if pick != nil { show(reader, "reply") } }
                .onChange(of: said) { if said != nil { show(reader, done ? "foot" : "reply") } }
            }
            CourseButton(title: done ? "הלאה" : "עוד \(need - pins.count) למצוא", enabled: done, action: next)
        }
        .overlay { if done, !still { Confetti(pieces: 60) } }
        .onAppear {
            // Only once the page has settled, or the headings would float along.
            if !still {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(700))
                    withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { float = true }
                }
            }
            guard Stagehand.demo else { return }
            let all = screens.indices.flatMap { s in screens[s].spots.indices.map { (s, $0) } }
            if let first = all.first(where: { screens[$0.0].spots[$0.1].options != nil }) {
                at = first.0; choose(first.1); say(order.first { spot?.options?[$0].ok == true } ?? 0)
            }
        }
    }

    private func show(_ reader: ScrollViewProxy, _ id: String) {
        withAnimation(still ? nil : .easeInOut(duration: 0.45)) { reader.scrollTo(id, anchor: .bottom) }
    }

    /// Empty pin holes that fill as the difficulties are found.
    private var tally: some View {
        HStack(spacing: 10) {
            ForEach(0..<need, id: \.self) { index in
                let on = index < pins.count
                ZStack {
                    Circle().strokeBorder(Gallery.quiet.opacity(0.45), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                    if on { Pin(number: index + 1, size: 34).transition(still ? .opacity : .scale(scale: 2.4).combined(with: .opacity)) }
                }
                .frame(width: 34, height: 34)
            }
            Text(done ? "מצאת את כולם" : "\(pins.count) מתוך \(need)").font(.subheadline.weight(.bold)).foregroundStyle(Gallery.quiet)
                .contentTransition(.numericText())
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("נמצאו \(pins.count) מתוך \(need) קשיים")
    }

    private var tabs: some View {
        HStack(spacing: 8) {
            ForEach(screens.indices, id: \.self) { index in
                Button {
                    Juice.tap(); Sound.play(.slide)
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { at = index; pick = nil; said = nil }
                } label: {
                    Text(screens[index].name).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundStyle(index == at ? .white : Gallery.ink)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(index == at ? Gallery.course : Gallery.raised, in: .capsule)
                }
                .buttonStyle(Press())
                .accessibilityAddTraits(index == at ? .isSelected : [])
            }
        }
    }

    // MARK: The screen

    private func phone(_ screen: Chapter.Screen) -> some View {
        ZStack {
            // The cutting mat it lies on.
            RoundedRectangle(cornerRadius: 34).fill(LinearGradient(colors: [Gallery.teal.mix(with: .white, by: 0.12), Gallery.teal.mix(with: .black, by: 0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
            MatGrid().stroke(.white.opacity(0.1), lineWidth: 1).clipShape(.rect(cornerRadius: 34)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Capsule().fill(.black.opacity(0.14)).frame(width: 58, height: 5).frame(maxWidth: .infinity).padding(.bottom, 8).accessibilityHidden(true)
                ForEach(screen.spots.indices, id: \.self) { index in
                    let spot = screen.spots[index]
                    Button { choose(index) } label: {
                        MockPiece(kind: spot.k, text: spot.t)
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(pick == index ? Gallery.ochre.opacity(0.35) : .clear, in: .rect(cornerRadius: 14))
                            .overlay { if pick == index { RoundedRectangle(cornerRadius: 14).strokeBorder(Gallery.coral, style: StrokeStyle(lineWidth: 2.5, dash: [7, 5])) } }
                            .overlay(alignment: .topTrailing) {
                                if let group = spot.group, let number = pins.firstIndex(of: group) {
                                    Pin(number: number + 1, size: 30).offset(x: 6, y: -8)
                                        .transition(still ? .opacity : .asymmetric(insertion: .offset(y: -90).combined(with: .opacity), removal: .opacity))
                                }
                            }
                            .contentShape(.rect)
                    }
                    .buttonStyle(Press())
                    .modifier(Shake(turns: pick == index ? shake : 0))
                    .accessibilityHint("הקשה בודקת את הפרט הזה")
                }
            }
            .foregroundStyle(Juice.ink)
            .padding(18)
            .frame(maxWidth: 300)
            .background(Color(hex: 0xFFFDF8), in: .rect(cornerRadius: 30))
            .shadow(color: .black.opacity(0.35), radius: float ? 22 : 14, y: float ? 16 : 9)
            .rotation3DEffect(.degrees(still ? 0 : (float ? 2.4 : -2.4)), axis: (x: 0.4, y: 1, z: 0), perspective: 0.6)
            .offset(y: float ? -4 : 3)
            .padding(.vertical, 28).padding(.horizontal, 20)
            .id(at)
            .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
        }
        .clipShape(.rect(cornerRadius: 34))
    }

    // MARK: The words

    @ViewBuilder
    private var reply: some View {
        if let spot {
            if let options = spot.options {
                if said.map({ options[$0].ok }) == true {
                    Verdict(right: true, title: twice ? "נכון, וכבר סימנת אותו" : "הערה שאפשר לעבוד איתה", text: options[said ?? 0].why + (twice ? " אותו קושי נספר פעם אחת." : ""))
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("איך תנסח את זה?", systemImage: "pencil.line").font(.headline)
                        ForEach(order, id: \.self) { index in
                            Button { say(index) } label: {
                                Text(options[index].t).font(.callout.weight(.medium)).lineSpacing(3).multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .foregroundStyle(Gallery.ink)
                                    .padding(15).frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Gallery.raised, in: .rect(cornerRadius: 20))
                                    .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(said == index ? Gallery.red : Gallery.quiet.opacity(0.18), lineWidth: said == index ? 2 : 1) }
                            }
                            .buttonStyle(Press())
                        }
                        if let said, !options[said].ok { Verdict(right: false, title: "נסח שוב", text: options[said].why).transition(.opacity) }
                    }
                    .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            } else {
                Verdict(right: true, title: spot.good == true ? "זה דווקא עוזר" : "לא כאן", text: spot.why ?? "").transition(.opacity)
            }
        } else if !done {
            Label("הקש על פרט במסך.", systemImage: "hand.tap.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.quiet)
        }
    }

    private var ending: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("הדף שלך").font(Gallery.serif(22))
            ForEach(Array(pins.enumerated()), id: \.element) { index, group in
                HStack(spacing: 12) {
                    Pin(number: index + 1, size: 28)
                    Text(note(group)).font(.callout.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Juice.ink)
        .background(Color(hex: 0xFFF3D6), in: .rect(cornerRadius: 24))
        .rotationEffect(.degrees(still ? 0 : -0.8))
        .shadow(color: .black.opacity(0.14), radius: 10, y: 6)
    }

    private func note(_ group: String) -> String { screens.flatMap(\.spots).first { $0.group == group }?.note ?? "" }

    private func choose(_ index: Int) {
        Juice.tap()
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) {
            pick = index; said = nil; twice = false
            // A fixed shuffle: the good wording must not always stand first.
            let count = screens[at].spots[index].options?.count ?? 0
            let turn = count > 0 ? (at * 2 + index + pins.count) % count : 0
            order = (0..<count).map { ($0 + turn + 1) % count }
        }
        if screens[at].spots[index].good == true { Sound.play(.tock) }
    }

    private func say(_ index: Int) {
        guard let spot, let options = spot.options else { return }
        if options[index].ok {
            let group = spot.group ?? spot.t
            Juice.success()
            twice = pins.contains(group)
            withAnimation(still ? .easeOut(duration: 0.15) : .spring(response: 0.4, dampingFraction: 0.55)) {
                said = index
                if !twice { pins.append(group) }
            }
            Sound.play(done ? .cheer : .snap)
        } else {
            Juice.failure(); Sound.play(.tock)
            withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { said = index }
            if !still { withAnimation(.linear(duration: 0.4)) { shake += 1 } }
        }
    }
}

/// A coral pin with a number on its head.
private struct Pin: View {
    var number: Int
    var size: CGFloat

    var body: some View {
        Text("\(number)").font(.system(size: size * 0.46, weight: .black, design: .rounded)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RadialGradient(colors: [Gallery.coral.mix(with: .white, by: 0.35), Gallery.red], center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.8), in: .circle)
            .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
    }
}

/// The grid of a cutting mat.
struct MatGrid: Shape {
    var gap: CGFloat = 22

    func path(in rect: CGRect) -> Path {
        Path { path in
            for x in stride(from: gap, to: rect.width, by: gap) { path.move(to: .init(x: x, y: 0)); path.addLine(to: .init(x: x, y: rect.height)) }
            for y in stride(from: gap, to: rect.height, by: gap) { path.move(to: .init(x: 0, y: y)); path.addLine(to: .init(x: rect.width, y: y)) }
        }
    }
}

/// One piece of a mock screen. The faults are drawn, not only described.
private struct MockPiece: View {
    var kind: String
    var text: String

    var body: some View {
        switch kind {
        case "title": Text(text).font(.title3.weight(.heavy)).multilineTextAlignment(.leading)
        case "huge": Text(text).font(Gallery.display(44)).foregroundStyle(Gallery.teal).lineLimit(1).minimumScaleFactor(0.6)
        case "smallleft": Text(text).font(.subheadline).frame(maxWidth: .infinity, alignment: .trailing)
        case "faint": Text(text).font(.footnote).foregroundStyle(.black.opacity(0.22))
        case "small": Text(text).font(.caption).foregroundStyle(.black.opacity(0.6))
        case "button": Text(text).font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 46).background(Gallery.teal, in: .capsule)
        case "ghost": Text(text).font(.subheadline.weight(.bold)).foregroundStyle(Gallery.teal).frame(maxWidth: .infinity, minHeight: 42).overlay { Capsule().strokeBorder(Gallery.teal, lineWidth: 2) }
        case "field": Text(text).font(.subheadline).foregroundStyle(.black.opacity(0.62)).padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 42, alignment: .leading).background(.white, in: .rect(cornerRadius: 10)).overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(.black.opacity(0.22)) }
        case "empty":
            VStack(spacing: 8) {
                ForEach(0..<2, id: \.self) { _ in RoundedRectangle(cornerRadius: 10).strokeBorder(.black.opacity(0.18)).frame(height: 36) }
                Text(text).font(.caption2.weight(.semibold)).foregroundStyle(.black.opacity(0.5))
            }
        case "cardA": listing(text, "bag.fill", Gallery.coral).padding(.bottom, 34)
        case "stray": Label(text, systemImage: "clock.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.teal).padding(.leading, 56).padding(.top, 10).padding(.bottom, -4)
        case "cardB": listing(text, "fork.knife", Gallery.ochre).padding(.top, -4)
        case "arrow": Image(systemName: "arrow.turn.up.left").font(.title3.weight(.bold)).foregroundStyle(Gallery.teal).frame(width: 46, height: 40).background(Gallery.teal.opacity(0.12), in: .rect(cornerRadius: 12)).frame(maxWidth: .infinity, alignment: .trailing).accessibilityLabel("סמל חץ")
        case "banner": Text(text).font(.title3.weight(.heavy)).frame(maxWidth: .infinity, minHeight: 90).background(Gallery.ochre.opacity(0.5), in: .rect(cornerRadius: 16))
        default: Text(text).font(.callout).multilineTextAlignment(.leading)
        }
    }

    private func listing(_ text: String, _ symbol: String, _ tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.title3).foregroundStyle(.white).frame(width: 44, height: 44).background(tint, in: .rect(cornerRadius: 12)).accessibilityHidden(true)
            Text(text).font(.headline)
        }
    }
}
