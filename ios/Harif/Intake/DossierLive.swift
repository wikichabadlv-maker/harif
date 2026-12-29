import SwiftUI

/// Pieces of a chapter that move and answer to touch: seen and played with,
/// between the paragraphs. Each one takes its words from the block.
struct LivePiece: View {
    var block: Dossier.Block

    static let kinds: Set<String> = ["journey", "sorter", "lineup", "lanes", "keys", "flips", "chat", "load", "dial", "linked", "clash", "faces", "ring"]

    var body: some View {
        LiveFrame(title: block.title ?? "", hint: block.source ?? "") {
            piece
        }
    }

    @ViewBuilder private var piece: some View {
        let rows: [[String]] = block.rows ?? []
        let items: [String] = block.items ?? []
        switch block.kind {
        case "journey": LiveJourney(rows: rows)
        case "sorter": LiveSorter(places: items, rows: rows, end: block.by ?? "")
        case "lineup": LiveLineup(items: items, end: block.by ?? "")
        case "lanes": LiveLanes(columns: items, rows: rows)
        case "keys": LiveKeys(rows: rows, end: block.by ?? "")
        case "flips": LiveFlips(rows: rows)
        case "chat": LiveChat(rows: rows, end: block.by ?? "")
        case "load": LiveLoad(rows: rows, setup: items, end: block.by ?? "")
        case "dial": LiveDial(rows: rows)
        case "linked": LiveLinked()
        case "clash": LiveClash()
        case "faces": LiveFaces()
        default: LiveRing(rows: rows)
        }
    }
}

/// The dark table every playable piece sits on. It slides in when reached.
private struct LiveFrame<Content: View>: View {
    var title: String
    var hint: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "hand.tap.fill").foregroundStyle(Gallery.ochre).symbolEffect(.pulse)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title.clear).font(.headline)
                    if !hint.isEmpty { Text(hint.clear).font(.footnote).foregroundStyle(Juice.paper.opacity(0.65)) }
                }
            }
            content
        }
        .foregroundStyle(Juice.paper)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Juice.ink, in: .rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Juice.paper.opacity(0.12), lineWidth: 1) }
        .scrollTransition(.animated(Gallery.land)) { view, phase in
            view.scaleEffect(phase.isIdentity ? 1 : 0.94).opacity(phase.isIdentity ? 1 : 0.5)
        }
        .padding(.vertical, 6)
    }
}

private enum Live {
    static let tints: [Color] = [Gallery.red, Color(hex: 0x5B8DEF), Gallery.ochre, Color(hex: 0x3DB37C), Color(hex: 0xA77BD4)]
    static func tint(_ index: Int) -> Color { tints[abs(index) % tints.count] }
    static var staged: Bool { Stagehand.screen == "dossier" && Stagehand.demo }
}

private extension Array where Element == String {
    func at(_ index: Int) -> String { indices.contains(index) ? self[index] : "" }
}

private struct LiveButton: View {
    var title: String
    var icon: String = ""
    var tint: Color = Gallery.red
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if !icon.isEmpty { Image(systemName: icon) }
                Text(title.clear)
            }
            .font(.subheadline.weight(.heavy))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(tint, in: .capsule)
            .foregroundStyle(tint == Gallery.ochre || tint == Juice.paper ? Juice.ink : Juice.paper)
        }
        .buttonStyle(.plain)
    }
}

private struct LiveNote: View {
    var text: String
    var tint: Color = Juice.paper

    var body: some View {
        Text(text.clear).font(.callout).lineSpacing(4)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint.opacity(0.14), in: .rect(cornerRadius: 18))
            .overlay(alignment: .leading) { Capsule().fill(tint).frame(width: 4).padding(.vertical, 12) }
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

// MARK: A journey from stop to stop

/// Rows: icon, name, what happens, what the person sees if it breaks here.
private struct LiveJourney: View {
    var rows: [[String]]
    @State private var here = Live.staged ? 2 : 0
    @State private var broken = false
    @Namespace private var track

