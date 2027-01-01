import SwiftUI

// MARK: Captions with holes

/// The round runs with its words, all but the six expressions. At each hole
/// it waits until the right words are put in.
struct CaptionStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    @Binding var caught: [String: Bool]
    var next: () -> Void

    @State private var at = 0
    @State private var waiting = false
    @State private var options: [String] = []
    @State private var wrong: Set<String> = []
    @State private var over = false
    @State private var started = false

    /// The holes in the order in which they are heard.
    private var holes: [Arena.Chunk] { round.chunks.sorted { ($0.line, $0.w[0]) < ($1.line, $1.w[0]) } }

    var body: some View {
        let now = round.line(at: reel.time) ?? 0
        VStack(spacing: 0) {
            StageScene(debate: debate, who: round.lines[now].who, level: reel.level, height: 200)
                .clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RunningLine(line: round.lines[now], time: reel.time, covered: covered(now))
                        .padding(18).background(Gallery.raised, in: .rect(cornerRadius: 24))
                    if waiting {
                        Text("מה נאמר כאן?").font(.headline)
                        ForEach(options, id: \.self) { option in
                            Button { choose(option) } label: {
                                Text(option).font(.body.weight(.bold)).frame(maxWidth: .infinity).padding(15)
                                    .environment(\.layoutDirection, .leftToRight)
                                    .foregroundStyle(wrong.contains(option) ? Gallery.quiet : .white)
                                    .background(wrong.contains(option) ? Gallery.quiet.opacity(0.18) : Gallery.blue, in: .rect(cornerRadius: 18))
                            }
                            .buttonStyle(Press())
                            .disabled(wrong.contains(option))
                        }
                    } else if over {
                        Text("\(caught.values.filter { $0 }.count) מתוך \(holes.count) ביטויים הושלמו בניסיון ראשון").font(Gallery.serif(24))
                        Text("מי שלא הושלם יחזור אליך בחזרות מוקדם יותר.").foregroundStyle(Gallery.quiet)
                    } else {
                        Text(round.lines[now].he).font(.callout).foregroundStyle(Gallery.quiet).lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(20)
            }
            if over {
                CourseButton(title: "הלאה, ללוח הטיעונים", action: next)
            } else if !waiting {
                Button(reel.playing ? "השהיה" : (started ? "המשך" : "להתחיל")) {
                    if reel.playing { reel.pause() } else if started { reel.resume() } else { run(from: 0) }
                }
                .buttonStyle(.glass).padding(.bottom, 16)
            }
        }
        .onAppear {
            if Stagehand.screen == "arena" {
                reel.pose(at: round.lines[holes[0].line].w[holes[0].w[0]][0] - 0.05)
                ask()
                return
            }
            caught = [:]
            run(from: 0)
        }
    }

    private func covered(_ line: Int) -> Set<Int> {
        Set(holes.enumerated().filter { $0.offset >= at && $0.element.line == line }.flatMap { Array($0.element.w[0]..<$0.element.w[1]) })
    }

    private func run(from: Double) {
        started = true
        let stop = holes.indices.contains(at) ? max(from + 0.05, round.lines[holes[at].line].w[holes[at].w[0]][0] - 0.02) : nil
        reel.play(round.audio, from: from, to: stop) {
            if holes.indices.contains(at) { ask() } else { withAnimation(Gallery.land) { over = true } }
        }
    }

    private func ask() {
        let others = round.chunks.map(\.en).filter { $0 != holes[at].en }.shuffled().prefix(2)
        options = ([holes[at].en] + others).shuffled()
        wrong = []
        withAnimation(Gallery.land) { waiting = true }
    }

    private func choose(_ option: String) {
        let hole = holes[at]
        guard option == hole.en else {
            wrong.insert(option)
            caught[hole.id] = false
            return Juice.failure()
        }
        if caught[hole.id] == nil { caught[hole.id] = true }
        Juice.success()
        Sound.play(.coin)
        let from = max(0, round.lines[hole.line].w[hole.w[0]][0] - 0.04)
        withAnimation(Gallery.land) { waiting = false; at += 1 }
        run(from: from)
    }
}

// MARK: Who claimed what

