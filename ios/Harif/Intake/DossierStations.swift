import SwiftUI

/// A second way through the same material, next to reading a chapter and
/// answering its cards. The material is cut into small stations, and every
/// station is walked in the same five steps: a short story, "why" questions,
/// building the thing with your hands, a blank page, and cases. A station
/// earns one star a day for a good blank page and closes after three stars
/// on three different days.
extension Dossier {
    struct Station: Codable, Identifiable {
        var id: String
        var icon: String
        var title: String
        var lead: String
        /// The story, as blocks of the same kinds a chapter page shows.
        var story: [Block]
        /// Pairs of a question and a model answer.
        var why: [[String]]
        var build: Exercise
        var blank: Blank
        var cases: Exercise
        /// Open cards of the reading way that a good blank page also strengthens.
        var cards: [String]?
        /// The name of the station's picture in the bundle, when it has one.
        var art: String?
    }

    /// `kind` is "pick" (rows of question, answer and maybe the id of a card
    /// of the reading way) or "fade" (a sentence whose bracketed words vanish).
    struct Exercise: Codable {
        var kind: String
        var title: String
        var options: [String]?
        var items: [[String]]?
        var text: String?
    }

    struct Blank: Codable {
        var ask: String
        var points: [String]
    }

    /// A harmless station for the build machine's photographs.
    static let sampleStations: [Station] = (1...3).map { n in
        Station(
            id: "st\(n)", icon: ["sun.max.fill", "globe", "moon.fill"][n - 1],
            title: ["מערכת השמש", "כדור הארץ", "הירח"][n - 1],
            lead: "שורה קצרה שאומרת מה יש בתחנה.",
            story: [
                Block(kind: "p", text: "במרכז עומדת השמש, וסביבה חגים שמונה כוכבי לכת. ארבעה קרובים וסלעיים, ארבעה רחוקים וענקיים."),
                Block(kind: "cards", rows: [["sun.max.fill", "השמש", "המרכז. הכול סובב סביבה.", "", ""], ["globe", "כוכב לכת", "גוף גדול שמקיף את השמש.", "למשל: מאדים.", ""]], source: "הסבר לדוגמה"),
                Block(kind: "tip", text: "ארבעה קרובים, ארבעה רחוקים."),
            ],
            why: [["למה הכוכבים הקרובים לשמש חמים יותר?", "כי הם מקבלים ממנה יותר אור וחום."], ["למה שנה בצדק ארוכה משנה בארץ?", "כי המסלול שלו סביב השמש ארוך בהרבה."]],
            build: n == 2
                ? Exercise(kind: "fade", title: "משפט נעלם", text: "במרכז עומדת [השמש], וסביבה חגים [שמונה] כוכבי לכת: ארבעה [סלעיים] וארבעה [ענקיים].")
                : Exercise(kind: "pick", title: "של מי המשפט?", options: ["מרקורי", "נוגה", "ארץ", "מאדים"], items: [["הקרוב ביותר לשמש", "מרקורי"], ["החם ביותר", "נוגה"], ["הבית שלנו", "ארץ"], ["הכוכב האדום", "מאדים"]]),
            blank: Blank(ask: "כתוב מהזיכרון כל מה שאתה יודע על מערכת השמש.", points: ["שמש במרכז", "שמונה כוכבי לכת", "ארבעה סלעיים קרובים", "ארבעה ענקים רחוקים"]),
            cases: Exercise(kind: "pick", title: "מקרים", options: ["מרקורי", "נוגה", "ארץ", "מאדים"], items: [["חללית רוצה לנחות על הכוכב החם ביותר. לאן?", "נוגה"], ["איזה כוכב משלים הקפה בזמן הקצר ביותר?", "מרקורי"]]),
            cards: nil, art: ["intake-field", "intake-ops", "intake-bi"][n - 1])
    }
}

/// One opening of a station, and the step to open it on (nil: the station decides).
struct StationVisit: Identifiable {
    var station: Dossier.Station
    var start: Int?
    var id: String { station.id }
}

// MARK: The list of stations

struct StationShelf: View {
    var stations: [Dossier.Station]
    var open: (Dossier.Station) -> Void
    @ObservedObject private var store = DossierStore.shared

