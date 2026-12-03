import SwiftUI

/// "השליח": an endless runner, plainly a game. A courier runs a letter down
/// one long road that passes through four ages. Swipe sideways to change
/// lane, up to jump, down to slide. Coins go to the city's treasury.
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

    static let eraLength = 450.0
    var era: Int { Int(distance / Self.eraLength) % 4 }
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

struct RunnerGame: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("runner.best") private var best = 0
    @State private var model = RunnerModel()
    @State private var over = false
    @State private var started = false
    @State private var record = false
    @State private var swiped = false
    @State private var banked = 0

    private static let eras = ["העת העתיקה", "ימי הביניים", "עידן התעשייה", "ימינו"]
    private static let skies: [[Color]] = [
        [Color(hex: 0xF2C14E), Color(hex: 0xF6E3B0)],
        [Color(hex: 0x2F6FDE), Color(hex: 0xBFD6F5)],
        [Color(hex: 0xE8452C), Color(hex: 0xF2C14E)],
        [Color(hex: 0x0E1430), Color(hex: 0x2F3F8F)],
    ]
    private static let grounds: [Color] = [Color(hex: 0xD9A857), Color(hex: 0x6F9A5B), Color(hex: 0x7A6A5E), Color(hex: 0x2B2F45)]
    private static let roads: [Color] = [Color(hex: 0xE9CF95), Color(hex: 0xB9A07A), Color(hex: 0x8C8279), Color(hex: 0x3D4257)]
    private static let scenery: [[String]] = [
        ["city-a-house", "city-a-palms", "city-a-market", "city-a-villa", "city-a-well", "city-a-gate"],
        ["city-m-house", "city-m-garden", "city-m-market", "city-m-forge", "city-m-fountain", "city-m-castle"],
        ["city-i-house", "city-i-park", "city-i-shop", "city-i-factory", "city-i-bandstand", "city-i-station"],
        ["city-n-flats", "city-n-plaza", "city-n-super", "city-n-office", "city-n-playground", "city-n-tower"],
    ]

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

            VStack {
                hud
                Spacer()
                if !started { startCard }
            }
            .padding(.horizontal, 16)
            if over { endCard }
            if over && record { Confetti() }
        }
        .environment(\.layoutDirection, .leftToRight)
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
        .onAppear(perform: stage)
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
    }

    private func stage() {
        guard Stagehand.screen == "runner" else { return }
        started = true
        model.reset(shield: Stagehand.stage == 1)
        model.distance = [120, 620, 1080][min(2, Stagehand.stage)]
        // A few frames of world so the photograph has things in it.
        var clock = Date.now
        _ = model.step(to: clock)
        for _ in 0..<40 {
            clock = clock.addingTimeInterval(0.03)
            _ = model.step(to: clock)
            if model.crashed { model.crashed = false; model.running = true }
        }
        model.running = false
    }

    // MARK: Drawing

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ now: Date) {
        let w = size.width, h = size.height
        let horizon = h * 0.40, feet = h * 0.84
        let era = model.era
        let into = model.distance.truncatingRemainder(dividingBy: RunnerModel.eraLength) / RunnerModel.eraLength

        // Sky, far skyline, ground.
        context.fill(Path(CGRect(x: 0, y: 0, width: w, height: horizon + 2)),
                     with: .linearGradient(Gradient(colors: Self.skies[era]), startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
        let backdrop = "run-sky-\(era)"
        if Juice.has(backdrop) {
            let side = max(w, horizon * 2)
            context.draw(Image(backdrop), in: CGRect(x: (w - side) / 2, y: horizon - side / 2, width: side, height: side))
        }
        context.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(Self.grounds[era]))

        func scale(_ z: Double) -> Double { 6 / (6 + max(-2.2, z)) }
        func ground(_ z: Double) -> Double { horizon + (feet - horizon) * scale(z) }
        let laneWidth = w * 0.30

        // The road, and its stripes rushing by.
        var road = Path()
        let far = scale(95), near = scale(-4)
        road.move(to: CGPoint(x: w / 2 - laneWidth * 1.6 * far, y: ground(95)))
        road.addLine(to: CGPoint(x: w / 2 + laneWidth * 1.6 * far, y: ground(95)))
        road.addLine(to: CGPoint(x: w / 2 + laneWidth * 1.6 * near, y: ground(-4)))
        road.addLine(to: CGPoint(x: w / 2 - laneWidth * 1.6 * near, y: ground(-4)))
        road.closeSubpath()
        context.fill(road, with: .color(Self.roads[era]))
        let offset = model.distance.truncatingRemainder(dividingBy: 6)
        var z = 96.0 - offset
        while z > -4 {
            let a = scale(z), b = scale(z - 2.2)
            for line in [-0.5, 0.5] {
                var stripe = Path()
                stripe.move(to: CGPoint(x: w / 2 + laneWidth * line * a - 2 * a, y: ground(z)))
                stripe.addLine(to: CGPoint(x: w / 2 + laneWidth * line * a + 2 * a, y: ground(z)))
                stripe.addLine(to: CGPoint(x: w / 2 + laneWidth * line * b + 2 * b, y: ground(z - 2.2)))
                stripe.addLine(to: CGPoint(x: w / 2 + laneWidth * line * b - 2 * b, y: ground(z - 2.2)))
                stripe.closeSubpath()
                context.fill(stripe, with: .color(.white.opacity(0.35)))
            }
            z -= 6
        }

        // Everything standing on the world, far to near.
        struct Sprite { var z: Double; var draw: (inout GraphicsContext) -> Void }
        var sprites: [Sprite] = []

        // Roadside buildings, borrowed from the city.
        let spacing = 11.0
        let first = (model.distance / spacing).rounded(.down)
        for step in 0..<9 {
            let index = Int(first) + step
            let at = Double(index) * spacing
            let ahead = at - model.distance
            let s = scale(ahead)
            let pieceEra = Int(at / RunnerModel.eraLength) % 4
            let names = Self.scenery[pieceEra]
            for side in [-1.0, 1.0] {
                let name = names[abs(index * 7 + (side > 0 ? 3 : 0)) % names.count]
                let width = w * 0.62 * s
                let cx = w / 2 + side * laneWidth * 2.55 * s
                let rect = CGRect(x: cx - width / 2, y: ground(ahead) - width * 0.86, width: width, height: width)
                sprites.append(Sprite(z: ahead + 0.01) { context in
                    if Juice.has(name) { context.draw(Image(name), in: rect) }
                    else {
                        context.fill(Path(roundedRect: rect.insetBy(dx: width * 0.2, dy: width * 0.15), cornerRadius: 6 * s),
                                     with: .color(.black.opacity(0.18)))
                    }
                })
            }
        }

        for item in model.items where !item.taken || item.kind == .barrel || item.kind == .cart {
            let ahead = item.z - model.distance
            guard ahead < 92 else { continue }
            let s = scale(ahead)
            let cx = w / 2 + Double(item.lane - 1) * laneWidth * s
            let base = ground(ahead)
            let kind = item.kind
            let lift = item.lift
            let spin = now.timeIntervalSinceReferenceDate * 4 + item.z
            let smashed = item.taken
            sprites.append(Sprite(z: ahead) { context in
                func art(_ name: String, width: Double, height: Double, up: Double = 0, tint: Color, round: Double = 8) {
                    let rect = CGRect(x: cx - width * s / 2, y: base - (height + up) * s, width: width * s, height: height * s)
                    if Juice.has(name) { context.draw(Image(name), in: rect) }
                    else { context.fill(Path(roundedRect: rect, cornerRadius: round * s), with: .color(tint)) }
                }
                let unit = laneWidth
                var layer = context
                if smashed { layer.opacity = 0.25 }
                switch kind {
                case .barrel:
                    let rect = CGRect(x: cx - unit * 0.42 * s, y: base - unit * 0.84 * s, width: unit * 0.84 * s, height: unit * 0.84 * s)
                    if Juice.has("run-barrel") { layer.draw(Image("run-barrel"), in: rect) }
                    else { layer.fill(Path(roundedRect: rect, cornerRadius: 12 * s), with: .color(Color(hex: 0x8A5A2B))) }
                case .cart:
                    let rect = CGRect(x: cx - unit * 0.5 * s, y: base - unit * 0.95 * s, width: unit * s, height: unit * s)
                    if Juice.has("run-cart") { layer.draw(Image("run-cart"), in: rect) }
                    else { layer.fill(Path(roundedRect: rect, cornerRadius: 10 * s), with: .color(Color(hex: 0x6B4423))) }
                case .barrier: art("run-barrier", width: unit * 1.02, height: unit * 0.6, tint: Gallery.red)
                case .beam: art("run-beam", width: unit * 1.02, height: unit * 1.02, up: unit * 0.25, tint: Color(hex: 0x6B4423).opacity(0.9))
                case .coin:
                    let radius = unit * 0.15 * s
                    let squash = abs(cos(spin))
                    let center = CGPoint(x: cx, y: base - (unit * 0.3 + lift * unit * 0.55) * s)
                    let rect = CGRect(x: center.x - radius * max(0.15, squash), y: center.y - radius, width: radius * 2 * max(0.15, squash), height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(Gallery.ochre))
                    context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.85)), lineWidth: max(0.5, 1.6 * s))
                case .magnet: art("run-magnet", width: unit * 0.5, height: unit * 0.5, up: unit * 0.25, tint: Gallery.red, round: 20)
                case .boots: art("run-boots", width: unit * 0.5, height: unit * 0.5, up: unit * 0.25, tint: Gallery.blue, round: 20)
                case .scroll: art("run-scroll", width: unit * 0.5, height: unit * 0.5, up: unit * 0.25, tint: Juice.paper, round: 20)
                }
            })
        }

        // The courier.
        let tall = laneWidth * 1.25
        let px = w / 2 + model.x * laneWidth
        let lift = model.height * laneWidth * 0.62
        let stride = Int(model.distance / 1.4) % 2 == 0
        let pose = model.crashed ? "run-slide" : (model.height > 0.05 ? "run-jump" : (model.slide > 0 ? "run-slide" : (stride ? "run-a" : "run-b")))
        let low = model.slide > 0 && model.height <= 0.05
        let glow = model.boots > 0
        sprites.append(Sprite(z: 0) { context in
            let shadow = CGRect(x: px - tall * 0.26, y: feet - tall * 0.05, width: tall * 0.52, height: tall * 0.12)
            context.fill(Path(ellipseIn: shadow), with: .color(.black.opacity(0.28)))
            let bob = stride ? 0.0 : tall * 0.025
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

        // Haze where one age gives way to the next, and the flash of a smash.
        if into > 0.94 || into < 0.03 {
            let strength = into > 0.9 ? (into - 0.94) / 0.06 : (0.03 - into) / 0.03
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.55 * strength)))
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
                        Text(Self.eras[model.era]).font(.caption.weight(.heavy)).opacity(0.85)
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

    private var startCard: some View {
        VStack(spacing: 8) {
            Text("השליח").font(Gallery.display(54))
            Text("מכתב אחד, דרך אחת, ארבעה עידנים.").font(.headline)
            Text("החלק לצדדים כדי לעבור נתיב, למעלה כדי לקפוץ, למטה כדי להחליק.")
                .font(.subheadline).opacity(0.85).multilineTextAlignment(.center)
            if best > 0 { Text("השיא שלך: \(best)").font(.caption.bold()).padding(.top, 2) }
            Text("החלק כדי לצאת לדרך").font(.subheadline.weight(.heavy))
                .padding(.horizontal, 18).padding(.vertical, 10)
                .background(Gallery.ochre, in: .capsule).foregroundStyle(Juice.ink)
                .padding(.top, 6)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.6), in: .rect(cornerRadius: 28))
        .padding(.bottom, 40)
        .environment(\.layoutDirection, .rightToLeft)
        .allowsHitTesting(false)
    }

    private var endCard: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(record ? "שיא חדש!" : "המכתב יחכה לסיבוב הבא").font(Gallery.serif(26)).foregroundStyle(Gallery.ochre)
                CountUp(value: model.score, font: Gallery.display(72))
                Text("\(Int(model.distance)) מטרים, עד \(Self.eras[model.era])").font(.subheadline).opacity(0.8)
                if banked > 0 {
                    Label("\(banked) מטבעות עברו לקופת עיר הדורות", systemImage: "circle.hexagongrid.circle.fill")
                        .font(.footnote.weight(.heavy)).foregroundStyle(Gallery.ochre)
                }
                Button { begin() } label: {
                    Text("עוד ריצה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ochre, text: Juice.ink)
                .padding(.top, 8)
                Button { dismiss() } label: {
                    Text("יציאה").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
            .padding(24)
            .background(Color(hex: 0x17130E).opacity(0.94), in: .rect(cornerRadius: 30))
            .overlay { RoundedRectangle(cornerRadius: 30).strokeBorder(Gallery.ochre.opacity(0.4), lineWidth: 1) }
            .padding(.horizontal, 28)
            .environment(\.layoutDirection, .rightToLeft)
        }
        .transition(.opacity)
    }
}
