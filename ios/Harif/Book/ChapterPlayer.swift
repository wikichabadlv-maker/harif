import SwiftUI

/// One chapter in four parts that never change: something happens to him,
/// then the story of the chapter, then the chapter itself, read whole with a
/// teacher beside it, and then he ties it to the map himself.
struct ChapterPlayer: View {
    var chapter: Book.Chapter
    var close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @ObservedObject private var shelf = BookShelf.shared
    @State private var part: Int

    /// He comes back into the reading if that is where he left.
    init(chapter: Book.Chapter, close: @escaping () -> Void) {
        self.chapter = chapter
        self.close = close
        let stage = Stagehand.stage
        if Stagehand.screen == "book" && stage >= 10 {
            _part = State(initialValue: [1: 1, 2: 3, 3: 4, 7: 1, 8: 2][stage % 10] ?? 0)
        } else {
            let desk = BookDesk.shared, number = chapter.number
            _part = State(initialValue: BookProgress.shared.tied(number) ? 0 : desk.finished(number) ? 3 : desk.begun(number) ? 2 : 0)
        }
    }

    /// The film opens the story, and the chain of the chapter follows it.
    @State private var film = !(Stagehand.screen == "book" && Stagehand.stage % 10 == 1)

    /// After the sixth chapter comes a question that seems to belong nowhere.
    private var asides: Bool { chapter.number == 6 }

    var body: some View {
        if part == 2, shelf.has(chapter.number) {
            BookReader(number: chapter.number, close: close, finish: advance)
        } else { frame }
    }

    private var frame: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass).accessibilityLabel("יציאה מהפרק")
                ForEach(Array(["חוויה", "סיפור", "קריאה", "קשר"].enumerated()), id: \.offset) { index, name in
                    VStack(spacing: 4) {
                        Capsule().fill(index < part ? Loom.mint : (index == part ? Loom.gold : Loom.quiet.opacity(0.3))).frame(height: 6)
                        Text(name).font(.caption2.weight(.bold)).foregroundStyle(index == part ? Loom.cream : Loom.quiet)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            Group {
                switch part {
                case 0: play
                case 1:
                    if film, let reel = Film.of(chapter.number) {
                        LoomFilm(number: chapter.number, title: "פרק \(chapter.number) · \(chapter.title)", film: reel, button: "ומה השרשרת?") {
                            withAnimation(Gallery.land) { film = false }
                        }
                    } else {
                        StoryPart(chapter: chapter, next: advance)
                    }
                case 2: ScrollView { BookGate(skip: advance) }
                case 3: LinkPart(chapter: chapter, next: advance)
                case 4 where asides: LikingPlay(done: advance)
                default: KnotEnd(chapter: chapter, close: close)
                }
            }
            .id(part)
            .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
        }
        .background(Loom.night.ignoresSafeArea())
        .foregroundStyle(Loom.cream)
    }

    @ViewBuilder
    private var play: some View {
        switch chapter.number {
        case 1: LinesPlay(done: advance)
        case 2: PlusPlay(done: advance)
        case 3: CheckPlay(done: advance)
        case 4: WordPlay(done: advance)
        case 5: TruthPlay(done: advance)
        case 6: ShapesPlay(done: advance)
        case 7: DrawerPlay(done: advance)
        case 8: AveragePlay(done: advance)
        case 9: StolenPlay(done: advance)
        default: FlightPlay(done: advance)
        }
    }

    private func advance() {
        Juice.tap()
        withAnimation(Gallery.land) { part += 1 }
    }
}

// MARK: The story

private struct StoryPart: View {
    var chapter: Book.Chapter
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var voice = ReelVoice()
    @State private var shown = 0
    @State private var speaking = false
    @State private var drawer = false

