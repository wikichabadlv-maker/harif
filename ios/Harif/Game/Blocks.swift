import SwiftUI

// MARK: Rules

/// A block puzzle, played for its own sake: drag shapes onto an eight by
/// eight board, fill a row or a column and it bursts. Nothing in it is a
/// quiz. Knowledge is its currency instead: now and then a wax seal lands
/// on the board, and whoever remembers what is behind it gets a blast that
/// clears its row and its column; and when the board is stuck, one good
/// recall buys the game back, where other games would show an advert.
struct BlockBoard: Equatable {
    static let side = 8

    enum Cell: Equatable {
        case empty
        case block(Int)
        /// A sealed memory: the id of its atom.
        case seal(String)
        /// A seal that was answered wrongly. It stays until a line takes it.
        case stone
    }

    struct Spot: Hashable {
        var row: Int
        var col: Int
    }

    var cells = Array(repeating: Cell.empty, count: BlockBoard.side * BlockBoard.side)

    subscript(row: Int, col: Int) -> Cell {
        get { cells[row * BlockBoard.side + col] }
        set { cells[row * BlockBoard.side + col] = newValue }
    }

    var empties: [Int] { cells.indices.filter { cells[$0] == .empty } }

    func fits(_ spots: [Spot], row: Int, col: Int) -> Bool {
        for spot in spots {
            let r = row + spot.row, c = col + spot.col
            guard r >= 0, c >= 0, r < BlockBoard.side, c < BlockBoard.side, self[r, c] == .empty else { return false }
        }
        return true
    }

    func fitsAnywhere(_ spots: [Spot]) -> Bool {
        for row in 0..<BlockBoard.side {
            for col in 0..<BlockBoard.side where fits(spots, row: row, col: col) { return true }
        }
        return false
    }

    mutating func place(_ spots: [Spot], row: Int, col: Int, color: Int) {
        for spot in spots { self[row + spot.row, col + spot.col] = .block(color) }
    }

    /// The indices of every cell that sits in a full row or a full column.
    func fullLines() -> (count: Int, cells: Set<Int>) {
        var count = 0
        var found = Set<Int>()
        for row in 0..<BlockBoard.side where (0..<BlockBoard.side).allSatisfy({ self[row, $0] != .empty }) {
            count += 1
            for col in 0..<BlockBoard.side { found.insert(row * BlockBoard.side + col) }
        }
        for col in 0..<BlockBoard.side where (0..<BlockBoard.side).allSatisfy({ self[$0, col] != .empty }) {
            count += 1
            for row in 0..<BlockBoard.side { found.insert(row * BlockBoard.side + col) }
        }
        return (count, found)
    }

    /// The row and the column through one cell: what a broken seal blasts.
    func cross(through index: Int) -> Set<Int> {
        let row = index / BlockBoard.side, col = index % BlockBoard.side
        var found = Set<Int>()
        for step in 0..<BlockBoard.side {
            found.insert(row * BlockBoard.side + step)
            found.insert(step * BlockBoard.side + col)
        }
        return found
    }

    /// The fullest rows and columns: what a rescue clears.
    func fullest(_ lines: Int) -> Set<Int> {
        var ranked: [(filled: Int, cells: [Int])] = []
        for row in 0..<BlockBoard.side {
            let line = (0..<BlockBoard.side).map { row * BlockBoard.side + $0 }
            ranked.append((line.filter { cells[$0] != .empty }.count, line))
        }
        for col in 0..<BlockBoard.side {
            let line = (0..<BlockBoard.side).map { $0 * BlockBoard.side + col }
            ranked.append((line.filter { cells[$0] != .empty }.count, line))
        }
        ranked.sort { $0.filled > $1.filled }
        return Set(ranked.prefix(lines).flatMap(\.cells))
    }
}

/// One shape waiting in the tray.
struct BlockPiece: Identifiable, Equatable {
    let id = UUID()
    var spots: [BlockBoard.Spot]
    var color: Int

    var rows: Int { (spots.map(\.row).max() ?? 0) + 1 }
    var cols: Int { (spots.map(\.col).max() ?? 0) + 1 }

