import FoundationModels
import SwiftUI

/// A situation to talk one's way through in English, against a character
/// played by the language model on the phone. Nothing is scripted for the
/// learner: he says what he wants, and the character answers that.
struct Mission: Codable, Identifiable, Equatable {
    struct Phrase: Codable, Equatable {
        var en: String
        var he: String
    }

    var id: String
    var title: String
    var place: String
    var symbol: String
    var image: String?
    /// The learner's part and what he has to achieve, in Hebrew.
    var you: String
    /// Who the model plays, in English.
    var role: String
    var opener: String
    /// What the character says when the model is not available.
    var script: [String]
    var phrases: [Phrase]

    static let all: [Mission] = {
        guard let url = Bundle.main.url(forResource: "missions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let missions = try? JSONDecoder().decode([Mission].self, from: data) else { return [] }
        return missions
    }()

    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "missions.done") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "missions.done") }
    }
}

/// The character on the other side, and the quiet teacher who listens in.
@MainActor
final class Partner: ObservableObject {
    @Published var ready = false
    private var session: LanguageModelSession?

    func open(_ mission: Mission) {
        guard case .available = SystemLanguageModel.default.availability else { return }
        ready = true
        session = LanguageModelSession(instructions: mission.role + """
         Stay in character at all times. Answer in one or two short spoken sentences of simple, \
        natural English, and usually end with a question so the conversation goes on. \
        The other speaker is learning English: never correct his English and never mention it.
        """)
    }

    /// Only the teacher, with no character: for talks where nobody answers.
    func openTeacher() {
        if case .available = SystemLanguageModel.default.availability { ready = true }
    }

    /// Up to three expressions a fluent speaker would have used in this talk,
    /// each as "English | Hebrew meaning".
    func upgrades(for talk: String, topic: String) async -> [(en: String, he: String)] {
        guard ready else { return [] }
        let teacher = LanguageModelSession(instructions: """
        An adult Hebrew speaker at intermediate level spoke for a minute in English about: \(topic). \
        Suggest exactly three natural expressions or collocations, a little above his level, that would have \
        made this talk sound more fluent and precise. Use only expressions that fit what he actually said. \
        Answer in exactly three lines, each: expression | short Hebrew translation
        """)
        guard let answer = try? await teacher.respond(to: talk) else { return [] }
        return answer.content.split(separator: "\n").compactMap { line -> (en: String, he: String)? in
            let parts = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "-•*0123456789."))) }
            guard parts.count == 2, !parts[0].isEmpty else { return nil }
            return (en: parts[0], he: parts[1])
        }.prefix(3).map { $0 }
    }

    func reply(to said: String) async -> String? {
        guard let session else { return nil }
        let answer = try? await session.respond(to: said)
        return answer?.content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// One real error in what was said, if there is one.
    func review(_ said: String) async -> (better: String, why: String)? {
        guard ready else { return nil }
        let teacher = LanguageModelSession(instructions: """
        You check one spoken English sentence from an adult Hebrew speaker at intermediate level. \
        Ignore punctuation, capital letters, hesitations and repeated words: they come from speech. \
        If there is a real grammar or word-choice error, answer in exactly two lines:
        BETTER: the whole sentence, corrected, changing as little as possible
        WHY: the reason, in at most eight simple words
        If there is no real error, answer with the single word OK.
        """)
        guard let answer = try? await teacher.respond(to: said) else { return nil }
        var better = "", why = ""
        for line in answer.content.split(separator: "\n") {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.uppercased().hasPrefix("BETTER:") { better = String(text.dropFirst(7)).trimmingCharacters(in: .whitespaces) }
            if text.uppercased().hasPrefix("WHY:") { why = String(text.dropFirst(4)).trimmingCharacters(in: .whitespaces) }
        }
        guard !better.isEmpty, Spoken.words(better) != Spoken.words(said) else { return nil }
        return (better, why)
    }
}

struct LiveTalk: View {
    struct Turn: Identifiable {
        let id = UUID()
        var mine: Bool
        var text: String
        var better: String?
        var why: String?
    }

    var mission: Mission
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @StateObject private var listener = Listener()
    @StateObject private var voice = Voice()
    @StateObject private var partner = Partner()
    @State private var turns: [Turn] = []
    @State private var thinking = false
    @State private var finished = false
    @State private var drift = false
    @State private var kept = false

