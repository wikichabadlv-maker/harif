import AVFoundation
import SwiftUI

/// Plays a recording, all of it or one span, at any speed, and tells where it
/// is and how loud it is right now, which is what moves the speakers' mouths.
@MainActor
final class Reel: ObservableObject {
    @Published private(set) var time = 0.0
    @Published private(set) var playing = false
    @Published private(set) var level = 0.0

    /// Listening is the whole point here, so quiet mode is asked about once and not obeyed in silence.
    static var overQuiet = false
    @Published var asking = false

    private var players: [String: AVAudioPlayer] = [:]
    private var player: AVAudioPlayer?
    private var clock: Timer?
    private var stop: Double?
    private var done: (() -> Void)?
    private var waiting: (() -> Void)?

    private func load(_ name: String) -> AVAudioPlayer? {
        if let ready = players[name] { return ready }
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a"),
              let fresh = try? AVAudioPlayer(contentsOf: url) else { return nil }
        fresh.enableRate = true
        fresh.isMeteringEnabled = true
        fresh.prepareToPlay()
        players[name] = fresh
        return fresh
    }

    func play(_ name: String, from: Double = 0, to: Double? = nil, rate: Float = 1, then: (() -> Void)? = nil) {
        if Sound.quiet, !Self.overQuiet {
            waiting = { [weak self] in self?.play(name, from: from, to: to, rate: rate, then: then) }
            asking = true
            return
        }
        waiting = nil
        pause()
        guard let next = load(name) else { then?(); return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = next
        next.rate = rate
        next.currentTime = from
        time = from
        stop = to
        done = then
        playing = next.play()
        tick()
    }

    func resume() {
        // Sound was refused before: the same button asks again.
        if let waiting { return waiting() }
        guard let player, !playing else { return }
        playing = player.play()
        tick()
    }

    /// He chose to hear in spite of quiet mode.
    func allow() {
        Self.overQuiet = true
        let next = waiting
        waiting = nil
        next?()
    }

    /// What was to be heard is kept, for when he changes his mind.
    func refuse() { asking = false }

    func pause() {
        player?.pause()
        clock?.invalidate()
        clock = nil
        playing = false
        level = 0
    }

    func close() {
        pause()
        done = nil
        Sound.release()
    }

    private func tick() {
        clock?.invalidate()
        let timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.beat() }
        }
        // It has to go on while a finger is down.
        RunLoop.main.add(timer, forMode: .common)
        clock = timer
    }

    private func beat() {
        guard let player else { return }
        let ended = !player.isPlaying
        if !ended { time = player.currentTime }
        player.updateMeters()
        let power = Double(player.averagePower(forChannel: 0))
        level = max(0, min(1, (power + 38) / 30))
        guard ended || stop.map({ player.currentTime >= $0 }) ?? false else { return }
        if ended { time = stop ?? player.duration }
        pause()
        let next = done
        done = nil
        next?()
    }

    /// For photographs: a moment in the middle, with nothing playing.
    func pose(at moment: Double) {
        time = moment
        level = 0.6
    }
}

extension View {
    /// Asks once before sound is made in quiet mode.
    func asksForSound(_ reel: Reel) -> some View {
        confirmationDialog("מצב שקט פעיל", isPresented: Binding(get: { reel.asking }, set: { reel.asking = $0 }), titleVisibility: .visible) {
            Button("להשמיע בכל זאת") { reel.allow() }
            Button("לא עכשיו", role: .cancel) { reel.refuse() }
        } message: {
            Text("כאן לומדים מהאזנה. המוזיקה שמתנגנת תיעצר.")
        }
    }
}
