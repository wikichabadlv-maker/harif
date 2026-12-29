import SwiftUI

// MARK: The opening

/// One unanswered message. Everything he already read is inside it.
struct MessageOpening: View {
    var close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var hour = 14 * 60 + 2
    @State private var ready = false
    @State private var thought: String?
    @State private var shown = 0

    private let thoughts = ["הוא כועס עליי", "הוא עסוק", "קרה לו משהו", "הוא ראה ומתעלם"]
    private var opening: Book.Opening { Book.shared.opening }
    private var ended: Bool { shown > opening.lines.count }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass).accessibilityLabel("סגירה")
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        phone
                        if ready {
                            if let thought {
                                Text("\"\(thought)\"").font(Gallery.serif(28)).foregroundStyle(Loom.gold)
                                ForEach(opening.lines.prefix(shown), id: \.n) { line in
                                    HStack(alignment: .top, spacing: 14) {
                                        Text("\(line.n)").font(.headline.weight(.black)).foregroundStyle(Loom.night)
                                            .frame(width: 38, height: 38).background(line.n < 4 ? Loom.gold : Loom.coral, in: .circle)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(line.word).font(.headline).foregroundStyle(line.n < 4 ? Loom.gold : Loom.coral)
                                            Text(line.t).font(.body).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                                    .accessibilityElement(children: .combine)
                                }
                                if ended {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(opening.bottom).font(Gallery.serif(23)).lineSpacing(3)
                                        Text("אלה שבעת הפרקים הראשונים. לא צריך לזכור אותם מהקריאה: נבנה כל אחד מהתחלה.").font(.callout).foregroundStyle(Loom.cream.opacity(0.85))
                                        Text(opening.note).font(.footnote).foregroundStyle(Loom.quiet)
                                    }
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(20).background(Loom.table, in: .rect(cornerRadius: 24))
                                    .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Loom.mint, lineWidth: 2) }
                                }
                            } else {
                                Text("חמש שעות. מה עלה לך בראש ראשון?").font(Gallery.serif(26)).fixedSize(horizontal: false, vertical: true)
                                ForEach(thoughts, id: \.self) { item in
                                    PlainChoice(text: item) { withAnimation(Gallery.land) { thought = item; shown = 1 } }
                                }
                            }
                        }
                        Color.clear.frame(height: 10).id("foot")
                    }
                    .padding(20)
                }
                .onChange(of: shown) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
            }
            if thought != nil {
                CourseButton(title: ended ? "אל המפה" : (shown == opening.lines.count ? "ומה יוצא מכל זה?" : "ומה עוד?")) {
                    if ended { BookProgress.shared.open(); close() } else { Juice.tap(.soft); withAnimation(Gallery.land) { shown += 1 } }
                }
            }
        }
        .background(Loom.night.ignoresSafeArea())
        .foregroundStyle(Loom.cream)
        .task {
            if Stagehand.demo { hour = 19 * 60 + 2; ready = true; thought = thoughts[0]; shown = 5; return }
            if !still {
                try? await Task.sleep(for: .milliseconds(900))
                for step in 1...30 {
                    try? await Task.sleep(for: .milliseconds(55))
                    withAnimation(.linear(duration: 0.05)) { hour = 14 * 60 + 2 + step * 10 }
                }
            }
            hour = 19 * 60 + 2
            withAnimation(Gallery.land) { ready = true }
        }
    }

    private var phone: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Circle().fill(Loom.lilac).frame(width: 38, height: 38).overlay { Text("ע").font(.headline.weight(.black)).foregroundStyle(Loom.night) }
                Text("עומר").font(.headline)
                Spacer()
                Text(String(format: "%d:%02d", hour / 60, hour % 60)).font(.title2.weight(.bold)).monospacedDigit().contentTransition(.numericText())
            }
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("היי, אפשר לדבר היום? זה חשוב לי").font(.body)
                    HStack(spacing: 4) {
                        Text("14:02").font(.caption2)
                        Image(systemName: "checkmark").font(.caption2.weight(.bold)).overlay { Image(systemName: "checkmark").font(.caption2.weight(.bold)).offset(x: 5) }
                            .foregroundStyle(Loom.sky)
                    }
                    .foregroundStyle(Loom.quiet)
                }
                .padding(14).background(Color(hex: 0x1F4D3A), in: .rect(cornerRadius: 18))
                Spacer(minLength: 40)
            }
            Color.clear.frame(height: 24)
        }
        .padding(18).background(Loom.table, in: .rect(cornerRadius: 26))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("שלחת לעומר הודעה בשתיים. בשבע בערב עדיין אין תשובה, והיא נקראה.")
    }
}

