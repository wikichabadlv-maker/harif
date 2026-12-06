import AVFoundation
import SwiftUI

/// Reads Hebrew aloud, one sentence at a time, and tells when each is done.
final class Narrator: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var done: (() -> Void)?
    private lazy var voice: AVSpeechSynthesisVoice? = {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "he-IL" }
            .max { $0.quality.rawValue < $1.quality.rawValue }
    }()

    /// False when the phone has no Hebrew voice, so the caller keeps time itself.
    func say(_ text: String, done: @escaping () -> Void) -> Bool {
        guard !Sound.quiet, let voice else { return false }
        synthesizer.delegate = self
        self.done = nil
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.5
        utterance.postUtteranceDelay = 0.25
        self.done = done
        synthesizer.speak(utterance)
        return true
    }

    func stop() {
        done = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            let done = self.done
            self.done = nil
            done?()
        }
    }
}

/// A deep dive played as a short film: its pictures move slowly across the
/// screen, a voice tells the story and the words run below as captions.
struct FilmView: View {
    var unit: StudyUnit
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @State private var scene = 0
    @State private var line = 0
    @State private var playing = true
    @State private var ended = false
    @State private var drift = false
    /// Grows with every step, so a late callback from an earlier line is ignored.
    @State private var ticket = 0
    @State private var narrator = Narrator()

    private var scenes: [StudyUnit.Scene] { unit.story ?? [] }

    private func picture(_ index: Int) -> String? { scenes[index].image ?? unit.art }

    private func lines(_ index: Int) -> [String] {
        var parts: [String] = []
        var current = ""
        for mark in scenes[index].text {
            current.append(mark)
            if ".?!".contains(mark), current.count > 24 {
                parts.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            }
        }
        let rest = current.trimmingCharacters(in: .whitespaces)
        if !rest.isEmpty { parts.append(rest) }
        return parts
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if !scenes.isEmpty {
                // Each scene has its own layer, so one picture melts into the next.
                ForEach(Array(scenes.indices), id: \.self) { index in
                    if index == scene {
                        Color.clear
                            .overlay {
                                if let name = picture(index) {
                                    Image(name).resizable().scaledToFill()
                                        .scaleEffect(drift ? 1.22 : 1.04,
                                                     anchor: [UnitPoint.topLeading, .bottomTrailing, .top, .bottomLeading][index % 4])
                                } else {
                                    LinearGradient(colors: [Gallery.ink, Gallery.red.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                                }
                            }
                            .clipped()
                            .ignoresSafeArea()
                            .transition(.opacity)
                    }
                }
                LinearGradient(colors: [.black.opacity(0.55), .clear, .black.opacity(0.9)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 4) {
                        ForEach(Array(scenes.indices), id: \.self) { index in
                            Capsule().fill(.white.opacity(index < scene ? 0.95 : 0.3))
                                .overlay(alignment: .leading) {
                                    if index == scene {
                                        GeometryReader { box in
                                            Capsule().fill(.white)
                                                .frame(width: box.size.width * Double(line + 1) / Double(max(lines(index).count, 1)))
                                        }
                                    }
                                }
                                .frame(height: 3)
                        }
                    }
                    HStack {
                        Text(unit.title).font(.footnote.weight(.heavy)).opacity(0.85)
                        Spacer()
                        Button { close() } label: { Image(systemName: "xmark").padding(8) }
                            .buttonStyle(.glass)
                    }
                    Spacer()
                    if ended {
                        Text("סוף").font(Gallery.display(64))
                        Text("עכשיו הפרטים של הסיפור הזה ייכנסו לזיכרון, בשאלות קצרות.").font(.callout).opacity(0.85)
                        Button { close() } label: { Text("ועכשיו לזכור").frame(maxWidth: .infinity).padding(.vertical, 6) }
                            .prominent(Gallery.red, text: .white)
                    } else {
                        Text(scenes[scene].title).font(Gallery.serif(34))
                            .id("title-\(scene)")
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        let all = lines(scene)
                        Text(all.indices.contains(line) ? all[line] : "")
                            .font(.title3.weight(.medium)).lineSpacing(5)
                            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                            .id("line-\(scene)-\(line)")
                            .transition(.opacity)
                        if !playing {
                            Label("מושהה. הקש להמשך", systemImage: "pause.fill").font(.caption.bold()).opacity(0.8)
                        }
                    }
                }
                .foregroundStyle(.white)
                .padding(18)
            }
        }
        .contentShape(.rect)
        .onTapGesture {
            guard !ended else { return }
            playing.toggle()
            if playing { speak() } else { ticket += 1; narrator.stop() }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 18).repeatForever(autoreverses: true)) { drift = true }
            if Stagehand.screen == "film" {
                scene = min(Stagehand.stage, max(scenes.count - 1, 0))
                playing = false
            } else {
                speak()
            }
        }
        .onDisappear { narrator.stop() }
    }

    private func close() {
        narrator.stop()
        if ended { mind.markRead(unit) }
        dismiss()
    }

    /// Says the line on screen, and moves on when it has been said.
    private func speak() {
        let all = lines(scene)
        guard playing, all.indices.contains(line) else { return }
        ticket += 1
        let mine = ticket
        let text = all[line]
        let told = narrator.say(text) { if mine == ticket { step() } }
        if !told {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2 + Double(text.count) * 0.06) {
                if mine == ticket { step() }
            }
        }
    }

    private func step() {
        guard playing else { return }
        if line + 1 < lines(scene).count {
            withAnimation(.easeInOut(duration: 0.35)) { line += 1 }
        } else if scene + 1 < scenes.count {
            withAnimation(.easeInOut(duration: 1.1)) {
                scene += 1
                line = 0
            }
        } else {
            Sound.play(.cheer)
            withAnimation(Gallery.land) { ended = true }
            return
        }
        speak()
    }
}
