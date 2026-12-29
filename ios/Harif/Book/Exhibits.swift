import SwiftUI

/// Things to do with a finger in the middle of the page: guess a number by
/// pulling a bar, draw the rest of a curve, cut a link and see what falls.
struct Exhibit: Codable {
    var at: String
    var when: Guide.Stop.When
    var kind: Kind
    var title: String
    var ask: String
    var note: String
    /// The guess in the guide that this one takes the place of.
    var stop: String?
    var unit: String?
    var ylabel: String?
    var rows: [Row]?
    var max: Double?
    var xs: [String]?
    var vs: [Double]?
    var given: Int?
    var v: Double?
    var who: String?
    var bins: [String]?
    var cards: [Card]?
    var steps: [Step]?
    var words: [String]?
    var ms: Int?
    var q: String?
    var options: [String]?
    var right: Int?
    var states: [Mood]?
    var ends: [String]?
    var sim: String?

    enum Kind: String, Codable { case bars, curve, crowd, sort, chain, flash, dial, sim }
    struct Row: Codable { var l: String; var v: Double; var given: Bool? }
    struct Card: Codable { var t: String; var b: Int; var why: String }
    struct Step: Codable { var i: String; var t: String; var cut: String }
    struct Mood: Codable { var i: String; var t: String; var x: String }

    var key: String { stop ?? "live|\(at)|\(when.rawValue)" }

    struct Page: Codable { var art: [String?]; var live: [Exhibit] }
    private static var kept: [Int: Page] = [:]
    @MainActor static func of(_ number: Int) -> Page {
        if let page = kept[number] { return page }
        guard let url = Bundle.main.url(forResource: String(format: "live-%02d", number), withExtension: "json"),
              let data = try? Data(contentsOf: url), let page = Book.read(Page.self, data) else { return Page(art: [], live: []) }
        kept[number] = page
        return page
    }

    /// 12 stays 12, and 0.41 stays 0.41.
    func say(_ value: Double) -> String {
        let top = max ?? 100
        let text = top <= 3 ? String(format: "%.2f", value) : (value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value))
        return "\u{2066}\(text)\u{2069}\(unit ?? "")"
    }
}

/// The button that commits.
struct ExhibitButton: View {
    var title: String
    var enabled = true
    var action: () -> Void
    var body: some View {
        Button(action: action) { Text(title).font(.headline).padding(.horizontal, 10).padding(.vertical, 5) }
            .prominent(enabled ? Loom.gold : Loom.quiet.opacity(0.45), text: enabled ? Loom.night : Loom.cream.opacity(0.75))
            .allowsHitTesting(enabled).accessibilityHint(enabled ? "" : "קודם צריך לנחש")
    }
}

// MARK: Bars

struct BarsLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var guess: [Double] = []
    @State private var touched: Set<Int> = []
    @State private var shown = false

    private var rows: [Exhibit.Row] { live.rows ?? [] }
    private var top: Double { max(live.max ?? 100, 0.0001) }
    private var free: [Int] { rows.indices.filter { rows[$0].given != true } }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(rows.indices, id: \.self) { index in row(index) }
            if !done {
                ExhibitButton(title: "לגלות", enabled: touched.count == free.count) {
                    Sound.play(.build)
                    Juice.success()
                    withAnimation(still ? nil : .spring(response: 0.8, dampingFraction: 0.62)) { shown = true }
                    finish()
                }
            }
        }
        .onAppear {
            if guess.isEmpty { guess = rows.map { _ in top * 0.5 } }
            shown = done
        }
    }

    private func row(_ index: Int) -> some View {
        let fixed = rows[index].given == true
        let mine = guess[safe: index] ?? top * 0.5
        let value = fixed || shown ? rows[index].v : mine
        let color = fixed ? Loom.sky : (shown ? Loom.mint : Loom.gold)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(rows[index].l).font(.subheadline.weight(.bold))
                Spacer(minLength: 8)
                if fixed || shown || touched.contains(index) {
                    Text(live.say(value)).font(Gallery.serif(21)).foregroundStyle(color).contentTransition(.numericText())
                } else { Text("גרור").font(.subheadline.weight(.bold)).foregroundStyle(Loom.quiet) }
            }
            GeometryReader { box in
                let width = box.size.width
                let long = Swift.max(CGFloat(34), width * CGFloat(value / top))
                ZStack(alignment: .trailing) {
                    Capsule().fill(Loom.cream.opacity(0.1))
                    Capsule().fill(color).frame(width: long)
                        .overlay(alignment: .leading) {
                            if !fixed && !shown { Image(systemName: "arrow.left.and.right").font(.caption.weight(.black)).foregroundStyle(Loom.night).padding(.leading, 9) }
                        }
                    if shown && !fixed && touched.contains(index) {
                        Rectangle().fill(Loom.gold).frame(width: 3, height: 44).offset(x: -width * CGFloat(mine / top))
                    }
                }
                .contentShape(.rect)
                .onTapGesture { pull(index, to: $0.x, width) }
                .gesture(Sideways(changed: { pull(index, to: $0.x, width) }))
            }
            .frame(height: 34)
            .environment(\.layoutDirection, .leftToRight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rows[index].l).accessibilityValue(live.say(value))
        .accessibilityAdjustableAction { way in
            guard !fixed, !shown, guess.indices.contains(index) else { return }
            guess[index] = min(top, Swift.max(0, guess[index] + (way == .increment ? 0.05 : -0.05) * top))
            touched.insert(index)
        }
    }

    private func pull(_ index: Int, to x: CGFloat, _ width: CGFloat) {
        guard rows[index].given != true, !shown, guess.indices.contains(index) else { return }
        let across: CGFloat = 1 - x / Swift.max(width, 1)
        let part = Double(min(1, Swift.max(0, across)))
        if Int(part * 20) != Int(guess[index] / top * 20) { Juice.tap(.soft) }
        guess[index] = part * top
        touched.insert(index)
    }
}