    /// Every shape of the game, in every turn of it.
    static let shapes: [[BlockBoard.Spot]] = {
        let drawings = [
            "#", "##", "###", "####", "#####",
            "##/##", "###/###/###", "###/###",
            "#./##", "#../###", "#../#../###",
            "###/.#.", "##./.##", ".##/##.", "#./#./##", ".#/.#/##"
        ]
        var seen = Set<[BlockBoard.Spot]>()
        var all: [[BlockBoard.Spot]] = []
        for drawing in drawings {
            var spots: [BlockBoard.Spot] = []
            for (row, line) in drawing.split(separator: "/").enumerated() {
                for (col, mark) in line.enumerated() where mark == "#" {
                    spots.append(BlockBoard.Spot(row: row, col: col))
                }
            }
            for _ in 0..<4 {
                // A quarter turn, then pushed back against the corner.
                let height = (spots.map(\.row).max() ?? 0)
                spots = spots.map { BlockBoard.Spot(row: $0.col, col: height - $0.row) }
                let sorted = spots.sorted { ($0.row, $0.col) < ($1.row, $1.col) }
                if seen.insert(sorted).inserted { all.append(sorted) }
            }
        }
        return all
    }()

    static func random() -> BlockPiece {
        BlockPiece(spots: shapes.randomElement() ?? [BlockBoard.Spot(row: 0, col: 0)], color: Int.random(in: 0..<BlockTile.colors.count))
    }

    /// Three pieces of which at least one can be played, so a fresh tray
    /// never ends the game by itself.
    static func tray(for board: BlockBoard) -> [BlockPiece?] {
        for _ in 0..<30 {
            let three = [random(), random(), random()]
            if three.contains(where: { board.fitsAnywhere($0.spots) }) { return three }
        }
        return [BlockPiece(spots: [BlockBoard.Spot(row: 0, col: 0)], color: 0), random(), random()]
    }
}

// MARK: Pieces of the look

/// One painted wooden block.
struct BlockTile: View {
    static let colors: [Color] = [Gallery.blue, Gallery.red, Gallery.ochre, Gallery.green,
                                  Color(hex: 0xEFE6D2), Color(hex: 0x8A5BD6)]
    var color: Color
    var size: CGFloat

    var body: some View {
        let radius = size * 0.22
        RoundedRectangle(cornerRadius: radius)
            .fill(color)
            .overlay {
                // Light from the top left, shade at the bottom: a bevel.
                RoundedRectangle(cornerRadius: radius)
                    .fill(LinearGradient(colors: [.white.opacity(0.38), .clear, .black.opacity(0.28)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius * 0.7)
                    .strokeBorder(.white.opacity(0.28), lineWidth: max(1, size * 0.045))
                    .padding(size * 0.12)
            }
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.black.opacity(0.35), lineWidth: 1) }
            .frame(width: size, height: size)
    }
}

/// A whole piece, drawn from tiles of a given size.
struct BlockShape: View {
    var piece: BlockPiece
    var cell: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(piece.spots, id: \.self) { spot in
                BlockTile(color: BlockTile.colors[piece.color % BlockTile.colors.count], size: cell - 2)
                    .offset(x: CGFloat(spot.col) * cell + 1, y: CGFloat(spot.row) * cell + 1)
            }
        }
        .frame(width: CGFloat(piece.cols) * cell, height: CGFloat(piece.rows) * cell)
    }
}

// MARK: The game

struct BlocksGame: View {
    /// A memory put to the player, and what rides on it.
    struct Ask: Identifiable {
        enum Stake: Equatable { case seal(Int), rescue }
        let id = UUID()
        var atom: Atom
        var choices: [String]
        var stake: Stake
        var asked = Date.now
    }

    struct Drag: Equatable {
        var slot: Int
        var location: CGPoint
    }

    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @AppStorage("blocks.best") private var best = 0
    @AppStorage("blocks.games") private var games = 0

    @State private var board = BlockBoard()
    @State private var tray: [BlockPiece?] = [nil, nil, nil]
    @State private var score = 0
    @State private var streak = 0
    @State private var refills = 0
    @State private var rescues = 0
    @State private var bursting = Set<Int>()
    @State private var drag: Drag?
    @State private var boardFrame = CGRect.zero
    @State private var ask: Ask?
    @State private var picked: String?
    @State private var stuck = false
    @State private var over = false
    @State private var record = false
    @State private var cheer = ""
    @State private var cheerID = 0
    @State private var lessons: [String] = []
    @State private var pulse = false

    private var cell: CGFloat { boardFrame.width / CGFloat(BlockBoard.side) }

