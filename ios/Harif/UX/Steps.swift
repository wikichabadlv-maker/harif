import SwiftUI

// MARK: The reasoning

/// The logic of a station, built one link at a time. What was already said
/// stays above as a chain, so the whole argument can be seen at the end.
struct IdeaStep: View {
    var step: Chapter.Step
    var art: String?
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var voice = ReelVoice()
    @State private var shown = 0
    @State private var speaking = false
    @State private var drift = false

    private var beats: [Chapter.Beat] { step.beats ?? [] }
    private var last: Bool { shown >= beats.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let art, let picture = ArtBanner.picture(art) {
                            Color.clear.frame(height: 190)
                                .overlay {
                                    Image(uiImage: picture).resizable().scaledToFill()
                                        .scaleEffect(drift ? 1.12 : 1).offset(x: drift ? -8 : 8)
                                }
                                .clipShape(.rect(cornerRadius: 28))
                                .padding(.bottom, 18)
                                .accessibilityHidden(true)
                        }
                        HStack {
                            Text(step.title ?? "").font(Gallery.serif(30))
                            Spacer()
                            Button { toggleVoice() } label: {
                                Image(systemName: speaking ? "pause.fill" : "speaker.wave.2.fill").frame(width: 28, height: 28)
                            }
                            .buttonStyle(.glass)
                            .accessibilityLabel(speaking ? "עצירת ההקראה" : "להקריא ברצף")
                        }
                        .padding(.bottom, 14)
                        ForEach(Array(beats.enumerated()), id: \.offset) { index, beat in
                            if index <= shown {
                                link(beat, index: index)
                                    .id(index)
                                    .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        Color.clear.frame(height: 24).id("foot")
                    }
                    .padding(.horizontal, 20).padding(.top, 8)
                }
                .onChange(of: shown) {
                    withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) }
                }
            }
            CourseButton(title: last ? "הבנתי" : "ואז?") {
                stopVoice()
                if last { next() } else { grow() }
            }
        }
        .onAppear {
            if Stagehand.demo { shown = beats.count - 1 }
            guard !still else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drift = true }
        }
        .onDisappear { voice.hush() }
    }

    private func link(_ beat: Chapter.Beat, index: Int) -> some View {
        let fresh = index == shown
        let tint = Self.tint(beat.j)
        return HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: beat.i)
                    .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(tint, in: .circle)
                    .symbolEffect(.bounce, options: .nonRepeating, value: fresh)
                if index < shown {
                    Rectangle().fill(tint.opacity(0.4)).frame(width: 4).frame(maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                if let join = beat.j { Text(join).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet) }
                Text(beat.t)
                    .font(fresh ? .title3.weight(.semibold) : .body)
                    .foregroundStyle(fresh ? Gallery.ink : Gallery.ink.opacity(0.75))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, beat.j == nil ? 9 : 2)
            .padding(.bottom, 20)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// A turn is red, a conclusion is green, and a plain step is the course's own colour.
    private static func tint(_ join: String?) -> Color {
        let word = (join ?? "").filter { ("א"..."ת").contains($0) }
        if ["אבל", "ובכלזאת"].contains(word) { return Gallery.red }
        if ["לכן", "ולכן", "ומכאן", "ובכולן", "ובעיקר", "ומכיווןש"].contains(word) { return Gallery.green }
        return Gallery.color(of: .ux)
    }

    private func grow() {
        Juice.tap(.soft)
        withAnimation(Gallery.land) { shown += 1 }
    }

    private func toggleVoice() {
        if speaking { stopVoice() } else { speaking = true; read() }
    }

    private func stopVoice() {
        speaking = false
        voice.hush()
    }

    private func read() {
        guard speaking, beats.indices.contains(shown) else { return }
        let beat = beats[shown]
        voice.say([beat.j, beat.t].compactMap { $0 }.joined(separator: ", ")) {
            guard speaking else { return }
            if last { speaking = false } else { grow(); read() }
        }
    }
}

// MARK: A case

/// One situation and a few ways to answer it. Every choice is answered with
/// a reason, since the reason is what is being learned.
struct CaseStep: View {
    var step: Chapter.Step
    var next: (Bool) -> Void

    @State private var order: [Int] = []
    @State private var picked: Int?