// MARK: A curve he draws

struct CurveLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var mine: [Int: Double] = [:]
    @State private var shown: CGFloat = 0

    private var truth: [Double] { live.vs ?? [] }
    private var given: Int { live.given ?? 1 }
    private var top: Double { max(live.max ?? 100, 0.0001) }
    private let height: CGFloat = 220

    private func spot(_ index: Int, _ value: Double, _ width: CGFloat) -> CGPoint {
        let step = (width - 24) / CGFloat(Swift.max(truth.count - 1, 1))
        return CGPoint(x: 12 + CGFloat(index) * step, y: 12 + (height - 24) * CGFloat(1 - value / top))
    }

    private func line(_ points: [CGPoint]) -> Path {
        Path { path in
            for (index, point) in points.enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let label = live.ylabel { Text(label).font(.footnote.weight(.semibold)).foregroundStyle(Loom.quiet) }
            GeometryReader { box in
                let width = box.size.width
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(Loom.cream.opacity(0.07))
                    line(truth.indices.prefix(given).map { spot($0, truth[$0], width) })
                        .stroke(Loom.sky, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    drawn(width).stroke(Loom.gold, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: done ? [2, 9] : []))
                    line(truth.indices.dropFirst(given - 1).map { spot($0, truth[$0], width) }).trim(from: 0, to: shown)
                        .stroke(Loom.mint, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                    if given <= truth.count, given > 0 {
                        Circle().fill(Loom.sky).frame(width: 14, height: 14).position(spot(given - 1, truth[given - 1], width))
                    }
                    if mine.isEmpty && !done {
                        Label("המשך מכאן באצבע", systemImage: "hand.draw.fill").font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold)
                            .padding(10).background(Loom.night.opacity(0.7), in: .capsule).position(x: width * 0.6, y: height * 0.5)
                    }
                }
                .contentShape(.rect)
                .onTapGesture { draw($0, width) }
                .gesture(Sideways(changed: { draw($0, width) }))
            }
            .frame(height: height)
            .environment(\.layoutDirection, .leftToRight)
            HStack {
                ForEach((live.xs ?? []).indices, id: \.self) { index in
                    Text(live.xs?[index] ?? "").font(.caption2.weight(.semibold)).foregroundStyle(Loom.quiet).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            if !done && mine.isEmpty {
                Button("להתחיל מקו ישר, ולשנות אותו בהקשות") { flat() }.font(.footnote.weight(.bold)).foregroundStyle(Loom.gold)
            }
            if !done {
                ExhibitButton(title: "זה הניחוש שלי", enabled: mine.count >= truth.count - given) {
                    Sound.play(.build)
                    Juice.success()
                    withAnimation(still ? nil : .easeInOut(duration: 1.8)) { shown = 1 }
                    finish()
                }
            }
        }
        .onAppear { if done { shown = 1 } }
        .accessibilityElement(children: .contain)
    }

    private func flat() {
        guard given > 0, given <= truth.count else { return }
        Juice.tap()
        for index in given..<truth.count { mine[index] = truth[given - 1] }
    }

    private func drawn(_ width: CGFloat) -> Path {
        guard !mine.isEmpty, given > 0 else { return Path() }
        return line([spot(given - 1, truth[given - 1], width)] + mine.keys.sorted().map { spot($0, mine[$0] ?? 0, width) })
    }

    private func draw(_ place: CGPoint, _ width: CGFloat) {
        guard !done else { return }
        let step = (width - 24) / CGFloat(Swift.max(truth.count - 1, 1))
        let index = min(truth.count - 1, Swift.max(given, Int(((place.x - 12) / step).rounded())))
        let value = min(1, Swift.max(0, 1 - Double((place.y - 12) / (height - 24)))) * top
        // A quick finger skips points: what lies between is filled in.
        if mine[index] == nil { Juice.tap(.soft) }
        let last = mine.keys.filter { $0 < index }.max() ?? given - 1
        let from = mine[last] ?? truth[given - 1]
        if index - last > 1 {
            for middle in (last + 1)..<index { mine[middle] = from + (value - from) * Double(middle - last) / Double(index - last) }
        }
        mine[index] = value
    }
}

