import SwiftUI

/// A short everyday conversation. It is not asked about: it is heard, then
/// said after the speaker, then played, with the learner taking one part.
struct Talk: Codable, Identifiable, Equatable {
    struct Line: Codable, Equatable {
        /// "A" is the other person; "B" is the learner's part.
        var who: String
        var en: String
        var he: String
        var mine: Bool { who == "B" }
    }

    var id: String
    var title: String
    var place: String
    var image: String?
    var lines: [Line]

    static let all: [Talk] = {
        guard let url = Bundle.main.url(forResource: "talks", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let talks = try? JSONDecoder().decode([Talk].self, from: data) else { return [] }
        return talks
    }()

    /// The talks already played to the end, by id.
    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "talks.done") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "talks.done") }
    }

    /// The next talk not yet played, or the first again when all were.
    static var next: Talk? { all.first { !done.contains($0.id) } ?? all.first }

    /// How much of a line was actually said: the share of its words heard.
    static func match(_ said: String, to line: String) -> Double {
        func words(_ text: String) -> [String] {
            let clean = String(text.lowercased().map { mark -> Character in
                (mark.isLetter || mark.isNumber || mark == "'") ? mark : " "
            })
            return clean.split(separator: " ").map(String.init)
        }
        let target = words(line)
        var heard = words(said)
        guard !target.isEmpty else { return 0 }
        var hits = 0
        for word in target {
            if let index = heard.firstIndex(of: word) {
                hits += 1
                heard.remove(at: index)
            }
        }
        return Double(hits) / Double(target.count)
    }
}

struct TalkView: View {
    enum Stage: Int, CaseIterable {
        case listen, shadow, play, done
        var name: String {
            switch self {
            case .listen: "האזנה"
            case .shadow: "אחריי"
            case .play: "התפקיד שלך"
            case .done: "סיום"
            }
        }
    }

