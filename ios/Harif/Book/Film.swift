import AVFoundation
import SwiftUI

/// The short film of a chapter: a recorded voice, handmade scenes with a
/// camera that travels through them, and the few words that must stay.
struct Film: Codable {
    var seconds: Double
    var shots: [Shot]

    struct Shot: Codable {
        /// The picture, and the second it comes in.
        var p: String
        var t: Double
        /// The camera: from (across 0...1, zoom) to (across, zoom).
        var f: [Double]
        var s: [Line]
        /// A living scene instead of a picture, by the name of its clip.
        var v: String?
    }

    struct Line: Codable {
        var t: Double
        var say: String
        /// A word or a number that lands on the picture while this is said.
        var pop: String?
    }

    static let all: [String: Film] = {
        guard let url = Bundle.main.url(forResource: "book-films", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: Film].self, from: data)) ?? [:]
    }()

    static func of(_ number: Int) -> Film? { all["\(number)"] }

    /// The one picture a chapter is remembered by.
    static func face(_ number: Int) -> String {
        "book-" + (["hare", "purse", "glass", "web", "slide", "masks", "chair", "trays", "swap"][safe: number - 1] ?? (number == 17 ? "field" : "thread"))
    }

    /// The picture that goes with the proof.
    static func proof(_ number: Int) -> String {
        "book-" + (["lines", "eye", "glass", "soup", "hen", "masks", "chair", "bird", "knot"][safe: number - 1] ?? "coins")
    }
}

/// Plays the recording. In quiet mode, or if the recording is missing, a
/// plain clock runs instead and the words on the screen tell the story.
@MainActor
final class FilmDeck: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playing = false
    @Published private(set) var ended = false

    private let player: AVAudioPlayer?
    private let length: Double
    private var mark = 0.0
    private var since: Date?

    init(number: Int, length: Double) {
        let url = Sound.quiet ? nil : Bundle.main.url(forResource: "film-\(number)", withExtension: "m4a")
        player = url.flatMap { try? AVAudioPlayer(contentsOf: $0) }
        self.length = length
        super.init()
        player?.delegate = self
        player?.prepareToPlay()
    }

    var time: Double {
        if ended { return length }
        if let player { return player.currentTime }
        return min(length, mark + (since.map { Date.now.timeIntervalSince($0) } ?? 0))
    }

    func play() {
        if ended { ended = false; seek(0) }
        playing = true
        if let player {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
            player.play()
        } else {
            since = .now
            let mine = since
            Task {
                try? await Task.sleep(for: .seconds(max(0, length - mark)))
                if since == mine, playing { finish() }
            }
        }
    }

    func pause() {
        mark = time
        since = nil
        playing = false
        player?.pause()
    }

    func seek(_ to: Double) {
        let spot = min(max(0, to), length - 0.05)
        ended = false
        mark = spot
        player?.currentTime = spot
        if player == nil, playing { pause(); mark = spot; play() }
        objectWillChange.send()
    }

    func stop() {
        guard playing else { return }
        pause()
        if player != nil { Sound.release() }
    }

    private func finish() {
        playing = false
        ended = true
        since = nil
        if player != nil { Sound.release() }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.finish() }
    }
}

struct LoomFilm: View {
    var number: Int
    var title: String
    var film: Film
    var button: String
    var close: (() -> Void)?
    var done: () -> Void

