import SwiftUI

/// "השליח": an endless runner, plainly a game. A courier carries a letter
/// around the real world, city to city. Swipe sideways to change lane, up
/// to jump, down to slide. Coins go to the city's treasury.
final class RunnerModel {
    enum Kind { case barrel, cart, barrier, beam, coin, magnet, boots, scroll }

    struct Item {
        var kind: Kind
        var lane: Int
        var z: Double
        var lift = 0.0
        var taken = false
    }

    var items: [Item] = []
    var lane = 1
    var x = 0.0                 // where the runner really is, in lanes from the middle
    var height = 0.0
    var rise = 0.0
    var slide = 0.0
    var distance = 0.0
    var speed = 10.0
    var coins = 0
    var scrolls = 0
    var magnet = 0.0
    var boots = 0.0
    var running = false
    var crashed = false
    var crashedAt = Date.distantPast
    var flash = 0.0
    private var spawned = 30.0
    private var last: Date?

    /// One leg of the journey, from a city to the next.
    static let legLength = 420.0
    var leg: Int { Int(distance / Self.legLength) }
    var into: Double { distance.truncatingRemainder(dividingBy: Self.legLength) / Self.legLength }
    var score: Int { Int(distance) + coins * 5 + scrolls * 50 }

    func reset(shield: Bool) {
        items = []
        lane = 1; x = 0; height = 0; rise = 0; slide = 0
        distance = 0; speed = 10; coins = 0; scrolls = 0
        magnet = 0; boots = shield ? 6 : 0
        spawned = 30; last = nil; crashed = false; flash = 0
        running = true
    }

    func move(_ by: Int) {
        guard running else { return }
        lane = min(2, max(0, lane + by))
    }

    func jump() {
        guard running, height < 0.05 else { return }
        rise = 7.6
        slide = 0
    }

    func duck() {
        guard running else { return }
        if height > 0.05 { rise = -14 } else { slide = 0.65 }
    }

    /// Advances the world to `now`. Returns what happened, for the haptics.
    enum Event { case none, coin, power, crash }

    func step(to now: Date) -> Event {
        defer { last = now }
        guard running, let last else { return .none }
        let dt = min(0.05, now.timeIntervalSince(last))
        var event = Event.none

        speed = min(25, 10 + distance / 110)
        distance += speed * dt
        x += (Double(lane - 1) - x) * min(1, dt * 14)
        if height > 0 || rise > 0 {
            height += rise * dt
            rise -= 22 * dt
            if height <= 0 { height = 0; rise = 0 }
        }
        slide = max(0, slide - dt)
        magnet = max(0, magnet - dt)
        boots = max(0, boots - dt)
        flash = max(0, flash - dt * 3)

        while spawned < distance + 95 { spawn() }
        items.removeAll { $0.z < distance - 1.6 || ($0.taken && $0.kind != .barrel && $0.kind != .cart) }

        for index in items.indices where !items[index].taken {
            let item = items[index]
            let ahead = item.z - distance
            let pickup = item.kind == .coin || item.kind == .magnet || item.kind == .boots || item.kind == .scroll
            if pickup {
                let reach = magnet > 0 && item.kind == .coin ? 9.0 : 0.9
                let sideways = magnet > 0 && item.kind == .coin ? 3.0 : 0.55
                guard ahead < reach, ahead > -0.9, abs(Double(item.lane - 1) - x) < sideways else { continue }
                guard magnet > 0 || abs(item.lift - height) < 1.0 else { continue }
                items[index].taken = true
                switch item.kind {
                case .coin: coins += 1; event = event == .none ? .coin : event
                case .magnet: magnet = 8; event = .power
                case .boots: boots = 6; event = .power
                default: scrolls += 1; event = .power
                }
                continue
            }
            guard abs(ahead) < 0.55, abs(Double(item.lane - 1) - x) < 0.5 else { continue }
            let clear: Bool
            switch item.kind {
            case .barrier: clear = height > 0.45
            case .beam: clear = slide > 0
            default: clear = false
            }
            if clear { continue }
            if boots > 0 {
                // Winged boots smash through one thing and are spent.
                items[index].taken = true
                boots = 0
                flash = 1
                event = .power
                continue
            }
            running = false
            crashed = true
            crashedAt = now
            return .crash
        }
        return event
    }

    private func coins(lane: Int, from z: Double, count: Int, arc: Bool = false) {
        for index in 0..<count {
            let t = Double(index) / Double(max(1, count - 1))
            items.append(Item(kind: .coin, lane: lane, z: z + Double(index) * 1.8, lift: arc ? sin(t * .pi) * 1.1 : 0))
        }
    }