    private var last: Bool { shown >= chapter.story.count }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ArtBanner(name: Film.face(chapter.number), height: 190, corner: 26).padding(.bottom, 16)
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("פרק \(chapter.number) · \(chapter.title)").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold)
                                Text(chapter.ask).font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            Button { speaking ? hush() : speak() } label: {
                                Image(systemName: speaking ? "pause.fill" : "speaker.wave.2.fill").frame(width: 28, height: 28)
                            }
                            .buttonStyle(.glass).accessibilityLabel(speaking ? "עצירת ההקראה" : "להקריא ברצף")
                        }
                        .padding(.bottom, 20)
                        ForEach(Array(chapter.story.enumerated()), id: \.offset) { index, beat in
                            if index <= shown {
                                link(beat, index: index).transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        if last { proof.transition(still ? .opacity : .scale(scale: 0.94).combined(with: .opacity)) }
                        Color.clear.frame(height: 20).id("foot")
                    }
                    .padding(.horizontal, 20).padding(.top, 10)
                }
                .onChange(of: shown) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
            }
            CourseButton(title: last ? "לקרוא את הפרק עצמו" : (shown == chapter.story.count - 1 ? "מה ההוכחה?" : "ואז?")) {
                hush()
                if last { next() } else { grow() }
            }
        }
        .onAppear { if Stagehand.demo { shown = chapter.story.count } }
        .onDisappear { voice.hush() }
    }

    private func link(_ beat: Book.Beat, index: Int) -> some View {
        let fresh = index == shown
        let turn = ["אבל", "ובכל זאת"].contains { (beat.j ?? "").hasSuffix($0) }
        let end = ["לכן", "וזה הקשר"].contains { (beat.j ?? "").hasSuffix($0) }
        let tint = turn ? Loom.coral : (end ? Loom.mint : Loom.gold)
        return HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: beat.i).font(.system(size: 19, weight: .bold)).foregroundStyle(Loom.night)
                    .frame(width: 44, height: 44).background(tint, in: .circle)
                if index < shown || last { Capsule().fill(tint.opacity(0.45)).frame(width: 4).frame(maxHeight: .infinity) }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                if let join = beat.j { Text(join).font(.subheadline.weight(.heavy)).foregroundStyle(tint) }
                Text(beat.t).font(fresh ? .title3.weight(.semibold) : .body).lineSpacing(4)
                    .opacity(fresh || last ? 1 : 0.75).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, beat.j == nil ? 8 : 1).padding(.bottom, 20)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var proof: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                ArtBanner(name: Film.proof(chapter.number), height: 180, corner: 18).padding(.bottom, 4)
                Text("ההוכחה לזכור").font(.caption.weight(.heavy)).foregroundStyle(Loom.gold)
                Text(chapter.proof.name).font(Gallery.serif(25))
                Text(chapter.proof.text).font(.body).lineSpacing(4)
                Divider().overlay(Loom.quiet)
                fact("checkmark.circle.fill", Loom.mint, "זה מוכיח", chapter.proof.shows)
                fact("nosign", Loom.coral, "זה לא מוכיח", chapter.proof.limit)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(Loom.table, in: .rect(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Loom.gold.opacity(0.6), lineWidth: 2) }

            Button { withAnimation(Gallery.land) { drawer.toggle() } } label: {
                HStack {
                    Label("מגירה: עוד מחקרים ומצבם היום", systemImage: "archivebox.fill").font(.subheadline.weight(.bold))
                    Spacer()
                    Image(systemName: "chevron.down").rotationEffect(.degrees(drawer ? 180 : 0))
                }
                .padding(16).background(Loom.table, in: .rect(cornerRadius: 20))
            }
            .buttonStyle(Press())
            if drawer { ForEach(chapter.studies, id: \.name) { StudyRow(study: $0) } }
        }
    }

    private func fact(_ symbol: String, _ color: Color, _ title: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.heavy)).foregroundStyle(color)
                Text(text).font(.callout)
            }
        }
    }

    private func grow() {
        Juice.tap(.soft)
        withAnimation(Gallery.land) { shown += 1 }
    }

    private func hush() { speaking = false; voice.hush() }
    private func speak() { speaking = true; read() }
    private func read() {
        guard speaking, chapter.story.indices.contains(shown) else { speaking = false; return }
        let beat = chapter.story[shown]
        voice.say([beat.j, beat.t].compactMap { $0 }.joined(separator: ", ")) {
            guard speaking else { return }
            grow()
            read()
        }
    }
}

