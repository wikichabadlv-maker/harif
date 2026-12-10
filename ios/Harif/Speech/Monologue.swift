import SwiftUI

/// A subject to talk about alone, for a minute and more: the thing a real
/// conversation asks of him and short answers never train.
struct TalkTopic: Codable, Identifiable, Equatable {
    struct Phrase: Codable, Equatable {
        var en: String
        var he: String
    }

    var id: String
    var title: String
    /// The question, in English, as it would be asked.
    var prompt: String
    /// What to say, in Hebrew: a way to build the minute.
    var plan: [String]
    var phrases: [Phrase]
    var image: String?
    var world: Atom.World

    static let all: [TalkTopic] = {
        guard let url = Bundle.main.url(forResource: "speeches", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let speeches = try? JSONDecoder().decode([TalkTopic].self, from: data) else { return [] }
        return speeches.map { speech in
            var speech = speech
            speech.plan = speech.plan.map(\.clear)
            return speech
        }
    }()

    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "speeches.done") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "speeches.done") }
    }

    static var next: TalkTopic? { all.first { !done.contains($0.id) } ?? all.randomElement() }
}

/// "One-minute talk": the 4/3/2 method of Paul Nation, shortened for a phone.
/// The same subject is told three times, in 90, 60 and 45 seconds. Each time
/// the content is already there, so the mind is free for speed and form, and
/// the fluency gained carries over to new subjects. At the end the on-device
/// model checks the last telling: his own wrong sentences go into review, and
/// three better expressions are offered.
struct Monologue: View {
    var speech: TalkTopic
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @StateObject private var listener = Listener()
    @StateObject private var voice = Voice()
    @StateObject private var partner = Partner()

    struct Round: Identifiable {
        let id = UUID()
        var seconds: Int
        var text = ""
        var spoken: Double = 0
        var words: Int { text.split(whereSeparator: { $0 == " " || $0 == "\n" }).count }
        var pace: Int { spoken > 5 ? Int((Double(words) / spoken * 60).rounded()) : 0 }
    }