    /// A conversation is six exchanges long: enough to get somewhere, short enough to do daily.
    private let length = 6
    private var spoken: Int { turns.filter(\.mine).count }
    private var fixes: [Turn] { turns.filter { $0.better != nil } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass)
                VStack(alignment: .leading, spacing: 0) {
                    Text(mission.title).font(Gallery.serif(20))
                    Text(mission.place).font(.caption).foregroundStyle(Gallery.quiet)
                }
                Spacer()
                HStack(spacing: 5) {
                    ForEach(0..<length, id: \.self) { step in
                        Circle().fill(step < spoken ? Gallery.green : Gallery.quiet.opacity(0.3))
                            .frame(width: 9, height: 9)
                            .scaleEffect(step == spoken - 1 ? 1.35 : 1)
                            .animation(.spring(duration: 0.4, bounce: 0.6), value: spoken)
                    }
                }
            }
            .padding(14)

            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 12) {
                        scene
                        ForEach(turns) { turn in bubble(turn).id(turn.id) }
                        if thinking {
                            HStack { TypingDots(); Spacer() }.padding(.horizontal, 6)
                        }
                        if finished { summary }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(.horizontal, 16).padding(.bottom, 12)
                }
                .onChange(of: turns.count) { withAnimation { reader.scrollTo("end", anchor: .bottom) } }
                .onChange(of: finished) { withAnimation { reader.scrollTo("end", anchor: .bottom) } }
            }

            if !finished { controls }
        }
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
        .sensoryFeedback(.impact, trigger: turns.count)
        .onAppear {
            partner.open(mission)
            withAnimation(.easeInOut(duration: 16).repeatForever(autoreverses: true)) { drift = true }
            guard turns.isEmpty else { return }
            turns = [Turn(mine: false, text: mission.opener)]
            if Stagehand.screen == "live", Stagehand.stage > 0 {
                turns += [Turn(mine: true, text: "I booked room for tonight and I very tired.",
                               better: "I booked a room for tonight and I'm very tired.", why: "a before room; I'm, not I"),
                          Turn(mine: false, text: mission.script[1])]
                finished = Stagehand.stage > 1
            } else {
                voice.say(mission.opener)
            }
        }
        .onDisappear {
            voice.hush()
            if listener.isListening { listener.toggle() }
        }
    }

    /// The place, the character and the task.
    private var scene: some View {
        VStack(alignment: .leading, spacing: 10) {
            Color.clear.frame(height: 150)
                .overlay {
                    if let image = mission.image {
                        Image(image).resizable().scaledToFill()
                            .scaleEffect(drift ? 1.16 : 1.02, anchor: drift ? .bottomLeading : .topTrailing)
                    } else {
                        LinearGradient(colors: [Gallery.green, Gallery.ink], startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image(systemName: mission.symbol).font(.system(size: 64, weight: .bold))
                            .foregroundStyle(.white.opacity(0.9))
                            .symbolEffect(.breathe, options: .repeating)
                    }
                }
                .clipShape(.rect(cornerRadius: 26))
            Text("המשימה שלך").font(.caption.weight(.heavy)).foregroundStyle(Gallery.accent)
            Text(mission.you).font(.callout).fixedSize(horizontal: false, vertical: true)
            if !partner.ready {
                Text("המודל של המכשיר לא זמין כרגע, אז הדמות עונה מתסריט ואין תיקונים. מפעילים ב-Apple Intelligence שבהגדרות.")
                    .font(.caption).foregroundStyle(Gallery.quiet)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bubble(_ turn: Turn) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if turn.mine {
                Text(turn.text).frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                if let better = turn.better {
                    Divider()
                    Label("אפשר מדויק יותר", systemImage: "wand.and.stars").font(.caption.weight(.heavy))
                    Text(Spoken.compare(target: better, said: turn.text).marked).font(.callout.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, .leftToRight)
                    if let why = turn.why, !why.isEmpty {
                        Text(why).font(.caption).foregroundStyle(Gallery.quiet)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                }
            } else {
                HStack(alignment: .top) {
                    SpokenLine(text: turn.text, voice: voice, font: .body.weight(.medium))
                    Button { voice.say(turn.text) } label: { Image(systemName: "speaker.wave.2.fill").font(.footnote) }
                        .buttonStyle(.plain).foregroundStyle(Gallery.quiet)
                }
            }
        }
        .padding(14)
        .background(turn.mine ? Gallery.green.opacity(0.16) : Gallery.raised, in: .rect(cornerRadius: 20))
        .padding(turn.mine ? .leading : .trailing, 34)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var controls: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(mission.phrases, id: \.en) { phrase in
                        Button { voice.say(phrase.en) } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(phrase.en).font(.footnote.weight(.semibold))
                                Text(phrase.he).font(.caption2).foregroundStyle(Gallery.quiet)
                            }
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Gallery.raised, in: .rect(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
            .environment(\.layoutDirection, .leftToRight)
            if listener.isListening, !listener.text.isEmpty {
                Text(listener.text).font(.callout).foregroundStyle(Gallery.quiet)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(.horizontal, 18)
            }
            Button {
                if listener.isListening {
                    Task {
                        await listener.stop()
                        await send(listener.text)
                    }
                } else {
                    voice.hush()
                    Task { await listener.start() }
                }
            } label: {
                Label(listener.isListening ? "סיימתי לדבר" : "דבר", systemImage: listener.isListening ? "arrow.up.circle.fill" : "mic.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .prominent(listener.isListening ? Gallery.red : Gallery.ink, text: listener.isListening ? .white : Gallery.onInk)
            .disabled(thinking)
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 10)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("המשימה הושלמה").font(Gallery.serif(26))
            Text(fixes.isEmpty ? "שש תשובות באנגלית, בלי תיקונים."
                 : "שש תשובות באנגלית. \(fixes.count) משפטים שלך נכנסו לחזרות, כדי שבפעם הבאה ייצאו נכון.")
                .font(.callout).foregroundStyle(Gallery.quiet)
            ForEach(fixes) { turn in
                Text(turn.better ?? "").font(.subheadline.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
            }
            Button {
                City.deposit(coins: 60 + (spoken - fixes.count) * 10)
                Mission.done.insert(mission.id)
                dismiss()
            } label: {
                Text("סיום, \(60 + (spoken - fixes.count) * 10) מטבעות לעיר").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.green, text: .white)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }

    /// Takes what was said, lets the character answer it and the teacher check it.
    private func send(_ said: String) async {
        let said = said.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !said.isEmpty else { return }
        let mine = Turn(mine: true, text: said)
        withAnimation(Gallery.land) { turns.append(mine) }
        listener.settled = ""
        listener.pending = ""
        thinking = true
        async let checked = partner.review(said)
        let last = spoken >= length
        var answer = await partner.reply(to: last ? said + " (This is the end of the conversation: close it politely in one sentence.)" : said)
        if answer == nil || answer?.isEmpty == true { answer = mission.script[min(max(spoken - 1, 0), mission.script.count - 1)] }
        if let fix = await checked, let index = turns.firstIndex(where: { $0.id == mine.id }) {
            withAnimation(Gallery.land) {
                turns[index].better = fix.better
                turns[index].why = fix.why
            }
            mind.keep(said: said, better: fix.better, why: fix.why)
        }
        thinking = false
        let line = answer ?? ""
        withAnimation(Gallery.land) { turns.append(Turn(mine: false, text: line)) }
        voice.say(line)
        if last {
            Sound.play(.cheer)
            withAnimation(Gallery.land) { finished = true }
        }
    }
}

/// Three dots that rise in turn while the character thinks.
struct TypingDots: View {
    @State private var up = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { dot in
                Circle().fill(Gallery.quiet).frame(width: 8, height: 8)
                    .offset(y: up ? -5 : 2)
                    .animation(.easeInOut(duration: 0.45).repeatForever().delay(Double(dot) * 0.15), value: up)
            }
        }
        .padding(14)
        .background(Gallery.raised, in: .rect(cornerRadius: 18))
        .onAppear { up = true }
    }
}

/// The card of a mission on the home screen.
struct MissionCard: View {
    var mission: Mission

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: Mission.done.contains(mission.id) ? "checkmark.circle.fill" : mission.symbol)
                .font(.footnote.bold()).padding(7).background(.black.opacity(0.4), in: .circle)
            Spacer(minLength: 0)
            Text(mission.title).font(Gallery.serif(19)).multilineTextAlignment(.leading)
            Text(mission.place).font(.caption).opacity(0.9).multilineTextAlignment(.leading)
        }
        .padding(14)
        .frame(width: 170, height: 200, alignment: .leading)
        .foregroundStyle(.white)
        .background {
            ZStack {
                LinearGradient(colors: [Gallery.green, Gallery.ink], startPoint: .topLeading, endPoint: .bottomTrailing)
                if let image = mission.image {
                    Color.clear.overlay { Image(image).resizable().scaledToFill() }.clipped()
                }
                LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.8)], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: .bottom)
            }
        }
        .clipShape(.rect(cornerRadius: 26))
    }
}