    private var canBreak: Bool { rows.contains { !$0.at(3).isEmpty } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                ForEach(rows.indices, id: \.self) { index in
                    if index > 0 {
                        Rectangle().fill(index <= here ? Gallery.ochre : Juice.paper.opacity(0.2)).frame(height: 3)
                    }
                    stop(index)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("\(here + 1) · \(rows[here].at(1))".clear).font(Gallery.serif(24)).contentTransition(.opacity)
                if broken {
                    Label(rows[here].at(3).clear, systemImage: "bolt.trianglebadge.exclamationmark.fill").font(.callout).lineSpacing(4).foregroundStyle(Gallery.ochre)
                } else {
                    Text(rows[here].at(2).clear).font(.callout).lineSpacing(4)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .id("\(here)-\(broken)")
            .transition(.opacity.combined(with: .offset(y: 12)))
            HStack(spacing: 10) {
                LiveButton(title: here == rows.count - 1 ? "מהתחלה" : "לתחנה הבאה", icon: here == rows.count - 1 ? "arrow.counterclockwise" : "arrow.forward") {
                    Juice.tap(.medium)
                    withAnimation(Gallery.land) { broken = false; here = (here + 1) % rows.count }
                }
                if canBreak {
                    LiveButton(title: broken ? "לתקן" : "לשבור כאן", icon: broken ? "wrench.fill" : "bolt.fill", tint: Juice.paper.opacity(0.16)) {
                        if broken { Juice.tap() } else { Juice.failure() }
                        withAnimation(Gallery.snap) { broken.toggle() }
                    }
                }
            }
        }
    }

    private func stop(_ index: Int) -> some View {
        Button {
            Juice.tap()
            withAnimation(Gallery.land) { broken = false; here = index }
        } label: {
            ZStack {
                Circle().fill(index <= here ? Gallery.ochre.opacity(0.3) : Juice.paper.opacity(0.12))
                if index == here {
                    Circle().fill(broken ? Gallery.red : Gallery.ochre).matchedGeometryEffect(id: "packet", in: track)
                }
                Image(systemName: rows[index].at(0)).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(index == here ? Juice.ink : Juice.paper)
                    .symbolEffect(.bounce, value: here == index)
            }
            .frame(width: index == here ? 42 : 32, height: index == here ? 42 : 32)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(rows[index].at(1))
    }
}

// MARK: Which box does it belong to

/// Rows: the sentence, the number of its box, why.
private struct LiveSorter: View {
    var places: [String]
    var rows: [[String]]
    var end: String
    @State private var index = 0
    @State private var picked: Int?
    @State private var right = 0
    @State private var shake: CGFloat = 0

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 5) {
                ForEach(rows.indices, id: \.self) { step in
                    Capsule().fill(step < index ? Gallery.ochre : Juice.paper.opacity(0.18)).frame(height: 5)
                }
            }
            if index < rows.count {
                let row: [String] = rows[index]
                Text(row.at(0).clear).font(.title3.weight(.bold)).multilineTextAlignment(.center).lineSpacing(3)
                    .foregroundStyle(Juice.ink)
                    .padding(18)
                    .frame(maxWidth: .infinity, minHeight: 104)
                    .background(Juice.paper, in: .rect(cornerRadius: 20))
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -1.2 : 1.2))
                    .modifier(Shake(turns: shake))
                    .id(index)
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .scale(scale: 0.2).combined(with: .opacity)))
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(places.indices, id: \.self) { place in box(place, row) }
                }
                if picked != nil {
                    LiveNote(text: row.at(2), tint: picked == Int(row.at(1)) ? Live.tint(3) : Gallery.ochre)
                    LiveButton(title: index == rows.count - 1 ? "סיום" : "הבא") {
                        Juice.tap()
                        withAnimation(Gallery.land) { picked = nil; index += 1 }
                    }
                }
            } else {
                Text("\(right)/\(rows.count)").font(Gallery.display(54)).foregroundStyle(Gallery.ochre)
                if !end.isEmpty { LiveNote(text: end) }
                LiveButton(title: "עוד פעם", icon: "arrow.counterclockwise", tint: Juice.paper.opacity(0.16)) {
                    withAnimation(Gallery.land) { index = 0; right = 0; picked = nil }
                }
            }
        }
        .onAppear { if Live.staged { choose(Int(rows[0].at(1)) ?? 0, rows[0]) } }
    }

    private func box(_ place: Int, _ row: [String]) -> some View {
        let isRight: Bool = place == Int(row.at(1))
        let lit: Bool = picked != nil && isRight
        let missed: Bool = picked == place && !isRight
        return Button { choose(place, row) } label: {
            Text(places[place].clear).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.horizontal, 6)
                .background(lit ? Gallery.green : (missed ? Gallery.red : Live.tint(place).opacity(0.28)), in: .rect(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Live.tint(place), lineWidth: 1.5) }
                .scaleEffect(lit ? 1.05 : 1)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(picked == nil)
    }

    private func choose(_ place: Int, _ row: [String]) {
        guard picked == nil else { return }
        if place == Int(row.at(1)) {
            right += 1
            Juice.success()
        } else {
            Juice.failure()
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
        withAnimation(Gallery.snap) { picked = place }
    }
}

// MARK: Put it in order

private struct LiveLineup: View {
    var items: [String]
    var end: String
    @State private var pool: [Int]
    @State private var placed = 0
    @State private var wrong: Int?
    @State private var shake: CGFloat = 0