    @StateObject private var deck: FilmDeck
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.scenePhase) private var phase

    init(number: Int, title: String, film: Film, button: String, close: (() -> Void)? = nil, done: @escaping () -> Void) {
        self.number = number
        self.title = title
        self.film = film
        self.button = button
        self.close = close
        self.done = done
        _deck = StateObject(wrappedValue: FilmDeck(number: number, length: film.seconds))
    }

    var body: some View {
        VStack(spacing: 0) {
            TimelineView(.animation(paused: !deck.playing)) { _ in
                let now = deck.time
                VStack(spacing: 0) {
                    FilmStage(film: film, now: now, playing: deck.playing, still: still)
                        .overlay(alignment: .bottom) { pop(now) }
                    caption(now)
                    thread(now)
                }
            }
            controls
        }
        .background(Loom.night.ignoresSafeArea())
        .foregroundStyle(Loom.cream)
        .overlay(alignment: .topLeading) {
            HStack(spacing: 12) {
                if let close {
                    Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                        .buttonStyle(.glass).accessibilityLabel("סגירה")
                }
                Text(title).font(.subheadline.weight(.heavy)).foregroundStyle(Loom.cream)
                    .shadow(color: Loom.night, radius: 6).shadow(color: Loom.night, radius: 3)
            }
            .padding(.horizontal, 16).padding(.top, 8)
        }
        .onAppear {
            if Stagehand.screen == "book" && Stagehand.demo { deck.seek(film.seconds * 0.62) } else { deck.play() }
        }
        .onDisappear { deck.stop() }
        .onChange(of: phase) { if phase == .background { deck.pause() } }
        .onChange(of: deck.ended) { if deck.ended { Juice.success() } }
    }

    private func shot(_ now: Double) -> Int { film.shots.lastIndex { $0.t <= now } ?? 0 }

    @ViewBuilder
    private func pop(_ now: Double) -> some View {
        let line = film.shots[shot(now)].s.last { $0.t <= now }
        ZStack {
            if let line, let word = line.pop {
                Text(word)
                    .font(Gallery.display(word.count > 9 ? 40 : 64)).lineLimit(2).minimumScaleFactor(0.5).multilineTextAlignment(.center)
                    .foregroundStyle(Loom.gold)
                    .shadow(color: Loom.night, radius: 3).shadow(color: Loom.night, radius: 14).shadow(color: Loom.gold.opacity(0.35), radius: 26)
                    .padding(.horizontal, 24).padding(.bottom, 6)
                    .id(line.t)
                    .transition(still ? .opacity : .asymmetric(insertion: .scale(scale: 0.4).combined(with: .opacity).combined(with: .offset(y: 30)), removal: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.62), value: line?.t)
        .accessibilityHidden(true)
    }

    /// The whole thought stays on the screen, and the sentence being said is lit.
    private func caption(_ now: Double) -> some View {
        let shot = film.shots[shot(now)]
        let current = shot.s.lastIndex { $0.t <= now } ?? 0
        var words = AttributedString()
        for (index, line) in shot.s.enumerated() {
            var part = AttributedString(line.say + (index == shot.s.count - 1 ? "" : " "))
            part.foregroundColor = index == current ? Loom.cream : Loom.cream.opacity(index < current ? 0.5 : 0.22)
            words += part
        }
        return ViewThatFits(in: .vertical) {
            Text(words).font(Gallery.serif(24)).lineSpacing(5)
            Text(words).font(Gallery.serif(20)).lineSpacing(3)
            Text(words).font(Gallery.serif(17)).lineSpacing(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 24).padding(.top, 12)
        .frame(height: 200)
        .id(shot.t)
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.35), value: shot.t)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    /// The golden thread is the time line. Every part of the film is a bead on it.
    private func thread(_ now: Double) -> some View {
        GeometryReader { box in
            let width = box.size.width
            let share = CGFloat(now / film.seconds)
            Canvas { context, size in
                func path(to end: CGFloat) -> Path {
                    Path { path in
                        for step in 0...Int(max(1, end * 80)) {
                            let t = CGFloat(step) / 80
                            let point = CGPoint(x: size.width * (1 - t), y: size.height / 2 + sin(t * 26) * 4)
                            if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                        }
                    }
                }
                context.stroke(path(to: 1), with: .color(Loom.quiet.opacity(0.35)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 6]))
                context.stroke(path(to: share), with: .color(Loom.gold), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                for shot in film.shots {
                    let t = CGFloat(shot.t / film.seconds)
                    let on = shot.t <= now
                    let radius: CGFloat = on ? 6 : 4.5
                    let middle = CGPoint(x: min(size.width - 6, max(6, size.width * (1 - t))), y: size.height / 2 + sin(t * 26) * 4)
                    context.fill(Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)), with: .color(on ? Loom.gold : Loom.table))
                    if !on { context.stroke(Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)), with: .color(Loom.quiet), lineWidth: 1.5) }
                }
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { deck.seek(film.seconds * Double(1 - $0.location.x / width)) })
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: 34).padding(.horizontal, 26)
        .accessibilityElement()
        .accessibilityLabel("מיקום בסרט")
        .accessibilityValue("\(Int(now)) שניות מתוך \(Int(film.seconds))")
        .accessibilityAdjustableAction { deck.seek(deck.time + ($0 == .increment ? 5 : -5)) }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                Juice.tap()
                deck.playing ? deck.pause() : deck.play()
            } label: {
                Image(systemName: deck.playing ? "pause.fill" : (deck.ended ? "arrow.counterclockwise" : "play.fill"))
                    .font(.title2.weight(.bold)).foregroundStyle(Loom.night).contentTransition(.symbolEffect(.replace))
                    .frame(width: 58, height: 58).background(Loom.gold, in: .circle)
            }
            .buttonStyle(Press())
            .accessibilityLabel(deck.playing ? "עצירה" : (deck.ended ? "מההתחלה" : "ניגון"))
            Button { deck.stop(); done() } label: {
                Text(deck.ended ? button : "לדלג").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
                    .foregroundStyle(deck.ended ? .white : Loom.cream)
                    .background(deck.ended ? Gallery.red : Loom.table, in: .capsule)
                    .contentTransition(.opacity)
            }
            .buttonStyle(Press())
            .animation(Gallery.land, value: deck.ended)
        }
        .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 12)
    }
}

