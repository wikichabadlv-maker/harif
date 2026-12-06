import AVFoundation
import FoundationModels
import SwiftUI

/// The language model that runs on the phone. Used here to check two things:
/// that it is available at all, and how well it corrects spoken English.
@MainActor
final class Coach: ObservableObject {
    @Published var availability = ""
    @Published var isReady = false
    @Published var isThinking = false
    @Published var feedback = ""
    @Published var reply = ""
    @Published var feedbackSeconds: Double = 0
    @Published var replySeconds: Double = 0

    func check() {
        switch SystemLanguageModel.default.availability {
        case .available:
            isReady = true
            availability = "זמין"
        case .unavailable(let reason):
            isReady = false
            switch reason {
            case .deviceNotEligible: availability = "המכשיר אינו נתמך"
            case .appleIntelligenceNotEnabled: availability = "Apple Intelligence כבוי"
            case .modelNotReady: availability = "המודל עדיין יורד, לנסות שוב בעוד כמה דקות"
            @unknown default: availability = "לא זמין"
            }
        }
    }

    /// Finds one or two real errors in what was said.
    func correct(_ spoken: String) async {
        guard isReady, !spoken.isEmpty else { return }
        isThinking = true
        defer { isThinking = false }
        let started = Date()
        do {
            let session = LanguageModelSession(instructions: """
            You are an English speaking coach for an adult Hebrew speaker at intermediate level. \
            You get a transcript of what he just said out loud. \
            Pick the one or two most important real grammar or word-choice errors. Ignore hesitations, \
            repetitions and missing punctuation, they come from speech. \
            For each error write three short lines: \
            "You said: ..." then "Say: ..." then "Why: ..." in a few simple words. \
            If there are no real errors, write "No real errors." and give one more natural way to say \
            one of his sentences. No praise. No introduction.
            """)
            let answer = try await session.respond(to: spoken)
            feedback = answer.content
        } catch {
            feedback = "שגיאה: \(error.localizedDescription)"
        }
        feedbackSeconds = Date().timeIntervalSince(started)
    }

    /// Answers in character, to feel how fast and how natural a role play would be.
    func roleplay(_ spoken: String) async {
        guard isReady, !spoken.isEmpty else { return }
        isThinking = true
        defer { isThinking = false }
        let started = Date()
        do {
            let session = LanguageModelSession(instructions: """
            You play Mr. Hale, a nervous hotel night clerk in London in 1936. A detective is \
            questioning you about a guest who vanished last night. You saw the guest leave at 2 a.m. \
            with a small brown suitcase, but you only admit it if asked directly. \
            Answer in two short spoken sentences, in simple natural English. Stay in character.
            """)
            let answer = try await session.respond(to: spoken)
            reply = answer.content
        } catch {
            reply = "שגיאה: \(error.localizedDescription)"
        }
        replySeconds = Date().timeIntervalSince(started)
    }
}

/// Reads English aloud with the best voice installed on the phone.
@MainActor
final class Voice: ObservableObject {
    @Published var name = ""
    /// The line being read now and the word the voice has reached in it.
    @Published var saying = ""
    @Published var word: NSRange?
    private let synthesizer = AVSpeechSynthesizer()
    private var voice: AVSpeechSynthesisVoice?
    private let waiter = SpeechWaiter()

    init() {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-US" || $0.language == "en-GB" }
        voice = english.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "en-US")
        if let voice {
            let grade: String
            switch voice.quality {
            case .premium: grade = "איכות גבוהה ביותר"
            case .enhanced: grade = "איכות משופרת"
            default: grade = "איכות בסיסית"
            }
            name = "\(voice.name) · \(grade)"
        }
    }

    /// Says a line and returns when it has been said, so a dialogue can be
    /// played line after line. Two speakers are told apart by pitch.
    func speak(_ text: String, pitch: Float = 1, slow: Bool = false) async {
        guard !text.isEmpty else { return }
        if Sound.quiet {
            // Nothing is said, but the line is given the time it takes to read.
            try? await Task.sleep(for: .seconds(0.8 + Double(text.count) * 0.045))
            return
        }
        synthesizer.delegate = waiter
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.pitchMultiplier = pitch
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.8 : 0.95)
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            waiter.wait(for: utterance) { done.resume() }
            synthesizer.speak(utterance)
            // A voice that never reports back must not hold the lesson up.
            let limit = 3 + Double(text.count) * 0.14
            DispatchQueue.main.asyncAfter(deadline: .now() + limit) { [waiter] in waiter.finish(utterance) }
        }
    }

    func hush() { synthesizer.stopSpeaking(at: .immediate) }

    func say(_ text: String) {
        guard !text.isEmpty, !Sound.quiet else { return }
        synthesizer.delegate = waiter
        waiter.onWord = { [weak self] range, line in
            Task { @MainActor in
                self?.saying = line
                self?.word = range
            }
        }
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        synthesizer.speak(utterance)
    }
}

/// Tells whoever is waiting that one particular line has been said.
final class SpeechWaiter: NSObject, AVSpeechSynthesizerDelegate {
    private var waiting: AVSpeechUtterance?
    private var done: (() -> Void)?
    /// Told of every word as the voice reaches it, and of nil when the line ends.
    var onWord: ((NSRange?, String) -> Void)?

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString range: NSRange,
                           utterance: AVSpeechUtterance) {
        let line = utterance.speechString
        DispatchQueue.main.async { self.onWord?(range, line) }
    }

    func wait(for utterance: AVSpeechUtterance, done: @escaping () -> Void) {
        // Whoever waited for an earlier line is let go first.
        let earlier = self.done
        waiting = utterance
        self.done = done
        earlier?()
    }

    func finish(_ utterance: AVSpeechUtterance) {
        guard utterance === waiting else { return }
        let done = self.done
        waiting = nil
        self.done = nil
        done?()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let line = utterance.speechString
        DispatchQueue.main.async { self.onWord?(nil, line) }
        DispatchQueue.main.async {
            self.finish(utterance)
            if !synthesizer.isSpeaking { Sound.release() }
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.finish(utterance) }
    }
}