/// The argument as a board: each claim is sent to whoever made it, and then
/// the place in the debate where it was said is heard.
struct BoardStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    var next: () -> Void

    @State private var index = 0
    @State private var placed: [(claim: Arena.Claim, right: Bool)] = []
    @State private var drag: CGSize = .zero
    @State private var shake = 0

    /// Two speakers, or, when only one of them spoke, what was said against what was not.
    private var sides: [Arena.Speaker] {
        let both = [Arena.Role.against, .for].compactMap { role in debate.speakers.first { $0.role == role } }
        guard round.claims.contains(where: { $0.who == "none" }) else { return both }
        return [Arena.Speaker(id: "none", name: "לא נאמר", role: .guest, he: "")] + both.filter { side in round.claims.contains { $0.who == side.id } }
    }
    /// Mixed, but the same at every visit.
    private var claims: [Arena.Claim] { round.claims.sorted { $0.en.count % 7 < $1.en.count % 7 } }
    private func label(_ side: Arena.Speaker) -> String { side.id == "none" ? side.name : side.first }

    var body: some View {
        VStack(spacing: 0) {
            StageScene(debate: debate, who: reel.playing ? round.line(at: reel.time).map { round.lines[$0].who } : nil, level: reel.level, height: 210)
                .clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 12)
            HStack(alignment: .top, spacing: 10) {
                ForEach(sides) { side in column(side) }
            }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 12).padding(.top, 10)
            Spacer(minLength: 8)
            if claims.indices.contains(index) {
                VStack(spacing: 8) {
                    Text(claims[index].en).font(.title3.weight(.bold)).multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .leftToRight)
                        .padding(20).frame(maxWidth: .infinity)
                        .background(Gallery.ochre, in: .rect(cornerRadius: 24))
                        .foregroundStyle(Juice.ink)
                        .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                        .rotationEffect(.degrees(Double(drag.width) / 18))
                        .offset(drag)
                        .keyframeAnimator(initialValue: CGFloat(0), trigger: shake) { view, x in view.offset(x: x) } keyframes: { _ in
                            CubicKeyframe(-12, duration: 0.07); CubicKeyframe(12, duration: 0.07); CubicKeyframe(0, duration: 0.09)
                        }
                        .gesture(DragGesture().onChanged { drag = $0.translation }.onEnded { value in
                            let sent = abs(value.translation.width) > 70
                            // Screen sides are fixed: the one against stands on the left.
                            if sent { send(value.translation.width < 0 ? sides.first : sides.last) }
                            withAnimation(Gallery.land) { drag = .zero }
                        })
                    Text(round.claims.contains { $0.who == "none" } ? "נטען בסיבוב הזה, או לא? זרוק לצד הנכון או הקש על הכותרת" : "זרוק לצד של מי שטען את זה, או הקש על שמו").font(.footnote).foregroundStyle(Gallery.quiet)
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            } else {
                Text("\(placed.filter(\.right).count) מתוך \(claims.count) בניסיון ראשון. הקשה על טענה משמיעה את הרגע שבו נאמרה.")
                    .font(.callout).multilineTextAlignment(.center).padding(.horizontal, 24)
                CourseButton(title: "הלאה, לצפייה החמה", action: next)
            }
        }
        .onAppear {
            guard Stagehand.screen == "arena", Stagehand.demo else { return }
            placed = claims.prefix(3).map { ($0, true) }
            index = min(3, claims.count)
        }
    }

    private func column(_ side: Arena.Speaker) -> some View {
        let tint = side.id == "none" ? Gallery.quiet : (side.role == .for ? Gallery.blue : Gallery.coral)
        return VStack(alignment: .leading, spacing: 8) {
            Button { send(side) } label: {
                Text(label(side)).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
                    .foregroundStyle(.white).background(tint, in: .capsule)
            }
            .buttonStyle(Press())
            ForEach(placed.indices.filter { placed[$0].claim.who == side.id }, id: \.self) { item in
                Button { evidence(placed[item].claim) } label: {
                    Text(placed[item].claim.en).font(.footnote.weight(.semibold)).multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                        .background(tint.opacity(0.16), in: .rect(cornerRadius: 14))
                }
                .buttonStyle(Press())
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    @State private var missed = false

    private func send(_ side: Arena.Speaker?) {
        guard claims.indices.contains(index), let side else { return }
        let claim = claims[index]
        guard side.id == claim.who else {
            missed = true
            shake += 1
            return Juice.failure()
        }
        Juice.success()
        Sound.play(.snap)
        withAnimation(Gallery.land) { placed.append((claim, !missed)); index += 1 }
        missed = false
        evidence(claim)
    }

    private func evidence(_ claim: Arena.Claim) {
        guard round.lines.indices.contains(claim.line) else { return }
        let line = round.lines[claim.line]
        reel.play(round.audio, from: max(0, line.t[0] - 0.1), to: line.t[1] + 0.15)
    }
}

// MARK: His turn

/// The other side says its line, and he answers it aloud. The phone writes
/// down what he said, one thing is put right, and a model answer is heard.
struct DuelStep: View {
    var debate: Arena.Debate
    var round: Arena.Round
    @ObservedObject var reel: Reel
    var next: () -> Void

    @EnvironmentObject private var mind: Mind
    @StateObject private var listener = Listener()
    @StateObject private var partner = Partner()
    @State private var said = ""
    @State private var fix: (better: String, why: String)?
    @State private var thinking = false
    @State private var checked = false

    private var duel: Arena.Duel { round.duel }
    private var used: [Arena.Chunk] {
        let words = Spoken.words(said).joined(separator: " ")
        return round.chunks.filter { words.contains(Spoken.words($0.en).joined(separator: " ")) }
    }

    var body: some View {
        let line = round.lines[duel.line]
        VStack(spacing: 0) {
            StageScene(debate: debate, who: listener.isListening ? nil : line.who, level: reel.level, height: 190)
                .clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(duel.ask).font(Gallery.serif(24)).fixedSize(horizontal: false, vertical: true)
                    Button { challenge() } label: { Label("לשמוע שוב את הטענה", systemImage: "speaker.wave.2.fill") }.buttonStyle(.glass)
                    if said.isEmpty {
                        Text("פתיחה אפשרית").font(.footnote.weight(.heavy)).foregroundStyle(Gallery.quiet)
                        ForEach(duel.openers, id: \.en) { opener in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(opener.en).font(.body.weight(.bold)).frame(maxWidth: .infinity, alignment: .leading)
                                    .environment(\.layoutDirection, .leftToRight)
                                Text(opener.he).font(.footnote).foregroundStyle(Gallery.quiet)
                            }
                            .padding(13).background(Gallery.raised, in: .rect(cornerRadius: 16))
                        }
                    }
                    if listener.isListening || !said.isEmpty {
                        Text(listener.isListening ? (listener.text.isEmpty ? "…" : listener.text) : said)
                            .font(.title3.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, .leftToRight)
                            .padding(16).background(Gallery.green.opacity(0.16), in: .rect(cornerRadius: 20))
                    }
                    if !said.isEmpty {
                        if !used.isEmpty {
                            Label("השתמשת ב: " + used.map(\.en).joined(separator: " · "), systemImage: "sparkles").font(.subheadline.weight(.bold)).foregroundStyle(Gallery.green)
                        }
                        if thinking { HStack { TypingDots(); Text("בודק משפט אחד").font(.footnote).foregroundStyle(Gallery.quiet) } }
                        if let fix {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("אפשר מדויק יותר", systemImage: "wand.and.stars").font(.caption.weight(.heavy))
                                Text(fix.better).font(.body.weight(.bold))
                                    .frame(maxWidth: .infinity, alignment: .leading).environment(\.layoutDirection, .leftToRight)
                                Text(fix.why).font(.footnote).foregroundStyle(Gallery.quiet)
                                    .frame(maxWidth: .infinity, alignment: .leading).environment(\.layoutDirection, .leftToRight)
                                Text("נכנס לחזרות שלך").font(.caption).foregroundStyle(Gallery.quiet)
                            }
                            .padding(16).background(Gallery.raised, in: .rect(cornerRadius: 20))
                        } else if checked, !thinking {
                            Text(partner.ready ? "לא נמצאה טעות שכדאי לתקן." : "המודל של המכשיר לא זמין, אז אין תיקון. אפשר להשוות לתשובה שלמטה.")
                                .font(.footnote).foregroundStyle(Gallery.quiet)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("תשובה אפשרית").font(.caption.weight(.heavy))
                                Spacer()
                                Button { reel.play(round.clips, from: duel.say[0], to: duel.say[1]) } label: { Image(systemName: "speaker.wave.2.fill") }.buttonStyle(.glass)
                                    .accessibilityLabel("להשמיע את התשובה")
                            }
                            Text(duel.model).font(.body.weight(.semibold)).lineSpacing(4).frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                            Text(duel.modelHe).font(.footnote).foregroundStyle(Gallery.quiet)
                        }
                        .padding(16).background(Gallery.raised, in: .rect(cornerRadius: 20))
                    }
                }
                .padding(20)
            }
            if said.isEmpty {
                Button { mic() } label: {
                    Label(listener.isListening ? "סיימתי" : "לענות בקול", systemImage: listener.isListening ? "stop.fill" : "mic.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .prominent(listener.isListening ? Gallery.red : Gallery.green)
                .padding(.horizontal, 20).padding(.top, 8)
                Button("לדלג על הדיבור") { next() }.font(.footnote).foregroundStyle(Gallery.quiet).padding(.vertical, 10)
            } else {
                HStack(spacing: 0) {
                    Button { said = ""; fix = nil; checked = false } label: { Label("שוב", systemImage: "arrow.counterclockwise").padding(.vertical, 8) }
                        .buttonStyle(.glass).padding(.leading, 20)
                    CourseButton(title: "לסיום", action: next)
                }
            }
        }
        .onAppear {
            partner.openTeacher()
            if Stagehand.screen == "arena" {
                if Stagehand.demo { said = "I see your point, but it boils down to what we can prove."; checked = true }
                return
            }
            challenge()
        }
        .onDisappear { if listener.isListening { listener.toggle() } }
    }

    private func challenge() {
        let line = round.lines[duel.line]
        reel.play(round.audio, from: max(0, line.t[0] - 0.1), to: line.t[1] + 0.15)
    }

    private func mic() {
        if listener.isListening {
            Task {
                await listener.stop()
                said = listener.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !said.isEmpty else { return Juice.failure() }
                Juice.success()
                thinking = true
                // One sentence at a time is what the model on the phone can judge.
                let sentences = said.split(whereSeparator: { ".?!".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }
                for sentence in sentences.filter({ $0.split(separator: " ").count > 3 }).prefix(4) {
                    if let found = await partner.review(sentence) {
                        fix = found
                        mind.keep(said: sentence, better: found.better, why: found.why)
                        break
                    }
                }
                thinking = false
                checked = true
            }
        } else {
            reel.pause()
            Task { await listener.start() }
        }
    }
}