/// The picture itself. The scene is wider than the phone, so the camera
/// travels through it, and one scene melts into the next.
private struct FilmStage: View {
    var film: Film
    var now: Double
    var playing: Bool
    var still: Bool

    var body: some View {
        GeometryReader { box in
            let index = film.shots.lastIndex { $0.t <= now } ?? 0
            ZStack {
                if index > 0, now - film.shots[index].t < 1 { picture(index - 1, box.size).id(index - 1) }
                picture(index, box.size).id(index)
                    .opacity(index == 0 || film.shots[index - 1].p == film.shots[index].p ? 1 : min(1, (now - film.shots[index].t) / 0.9))
                if !still { dust }
                LinearGradient(stops: [.init(color: Loom.night.opacity(0.7), location: 0), .init(color: .clear, location: 0.2),
                                       .init(color: .clear, location: 0.62), .init(color: Loom.night, location: 1)], startPoint: .top, endPoint: .bottom)
            }
            .frame(width: box.size.width, height: box.size.height)
            .clipped()
        }
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea(edges: .top)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func picture(_ index: Int, _ size: CGSize) -> some View {
        let shot = film.shots[index]
        let end = index + 1 < film.shots.count ? film.shots[index + 1].t + 1 : film.seconds
        let raw = min(1, max(0, (now - shot.t) / max(0.1, end - shot.t)))
        let share = still ? 0.5 : CGFloat(raw * raw * (3 - 2 * raw))
        if let clip = shot.v, !still, shot.f.count == 4, let url = Bundle.main.url(forResource: clip, withExtension: "mp4") {
            // A living scene is ten seconds long, and the camera follows what happens in it.
            let run = CGFloat(min(1, max(0, (now - shot.t) / 10)))
            let across = CGFloat(shot.f[0]) + CGFloat(shot.f[2] - shot.f[0]) * run * run * (3 - 2 * run)
            let height = size.height * (1 + 0.06 * share)
            let width = max(size.width, height * 1.6)
            let room = max(0, (width - size.width) / 2)
            ClipLayer(url: url, playing: playing && now < end)
                .frame(width: width, height: height)
                .offset(x: max(-room, min(room, width * (0.5 - across))))
                .frame(width: size.width, height: size.height)
                .clipped()
        } else if let image = UIImage(named: "book-" + shot.p), shot.f.count == 4 {
            let across = CGFloat(shot.f[0]) + CGFloat(shot.f[2] - shot.f[0]) * share
            let zoom = CGFloat(shot.f[1]) + CGFloat(shot.f[3] - shot.f[1]) * share
            let height = size.height * zoom
            let width = max(size.width, height * image.size.width / image.size.height)
            let room = max(0, (width - size.width) / 2)
            Image(uiImage: image).resizable().scaledToFill()
                .frame(width: width, height: height)
                .offset(x: max(-room, min(room, width * (0.5 - across))))
                .frame(width: size.width, height: size.height)
                .clipped()
        }
    }

    /// Motes of light in the lamp's beam.
    private var dust: some View {
        Canvas { context, size in
            for mote in 0..<26 {
                let seed = Double(mote) * 12.9898
                let drift = (seed * 0.37 + now * (0.008 + 0.012 * abs(sin(seed)))).truncatingRemainder(dividingBy: 1)
                let x = (abs(sin(seed * 3.1)) + sin(now * 0.3 + seed) * 0.03) * size.width
                let y = (1 - drift) * size.height
                let glow = 0.12 + 0.4 * abs(sin(now * 0.7 + seed))
                let radius = 0.8 + 1.8 * abs(cos(seed * 1.7))
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(Loom.gold.opacity(glow)))
            }
        }
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
    }
}