    init(items: [String], end: String) {
        self.items = items
        self.end = end
        _pool = State(initialValue: Array(items.indices).shuffled())
        _placed = State(initialValue: Live.staged ? 2 : 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(0..<placed, id: \.self) { step in
                HStack(spacing: 12) {
                    Text("\(step + 1)").font(.headline).foregroundStyle(Juice.ink).frame(width: 32, height: 32).background(Gallery.ochre, in: .circle)
                    Text(items[step].clear).font(.callout.weight(.semibold))
                    Spacer(minLength: 0)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if placed < items.count {
                Text(placed == 0 ? "מה ראשון?" : "ומה אחר כך?").font(.footnote.weight(.heavy)).foregroundStyle(Gallery.ochre).padding(.top, 4)
                ForEach(pool.filter { $0 >= placed }, id: \.self) { item in
                    Button { tap(item) } label: {
                        Text(items[item].clear).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                            .padding(.horizontal, 14).padding(.vertical, 11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(wrong == item ? Gallery.red : Juice.paper.opacity(0.14), in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .modifier(Shake(turns: wrong == item ? shake : 0))
                }
            } else {
                LiveNote(text: end, tint: Live.tint(3))
                LiveButton(title: "לערבב שוב", icon: "shuffle", tint: Juice.paper.opacity(0.16)) {
                    withAnimation(Gallery.land) { pool.shuffle(); placed = 0 }
                }
            }
        }
    }

    private func tap(_ item: Int) {
        if item == placed {
            wrong = nil
            if placed == items.count - 1 { Juice.success() } else { Juice.tap(.medium) }
            withAnimation(Gallery.land) { placed += 1 }
        } else {
            Juice.failure()
            wrong = item
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
    }
}

// MARK: Lanes over time

/// Rows: lane, name, where it starts, how long, what happens. The time hand is dragged.
private struct LiveLanes: View {
    var columns: [String]
    var rows: [[String]]
    @State private var hand = Live.staged ? 0.9 : 0.05

    private var span: Double { Double(max(columns.count, 1)) }
    private var lanes: [String] {
        var seen: [String] = []
        for row in rows where !seen.contains(row.at(0)) { seen.append(row.at(0)) }
        return seen
    }

    private func start(_ row: [String]) -> Double { Double(row.at(2)) ?? 0 }
    private func long(_ row: [String]) -> Double { Double(row.at(3)) ?? 0.2 }
    private var now: [[String]] { rows.filter { hand >= start($0) && hand <= start($0) + long($0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                ForEach(columns.indices, id: \.self) { column in
                    Text(columns[column].clear).font(.caption2.weight(.heavy)).foregroundStyle(Juice.paper.opacity(0.7)).frame(maxWidth: .infinity)
                }
            }
            ForEach(Array(lanes.enumerated()), id: \.offset) { index, lane in
                VStack(alignment: .leading, spacing: 4) {
                    Text(lane.clear).font(.caption.weight(.heavy)).foregroundStyle(Live.tint(index))
                    laneRow(lane, tint: Live.tint(index))
                }
            }
            Slider(value: $hand, in: 0...span).tint(Gallery.ochre).accessibilityLabel("ציר הזמן")
            VStack(alignment: .leading, spacing: 8) {
                if now.isEmpty {
                    Text("כאן אין מופע קבוע. המשך לגרור.").font(.callout).foregroundStyle(Juice.paper.opacity(0.6))
                }
                ForEach(now, id: \.self) { row in
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(row.at(1)) · \(row.at(0))".clear).font(.subheadline.weight(.heavy)).foregroundStyle(Live.tint(lanes.firstIndex(of: row.at(0)) ?? 0))
                        Text(row.at(4).clear).font(.callout).lineSpacing(3)
                    }
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .animation(Gallery.snap, value: now)
        }
        .sensoryFeedback(.selection, trigger: now)
    }

    /// Time runs from right to left, as on a Hebrew board.
    private func laneRow(_ lane: String, tint: Color) -> some View {
        let bars: [[String]] = rows.filter { $0.at(0) == lane }
        return GeometryReader { box in
            let unit: CGFloat = box.size.width / CGFloat(span)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 9).fill(Juice.paper.opacity(0.08))
                ForEach(bars, id: \.self) { row in
                    let width: CGFloat = max(CGFloat(long(row)) * unit, 9)
                    let x: CGFloat = box.size.width - CGFloat(start(row)) * unit - width
                    RoundedRectangle(cornerRadius: 7).fill(tint.opacity(hand >= start(row) ? 1 : 0.28))
                        .frame(width: width, height: now.contains(row) ? 28 : 20)
                        .offset(x: x, y: now.contains(row) ? 0 : 4)
                }
                Rectangle().fill(Juice.paper).frame(width: 2, height: 28)
                    .offset(x: box.size.width - CGFloat(hand) * unit - 1)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 8).onChanged { drag in
                hand = min(span, max(0, Double((box.size.width - drag.location.x) / unit)))
            })
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: 28)
    }
}

// MARK: Keys before the launch

/// Rows: icon, who holds the key, what they know, what happens without them.
private struct LiveKeys: View {
    var rows: [[String]]
    var end: String
    @State private var turned: Set<Int> = Live.staged ? [0] : []
    @State private var flown = false
    @State private var trouble: String?
    @State private var shake: CGFloat = 0

    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 20).fill(LinearGradient(colors: [Color(hex: 0x1D2B52), Color(hex: 0x3A2A55)], startPoint: .top, endPoint: .bottom))
                ForEach(0..<14, id: \.self) { star in
                    Circle().fill(.white.opacity(0.6)).frame(width: 3, height: 3)
                        .offset(x: CGFloat((star * 83) % 280) - 140, y: -CGFloat((star * 47) % 120) - 10)
                }
                Image(systemName: "paperplane.fill").font(.system(size: 44)).rotationEffect(.degrees(-45))
                    .foregroundStyle(flown ? Gallery.ochre : Juice.paper)
                    .offset(y: flown ? -180 : -16)
                    .scaleEffect(flown ? 0.5 : 1)
                    .modifier(Shake(turns: shake))
            }
            .frame(height: 140)
            .clipShape(.rect(cornerRadius: 20))
            HStack(alignment: .top, spacing: 8) {
                ForEach(rows.indices, id: \.self) { index in key(index) }
            }
            if let trouble { LiveNote(text: trouble, tint: Gallery.red) }
            if flown { LiveNote(text: end, tint: Live.tint(3)) }
            LiveButton(title: flown ? "גרסה חדשה" : "להעלות גרסה", icon: flown ? "arrow.counterclockwise" : "arrow.up.circle.fill") { launch() }
        }
    }

