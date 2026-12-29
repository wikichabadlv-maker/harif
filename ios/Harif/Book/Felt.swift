import AVFoundation
import CoreHaptics
import CoreMotion
import Synchronization
import SwiftUI
import UIKit

// The materials of the exhibits: a tone that is held like a string, a grain
// under the finger, a tray that knows it was shaken, and yarn that can be cut.

// MARK: A tone

/// What the audio thread reads. The main thread only stores two numbers in
/// it, so neither side ever waits for the other.
private final class Reed: @unchecked Sendable {
    let loud = Atomic<UInt32>(0)
    let pitch = Atomic<UInt32>(0)
    private let rate: Double
    private var level: Double = 0
    private var hertz: Double = 180
    private var phase: Double = 0
    private var breath: Double = 0
    private var dice: UInt32 = 2_463_534_242
    /// The loudest sample that may ever leave here, a third of full scale.
    private let ceiling: Double = 0.32

    init(rate: Double) { self.rate = rate }

    func fill(_ list: UnsafeMutablePointer<AudioBufferList>, _ count: Int) {
        let buffers = UnsafeMutableAudioBufferListPointer(list)
        let goal = Double(Float(bitPattern: loud.load(ordering: .relaxed)))
        let aim = Double(Float(bitPattern: pitch.load(ordering: .relaxed)))
        // About forty milliseconds to get anywhere: quick, and without a click.
        let ease: Double = 1 / (0.04 * rate)
        for frame in 0..<count {
            level += (goal - level) * ease
            if aim > 0 { hertz += (aim - hertz) * ease }
            phase += 2 * Double.pi * hertz / rate
            if phase > 2 * Double.pi { phase -= 2 * Double.pi }
            let sample = Float(next())
            for index in 0..<buffers.count {
                buffers[index].mData?.assumingMemoryBound(to: Float.self)[frame] = sample
            }
        }
    }

    /// A whisper is mostly breath; a shout is mostly voice, with an edge on it.
    private func next() -> Double {
        guard level > 0.0005 else { return 0 }
        dice ^= dice << 13
        dice ^= dice >> 17
        dice ^= dice << 5
        let hiss = Double(dice) / Double(UInt32.max) * 2 - 1
        breath += (hiss - breath) * 0.25
        let edge: Double = 0.15 + 0.45 * level
        let second: Double = sin(phase * 2) * edge
        let third: Double = sin(phase * 3) * edge * 0.6
        let voice: Double = (sin(phase) + second + third) / (1 + edge * 1.6)
        let mixed: Double = voice * level + breath * (1 - level) * 1.4
        // Loudness is heard in ratios, so equal steps of the hand are equal ratios here.
        let fade: Double = min(1, level * 20)
        let gain: Double = 0.02 * pow(ceiling / 0.02, level) * fade
        return max(-ceiling, min(ceiling, mixed * gain))
    }

    /// Made outside the main actor, because the audio thread is the one that calls it.
    static func node(_ reed: Reed, format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, count, list in
            reed.fill(list, Int(count))
            return noErr
        }
    }
}

/// A tone that follows the hand. It mixes with whatever is playing, never
/// passes its ceiling, and falls silent when nobody moves it.
@MainActor
final class Tone {
    private var engine: AVAudioEngine?
    private var reed: Reed?
    private var rest: Task<Void, Never>?

    /// `level` runs from 0, a whisper, to 1.
    func sound(_ level: Double, pitch: Double = 180) {
        guard !Sound.quiet, !Sound.muted else { hush(); return }
        guard wake(), let reed else { return }
        let held = Float(min(1, max(0.06, level)))
        reed.pitch.store(Float(pitch).bitPattern, ordering: .relaxed)
        reed.loud.store(held.bitPattern, ordering: .relaxed)
        rest?.cancel()
        rest = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            self?.hush()
        }
    }

    func hush() {
        rest?.cancel()
        guard let reed, let engine else { return }
        reed.loud.store(0, ordering: .relaxed)
        rest = Task {
            // Long enough for the ramp to reach silence.
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            engine.pause()
        }
    }

    private func wake() -> Bool {
        if engine == nil {
            let rate: Double = 44_100
            guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else { return false }
            Sound.settle()
            let fresh = Reed(rate: rate)
            let machine = AVAudioEngine()
            let node = Reed.node(fresh, format: format)
            machine.attach(node)
            machine.connect(node, to: machine.mainMixerNode, format: format)
            engine = machine
            reed = fresh
        }
        guard let engine else { return false }
        if !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return true
    }
}

// MARK: A grain

/// A rough texture under the finger whose strength follows a value. On a
/// phone that cannot do it, nothing happens.
@MainActor
final class Grain {
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private var rest: Task<Void, Never>?
    /// Which engine is meant when an old one reports late that it stopped.
    private var ticket = 0