// MARK: A hundred people

struct CrowdLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var guess = 50.0
    @State private var lit = 0
    @State private var moved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(done ? lit : Int(guess))").font(Gallery.display(54)).foregroundStyle(done ? Loom.mint : Loom.gold).contentTransition(.numericText())
                Text(live.who ?? "").font(.subheadline.weight(.semibold)).foregroundStyle(Loom.quiet)
            }
            Canvas { context, size in
                let person = context.resolve(Text(Image(systemName: "person.fill")).font(.system(size: 17)).foregroundStyle(Loom.cream.opacity(0.18)))
                let on = context.resolve(Text(Image(systemName: "person.fill")).font(.system(size: 17)).foregroundStyle(done ? Loom.mint : Loom.gold))
                let count = done ? lit : Int(guess)
                for index in 0..<100 {
                    let column = CGFloat(19 - index % 20), line = CGFloat(index / 20)
                    let point = CGPoint(x: (column + 0.5) * size.width / 20, y: (line + 0.5) * size.height / 5)
                    context.draw(index < count ? on : person, at: point)
                }
            }
            .frame(height: 140).accessibilityHidden(true)
            if done {
                if moved { Text("ניחשת \(Int(guess))").font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold) }
            } else {
                Slider(value: $guess, in: 0...100, step: 1) { _ in moved = true }.tint(Loom.gold).accessibilityLabel("כמה מתוך מאה")
                ExhibitButton(title: "לגלות", enabled: moved) { finish(); count() }
            }
        }
        .onAppear { if done { lit = Int(live.v ?? 0) } }
    }

    private func count() {
        let goal = Int(live.v ?? 0)
        guard !still else { lit = goal; return }
        Task { @MainActor in
            for step in 0...max(goal, 1) where step <= goal {
                lit = step
                if step % 5 == 0 { Juice.tap(.soft) }
                try? await Task.sleep(for: .milliseconds(18))
            }
            Sound.play(.coin)
        }
    }
}

// MARK: Two sides