    @State private var rounds = [Round(seconds: 90), Round(seconds: 60), Round(seconds: 45)]
    @State private var turn = 0
    @State private var started: Date?
    @State private var now = Date.now
    @State private var fixes: [(said: String, better: String, why: String)] = []
    @State private var upgrades: [(en: String, he: String)] = []
    @State private var checking = false
    @State private var finished = false
    private let tick = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    private var left: Int {
        guard let started else { return rounds[min(turn, 2)].seconds }
        return max(0, rounds[min(turn, 2)].seconds - Int(now.timeIntervalSince(started)))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass)
                Text("נאום דקה").font(Gallery.serif(20))
                Spacer()
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { index in
                        Text("\(rounds[index].seconds)״")
                            .font(.caption.weight(.heavy))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(index < turn ? Gallery.green : (index == turn ? Gallery.ink : Gallery.quiet.opacity(0.2)), in: .capsule)
                            .foregroundStyle(index <= turn ? Gallery.onInk : Gallery.quiet)
                    }
                }
            }
            .padding(14)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if turn < 3 { stage } else { summary }
                }
                .padding(.horizontal, 18).padding(.bottom, 30)
            }

            if turn < 3 { mic }
        }
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
        .onAppear { partner.openTeacher() }
        .onReceive(tick) { date in
            now = date
            if started != nil, listener.isListening, left == 0 { Task { await finishRound() } }
        }
        .onDisappear {
            voice.hush()
            if listener.isListening { listener.toggle() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let image = speech.image {
                Color.clear.frame(height: 150)
                    .overlay { Image(image).resizable().scaledToFill() }
                    .clipShape(.rect(cornerRadius: 26))
            }
            Text(speech.title).font(Gallery.serif(28))
            HStack(alignment: .top) {
                Text(speech.prompt).font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                Button { voice.say(speech.prompt) } label: { Image(systemName: "speaker.wave.2.fill").padding(6) }
                    .buttonStyle(.glass)
            }
        }
    }

    @ViewBuilder
    private var stage: some View {
        let round = rounds[turn]
        VStack(alignment: .leading, spacing: 12) {
            Text(turn == 0 ? "סבב ראשון: לספר את הכול, בקצב שלך"
                 : turn == 1 ? "סבב שני: אותו תוכן, ב־60 שניות"
                 : "סבב אחרון: אותו תוכן, ב־45 שניות. מהר ושוטף")
                .font(.headline)
            if turn == 0 {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(speech.plan, id: \.self) { line in
                        Label(line, systemImage: "circle.fill").labelStyle(Bullet())
                    }
                }
                .font(.callout)
            } else {
                Text("בסבב הקודם: \(rounds[turn - 1].words) מילים, \(rounds[turn - 1].pace) מילים לדקה. עכשיו פחות זמן לאותו סיפור, אז לא לחפש מילים חדשות: להגיד את מה שכבר אמרת, יותר שוטף.")
                    .font(.callout).foregroundStyle(Gallery.quiet)
            }
            Text("ביטויים שיעזרו").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet).padding(.top, 4)
            FlowChips(phrases: speech.phrases) { voice.say($0) }

            if started != nil {
                Text("\(left)")
                    .font(Gallery.display(80))
                    .foregroundStyle(left <= 10 ? Gallery.red : Gallery.ink)
                    .contentTransition(.numericText(countsDown: true))
                    .frame(maxWidth: .infinity)
                    .animation(.default, value: left)
                if !listener.text.isEmpty {
                    Text(listener.text).font(.callout).foregroundStyle(Gallery.quiet)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, .leftToRight)
                }
            } else if round.text.isEmpty {
                Text("\(round.seconds) שניות").font(Gallery.display(60)).foregroundStyle(Gallery.quiet.opacity(0.5))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }

    private var mic: some View {
        Button {
            if listener.isListening {
                Task { await finishRound() }
            } else {
                voice.hush()
                Task {
                    await listener.start()
                    if listener.isListening { started = .now }
                }
            }
        } label: {
            Label(listener.isListening ? "סיימתי" : (turn == 0 ? "להתחיל לדבר" : "שוב, מהר יותר"),
                  systemImage: listener.isListening ? "stop.fill" : "mic.fill")
                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .prominent(listener.isListening ? Gallery.red : Gallery.ink, text: listener.isListening ? .white : Gallery.onInk)
        .padding(16)
    }

    private func finishRound() async {
        guard listener.isListening, turn < 3 else { return }
        let spoken = started.map { Date.now.timeIntervalSince($0) } ?? 0
        await listener.stop()
        rounds[turn].text = listener.text
        rounds[turn].spoken = spoken
        started = nil
        withAnimation(Gallery.land) { turn += 1 }
        if turn == 3 { await check() }
    }

    /// The last telling is the one checked: by then it is his best.
    private func check() async {
        let talk = rounds.last(where: { !$0.text.isEmpty })?.text ?? ""
        guard !talk.isEmpty else { return }
        checking = true
        for sentence in Self.sentences(talk).prefix(6) {
            if let fix = await partner.review(sentence) {
                withAnimation(Gallery.land) { fixes.append((sentence, fix.better, fix.why)) }
                mind.keep(said: sentence, better: fix.better, why: fix.why)
            }
        }
        upgrades = await partner.upgrades(for: talk, topic: speech.prompt)
        checking = false
        TalkTopic.done.insert(speech.id)
    }

    /// Speech comes with little punctuation: cut at sentence marks, else every dozen words.
    static func sentences(_ text: String) -> [String] {
        let marked = text.split(whereSeparator: { ".?!".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.split(separator: " ").count >= 4 }
        var out: [String] = []
        for piece in marked {
            let words = piece.split(separator: " ")
            stride(from: 0, to: words.count, by: 14).forEach { start in
                let chunk = words[start..<min(start + 14, words.count)].joined(separator: " ")
                if chunk.split(separator: " ").count >= 4 { out.append(chunk) }
            }
        }
        return out
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("השטף שלך בשלושה סבבים").font(Gallery.serif(22))
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(rounds) { round in
                    let top = max(rounds.map(\.pace).max() ?? 1, 1)
                    VStack(spacing: 4) {
                        Text("\(round.pace)").font(.headline).monospacedDigit()
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Gallery.green.opacity(0.35 + 0.65 * Double(round.pace) / Double(top)))
                            .frame(height: max(12, 110 * CGFloat(round.pace) / CGFloat(top)))
                        Text("\(round.seconds)״").font(.caption).foregroundStyle(Gallery.quiet)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text("מילים לדקה. דוברי אנגלית בשיחה רגילה: 120 עד 160.").font(.caption).foregroundStyle(Gallery.quiet)

            if checking {
                HStack { ProgressView(); Text("בודק את הסבב האחרון…").foregroundStyle(Gallery.quiet) }
            } else if !partner.ready {
                Text("המודל של המכשיר לא זמין כרגע, אז אין תיקונים. מפעילים ב-Apple Intelligence שבהגדרות.")
                    .font(.caption).foregroundStyle(Gallery.quiet)
            }
            if !fixes.isEmpty {
                Text("משפטים לתיקון (נכנסו לחזרות שלך)").font(.headline).padding(.top, 6)
                ForEach(fixes.indices, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(fixes[index].said).font(.footnote).foregroundStyle(Gallery.quiet)
                        Text(Spoken.compare(target: fixes[index].better, said: fixes[index].said).marked)
                            .font(.callout.weight(.semibold))
                        if !fixes[index].why.isEmpty { Text(fixes[index].why).font(.caption).foregroundStyle(Gallery.quiet) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(12)
                    .background(Gallery.raised, in: .rect(cornerRadius: 18))
                }
            } else if !checking, partner.ready {
                Text("לא נמצאו טעויות דקדוק בסבב האחרון.").font(.callout)
            }
            if !upgrades.isEmpty {
                Text("כך זה יישמע שוטף יותר").font(.headline).padding(.top, 6)
                ForEach(upgrades.indices, id: \.self) { index in
                    Button { voice.say(upgrades[index].en) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(upgrades[index].en).font(.callout.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                            Text(upgrades[index].he).font(.caption).foregroundStyle(Gallery.quiet)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .background(Gallery.raised, in: .rect(cornerRadius: 18))
                    }
                    .buttonStyle(.plain)
                }
            }
            Button {
                dismiss()
            } label: {
                Text("סיום").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.green, text: .white)
            .padding(.top, 8)
        }
    }
}

/// A small dot before a line of a plan.
struct Bullet: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon.font(.system(size: 6)).foregroundStyle(Gallery.green)
            configuration.title
        }
    }
}