    private func spawn() {
        let z = spawned
        let lanes = [0, 1, 2].shuffled()
        let hard = min(1, distance / 1500)
        switch Int.random(in: 0..<10) {
        case 0, 1:
            coins(lane: lanes[0], from: z, count: 6)
        case 2, 3:
            items.append(Item(kind: Bool.random() ? .barrel : .cart, lane: lanes[0], z: z))
            coins(lane: lanes[1], from: z - 3, count: 5)
        case 4, 5:
            items.append(Item(kind: .barrel, lane: lanes[0], z: z))
            items.append(Item(kind: .cart, lane: lanes[1], z: z))
            coins(lane: lanes[2], from: z - 2, count: 4)
        case 6:
            for lane in 0..<3 { items.append(Item(kind: .barrier, lane: lane, z: z)) }
            coins(lane: lanes[0], from: z - 3.6, count: 5, arc: true)
        case 7:
            for lane in 0..<3 { items.append(Item(kind: .beam, lane: lane, z: z)) }
            coins(lane: lanes[0], from: z - 2, count: 3)
        case 8:
            items.append(Item(kind: .cart, lane: lanes[0], z: z))
            items.append(Item(kind: .barrier, lane: lanes[1], z: z))
            items.append(Item(kind: .beam, lane: lanes[2], z: z))
        default:
            let gift: Kind = [.magnet, .boots, .scroll, .scroll].randomElement() ?? .scroll
            items.append(Item(kind: gift, lane: lanes[0], z: z, lift: 0.5))
            items.append(Item(kind: .barrel, lane: lanes[1], z: z + 4))
        }
        spawned += max(13, speed * (1.25 - 0.35 * hard)) + Double.random(in: 0...4)
    }
}

/// How a part of the world looks from the road.
private struct RunnerLook {
    var sky: [Color]
    var backdrop: String?
    /// Where the painted skyline meets the ground, from the top of its picture.
    var horizon = 0.63
    var ground: [Color]
    var road: [Color]
    var verge: Color
    var haze: Color
    var side: Int

    static let all: [RunnerLook] = [
        RunnerLook(sky: [Color(hex: 0xF9DEB5), Color(hex: 0xF9DEB5)], backdrop: "run-sky-0", horizon: 0.63,
                   ground: [Color(hex: 0xE2B866), Color(hex: 0xDDB15E)], road: [Color(hex: 0xEED9A8), Color(hex: 0xE7CF99)],
                   verge: Color(hex: 0xC9984A), haze: Color(hex: 0xF6E3B0), side: 0),
        RunnerLook(sky: [Color(hex: 0x3673E7), Color(hex: 0x3673E7)], backdrop: "run-sky-1", horizon: 0.63,
                   ground: [Color(hex: 0x7FA860), Color(hex: 0x79A25B)], road: [Color(hex: 0xC2AC88), Color(hex: 0xB8A17D)],
                   verge: Color(hex: 0x8C7A5E), haze: Color(hex: 0xDCE8C8), side: 1),
        RunnerLook(sky: [Color(hex: 0xF45C2C), Color(hex: 0xF45C2C)], backdrop: "run-sky-2", horizon: 0.563,
                   ground: [Color(hex: 0x8A6F5E), Color(hex: 0x846A59)], road: [Color(hex: 0x9A8F86), Color(hex: 0x90857C)],
                   verge: Color(hex: 0x5E4C42), haze: Color(hex: 0xF2A05A), side: 2),
        RunnerLook(sky: [Color(hex: 0x0A42C4), Color(hex: 0x0A42C4)], backdrop: "run-sky-3", horizon: 0.558,
                   ground: [Color(hex: 0x262B42), Color(hex: 0x21263B)], road: [Color(hex: 0x40455C), Color(hex: 0x3A3F55)],
                   verge: Color(hex: 0x14182A), haze: Color(hex: 0x2A3A8A), side: 3),
        RunnerLook(sky: [Color(hex: 0x2F7FE0), Color(hex: 0xCFE6F8)], backdrop: nil,
                   ground: [Color(hex: 0x6FB06A), Color(hex: 0x69AA64)], road: [Color(hex: 0x8E9199), Color(hex: 0x85888F)],
                   verge: Color(hex: 0xD8D2C4), haze: Color(hex: 0xDDEEF8), side: 3),
    ]
}