struct SortLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var index = 0
    @State private var picked: Int?
    @State private var hits = 0
    @State private var pull: CGSize = .zero

    private var cards: [Exhibit.Card] { live.cards ?? [] }
    private var bins: [String] { live.bins ?? ["", ""] }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if done && index >= cards.count {
                Text("\(hits) מתוך \(cards.count) כמו שהספר היה ממיין").font(.headline).foregroundStyle(Loom.mint)
            } else { table }
        }
    }

    @ViewBuilder
    private var table: some View {
        if let card = cards[safe: index] {
            HStack(spacing: 5) {
                ForEach(cards.indices, id: \.self) { Capsule().fill($0 < index ? Loom.mint : ($0 == index ? Loom.gold : Loom.cream.opacity(0.15))).frame(height: 4) }
            }
            .accessibilityHidden(true)
            Text(card.t).font(.title3.weight(.semibold)).lineSpacing(4).environment(\.layoutDirection, .rightToLeft).foregroundStyle(Loom.night).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 104).padding(18)
                .background(Loom.cream, in: .rect(cornerRadius: 22))
                .offset(x: pull.width).rotationEffect(.degrees(Double(pull.width) / 18))
                .gesture(DragGesture(minimumDistance: 12)
                    .onChanged { if picked == nil { pull = $0.translation } }
                    .onEnded { drag in
                        // The first side stands at the right of the screen.
                        if picked == nil && abs(drag.translation.width) > 90 { choose(drag.translation.width > 0 ? 0 : 1) }
                        withAnimation(Gallery.land) { pull = .zero }
                    })
                .environment(\.layoutDirection, .leftToRight)
                .id(index)
                .transition(still ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
            HStack(spacing: 10) { ForEach(0..<2, id: \.self) { bin($0, card) } }
            if picked != nil {
                Text(card.why).font(.body).lineSpacing(5).transition(.opacity)
                ExhibitButton(title: index + 1 < cards.count ? "הבא" : "סיימתי") { next() }
            }
        }
    }

    private func bin(_ side: Int, _ card: Exhibit.Card) -> some View {
        let right = card.b == side
        let color = picked == nil ? Loom.sky : (right ? Loom.mint : (picked == side ? Loom.coral : Loom.quiet))
        return Button { choose(side) } label: {
            HStack(spacing: 6) {
                if picked != nil && right { Image(systemName: "checkmark") }
                Text(bins[safe: side] ?? "").multilineTextAlignment(.center)
            }
            .font(.headline).foregroundStyle(color).frame(maxWidth: .infinity, minHeight: 54)
            .background(color.opacity(0.16), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(Press()).allowsHitTesting(picked == nil)
    }

    private func choose(_ side: Int) {
        guard picked == nil, let card = cards[safe: index] else { return }
        if card.b == side { hits += 1; Sound.play(.coin); Juice.success() } else { Juice.failure() }
        withAnimation(Gallery.land) { picked = side }
    }

    private func next() {
        Juice.tap()
        withAnimation(still ? nil : Gallery.land) { picked = nil; index += 1 }
        if index >= cards.count { finish() }
    }
}

// MARK: A chain, and scissors

/// Links that hang from one another on yarn. A finger that crosses a link
/// cuts under it, and whatever hung from it falls.
struct ChainLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = 1
    @State private var cut: Int?

    private var steps: [Exhibit.Step] { live.steps ?? [] }
    private var whole: Bool { shown >= steps.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(steps.indices.prefix(shown), id: \.self) { index in
                link(index).transition(still ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
            if !whole {
                ExhibitButton(title: "ואז?") {
                    Juice.tap()
                    withAnimation(still ? nil : Gallery.land) { shown += 1 }
                }
            } else {
                Text(cut == nil ? "עכשיו חתוך. העבר אצבע לרוחב חוליה, או הקש עליה, וראה מה נופל בלעדיה." : "הקש עליה שוב כדי לקשור בחזרה, או חתוך במקום אחר.")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Loom.quiet)
                    // Room for what has fallen.
                    .padding(.top, cut == nil || still ? 0 : 54)
            }
        }
        .onAppear { if done { shown = steps.count } }
    }

    private func link(_ index: Int) -> some View {
        let gone = cut == index
        // How far below the cut it hangs; nothing for what still holds.
        let under: Int? = cut.flatMap { index > $0 ? index - $0 : nil }
        let color = gone ? Loom.coral : (under != nil ? Loom.quiet : Loom.gold)
        return HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Ply(color: color).frame(height: 14)
                Image(systemName: gone ? "scissors" : steps[index].i).font(.system(size: 20, weight: .bold)).foregroundStyle(Loom.night)
                    .frame(width: 48, height: 48).background(color, in: .circle)
                    .overlay { Circle().inset(by: 4).stroke(Loom.night.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3])) }
                if index < shown - 1 || !whole {
                    Ply(color: color, cut: gone).frame(minHeight: 26, maxHeight: .infinity)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(steps[index].t).font(.headline).strikethrough(gone)
                if gone { Text(steps[index].cut).font(.callout).lineSpacing(4).foregroundStyle(Loom.coral).transition(.opacity) }
            }
            .multilineTextAlignment(.leading).padding(.top, 26).padding(.bottom, 16)
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .onTapGesture { if gone { tie() } else { snip(index) } }
        .gesture(Sideways(changed: { _ in if cut != index { snip(index) } }))
        .modifier(Fall(under: under, still: still))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(whole ? (gone ? "לקשור בחזרה" : "לחתוך כאן") : "")
        .accessibilityAction { if gone { tie() } else { snip(index) } }
    }

    private func snip(_ index: Int) {
        guard whole else { return }
        Sound.play(.snap)
        Juice.tap(.rigid)
        withAnimation(still ? nil : Gallery.snap) { cut = index }
        finish()
    }

    private func tie() {
        Sound.play(.creak, volume: 0.6)
        Juice.tap(.soft)
        withAnimation(still ? nil : Gallery.land) { cut = nil }
    }
}