    var body: some View {
        let closed = stations.filter { store.stars($0.id) >= 3 }.count
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("\(closed)").font(Gallery.display(52))
                    Text("מתוך \(stations.count) תחנות נסגרו").font(.subheadline).foregroundStyle(Gallery.quiet)
                }
                Text("בכל תחנה חמישה צעדים, שש עד שמונה דקות. כוכב מקבלים על דף ריק מוצלח, כוכב אחד ביום. תחנה נסגרת אחרי שלושה כוכבים בשלושה ימים שונים.")
                    .font(.caption).foregroundStyle(Gallery.quiet)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.raised, in: .rect(cornerRadius: 28))

            ForEach(Array(stations.enumerated()), id: \.element.id) { index, station in
                Button { open(station) } label: { row(station, number: index + 1) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func row(_ station: Dossier.Station, number: Int) -> some View {
        let stars = store.stars(station.id)
        let tint = DossierView.tints[(number - 1) % DossierView.tints.count]
        return HStack(spacing: 14) {
            if let picture = ArtBanner.picture(station.art) {
                Color.clear.frame(width: 84, height: 64)
                    .overlay { Image(uiImage: picture).resizable().scaledToFill() }
                    .clipShape(.rect(cornerRadius: 16))
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: stars >= 3 ? "checkmark" : station.icon)
                            .font(.caption2.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(stars >= 3 ? Gallery.green : tint, in: .circle)
                            .offset(x: 5, y: 5)
                    }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16).fill(stars >= 3 ? Gallery.green : tint)
                    Image(systemName: stars >= 3 ? "checkmark" : station.icon).font(.title3.weight(.bold)).foregroundStyle(.white)
                }
                .frame(width: 52, height: 52)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("\(number). " + station.title.clear).font(Gallery.serif(19)).multilineTextAlignment(.leading)
                Text(status(station, stars: stars).clear).font(.footnote).foregroundStyle(Gallery.quiet).lineLimit(2).multilineTextAlignment(.leading)
                StarRow(count: stars)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
        }
        .padding(12)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }

    private func status(_ station: Dossier.Station, stars: Int) -> String {
        if stars >= 3 { return "נסגרה. אפשר לחזור מתי שרוצים." }
        if store.starredToday(station.id) { return "הכוכב של היום הושג. חזור מחר." }
        if stars > 0 { return "היום: רק דף ריק ומקרים." }
        return station.lead
    }
}

struct StarRow: View {
    var count: Int
    var size: Font = .caption

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: index < count ? "star.fill" : "star")
                    .foregroundStyle(index < count ? Gallery.ochre : Gallery.quiet.opacity(0.5))
            }
        }
        .font(size)
        .accessibilityLabel("\(min(count, 3)) מתוך 3 כוכבים")
    }
}

// MARK: One station, step by step

struct StationRun: View {
    var station: Dossier.Station
    /// The step to open on; nil lets the station decide.
    var start: Int?

    @ObservedObject private var store = DossierStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var began = false
    @State private var earned = false
    @State private var caseScore: (right: Int, total: Int)?
    @State private var verdict = ""

    private static let names = ["סיפור", "למה?", "בנייה", "דף ריק", "מקרים"]

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch step {
                case 0: StoryStep(station: station) { advance() }
                case 1: WhyStep(pairs: station.why) { advance() }
                case 2: build
                case 3: BlankStep(blank: station.blank) { good in
                    earned = good
                    advance()
                }
                case 4: PickStep(exercise: station.cases, record: true) { right, total in
                    caseScore = (right, total)
                    finish()
                }
                default: summary
                }
            }
            .id(step)
            .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear {
            guard !began else { return }
            began = true
            // After the first star only the recall steps are walked again.
            step = start ?? (store.stars(station.id) > 0 ? 3 : 0)
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline) }
                    .buttonStyle(.plain)
                Spacer()
                Text((station.title + (step < 5 ? " · " + Self.names[step] : "")).clear)
                    .font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet)
                Spacer()
                Image(systemName: "xmark").font(.headline).hidden()
            }
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { index in
                    Capsule().fill(index <= step ? Gallery.blue : Gallery.quiet.opacity(0.2)).frame(height: 6)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    @ViewBuilder private var build: some View {
        if station.build.kind == "fade" {
            FadeStep(exercise: station.build) { advance() }
        } else {
            PickStep(exercise: station.build, record: false) { _, _ in advance() }
        }
    }

    private var summary: some View {
        let stars = store.stars(station.id)
        return ScrollView {
            VStack(spacing: 18) {
                StarRow(count: stars, size: .system(size: 44))
                    .padding(.top, 40)
                Text(station.title.clear).font(Gallery.serif(30))
                if let caseScore {
                    Text("מקרים: \(caseScore.right) מתוך \(caseScore.total)").font(.headline)
                }
                Text(verdict.clear).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                Text(stars >= 3 ? "התחנה נסגרה: שלוש שליפות מוצלחות בשלושה ימים." : "התחנה תיסגר אחרי שלושה כוכבים בשלושה ימים שונים.")
                    .font(.subheadline).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                StationSheet(station: station)
                Button { dismiss() } label: {
                    Text("לכל התחנות").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .prominent(Gallery.red)
                .padding(.top, 10)
            }
            .padding(.horizontal, 24)
        }
    }

    private func advance() {
        withAnimation(Gallery.land) { step += 1 }
    }

    private func finish() {
        if earned {
            verdict = store.earn(station) ? "כוכב חדש לתחנה." : "הכוכב של היום כבר הושג. הכוכב הבא מחר."
            Juice.success()
        } else {
            verdict = "הפעם בלי כוכב. חזור לתחנה בעוד כמה שעות ונסה שוב את הדף הריק."
        }
        withAnimation(Gallery.land) { step = 5 }
    }
}

/// The button that moves a step on.
private struct StepButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .prominent(Gallery.red)
    }
}