    private var options: [Chapter.Option] { step.options ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let art = step.art { ArtBanner(name: art, height: 180, corner: 28) }
                    Text(step.title ?? "").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.color(of: .ux))
                    Text(step.text ?? "").font(Gallery.serif(24)).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 6)
                    ForEach(order, id: \.self) { index in row(index) }
                    if let picked, !options[picked].ok, let right = options.first(where: \.ok) {
                        Verdict(right: true, title: right.t, text: right.why).transition(.opacity)
                    }
                }
                .padding(20)
            }
            CourseButton(enabled: picked != nil) { next(picked.map { options[$0].ok } ?? false) }
        }
        .onAppear {
            if order.isEmpty { order = Array(options.indices).shuffled() }
            if Stagehand.demo { picked = options.firstIndex { !$0.ok } }
        }
    }

    @ViewBuilder
    private func row(_ index: Int) -> some View {
        let option = options[index]
        if picked == index {
            Verdict(right: option.ok, title: option.t, text: option.why)
                .transition(.scale(scale: 0.97).combined(with: .opacity))
        } else if picked == nil || !(option.ok) {
            Button {
                guard picked == nil else { return }
                option.ok ? Juice.success() : Juice.tap(.rigid)
                Sound.play(option.ok ? .coin : .slide)
                withAnimation(Gallery.land) { picked = index }
            } label: {
                Text(option.t).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                    .padding(16)
                    .background(Gallery.raised, in: .rect(cornerRadius: 20))
            }
            .buttonStyle(Press())
            .opacity(picked == nil ? 1 : 0.45)
        }
    }
}

/// A surface that gives a little under the finger.
struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Gallery.snap, value: configuration.isPressed)
    }
}

// MARK: Sorting