/// What hung from a cut thread drops, the nearest first, each a little crooked.
private struct Fall: ViewModifier {
    var under: Int?
    var still: Bool

    func body(content: Content) -> some View {
        let depth = under ?? 0
        let down: CGFloat = depth == 0 || still ? 0 : 30 + 7 * CGFloat(depth)
        let turn: Double = depth == 0 || still ? 0 : (depth % 2 == 0 ? 4 : -5)
        return content
            .rotationEffect(.degrees(turn), anchor: .center)
            .offset(y: down)
            .opacity(depth == 0 ? 1 : 0.32)
            .animation(motion(depth), value: under)
    }

    /// Falling gathers speed all the way down; coming back is a spring.
    private func motion(_ depth: Int) -> Animation? {
        if still { return nil }
        if depth == 0 { return Gallery.land }
        return .timingCurve(0.55, 0, 1, 0.75, duration: 0.42).delay(Double(depth - 1) * 0.08)
    }
}

// MARK: Words that flash

struct FlashLive: View {
    var live: Exhibit
    var done: Bool
    var finish: () -> Void

    @State private var showing: Int?
    @State private var seen = false
    @State private var picked: Int?

    private var words: [String] { live.words ?? [] }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(Loom.cream)
                if let showing {
                    Text(words[safe: showing] ?? "").font(Gallery.serif(30)).foregroundStyle(Loom.night).multilineTextAlignment(.center).padding(16).id(showing)
                } else if seen || done {
                    Button { play() } label: { Label("שוב", systemImage: "arrow.counterclockwise").font(.headline).foregroundStyle(Loom.night) }
                } else {
                    Button { play() } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "eye.fill").font(.largeTitle)
                            Text("מוכן, להבזיק").font(.headline)
                        }
                        .foregroundStyle(Loom.night).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
                    }
                }
            }
            .frame(height: 150)
            if seen || done {
                Text(live.q ?? "").font(.title3.weight(.semibold)).lineSpacing(4)
                let options = live.options ?? []
                ForEach(options.indices, id: \.self) { index in option(index, options[index]) }
            }
        }
    }

    private func option(_ index: Int, _ text: String) -> some View {
        let open = picked != nil || done
        let right = live.right == index
        return Button {
            picked = index
            if right { Sound.play(.coin); Juice.success() } else { Juice.tap(.medium) }
            finish()
        } label: {
            HStack {
                if open { Image(systemName: right ? "checkmark.circle.fill" : (picked == index ? "xmark.circle" : "circle")).foregroundStyle(right ? Loom.mint : Loom.quiet) }
                Text(text).font(.body.weight(.medium)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(14).background(Loom.cream.opacity(open && right ? 0.2 : 0.09), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(Press()).allowsHitTesting(!open)
    }

    private func play() {
        guard showing == nil else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            for index in words.indices {
                showing = index
                try? await Task.sleep(for: .milliseconds(live.ms ?? 400))
            }
            showing = nil
            withAnimation(Gallery.land) { seen = true }
        }
    }
}

// MARK: A dial

struct DialLive: View {
    var live: Exhibit
    var finish: () -> Void
    @State private var place = 0.0
    @State private var visited: Set<Int> = [0]
    @State private var held = false

    private var states: [Exhibit.Mood] { live.states ?? [] }
    private var index: Int { min(states.count - 1, max(0, Int((place * Double(states.count - 1)).rounded()))) }

    var body: some View {
        if let mood = states[safe: index] {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 18) {
                    ZStack {
                        Circle().trim(from: 0.1, to: 0.9).stroke(Loom.cream.opacity(0.14), style: StrokeStyle(lineWidth: 9, lineCap: .round)).rotationEffect(.degrees(90))
                        Circle().trim(from: 0.1, to: 0.1 + 0.8 * max(place, 0.01)).stroke(tone, style: StrokeStyle(lineWidth: 9, lineCap: .round)).rotationEffect(.degrees(90))
                        Image(systemName: mood.i).font(.system(size: 38, weight: .bold)).foregroundStyle(tone).contentTransition(.symbolEffect(.replace))
                    }
                    .frame(width: 112, height: 112).environment(\.layoutDirection, .leftToRight)
                    Text(mood.t).font(Gallery.serif(25)).fixedSize(horizontal: false, vertical: true).contentTransition(.opacity)
                    Spacer(minLength: 0)
                }
                Text(mood.x).font(.body).lineSpacing(5).frame(minHeight: 74, alignment: .topLeading).contentTransition(.opacity)
                Slider(value: $place, in: 0...1) { editing in
                    held = editing
                    if !editing { settle() }
                }
                .tint(tone).environment(\.layoutDirection, .leftToRight).accessibilityLabel(live.title).accessibilityValue(mood.t)
                HStack {
                    Text(live.ends?.first ?? "")
                    Spacer()
                    Text(live.ends?.last ?? "")
                }
                .font(.footnote.weight(.bold)).foregroundStyle(Loom.quiet).environment(\.layoutDirection, .leftToRight)
            }
            .animation(Gallery.snap, value: index)
            .onChange(of: index) {
                Juice.tap(.medium)
                visited.insert(index)
                if !held { settle() }
            }
        }
    }

    /// The page grows when he is done, so it waits until the finger is off the slider.
    private func settle() {
        if visited.count == states.count || index == states.count - 1 { finish() }
    }

    private var tone: Color { place < 0.34 ? Loom.mint : (place < 0.67 ? Loom.gold : Loom.coral) }
}