    private func key(_ index: Int) -> some View {
        let on: Bool = turned.contains(index)
        return Button {
            Juice.tap(.medium)
            withAnimation(Gallery.land) {
                trouble = nil
                if on { turned.remove(index) } else { turned.insert(index) }
            }
        } label: {
            VStack(spacing: 7) {
                Image(systemName: on ? "key.horizontal.fill" : rows[index].at(0)).font(.title2.weight(.bold))
                    .rotationEffect(.degrees(on ? 90 : 0)).frame(height: 34)
                Text(rows[index].at(1).clear).font(.caption.weight(.heavy)).multilineTextAlignment(.center)
                if on { Text(rows[index].at(2).clear).font(.caption2).multilineTextAlignment(.center) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .top)
            .background(on ? Gallery.green : Juice.paper.opacity(0.13), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!flown)
    }

    private func launch() {
        if flown {
            withAnimation(Gallery.land) { flown = false; turned = [] }
        } else if let missing = rows.indices.first(where: { !turned.contains($0) }) {
            Juice.failure()
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
            withAnimation(Gallery.snap) { trouble = rows[missing].at(3) }
        } else {
            Juice.success()
            withAnimation(.easeIn(duration: 0.9)) { flown = true }
        }
    }
}

// MARK: Cards that turn over

/// Rows: icon, the front, the name behind it, a few words more.
private struct LiveFlips: View {
    var rows: [[String]]
    @State private var open: Set<Int> = Live.staged ? [0, 3] : []

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(rows.indices, id: \.self) { index in tile(index) }
            }
            if open.count == rows.count {
                LiveButton(title: "להפוך הכול ולנסות מהזיכרון", icon: "arrow.triangle.2.circlepath", tint: Juice.paper.opacity(0.16)) {
                    withAnimation(Gallery.land) { open = [] }
                }
            }
        }
    }

    private func tile(_ index: Int) -> some View {
        let up: Bool = open.contains(index)
        let row: [String] = rows[index]
        return Button {
            Juice.tap(.medium)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                if up { open.remove(index) } else { open.insert(index) }
            }
        } label: {
            ZStack {
                VStack(spacing: 9) {
                    Image(systemName: row.at(0)).font(.title.weight(.bold)).foregroundStyle(Live.tint(index))
                    Text(row.at(1).clear).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
                }
                .opacity(up ? 0 : 1)
                VStack(spacing: 6) {
                    Text(row.at(2).clear).font(.headline).multilineTextAlignment(.center)
                    Text(row.at(3).clear).font(.caption).multilineTextAlignment(.center).lineSpacing(2)
                }
                .foregroundStyle(Juice.ink)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(up ? 1 : 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 148)
            .background(up ? AnyShapeStyle(Juice.paper) : AnyShapeStyle(Live.tint(index).opacity(0.2)), in: .rect(cornerRadius: 20))
            .rotation3DEffect(.degrees(up ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        }
        .buttonStyle(.plain)
    }
}

// MARK: A talk

/// Rows: ["them", line], ["me", line], or ["pick", what I say, what comes back, "1" when it is the good one].
/// Picks that follow one another are one choice.
private struct LiveChat: View {
    var rows: [[String]]
    var end: String

    private struct Line: Identifiable {
        var id: Int
        var mine: Bool
        var text: String
    }

    @State private var said: [Line] = []
    @State private var at = 0
    @State private var typing = false
    @State private var mood = 0.5
    @State private var tried: Set<Int> = []
    @State private var began = false

    private var choices: [Int] {
        guard !typing, at < rows.count, rows[at].at(0) == "pick" else { return [] }
        var list: [Int] = []
        var index = at
        while index < rows.count, rows[index].at(0) == "pick" { list.append(index); index += 1 }
        return list
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: mood > 0.66 ? "face.smiling.inverse" : (mood > 0.33 ? "person.crop.circle.fill" : "exclamationmark.bubble.fill"))
                    .font(.title2).foregroundStyle(mood > 0.66 ? Live.tint(3) : (mood > 0.33 ? Gallery.ochre : Gallery.red))
                    .contentTransition(.symbolEffect(.replace))
                GeometryReader { box in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Juice.paper.opacity(0.15))
                        Capsule().fill(mood > 0.66 ? Live.tint(3) : (mood > 0.33 ? Gallery.ochre : Gallery.red)).frame(width: box.size.width * mood)
                    }
                }
                .frame(height: 8)
            }
            ForEach(said) { line in
                HStack {
                    if line.mine { Spacer(minLength: 36) }
                    Text(line.text.clear).font(.callout).lineSpacing(3)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .foregroundStyle(line.mine ? Juice.paper : Juice.ink)
                        .background(line.mine ? Gallery.blue : Juice.paper, in: .rect(cornerRadius: 18))
                    if !line.mine { Spacer(minLength: 36) }
                }
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
            if typing { TypingDots() }
            ForEach(choices, id: \.self) { index in
                Button { pick(index) } label: {
                    Text(rows[index].at(1).clear).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                        .padding(13)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Juice.paper.opacity(tried.contains(index) ? 0.05 : 0.14), in: .rect(cornerRadius: 16))
                        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Gallery.blue, lineWidth: 1.5) }
                        .opacity(tried.contains(index) ? 0.45 : 1)
                }
                .buttonStyle(.plain)
                .allowsHitTesting(!tried.contains(index))
            }
            if at >= rows.count, !typing, began {
                LiveNote(text: end, tint: Live.tint(3))
                LiveButton(title: "שיחה מחדש", icon: "arrow.counterclockwise", tint: Juice.paper.opacity(0.16)) {
                    withAnimation(Gallery.land) { said = []; at = 0; mood = 0.5; tried = [] }
                    go()
                }
            }
        }
        .onAppear {
            guard !began else { return }
            began = true
            go()
        }
    }

    private func say(_ text: String, mine: Bool) {
        withAnimation(Gallery.land) { said.append(Line(id: said.count, mine: mine, text: text)) }
    }

    /// Says the lines up to the next choice, one after another.
    private func go() {
        guard at < rows.count, rows[at].at(0) != "pick" else { return }
        let row: [String] = rows[at]
        if row.at(0) == "me" {
            say(row.at(1), mine: true)
            at += 1
            go()
            return
        }
        answer(row.at(1)) {
            at += 1
            go()
        }
    }

    private func answer(_ text: String, then: @escaping () -> Void) {
        withAnimation(Gallery.snap) { typing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation(Gallery.snap) { typing = false }
            say(text, mine: false)
            then()
        }
    }

    private func pick(_ index: Int) {
        let row: [String] = rows[index]
        let good: Bool = row.at(3) == "1"
        let after: Int = (choices.last ?? index) + 1
        if good { Juice.success() } else { Juice.failure() }
        say(row.at(1), mine: true)
        withAnimation(Gallery.land) { mood = good ? min(1, mood + 0.28) : max(0.1, mood - 0.22) }
        answer(row.at(2)) {
            if good {
                at = after
                tried = []
                go()
            } else {
                tried.insert(index)
            }
        }
    }
}

