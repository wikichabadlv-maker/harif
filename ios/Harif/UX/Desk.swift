import SwiftUI

// MARK: The model

/// One thing on the desk. Its place is measured from the corner of what holds it.
struct DeskLayer: Identifiable, Equatable {
    enum Shape { case frame, rect, oval, text }

    var id: Int
    var name: String
    var shape: Shape
    var x: Double, y: Double, w: Double, h: Double
    var parent: Int?
    var fill = 0
    var text = ""
    var size = 16.0
    var right = true
    var auto = true
    var page = 1
    /// What it stands for in the story: title, time, place, bg, label.
    var role = ""

    static let paints: [Color] = [.white, Gallery.teal, Gallery.coral, Gallery.ochre, Color(hex: 0xD8E9E7), Color(hex: 0x22313A)]
    static let paintNames = ["לבן", "טורקיז", "אלמוג", "חרדל", "ערפל", "לילה"]

    /// A text box as tall as its lines, when the height follows the words.
    mutating func settle() {
        guard shape == .text, auto else { return }
        let font = UIFont.systemFont(ofSize: size, weight: size >= 22 ? .heavy : .medium)
        let box = (text as NSString).boundingRect(with: CGSize(width: w, height: 2000), options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                  attributes: [.font: font], context: nil)
        // Even numbers, so that a half is always whole.
        h = max(20, (ceil(box.height / 2) * 2))
    }
}

/// The whole table, as it can be undone.
struct DeskBoard: Equatable {
    var layers: [DeskLayer] = []
    var last = 0

    subscript(_ id: Int) -> DeskLayer? {
        get { layers.first { $0.id == id } }
        set { if let at = layers.firstIndex(where: { $0.id == id }), let newValue { layers[at] = newValue } }
    }

    func origin(_ id: Int) -> CGPoint {
        guard let layer = self[id] else { return .zero }
        guard let parent = layer.parent else { return CGPoint(x: layer.x, y: layer.y) }
        let base = origin(parent)
        return CGPoint(x: base.x + layer.x, y: base.y + layer.y)
    }

    func box(_ id: Int) -> CGRect {
        guard let layer = self[id] else { return .zero }
        return CGRect(origin: origin(id), size: CGSize(width: layer.w, height: layer.h))
    }

    func children(_ id: Int?) -> [DeskLayer] { layers.filter { $0.parent == id } }
    func inside(_ frame: Int, _ role: String) -> DeskLayer? { layers.first { $0.parent == frame && $0.role == role } }
    var frames: [DeskLayer] { layers.filter { $0.shape == .frame } }

    mutating func add(_ layer: DeskLayer) -> Int {
        last += 1
        var made = layer
        made.id = last
        made.settle()
        layers.append(made)
        return last
    }

    /// Moves into a frame, or out to the table, without moving on the screen.
    mutating func nest(_ id: Int, in frame: Int?) {
        guard var layer = self[id], layer.parent != frame, id != frame else { return }
        let here = origin(id), base = frame.map(origin) ?? .zero
        layer.parent = frame
        layer.x = (here.x - base.x).rounded(); layer.y = (here.y - base.y).rounded()
        self[id] = layer
    }

    mutating func remove(_ id: Int) {
        for child in children(id) { remove(child.id) }
        layers.removeAll { $0.id == id }
    }

    mutating func copy(_ id: Int, name: String) -> Int? {
        guard let layer = self[id] else { return nil }
        var twin = layer
        twin.name = name; twin.x += layer.w + 60
        let made = add(twin)
        for child in children(id) { var small = child; small.parent = made; _ = add(small) }
        return made
    }
}

// MARK: The step