private struct StepTag: View {
    var text: String

    var body: some View {
        Text(text.clear)
            .font(.caption.weight(.heavy))
            .foregroundStyle(Gallery.blue)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Gallery.blue.opacity(0.12), in: .capsule)
    }
}

// MARK: Step 1, the story

private struct StoryStep: View {
    var station: Dossier.Station
    var done: () -> Void

    @State private var reel = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ArtBanner(name: station.art, height: 190)
                StepTag(text: "סיפור")
                Text(station.title.clear).font(Gallery.serif(32))
                Button { reel = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "play.fill").font(.headline).foregroundStyle(.white)
                            .frame(width: 42, height: 42).background(Gallery.red, in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("הסבר מונפש").font(.headline)
                            Text("התמונה נבנית שורה אחרי שורה, עם הקראה.").font(.caption).foregroundStyle(Gallery.quiet)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(Gallery.raised, in: .rect(cornerRadius: 22))
                }
                .buttonStyle(.plain)
                ForEach(Array(station.story.enumerated()), id: \.offset) { _, block in
                    DossierBlock(block: block)
                }
                StepButton(title: "הבנתי, ממשיכים", action: done).padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .fullScreenCover(isPresented: $reel) { StationReel(station: station) }
        .onAppear {
            // Photograph hook: `-screen dossier -stage 21` opens the film.
            if Stagehand.screen == "dossier", Stagehand.stage == 21 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { reel = true }
            }
        }
    }
}

// MARK: Step 2, why

private struct WhyStep: View {
    var pairs: [[String]]
    var done: () -> Void

    @State private var index = 0
    @State private var written = ""
    @State private var shown = false

    var body: some View {
        let pair = pairs.indices.contains(index) ? pairs[index] : ["", ""]
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StepTag(text: "למה? \(index + 1) מתוך \(pairs.count)")
                Text((pair.first ?? "").clear).font(Gallery.serif(24, black: false)).lineSpacing(3)
                Text("ענה במילים שלך, בכתב או בקול. ההסבר שלך הוא מה שבונה את ההבנה.")
                    .font(.caption).foregroundStyle(Gallery.quiet)
                WritingBox(text: $written, height: 120)
                if shown {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("תשובה לדוגמה").font(.caption.weight(.heavy)).foregroundStyle(Gallery.green)
                        Text((pair.last ?? "").clear).font(.body)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Gallery.green.opacity(0.12), in: .rect(cornerRadius: 20))
                }
                StepButton(title: shown ? (index + 1 < pairs.count ? "לשאלה הבאה" : "ממשיכים") : "הראה תשובה לדוגמה") {
                    if !shown {
                        withAnimation(Gallery.snap) { shown = true }
                    } else if index + 1 < pairs.count {
                        withAnimation(Gallery.snap) {
                            index += 1
                            written = ""
                            shown = false
                        }
                    } else {
                        done()
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear { if pairs.isEmpty { done() } }
    }
}

private struct WritingBox: View {
    @Binding var text: String
    var height: CGFloat

    var body: some View {
        TextEditor(text: $text)
            .font(.body)
            .scrollContentBackground(.hidden)
            .padding(10)
            .frame(minHeight: height)
            .background(Gallery.raised, in: .rect(cornerRadius: 20))
    }
}

// MARK: Steps 3 and 5, pick the right one

private struct PickStep: View {
    var exercise: Dossier.Exercise
    /// True when an answer also counts for the matching card of the reading way.
    var record: Bool
    var done: (Int, Int) -> Void

