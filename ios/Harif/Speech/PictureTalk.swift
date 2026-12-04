import SwiftUI

/// A picture to talk about in English. Speech is what is being trained, and a
/// picture gives something to say without a text to translate from.
struct Picture: Codable, Identifiable, Equatable {
    struct Word: Codable, Equatable {
        var en: String
        var he: String
    }

    var id: String
    var image: String
    var title: String
    var ask: String
    var askHe: String
    /// Words worth using. Each lights up when it is heard.
    var words: [Word]
    /// One good way to say it, shown only after the learner has spoken.
    var model: String
    /// A second question, about the learner himself.
    var follow: String
    var followHe: String

    static let all: [Picture] = {
        guard let url = Bundle.main.url(forResource: "pictures", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pictures = try? JSONDecoder().decode([Picture].self, from: data) else { return [] }
        return pictures
    }()

    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "pictures.done") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "pictures.done") }
    }

    static var next: Picture? { all.first { !done.contains($0.id) } ?? all.first }
}

struct PictureTalk: View {
    var picture: Picture
    @Environment(\.dismiss) private var dismiss
    @StateObject private var listener = Listener()
    @StateObject private var voice = Voice()
    @StateObject private var coach = Coach()
    /// 0 the picture and its question, 1 the model answer, 2 the question about himself.
    @State private var round = Stagehand.screen == "picture" ? Stagehand.stage : 0
    @State private var drift = false
    /// What was said about the picture, kept when the second question starts.
    @State private var first = ""
    @State private var earned = 0

    private var said: String {
        Stagehand.screen == "picture" && Stagehand.stage > 0 && listener.text.isEmpty
            ? "A man is standing near the window with a suitcase. He waiting for the plane." : listener.text
    }

    private func used(_ word: Picture.Word) -> Bool {
        (first + " " + said).lowercased().contains(word.en.lowercased())
    }