/// A small table that works like the real tool: a canvas, tools, layers and
/// properties. Missions are judged by what is true on the table, never by the
/// way it was reached.
struct DeskStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var board: DeskBoard
    @State private var past: [DeskBoard] = []
    @State private var chosen: Set<Int> = []
    @State private var many = false
    @State private var tool = Tool.select
    @State private var zoom = 0.5
    @State private var pan = CGSize(width: 20, height: 20)
    @State private var page = 1
    @State private var panel = 0
    @State private var done: Set<String> = []
    @State private var praise: String?
    @State private var naming: Int?
    @State private var newName = ""
    @State private var drag: Drag?
    @State private var guides: (x: Double?, y: Double?) = (nil, nil)
    @State private var fromList = false
    @State private var fitted = false
    /// The whole board is in view and he has not moved it, so it may follow the size of the table.
    @State private var snug = true
    @State private var wandered = false
    @State private var pulled = false
    @State private var photo: Photo?
    @State private var view = CGSize(width: 360, height: 320)
    @State private var pinch: Double?
    @State private var hint = false

    enum Tool { case select, frame, rect }

    private struct Drag {
        enum Way { case move, draw, size, pan }
        var way: Way
        var board: DeskBoard
        var pan: CGSize
        var fresh: Int?
    }

    struct Photo {
        var image: UIImage
        var label: String
        var size: CGSize
        var scale: Int
    }

    init(step: Chapter.Step, next: @escaping () -> Void) {
        self.step = step
        self.next = next
        _board = State(initialValue: DeskStart.board(step.start ?? ""))
    }

    private var tasks: [Chapter.Item] { step.items ?? [] }
    private var free: Bool { step.start == "messy" }
    private var ended: Bool { done.count >= tasks.count }
    private var now: Chapter.Item? { tasks.first { !done.contains($0.id ?? "") } }
    private var one: DeskLayer? { chosen.count == 1 ? chosen.first.flatMap { board[$0] } : nil }

    var body: some View {
        VStack(spacing: 10) {
            mission.padding(.horizontal, 14)
            canvas
            bottom
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if ended { CourseButton(title: "הלאה", action: next).background(Gallery.paper) }
        }
        .overlay { if ended, !still { Confetti() } }
        .alert("שם לשכבה", isPresented: Binding(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
            TextField("לפי מה שהיא עושה", text: $newName)
            Button("שמירה") { rename(newName) }
            Button("ביטול", role: .cancel) { naming = nil }
        }
        .onAppear(perform: open)
    }

    // MARK: Mission

    private var mission: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(tasks.indices, id: \.self) { index in
                    let ok = done.contains(tasks[index].id ?? "")
                    Image(systemName: ok ? "checkmark.circle.fill" : "circle.dotted")
                        .font(.headline).foregroundStyle(ok ? Gallery.green : Gallery.quiet.opacity(0.7))
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.bounce, value: ok)
                }
                Spacer(minLength: 0)
                Text(step.title ?? "").font(.caption.weight(.heavy)).foregroundStyle(Gallery.courseWords).lineLimit(1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("הושלמו \(done.count) מתוך \(tasks.count) משימות")
            if ended {
                Text("הכול עובד. גם מבפנים.").font(.headline)
                if let praise { Text(praise).font(.footnote).foregroundStyle(Gallery.quiet) }
            } else if free {
                ForEach(tasks.indices, id: \.self) { index in
                    let ok = done.contains(tasks[index].id ?? "")
                    Text(tasks[index].t).font(.footnote.weight(.semibold)).strikethrough(ok).foregroundStyle(ok ? Gallery.quiet : Gallery.ink).lineLimit(1).minimumScaleFactor(0.8)
                }
            } else if let now {
                Text(now.t).font(.headline).fixedSize(horizontal: false, vertical: true)
                    .id(now.id).transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                Text(praise ?? (hint ? (now.why ?? "") : (done.isEmpty ? step.text ?? "" : " "))).font(.footnote).foregroundStyle(praise == nil ? Gallery.quiet : Gallery.green)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
        .contentShape(.rect)
        .onTapGesture { withAnimation { hint.toggle(); praise = nil } }
        .animation(still ? nil : Gallery.land, value: done)
    }

    // MARK: Canvas

    private var canvas: some View {
        GeometryReader { box in
            ZStack(alignment: .topLeading) {
                Color(hex: 0x1E3B42)
                Dots(zoom: zoom, pan: pan).fill(.white.opacity(0.16)).allowsHitTesting(false)
                ZStack(alignment: .topLeading) {
                    ForEach(board.children(nil).filter { $0.page == page }) { layer in piece(layer) }
                }
                .scaleEffect(zoom, anchor: .topLeading)
                .offset(pan)
                marks
                if page == 2, board.layers.allSatisfy({ $0.page != 2 }) {
                    Text("עמוד 2 ריק. שום דבר לא נמחק.").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 4).onChanged(move).onEnded { _ in drop() })
            .simultaneousGesture(SpatialTapGesture().onEnded { tap($0.location) })
            .simultaneousGesture(MagnifyGesture().onChanged { value in
                if pinch == nil { pinch = zoom }
                magnify(to: (pinch ?? zoom) * value.magnification, around: value.startLocation)
            }.onEnded { _ in pinch = nil; judge() })
            .onAppear { view = box.size; if past.isEmpty { fit(nil, animated: false) } }
            .onChange(of: box.size) { view = box.size; if snug { fit(nil, animated: false) } }
        }
        .environment(\.layoutDirection, .leftToRight)
        .overlay(alignment: .topTrailing) { if let photo { polaroid(photo) } }
        .overlay(alignment: .bottom) { tools }
        .clipShape(.rect(cornerRadius: 24))
        .padding(.horizontal, 10)
        .frame(minHeight: 250)
        .accessibilityLabel("משטח העבודה. אפשר לבחור ולשנות גם מרשימת השכבות ומהעיצוב.")
    }

    private func piece(_ layer: DeskLayer) -> AnyView {
        let body: AnyView
        switch layer.shape {
        case .frame:
            body = AnyView(ZStack(alignment: .topLeading) {
                Rectangle().fill(DeskLayer.paints[layer.fill])
                ForEach(board.children(layer.id)) { piece($0) }
            }
            .frame(width: layer.w, height: layer.h, alignment: .topLeading)
            .clipped()
            .shadow(color: .black.opacity(0.35), radius: 16, y: 10)
            .overlay(alignment: .topLeading) {
                Text(layer.name).font(.system(size: 13 / max(0.4, zoom), weight: .semibold)).foregroundStyle(.white.opacity(0.75)).fixedSize()
                    .offset(y: -20 / max(0.4, zoom))
            })
        case .rect: body = AnyView(RoundedRectangle(cornerRadius: 12).fill(DeskLayer.paints[layer.fill]).frame(width: layer.w, height: layer.h))
        case .oval: body = AnyView(Ellipse().fill(DeskLayer.paints[layer.fill]).frame(width: layer.w, height: layer.h))
        case .text:
            body = AnyView(Text(layer.text).font(.system(size: layer.size, weight: layer.size >= 22 ? .heavy : .medium))
                .foregroundStyle(layer.fill != 0 && (bare(layer) || onButton(layer)) ? .white : DeskLayer.paints[layer.fill])
                .multilineTextAlignment(layer.right ? .leading : .center)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(width: layer.w, height: layer.h, alignment: layer.right ? .topTrailing : .top)
                .clipped())
        }
        return AnyView(body.offset(x: layer.x, y: layer.y))
    }

    /// The words of a button turn light once its dark background is under them.
    private func onButton(_ layer: DeskLayer) -> Bool {
        guard layer.role == "label", layer.fill == 5 else { return false }
        let box = board.box(layer.id)
        return board.layers.contains { $0.role == "bg" && [1, 5].contains($0.fill) && board.box($0.id).contains(CGPoint(x: box.midX, y: box.midY)) }
    }

    /// Loose words on the bare table are light. Over a frame they stay dark, even when they are not inside it.
    private func bare(_ layer: DeskLayer) -> Bool {
        guard layer.parent == nil else { return false }
        let middle = CGPoint(x: layer.x + layer.w / 2, y: layer.y + layer.h / 2)
        return !board.children(nil).contains { $0.shape == .frame && $0.page == layer.page && board.box($0.id).contains(middle) }
    }

    /// What is chosen, and the lines that light up when things meet.
    private var marks: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(chosen), id: \.self) { id in
                if let layer = board[id], layer.page == page {
                    let box = screen(board.box(id))
                    ZStack(alignment: .bottomTrailing) {
                        Rectangle().strokeBorder(Gallery.ochre, lineWidth: 2)
                        if chosen.count == 1 {
                            Circle().fill(.white).overlay { Circle().strokeBorder(Gallery.ochre, lineWidth: 3) }.frame(width: 16, height: 16).offset(x: 8, y: 8)
                        }
                    }
                    .frame(width: max(4, box.width), height: max(4, box.height))
                    .overlay(alignment: .bottom) {
                        Text("\(Int(layer.w)) × \(Int(layer.h))").font(.caption2.weight(.bold).monospacedDigit()).foregroundStyle(Juice.ink)
                            .padding(.horizontal, 7).padding(.vertical, 3).background(Gallery.ochre, in: .capsule).fixedSize().offset(y: 24)
                    }
                    .offset(x: box.minX, y: box.minY)
                }
            }
            if let x = guides.x { Rectangle().fill(Gallery.coral).frame(width: 1.5).offset(x: x * zoom + pan.width) }
            if let y = guides.y { Rectangle().fill(Gallery.coral).frame(height: 1.5).offset(y: y * zoom + pan.height) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var tools: some View {
        HStack(spacing: 2) {
            toolButton(.select, "cursorarrow", "בחירה")
            toolButton(.frame, "number", "מסגרת")
            toolButton(.rect, "rectangle.fill", "מלבן")
            Divider().frame(height: 24).padding(.horizontal, 3)
            small("arrow.uturn.backward", "ביטול צעד", on: !past.isEmpty, undo)
            small("minus.magnifyingglass", "להתרחק") { magnify(to: zoom / 1.35, around: CGPoint(x: view.width / 2, y: view.height / 2), slow: true) }
            Text("\(Int((zoom * 100).rounded()))%").font(.caption.weight(.heavy).monospacedDigit()).frame(width: 46).contentTransition(.numericText())
            small("plus.magnifyingglass", "להתקרב") { magnify(to: zoom * 1.35, around: CGPoint(x: view.width / 2, y: view.height / 2), slow: true) }
            small("scope", "זום לבחירה", on: !chosen.isEmpty) { fit(chosen, animated: true); fitted = true; judge() }
        }
        .foregroundStyle(Gallery.ink)
        .padding(5)
        .glassEffect(.regular, in: .capsule)
        .padding(.bottom, 10)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func toolButton(_ kind: Tool, _ symbol: String, _ label: String) -> some View {
        Button { Juice.tap(); withAnimation(Gallery.snap) { tool = kind } } label: {
            Image(systemName: symbol).font(.subheadline.weight(.bold)).frame(width: 38, height: 38)
                .foregroundStyle(tool == kind ? .white : Gallery.ink)
                .background(tool == kind ? Gallery.course : .clear, in: .circle)
        }
        .buttonStyle(Press()).accessibilityLabel(label).accessibilityAddTraits(tool == kind ? .isSelected : [])
    }

    private func small(_ symbol: String, _ label: String, on: Bool = true, _ act: @escaping () -> Void) -> some View {
        Button { Juice.tap(); act() } label: { Image(systemName: symbol).font(.subheadline.weight(.bold)).frame(width: 34, height: 38).contentShape(.rect) }
            .buttonStyle(Press()).disabled(!on).opacity(on ? 1 : 0.35).accessibilityLabel(label)
    }

    private func polaroid(_ photo: Photo) -> some View {
        VStack(spacing: 4) {
            Image(uiImage: photo.image).resizable().scaledToFit().frame(width: 74)
            Text("PNG \(photo.scale)x").font(.caption2.weight(.heavy))
            Text("\(Int(photo.size.width)) × \(Int(photo.size.height))").font(.caption2.monospacedDigit())
        }
        .foregroundStyle(Juice.ink)
        .padding(7).padding(.bottom, 3)
        .background(.white, in: .rect(cornerRadius: 6))
        .shadow(color: .black.opacity(0.4), radius: 8, y: 5)
        .rotationEffect(.degrees(5))
        .padding(12)
        .transition(still ? .opacity : .scale(scale: 1.9).combined(with: .opacity))
        .accessibilityLabel("התמונה שייצאת, \(Int(photo.size.width)) על \(Int(photo.size.height)). על הכפתור בה כתוב: \(photo.label)")
    }

    // MARK: Panels

    private var bottom: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { index in
                    Button { Juice.tap(); withAnimation(Gallery.snap) { panel = index } } label: {
                        Label(index == 0 ? "שכבות" : "עיצוב", systemImage: index == 0 ? "square.3.layers.3d" : "slider.horizontal.3")
                            .font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(panel == index ? .white : Gallery.ink)
                            .background(panel == index ? Gallery.course : Gallery.raised, in: .capsule)
                    }
                    .buttonStyle(Press()).accessibilityAddTraits(panel == index ? .isSelected : [])
                }
            }
            .padding(.horizontal, 14)
            ScrollView {
                Group { if panel == 0 { list } else { design } }
                    .padding(.horizontal, 14).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .frame(height: 268)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                ForEach(1...2, id: \.self) { number in
                    Button {
                        Juice.tap()
                        withAnimation(Gallery.snap) { page = number; chosen = [] }
                        if number == 2 { wandered = true }
                        judge()
                    } label: {
                        Text("עמוד \(number)").font(.caption.weight(.bold)).padding(.horizontal, 12).frame(minHeight: 34)
                            .background(page == number ? Gallery.ochre.opacity(0.45) : .clear, in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button { Juice.tap(); withAnimation(Gallery.snap) { many.toggle() } } label: {
                    Label("כמה יחד", systemImage: many ? "checkmark.circle.fill" : "circle").font(.caption.weight(.bold)).frame(minHeight: 34)
                }
                .buttonStyle(.plain).accessibilityHint("בחירה של כמה שכבות, כמו Shift במחשב")
            }
            ForEach(board.children(nil).filter { $0.page == page }.reversed()) { layer in
                row(layer, depth: 0)
                ForEach(board.children(layer.id).reversed()) { row($0, depth: 1) }
            }
            if board.layers.allSatisfy({ $0.page != page }) { Text("אין כאן שכבות.").font(.footnote).foregroundStyle(Gallery.quiet).padding(10) }
        }
    }

    private func row(_ layer: DeskLayer, depth: Int) -> some View {
        let on = chosen.contains(layer.id)
        let symbol: String = switch layer.shape { case .frame: "number"; case .rect: "rectangle"; case .oval: "circle"; case .text: "textformat" }
        return HStack(spacing: 10) {
            Image(systemName: symbol).font(.footnote.weight(.bold)).foregroundStyle(on ? .white : Gallery.quiet).frame(width: 20)
            Text(layer.name).font(.subheadline.weight(on ? .bold : .medium)).lineLimit(1)
            Spacer(minLength: 0)
            if on, !many {
                rowButton("pencil", "שינוי שם") { newName = layer.name.hasPrefix("Rect") || layer.name.hasPrefix("Text") || layer.name.hasPrefix("Frame") ? "" : layer.name; naming = layer.id }
                if layer.shape != .frame {
                    if layer.parent == nil {
                        if let frame = host(layer) { rowButton("arrow.down.right.square", "להכניס למסגרת") { commit { $0.nest(layer.id, in: frame) }; Sound.play(.snap) } }
                    } else {
                        rowButton("arrow.up.left.square", "להוציא מהמסגרת") { commit { $0.nest(layer.id, in: nil) } }
                    }
                }
            }
        }
        .foregroundStyle(on ? .white : Gallery.ink)
        .padding(.leading, 10 + CGFloat(depth) * 22).padding(.trailing, 4)
        .frame(minHeight: 42)
        .background(on ? Gallery.course : (depth == 0 ? Gallery.raised : Gallery.raised.opacity(0.6)), in: .rect(cornerRadius: 12))
        .contentShape(.rect)
        .onTapGesture { choose(layer.id); fromList = true; judge() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func rowButton(_ symbol: String, _ label: String, _ act: @escaping () -> Void) -> some View {
        Button { Juice.tap(); act() } label: { Image(systemName: symbol).font(.headline).frame(width: 42, height: 42).contentShape(.rect) }
            .buttonStyle(Press()).accessibilityLabel(label)
    }

    /// The frame a loose layer lies over, or the only one there is.
    private func host(_ layer: DeskLayer) -> Int? {
        let frames = board.frames.filter { $0.page == layer.page }
        let box = board.box(layer.id)
        return (frames.first { board.box($0.id).intersects(box) } ?? (frames.count == 1 ? frames.first : nil))?.id
    }

    @ViewBuilder
    private var design: some View {
        if let layer = one {
            VStack(alignment: .leading, spacing: 12) {
                Text(layer.name).font(.headline)
                HStack(spacing: 8) { number("X", layer.x) { $0.x = $1 }; number("Y", layer.y) { $0.y = $1 } }
                HStack(spacing: 8) { number("W", layer.w) { $0.w = max(8, $1) }; number("H", layer.h) { $0.h = max(8, $1); $0.auto = false } }
                if layer.shape == .text { words(layer) }
                HStack(spacing: 8) {
                    ForEach(DeskLayer.paints.indices, id: \.self) { paint in
                        Button { Juice.tap(); change { $0.fill = paint } } label: {
                            Circle().fill(DeskLayer.paints[paint]).frame(width: 34, height: 34)
                                .overlay { Circle().strokeBorder(layer.fill == paint ? Gallery.ink : Gallery.quiet.opacity(0.4), lineWidth: layer.fill == paint ? 3 : 1) }
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(Press()).accessibilityLabel("צבע \(DeskLayer.paintNames[paint])")
                    }
                }
                HStack(spacing: 8) {
                    if layer.shape == .frame {
                        chip("שכפול", "plus.square.on.square") { duplicate(layer) }
                        chip("ייצוא 1x", "square.and.arrow.up") { export(layer, 1) }
                        chip("2x", "square.and.arrow.up") { export(layer, 2) }
                    }
                    chip("מחיקה", "trash") { commit { $0.remove(layer.id) }; chosen = [] }
                }
            }
        } else if chosen.count > 1 {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(chosen.count) שכבות בחורות").font(.headline)
                Text("גרור אותן יחד על המשטח, או הזז כאן.").font(.footnote).foregroundStyle(Gallery.quiet)
                HStack(spacing: 8) {
                    chip("למעלה", "arrow.up") { nudge(-4) }
                    chip("למטה", "arrow.down") { nudge(4) }
                    chip("מרכוז זו על זו", "square.on.square.squareshape.controlhandles") { centre() }
                }
                .buttonRepeatBehavior(.enabled)
            }
        } else {
            VStack(spacing: 8) {
                Image(systemName: "hand.tap.fill").font(.title2).foregroundStyle(Gallery.quiet)
                Text("המאפיינים מדברים על מה שבחור. כרגע לא בחור כלום.").font(.footnote).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.top, 34)
        }
    }

    private func words(_ layer: DeskLayer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("טקסט", text: Binding(get: { board[layer.id]?.text ?? "" }, set: { value in change(quiet: true) { $0.text = value; $0.settle() } }))
                .font(.subheadline).padding(.horizontal, 12).frame(minHeight: 42).background(Gallery.raised, in: .rect(cornerRadius: 12))
            HStack(spacing: 8) {
                if layer.role == "place", step.start == "change" { chip("הכתובת הארוכה", "text.badge.plus") { change { $0.text = DeskStart.long; $0.settle() } } }
                if layer.role == "label", step.start == "change" { chip("\"שמירת מקום\"", "character.cursor.ibeam") { change { $0.text = "שמירת מקום"; $0.settle() } } }
                chip("אות", "textformat.size.larger") { change { $0.size = min(40, $0.size + 2); $0.settle() } }
                chip("אות", "textformat.size.smaller") { change { $0.size = max(10, $0.size - 2); $0.settle() } }
                chip(layer.right ? "לאמצע" : "לימין", layer.right ? "text.aligncenter" : "text.alignright") { change { $0.right.toggle() } }
            }
            if !layer.auto { chip("גובה אוטומטי", "arrow.up.and.down.text.horizontal") { change { $0.auto = true; $0.settle() } } }
        }
    }

    private func number(_ name: String, _ value: Double, _ set: @escaping (inout DeskLayer, Double) -> Void) -> some View {
        HStack(spacing: 0) {
            Button { Juice.tap(.soft); change { set(&$0, value - 2) } } label: { Image(systemName: "minus").frame(width: 38, height: 42).contentShape(.rect) }.accessibilityLabel("\(name) פחות")
            Text("\(name) \(Int(value.rounded()))").font(.subheadline.weight(.bold).monospacedDigit()).frame(maxWidth: .infinity).contentTransition(.numericText())
            Button { Juice.tap(.soft); change { set(&$0, value + 2) } } label: { Image(systemName: "plus").frame(width: 38, height: 42).contentShape(.rect) }.accessibilityLabel("\(name) יותר")
        }
        .font(.footnote.weight(.bold))
        .buttonStyle(.plain).buttonRepeatBehavior(.enabled)
        .background(Gallery.raised, in: .rect(cornerRadius: 12))
        .environment(\.layoutDirection, .leftToRight)
    }

    private func chip(_ title: String, _ symbol: String, _ act: @escaping () -> Void) -> some View {
        Button { Juice.tap(); act() } label: {
            Label(title, systemImage: symbol).font(.caption.weight(.bold)).lineLimit(1).fixedSize().padding(.horizontal, 11).frame(minHeight: 40)
                .background(Gallery.raised, in: .capsule)
        }
        .buttonStyle(Press())
    }

    // MARK: Hands

    private func screen(_ box: CGRect) -> CGRect {
        CGRect(x: box.minX * zoom + pan.width, y: box.minY * zoom + pan.height, width: box.width * zoom, height: box.height * zoom)
    }

    private func place(_ point: CGPoint) -> CGPoint { CGPoint(x: (point.x - pan.width) / zoom, y: (point.y - pan.height) / zoom) }

    private func top(at point: CGPoint) -> Int? {
        let spot = place(point), slack = 6 / zoom
        let here = board.layers.filter { $0.page == page && board.box($0.id).insetBy(dx: -slack, dy: -slack).contains(spot) }
        return (here.last { $0.shape != .frame } ?? here.last)?.id
    }

    private func choose(_ id: Int?) {
        Juice.tap(.soft)
        withAnimation(still ? nil : Gallery.snap) {
            guard let id else { chosen = []; return }
            if many { if chosen.contains(id) { chosen.remove(id) } else { chosen.insert(id) } } else { chosen = [id] }
        }
    }

    private func tap(_ point: CGPoint) {
        if tool == .frame {
            // A tap gives the ready size of a phone screen.
            let edge = board.children(nil).filter { $0.page == page }.map { board.box($0.id).maxX + 60 }.max() ?? 0
            create(DeskLayer(id: 0, name: "Frame", shape: .frame, x: edge, y: 0, w: 360, h: 640, page: page))
            fit(nil, animated: true)
        } else if tool == .rect {
            let spot = place(point)
            create(DeskLayer(id: 0, name: "Rectangle", shape: .rect, x: (spot.x - 60).rounded(), y: (spot.y - 24).rounded(), w: 120, h: 48, fill: 1, page: page))
        } else {
            choose(top(at: point)); fromList = false
        }
        judge()
    }

    /// New shapes go under the words of the frame they were drawn in, so a background never hides its text.
    private func create(_ layer: DeskLayer) {
        remember()
        var made = layer
        made.name += " \(board.last + 1)"
        withAnimation(still ? nil : Gallery.land) {
            let id = board.add(made)
            if made.shape == .rect { settleIn(id) }
            // The first frame goes under what is already on the table, so that things dragged over it stay in sight.
            if made.shape == .frame, board.frames.count == 1, let at = board.layers.firstIndex(where: { $0.id == id }) { board.layers.insert(board.layers.remove(at: at), at: 0) }
            chosen = [id]; tool = .select; panel = 1
        }
        Sound.play(.snap)
    }

    private func settleIn(_ id: Int) {
        let box = board.box(id)
        guard let frame = board.frames.first(where: { $0.page == page && $0.id != id && board.box($0.id).contains(CGPoint(x: box.midX, y: box.midY)) }) else { return }
        board.nest(id, in: frame.id)
        if board.inside(frame.id, "bg") == nil { board[id]?.role = "bg" }
        guard let from = board.layers.firstIndex(where: { $0.id == id }), let to = board.layers.firstIndex(where: { $0.parent == frame.id && $0.shape == .text }), to < from else { return }
        let layer = board.layers.remove(at: from)
        board.layers.insert(layer, at: to)
    }

    private func move(_ value: DragGesture.Value) {
        if drag == nil {
            var way = Drag.Way.pan
            var fresh: Int?
            if tool != .select {
                way = .draw
                let spot = place(value.startLocation), frame = tool == .frame
                past.append(board)
                fresh = board.add(DeskLayer(id: 0, name: "\(frame ? "Frame" : "Rectangle") \(board.last + 1)", shape: frame ? .frame : .rect, x: spot.x.rounded(), y: spot.y.rounded(), w: 2, h: 2, fill: frame ? 0 : 1, page: page))
                chosen = fresh.map { [$0] } ?? []
            } else if let one, screenCorner(one.id).distance(to: value.startLocation) < 26 {
                way = .size; past.append(board)
            } else if let hit = top(at: value.startLocation) {
                way = .move; past.append(board); fromList = false
                if !chosen.contains(hit) { if many { chosen.insert(hit) } else { chosen = [hit] } }
            }
            drag = Drag(way: way, board: board, pan: pan, fresh: fresh)
        }
        guard let drag else { return }
        let dx = value.translation.width / zoom, dy = value.translation.height / zoom
        switch drag.way {
        case .pan: snug = false; pan = CGSize(width: drag.pan.width + value.translation.width, height: drag.pan.height + value.translation.height)
        case .draw:
            guard let id = drag.fresh, var layer = drag.board[id] else { return }
            let x = layer.x, y = layer.y
            layer.x = min(x, (x + dx).rounded()); layer.y = min(y, (y + dy).rounded())
            layer.w = max(2, (abs(dx) / 2).rounded() * 2); layer.h = max(2, (abs(dy) / 2).rounded() * 2)
            board[id] = layer
        case .size:
            guard let id = chosen.first, var layer = drag.board[id] else { return }
            layer.w = max(8, ((layer.w + dx) / 2).rounded() * 2); layer.h = max(8, ((layer.h + dy) / 2).rounded() * 2)
            if layer.shape == .text { layer.settle() }
            board[id] = layer
        case .move: shift(drag.board, dx, dy)
        }
    }

    private func screenCorner(_ id: Int) -> CGPoint {
        let box = screen(board.box(id))
        return CGPoint(x: box.maxX, y: box.maxY)
    }

    /// Moves what is chosen. Alone, it is drawn to the middle of its frame and of its neighbours.
    private func shift(_ start: DeskBoard, _ dx: Double, _ dy: Double) {
        let roots = chosen.filter { id in start[id]?.parent.map { !chosen.contains($0) } ?? true }
        var next = start
        for id in roots { if var layer = start[id] { layer.x = (layer.x + dx).rounded(); layer.y = (layer.y + dy).rounded(); next[id] = layer } }
        var lines: (x: Double?, y: Double?) = (nil, nil)
        if roots.count == 1, let id = roots.first, let layer = next[id], layer.shape != .frame {
            let box = next.box(id), pull = 5 / zoom
            var others = next.layers.filter { $0.parent == layer.parent && $0.id != id && $0.page == layer.page && $0.shape != .frame }.map { next.box($0.id) }
            if let parent = layer.parent { others.append(next.box(parent)) }
            if let near = others.min(by: { abs($0.midX - box.midX) < abs($1.midX - box.midX) }), abs(near.midX - box.midX) < pull { next[id]?.x += near.midX - box.midX; lines.x = near.midX }
            if let near = others.dropLast(layer.parent == nil ? 0 : 1).min(by: { abs($0.midY - box.midY) < abs($1.midY - box.midY) }), abs(near.midY - box.midY) < pull { next[id]?.y += near.midY - box.midY; lines.y = near.midY }
        }
        if (lines.x != nil && guides.x == nil) || (lines.y != nil && guides.y == nil) { Juice.tap(.rigid) }
        guides = lines
        board = next
        if chosen.count == 1, let id = chosen.first, board[id]?.shape == .frame, abs(dx) + abs(dy) > 24 { pulled = true }
    }

    private func drop() {
        defer { drag = nil; guides = (nil, nil); judge() }
        guard let drag else { return }
        if drag.way == .draw, let id = drag.fresh {
            tool = .select; panel = 1
            if board[id]?.shape == .rect { settleIn(id) }
            // A new frame takes in the loose things that lie wholly inside it, and goes under the rest.
            if board[id]?.shape == .frame {
                for layer in board.children(nil) where layer.page == page && layer.shape != .frame && board.box(id).contains(board.box(layer.id)) { board.nest(layer.id, in: id) }
                if let at = board.layers.firstIndex(where: { $0.id == id }) { let made = board.layers.remove(at: at); board.layers.insert(made, at: 0) }
            }
            Sound.play(.snap)
        }
        if drag.way == .move {
            for id in chosen {
                guard let layer = board[id], layer.shape != .frame, layer.parent == nil else { continue }
                let box = board.box(id)
                if let frame = board.frames.first(where: { $0.page == page && board.box($0.id).contains(CGPoint(x: box.midX, y: box.midY)) }) {
                    withAnimation(still ? nil : Gallery.snap) { board.nest(id, in: frame.id) }
                    Juice.tap(.medium); Sound.play(.snap)
                }
            }
        }
    }

    private func magnify(to value: Double, around point: CGPoint, slow: Bool = false) {
        let goal = min(3, max(0.12, value)), spot = place(point)
        snug = false
        withAnimation(slow && !still ? Gallery.snap : nil) {
            zoom = goal
            pan = CGSize(width: point.x - spot.x * goal, height: point.y - spot.y * goal)
        }
        if slow { judge() }
    }

    private func fit(_ ids: Set<Int>?, animated: Bool) {
        snug = ids == nil
        let wanted = ids.map(Array.init) ?? board.layers.filter { $0.page == page && $0.parent == nil }.map(\.id)
        guard var all = wanted.first.map(board.box) else { zoom = 0.6; return }
        for id in wanted { all = all.union(board.box(id)) }
        // Room for the tools below and the name above.
        let width = view.width - 50, height = view.height - 116
        let goal = min(2, max(0.12, min(width / max(20, all.width), height / max(20, all.height))))
        withAnimation(animated && !still ? .spring(response: 0.6, dampingFraction: 0.82) : nil) {
            zoom = goal
            pan = CGSize(width: view.width / 2 - all.midX * goal, height: 38 + height / 2 - all.midY * goal)
        }
    }

    // MARK: Changes

    private func remember() { past.append(board); if past.count > 60 { past.removeFirst() } }

    private func commit(_ edit: (inout DeskBoard) -> Void) {
        remember()
        withAnimation(still ? nil : Gallery.land) { edit(&board) }
        judge()
    }

    private func change(quiet: Bool = false, _ edit: (inout DeskLayer) -> Void) {
        guard let id = chosen.first, var layer = board[id] else { return }
        if !quiet { remember() }
        edit(&layer)
        withAnimation(still || quiet ? nil : Gallery.snap) { board[id] = layer }
        judge()
    }

    private func undo() {
        guard let last = past.popLast() else { return }
        withAnimation(still ? nil : Gallery.land) { board = last; chosen = chosen.filter { last[$0] != nil } }
        Sound.play(.slide)
        judge()
    }

    private func rename(_ name: String) {
        let clean = name.trimmingCharacters(in: .whitespaces)
        if let naming, !clean.isEmpty { commit { $0[naming]?.name = clean } }
        naming = nil
        judge()
    }

    private func nudge(_ dy: Double) {
        remember()
        withAnimation(still ? nil : Gallery.snap) { shift(board, 0, dy) }
        guides = (nil, nil)
        judge()
    }

    /// The smaller is set in the middle of the larger, both ways.
    private func centre() {
        let all = chosen.compactMap { board[$0] }.sorted { $0.w * $0.h > $1.w * $1.h }
        guard let big = all.first else { return }
        let goal = board.box(big.id)
        commit { board in
            for layer in all.dropFirst() where layer.parent != big.id {
                let box = board.box(layer.id)
                board[layer.id]?.x += goal.midX - box.midX; board[layer.id]?.y += goal.midY - box.midY
            }
        }
        Sound.play(.snap)
    }

    private func duplicate(_ layer: DeskLayer) {
        remember()
        var made: Int?
        withAnimation(still ? nil : Gallery.land) { made = board.copy(layer.id, name: "\(layer.name), עותק") }
        guard let made else { return }
        chosen = [made]; Sound.play(.power)
        fit(nil, animated: true)
        newName = "\(layer.name.hasPrefix("Frame") ? "כרטיס" : layer.name), מעודכן"; naming = made
    }

    @MainActor
    private func export(_ layer: DeskLayer, _ scale: Int) {
        var flat = layer
        flat.x = 0; flat.y = 0
        let content = ZStack(alignment: .topLeading) {
            Rectangle().fill(DeskLayer.paints[flat.fill])
            ForEach(board.children(layer.id)) { piece($0) }
        }
        .frame(width: layer.w, height: layer.h, alignment: .topLeading).clipped()
        .environment(\.layoutDirection, .leftToRight)
        let press = ImageRenderer(content: content)
        press.scale = CGFloat(scale)
        guard let image = press.uiImage else { return }
        Sound.play(.snap); Juice.success()
        withAnimation(still ? nil : .spring(response: 0.45, dampingFraction: 0.6)) {
            photo = Photo(image: image, label: board.inside(layer.id, "label")?.text ?? "", size: CGSize(width: layer.w * Double(scale), height: layer.h * Double(scale)), scale: scale)
        }
        judge()
    }

    // MARK: Judging

    private func judge() {
        let open = free ? tasks : (now.map { [$0] } ?? [])
        for task in open {
            guard let id = task.id, !done.contains(id), holds(id) else { continue }
            Juice.success(); Sound.play(done.count + 1 == tasks.count ? .cheer : .coin)
            withAnimation(still ? nil : Gallery.land) { done.insert(id); praise = task.why; hint = false }
            prepare()
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(6))
                withAnimation { if praise == task.why, !ended { praise = nil } }
            }
        }
    }

    /// What the next mission needs before it begins.
    private func prepare() {
        fitted = false; pulled = false; fromList = false
        guard now?.id == "move", let frame = board.frames.first, let label = board.inside(frame.id, "label") else { return }
        // A colleague touched the file: one layer slipped out, and nothing looks different.
        board.nest(label.id, in: nil)
        chosen = []
    }

    private func gap(_ frame: Int, _ a: String, _ b: String) -> Double? {
        guard let a = board.inside(frame, a), let b = board.inside(frame, b) else { return nil }
        return b.y - (a.y + a.h)
    }

    private func grouped(_ frame: Int) -> Bool {
        let pair = gap(frame, "time", "place") ?? gap(frame, "place", "time") ?? 99
        let turned = pair < 0 ? (gap(frame, "place", "time") ?? 99) : pair
        guard (0...16).contains(turned), let time = board.inside(frame, "time"), let place = board.inside(frame, "place"),
              let action = board.inside(frame, "bg") ?? board.inside(frame, "label") else { return false }
        return action.y - max(time.y + time.h, place.y + place.h) >= 28
    }

    private func centred(_ frame: Int) -> Bool {
        guard let bg = board.inside(frame, "bg"), let label = board.inside(frame, "label") else { return false }
        let a = board.box(bg.id), b = board.box(label.id)
        return bg.h >= 32 && a.insetBy(dx: -1, dy: -1).contains(b) && abs(a.midY - b.midY) <= 1.5 && (abs(a.midX - b.midX) <= 3)
    }

    private var second: DeskLayer? { board.frames.count > 1 ? board.frames.last : nil }

    private func holds(_ id: String) -> Bool {
        let frame = board.frames.first
        switch id {
        case "tap": return !fromList && one?.shape == .rect
        case "layer": return fromList && one?.shape == .oval
        case "fill": return board.layers.contains { $0.shape == .oval && $0.fill != 2 }
        case "draw": return drag?.way != .draw && board.layers.contains { $0.shape == .rect && $0.name.hasPrefix("Rectangle") && $0.w > 10 && $0.h > 10 }
        case "rename": return board.layers.contains { $0.name.contains("רקע") || ($0.shape == .rect && !$0.name.hasPrefix("Rectangle")) }
        case "zoom": return zoom <= 0.505
        case "fit": return fitted
        case "page": return wandered && page == 1
        case "frame": return board.frames.contains { $0.w == 360 && $0.h == 640 }
        case "inside": return frame.map { f in ["title", "time", "place", "label"].allSatisfy { board.inside(f.id, $0) != nil } } ?? false
        case "near": return frame.map { grouped($0.id) } ?? false
        case "center": return board.frames.contains { centred($0.id) }
        case "move": return pulled && (frame.map { board.inside($0.id, "label") != nil } ?? false)
        case "dup": return naming == nil && second.map { $0.name != frame?.name && !$0.name.hasSuffix("עותק") } ?? false
        case "long": return second.flatMap { board.inside($0.id, "place") }.map { $0.text == DeskStart.long || $0.text.count > 40 } ?? false
        case "shift":
            guard let second, let bg = board.inside(second.id, "bg"), let label = board.inside(second.id, "label"), let under = gap(second.id, "place", "bg") else { return false }
            return under >= 12 && label.y >= bg.y && label.y + label.h <= bg.y + bg.h
        case "tall": return second.map { board.inside($0.id, "bg")?.h == 56 && centred($0.id) } ?? false
        case "png": return photo.map { $0.scale == 1 && $0.size == CGSize(width: 360, height: 640) } ?? false
        case "stale": return photo.map { shot in second.flatMap { board.inside($0.id, "label") }.map { $0.text != shot.label && $0.text.count > 2 } ?? false } ?? false
        case "names": return board.frames.contains { f in
            let all = board.children(f.id) + [f]
            return all.count >= 5 && all.allSatisfy { $0.name.range(of: "Rectangle|Text|Frame|Group", options: .regularExpression) == nil }
        }
        case "home": return board.layers.allSatisfy { $0.shape == .frame || $0.parent != nil }
        case "group": return board.frames.contains { grouped($0.id) }
        case "copy": return naming == nil && second.map { s in board.frames.allSatisfy { $0.id == s.id || $0.name != s.name } } ?? false
        default: return false
        }
    }

    private func open() {
        guard Stagehand.demo else { return }
        panel = UserDefaults.standard.integer(forKey: "panel")
        if step.start == "change", let frame = board.frames.first, let made = board.copy(frame.id, name: "כרטיס, מעודכן") {
            if var place = board.inside(made, "place") { place.text = DeskStart.long; place.settle(); board[place.id] = place }
            done = ["dup", "long"]; chosen = Set(["bg", "label"].compactMap { board.inside(made, $0)?.id })
            export(frame, 1)
        } else {
            chosen = Set([board.layers.last { $0.shape != .frame }?.id].compactMap { $0 })
        }
        Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); fit(nil, animated: false) }
    }
}