// MARK: What fits in the sprint

/// Rows: task, its size, its worth. Setup: how much fits, the surprise, its size.
private struct LiveLoad: View {
    var rows: [[String]]
    var setup: [String]
    var end: String
    @State private var chosen: Set<Int> = Live.staged ? [0, 1] : []
    @State private var surprised = false
    @State private var shake: CGFloat = 0
    @State private var note: String?
    @State private var closed = false

    private var room: Int { Int(setup.at(0)) ?? 10 }
    private var bug: Int { Int(setup.at(2)) ?? 3 }
    private var used: Int { chosen.reduce(0) { $0 + size($1) } + (surprised ? bug : 0) }
    private var worth: Int { chosen.reduce(0) { $0 + (Int(rows[$1].at(2)) ?? 0) } }
    private func size(_ index: Int) -> Int { Int(rows[index].at(1)) ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("\(used)/\(room) ימים", systemImage: "calendar").foregroundStyle(used > room ? Gallery.red : Juice.paper)
                Spacer()
                Label("ערך \(worth)", systemImage: "heart.fill").foregroundStyle(Gallery.ochre)
            }
            .font(.subheadline.weight(.heavy)).contentTransition(.numericText())
            HStack(spacing: 3) {
                ForEach(0..<max(room, used), id: \.self) { cell in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(cell >= room ? Gallery.red : (cell < used ? Gallery.ochre : Juice.paper.opacity(0.15)))
                        .frame(height: 26)
                }
            }
            .modifier(Shake(turns: shake))
            if surprised {
                Label("\(setup.at(1)) · \(bug) ימים".clear, systemImage: "ant.fill").font(.subheadline.weight(.heavy))
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Gallery.red, in: .rect(cornerRadius: 14))
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            ForEach(rows.indices, id: \.self) { index in task(index) }
            if let note { LiveNote(text: note, tint: closed ? Live.tint(3) : Gallery.ochre) }
            LiveButton(title: closed ? "מהתחלה" : (surprised ? "זה הספרינט שלי" : "להתחיל ספרינט")) { move() }
        }
    }

    private func task(_ index: Int) -> some View {
        let on: Bool = chosen.contains(index)
        return Button {
            Juice.tap(.medium)
            withAnimation(Gallery.snap) {
                note = nil
                if on { chosen.remove(index) } else { chosen.insert(index) }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Gallery.ochre : Juice.paper.opacity(0.5))
                Text(rows[index].at(0).clear).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Text("\(size(index)) ימים · ערך \(rows[index].at(2))").font(.caption.weight(.bold)).foregroundStyle(Juice.paper.opacity(0.7))
            }
            .padding(12)
            .background(Juice.paper.opacity(on ? 0.2 : 0.08), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!closed)
    }

    private func move() {
        if closed {
            withAnimation(Gallery.land) { chosen = []; surprised = false; closed = false; note = nil }
        } else if chosen.isEmpty {
            withAnimation(Gallery.snap) { note = "ספרינט ריק. בחר לפחות משימה אחת." }
        } else if used > room {
            Juice.failure()
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
            withAnimation(Gallery.snap) { note = "זה לא נכנס. הימים לא נמתחים, אז משהו חייב לרדת. מה הכי פחות חשוב?" }
        } else if !surprised {
            Juice.failure()
            withAnimation(Gallery.land) {
                surprised = true
                note = "באמצע השבוע השני התפרצה תקלה, והיא קודמת לכול. האם הכול עדיין נכנס?"
            }
        } else {
            Juice.success()
            withAnimation(Gallery.land) { closed = true; note = end }
        }
    }
}