/// A silent clip that fills its frame. It plays once and rests on its last
/// picture, so that a long sentence never makes the scene start over.
private struct ClipLayer: UIViewRepresentable {
    var url: URL
    var playing: Bool

    final class Screen: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        let player = AVPlayer()
        func load(_ url: URL) {
            player.replaceCurrentItem(with: AVPlayerItem(url: url))
            player.isMuted = true
            player.actionAtItemEnd = .pause
            player.preventsDisplaySleepDuringVideoPlayback = false
            let layer = layer as? AVPlayerLayer
            layer?.player = player
            layer?.videoGravity = .resizeAspectFill
        }
    }

    func makeUIView(context: Context) -> Screen {
        let screen = Screen()
        screen.load(url)
        if playing { screen.player.play() }
        return screen
    }

    func updateUIView(_ screen: Screen, context: Context) {
        if playing, screen.player.rate == 0, screen.player.currentTime().seconds < (screen.player.currentItem?.duration.seconds ?? 0) - 0.1 { screen.player.play() }
        if !playing { screen.player.pause() }
    }

    static func dismantleUIView(_ screen: Screen, coordinator: ()) { screen.player.pause() }
}

// MARK: His own voice

/// He explains the chapter aloud and hears himself back. The recording stays
/// on the phone, one per chapter, so that in two weeks he can hear the change.
@MainActor
final class Echo: NSObject, ObservableObject, AVAudioPlayerDelegate {
    enum State { case idle, recording, playing }
    @Published private(set) var state: State = .idle
    @Published private(set) var level: CGFloat = 0
    @Published private(set) var seconds = 0
    @Published private(set) var refused = false
    @Published private(set) var exists: Bool

    private let url: URL
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var watch: Task<Void, Never>?

    convenience init(number: Int) { self.init(key: "\(number)") }