    @ObservedObject private var store = DossierStore.shared
    @State private var queue: [[String]] = []
    @State private var first = 0
    @State private var index = 0
    @State private var right = 0
    @State private var picked: String?
    @State private var again: Set<String> = []

    private var options: [String] {
        if let options = exercise.options, !options.isEmpty { return options }
        var seen: [String] = []
        for item in exercise.items ?? [] where item.count > 1 && !seen.contains(item[1]) { seen.append(item[1]) }
        return seen
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if queue.indices.contains(index) {
                    let item = queue[index]
                    StepTag(text: exercise.title + " · \(index + 1) מתוך \(queue.count)")
                    Text(item[0].clear).font(Gallery.serif(24, black: false)).lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                        ForEach(Array(options.enumerated()), id: \.element) { place, option in
                            Button { pick(option, for: item) } label: { label(option, place: place, answer: item[1]) }
                                .buttonStyle(.plain)
                        }
                    }
                    if let picked {
                        if picked != item[1] {
                            Text(("התשובה: " + item[1]).clear).font(.headline).foregroundStyle(Gallery.red)
                        }
                        StepButton(title: "הבא") { next() }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .onAppear {
            guard queue.isEmpty else { return }
            queue = (exercise.items ?? []).filter { $0.count > 1 }.shuffled()
            first = queue.count
            if queue.isEmpty { done(0, 0) }
        }
    }

    private func label(_ option: String, place: Int, answer: String) -> some View {
        let tint = options.count <= 6 ? DossierView.tints[place % DossierView.tints.count] : Gallery.blue
        var fill: Color = Gallery.raised
        var ink: Color = Gallery.ink
        if picked != nil, option == answer { fill = Gallery.green; ink = .white }
        if picked == option, option != answer { fill = Gallery.red; ink = .white }
        return Text(option.clear)
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(.horizontal, 10).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(tint.opacity(picked == nil ? 0.7 : 0), lineWidth: 1.5))
    }

    private func pick(_ option: String, for item: [String]) {
        guard picked == nil else { return }
        withAnimation(Gallery.snap) { picked = option }
        let knew = option == item[1]
        let repeatOfMiss = index >= first
        if knew {
            Juice.success()
            if !repeatOfMiss { right += 1 }
        } else {
            Juice.failure()
            // What fell comes back once more at the end of the round.
            if !again.contains(item[0]) {
                again.insert(item[0])
                queue.append(item)
            }
        }
        if record, !repeatOfMiss, item.count > 2 { store.answer(id: item[2], right: knew) }
    }

    private func next() {
        if index + 1 < queue.count {
            withAnimation(Gallery.snap) {
                index += 1
                picked = nil
            }
        } else {
            done(right, first)
        }
    }
}

// MARK: Step 3 for a sentence to quote: the words vanish round by round

private struct FadeStep: View {
    var exercise: Dossier.Exercise
    var done: () -> Void

    private struct Piece {
        var text: String
        var word: Int?
    }

    @State private var round = 0
    @State private var filled = 0
    @State private var bank: [String] = []
    @State private var used: Set<Int> = []
    @State private var slip = false
    @State private var written = ""
    @State private var compared = false

    private var pieces: [Piece] {
        var out: [Piece] = []
        var word = 0
        for (index, part) in (exercise.text ?? "").components(separatedBy: CharacterSet(charactersIn: "[]")).enumerated() {
            if index % 2 == 1 {
                out.append(Piece(text: part, word: word))
                word += 1
            } else if !part.isEmpty {
                out.append(Piece(text: part, word: nil))
            }
        }
        return out
    }

    private var words: [String] { pieces.filter { $0.word != nil }.map(\.text) }
    private var whole: String { pieces.map(\.text).joined() }

    /// In the first round every second word is missing; in the second, all of them.
    private func hidden(_ word: Int) -> Bool { round > 0 || word % 2 == 0 }
    private var needed: [String] { words.enumerated().filter { hidden($0.offset) }.map(\.element) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                StepTag(text: exercise.title + " · סבב \(min(round, 2) + 1) מתוך 3")
                if round < 2 { tapRound } else { freeRound }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear { if bank.isEmpty { deal() } }
    }

