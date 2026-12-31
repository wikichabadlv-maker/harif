import SwiftUI

/// "השליח": an endless runner, plainly a game. A courier carries a letter
/// around the real world, city to city. Swipe sideways to change lane, up
/// to jump, down to slide. Coins go to the city's treasury.
final class RunnerModel {
    enum Kind { case barrel, cart, barrier, beam, coin, magnet, boots, scroll }

    struct Item {
        var id = 0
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
    private var made = 0
    private let lock = NSLock()

    private func add(_ kind: Kind, lane: Int, z: Double, lift: Double = 0) {
        made += 1
        items.append(Item(id: made, kind: kind, lane: lane, z: z, lift: lift))
    }

    /// One leg of the journey, from a city to the next.
    static let legLength = 420.0
    var leg: Int { Int(distance / Self.legLength) }
    var into: Double { distance.truncatingRemainder(dividingBy: Self.legLength) / Self.legLength }
    var score: Int { Int(distance) + coins * 5 + scrolls * 50 }

    func reset(shield: Bool) {
        lock.lock(); defer { lock.unlock() }
        items = []
        lane = 1; x = 0; height = 0; rise = 0; slide = 0
        distance = 0; speed = 10; coins = 0; scrolls = 0
        magnet = 0; boots = shield ? 6 : 0
        spawned = 30; last = nil; crashed = false; flash = 0
        running = true
    }

    /// A right answer after a fall: back on the road where he fell, with a clear stretch ahead.
    func revive() {
        lock.lock(); defer { lock.unlock() }
        items.removeAll { $0.z > distance - 2 && $0.z < distance + 28 && $0.kind != .coin }
        crashed = false
        running = true
        last = nil
        rise = 0; height = 0; slide = 0
        boots = 2.5
        flash = 0.8
    }

    func move(_ by: Int) {
        lock.lock(); defer { lock.unlock() }
        guard running else { return }
        lane = min(2, max(0, lane + by))
    }

    func jump() {
        lock.lock(); defer { lock.unlock() }
        guard running, height < 0.05 else { return }
        rise = 7.6
        slide = 0
    }

    func duck() {
        lock.lock(); defer { lock.unlock() }
        guard running else { return }
        if height > 0.05 { rise = -14 } else { slide = 0.8 }
    }

    /// Advances the world to `now`. Returns what happened, for the haptics.
    enum Event { case none, coin, power, scroll, crash }

    func step(to now: Date) -> Event {
        lock.lock(); defer { lock.unlock() }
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
        items.removeAll { $0.z < distance - 10 || ($0.taken && $0.kind != .barrel && $0.kind != .cart) }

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
                default: scrolls += 1; event = .scroll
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
            add(.coin, lane: lane, z: z + Double(index) * 1.8, lift: arc ? sin(t * .pi) * 1.1 : 0)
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
            add(Bool.random() ? .barrel : .cart, lane: lanes[0], z: z)
            coins(lane: lanes[1], from: z - 3, count: 5)
        case 4, 5:
            add(.barrel, lane: lanes[0], z: z)
            add(.cart, lane: lanes[1], z: z)
            coins(lane: lanes[2], from: z - 2, count: 4)
        case 6:
            for lane in 0..<3 { add(.barrier, lane: lane, z: z) }
            coins(lane: lanes[0], from: z - 3.6, count: 5, arc: true)
        case 7:
            for lane in 0..<3 { add(.beam, lane: lane, z: z) }
            coins(lane: lanes[0], from: z - 2, count: 3)
        case 8:
            add(.cart, lane: lanes[0], z: z)
            add(.barrier, lane: lanes[1], z: z)
            add(.beam, lane: lanes[2], z: z)
        default:
            let gift: Kind = [.magnet, .boots, .scroll, .scroll].randomElement() ?? .scroll
            add(gift, lane: lanes[0], z: z, lift: 0.5)
            add(.barrel, lane: lanes[1], z: z + 4)
        }
        spawned += max(13, speed * (1.25 - 0.35 * hard)) + Double.random(in: 0...4)
    }
}

/// A question that can put a fallen courier back on his feet.
struct RunnerAsk: Identifiable {
    let id = UUID()
    var field: String
    var cue: String
    var answer: String
    var choices: [String]
    var atom: String?
    var asked = Date.now
}