/// How each board looks when it is opened.
enum DeskStart {
    static let long = "האולם הגדול במרכז הקהילתי, קומה שנייה, כניסה מהחצר"

    static func board(_ name: String) -> DeskBoard {
        var board = DeskBoard()
        func text(_ role: String, _ words: String, _ title: String, x: Double = 24, y: Double, w: Double = 312, size: Double = 18, fill: Int = 5, right: Bool = true, in parent: Int?) {
            _ = board.add(DeskLayer(id: 0, name: title, shape: .text, x: x, y: y, w: w, h: 20, parent: parent, fill: fill, text: words, size: size, right: right, role: role))
        }
        switch name {
        case "tour":
            let frame = board.add(DeskLayer(id: 0, name: "מסך", shape: .frame, x: 0, y: 0, w: 360, h: 360))
            _ = board.add(DeskLayer(id: 0, name: "כרטיס", shape: .rect, x: 40, y: 50, w: 200, h: 130, parent: frame, fill: 1))
            _ = board.add(DeskLayer(id: 0, name: "שמש", shape: .oval, x: 200, y: 190, w: 110, h: 110, parent: frame, fill: 2))
        case "build":
            text("title", "סדנת קדרות", "כותרת", x: 0, y: 0, size: 30, in: nil)
            text("time", "יום ד׳, 18:30", "מועד", x: 0, y: 90, in: nil)
            text("place", "סטודיו כנרת", "מקום", x: 0, y: 180, in: nil)
            text("label", "הרשמה", "טקסט כפתור", x: 0, y: 270, right: false, in: nil)
        case "change":
            let frame = board.add(DeskLayer(id: 0, name: "כרטיס", shape: .frame, x: 0, y: 0, w: 360, h: 640))
            text("title", "סדנת קדרות", "כותרת", y: 200, size: 32, in: frame)
            text("time", "יום ד׳, 18:30", "מועד", y: 290, size: 20, in: frame)
            text("place", "סטודיו כנרת", "מקום", y: 322, size: 20, in: frame)
            _ = board.add(DeskLayer(id: 0, name: "רקע כפתור", shape: .rect, x: 24, y: 364, w: 312, h: 48, parent: frame, fill: 1, role: "bg"))
            text("label", "הרשמה", "טקסט כפתור", y: 376, size: 20, fill: 0, right: false, in: frame)
            if let label = board.inside(frame, "label") { board[label.id]?.y = 364 + ((48 - label.h) / 2).rounded() }
            _ = board.add(DeskLayer(id: 0, name: "תמונת הסדנה", shape: .oval, x: 120, y: 44, w: 120, h: 120, parent: frame, fill: 2))
        case "messy":
            let frame = board.add(DeskLayer(id: 0, name: "Frame 3", shape: .frame, x: 0, y: 0, w: 360, h: 640))
            _ = board.add(DeskLayer(id: 0, name: "Rectangle 12", shape: .rect, x: 24, y: 40, w: 312, h: 130, parent: frame, fill: 3))
            text("time", "מוצ״ש, 20:30", "Text 3", y: 270, in: frame)
            text("place", "החצר של מספר 9", "Text 5", y: 344, in: frame)
            _ = board.add(DeskLayer(id: 0, name: "Rectangle 7", shape: .rect, x: 24, y: 376, w: 312, h: 52, parent: frame, fill: 1, role: "bg"))
            text("label", "לשמור מקום", "Text 6", y: 380, fill: 0, right: false, in: frame)
            // It only looks as if it were inside.
            text("title", "ערב קולנוע בחצר", "Text 1", y: 196, size: 30, in: nil)
        default: break
        }
        return board
    }
}

private extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat { hypot(x - other.x, y - other.y) }
}

/// The dots of the table move and grow with it.
private struct Dots: Shape {
    var zoom: Double
    var pan: CGSize

    var animatableData: AnimatablePair<Double, CGSize.AnimatableData> {
        get { .init(zoom, pan.animatableData) }
        set { zoom = newValue.first; pan.animatableData = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        var gap = 40 * zoom
        while gap < 16 { gap *= 2 }
        return Path { path in
            for x in stride(from: pan.width.truncatingRemainder(dividingBy: gap), to: rect.width, by: gap) {
                for y in stride(from: pan.height.truncatingRemainder(dividingBy: gap), to: rect.height, by: gap) {
                    path.addEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
                }
            }
        }
    }
}