// MARK: A dial that grows

/// Rows: where on the dial, height from 0 to 1, the big word, the explanation, icon.
private struct LiveDial: View {
    var rows: [[String]]
    @State private var spot = Live.staged ? 2.0 : 0.0

    private var index: Int { min(rows.count - 1, max(0, Int(spot.rounded()))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(rows.indices, id: \.self) { bar in
                    VStack(spacing: 6) {
                        Image(systemName: rows[bar].at(4)).font(.subheadline.weight(.bold)).foregroundStyle(bar == index ? Gallery.ochre : Juice.paper.opacity(0.4))
                            .symbolEffect(.bounce, value: index == bar)
                        RoundedRectangle(cornerRadius: 8)
                            .fill(bar <= index ? (bar == index ? Gallery.red : Gallery.red.opacity(0.45)) : Juice.paper.opacity(0.12))
                            .frame(height: bar <= index ? 12 + 118 * CGFloat(Double(rows[bar].at(1)) ?? 0) : 12)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                    .onTapGesture { withAnimation(Gallery.land) { spot = Double(bar) } }
                }
            }
            .frame(height: 164, alignment: .bottom)
            .animation(Gallery.land, value: index)
            Slider(value: $spot, in: 0...Double(max(rows.count - 1, 1)), step: 1).tint(Gallery.ochre)
            VStack(alignment: .leading, spacing: 5) {
                Text(rows[index].at(0).clear).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.ochre)
                Text(rows[index].at(2).clear).font(Gallery.serif(26))
                Text(rows[index].at(3).clear).font(.callout).lineSpacing(4)
            }
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
            .id(index)
            .transition(.opacity)
        }
        .animation(Gallery.snap, value: index)
        .sensoryFeedback(.selection, trigger: index)
    }
}

// MARK: The day as a ring

/// Rows: from, to (minutes of the day), name, what happens, icon.
private struct LiveRing: View {
    var rows: [[String]]
    @State private var here = Live.staged ? 1 : 0

    private func share(_ text: String) -> CGFloat { CGFloat((Double(text) ?? 0) / 1440) }
    private func clock(_ text: String) -> String {
        let minutes: Int = Int(text) ?? 0
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().stroke(Juice.paper.opacity(0.1), lineWidth: 22)
                ForEach(rows.indices, id: \.self) { index in arc(index) }
                VStack(spacing: 4) {
                    Image(systemName: rows[here].at(4)).font(.title.weight(.bold)).foregroundStyle(Live.tint(here)).contentTransition(.symbolEffect(.replace))
                    Text(clock(rows[here].at(0))).font(Gallery.display(44)).monospacedDigit().contentTransition(.numericText())
                    Text(rows[here].at(2).clear).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center)
                }
                .padding(40)
            }
            .frame(height: 236)
            .padding(12)
            .environment(\.layoutDirection, .leftToRight)
            Text(rows[here].at(3).clear).font(.callout).lineSpacing(4).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 84, alignment: .top)
            HStack(spacing: 10) {
                LiveButton(title: "אחורה", tint: Juice.paper.opacity(0.16)) { go(-1) }
                LiveButton(title: "קדימה ביום") { go(1) }
            }
        }
    }

    private func arc(_ index: Int) -> some View {
        let from: CGFloat = share(rows[index].at(0))
        let to: CGFloat = max(share(rows[index].at(1)), from + 0.012)
        return Circle().trim(from: from, to: to)
            .stroke(Live.tint(index).opacity(index == here ? 1 : 0.4), style: StrokeStyle(lineWidth: index == here ? 30 : 16, lineCap: .butt))
            .rotationEffect(.degrees(-90))
    }

    private func go(_ step: Int) {
        Juice.tap(.medium)
        withAnimation(Gallery.land) { here = (here + step + rows.count) % rows.count }
    }
}

// MARK: Three pieces about the invented room-booking system

/// Copying a name against pointing at it.
private struct LiveLinked: View {
    @State private var linked = Live.staged
    @State private var renamed = Live.staged