struct PlainChoice: View {
    var text: String
    var tap: () -> Void
    var body: some View {
        Button { Juice.tap(); tap() } label: {
            Text(text).font(.body.weight(.semibold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                .padding(16).background(Loom.table, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(Press())
    }
}

// MARK: Situations

/// Repetition that is never the same question: a new moment from life, and
/// he names the chapter at work in it.
struct SituationRound: View {
    var numbers: [Int]
    var close: () -> Void

    @ObservedObject private var progress = BookProgress.shared
    @State private var queue: [Int] = []
    @State private var index = 0
    @State private var text = ""
    @State private var open = false
    @State private var held = 0

    var body: some View {
        VStack(spacing: 0) {
            RoundBar(index: index, count: queue.count, close: close)
            if queue.indices.contains(index), let chapter = Book.shared.chapter(queue[index]) {
                card(chapter).id(index)
            } else {
                RoundEnd(title: held == queue.count ? "הכול תפוס" : "\(held) מתוך \(queue.count)",
                         text: held == queue.count ? "הקשרים מתוחים שוב. בפעם הבאה הם יחזרו מאוחר יותר." : "מה שלא עלה יחזור בעוד יומיים, במצב אחר.", close: close)
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
        .onAppear {
            guard queue.isEmpty else { return }
            queue = numbers
            if Stagehand.demo { open = true }
        }
    }

    private func card(_ chapter: Book.Chapter) -> some View {
        let turn = (progress.knots[chapter.number]?.situations ?? 0) % chapter.situations.count
        let item = chapter.situations[turn]
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(item.t).font(Gallery.serif(27)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                        .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Loom.table, in: .rect(cornerRadius: 28))
                    Text("מה פועל כאן? ואיזו הוכחה הולכת איתו?").font(.headline)
                    ThoughtField(text: $text)
                    if open {
                        VStack(alignment: .leading, spacing: 8) {
                            ArtBanner(name: Film.proof(chapter.number), height: 170, corner: 16)
                            Text("פרק \(chapter.number) · \(chapter.word)").font(Gallery.serif(24)).foregroundStyle(Loom.gold)
                            Text(item.a).font(.body).lineSpacing(3)
                            Text("ההוכחה: \(chapter.proof.name)").font(.callout.weight(.bold)).foregroundStyle(Loom.mint)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Loom.table, in: .rect(cornerRadius: 24)).transition(.opacity)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            if open {
                HStack(spacing: 10) {
                    Button { mark(chapter, false) } label: { Text("לא עלה לי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }.buttonStyle(.glass)
                    Button { mark(chapter, true) } label: { Text("ידעתי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }.prominent(Gallery.green)
                }
                .padding(.horizontal, 20).padding(.vertical, 12)
            } else {
                CourseButton(title: "לראות") { Juice.tap(); withAnimation(Gallery.land) { open = true } }
            }
        }
    }

    private func mark(_ chapter: Book.Chapter, _ right: Bool) {
        progress.situation(chapter.number, right: right)
        if right { held += 1; Sound.play(.coin); Juice.success() } else { Juice.tap() }
        withAnimation(Gallery.land) { index += 1; open = false; text = "" }
    }
}

struct RoundBar: View {
    var index: Int
    var count: Int
    var close: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                .buttonStyle(.glass).accessibilityLabel("סגירה")
            HStack(spacing: 4) {
                ForEach(0..<max(count, 1), id: \.self) { step in
                    Capsule().fill(step < index ? Loom.mint : (step == index ? Loom.gold : Loom.quiet.opacity(0.3))).frame(height: 6)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}

private struct RoundEnd: View {
    var title: String
    var text: String
    var close: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text(title).font(Gallery.display(64)).foregroundStyle(Loom.gold)
            Text(text).font(.title3).lineSpacing(4)
            Spacer()
            CourseButton(title: "חזרה למפה", action: close).padding(.horizontal, -20)
        }
        .padding(.horizontal, 20).frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { Sound.play(.cheer); Juice.success() }
    }
}

// MARK: The blank map

/// The whole map from memory. A knot is only shown once he has tried.
struct BlankMap: View {
    var numbers: [Int]
    var exam: Bool
    var close: () -> Void

    @ObservedObject private var progress = BookProgress.shared
    @State private var recalled: Set<Int> = []
    @State private var held: Set<Int> = []
    @State private var asking: Book.Chapter?
    @State private var ended = false
    @State private var wasDue: Set<Int> = []

    var body: some View {
        VStack(spacing: 0) {
            RoundBar(index: recalled.count, count: numbers.count, close: close)
            if ended {
                RoundEnd(title: "\(held.count) מתוך \(numbers.count)", text: verdict, close: close)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(exam ? "מבחן המפה" : "מפה ריקה").font(Gallery.display(46))
                        Text("הקש על קשר. מה יצא מהפרק, ומה ההוכחה שלו? רק אחר כך הוא ייחשף.").font(.callout).foregroundStyle(Loom.quiet)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
                    LoomMap(tied: Set(numbers), blank: true, recalled: recalled) { number in
                        guard numbers.contains(number), !recalled.contains(number) else { return }
                        Juice.tap()
                        asking = Book.shared.chapter(number)
                    }
                    .frame(height: numbers.contains(17) ? LoomMap.height : 620, alignment: .top).clipped()
                }
                CourseButton(title: recalled.count == numbers.count ? "סיכום" : "לעצור כאן", enabled: !recalled.isEmpty) { finish() }
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
        .sheet(item: $asking) { chapter in
            RecallSheet(chapter: chapter) { claim, proof in
                withAnimation(Gallery.land) {
                    recalled.insert(chapter.number)
                    if claim && proof { held.insert(chapter.number) }
                }
                // Practice ahead of time is welcome, and does not move the schedule.
                if exam || wasDue.contains(chapter.number) { progress.recall(chapter.number, claim: claim, proof: proof) }
                asking = nil
            }
            .preferredColorScheme(.dark)
        }
        .onAppear {
            wasDue = Set(progress.due())
            if Stagehand.demo { recalled = [1, 2, 4] }
        }
    }

    private var verdict: String {
        guard exam else { return "עם הטענה וגם עם ההוכחה. מה שלא עלה הוא בדיוק מה שכדאי לפתוח עכשיו." }
        return held.count >= 6 ? "הגזע אצלך. נשאר חלק אחד: להסביר אותו לאדם אמיתי." : "פחות משישה. זה אומר שצריך לשנות את השיטה, לא אותך."
    }

    private func finish() {
        if exam, recalled.count == numbers.count { progress.exam(held.count) }
        withAnimation(Gallery.land) { ended = true }
    }
}

private struct RecallSheet: View {
    var chapter: Book.Chapter
    var done: (Bool, Bool) -> Void

    @State private var text = ""
    @State private var open = false
    @State private var claim = false
    @State private var proof = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("פרק \(chapter.number)").font(Gallery.display(44)).foregroundStyle(Loom.gold)
                    Text("מה יוצא ממנו? ומה ההוכחה?").font(Gallery.serif(24))
                    ThoughtField(text: $text)
                    if open {
                        Text("סמן מה באמת עלה לך").font(.headline)
                        TickRow(text: "מה יוצא: \(chapter.gain)", on: claim) { claim.toggle() }
                        TickRow(text: "ההוכחה: \(chapter.proof.name). \(chapter.proof.text)", on: proof) { proof.toggle() }
                    }
                }
                .padding(24)
            }
            CourseButton(title: open ? "להמשיך במפה" : "לחשוף") {
                if open { done(claim, proof) } else { withAnimation(Gallery.land) { open = true } }
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
    }
}

// MARK: Pulling a study out

/// A tied chapter seen from close: what holds it, and what happens to it
/// when one of its studies is pulled away.
struct ChapterSheet: View {
    var chapter: Book.Chapter
    var read: () -> Void
    var again: () -> Void
    var close: () -> Void

    @State private var pulled: Set<String> = Stagehand.demo ? ["מילים על זקנה והליכה".clear] : []
    @State private var shakes: CGFloat = 0
    @State private var watching = false
    private var carrying: Bool { chapter.studies.contains { $0.status == .carry && pulled.contains($0.name) } }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass).accessibilityLabel("סגירה")
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ArtBanner(name: Film.face(chapter.number), height: 200, corner: 26)
                        .overlay(alignment: .bottomLeading) {
                            if Film.of(chapter.number) != nil {
                                Button { watching = true } label: { Label("לצפות שוב בסרט", systemImage: "play.fill").font(.subheadline.weight(.bold)).padding(.horizontal, 4).padding(.vertical, 3) }
                                    .buttonStyle(.glass).padding(12)
                            }
                        }
                    if Echo.has(chapter.number) { EchoBar(number: chapter.number, ask: "כך הסברת את הפרק", only: true) }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("פרק \(chapter.number) · \(chapter.title)").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold)
                        Text(chapter.gain).font(Gallery.serif(28)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    }
                    .rotationEffect(.degrees(carrying ? 2.5 : 0), anchor: .topTrailing)
                    .opacity(carrying ? 0.6 : 1)
                    .modifier(Shake(turns: shakes))
                    Button(action: read) {
                        Label(BookDesk.shared.finished(chapter.number) ? "לקרוא שוב את הפרק המלא" : "לקרוא את הפרק המלא, עם מורה", systemImage: "book.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Loom.gold, text: Loom.night)
                    Text("שולפים מחקר").font(Gallery.serif(22)).padding(.top, 6)
                    Text("משוך סיב הצידה, או הקש עליו, וראה מה קורה לפרק.").font(.callout).foregroundStyle(Loom.quiet)
                    ForEach(chapter.studies, id: \.name) { study in
                        Fibre(study: study, out: pulled.contains(study.name)) { pull(study) }
                    }
                    if !pulled.isEmpty {
                        Text(verdict).font(.title3.weight(.semibold)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                            .background((carrying ? Loom.coral : Loom.mint).opacity(0.2), in: .rect(cornerRadius: 22))
                        Button { withAnimation(Gallery.land) { pulled = [] } } label: { Label("להחזיר הכול", systemImage: "arrow.uturn.backward").font(.headline) }
                            .buttonStyle(.glass)
                    }
                }
                .padding(20)
            }
            CourseButton(title: "לעבור שוב על הפרק", action: again)
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
        .fullScreenCover(isPresented: $watching) {
            if let film = Film.of(chapter.number) {
                LoomFilm(number: chapter.number, title: chapter.title, film: film, button: "חזרה", close: { watching = false }) { watching = false }
                    .preferredColorScheme(.dark)
            }
        }
    }

    private var verdict: String {
        if carrying { return "הפרק מתנדנד. על זה הוא נשען, ולכן את ההוכחה הזאת צריך להכיר הכי טוב." }
        if chapter.studies.contains(where: { $0.status == .fell && pulled.contains($0.name) }) {
            return "הסיב נקרע, והחוט מחזיק. בוויכוח אפשר לוותר עליו בלי להפסיד."
        }
        return "החוט דק יותר, אבל הוא מחזיק."
    }

    private func pull(_ study: Book.Study) {
        guard !pulled.contains(study.name) else { return }
        Sound.play(study.status == .carry ? .crash : .slide)
        study.status == .carry ? Juice.failure() : Juice.tap(.rigid)
        withAnimation(Gallery.land) { _ = pulled.insert(study.name) }
        if study.status == .carry { withAnimation(.linear(duration: 0.5)) { shakes += 1 } }
    }
}

private struct Fibre: View {
    var study: Book.Study
    var out: Bool
    var pull: () -> Void
    @State private var drag: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(study.name).font(.headline)
                Spacer()
                if out { StatusTag(status: study.status) }
            }
            Canvas { context, size in
                let color = StatusTag.say(study.status).2
                let gap: CGFloat = out ? size.width * 0.34 : 0
                for fibre in 0..<3 {
                    for half in [false, true] {
                        var path = Path()
                        let from: CGFloat = half ? size.width / 2 + gap / 2 : 0
                        let to: CGFloat = half ? size.width : size.width / 2 - gap / 2
                        for step in 0...30 {
                            let x = from + (to - from) * CGFloat(step) / 30
                            // Where it tore, the fibres come apart.
                            let near = out ? max(0, 1 - abs(x - (half ? from : to)) / 40) : 0
                            let y = size.height / 2 + CGFloat(sin(Double(x) * 0.11 + Double(fibre) * 2.09)) * 3 + near * CGFloat(fibre - 1) * 9
                            if step == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        context.stroke(path, with: .color((out ? color : Loom.gold).opacity(0.95 - Double(fibre) * 0.25)), lineWidth: 2.4)
                    }
                }
            }
            .frame(height: 34).offset(x: drag * 0.4)
            if out { Text(study.text).font(.callout).foregroundStyle(Loom.cream.opacity(0.85)).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(16).background(Loom.table, in: .rect(cornerRadius: 22))
        .contentShape(.rect)
        .onTapGesture(perform: pull)
        .gesture(DragGesture(minimumDistance: 24)
            .onChanged { if !out, abs($0.translation.width) > abs($0.translation.height) { drag = $0.translation.width } }
            .onEnded { _ in
                if abs(drag) > 80 { pull() }
                withAnimation(Gallery.snap) { drag = 0 }
            })
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("שליפת המחקר")
    }
}

// MARK: The café

/// Café Rimon in Jerusalem, where Kahneman and Tversky planned their first
/// joint study. Here sit those who do not agree.
struct Cafe: View {
    var close: () -> Void
    @ObservedObject private var progress = BookProgress.shared
    @State private var chosen: Book.Debate? = Stagehand.demo ? Book.shared.debates.first : nil

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { if chosen != nil { withAnimation(Gallery.land) { chosen = nil } } else { close() } } label: {
                    Image(systemName: chosen == nil ? "xmark" : "chevron.forward").font(.headline).frame(width: 26, height: 26)
                }
                .buttonStyle(.glass).accessibilityLabel(chosen == nil ? "סגירה" : "חזרה לשולחנות")
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            if let chosen {
                DebateView(debate: chosen) { withAnimation(Gallery.land) { self.chosen = nil } }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("קפה רימון").font(Gallery.display(58)).foregroundStyle(Loom.gold)
                        Text("בבית הקפה הזה בירושלים תכננו כהנמן וטברסקי את המחקר המשותף הראשון שלהם. הערב יושבים כאן שלושה שלא מסכימים איתך.")
                            .font(.body).lineSpacing(4).foregroundStyle(Loom.cream.opacity(0.85)).padding(.bottom, 6)
                        ForEach(Book.shared.debates) { debate in
                            Button { Juice.tap(); withAnimation(Gallery.land) { chosen = debate } } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: progress.debated(debate.id) ? "checkmark.circle.fill" : "cup.and.saucer.fill")
                                        .font(.title).foregroundStyle(progress.debated(debate.id) ? Loom.mint : Loom.gold).frame(width: 40)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(debate.title).font(Gallery.serif(21)).multilineTextAlignment(.leading)
                                        Text(debate.who).font(.footnote).foregroundStyle(Loom.quiet)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(18).background(Loom.table, in: .rect(cornerRadius: 24))
                            }
                            .buttonStyle(Press())
                        }
                    }
                    .padding(20)
                }
            }
        }
        .background {
            ZStack {
                Loom.night
                RadialGradient(colors: [Loom.gold.opacity(0.22), .clear], center: .init(x: 0.5, y: 0.02), startRadius: 10, endRadius: 420)
            }
            .ignoresSafeArea()
        }
        .foregroundStyle(Loom.cream)
    }
}

/// First the other side at its best, then a defence with something given up,
/// and then a new piece of evidence.
private struct DebateView: View {
    var debate: Book.Debate
    var done: () -> Void
    @State private var phase = Stagehand.demo ? 3 : 0
    @State private var texts = ["", "", ""]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        said(debate.claim, by: debate.who)
                        prompt("קודם נסח את העמדה שלו כך שהוא היה חותם עליה", 0)
                        if phase >= 1 { model("כך הוא היה אומר את זה", [["", debate.steel]]) }
                        if phase >= 1 { prompt("עכשיו ענה לו: טענה, ראיה, ויתור אחד", 1) }
                        if phase >= 2 { model("תשובה אפשרית", debate.defend) }
                        if phase >= 2 { said(debate.twist, by: "הוא לא מוותר"); prompt("מה זה משנה? ומה היה משנה את דעתך?", 2) }
                        if phase >= 3 { model("אפשר לומר", [["", debate.mind]]) }
                        Color.clear.frame(height: 8).id("foot")
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: phase) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
            }
            CourseButton(title: phase < 3 ? "להשוות" : "לקום מהשולחן") {
                if phase < 3 { Juice.tap(); withAnimation(Gallery.land) { phase += 1 } } else { BookProgress.shared.debate(debate.id); Juice.success(); done() }
            }
        }
    }

    private func said(_ text: String, by who: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(who).font(.caption.weight(.heavy)).foregroundStyle(Loom.lilac)
            Text(text).font(.title3.weight(.semibold)).lineSpacing(4)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Loom.lilac.opacity(0.2), in: .rect(cornerRadius: 24))
    }

    @ViewBuilder
    private func prompt(_ text: String, _ index: Int) -> some View {
        Text(text).font(.headline).fixedSize(horizontal: false, vertical: true)
        ThoughtField(text: $texts[index])
    }

    private func model(_ title: String, _ lines: [[String]]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.caption.weight(.heavy)).foregroundStyle(Loom.mint)
            ForEach(lines, id: \.self) { line in
                VStack(alignment: .leading, spacing: 1) {
                    if let head = line.first, !head.isEmpty { Text(head).font(.subheadline.weight(.heavy)).foregroundStyle(head.hasSuffix("ויתור") ? Loom.coral : Loom.mint) }
                    Text(line.last ?? "").font(.body).lineSpacing(3)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 22))
        .transition(.opacity)
    }
}