    init(key: String) {
        let folder = URL.documentsDirectory.appending(path: "book-voice")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: "\(key).m4a")
        exists = FileManager.default.fileExists(atPath: url.path)
    }

    static func has(_ number: Int) -> Bool {
        FileManager.default.fileExists(atPath: URL.documentsDirectory.appending(path: "book-voice/\(number).m4a").path)
    }

    func record() async {
        guard await AVAudioApplication.requestRecordPermission() else { refused = true; return }
        refused = false
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: Sound.quiet ? [.defaultToSpeaker, .mixWithOthers] : [.defaultToSpeaker])
        try? session.setActive(true)
        let settings: [String: Any] = [AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1, AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue]
        guard let recorder = try? AVAudioRecorder(url: url, settings: settings) else { return }
        recorder.isMeteringEnabled = true
        guard recorder.record(forDuration: 120) else { return }
        self.recorder = recorder
        state = .recording
        watch = Task {
            while !Task.isCancelled, recorder.isRecording {
                recorder.updateMeters()
                level = CGFloat(max(0, min(1, (recorder.averagePower(forChannel: 0) + 45) / 45)))
                seconds = Int(recorder.currentTime)
                try? await Task.sleep(for: .milliseconds(60))
            }
            if !Task.isCancelled { stop() }
        }
    }

    func play() {
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        player.delegate = self
        self.player = player
        state = .playing
        player.play()
    }

    func stop() {
        guard state != .idle else { return }
        watch?.cancel()
        recorder?.stop()
        player?.stop()
        recorder = nil
        player = nil
        level = 0
        state = .idle
        exists = FileManager.default.fileExists(atPath: url.path)
        Sound.release()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.stop() }
    }
}

struct EchoBar: View {
    var ask: String
    /// In the sheet of a chapter the old recording is only heard.
    var only = false
    var ground = Loom.table
    var ink = Loom.cream

    @StateObject private var echo: Echo

    init(number: Int, ask: String, only: Bool = false) {
        self.ask = ask
        self.only = only
        _echo = StateObject(wrappedValue: Echo(number: number))
    }

    /// One recording for one question, on the paper it stands on.
    init(key: String, ask: String, ground: Color = Loom.table, ink: Color = Loom.cream) {
        self.ask = ask
        self.ground = ground
        self.ink = ink
        _echo = StateObject(wrappedValue: Echo(key: key))
    }

    var body: some View {
        HStack(spacing: 14) {
            if !only {
                Button {
                    Juice.tap(.medium)
                    if echo.state == .recording { echo.stop() } else { echo.stop(); Task { await echo.record() } }
                } label: {
                    ZStack {
                        Circle().fill(Loom.coral.opacity(0.35)).scaleEffect(1 + echo.level * 0.55)
                        Circle().fill(Loom.coral)
                        Image(systemName: echo.state == .recording ? "stop.fill" : "mic.fill").font(.title2.weight(.bold)).foregroundStyle(Loom.night)
                    }
                    .frame(width: 58, height: 58)
                    .animation(.easeOut(duration: 0.08), value: echo.level)
                }
                .buttonStyle(Press())
                .accessibilityLabel(echo.state == .recording ? "לסיים את ההקלטה" : "להקליט")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(echo.state == .recording ? "מקליט · \(echo.seconds / 60):\(String(format: "%02d", echo.seconds % 60))" : (echo.exists && !only ? "ההסבר שלך נשמר" : ask))
                    .font(.headline).monospacedDigit()
                Text(echo.refused ? "אין גישה למיקרופון. אפשר לאשר בהגדרות הטלפון." : (echo.exists ? "ההקלטה נשארת רק בטלפון" : "חצי דקה מספיקה. ההקלטה נשארת רק בטלפון"))
                    .font(.footnote).foregroundStyle(echo.refused ? Loom.coral : ink.opacity(0.65))
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if echo.exists, echo.state != .recording {
                Button {
                    Juice.tap()
                    echo.state == .playing ? echo.stop() : echo.play()
                } label: {
                    Image(systemName: echo.state == .playing ? "stop.fill" : "play.fill").font(.title3.weight(.bold)).foregroundStyle(Loom.night)
                        .frame(width: 46, height: 46).background(Loom.mint, in: .circle)
                }
                .buttonStyle(Press())
                .accessibilityLabel(echo.state == .playing ? "עצירה" : "לשמוע את עצמי")
            }
        }
        .foregroundStyle(ink)
        .padding(16).background(ground, in: .rect(cornerRadius: 24))
        .onDisappear { echo.stop() }
    }
}