    private var room: String { renamed ? "חדר האלון" : "חדר 4" }
    private let people: [String] = ["נועה", "איתי", "מאיה"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("שיטה", selection: $linked.animation(Gallery.land)) {
                Text("מעתיקים את השם").tag(false)
                Text("מצביעים על החדר").tag(true)
            }
            .pickerStyle(.segmented)
            .colorScheme(.dark)
            HStack(alignment: .center, spacing: 10) {
                table("חדרים", icon: "door.left.hand.closed", tint: Gallery.ochre) {
                    cell(linked ? "מזהה 4" : "שם", quiet: true)
                    cell(room, quiet: false)
                }
                VStack(spacing: 18) {
                    ForEach(0..<3, id: \.self) { _ in
                        Image(systemName: linked ? "arrow.forward" : "xmark").font(.subheadline.weight(.heavy))
                            .foregroundStyle(linked ? Live.tint(3) : Juice.paper.opacity(0.35))
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                table("הזמנות", icon: "calendar", tint: Live.tint(1)) {
                    ForEach(people, id: \.self) { person in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(person).font(.caption2).foregroundStyle(Juice.paper.opacity(0.6))
                            Text(linked ? "← \(room)" : "חדר 4").font(.footnote.weight(.bold))
                                .foregroundStyle(!linked && renamed ? Gallery.red : Juice.paper)
                                .contentTransition(.numericText())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            LiveButton(title: renamed ? "להחזיר לחדר 4" : "לשנות את שם החדר", icon: "pencil") {
                Juice.tap(.medium)
                withAnimation(Gallery.land) { renamed.toggle() }
            }
            if renamed {
                LiveNote(text: linked ? "שינוי אחד, במקום אחד, וכל ההזמנות מראות את השם החדש. זה הקשר שמשרטטים ב־ERD."
                                      : "שלוש הזמנות עדיין אומרות ״חדר 4״, וחדר כזה כבר אין. צריך לתקן כל אחת, ולקוות שלא נשכחה אף אחת.",
                         tint: linked ? Live.tint(3) : Gallery.red)
            }
        }
    }

    private func cell(_ text: String, quiet: Bool) -> some View {
        Text(text).font(quiet ? .caption2 : .footnote.weight(.bold)).foregroundStyle(Juice.paper.opacity(quiet ? 0.6 : 1))
            .contentTransition(.numericText())
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func table<Rows: View>(_ name: String, icon: String, tint: Color, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(name, systemImage: icon).font(.caption.weight(.heavy)).foregroundStyle(tint)
            rows()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(tint.opacity(0.14), in: .rect(cornerRadius: 16))
    }
}

/// Two people press at the same second, with and without a check on the server.
private struct LiveClash: View {
    @State private var guarded = Live.staged
    @State private var phase = Live.staged ? 3 : 0
    @State private var run = 0

    var body: some View {
        VStack(spacing: 14) {
            Toggle(isOn: $guarded.animation(Gallery.snap)) {
                Label("השרת בודק אם החדר פנוי", systemImage: guarded ? "checkmark.shield.fill" : "shield.slash.fill").font(.subheadline.weight(.bold))
            }
            .tint(Gallery.green)
            .onChange(of: guarded) { _, _ in withAnimation(Gallery.snap) { phase = 0; run += 1 } }
            HStack(alignment: .top, spacing: 8) {
                phone("הקצינה", good: phase == 3 ? true : nil)
                server
                phone("הקצין", good: phase == 3 ? !guarded : nil)
            }
            LiveButton(title: phase == 3 ? "שוב" : "שניהם לוחצים יחד", icon: "hand.tap.fill") { play() }
                .allowsHitTesting(phase == 0 || phase == 3)
            if phase == 3 {
                LiveNote(text: guarded ? "הבקשה הראשונה נכתבה. בשנייה השרת מצא שהחדר תפוס, והחזיר ״נתפס, בחר אחר״. לא נעים, אבל נכון."
                                       : "שניהם קיבלו הודעה ירוקה, ויש שתי שורות לאותו חדר ושעה. בבוקר ייפגשו בדלת. המסך נראה מושלם, והבאג יושב בשרת.",
                         tint: guarded ? Live.tint(3) : Gallery.red)
            }
        }
    }

    private var server: some View {
        VStack(spacing: 8) {
            Image(systemName: "server.rack").font(.title).foregroundStyle(phase == 2 ? Gallery.ochre : Juice.paper).symbolEffect(.bounce, value: phase == 2)
            Text("השרת").font(.caption.weight(.heavy))
            VStack(spacing: 4) {
                if phase == 3 {
                    booking("הקצינה", bad: false)
                    if !guarded { booking("הקצין", bad: true) }
                }
            }
            .frame(minHeight: 60, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }

    private func booking(_ who: String, bad: Bool) -> some View {
        Text("10:00 · \(who)").font(.caption2.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
            .padding(6).frame(maxWidth: .infinity)
            .background(bad ? Gallery.red : Gallery.green, in: .rect(cornerRadius: 8))
            .transition(.scale.combined(with: .opacity))
    }

    private func phone(_ who: String, good: Bool?) -> some View {
        VStack(spacing: 8) {
            Text("חדר 4").font(.caption.weight(.heavy))
            Text(good == nil ? "הזמן" : (good == true ? "נקבע" : "נתפס")).font(.footnote.weight(.heavy))
                .foregroundStyle(Juice.paper)
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(good == nil ? Gallery.blue : (good == true ? Gallery.green : Gallery.red), in: .rect(cornerRadius: 10))
                .scaleEffect(phase == 1 ? 0.86 : 1)
            Image(systemName: "arrow.up.circle.fill").foregroundStyle(Gallery.red).opacity(phase == 1 || phase == 2 ? 1 : 0)
                .offset(y: phase == 2 ? -34 : 0)
            Text(who).font(.caption2)
        }
        .foregroundStyle(Juice.ink)
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 138)
        .background(Juice.paper, in: .rect(cornerRadius: 18))
    }

    private func play() {
        run += 1
        let mine: Int = run
        Juice.tap(.heavy)
        withAnimation(Gallery.snap) { phase = 1 }
        for (step, wait) in [(2, 0.5), (3, 1.3)] {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
                guard run == mine else { return }
                if step == 3 { if guarded { Juice.success() } else { Juice.failure() } }
                withAnimation(Gallery.land) { phase = step }
            }
        }
    }
}

/// One screen in every state it can be in, not only on the good day.
private struct LiveFaces: View {
    private enum Face: String, CaseIterable {
        case good = "יום טוב", empty = "ריק", loading = "טעינה", error = "שגיאה", locked = "אין הרשאה", long = "שם ארוך"
    }

    @State private var face: Face = Live.staged ? .empty : .good
    @State private var seen: Set<String> = []

    var body: some View {
        VStack(spacing: 14) {
            WrapLayout(spacing: 7) {
                ForEach(Face.allCases, id: \.self) { option in
                    Button {
                        Juice.tap()
                        withAnimation(Gallery.land) { face = option; seen.insert(option.rawValue) }
                    } label: {
                        Text(option.rawValue).font(.footnote.weight(.heavy))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .foregroundStyle(face == option ? Juice.ink : Juice.paper)
                            .background(face == option ? Gallery.ochre : Juice.paper.opacity(seen.contains(option.rawValue) ? 0.28 : 0.13), in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }
            VStack(spacing: 10) {
                Text("החדרים להיום").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                screen.frame(maxWidth: .infinity, minHeight: 170)
            }
            .foregroundStyle(Juice.ink)
            .padding(16)
            .background(Juice.paper, in: .rect(cornerRadius: 26))
            .id(face)
            .transition(.scale(scale: 0.92).combined(with: .opacity))
            LiveNote(text: lesson, tint: Gallery.ochre)
        }
    }

    @ViewBuilder private var screen: some View {
        switch face {
        case .good:
            VStack(spacing: 8) { row("חדר 1", free: true); row("חדר 4", free: false); row("חדר 7", free: true) }
        case .empty:
            message("moon.zzz.fill", "אין חדרים פנויים היום", "להציג את מחר")
        case .loading:
            VStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { _ in RoundedRectangle(cornerRadius: 10).fill(Juice.ink.opacity(0.1)).frame(height: 40) }
                ProgressView()
            }
        case .error:
            message("wifi.exclamationmark", "לא הצלחנו לטעון את החדרים", "לנסות שוב")
        case .locked:
            message("lock.fill", "אין לך הרשאה ללוח הזה", "לבקש גישה")
        case .long:
            VStack(spacing: 8) { row("חדר הדיונים הגדול בקומה השנייה, ליד המטבחון", free: true); row("חדר 4", free: false) }
        }
    }

    private var lesson: String {
        switch face {
        case .good: "זה המסך שכולם מציירים. עבור על שאר המצבים, ובכל אחד שאל מה המשתמש יודע עכשיו."
        case .empty: "אם האפיון שותק, המפתח יציג רשימה ריקה, והמשתמש יחשוב שהמערכת תקועה. מצב ריק צריך לומר מה קורה ומה עושים."
        case .loading: "כמה זמן מותר לחכות, ומה רואים בינתיים? בלי תשובה, אנשים לוחצים פעמיים."
        case .error: "מה קרה, ומה אפשר לעשות עכשיו. ״שגיאה 500״ לא עוזר לאיש."
        case .locked: "מי מורשה לראות? זו שאלה של מוצר, לא של המפתח. וגם מי שאין לו הרשאה צריך דרך הלאה."
        case .long: "הנתונים האמיתיים תמיד ארוכים יותר מהדוגמה במוקאפ. שוברים שורה, מקצרים או חותכים?"
        }
    }

    private func row(_ name: String, free: Bool) -> some View {
        HStack {
            Text(name).font(.subheadline.weight(.semibold))
            Spacer(minLength: 8)
            Text(free ? "הזמן" : "תפוס").font(.caption.weight(.heavy)).foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(free ? Gallery.green : Color.gray, in: .capsule)
        }
        .padding(10)
        .background(.white, in: .rect(cornerRadius: 12))
    }

    private func message(_ icon: String, _ text: String, _ action: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 38)).foregroundStyle(Gallery.red)
            Text(text).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
            Text(action).font(.footnote.weight(.heavy)).foregroundStyle(.white).padding(.horizontal, 16).padding(.vertical, 9).background(Gallery.blue, in: .capsule)
        }
    }
}
