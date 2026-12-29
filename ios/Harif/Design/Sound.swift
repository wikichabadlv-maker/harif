import AVFoundation

/// Small game sounds, made from sine waves and noise when the app starts,
/// so nothing has to be bundled. They follow the phone's silent switch.
@MainActor
final class Sound {
    static let shared = Sound()

    enum Effect: CaseIterable { case coin, jump, slide, crash, build, cheer, power, bag, tock, creak, snap, beads }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Effect: AVAudioPCMBuffer] = [:]
    private var turn = 0
    private var ready = false
    private let rate = 44_100.0

    static var muted: Bool {
        get { UserDefaults.standard.bool(forKey: "sound.off") }
        set { UserDefaults.standard.set(newValue, forKey: "sound.off") }
    }

    /// Quiet mode: the app makes no sound at all and never takes the phone's
    /// audio, so music from another app plays on undisturbed.
    nonisolated static var quiet: Bool { UserDefaults.standard.bool(forKey: "quiet") }

    /// Called once at launch: until something has to be heard, the app only
    /// ever mixes with whatever is already playing.
    nonisolated static func settle() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    }

    /// Hands the phone's audio back, so music that was lowered for a spoken line comes up again.
    nonisolated static func release() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    static func play(_ effect: Effect, volume: Float = 1) { shared.play(effect, volume: volume) }

    /// Gets the speakers ready, for a sound that has to land on an exact moment.
    static func warm() {
        guard !quiet, !muted else { return }
        shared.prepare()
        if !shared.engine.isRunning { try? shared.engine.start() }
    }

    // MARK: The crier's voice

    private let crier = AVSpeechSynthesizer()

    static var crierMuted: Bool {
        get { UserDefaults.standard.bool(forKey: "crier.off") }
        set {
            UserDefaults.standard.set(newValue, forKey: "crier.off")
            if newValue { shared.crier.stopSpeaking(at: .immediate) }
        }
    }

    /// Says a line aloud in the phone's best Hebrew voice, if it has one.
    static func announce(_ text: String) { shared.announce(text) }

    private func announce(_ text: String) {
        guard !Self.quiet, !Self.muted, !Self.crierMuted else { return }
        let hebrew = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "he-IL" }
        guard let voice = hebrew.max(by: { $0.quality.rawValue < $1.quality.rawValue }) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        crier.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.53
        utterance.pitchMultiplier = 0.82
        crier.speak(utterance)
    }

    static func hush() { shared.crier.stopSpeaking(at: .immediate) }

    private struct Note {
        var from: Double
        var to: Double
        var length: Double
        var volume: Double
        var noise = 0.0
    }

    private func recipe(_ effect: Effect) -> [Note] {
        switch effect {
        case .coin: [Note(from: 988, to: 988, length: 0.06, volume: 0.35), Note(from: 1319, to: 1319, length: 0.2, volume: 0.35)]
        case .bag: [Note(from: 660, to: 660, length: 0.05, volume: 0.3), Note(from: 880, to: 880, length: 0.05, volume: 0.3), Note(from: 1319, to: 1319, length: 0.22, volume: 0.35)]
        case .jump: [Note(from: 280, to: 720, length: 0.18, volume: 0.3)]
        case .slide: [Note(from: 500, to: 200, length: 0.22, volume: 0.12, noise: 0.5)]
        case .crash: [Note(from: 140, to: 45, length: 0.4, volume: 0.55, noise: 0.6)]
        case .build: [Note(from: 180, to: 70, length: 0.16, volume: 0.6, noise: 0.15), Note(from: 520, to: 520, length: 0.1, volume: 0.2)]
        case .cheer: [523, 659, 784, 1047, 1319].map { Note(from: $0, to: $0, length: $0 > 1300 ? 0.32 : 0.09, volume: 0.32) }
        case .power: [Note(from: 440, to: 1560, length: 0.32, volume: 0.3)]
        // Felt on wood: low, short, almost no ring.
        case .tock: [Note(from: 230, to: 120, length: 0.1, volume: 0.75, noise: 0.1)]
        // Yarn under strain: dry little grains, no two of the same height.
        case .creak: [172.0, 236, 188, 262, 204, 248].map { Note(from: $0, to: $0 * 0.82, length: 0.026, volume: 0.24, noise: 0.42) }
        case .snap: [Note(from: 2100, to: 600, length: 0.03, volume: 0.5, noise: 0.6), Note(from: 250, to: 90, length: 0.14, volume: 0.6, noise: 0.1)]
        // Glass on glass in a wooden tray.
        case .beads: [2350.0, 3100, 2700, 3400, 2500, 2950, 3250, 2600].map { Note(from: $0, to: $0 * 0.98, length: 0.034, volume: 0.14, noise: 0.16) }
        }
    }

    private func render(_ notes: [Note], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let total = notes.reduce(0) { $0 + $1.length }
        let frames = AVAudioFrameCount(total * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        var index = 0
        var phase = 0.0
        for note in notes {
            let count = Int(note.length * rate)
            for step in 0..<count where index < Int(frames) {
                let t = Double(step) / Double(max(1, count))
                let frequency = note.from * pow(note.to / note.from, t)
                phase += 2 * .pi * frequency / rate
                // A soft attack and a falling tail keep the tone from clicking.
                let envelope = min(1, t * 40) * pow(1 - t, 1.6)
                let tone = sin(phase) + 0.3 * sin(phase * 2)
                let hiss = note.noise > 0 ? Double.random(in: -1...1) * note.noise : 0
                samples[index] = Float((tone * (1 - note.noise) + hiss) * envelope * note.volume)
                index += 1
            }
        }
        return buffer
    }

    private func prepare() {
        guard !ready else { return }
        ready = true
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for effect in Effect.allCases { buffers[effect] = render(recipe(effect), format: format) }
        for _ in 0..<5 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        engine.mainMixerNode.outputVolume = 0.8
    }

    private func play(_ effect: Effect, volume: Float) {
        guard !Self.quiet, !Self.muted else { return }
        prepare()
        guard let buffer = buffers[effect], !players.isEmpty else { return }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        let player = players[turn % players.count]
        turn += 1
        player.stop()
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
    }
}