// MARK: The end

struct ArenaRoundEnd: View {
    var round: Arena.Round
    var first: Understanding
    var last: Understanding
    var from: Double
    var to: Double
    var caught: [String: Bool]
    var close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("מה שהיה רעש, עכשיו דיבור").font(Gallery.display(46)).fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        number(from, "בהתחלה", Gallery.coral)
                        Image(systemName: "arrow.left").font(.title.weight(.heavy)).foregroundStyle(Gallery.quiet)
                        number(to, "עכשיו", Gallery.green)
                    }
                    UnderstandingCurve(first: first, last: last).frame(height: 130)
                        .padding(14).background(Gallery.raised, in: .rect(cornerRadius: 24))
                    Text("נכנסו לחזרות שלך").font(.headline)
                    ForEach(round.chunks) { chunk in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: caught[chunk.id] == false ? "arrow.uturn.backward.circle.fill" : "checkmark.circle.fill")
                                .foregroundStyle(caught[chunk.id] == false ? Gallery.ochre : Gallery.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(chunk.en).font(.subheadline.weight(.bold))
                                Text(chunk.he).font(.footnote).foregroundStyle(Gallery.quiet)
                            }
                        }
                    }
                }
                .padding(20)
            }
            CourseButton(title: "סיום", action: close)
        }
        .overlay { Confetti() }
        .onAppear { Sound.play(.cheer); Juice.success() }
    }

    private func number(_ share: Double, _ label: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            CountUp(value: Int((share * 100).rounded()), font: Gallery.display(76)).foregroundStyle(tint)
            Text(label).font(.subheadline.weight(.bold)).foregroundStyle(Gallery.quiet)
        }
    }
}