    var talk: Talk
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice = Voice()
    @StateObject private var listener = Listener()
    @State private var stage = Stage.listen
    /// The last line on screen.
    @State private var reached = -1
    /// The line being worked on in the speaking stages.
    @State private var current = 0
    @State private var revealed = false
    @State private var hebrew = true
    @State private var heard: [Int: String] = [:]
    @State private var running: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 10) {
                        if let image = talk.image, Juice.has(image) {
                            Color.clear.frame(height: 170)
                                .overlay { Image(image).resizable().scaledToFill() }
                                .clipShape(.rect(cornerRadius: 26))
                        }
                        Text(talk.place).font(.caption.bold()).foregroundStyle(Gallery.quiet)
                            .frame(maxWidth: .infinity)
                        ForEach(Array(talk.lines.enumerated()), id: \.offset) { index, line in
                            if index <= reached { bubble(line, index).id(index) }
                        }
                        Color.clear.frame(height: 8).id("end")
                    }
                    .padding(16)
                }
                .onChange(of: reached) { _, _ in
                    withAnimation(Gallery.snap) { reader.scrollTo("end", anchor: .bottom) }
                }
            }
            panel
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .overlay { if stage == .done { Confetti() } }
        .onAppear { begin(Stagehand.screen == "talk" ? (Stage(rawValue: Stagehand.stage) ?? .listen) : .listen) }
        .onDisappear {
            running?.cancel()
            voice.hush()
            if listener.isListening { listener.toggle() }
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                Text(talk.title).font(Gallery.serif(22))
                Spacer()
                Button { hebrew.toggle() } label: {
                    Text(hebrew ? "בלי תרגום" : "עם תרגום").font(.footnote.weight(.semibold)).padding(.horizontal, 4)
                }
                .buttonStyle(.glass)
            }
            HStack(spacing: 6) {
                ForEach([Stage.listen, .shadow, .play], id: \.rawValue) { step in
                    VStack(spacing: 4) {
                        Capsule().fill(step.rawValue <= stage.rawValue ? Gallery.green : Gallery.quiet.opacity(0.3)).frame(height: 4)
                        Text(step.name).font(.caption2.weight(step == stage ? .heavy : .regular))
                            .foregroundStyle(step == stage ? Gallery.ink : Gallery.quiet)
                    }
                }
            }
        }
        .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 6)
    }

    private func bubble(_ line: Talk.Line, _ index: Int) -> some View {
        // In the last stage the learner's own line stays covered until said.
        let covered = stage == .play && line.mine && index == current && !revealed
        return HStack {
            if line.mine { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 4) {
                Text(covered ? "• • •" : line.en)
                    .font(.body.weight(.semibold))
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if hebrew || covered {
                    Text(line.he).font(.footnote).opacity(0.8)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                }
                if let said = heard[index], !said.isEmpty, stage != .listen {
                    let score = Talk.match(said, to: line.en)
                    Label("\(Int((score * 100).rounded()))%", systemImage: score >= 0.8 ? "checkmark.circle.fill" : "waveform")
                        .font(.caption.bold())
                        .foregroundStyle(line.mine ? .white : Gallery.green)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .foregroundStyle(line.mine ? .white : Gallery.ink)
            .background(line.mine ? Gallery.green : Gallery.raised, in: .rect(cornerRadius: 20))
            .overlay {
                if index == current && stage != .listen && stage != .done {
                    RoundedRectangle(cornerRadius: 20).strokeBorder(Gallery.ochre, lineWidth: 2.5)
                }
            }
            .onTapGesture { Task { await voice.speak(line.en, pitch: line.mine ? 1.12 : 0.92) } }
            if !line.mine { Spacer(minLength: 40) }
        }
        .environment(\.layoutDirection, .leftToRight)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    @ViewBuilder
    private var panel: some View {
        VStack(spacing: 10) {
            switch stage {
            case .listen:
                Text("הקשב לשיחה. הקשה על משפט משמיעה אותו שוב.")
                    .font(.footnote).foregroundStyle(Gallery.quiet)
                Button { begin(.shadow) } label: {
                    Text(reached >= talk.lines.count - 1 ? "עכשיו אחריי" : "דלג, עכשיו אחריי")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.green)
            case .shadow, .play:
                Text(stage == .shadow ? "אמור את המשפט המסומן בקול, אחרי הקריין." : "עכשיו אתה בשיחה. אמור את החלק שלך לפי הרמז בעברית.")
                    .font(.footnote).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                if !listener.text.isEmpty {
                    Text(listener.text).font(.callout).environment(\.layoutDirection, .leftToRight)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10).background(Gallery.raised, in: .rect(cornerRadius: 14))
                }
                HStack(spacing: 10) {
                    Button { mic() } label: {
                        Label(listener.isListening ? "סיימתי" : "לדבר", systemImage: listener.isListening ? "stop.fill" : "mic.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(listener.isListening ? Gallery.red : Gallery.green)
                    Button { advance() } label: {
                        Text("הלאה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                }
            case .done:
                Text("השיחה הזאת שלך").font(Gallery.serif(26))
                Text("שמעת אותה, אמרת אותה, ושיחקת בה את התפקיד שלך.")
                    .font(.subheadline).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                Button { dismiss() } label: {
                    Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
    }

    // MARK: Flow

    private func begin(_ next: Stage) {
        running?.cancel()
        voice.hush()
        withAnimation(Gallery.snap) { stage = next }
        heard = [:]
        revealed = false
        switch next {
        case .listen:
            reached = -1
            running = Task {
                for index in talk.lines.indices {
                    if Task.isCancelled { return }
                    withAnimation(Gallery.snap) { reached = index }
                    let line = talk.lines[index]
                    await voice.speak(line.en, pitch: line.mine ? 1.12 : 0.92)
                    try? await Task.sleep(for: .milliseconds(350))
                }
            }
        case .shadow:
            reached = talk.lines.count - 1
            current = talk.lines.firstIndex(where: \.mine) ?? 0
            present()
        case .play:
            reached = -1
            current = -1
            advance()
        case .done:
            Talk.done.insert(talk.id)
            Juice.success()
        }
    }

    /// Brings the current line forward: said by the narrator in the shadow
    /// stage, and in the play stage only the other person's lines are said.
    private func present() {
        running?.cancel()
        revealed = false
        running = Task {
            guard talk.lines.indices.contains(current) else { return }
            let line = talk.lines[current]
            if stage == .shadow {
                await voice.speak(line.en, pitch: 1.12, slow: true)
            } else if stage == .play, !line.mine {
                await voice.speak(line.en, pitch: 0.92)
                try? await Task.sleep(for: .milliseconds(300))
                if !Task.isCancelled { advance() }
            }
        }
    }

    private func advance() {
        if listener.isListening { listener.toggle() }
        listener.settled = ""
        listener.pending = ""
        switch stage {
        case .shadow:
            if let next = talk.lines.indices.first(where: { $0 > current && talk.lines[$0].mine }) {
                withAnimation(Gallery.snap) { current = next }
                present()
            } else {
                begin(.play)
            }
        case .play:
            // A covered line is first shown and heard; the next tap moves on.
            if talk.lines.indices.contains(current), talk.lines[current].mine, !revealed {
                withAnimation(Gallery.snap) { revealed = true }
                let line = talk.lines[current]
                Task { await voice.speak(line.en, pitch: 1.12) }
                return
            }
            if current + 1 < talk.lines.count {
                withAnimation(Gallery.snap) {
                    current += 1
                    reached = current
                }
                present()
            } else {
                begin(.done)
            }
        default:
            break
        }
    }

    private func mic() {
        if listener.isListening {
            Task {
                await listener.stop()
                heard[current] = listener.text
                if stage == .play, !revealed { withAnimation(Gallery.snap) { revealed = true } }
                if Talk.match(listener.text, to: talk.lines[current].en) >= 0.8 { Juice.success() } else { Juice.tap(.light) }
            }
        } else {
            voice.hush()
            Task { await listener.start() }
        }
    }
}

/// A talk on a shelf: its picture, its name, and whether it was played.
struct TalkCard: View {
    var talk: Talk
    var wide = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if Talk.done.contains(talk.id) {
                Image(systemName: "checkmark.circle.fill").font(.headline)
            } else {
                Image(systemName: "waveform").font(.footnote.bold())
                    .padding(7).background(.black.opacity(0.4), in: .circle)
            }
            Spacer(minLength: 0)
            Text(talk.title).font(Gallery.serif(wide ? 24 : 18)).multilineTextAlignment(.leading)
            Text(wide ? "שיחה באנגלית: מקשיבים, חוזרים בקול ומשחקים תפקיד. \(talk.place)." : talk.place)
                .font(.caption).opacity(0.9).multilineTextAlignment(.leading)
        }
        .padding(14)
        .frame(width: wide ? nil : 170, height: wide ? 190 : 200, alignment: .leading)
        .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
        .foregroundStyle(.white)
        .background {
            ZStack {
                Gallery.green
                if let image = talk.image, Juice.has(image) {
                    Color.clear.overlay { Image(image).resizable().scaledToFill() }.clipped()
                }
                LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.85)], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: .bottom)
            }
        }
        .clipShape(.rect(cornerRadius: 26))
    }
}