    private var hits: Int { picture.words.filter(used).count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Color.clear.frame(height: 330)
                    .overlay {
                        // The picture never stands still: it drifts slowly, like a camera over a painting.
                        Image(picture.image).resizable().scaledToFill()
                            .scaleEffect(drift ? 1.16 : 1.02, anchor: drift ? .bottomLeading : .topTrailing)
                    }
                    .clipShape(.rect(cornerRadius: 30))
                    .overlay(alignment: .topLeading) {
                        Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                            .buttonStyle(.glass).padding(12)
                    }

                Text(picture.title).font(Gallery.serif(30))

                let question = round == 2 ? picture.follow : picture.ask
                HStack(alignment: .top) {
                    SpokenLine(text: question, voice: voice, font: .title3.bold())
                    Spacer()
                    Button { voice.say(question) } label: { Image(systemName: "speaker.wave.2.fill").padding(6) }
                        .buttonStyle(.glass)
                }
                Text(round == 2 ? picture.followHe : picture.askHe).font(.footnote).foregroundStyle(Gallery.quiet)

                if round < 2 {
                    Text("נסה לשלב את המילים האלה. כל מילה שתאמר תידלק.")
                        .font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                    Flow(spacing: 8) {
                        ForEach(picture.words, id: \.en) { word in
                            let lit = used(word)
                            Button { voice.say(word.en) } label: {
                                VStack(spacing: 1) {
                                    HStack(spacing: 4) {
                                        if lit { Image(systemName: "checkmark").font(.caption.bold()) }
                                        Text(word.en).font(.headline)
                                    }
                                    Text(word.he).font(.caption2).opacity(0.75)
                                }
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .foregroundStyle(lit ? .white : Gallery.ink)
                                .background(lit ? Gallery.green : Gallery.raised, in: .rect(cornerRadius: 14))
                                .scaleEffect(lit ? 1.06 : 1)
                                .animation(.spring(duration: 0.45, bounce: 0.55), value: lit)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }

                if !said.isEmpty {
                    Text(said).font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, .leftToRight)
                        .padding(14)
                        .background(Gallery.raised, in: .rect(cornerRadius: 20))
                }

                if round == 1 {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("כך אפשר לומר את זה").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                        SpokenLine(text: picture.model, voice: voice, font: .body)
                        Button { voice.say(picture.model) } label: {
                            Label("להשמיע", systemImage: "speaker.wave.2.fill")
                        }
                        .buttonStyle(.glass)
                        if !coach.feedback.isEmpty {
                            Divider()
                            Text("מה לתקן").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                            Text(coach.feedback).font(.callout)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                        } else if coach.isThinking {
                            ProgressView()
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Gallery.raised, in: .rect(cornerRadius: 24))
                }

                if round != 1 {
                    Button { listener.toggle() } label: {
                        Label(listener.isListening ? "מקשיב, הקש לסיום" : "דבר באנגלית",
                              systemImage: listener.isListening ? "waveform" : "mic.fill")
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.glass)
                    .tint(listener.isListening ? Gallery.red : nil)
                    if !listener.status.isEmpty, listener.text.isEmpty {
                        Text(listener.status).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                }

                Button {
                    if listener.isListening { listener.toggle() }
                    switch round {
                    case 0:
                        first = said
                        withAnimation(Gallery.land) { round = 1 }
                        let spoken = said
                        Task { await coach.correct(spoken) }
                    case 1:
                        listener.settled = ""
                        listener.pending = ""
                        coach.feedback = ""
                        withAnimation(Gallery.land) { round = 2 }
                        voice.say(picture.follow)
                    default:
                        earned = 20 + hits * 10
                        City.deposit(coins: earned)
                        Picture.done.insert(picture.id)
                        Sound.play(.cheer)
                        dismiss()
                    }
                } label: {
                    Text(round == 0 ? "סיימתי, להראות דוגמה" : (round == 1 ? "ועכשיו שאלה עליך" : "סיום, \(20 + hits * 10) מטבעות לעיר"))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
                .disabled(round == 0 && said.isEmpty)
            }
            .padding(18)
        }
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
        .sensoryFeedback(.success, trigger: hits)
        .onAppear {
            coach.check()
            withAnimation(.easeInOut(duration: 16).repeatForever(autoreverses: true)) { drift = true }
            if round != 1 { voice.say(round == 2 ? picture.follow : picture.ask) }
        }
        .onDisappear {
            voice.hush()
            if listener.isListening { listener.toggle() }
        }
    }
}

/// An English line that lights up word by word while the voice reads it.
struct SpokenLine: View {
    var text: String
    @ObservedObject var voice: Voice
    var font: Font

    var body: some View {
        Text(marked).font(font)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .leftToRight)
            .fixedSize(horizontal: false, vertical: true)
            .animation(.easeOut(duration: 0.12), value: voice.word)
    }

    private var marked: AttributedString {
        var line = AttributedString(text)
        guard voice.saying == text, let word = voice.word, let span = Range(word, in: text),
              let lower = AttributedString.Index(span.lowerBound, within: line),
              let upper = AttributedString.Index(span.upperBound, within: line) else { return line }
        line[lower..<upper].swiftUI.foregroundColor = Gallery.accent
        line[lower..<upper].swiftUI.underlineStyle = .single
        return line
    }
}

/// The card of a picture on the home screen.
struct PictureCard: View {
    var picture: Picture

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: Picture.done.contains(picture.id) ? "checkmark.circle.fill" : "mic.fill")
                .font(.footnote.bold()).padding(7).background(.black.opacity(0.4), in: .circle)
            Spacer(minLength: 0)
            Text(picture.title).font(Gallery.serif(24))
            Text("תמונה מדברת: מתארים בקול באנגלית, והמילים נדלקות כשאומרים אותן.")
                .font(.caption).opacity(0.9).multilineTextAlignment(.leading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 190)
        .foregroundStyle(.white)
        .background {
            ZStack {
                Color.clear.overlay { Image(picture.image).resizable().scaledToFill() }.clipped()
                LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.85)], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: .bottom)
            }
        }
        .clipShape(.rect(cornerRadius: 26))
    }
}
