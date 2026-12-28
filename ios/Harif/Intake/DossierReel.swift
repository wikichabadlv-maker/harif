import AVFoundation
import SwiftUI

/// Pictures, a moving explanation and a summary sheet for a station.
///
/// The pictures are plain scenes with no writing in them. Every word on the
/// screen comes from the station itself, so a picture can never say
/// something the material does not.

/// A picture of the bundle by name, or nothing when there is none.
struct ArtBanner: View {
    var name: String?
    var height: CGFloat = 170
    var corner: CGFloat = 22

    static func picture(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        return UIImage(named: name)
    }

    var body: some View {
        if let picture = Self.picture(name) {
            Color.clear
                .frame(maxWidth: .infinity).frame(height: height)
                .overlay { Image(uiImage: picture).resizable().scaledToFill() }
                .clipShape(.rect(cornerRadius: corner))
        }
    }
}

// MARK: The summary sheet

/// The station on one sheet: its picture, its name and the points to hold.
/// Shown only after the blank page, so that it never gives the answer away.
struct StationSheet: View {
    var station: Dossier.Station

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                if let picture = ArtBanner.picture(station.art) {
                    Color.clear.frame(height: 190)
                        .overlay { Image(uiImage: picture).resizable().scaledToFill() }
                        .clipped()
                } else {
                    Gallery.blue.frame(height: 110)
                }
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Text("דף הסיכום").font(.caption.weight(.heavy)).foregroundStyle(.white.opacity(0.85))
                    Text(station.title.clear).font(Gallery.serif(28)).foregroundStyle(.white)
                }
                .padding(16)
            }
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(station.blank.points.enumerated()), id: \.offset) { index, point in
                    let tint = DossierView.tints[index % DossierView.tints.count]
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.heavy)).foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(tint, in: .circle)
                        Text(point.clear).font(.subheadline.weight(.semibold)).lineSpacing(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
        .clipShape(.rect(cornerRadius: 26))
    }
}

// MARK: The moving explanation

/// One beat of the explanation: what is said, and what stands on the board.
struct ReelBeat {
    var say: String
    var heading: String?
    /// The lines on the board so far; the last one is the new one.
    var board: [Dossier.Block.Node]
    var art: String?
}

extension Dossier.Station {
    /// The story cut into beats. A list, a table or a tree is built one line
    /// at a time, so the eye sees the shape grow while the ear hears it.
    var beats: [ReelBeat] {
        var beats = [ReelBeat(say: title + ". " + lead, heading: title, board: [], art: art)]
        var picture = art
        func grow(_ heading: String?, _ lines: [Dossier.Block.Node]) {
            for index in lines.indices {
                beats.append(ReelBeat(say: lines[index].text, heading: heading, board: Array(lines[...index]), art: picture))
            }
        }
        func split(_ text: String?) -> [Dossier.Block.Node] {
            (text ?? "").split(separator: "\n").map { .init(level: 0, text: String($0)) }
        }
        for block in story {
            switch block.kind {
            case "p": grow(block.title, split(block.text))
            case "plain": grow("בפשטות", split(block.text))
            case "tip": grow("לזכור", split(block.text))
            case "note": grow("שים לב", split(block.text))
            case "fact": grow("הידעת?", split(block.text))
            case "extra": grow("הרחבה, לא מהדפים", split(block.text))
            case "quote": grow("לשון הדף", [.init(level: 0, text: block.text ?? "")])
            case "list": grow(block.title, (block.items ?? []).map { .init(level: 0, text: $0) })
            case "pairs": grow(block.title, (block.rows ?? []).map { .init(level: 0, text: $0.joined(separator: ": ")) })
            case "tree": grow(block.title, block.nodes ?? [])
            case "cards":
                for row in block.rows ?? [] where row.count > 2 {
                    if row.count > 4, ArtBanner.picture(row[4]) != nil { picture = row[4] }
                    var lines = [Dossier.Block.Node(level: 0, text: row[2])]
                    if row.count > 3, !row[3].isEmpty { lines.append(.init(level: 1, text: row[3])) }
                    grow(row[1], lines)
                }
                picture = art
            default: break
            }
        }
        return beats.filter { !$0.say.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

/// Says one line in the phone's Hebrew voice and tells when it is done.
@MainActor
final class ReelVoice: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var done: (() -> Void)?
    private var ticket = 0

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Set by a screen on which the voice was asked for in spite of quiet mode.
    var overQuiet = false

    /// The best Hebrew voice on the phone, if there is one at all.
    static var hebrew: AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("he") || $0.language.hasPrefix("iw") }
            .max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "he-IL")
    }

    private var voice: AVSpeechSynthesisVoice? {
        Sound.quiet && !overQuiet ? nil : Self.hebrew
    }

    /// With no voice (quiet mode, or no Hebrew voice on the phone) the line
    /// simply stays on the screen for as long as it takes to read it.
    func say(_ text: String, then done: @escaping () -> Void) {
        hush()
        ticket += 1
        let mine = ticket
        self.done = done
        guard let voice else {
            let seconds = min(9, max(2.6, Double(text.count) * 0.075))
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                guard mine == self.ticket else { return }
                self.finish()
            }
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let spoken = text.replacingOccurrences(of: "״", with: "\"").replacingOccurrences(of: "·", with: ",")
        let utterance = AVSpeechUtterance(string: spoken)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.94
        utterance.postUtteranceDelay = 0.45
        synthesizer.speak(utterance)
    }

    func hush() {
        ticket += 1
        done = nil
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
    }

    private func finish() {
        let next = done
        done = nil
        next?()
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.finish() }
    }
}