struct StudyRow: View {
    var study: Book.Study

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(study.name).font(.headline)
                Spacer()
                StatusTag(status: study.status)
            }
            Text(study.text).font(.callout).foregroundStyle(Loom.cream.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Loom.table, in: .rect(cornerRadius: 20))
    }
}

struct StatusTag: View {
    var status: Book.Status

    static func say(_ status: Book.Status) -> (String, String, Color) {
        switch status {
        case .carry: ("נושא את הפרק", "link", Loom.gold)
        case .holds: ("תומך", "plus", Loom.mint)
        case .limits: ("בסייג", "exclamationmark", Loom.sky)
        case .open: ("במחלוקת", "questionmark", Loom.lilac)
        case .fell: ("נפל", "scissors", Loom.coral)
        }
    }

    var body: some View {
        let (text, symbol, color) = Self.say(status)
        Label(text, systemImage: symbol).font(.caption.weight(.heavy)).foregroundStyle(Loom.night)
            .padding(.horizontal, 10).padding(.vertical, 5).background(color, in: .capsule)
    }
}

// MARK: The link

/// He says what the chapter adds, and then a stranger repeats it with one
/// mistake. The check is against points that were written in advance.
private struct LinkPart: View {
    var chapter: Book.Chapter
    var next: () -> Void

    @State private var phase = Stagehand.demo ? 3 : 0
    @State private var mine = ""
    @State private var fix = ""
    @State private var ticks: Set<Int> = Stagehand.demo ? [0, 2] : []

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("במשפט אחד: מה הפרק הוסיף?").font(Gallery.serif(27))
                        EchoBar(number: chapter.number, ask: "להסביר בקול לאדם זר")
                        ThoughtField(text: $mine)
                        if phase >= 1 {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("על המפה ייכתב").font(.caption.weight(.heavy)).foregroundStyle(Loom.gold)
                                Text(chapter.gain).font(Gallery.serif(22)).fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Loom.table, in: .rect(cornerRadius: 22)).transition(.opacity)
                        }
                        if phase >= 2 {
                            Text("אדם זר הקשיב לך, והוא חוזר על זה:").font(.subheadline.weight(.bold)).foregroundStyle(Loom.quiet).padding(.top, 8)
                            Text(chapter.stranger.says).font(.title3.weight(.semibold)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                                .padding(18).background(Loom.lilac.opacity(0.22), in: .rect(cornerRadius: 24))
                            Text("איפה הוא טועה? תקן אותו.").font(.headline)
                            ThoughtField(text: $fix)
                        }
                        if phase >= 3 {
                            Text(chapter.stranger.fix).font(.body).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Loom.mint.opacity(0.18), in: .rect(cornerRadius: 22))
                            Text("הקשב להסבר שלך, או היזכר בו, וסמן מה היה בו").font(.headline)
                            ForEach(chapter.points.indices, id: \.self) { index in
                                TickRow(text: chapter.points[index], on: ticks.contains(index)) {
                                    if ticks.contains(index) { ticks.remove(index) } else { ticks.insert(index) }
                                }
                            }
                        }
                        Color.clear.frame(height: 10).id("foot")
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: phase) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
            }
            CourseButton(title: ["להשוות", "ומה אם מישהו לא הבין?", "לראות את התיקון", "לקשור"][min(phase, 3)]) {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                if phase == 3 { next() } else { Juice.tap(); withAnimation(Gallery.land) { phase += 1 } }
            }
        }
    }
}

/// A place to think in words: typed, dictated, or simply said aloud.
struct ThoughtField: View {
    @Binding var text: String
    var body: some View {
        TextField("או בכתב, במילים שלך", text: $text, axis: .vertical)
            .lineLimit(2...7).padding(16)
            .background(Loom.table, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Loom.quiet.opacity(0.35)) }
    }
}