    @ViewBuilder private var tapRound: some View {
        Text("הקש על המילים לפי הסדר שבו הן חסרות במשפט.").font(.caption).foregroundStyle(Gallery.quiet)
        Text(sentence).font(.title3).lineSpacing(8)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
        WrapLayout(spacing: 8) {
            ForEach(Array(bank.enumerated()), id: \.offset) { place, word in
                Button { tap(word, at: place) } label: {
                    Text(word.clear).font(.body.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Gallery.blue.opacity(0.12), in: .capsule)
                        .foregroundStyle(Gallery.blue)
                }
                .buttonStyle(.plain)
                .opacity(used.contains(place) ? 0.2 : 1)
                .disabled(used.contains(place))
            }
        }
        if slip {
            Text("לא כאן. נסה מילה אחרת.").font(.subheadline.weight(.bold)).foregroundStyle(Gallery.red)
        }
        if filled == needed.count {
            StepButton(title: "סבב הבא") {
                withAnimation(Gallery.snap) {
                    round += 1
                    deal()
                }
            }
        }
    }

    @ViewBuilder private var freeRound: some View {
        Text("עכשיו בלי שום רמז: כתוב או אמור את המשפט כולו.").font(Gallery.serif(22, black: false))
        WritingBox(text: $written, height: 140)
        if compared {
            VStack(alignment: .leading, spacing: 6) {
                Text("המקור").font(.caption.weight(.heavy)).foregroundStyle(Gallery.green)
                Text(whole.clear).font(.body)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.green.opacity(0.12), in: .rect(cornerRadius: 20))
        }
        StepButton(title: compared ? "ממשיכים" : "השווה למקור") {
            if compared { done() } else { withAnimation(Gallery.snap) { compared = true } }
        }
    }

    private var sentence: AttributedString {
        var line = AttributedString()
        var gap = 0
        for piece in pieces {
            guard let word = piece.word else {
                line.append(AttributedString(piece.text))
                continue
            }
            if hidden(word) {
                var part = AttributedString(gap < filled ? piece.text : "______")
                part.foregroundColor = Gallery.blue
                part.font = Font.title3.weight(.heavy)
                line.append(part)
                gap += 1
            } else {
                var part = AttributedString(piece.text)
                part.font = Font.title3.weight(.bold)
                line.append(part)
            }
        }
        return line
    }

    private func deal() {
        filled = 0
        used = []
        slip = false
        bank = needed.shuffled()
    }

    private func tap(_ word: String, at place: Int) {
        guard filled < needed.count else { return }
        if word == needed[filled] {
            Juice.success()
            withAnimation(Gallery.snap) {
                used.insert(place)
                filled += 1
                slip = false
            }
        } else {
            Juice.failure()
            withAnimation(Gallery.snap) { slip = true }
        }
    }
}

// MARK: Step 4, the blank page

private struct BlankStep: View {
    var blank: Dossier.Blank
    /// Called with true when at least seven points in ten were recalled.
    var done: (Bool) -> Void

    @State private var written = ""
    @State private var checking = false
    @State private var ticked: Set<Int> = []

    private var share: Double { blank.points.isEmpty ? 0 : Double(ticked.count) / Double(blank.points.count) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StepTag(text: checking ? "דף ריק · בדיקה" : "דף ריק")
                if !checking {
                    Text(blank.ask.clear).font(Gallery.serif(24, black: false)).lineSpacing(3)
                    Text("בלי להציץ. המאמץ לשלוף הוא מה שמקבע את הזיכרון.").font(.caption).foregroundStyle(Gallery.quiet)
                    WritingBox(text: $written, height: 220)
                    StepButton(title: "סיימתי, הראה מה היה צריך") {
                        withAnimation(Gallery.land) { checking = true }
                    }
                } else {
                    if !written.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(written).font(.callout)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Gallery.blue.opacity(0.1), in: .rect(cornerRadius: 18))
                    }
                    Text("סמן רק את מה שכתבת או אמרת בעצמך.").font(.subheadline.weight(.bold))
                    VStack(spacing: 0) {
                        ForEach(Array(blank.points.enumerated()), id: \.offset) { index, point in
                            Button {
                                withAnimation(Gallery.snap) {
                                    if ticked.contains(index) { ticked.remove(index) } else { ticked.insert(index) }
                                }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: ticked.contains(index) ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(ticked.contains(index) ? Gallery.green : Gallery.quiet)
                                    Text(point.clear).font(.body).multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 11).padding(.horizontal, 14)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            if index < blank.points.count - 1 { Divider().padding(.horizontal, 14) }
                        }
                    }
                    .background(Gallery.raised, in: .rect(cornerRadius: 22))
                    Text("\(ticked.count) מתוך \(blank.points.count). " + (share >= 0.7 ? "מספיק לכוכב." : "לכוכב צריך לפחות שבע מכל עשר."))
                        .font(.headline)
                        .foregroundStyle(share >= 0.7 ? Gallery.green : Gallery.red)
                    StepButton(title: "ממשיכים למקרים") { done(share >= 0.7) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}