struct RunnerGame: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("runner.best") private var best = 0
    @AppStorage("runner.journey") private var journey = "world"
    /// The city the courier last reached on this road; the next run sets out from it.
    @State private var at = 0
    @State private var stamps = ""
    @State private var model = RunnerModel()
    @State private var over = false
    @State private var started = false
    @State private var record = false
    @State private var swiped = false
    @State private var banked = 0
    @State private var origin = 0
    @State private var seenLeg = 0
    @State private var arrival: RunnerStop?
    @State private var atlas = false
    @State private var then = false

    private var visited: Set<String> { Set(stamps.split(separator: ",").map(String.init)) }
    private var from: RunnerStop { RunnerRoute.stop(origin + model.leg) }
    private var to: RunnerStop { RunnerRoute.stop(origin + model.leg + 1) }

    var body: some View {
        ZStack {
            TimelineView(.animation) { timeline in
                let event = model.step(to: timeline.date)
                Canvas { context, size in
                    draw(&context, size, timeline.date)
                }
                .onChange(of: timeline.date) { _, _ in react(event) }
            }
            .ignoresSafeArea()
            .contentShape(.rect)
            .gesture(swipe)

            VStack(spacing: 10) {
                hud
                if let arrival { arrivalCard(arrival).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer()
                if !started {
                    roads
                    startCard
                }
            }
            .padding(.horizontal, 16)
            if over { endCard }
            if over && record { Confetti().allowsHitTesting(false) }
        }
        .environment(\.layoutDirection, .leftToRight)
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
        .onAppear {
            load()
            stage()
        }
        .onDisappear { Sound.hush() }
        .sheet(isPresented: $atlas) {
            RouteAtlas(at: at, visited: visited)
                .presentationDetents([.large])
                .presentationBackground(.ultraThinMaterial)
        }
    }

    // MARK: The road

    /// Each road keeps its own place and its own stamps.
    private func load() {
        RunnerRoute.current = RunnerRoute.journeys.first { $0.id == journey } ?? RunnerRoute.journeys[0]
        let saved = UserDefaults.standard
        at = saved.integer(forKey: "runner.at." + RunnerRoute.current.id)
        stamps = saved.string(forKey: "runner.stamps." + RunnerRoute.current.id) ?? RunnerRoute.stop(0).id
    }

    private func store() {
        guard Stagehand.screen != "runner" else { return }
        let saved = UserDefaults.standard
        saved.set(at, forKey: "runner.at." + RunnerRoute.current.id)
        saved.set(stamps, forKey: "runner.stamps." + RunnerRoute.current.id)
    }

    private var roads: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(RunnerRoute.journeys) { road in
                    let chosen = road.id == RunnerRoute.current.id
                    Button {
                        Juice.tap(.light)
                        journey = road.id
                        load()
                    } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(road.title).font(.subheadline.weight(.black))
                            Text(road.blurb).font(.caption2).opacity(0.8)
                        }
                        .foregroundStyle(chosen ? Juice.ink : .white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(chosen ? Gallery.ochre : .black.opacity(0.6), in: .rect(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: Input

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                guard !swiped else { return }
                let dx = value.translation.width, dy = value.translation.height
                guard max(abs(dx), abs(dy)) > 22 else { return }
                swiped = true
                if abs(dx) > abs(dy) { model.move(dx > 0 ? 1 : -1) } else if dy < 0 { model.jump(); Sound.play(.jump) } else { model.duck(); Sound.play(.slide) }
                Juice.tap(.light)
            }
            .onEnded { _ in
                swiped = false
                if !started { begin() }
            }
    }

    private func begin() {
        started = true
        over = false
        record = false
        then = false
        origin = at
        seenLeg = 0
        arrival = nil
        let inspired = Date.now.timeIntervalSince1970 - UserDefaults.standard.double(forKey: City.inspiredKey) < 7200
        model.reset(shield: inspired)
    }

    private func react(_ event: RunnerModel.Event) {
        switch event {
        case .coin:
            Juice.tap(.soft)
            Sound.play(.coin)
        case .power:
            Juice.tap(.heavy)
            Sound.play(.power)
        case .crash:
            Juice.failure()
            Sound.play(.crash)
            record = model.score > best
            if record { best = model.score }
            banked = model.coins
            City.deposit(coins: model.coins)
            withAnimation(Gallery.land.delay(0.5)) { over = true }
        case .none: break
        }
        if model.running, model.leg != seenLeg {
            seenLeg = model.leg
            arrive()
        }
    }

    /// The courier has run into the next city on the road.
    private func arrive() {
        let stop = from
        at = ((origin + model.leg) % RunnerRoute.stops.count + RunnerRoute.stops.count) % RunnerRoute.stops.count
        if !visited.contains(stop.id) { stamps += "," + stop.id }
        store()
        model.flash = 0.7
        Juice.success()
        Sound.play(.cheer)
        Sound.announce("הגעת ל" + stop.name + ", " + stop.country)
        withAnimation(Gallery.land) { arrival = stop }
        Task {
            try? await Task.sleep(for: .seconds(6))
            if arrival == stop { withAnimation(Gallery.snap) { arrival = nil } }
        }
    }

    /// Photographs for the build machine. Nothing here is saved.
    private func stage() {
        guard Stagehand.screen == "runner" else { return }
        enum Shot { case run, start, atlas, end, arrive }
        let table: [(road: String, origin: Int, shot: Shot, distance: Double)] = [
            ("world", 0, .run, 130), ("world", 0, .run, 250), ("world", 3, .run, 300), ("world", 6, .arrive, 180),
            ("world", 0, .start, 0), ("world", 4, .atlas, 0), ("world", 7, .end, 330), ("world", 12, .run, 300),
            ("israel", 4, .start, 0), ("usa", 5, .end, 300), ("capitals", 30, .start, 0), ("israel", 6, .atlas, 0),
            ("usa", 1, .start, 0), ("israel", 5, .end, 200), ("capitals", 3, .end, 260), ("israel", 0, .run, 300),
        ]
        let photo = table[min(table.count - 1, max(0, Stagehand.stage))]
        RunnerRoute.current = RunnerRoute.journeys.first { $0.id == photo.road } ?? RunnerRoute.journeys[0]
        origin = photo.origin
        at = origin
        stamps = RunnerRoute.stops.prefix(origin + 1).map(\.id).joined(separator: ",")
        switch photo.shot {
        case .start: return
        case .atlas:
            atlas = true
            return
        default: break
        }
        started = true
        model.reset(shield: Stagehand.stage == 1)
        model.distance = photo.distance
        // A few frames of world so the photograph has things in it.
        var clock = Date.now
        _ = model.step(to: clock)
        for _ in 0..<40 {
            clock = clock.addingTimeInterval(0.03)
            _ = model.step(to: clock)
            if model.crashed { model.crashed = false; model.running = true }
        }
        model.running = false
        if photo.shot == .arrive { arrival = from }
        if photo.shot == .end {
            banked = 23
            over = true
        }
    }

    // MARK: Drawing

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ now: Date) {
        let w = size.width, h = size.height
        let horizon = h * 0.42, feet = h * 0.85
        let time = now.timeIntervalSinceReferenceDate
        let into = model.into
        let here = RunnerLook.all[from.look], there = RunnerLook.all[to.look]
        // The land changes halfway between two cities.
        let look = into < 0.5 ? here : there
        let blend = min(1, max(0, (into - 0.42) / 0.16))
        let laneWidth = w * 0.29
        let camera = model.x * 0.32

        func scale(_ z: Double) -> Double { 6 / (6 + max(-2.2, z)) }
        func ground(_ z: Double) -> Double { horizon + (feet - horizon) * scale(z) }
        func across(_ lanes: Double, _ z: Double) -> Double { w / 2 + (lanes - camera) * laneWidth * scale(z) }

        // Sky and the painted skyline, one fading into the next.
        func sky(_ canvas: GraphicsContext, _ look: RunnerLook, _ opacity: Double) {
            guard opacity > 0 else { return }
            var layer = canvas
            layer.opacity = opacity
            layer.fill(Path(CGRect(x: 0, y: 0, width: w, height: horizon + 2)),
                       with: .linearGradient(Gradient(colors: look.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
            if let name = look.backdrop, Juice.has(name) {
                let side = w * 1.16
                let rect = CGRect(x: (w - side) / 2 - camera * 10, y: horizon - side * look.horizon, width: side, height: side)
                var clipped = layer
                clipped.clip(to: Path(CGRect(x: 0, y: 0, width: w, height: horizon + 1)))
                clipped.draw(Image(name), in: rect)
            } else {
                // Open sky: a low sun, drifting clouds and far hills.
                let sun = CGRect(x: w * 0.68 - camera * 6, y: horizon - w * 0.5, width: w * 0.2, height: w * 0.2)
                layer.fill(Path(ellipseIn: sun.insetBy(dx: -w * 0.1, dy: -w * 0.1)), with: .radialGradient(
                    Gradient(colors: [.white.opacity(0.55), .clear]), center: CGPoint(x: sun.midX, y: sun.midY), startRadius: w * 0.06, endRadius: w * 0.2))
                layer.fill(Path(ellipseIn: sun), with: .color(Color(hex: 0xFFF3C4)))
                for index in 0..<5 {
                    let seed = Double(index)
                    let p = (time * (0.006 + seed * 0.002) + seed * 0.23).truncatingRemainder(dividingBy: 1)
                    let cw = w * (0.3 + seed * 0.05)
                    let cx = -cw + p * (w + 2 * cw), cy = horizon * (0.18 + seed * 0.13)
                    for puff in 0..<3 {
                        let rect = CGRect(x: cx + Double(puff) * cw * 0.26, y: cy - Double(puff % 2) * cw * 0.07, width: cw * 0.5, height: cw * 0.2)
                        layer.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.8)))
                    }
                }
                for (index, tone) in [Color(hex: 0x7FA7C9), Color(hex: 0x5E8E72)].enumerated() {
                    var hills = Path()
                    let base = horizon + 2, tall = w * (0.13 - Double(index) * 0.05)
                    hills.move(to: CGPoint(x: -20, y: base))
                    var x = -20.0
                    while x <= w + 20 {
                        let wave = sin(x / w * (5 + Double(index) * 3) + Double(index) * 2 + camera * 0.2) * 0.5 + 0.5
                        hills.addLine(to: CGPoint(x: x, y: base - tall * (0.35 + 0.65 * wave)))
                        x += 12
                    }
                    hills.addLine(to: CGPoint(x: w + 20, y: base))
                    hills.closeSubpath()
                    layer.fill(hills, with: .color(tone))
                }
            }
        }
        sky(context, here, 1)
        sky(context, there, blend)

        // The landmark of the city ahead grows on the horizon.
        if Juice.has(to.art), into > 0.12 {
            let grow = min(1, (into - 0.12) / 0.88)
            let side = w * (0.26 + 0.5 * grow * grow)
            var layer = context
            layer.opacity = min(1, (into - 0.12) * 5) * (0.72 + 0.28 * grow)
            layer.draw(Image(to.art), in: CGRect(x: w / 2 - side / 2 - camera * 14, y: horizon + 3 - side * 0.97, width: side, height: side))
        }

        // The ground in bands that rush toward the runner, then verge and road.
        let stride = 5.0
        let shift = model.distance.truncatingRemainder(dividingBy: stride * 2)
        var z = 100.0 - shift
        var band = 0
        while z > -4 {
            let top = ground(z), bottom = ground(z - stride)
            context.fill(Path(CGRect(x: 0, y: top, width: w, height: bottom - top + 1)), with: .color(look.ground[band % 2]))
            z -= stride
            band += 1
        }
        func strip(_ left: Double, _ right: Double, _ from: Double, _ to: Double) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: across(left, from), y: ground(from)))
            path.addLine(to: CGPoint(x: across(right, from), y: ground(from)))
            path.addLine(to: CGPoint(x: across(right, to), y: ground(to)))
            path.addLine(to: CGPoint(x: across(left, to), y: ground(to)))
            path.closeSubpath()
            return path
        }
        context.fill(strip(-2.05, 2.05, 100, -4), with: .color(look.verge))
        z = 100.0 - shift
        band = 0
        while z > -4 {
            context.fill(strip(-1.55, 1.55, z, z - stride - 0.05), with: .color(look.road[band % 2]))
            z -= stride
            band += 1
        }
        for edge in [-1.55, 1.55] {
            context.fill(strip(edge - 0.04, edge + 0.04, 100, -4), with: .color(.white.opacity(0.55)))
        }
        let dash = model.distance.truncatingRemainder(dividingBy: 6)
        z = 96.0 - dash
        while z > -4 {
            for line in [-0.5, 0.5] {
                context.fill(strip(line - 0.025, line + 0.025, z, z - 2.4), with: .color(.white.opacity(0.42)))
            }
            z -= 6
        }
        // Distance melts into haze at the horizon.
        context.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h * 0.11)),
                     with: .linearGradient(Gradient(colors: [look.haze.opacity(0.95), look.haze.opacity(0)]),
                                           startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: horizon + h * 0.11)))

        // Everything standing on the world, far to near.
        struct Sprite { var z: Double; var draw: (inout GraphicsContext) -> Void }
        var sprites: [Sprite] = []

        // Houses along both sides, painted from the road's own eye level.
        let spacing = 7.0
        let first = (model.distance / spacing).rounded(.down) - 1
        for step in 0..<14 {
            let index = Int(first) + step
            let place = Double(index) * spacing
            let ahead = place - model.distance
            guard ahead > -3.5, ahead < 92 else { continue }
            let s = scale(ahead)
            let legAt = place / RunnerModel.legLength
            let stopLook = RunnerLook.all[RunnerRoute.stop(origin + Int(legAt.rounded())).look]
            let fade = min(1, (92 - ahead) / 30)
            for side in [-1.0, 1.0] {
                let pick = abs(index &* 7 &+ (side > 0 ? 3 : 0)) % 4
                // Until every region has its own paintings, borrow the nearest older street.
                let name = [stopLook.side, 1, 0].map { "run-side-\($0)-\(pick)" }.first { Juice.has($0) } ?? ""
                // Each painting is the near corner of a house: three wide, five tall.
                let high = laneWidth * 4.6 * s
                let width = high * 0.6
                let inner = across(side * 2.05, ahead)
                let base = ground(ahead)
                let rect = CGRect(x: side < 0 ? inner - width : inner, y: base - high * 0.99, width: width, height: high)
                sprites.append(Sprite(z: ahead + 0.02) { context in
                    var layer = context
                    layer.opacity = fade
                    if Juice.has(name) {
                        if side > 0 {
                            layer.translateBy(x: rect.midX, y: 0)
                            layer.scaleBy(x: -1, y: 1)
                            layer.draw(Image(name), in: CGRect(x: -rect.width / 2, y: rect.minY, width: rect.width, height: rect.height))
                        } else {
                            layer.draw(Image(name), in: rect)
                        }
                    }
                })
                // A tree, a torch or a lamp at the kerb between the houses.
                let prop = "run-prop-\(stopLook.side)"
                if Juice.has(prop) {
                    let between = ahead + spacing / 2
                    let ps = scale(between)
                    let tall = laneWidth * 2.3 * ps
                    let px = across(side * 1.82, between)
                    let prect = CGRect(x: px - tall / 2, y: ground(between) - tall * 0.98, width: tall, height: tall)
                    sprites.append(Sprite(z: between) { context in
                        var layer = context
                        layer.opacity = fade
                        layer.draw(Image(prop), in: prect)
                    })
                }
            }
        }

        // Road signs counting down the real kilometres to the next city.
        let total = RunnerRoute.km(from, to)
        let signEvery = RunnerModel.legLength / 4
        let legStart = Double(model.leg) * RunnerModel.legLength
        for mark in 1...3 {
            let place = legStart + Double(mark) * signEvery
            let ahead = place - model.distance
            guard ahead > -2, ahead < 70 else { continue }
            let s = scale(ahead)
            let left = total * (1 - Double(mark) / 4)
            let x = across(1.86, ahead), base = ground(ahead)
            let name = to.name
            sprites.append(Sprite(z: ahead + 0.01) { context in
                let unit = laneWidth * s
                let board = CGRect(x: x - unit * 0.1, y: base - unit * 1.95, width: unit * 1.3, height: unit * 0.74)
                context.fill(Path(CGRect(x: x - unit * 0.04, y: base - unit * 1.3, width: unit * 0.08, height: unit * 1.3)), with: .color(Color(hex: 0x4A3A2A)))
                context.fill(Path(roundedRect: board, cornerRadius: unit * 0.1), with: .color(Color(hex: 0x17130E)))
                context.stroke(Path(roundedRect: board.insetBy(dx: unit * 0.03, dy: unit * 0.03), cornerRadius: unit * 0.08), with: .color(Gallery.ochre), lineWidth: max(0.6, unit * 0.025))
                guard unit > 22 else { return }
                context.draw(Text(name).font(.system(size: unit * 0.26, weight: .black)).foregroundColor(.white),
                             at: CGPoint(x: board.midX, y: board.minY + board.height * 0.33))
                context.draw(Text(RunnerRoute.number(left) + " ק״מ").font(.system(size: unit * 0.2, weight: .heavy)).foregroundColor(Gallery.ochre),
                             at: CGPoint(x: board.midX, y: board.minY + board.height * 0.72))
            })
        }

        for item in model.items where !item.taken || item.kind == .barrel || item.kind == .cart {
            let ahead = item.z - model.distance
            guard ahead < 92 else { continue }
            let s = scale(ahead)
            let cx = across(Double(item.lane - 1), ahead)
            let base = ground(ahead)
            let kind = item.kind
            let lift = item.lift
            let spin = time * 4 + item.z
            let smashed = item.taken
            let fade = min(1, (92 - ahead) / 20)
            sprites.append(Sprite(z: ahead) { context in
                let unit = laneWidth
                var layer = context
                layer.opacity = smashed ? 0.25 : fade
                func shadow(_ width: Double) {
                    let rect = CGRect(x: cx - width * s / 2, y: base - width * s * 0.09, width: width * s, height: width * s * 0.2)
                    layer.fill(Path(ellipseIn: rect), with: .color(.black.opacity(0.26)))
                }
                func art(_ name: String, width: Double, height: Double, up: Double = 0, tint: Color, round: Double = 8) {
                    let rect = CGRect(x: cx - width * s / 2, y: base - (height + up) * s, width: width * s, height: height * s)
                    if Juice.has(name) { layer.draw(Image(name), in: rect) }
                    else { layer.fill(Path(roundedRect: rect, cornerRadius: round * s), with: .color(tint)) }
                }
                switch kind {
                case .barrel:
                    shadow(unit * 0.8)
                    art("run-barrel", width: unit * 0.8, height: unit * 0.8, tint: Color(hex: 0x8A5A2B), round: 12)
                case .cart:
                    shadow(unit * 0.95)
                    art("run-cart", width: unit * 0.98, height: unit * 0.98, tint: Color(hex: 0x6B4423), round: 10)
                case .barrier:
                    shadow(unit * 0.95)
                    art("run-barrier", width: unit * 1.0, height: unit * 1.0, tint: Gallery.red)
                case .beam:
                    art("run-beam", width: unit * 1.06, height: unit * 1.06, up: unit * 0.02, tint: Color(hex: 0x6B4423).opacity(0.9))
                case .coin:
                    let radius = unit * 0.15 * s
                    let squash = max(0.18, abs(cos(spin)))
                    let centre = CGPoint(x: cx, y: base - (unit * 0.34 + lift * unit * 0.55) * s)
                    if lift < 0.2 {
                        layer.fill(Path(ellipseIn: CGRect(x: cx - radius * 0.7, y: base - radius * 0.2, width: radius * 1.4, height: radius * 0.4)), with: .color(.black.opacity(0.2)))
                    }
                    let rect = CGRect(x: centre.x - radius * squash, y: centre.y - radius, width: radius * 2 * squash, height: radius * 2)
                    layer.fill(Path(ellipseIn: rect), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE28A), Color(hex: 0xE2A21E)]),
                                                                           startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                    layer.stroke(Path(ellipseIn: rect), with: .color(Color(hex: 0x9A6A0C)), lineWidth: max(0.5, 1.4 * s))
                    layer.stroke(Path(ellipseIn: rect.insetBy(dx: rect.width * 0.2, dy: rect.height * 0.2)), with: .color(.white.opacity(0.7)), lineWidth: max(0.4, 1.1 * s))
                case .magnet: art("run-magnet", width: unit * 0.56, height: unit * 0.56, up: unit * 0.25 + sin(spin) * unit * 0.04, tint: Gallery.red, round: 20)
                case .boots: art("run-boots", width: unit * 0.56, height: unit * 0.56, up: unit * 0.25 + sin(spin) * unit * 0.04, tint: Gallery.blue, round: 20)
                case .scroll: art("run-scroll", width: unit * 0.56, height: unit * 0.56, up: unit * 0.25 + sin(spin) * unit * 0.04, tint: Juice.paper, round: 20)
                }
            })
        }

        // The courier.
        let tall = laneWidth * 1.3
        let px = across(model.x, 0)
        let lift = model.height * laneWidth * 0.62
        let stride2 = Int(model.distance / 1.4) % 2 == 0
        let pose = model.crashed ? "run-slide" : (model.height > 0.05 ? "run-jump" : (model.slide > 0 ? "run-slide" : (stride2 ? "run-a" : "run-b")))
        let low = model.slide > 0 && model.height <= 0.05
        let glow = model.boots > 0
        let moving = model.running
        sprites.append(Sprite(z: 0) { context in
            let squash = 1 - min(0.5, lift / (tall * 1.4))
            let shadow = CGRect(x: px - tall * 0.26 * squash, y: feet - tall * 0.05, width: tall * 0.52 * squash, height: tall * 0.12 * squash)
            context.fill(Path(ellipseIn: shadow), with: .color(.black.opacity(0.3)))
            if moving, lift < 2 {
                // Dust kicked up by his heels.
                for puff in 0..<4 {
                    let p = (time * 2.6 + Double(puff) / 4).truncatingRemainder(dividingBy: 1)
                    let radius = tall * (0.04 + 0.09 * p)
                    let side = puff % 2 == 0 ? -1.0 : 1.0
                    let centre = CGPoint(x: px + side * tall * (0.1 + 0.16 * p), y: feet + tall * 0.02 + p * tall * 0.2)
                    context.fill(Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius * 0.6, width: radius * 2, height: radius * 1.2)),
                                 with: .color(.white.opacity(0.4 * (1 - p))))
                }
            }
            let bob = stride2 ? 0.0 : tall * 0.025
            let rect = CGRect(x: px - tall / 2, y: feet - tall - lift + bob, width: tall, height: tall)
            if glow {
                context.fill(Path(ellipseIn: rect.insetBy(dx: -8, dy: -8)), with: .radialGradient(
                    Gradient(colors: [Gallery.ochre.opacity(0.55), .clear]), center: CGPoint(x: rect.midX, y: rect.midY),
                    startRadius: tall * 0.2, endRadius: tall * 0.62))
            }
            if Juice.has(pose) { context.draw(Image(pose), in: rect) }
            else {
                let body = CGRect(x: px - tall * 0.16, y: feet - (low ? tall * 0.35 : tall * 0.8) - lift, width: tall * 0.32, height: low ? tall * 0.35 : tall * 0.62)
                context.fill(Path(roundedRect: body, cornerRadius: tall * 0.1), with: .color(Gallery.blue))
                context.fill(Path(ellipseIn: CGRect(x: px - tall * 0.11, y: body.minY - tall * 0.2, width: tall * 0.22, height: tall * 0.22)), with: .color(Juice.paper))
                context.fill(Path(CGRect(x: px - tall * 0.16, y: body.minY + 2, width: tall * 0.32, height: tall * 0.07)), with: .color(Gallery.red))
            }
        })

        for sprite in sprites.sorted(by: { $0.z > $1.z }) { sprite.draw(&context) }

        // Wind at the edges once he is really moving.
        let rush = min(1, max(0, (model.speed - 13) / 10))
        if rush > 0, moving {
            for index in 0..<10 {
                let seed = Double(index)
                let p = (time * (1.6 + seed * 0.13) + seed * 0.37).truncatingRemainder(dividingBy: 1)
                let side = index % 2 == 0 ? -1.0 : 1.0
                let angle = (0.25 + 0.5 * (seed / 10)) * .pi / 2
                let near = 0.45 + 0.55 * p, far = near + 0.1
                var streak = Path()
                streak.move(to: CGPoint(x: w / 2 + side * cos(angle) * w * near, y: horizon + sin(angle) * (h - horizon) * near - h * 0.2 * (1 - p)))
                streak.addLine(to: CGPoint(x: w / 2 + side * cos(angle) * w * far, y: horizon + sin(angle) * (h - horizon) * far - h * 0.2 * (1 - p)))
                context.stroke(streak, with: .color(.white.opacity(0.22 * rush * p)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        if model.flash > 0 {
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.5 * model.flash)))
        }
    }

    // MARK: Chrome

    private var hud: some View {
        HStack(spacing: 8) {
            Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
            TimelineView(.periodic(from: .now, by: 0.2)) { _ in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(model.score)").font(Gallery.display(34)).monospacedDigit()
                        if started {
                            let left = RunnerRoute.km(from, to) * (1 - model.into)
                            Text("\(to.name) · \(RunnerRoute.number(left)) ק״מ")
                                .font(.caption.weight(.heavy)).opacity(0.9)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    }
                    .shadow(color: .black.opacity(0.6), radius: 4, y: 1)
                    Spacer()
                    if model.magnet > 0 { power("bolt.horizontal.circle.fill", model.magnet / 8, Gallery.red) }
                    if model.boots > 0 { power("shield.lefthalf.filled", model.boots / 6, Gallery.blue) }
                    HStack(spacing: 5) {
                        Image(systemName: "circle.hexagongrid.circle.fill").foregroundStyle(Gallery.ochre)
                        Text("\(model.coins)").font(.headline.weight(.heavy)).monospacedDigit()
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.black.opacity(0.5), in: .capsule)
                }
            }
            if !started || over {
                Button { atlas = true } label: { Image(systemName: "globe.europe.africa.fill").padding(8) }.buttonStyle(.glass)
            }
        }
        .padding(.top, 6)
    }

    private func power(_ icon: String, _ left: Double, _ tint: Color) -> some View {
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 3)
            Circle().trim(from: 0, to: left).stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
            Image(systemName: icon).font(.footnote.bold())
        }
        .frame(width: 32, height: 32)
        .background(.black.opacity(0.5), in: .circle)
    }

    /// A postcard that drops in when a city is reached. The run goes on under it.
    private func arrivalCard(_ stop: RunnerStop) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if Juice.has(stop.art) {
                Image(stop.art).resizable().scaledToFit().frame(width: 62, height: 62)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("הגעת ל" + stop.name + "!").font(Gallery.serif(24))
                Text("\(stop.country) · \(stop.continent)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                if !stop.crossing.isEmpty {
                    Text(stop.crossing + ".").font(.footnote.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let fact = stop.facts.first {
                    Text(fact).font(.footnote).opacity(0.8).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Juice.ink)
        .padding(14)
        .background(Juice.paper, in: .rect(cornerRadius: 22))
        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
        .environment(\.layoutDirection, .rightToLeft)
        .allowsHitTesting(false)
    }

    private func legLine(_ a: RunnerStop, _ b: RunnerStop) -> String {
        "\(RunnerRoute.number(RunnerRoute.km(a, b))) ק״מ \(RunnerRoute.heading(a, b)) · \(b.country), \(b.continent)"
    }

    private var startCard: some View {
        let a = RunnerRoute.stop(at), b = RunnerRoute.stop(at + 1)
        return VStack(spacing: 10) {
            RouteMap(at: at, visited: visited)
                .frame(height: 190)
                .clipShape(.rect(cornerRadius: 20))
                .environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 4) {
                Text("השליח · " + RunnerRoute.current.title).font(Gallery.serif(30))
                Text("מכתב מ" + a.name + " אל " + b.name).font(.headline)
                Text(legLine(a, b)).font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.ochre)
                Text("החלק לצדדים כדי לעבור נתיב, למעלה כדי לקפוץ, למטה כדי להחליק.")
                    .font(.footnote).opacity(0.8).multilineTextAlignment(.center)
                HStack(spacing: 14) {
                    if best > 0 { Text("השיא שלך: \(best)").font(.caption.bold()) }
                    Text("\(visited.count) מתוך \(RunnerRoute.stops.count) ערים").font(.caption.bold())
                }
                .opacity(0.85)
                Text("החלק כדי לצאת לדרך").font(.subheadline.weight(.heavy))
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Gallery.ochre, in: .capsule).foregroundStyle(Juice.ink)
                    .padding(.top, 4)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.66), in: .rect(cornerRadius: 28))
        .padding(.bottom, 24)
        .environment(\.layoutDirection, .rightToLeft)
        .allowsHitTesting(false)
    }

    private var endCard: some View {
        let reached = RunnerRoute.stop(at), next = RunnerRoute.stop(at + 1)
        let old = PastState.byId[reached.past]
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 10) {
                    Text(record ? "שיא חדש!" : (seenLeg > 0 ? "הגעת עד " + reached.name : "המכתב יחכה לסיבוב הבא"))
                        .font(Gallery.serif(26)).foregroundStyle(Gallery.ochre)
                    CountUp(value: model.score, font: Gallery.display(60))
                    if banked > 0 {
                        Label("\(banked) מטבעות עברו לקופת עיר הדורות", systemImage: "circle.hexagongrid.circle.fill")
                            .font(.footnote.weight(.heavy)).foregroundStyle(Gallery.ochre)
                    }
                    RouteMap(at: at, progress: then ? 0 : model.into, visited: visited, past: then ? reached.past : nil)
                        .frame(height: 190)
                        .clipShape(.rect(cornerRadius: 20))
                        .environment(\.layoutDirection, .leftToRight)
                    if old != nil {
                        Picker("", selection: $then) {
                            Text("היום").tag(false)
                            Text("אז").tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        if then, let old {
                            Text(old.name + " · " + old.year).font(.headline)
                            Text(old.text).font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text(reached.name + " · " + reached.country).font(.headline)
                            ForEach(reached.facts, id: \.self) { fact in
                                Text(fact).font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                            }
                            Text("הלאה: " + next.name + ", " + legLine(reached, next))
                                .font(.footnote.weight(.heavy)).foregroundStyle(Gallery.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .foregroundStyle(Juice.ink)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Juice.paper, in: .rect(cornerRadius: 18))
                    Button { begin() } label: {
                        Text("להמשיך אל " + next.name).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ochre, text: Juice.ink)
                    HStack(spacing: 10) {
                        Button { atlas = true } label: {
                            Label("האטלס", systemImage: "globe.europe.africa.fill").frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        Button { dismiss() } label: {
                            Text("יציאה").frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                    }
                }
                .padding(20)
                .background(Color(hex: 0x17130E).opacity(0.94), in: .rect(cornerRadius: 30))
                .overlay { RoundedRectangle(cornerRadius: 30).strokeBorder(Gallery.ochre.opacity(0.4), lineWidth: 1) }
                .padding(.horizontal, 20)
                .padding(.vertical, 60)
                .environment(\.layoutDirection, .rightToLeft)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .transition(.opacity)
    }
}