    func feel(_ value: Double) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if player == nil { begin() }
        guard let player else { return }
        let strength = Float(min(1, max(0, value)))
        let knob = CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: strength, relativeTime: 0)
        do { try player.sendParameters([knob], atTime: CHHapticTimeImmediate) } catch { drop(); return }
        rest?.cancel()
        rest = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    func stop() {
        rest?.cancel()
        try? player?.stop(atTime: CHHapticTimeImmediate)
        engine?.stop(completionHandler: nil)
        drop()
    }

    private func drop() {
        ticket += 1
        player = nil
        engine = nil
    }

    private func begin() {
        do {
            let machine = try CHHapticEngine()
            machine.playsHapticsOnly = true
            let mine = ticket
            machine.stoppedHandler = { @Sendable [weak self] _ in
                Task { @MainActor in
                    guard let self, self.ticket == mine else { return }
                    self.drop()
                }
            }
            try machine.start()
            let made = try machine.makeAdvancedPlayer(with: CHHapticPattern(events: Self.weave(), parameters: []))
            made.loopEnabled = true
            made.loopEnd = 1
            try made.start(atTime: CHHapticTimeImmediate)
            engine = machine
            player = made
        } catch { drop() }
    }

    /// One second of twisted fibre: a soft hum, and uneven catches over it.
    private static func weave() -> [CHHapticEvent] {
        let soft = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4)
        let dull = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
        var events = [CHHapticEvent(eventType: .hapticContinuous, parameters: [soft, dull], relativeTime: 0, duration: 1)]
        for step in 0..<22 {
            let strong = Float(0.45 + 0.5 * Double((step * 37) % 11) / 11)
            let force = CHHapticEventParameter(parameterID: .hapticIntensity, value: strong)
            let edge = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.55)
            events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [force, edge], relativeTime: Double(step) * 0.045))
        }
        return events
    }
}

// MARK: The body of the phone

@MainActor
enum Motion {
    /// One for the whole app, as the system asks.
    static let manager = CMMotionManager()
}

/// Tells when the phone was really shaken, and not just picked up.
@MainActor
final class Shaker {
    private var last: Double = 0
    private var quiet: Double = 0
    private var hit: (() -> Void)?

    func start(_ hit: @escaping () -> Void) {
        self.hit = hit
        let manager = Motion.manager
        guard manager.isAccelerometerAvailable, !manager.isAccelerometerActive else { return }
        manager.accelerometerUpdateInterval = 1.0 / 50
        manager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let data else { return }
            let a = data.acceleration
            let force = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            let time = data.timestamp
            MainActor.assumeIsolated { self?.take(force, time) }
        }
    }

    func stop() {
        guard hit != nil else { return }
        hit = nil
        Motion.manager.stopAccelerometerUpdates()
    }

    /// Two hard jolts close together are a shake; one is a table.
    private func take(_ force: Double, _ time: Double) {
        guard force > 1.9, time > quiet, time - last > 0.09 else { return }
        if time - last < 0.6 {
            quiet = time + 1.6
            last = 0
            hit?()
        } else { last = time }
    }
}

// MARK: A finger that moves sideways

/// A drag that begins only when the finger sets off sideways, so a page that
/// scrolls up and down is never caught by it. Attach it inside the view that
/// sets the layout direction: places are measured in the view it sits on.
struct Sideways: UIGestureRecognizerRepresentable {
    var changed: (CGPoint) -> Void
    var ended: () -> Void = {}

    final class Judge: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let way = pan.velocity(in: pan.view)
            return abs(way.x) > abs(way.y) * 1.2
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Judge { Judge() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed: changed(context.converter.localLocation)
        case .ended, .cancelled, .failed: ended()
        default: break
        }
    }
}

// MARK: Yarn

/// A short length of three-ply yarn, hanging. Cut, it frays into two ends.
struct Ply: View {
    var color: Color
    var cut = false

    var body: some View {
        Canvas { context, size in
            for fibre in 0..<3 {
                let shade = color.opacity(0.95 - Double(fibre) * 0.22)
                let style = StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
                if cut {
                    let end: CGFloat = min(size.height * 0.42, 26)
                    context.stroke(Self.fibre(fibre, from: 0, to: end, middle: size.width / 2, fray: 1), with: .color(shade), style: style)
                } else {
                    context.stroke(Self.fibre(fibre, from: 0, to: size.height, middle: size.width / 2, fray: 0), with: .color(shade), style: style)
                }
            }
        }
        .frame(width: 26)
        .accessibilityHidden(true)
    }

    private static func fibre(_ index: Int, from top: CGFloat, to end: CGFloat, middle: CGFloat, fray: CGFloat) -> Path {
        Path { path in
            var y: CGFloat = top
            path.move(to: CGPoint(x: middle + twist(index, y), y: y))
            while y < end {
                y = min(end, y + 2)
                // The last bit of a cut end opens like a brush.
                let near: CGFloat = max(0, 1 - (end - y) / 12) * fray
                let open: CGFloat = near * CGFloat(index - 1) * 7
                path.addLine(to: CGPoint(x: middle + twist(index, y) * (1 - near) + open, y: y))
            }
        }
    }

    private static func twist(_ index: Int, _ y: CGFloat) -> CGFloat {
        let turn: Double = Double(y) * 0.33 + Double(index) * 2.094
        return CGFloat(sin(turn) * 3)
    }
}