/// The story of a station as a short film: a picture that slowly moves, a
/// board that fills line by line, and a voice that reads each line.
struct StationReel: View {
    var station: Dossier.Station

    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice = ReelVoice()
    @State private var index = 0
    @State private var playing = true
    @State private var drift = false
    @State private var ended = false

    var body: some View {
        let beats = station.beats
        let beat = beats.indices.contains(index) ? beats[index] : ReelBeat(say: "", heading: nil, board: [], art: nil)
        VStack(spacing: 0) {
            top(count: beats.count)
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        scene(beat)
                        if let heading = beat.heading, !heading.isEmpty {
                            Text(heading.clear).font(Gallery.serif(26))
                                .id("heading-" + heading)
                                .transition(.opacity)
                        }
                        if beat.board.isEmpty {
                            Text(station.lead.clear).font(.title3).lineSpacing(5).foregroundStyle(Gallery.quiet)
                        }
                        ForEach(Array(beat.board.enumerated()), id: \.offset) { place, line in
                            row(line, fresh: place == beat.board.count - 1)
                                .id(place)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        Color.clear.frame(height: 20).id("end")
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                }
                .onChange(of: index) { _ in
                    withAnimation(Gallery.land) { reader.scrollTo("end", anchor: .bottom) }
                }
            }
            controls(count: beats.count)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear {
            withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true }
            if Stagehand.screen == "dossier" {
                // A photograph wants a full board, standing still.
                playing = false
                index = min(4, max(0, beats.count - 1))
            } else {
                speak(beats)
            }
        }
        .onDisappear { voice.hush() }
    }

    private func top(count: Int) -> some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline) }
                    .buttonStyle(.plain)
                Spacer()
                Text((station.title + " · הסבר מונפש").clear)
                    .font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet)
                Spacer()
                Image(systemName: "xmark").font(.headline).hidden()
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.2))
                    Capsule().fill(Gallery.blue)
                        .frame(width: box.size.width * CGFloat(index + 1) / CGFloat(max(1, count)))
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    @ViewBuilder private func scene(_ beat: ReelBeat) -> some View {
        if let picture = ArtBanner.picture(beat.art) {
            Color.clear
                .frame(maxWidth: .infinity).frame(height: 200)
                .overlay {
                    Image(uiImage: picture).resizable().scaledToFill()
                        .scaleEffect(drift ? 1.14 : 1.0)
                        .offset(x: drift ? -10 : 10)
                }
                .clipShape(.rect(cornerRadius: 24))
                .id(beat.art ?? "")
                .transition(.opacity)
        }
    }

    private func row(_ line: Dossier.Block.Node, fresh: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Circle().fill(fresh ? Gallery.red : Gallery.quiet.opacity(0.4))
                .frame(width: 8, height: 8)
            Text(line.text.clear)
                .font(fresh ? .title3.weight(.semibold) : .body)
                .lineSpacing(5)
                .foregroundStyle(fresh ? Gallery.ink : Gallery.quiet)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, fresh ? 12 : 4)
        .padding(.horizontal, fresh ? 14 : 0)
        .background(fresh ? Gallery.raised : Color.clear, in: .rect(cornerRadius: 18))
        .padding(.leading, CGFloat(line.level) * 22)
    }

    private func controls(count: Int) -> some View {
        HStack(spacing: 28) {
            Button { move(-1, count: count) } label: { Image(systemName: "forward.end.fill").font(.title2) }
                .disabled(index == 0)
            Button { toggle() } label: {
                Image(systemName: ended ? "arrow.counterclockwise" : (playing ? "pause.fill" : "play.fill"))
                    .font(.title.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 68, height: 68)
                    .background(Gallery.red, in: .circle)
            }
            Button { move(1, count: count) } label: { Image(systemName: "backward.end.fill").font(.title2) }
                .disabled(index >= count - 1)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Gallery.ink)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(Gallery.raised)
    }

    private func speak(_ beats: [ReelBeat]) {
        guard playing, beats.indices.contains(index) else { return }
        voice.say(beats[index].say) {
            guard playing else { return }
            if index + 1 < beats.count {
                withAnimation(Gallery.land) { index += 1 }
                speak(beats)
            } else {
                playing = false
                ended = true
            }
        }
    }

    private func toggle() {
        let beats = station.beats
        if ended {
            ended = false
            withAnimation(Gallery.land) { index = 0 }
            playing = true
            speak(beats)
        } else if playing {
            playing = false
            voice.hush()
        } else {
            playing = true
            speak(beats)
        }
    }

    private func move(_ by: Int, count: Int) {
        let next = min(max(index + by, 0), count - 1)
        guard next != index else { return }
        ended = false
        voice.hush()
        withAnimation(Gallery.land) { index = next }
        if playing { speak(station.beats) }
    }
}