/// Helpful phrases as chips that wrap onto as many lines as they need. A tap reads one aloud.
struct FlowChips: View {
    var phrases: [TalkTopic.Phrase]
    var say: (String) -> Void

    var body: some View {
        WrapLayout(spacing: 8) {
            ForEach(phrases, id: \.en) { phrase in
                Button { say(phrase.en) } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(phrase.en).font(.footnote.weight(.semibold))
                        Text(phrase.he).font(.caption2).foregroundStyle(Gallery.quiet)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Gallery.paper, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Lays its children out in rows, wrapping to a new row when one is full.
struct WrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += row + spacing; row = 0 }
            x += size.width + spacing
            row = max(row, size.height)
        }
        return CGSize(width: width, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += row + spacing; row = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}

/// The card of a talk subject in lists.
struct SpeechCard: View {
    var speech: TalkTopic

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: TalkTopic.done.contains(speech.id) ? "checkmark.circle.fill" : "waveform")
                    .font(.footnote.bold())
                Text("נאום דקה · 3 סבבים").font(.caption.weight(.heavy))
            }
            .foregroundStyle(Gallery.green)
            Text(speech.title).font(Gallery.serif(20)).multilineTextAlignment(.leading)
            Text(speech.prompt).font(.footnote).foregroundStyle(Gallery.quiet)
                .multilineTextAlignment(.leading).lineLimit(2)
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }
}
