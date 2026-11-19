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
    private let synthesizer = AVSpeechSynthesizer()
    private var voice: AVSpeechSynthesisVoice?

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

    func say(_ text: String) {
        guard !text.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        synthesizer.speak(utterance)
    }
}