struct RunnerGame: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var mind: Mind
    @State private var asks: [RunnerAsk] = []
    @State private var solved = 0
    @State private var picked: String?
    @State private var falls = 0
    @State private var note: String?
    @State private var told = 0
    @AppStorage("runner.best") private var best = 0
    @AppStorage("runner.journey") private var journey = "world"
    /// The city the courier last reached on this road; the next run sets out from it.
    @State private var at = 0
    @State private var stamps = ""
    @State private var model = RunnerModel()
    @State private var world = RunnerWorld()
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
            TimelineView(.periodic(from: .now, by: 0.1)) { _ in
                Color.white.opacity(model.flash * 0.45)
            }
            .background { RunnerStage(world: world) }
            .ignoresSafeArea()
            .contentShape(.rect)
            .gesture(swipe)

            VStack(spacing: 10) {
                hud
                if let arrival { arrivalCard(arrival).transition(.move(edge: .top).combined(with: .opacity)) }
                if let note, arrival == nil, started, !over { noteCard(note).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer()
                if !started {
                    roads
                    startCard
                }
            }
            .padding(.horizontal, 16)
            if solved < asks.count { rescueCard(asks[solved]) }
            if over { endCard }
            if over && record { Confetti().allowsHitTesting(false) }
        }
        .environment(\.layoutDirection, .leftToRight)
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
        .onAppear {
            load()
            stage()
            world.model = model
            world.origin = origin
            world.onEvent = { react($0) }
        }
        .onChange(of: origin) { _, now in world.origin = now }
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
        falls = 0
        asks = []
        note = nil
        let inspired = Date.now.timeIntervalSince1970 - UserDefaults.standard.double(forKey: City.inspiredKey) < 7200
        model.reset(shield: inspired)
    }

    private func react(_ event: RunnerModel.Event) {
        switch event {
        case .coin:
            world.sparkle(lane: model.x, height: model.height)
            Juice.tap(.soft)
            Sound.play(.coin)
        case .power:
            Juice.tap(.heavy)
            Sound.play(.power)
        case .scroll:
            Juice.tap(.heavy)
            Sound.play(.power)
            unroll()
        case .crash:
            Juice.failure()
            Sound.play(.crash)
            falls += 1
            // The first fall costs one right answer, the second two, the third three. Then the run is over.
            let made = falls <= 3 ? questions(falls) : []
            if made.count == falls {
                solved = 0
                picked = nil
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(900))
                    withAnimation(Gallery.snap) { asks = made }
                }
            } else {
                finish()
            }
        case .none: break
        }
        if model.running, model.leg != seenLeg {
            seenLeg = model.leg
            arrive()
        }
    }

    /// A scroll picked up on the road tells one thing about the city ahead, aloud, so the eyes stay on the road.
    private func unroll() {
        let facts = to.facts
        guard !facts.isEmpty else { return }
        let fact = facts[told % facts.count]
        told += 1
        Sound.announce(to.name + ". " + fact)
        withAnimation(Gallery.land) { note = fact }
        Task {
            try? await Task.sleep(for: .seconds(6))
            if note == fact { withAnimation(Gallery.snap) { note = nil } }
        }
    }

    private func noteCard(_ fact: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "scroll.fill").foregroundStyle(Gallery.ochre)
            VStack(alignment: .leading, spacing: 2) {
                Text("מגילה: " + to.name).font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text(fact).font(.footnote.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Juice.ink)
        .padding(12)
        .background(Juice.paper.opacity(0.94), in: .rect(cornerRadius: 18))
        .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
        .environment(\.layoutDirection, .rightToLeft)
        .allowsHitTesting(false)
    }

    private func finish() {
        record = model.score > best
        if record { best = model.score }
        banked = model.coins
        City.deposit(coins: model.coins)
        withAnimation(Gallery.land.delay(0.3)) { over = true }
    }

    // MARK: Rescue

    /// Questions from different fields: the road itself, and whatever is being learned.
    private func questions(_ count: Int) -> [RunnerAsk] {
        var made: [RunnerAsk] = []
        let stops = RunnerRoute.stops
        if let stop = stops.randomElement() {
            let land = RunnerRoute.current.id == "world" || RunnerRoute.current.id == "capitals"
            let kind = land ? Int.random(in: 0..<3) : 2
            let pick: (RunnerStop) -> String = { kind == 0 ? $0.country : (kind == 1 ? $0.continent : $0.landmark) }
            let right = pick(stop)
            let others = Set(stops.map(pick)).subtracting([right]).shuffled().prefix(3)
            if others.count >= 2 {
                let cue = kind == 0 ? "באיזו מדינה נמצאת \(stop.name)?" : (kind == 1 ? "באיזו יבשת נמצאת \(stop.name)?" : "מה מחכה לשליח ב\(stop.name)?")
                made.append(RunnerAsk(field: "גאוגרפיה", cue: cue, answer: right, choices: ([right] + others).shuffled()))
            }
        }
        let names: [Atom.World: String] = [.history: "היסטוריה", .chabad: "חב״ד", .english: "אנגלית", .math: "חשבון", .ux: "חוויית משתמש", .studio: "עיצוב מוצר"]
        let pool = mind.gamePool(minimum: 8) { atom in
            atom.lures.count >= 2 && atom.generator == nil && atom.audio == nil && atom.answer.count < 48 && atom.cue.count < 110
        }
        for field in Atom.World.allCases.shuffled() {
            guard let atom = pool.filter({ $0.world == field }).randomElement() else { continue }
            made.append(RunnerAsk(field: names[field] ?? "", cue: atom.cue, answer: atom.answer,
                                  choices: ([atom.answer] + atom.lures.shuffled().prefix(3)).shuffled(), atom: atom.id))
        }
        return Array(made.shuffled().prefix(count))
    }

    private func answer(_ ask: RunnerAsk, _ choice: String) {
        guard picked == nil else { return }
        let right = choice == ask.answer
        withAnimation(Gallery.snap) { picked = choice }
        if let atom = ask.atom {
            _ = mind.answer(atom, correct: right, latency: Date.now.timeIntervalSince(ask.asked), probe: .recognize, inGame: true)
        }
        if right { Juice.success() } else { Juice.failure() }
        Task { @MainActor in
            // A wrong answer stays on screen longer: the right one is lit.
            try? await Task.sleep(for: .milliseconds(right ? 550 : 1900))
            picked = nil
            guard right else {
                withAnimation(Gallery.snap) { asks = [] }
                finish()
                return
            }
            if solved + 1 >= asks.count {
                withAnimation(Gallery.snap) { asks = [] }
                solved = 0
                model.revive()
                Sound.play(.cheer)
            } else {
                asks[solved + 1].asked = .now
                withAnimation(Gallery.snap) { solved += 1 }
            }
        }
    }

    private func rescueCard(_ ask: RunnerAsk) -> some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "figure.fall").foregroundStyle(Gallery.red)
                    Text(asks.count == 1 ? "מעדת. תשובה נכונה אחת, ואתה שוב על הדרך" : "מעדת. \(asks.count) תשובות נכונות, ואתה שוב על הדרך")
                        .font(.caption.bold()).foregroundStyle(Gallery.red)
                }
                HStack {
                    Text(ask.field).font(.caption.weight(.heavy))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Gallery.ochre.opacity(0.3), in: .capsule)
                    Spacer()
                    if asks.count > 1 { Text("\(solved + 1) מתוך \(asks.count)").font(.caption.weight(.semibold)).opacity(0.6) }
                }
                .foregroundStyle(Juice.ink)
                Text(ask.cue).font(Gallery.serif(23)).foregroundStyle(Juice.ink)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ask.choices, id: \.self) { choice in
                    let right = choice == ask.answer
                    Button { answer(ask, choice) } label: {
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
            .id(ask.id)
        }
        .transition(.opacity)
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
        enum Shot { case run, start, atlas, end, arrive, rescue }
        let table: [(road: String, origin: Int, shot: Shot, distance: Double)] = [
            ("world", 0, .run, 130), ("world", 0, .run, 250), ("world", 3, .run, 300), ("world", 6, .arrive, 180),
            ("world", 0, .start, 0), ("world", 4, .atlas, 0), ("world", 7, .end, 330), ("world", 12, .run, 300),
            ("israel", 4, .start, 0), ("usa", 5, .end, 300), ("capitals", 30, .start, 0), ("israel", 6, .atlas, 0),
            ("usa", 1, .start, 0), ("israel", 5, .end, 200), ("capitals", 3, .end, 260), ("israel", 0, .run, 300),
            ("world", 7, .run, 300), ("world", 10, .run, 320), ("world", 13, .run, 300), ("world", 2, .rescue, 200),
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
        if photo.shot == .rescue {
            model.crashed = true
            asks = questions(2)
        }
        if photo.shot == .end {
            banked = 23
            over = true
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
