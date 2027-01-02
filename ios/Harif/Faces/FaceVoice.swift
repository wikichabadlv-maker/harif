import AVFoundation
import SwiftUI

/// Tells the story aloud, so that the eyes can stay on the face.
struct TellButton: View {
    var person: FacePack.Person
    @StateObject private var teller = Teller()

    var body: some View {
        if let story = person.story, let voice = ReelVoice.hebrew {
            Button {
                Juice.tap()
                teller.speaking ? teller.hush() : teller.tell([person.name, person.role, story], voice)
            } label: {
                Label(teller.speaking ? "לעצור" : "לשמוע ולהסתכל", systemImage: teller.speaking ? "stop.fill" : "ear.fill")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Dark.bench, in: .capsule)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Dark.amber)
            .onDisappear { teller.hush() }
        }
    }
}

@MainActor
private final class Teller: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var speaking = false
    private let synthesizer = AVSpeechSynthesizer()
    private var waiting = 0

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func tell(_ lines: [String], _ voice: AVSpeechSynthesisVoice) {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        speaking = true
        waiting = lines.count
        for line in lines {
            let words = AVSpeechUtterance(string: line)
            words.voice = voice
            words.postUtteranceDelay = 0.4
            synthesizer.speak(words)
        }
    }

    func hush() {
        guard speaking else { return }
        synthesizer.stopSpeaking(at: .immediate)
        rest()
    }

    private func rest() {
        speaking = false
        waiting = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            guard self.waiting > 0 else { return }
            self.waiting -= 1
            if self.waiting == 0 { self.rest() }
        }
    }
}