    var body: some View {
        ZStack {
            backdrop
            VStack(spacing: 14) {
                header
                Spacer(minLength: 0)
                boardView
                Spacer(minLength: 0)
                trayView
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)

            if let drag, let piece = tray[drag.slot], cell > 0 {
                BlockShape(piece: piece, cell: cell)
                    .shadow(color: .black.opacity(0.5), radius: 12, y: 10)
                    .position(x: corner(of: piece, at: drag.location).x + CGFloat(piece.cols) * cell / 2,
                              y: corner(of: piece, at: drag.location).y + CGFloat(piece.rows) * cell / 2)
                    .allowsHitTesting(false)
            }

            if !cheer.isEmpty {
                Text(cheer)
                    .font(Gallery.display(46))
                    .foregroundStyle(Gallery.ochre)
                    .shadow(color: .black.opacity(0.7), radius: 8, y: 3)
                    .id(cheerID)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
                    .allowsHitTesting(false)
            }

            if stuck && ask == nil && !over { stuckCard }
            if let ask { askCard(ask) }
            if over { endCard }
            if over && record { Confetti() }
        }
        .coordinateSpace(.named("blocks"))
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.colorScheme, .dark)
        .foregroundStyle(Juice.paper)
        .onAppear(perform: start)
    }

    // MARK: Parts

    private var backdrop: some View {
        ZStack {
            Color(hex: 0x100D09)
            if Juice.has("game-table") {
                GeometryReader { box in
                    Image("game-table").resizable().scaledToFill()
                        .frame(width: box.size.width, height: box.size.height)
                        .clipped()
                        .opacity(0.55)
                }
            }
            LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(alignment: .center) {
            Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                .buttonStyle(.glass)
            Spacer()
            VStack(spacing: 0) {
                CountUp(value: score, font: Gallery.display(54))
                if streak > 1 {
                    Text("רצף ×\(streak)").font(.caption.bold()).foregroundStyle(Gallery.ochre)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            Spacer()
            VStack(spacing: 0) {
                Image(systemName: "crown.fill").font(.caption).foregroundStyle(Gallery.ochre)
                Text("\(max(best, score))").font(.headline).monospacedDigit()
            }
            .frame(minWidth: 44)
        }
        .padding(.top, 6)
    }

    private var boardView: some View {
        let hover = hoverOrigin
        let ghost: Set<Int> = {
            guard let hover, let drag, let piece = tray[drag.slot] else { return [] }
            return Set(piece.spots.map { (hover.row + $0.row) * BlockBoard.side + hover.col + $0.col })
        }()
        // The lines that would burst if the piece were dropped here.
        let promised: Set<Int> = {
            guard let hover, let drag, let piece = tray[drag.slot] else { return [] }
            var trial = board
            trial.place(piece.spots, row: hover.row, col: hover.col, color: piece.color)
            return trial.fullLines().cells
        }()
        let ghostColor = drag.flatMap { tray[$0.slot] }.map { BlockTile.colors[$0.color % BlockTile.colors.count] } ?? .white

        return GeometryReader { box in
            let size = box.size.width / CGFloat(BlockBoard.side)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0x1B140D).opacity(0.92))
                ForEach(0..<(BlockBoard.side * BlockBoard.side), id: \.self) { index in
                    let row = index / BlockBoard.side, col = index % BlockBoard.side
                    ZStack {
                        RoundedRectangle(cornerRadius: size * 0.2)
                            .fill(.white.opacity(promised.contains(index) ? 0.22 : 0.055))
                            .padding(1.5)
                        if ghost.contains(index) {
                            RoundedRectangle(cornerRadius: size * 0.22).fill(ghostColor.opacity(0.45)).padding(1)
                        }
                        cellView(board.cells[index], index: index, size: size - 2)
                            .scaleEffect(bursting.contains(index) ? 0.1 : 1)
                            .opacity(bursting.contains(index) ? 0 : 1)
                            .brightness(promised.contains(index) ? 0.18 : 0)
                    }
                    .frame(width: size, height: size)
                    .offset(x: CGFloat(col) * size, y: CGFloat(row) * size)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(6)
        .background(Color(hex: 0x2A1E12), in: .rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Gallery.ochre.opacity(0.45), lineWidth: 1.5) }
        .shadow(color: .black.opacity(0.6), radius: 18, y: 12)
        .overlay {
            // The playing field itself, measured for the drag.
            Color.clear
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named("blocks")).insetBy(dx: 6, dy: 6)
                } action: { frame in
                    boardFrame = frame
                }
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func cellView(_ cell: BlockBoard.Cell, index: Int, size: CGFloat) -> some View {
        switch cell {
        case .empty:
            EmptyView()
        case .block(let color):
            BlockTile(color: BlockTile.colors[color % BlockTile.colors.count], size: size)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        case .stone:
            BlockTile(color: Color(hex: 0x5A5247), size: size)
        case .seal:
            Button { open(seal: index) } label: {
                ZStack {
                    BlockTile(color: Color(hex: 0x3A2A18), size: size)
                    Circle().fill(Gallery.red)
                        .overlay { Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1) }
                        .padding(size * 0.14)
                        .shadow(color: Gallery.red.opacity(0.9), radius: pulse ? 9 : 2)
                    Image(systemName: "sparkles").font(.system(size: size * 0.36, weight: .bold)).foregroundStyle(.white)
                }
                .frame(width: size, height: size)
                .scaleEffect(pulse ? 1.06 : 0.96)
            }
            .buttonStyle(.plain)
        }
    }

    private var trayView: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { slot in
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(.black.opacity(0.28))
                    RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.1), lineWidth: 1)
                    if let piece = tray[slot] {
                        let playable = board.fitsAnywhere(piece.spots)
                        BlockShape(piece: piece, cell: 20)
                            .opacity(drag?.slot == slot ? 0 : (playable ? 1 : 0.35))
                            .saturation(playable ? 1 : 0.2)
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 124)
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("blocks"))
                        .onChanged { value in
                            guard tray[slot] != nil, ask == nil, !over, !stuck else { return }
                            if drag == nil { Juice.tap(.light) }
                            let before = hoverOrigin
                            drag = Drag(slot: slot, location: value.location)
                            if let now = hoverOrigin, before.map({ $0 != now }) ?? true { Juice.tap(.soft) }
                        }
                        .onEnded { _ in drop() }
                )
            }
        }
    }

    // MARK: Cards over the board

    private var stuckCard: some View {
        VStack(spacing: 14) {
            Text("אין מקום לאף צורה").font(Gallery.serif(26))
            Text(rescues < 2 && question(for: .rescue) != nil
                 ? "זכירה אחת נכונה מפנה שלוש שורות והמשחק ממשיך."
                 : "המשחק הזה הגיע לסופו.")
                .font(.subheadline).multilineTextAlignment(.center).opacity(0.85)
            if rescues < 2, question(for: .rescue) != nil {
                Button {
                    ask = question(for: .rescue)
                    picked = nil
                } label: {
                    Label("הצל את המשחק", systemImage: "sparkles").font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ochre, text: Juice.ink)
            }
            Button { finish() } label: {
                Text("סיים").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.glass)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(22)
        .frame(maxWidth: 340)
        .background(Color(hex: 0x1B140D).opacity(0.96), in: .rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Gallery.ochre.opacity(0.5), lineWidth: 1.5) }
        .shadow(color: .black.opacity(0.6), radius: 24, y: 12)
        .transition(.scale(scale: 0.85).combined(with: .opacity))
    }

    private func askCard(_ ask: Ask) -> some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "sparkles").foregroundStyle(Gallery.red)
                    Text(ask.stake == .rescue ? "זכירה אחת, והמשחק ניצל" : "חותם: זכירה נכונה מפוצצת שורה וטור")
                        .font(.caption.bold()).foregroundStyle(Gallery.red)
                }
                Text(ask.atom.cue).font(Gallery.serif(23)).foregroundStyle(Juice.ink)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ask.choices, id: \.self) { choice in
                    let right = choice == ask.atom.answer
                    Button { answer(ask, with: choice) } label: {
                        Text(choice)
                            .font(.body.weight(.semibold))
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14).padding(.vertical, 12)
                            .foregroundStyle(picked == nil ? Juice.ink : (right ? .white : Juice.ink.opacity(0.5)))
                            .background(picked == nil ? Color.white : (right ? Gallery.green : (picked == choice ? Gallery.red.opacity(0.35) : Color.white.opacity(0.5))),
                                        in: .rect(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .disabled(picked != nil)
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .padding(20)
            .frame(maxWidth: 360)
            .background(Juice.paper, in: .rect(cornerRadius: 28))
            .shadow(color: .black.opacity(0.6), radius: 24, y: 12)
            .padding(.horizontal, 18)
        }
        .transition(.opacity)
    }

    private var endCard: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(record ? "שיא חדש" : "סוף המשחק").font(Gallery.serif(26))
                    .foregroundStyle(record ? Gallery.ochre : Juice.paper)
                CountUp(value: score, font: Gallery.display(96))
                Text("השיא שלך: \(best)").font(.subheadline).opacity(0.8)
                if !lessons.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("כדאי לזכור:").font(.caption).opacity(0.7)
                        ForEach(lessons.prefix(3), id: \.self) { line in
                            Text(line).font(.footnote)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(.white.opacity(0.08), in: .rect(cornerRadius: 14))
                        }
                    }
                }
                Button { start() } label: {
                    Text("משחק חדש").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ochre, text: Juice.ink)
                Button { dismiss() } label: {
                    Text("יציאה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
            .environment(\.layoutDirection, .rightToLeft)
            .padding(24)
            .frame(maxWidth: 340)
            .background(Color(hex: 0x1B140D).opacity(0.97), in: .rect(cornerRadius: 30))
            .overlay { RoundedRectangle(cornerRadius: 30).strokeBorder(Gallery.ochre.opacity(0.5), lineWidth: 1.5) }
        }
        .transition(.opacity)
    }

    // MARK: Dragging

    /// Where the top left corner of a dragged piece is drawn: above the
    /// finger, so the hand never hides it.
    private func corner(of piece: BlockPiece, at location: CGPoint) -> CGPoint {
        CGPoint(x: location.x - CGFloat(piece.cols) * cell / 2,
                y: location.y - CGFloat(piece.rows) * cell - 56)
    }

    /// The board cell the dragged piece would land on, if it fits there.
    private var hoverOrigin: BlockBoard.Spot? {
        guard let drag, let piece = tray[drag.slot], cell > 0 else { return nil }
        let corner = corner(of: piece, at: drag.location)
        let col = Int(((corner.x - boardFrame.minX) / cell).rounded())
        let row = Int(((corner.y - boardFrame.minY) / cell).rounded())
        return board.fits(piece.spots, row: row, col: col) ? BlockBoard.Spot(row: row, col: col) : nil
    }

    private func drop() {
        guard let drag, let piece = tray[drag.slot] else { self.drag = nil; return }
        guard let origin = hoverOrigin else {
            withAnimation(Gallery.snap) { self.drag = nil }
            return
        }
        self.drag = nil
        withAnimation(Gallery.snap) {
            board.place(piece.spots, row: origin.row, col: origin.col, color: piece.color)
            tray[drag.slot] = nil
        }
        score += piece.spots.count
        Juice.tap(.medium)

        let lines = board.fullLines()
        if lines.count > 0 {
            streak += 1
            score += lines.count * 10 * streak + (lines.count > 1 ? lines.count * 10 : 0)
            burst(lines.cells)
            if lines.count > 1 || streak > 2 { shout(lines.count > 2 ? "מדהים" : (lines.count > 1 ? "כפול" : "רצף ×\(streak)")) }
        } else {
            withAnimation(Gallery.snap) { streak = 0 }
        }

        if tray.allSatisfy({ $0 == nil }) {
            refills += 1
            // The lines are still on their way out, so the tray is dealt for
            // the board as it will be once they are gone.
            var after = board
            for index in lines.cells { after.cells[index] = .empty }
            withAnimation(Gallery.land.delay(0.15)) { tray = BlockPiece.tray(for: after) }
            if refills % 3 == 0 { dropSeal(avoiding: lines.cells) }
        }
        settle(after: lines.count > 0 ? 0.36 : 0.05)
    }

    /// Cells shrink away, and only then leave the board.
    private func burst(_ cells: Set<Int>) {
        Juice.success()
        withAnimation(.easeIn(duration: 0.26)) { bursting.formUnion(cells) }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(280))
            for index in cells { board.cells[index] = .empty }
            bursting.subtract(cells)
        }
    }

    private func shout(_ text: String) {
        cheerID += 1
        let mine = cheerID
        withAnimation(Gallery.land) { cheer = text }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            if cheerID == mine { withAnimation(.easeOut(duration: 0.25)) { cheer = "" } }
        }
    }

    /// Once the board has come to rest: is anything still playable?
    private func settle(after seconds: Double) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Int(seconds * 1000) + 40))
            guard !over, ask == nil else { return }
            let playable = tray.compactMap { $0 }.contains { board.fitsAnywhere($0.spots) }
            if !playable {
                Juice.failure()
                withAnimation(Gallery.land) { stuck = true }
            }
        }
    }

    // MARK: Seals and rescues

    private func dropSeal(avoiding leaving: Set<Int>) {
        let seals = board.cells.filter { if case .seal = $0 { return true } else { return false } }.count
        let free = board.empties.filter { !leaving.contains($0) }
        guard seals < 2, free.count > 24, let spot = free.randomElement(),
              let atom = sealPool().randomElement() else { return }
        withAnimation(Gallery.land.delay(0.3)) { board.cells[spot] = .seal(atom.id) }
    }

    /// What can be asked in a breath: a short fact with tempting wrong answers.
    private func sealPool() -> [Atom] {
        let fits: (Atom) -> Bool = { atom in
            atom.lures.count >= 2 && atom.generator == nil && atom.audio == nil
                && atom.answer.count < 48 && atom.cue.count < 110
        }
        let pool = mind.gamePool(minimum: 8, where: fits)
        // What is due comes first: the game then does real remembering.
        let due = Set(mind.due().map(\.id))
        let waiting = pool.filter { due.contains($0.id) }
        return waiting.count >= 3 ? waiting : pool
    }

    private func question(for stake: Ask.Stake, atom given: Atom? = nil) -> Ask? {
        guard let atom = given ?? sealPool().randomElement() else { return nil }
        let choices = ([atom.answer] + atom.lures.shuffled().prefix(3)).shuffled()
        return Ask(atom: atom, choices: choices, stake: stake)
    }

    private func open(seal index: Int) {
        guard ask == nil, drag == nil, !over, case .seal(let id) = board.cells[index] else { return }
        Juice.tap(.medium)
        picked = nil
        withAnimation(Gallery.snap) { ask = question(for: .seal(index), atom: mind.atom(id)) }
        if ask == nil { board.cells[index] = .empty }
    }

    private func answer(_ ask: Ask, with choice: String) {
        guard picked == nil else { return }
        let right = choice == ask.atom.answer
        withAnimation(Gallery.snap) { picked = choice }
        mind.answer(ask.atom.id, correct: right, latency: Date.now.timeIntervalSince(ask.asked),
                    probe: .recognize, inGame: true)
        if right { Juice.success() } else {
            Juice.failure()
            lessons.insert("\(ask.atom.cue) \(ask.atom.answer)", at: 0)
        }
        Task { @MainActor in
            // A wrong answer stays on screen longer: the right one is lit.
            try? await Task.sleep(for: .milliseconds(right ? 550 : 1700))
            withAnimation(Gallery.snap) { self.ask = nil }
            resolve(ask.stake, right: right)
        }
    }

    private func resolve(_ stake: Ask.Stake, right: Bool) {
        switch stake {
        case .seal(let index):
            if right {
                score += 40
                shout("חותם נשבר")
                burst(board.cross(through: index))
            } else {
                withAnimation(Gallery.snap) { board.cells[index] = .stone }
            }
            settle(after: 0.36)
        case .rescue:
            if right {
                rescues += 1
                withAnimation(Gallery.land) { stuck = false }
                shout("ניצלת")
                burst(board.fullest(3))
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(320))
                    // If even that was not enough, the tray is dealt again.
                    if !tray.compactMap({ $0 }).contains(where: { board.fitsAnywhere($0.spots) }) {
                        withAnimation(Gallery.land) { tray = BlockPiece.tray(for: board) }
                    }
                }
            } else {
                finish()
            }
        }
    }

    // MARK: Start and end

    private func start() {
        board = BlockBoard()
        score = 0
        streak = 0
        refills = 0
        rescues = 0
        lessons = []
        bursting = []
        stuck = false
        record = false
        ask = nil
        withAnimation(Gallery.land) {
            over = false
            tray = BlockPiece.tray(for: board)
        }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        if Stagehand.screen == "blocks" { stage() }
    }

    private func finish() {
        games += 1
        record = score > best && score > 0
        if record { best = score }
        if record { Juice.success() }
        withAnimation(Gallery.land) {
            stuck = false
            over = true
        }
    }

    /// A board in mid game, for the photographs.
    private func stage() {
        let rows: [String] = [
            "........",
            "..1.....",
            "..11..S.",
            "0.......",
            "00...22.",
            "003..22.",
            "33344.5X",
            "1111442."
        ]
        let atom = sealPool().first
        for (row, line) in rows.enumerated() {
            for (col, mark) in line.enumerated() {
                switch mark {
                case "S": if let atom { board[row, col] = .seal(atom.id) }
                case "X": board[row, col] = .stone
                case ".": break
                default: board[row, col] = .block(Int(String(mark)) ?? 0)
                }
            }
        }
        score = 386
        streak = 3
        if Stagehand.stage == 1, let atom { ask = question(for: .seal(2 * BlockBoard.side + 6), atom: atom) }
        if Stagehand.stage == 2 { score = 1240; record = true; over = true }
    }
}