/// A stack of cards and a few places for them. A card is thrown with the
/// finger, or sent by tapping the place.
struct SortStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var deck: [Chapter.Item] = []
    @State private var index = 0
    @State private var drag: CGSize = .zero
    @State private var frames: [Int: CGRect] = [:]
    @State private var home: CGRect = .zero
    @State private var counts: [Int: Int] = [:]
    @State private var solved: Bool?
    @State private var tried: Set<Int> = []
    @State private var shakes: CGFloat = 0
    @State private var flying: Int?

    private var buckets: [String] { step.buckets ?? [] }
    private static let space = "sort"

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(step.title ?? "").font(Gallery.serif(25)).fixedSize(horizontal: false, vertical: true)
                Text("גרור את הכרטיס למקום שלו, או הקש על המקום").font(.footnote).foregroundStyle(Gallery.quiet)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20).padding(.top, 10)
            .environment(\.layoutDirection, .rightToLeft)

            ZStack {
                if deck.indices.contains(index + 1) {
                    card(deck[index + 1].t).scaleEffect(0.94).offset(y: 14).opacity(0.5).accessibilityHidden(true)
                }
                if deck.indices.contains(index) { live(deck[index]) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { home = $0 }
            .padding(.horizontal, 24)
            .zIndex(1)

            if let solved, deck.indices.contains(index) {
                Verdict(right: solved, title: solved ? buckets[deck[index].b ?? 0] : "המקום הוא: \(buckets[deck[index].b ?? 0])",
                        text: deck[index].why ?? "")
                    .padding(.horizontal, 20)
                    .environment(\.layoutDirection, .rightToLeft)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            places.padding(.horizontal, 16).padding(.top, 12)
                .environment(\.layoutDirection, .rightToLeft)
            HStack {
                Text("\(min(index + 1, deck.count)) מתוך \(deck.count)").font(.footnote.weight(.bold)).foregroundStyle(Gallery.quiet)
                    .contentTransition(.numericText())
            }
            .padding(.top, 8)
            CourseButton(title: index + 1 < deck.count ? "הכרטיס הבא" : "סיימתי למיין", enabled: solved != nil, action: turn)
        }
        .coordinateSpace(.named(Self.space))
        // The finger moves left and right, not forward and back: the board is
        // laid out from the left, and only its texts read from the right.
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            if deck.isEmpty { deck = Stagehand.screen == "ux" ? step.items ?? [] : (step.items ?? []).shuffled() }
            if Stagehand.demo, let place = deck.first?.b { send(to: place) }
        }
    }

    private func card(_ text: String) -> some View {
        Text(text).font(Gallery.serif(22)).lineSpacing(3)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 130, maxHeight: 190)
            .background {
                RoundedRectangle(cornerRadius: 28).fill(Gallery.raised).shadow(color: .black.opacity(0.14), radius: 14, y: 8)
            }
            .environment(\.layoutDirection, .rightToLeft)
    }

    private func live(_ item: Chapter.Item) -> some View {
        let away = flying.flatMap { frames[$0] }
        let shift = away.map { CGSize(width: $0.midX - home.midX, height: $0.midY - home.midY) } ?? drag
        return card(item.t)
            .modifier(Shake(turns: shakes))
            .rotationEffect(.degrees(still ? 0 : Double(drag.width) / 18))
            .scaleEffect(flying == nil ? 1 : 0.15)
            .opacity(flying == nil ? 1 : 0)
            .offset(shift)
            .gesture(
                DragGesture(coordinateSpace: .named(Self.space))
                    .onChanged { if solved == nil { drag = $0.translation } }
                    .onEnded { end in
                        guard solved == nil else { return }
                        let spot = end.location
                        if let place = frames.first(where: { $0.value.insetBy(dx: -8, dy: -30).contains(spot) })?.key {
                            send(to: place)
                        } else {
                            withAnimation(Gallery.land) { drag = .zero }
                        }
                    }
            )
            .id(index)
            .transition(.scale(scale: 0.94).combined(with: .opacity))
            .accessibilityHint("בחר מקום מהרשימה למטה")
    }

    private var hovered: Int? {
        guard drag != .zero, solved == nil else { return nil }
        let centre = CGPoint(x: home.midX + drag.width, y: home.midY + drag.height)
        return frames.first { $0.value.insetBy(dx: -8, dy: -40).contains(centre) }?.key
    }

    private var places: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: buckets.count == 4 ? 2 : min(buckets.count, 3))
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(buckets.indices, id: \.self) { place in
                let tint = Self.tints[place % Self.tints.count]
                let out = tried.contains(place)
                Button { send(to: place) } label: {
                    VStack(spacing: 4) {
                        Text(buckets[place]).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
                            .lineLimit(2).minimumScaleFactor(0.75)
                        Text("\(counts[place] ?? 0)").font(.caption.weight(.heavy)).opacity(0.85)
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: 66)
                    .background(tint, in: .rect(cornerRadius: 20))
                    .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(hovered == place ? 0.9 : 0), lineWidth: 4) }
                    .scaleEffect(hovered == place ? 1.06 : 1)
                    .opacity(out ? 0.35 : 1)
                }
                .buttonStyle(Press())
                .disabled(solved != nil || out)
                .animation(Gallery.snap, value: hovered)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { frames[place] = $0 }
                .accessibilityLabel(buckets[place])
            }
        }
    }

    /// Deep enough for white text on each, and never the red and green that say wrong and right.
    private static let tints: [Color] = [Color(hex: 0x2459B8), Color(hex: 0x7A4BA8), Color(hex: 0x8A6410), Color(hex: 0x17716B), Color(hex: 0xA0366B)]

    private func send(to place: Int) {
        guard solved == nil, deck.indices.contains(index) else { return }
        if place == deck[index].b {
            Sound.play(.coin)
            Juice.success()
            withAnimation(still ? nil : .spring(response: 0.4, dampingFraction: 0.85)) { flying = place }
            withAnimation(Gallery.land) {
                solved = tried.isEmpty
                counts[place, default: 0] += 1
            }
        } else {
            Sound.play(.slide)
            Juice.failure()
            withAnimation(Gallery.land) {
                drag = .zero
                tried.insert(place)
            }
            if !still { withAnimation(.linear(duration: 0.4)) { shakes += 1 } }
            // With nothing left to choose, the place is simply shown.
            if tried.count >= min(2, buckets.count - 1), let right = deck[index].b {
                withAnimation(Gallery.land) {
                    solved = false
                    counts[right, default: 0] += 1
                }
            }
        }
    }

    private func turn() {
        guard index + 1 < deck.count else { return next() }
        Juice.tap()
        withAnimation(Gallery.land) {
            index += 1
            solved = nil
            tried = []
            flying = nil
            drag = .zero
        }
    }
}

// MARK: Order