struct TickRow: View {
    var text: String
    var on: Bool
    var tap: () -> Void

    var body: some View {
        Button {
            Juice.tap()
            if !on { Sound.play(.coin) }
            withAnimation(Gallery.snap) { tap() }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(on ? Loom.mint : Loom.quiet)
                Text(text).font(.body.weight(on ? .semibold : .regular)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(15).background(Loom.table, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(Press())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: The knot

/// He takes the two loose ends and pulls. When the thread is tight the knot
/// flies to its place, and only then does the chapter say its word.
private struct KnotEnd: View {
    var chapter: Book.Chapter
    var close: () -> Void

    @ObservedObject private var progress = BookProgress.shared
    @Environment(\.accessibilityReduceMotion) private var still
    /// How far each hand has pulled, and how tight that makes the thread.
    @State private var left: CGFloat = 0
    @State private var right: CGFloat = 0
    @State private var pull: CGFloat = Stagehand.demo ? 1 : 0
    @State private var tight = Stagehand.demo
    @State private var there = Stagehand.demo
    @State private var told = Stagehand.demo
    @State private var helped = false
    @State private var creaks = 0
    @State private var grain = Grain()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    GeometryReader { box in
                        LoomMap(tied: Set(progress.knots.keys).subtracting(there ? [] : [chapter.number]))
                            .frame(width: box.size.width)
                            .offset(y: 150 - LoomMap.place(chapter.number, width: 1).y)
                            .opacity(tight ? 1 : 0.35)
                    }
                    .frame(height: 300).clipped()
                    .overlay { GeometryReader { box in thread(box.size.width) }.environment(\.layoutDirection, .leftToRight) }
                    .mask { LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.14), .init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
                    if told { words.transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity)) } else { ask }
                }
            }
            .scrollDisabled(!told)
            if told { CourseButton(title: "חזרה למפה", action: close) }
        }
        // Everything was read by now, so leaving in the middle does not undo it.
        .onAppear { progress.tie(chapter.number) }
        .onDisappear { grain.stop() }
    }

    private var ask: some View {
        VStack(spacing: 14) {
            Text("קשור את הפרק").font(Gallery.serif(28))
            Text("אחוז בשני הקצוות ומשוך אותם החוצה, עד הסוף. גם אצבע אחת תספיק.").font(.body).foregroundStyle(Loom.quiet).multilineTextAlignment(.center)
            Button("לקשור בשבילי") { help() }.font(.headline).foregroundStyle(Loom.gold).padding(.vertical, 10).disabled(helped || tight)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 24).opacity(tight ? 0 : 1)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(chapter.word).font(Gallery.display(62)).foregroundStyle(Loom.gold)
            Text(chapter.gain).font(Gallery.serif(22)).fixedSize(horizontal: false, vertical: true)
            if let habit = chapter.habit { card("הרגל לחיים", habit, Loom.mint) }
            card("מה עדיין פתוח", chapter.next, Loom.lilac)
        }
        .padding(.horizontal, 20)
    }

    // MARK: Two ends

    private let near: CGFloat = 84

    /// From where an end hangs loose to where it is pulled all the way.
    private func reach(_ width: CGFloat) -> CGFloat { max(40, width / 2 - 36 - near) }

    private func thread(_ width: CGFloat) -> some View {
        let half: CGFloat = near + reach(width) * pull
        let home: CGFloat = LoomMap.place(chapter.number, width: width).x - width / 2
        let sag: CGFloat = 8 * (1 - pull)
        return ZStack {
            KnotShape(slack: 1 - pull)
                .stroke(Loom.gold, style: StrokeStyle(lineWidth: 7 - 1.5 * pull, lineCap: .round, lineJoin: .round))
                .frame(width: half * 2, height: 130)
                .shadow(color: Loom.gold.opacity(0.3 + 0.5 * Double(pull)), radius: 14)
                .accessibilityHidden(true)
            if !tight {
                end(-1, width).offset(x: -half, y: sag)
                end(1, width).offset(x: half, y: sag)
            }
        }
        .frame(width: width, height: 300)
        .scaleEffect(there ? 0.2 : 1)
        .offset(x: there ? home : 0)
        .opacity(there ? 0 : 1)
        .allowsHitTesting(!tight && !helped)
    }

    /// A tuft at the end of the thread, big enough for a thumb.
    private func end(_ side: CGFloat, _ width: CGFloat) -> some View {
        Circle().fill(Loom.gold)
            .overlay { Circle().inset(by: 5).stroke(Loom.night.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])) }
            .overlay { Image(systemName: side < 0 ? "chevron.left" : "chevron.right").font(.system(size: 15, weight: .black)).foregroundStyle(Loom.night) }
            .frame(width: 42, height: 42)
            .padding(18).contentShape(.circle)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { drag in
                    let out: CGFloat = max(0, drag.translation.width * side) / reach(width)
                    if side < 0 { left = out } else { right = out }
                    tug(min(1, max(left, right)))
                }
                .onEnded { _ in
                    if side < 0 { left = 0 } else { right = 0 }
                    loosen()
                })
            .accessibilityHidden(true)
    }

    private func tug(_ now: CGFloat) {
        guard !tight else { return }
        pull = now
        let strain = Double(now)
        if now > 0.03 { grain.feel(0.1 + 0.9 * strain * strain) }
        // One creak for every tenth of the way, louder as it tightens.
        let mark = Int(now * 10)
        if mark > creaks { Sound.play(.creak, volume: Float(0.2 + 0.8 * strain)) }
        creaks = mark
        if now >= 1 { snap() }
    }

    /// Let go too early and the thread gives back.
    private func loosen() {
        guard !tight else { return }
        let held = min(1, max(left, right))
        if held == 0 { grain.stop() }
        creaks = Int(held * 10)
        withAnimation(still ? nil : .spring(response: 0.45, dampingFraction: 0.6)) { pull = held }
    }

    private func help() {
        guard !helped, !tight else { return }
        helped = true
        Task { @MainActor in
            if !still {
                for step in 1..<40 {
                    tug(CGFloat(step) / 40)
                    try? await Task.sleep(for: .milliseconds(24))
                }
            }
            tug(1)
        }
    }

    private func snap() {
        guard !tight else { return }
        grain.stop()
        withAnimation(still ? nil : .spring(response: 0.25, dampingFraction: 0.45)) { tight = true }
        Sound.play(.snap)
        Juice.success()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(still ? 150 : 520))
            withAnimation(still ? .easeOut(duration: 0.15) : .spring(response: 0.6, dampingFraction: 0.85)) { there = true }
            if !still { try? await Task.sleep(for: .milliseconds(420)) }
            Sound.play(.build)
            Juice.tap(.medium)
            withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { told = true }
        }
    }

    private func card(_ title: String, _ text: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption.weight(.heavy)).foregroundStyle(color)
            Text(text).font(.title3.weight(.semibold)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Loom.table, in: .rect(cornerRadius: 22))
    }
}

/// An overhand knot that closes as its ends are pulled.
private struct KnotShape: Shape {
    var slack: CGFloat
    var animatableData: CGFloat {
        get { slack }
        set { slack = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path { path in
            let r = 14 + 44 * slack
            for step in 0...120 {
                let t = Double(step) / 120 * 2 * .pi
                // A trefoil curve cut open: its two ends run out to the sides.
                let x = sin(t) + 2 * sin(2 * t), y = cos(t) - 2 * cos(2 * t)
                let point = CGPoint(x: rect.midX + CGFloat(x) * r / 2, y: rect.midY - CGFloat(y) * r / 2)
                if step == 0 {
                    path.move(to: CGPoint(x: rect.minX, y: rect.midY + 8 * slack))
                    path.addQuadCurve(to: point, control: CGPoint(x: rect.midX - r, y: rect.midY + r))
                } else { path.addLine(to: point) }
            }
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY + 8 * slack), control: CGPoint(x: rect.midX + r, y: rect.midY + r))
        }
    }
}