// MARK: The argument, put back in order

/// At the end of the chapter its skeleton comes in pieces. He rebuilds it
/// before he is allowed to look at it.
struct OrderGame: View {
    var links: [Guide.Link]
    var paper: Paper
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var placed = 0
    @State private var loose: [Int] = []
    @State private var wrong: Int?
    @State private var shakes: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 4) {
                ForEach(links.indices, id: \.self) { Capsule().fill($0 < placed ? paper.mint : paper.quiet.opacity(0.25)).frame(height: 5) }
            }
            .padding(.bottom, 6).accessibilityLabel("\(placed) מתוך \(links.count) במקומם")
            if placed > 0 { Text(links[placed - 1].t).font(.body.weight(.semibold)).lineSpacing(5).foregroundStyle(paper.mint).fixedSize(horizontal: false, vertical: true) }
            Text(placed == 0 ? "במה הפרק מתחיל?" : "ומה בא אחריו?").font(Gallery.serif(22)).padding(.vertical, 4)
            // Four at a time: enough to have to think, few enough to read.
            ForEach(loose.prefix(4), id: \.self) { index in
                Button { choose(index) } label: {
                    Text(links[index].t).font(.body).lineSpacing(4).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(paper.card, in: .rect(cornerRadius: 20))
                        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(wrong == index ? paper.coral : .clear, lineWidth: 2) }
                }
                .buttonStyle(Press())
                .modifier(Shake(turns: wrong == index ? shakes : 0))
                .transition(still ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            }
            Button("להראות לי את הטיעון", action: done).font(.subheadline.weight(.bold)).foregroundStyle(paper.quiet).padding(.top, 8)
        }
        .onAppear { if loose.isEmpty { deal() } }
    }

    /// The next step is always among the four.
    private func deal() {
        let rest = Array(placed..<links.count)
        let near = Array(rest.prefix(5).shuffled())
        var hand = Array(near.prefix(4))
        if !rest.isEmpty, !hand.contains(placed) { hand[0] = placed }
        loose = hand.shuffled()
    }

    private func choose(_ index: Int) {
        if index == placed {
            Sound.play(.coin)
            Juice.tap(.medium)
            withAnimation(still ? nil : Gallery.land) {
                placed += 1
                wrong = nil
                if placed < links.count { deal() }
            }
            if placed == links.count { Juice.success(); Sound.play(.build); done() }
        } else {
            Juice.failure()
            wrong = index
            withAnimation(.linear(duration: 0.35)) { shakes += 1 }
        }
    }
}