/// Building a sequence by tapping what comes next. A right piece slides into
/// its place in the line and says why it stands there.
struct OrderStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @Namespace private var tiles
    @State private var pool: [Int] = []
    @State private var placed = 0
    @State private var wrong: Int?
    @State private var shakes: CGFloat = 0

    private var items: [Chapter.Item] { step.items ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(step.title ?? "").font(Gallery.serif(28))
                    if let text = step.text { Text(text).font(.callout).foregroundStyle(Gallery.quiet).padding(.bottom, 6) }
                    ForEach(items.indices, id: \.self) { index in slot(index) }
                    if !pool.isEmpty {
                        Text("מה בא עכשיו?").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.color(of: .ux)).padding(.top, 12)
                        ForEach(pool, id: \.self) { index in tile(index) }
                    }
                }
                .padding(20)
            }
            CourseButton(enabled: pool.isEmpty && placed > 0, action: next)
        }
        .onAppear {
            guard pool.isEmpty, placed == 0 else { return }
            pool = Array(items.indices)
            while pool == Array(items.indices), items.count > 1 { pool.shuffle() }
            if Stagehand.demo {
                placed = 2
                pool.removeAll { $0 < 2 }
            }
        }
    }

    @ViewBuilder
    private func slot(_ index: Int) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index + 1)").font(.headline.weight(.black))
                .foregroundStyle(index < placed ? .white : Gallery.quiet)
                .frame(width: 34, height: 34)
                .background(index < placed ? Gallery.green : Gallery.quiet.opacity(0.18), in: .circle)
            if index < placed {
                VStack(alignment: .leading, spacing: 3) {
                    Text(items[index].t).font(.body.weight(.bold))
                    if let why = items[index].why { Text(why).font(.footnote).foregroundStyle(Gallery.quiet) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
                .matchedGeometryEffect(id: index, in: tiles, isSource: true)
            } else {
                Capsule().fill(Gallery.quiet.opacity(0.18)).frame(height: 5).padding(.top, 15)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func tile(_ index: Int) -> some View {
        Button { tap(index) } label: {
            Text(items[index].t).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                .padding(14)
                .background(Gallery.raised, in: .rect(cornerRadius: 18))
                .matchedGeometryEffect(id: index, in: tiles, isSource: true)
        }
        .buttonStyle(Press())
        .modifier(Shake(turns: wrong == index ? shakes : 0))
    }

    private func tap(_ index: Int) {
        if index == placed {
            Sound.play(placed + 1 == items.count ? .power : .build)
            Juice.tap(.medium)
            withAnimation(Gallery.land) {
                placed += 1
                pool.removeAll { $0 == index }
            }
            if placed == items.count { Juice.success() }
        } else {
            Sound.play(.slide)
            Juice.failure()
            wrong = index
            shakes = 0
            if !still { withAnimation(.linear(duration: 0.4)) { shakes = 1 } }
        }
    }
}

// MARK: The blank page

/// Free recall: first out of his own head, in writing or aloud, and only
/// then the points, which he ticks himself.
struct RecallStep: View {
    var step: Chapter.Step
    var next: ([String: Bool]) -> Void

    @State private var note = ""
    @State private var open = false
    @State private var ticks: Set<Int> = []
    @FocusState private var writing: Bool

    private var items: [Chapter.Item] { step.items ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(step.title ?? "").font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.color(of: .ux))
                    Text(step.text ?? "").font(Gallery.serif(26)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    TextField("כתוב כאן, הכתב, או פשוט אמור בקול", text: $note, axis: .vertical)
                        .lineLimit(open ? 2...6 : 6...12)
                        .focused($writing)
                        .padding(16)
                        .background(Gallery.raised, in: .rect(cornerRadius: 22))
                    if open {
                        Text("סמן מה באמת נזכרת").font(.headline).padding(.top, 4)
                        ForEach(items.indices, id: \.self) { index in point(index) }
                        if let full = step.truth {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("כך הייתה נשמעת תשובה מלאה").font(.headline)
                                Text(full).font(.body).lineSpacing(6).fixedSize(horizontal: false, vertical: true)
                                Text("מה היה חסר בשלך, ומה היה טוב יותר?").font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.quiet)
                            }
                            .padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Gallery.color(of: .ux).opacity(0.12), in: .rect(cornerRadius: 22))
                        }
                    } else {
                        Label("הניסיון להיזכר הוא מה שמחזק את הזיכרון, גם כשלא הכול עולה.", systemImage: "brain.head.profile")
                            .font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            CourseButton(title: open ? "לסיים את התחנה" : "להראות את הנקודות") {
                if open { return finish() }
                writing = false
                Juice.tap()
                withAnimation(Gallery.land) { open = true }
            }
        }
        .onAppear {
            guard Stagehand.demo else { return }
            open = true
            ticks = [0]
        }
    }

    private func point(_ index: Int) -> some View {
        let on = ticks.contains(index)
        return Button {
            Juice.tap()
            if !on { Sound.play(.coin) }
            withAnimation(Gallery.snap) { if on { ticks.remove(index) } else { ticks.insert(index) } }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
                    .foregroundStyle(on ? Gallery.green : Gallery.quiet)
                    .contentTransition(.symbolEffect(.replace))
                Text(items[index].t).font(.body.weight(on ? .semibold : .regular)).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .background(Gallery.raised, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(Press())
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func finish() {
        var result: [String: Bool] = [:]
        for (index, item) in items.enumerated() {
            if let atom = item.atom { result[atom] = ticks.contains(index) }
        }
        next(result)
    }
}
