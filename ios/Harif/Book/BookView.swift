import SwiftUI

/// The home of the book: the map itself, and one next step under the thumb.
struct BookView: View {
    var close: () -> Void

    @ObservedObject private var progress = BookProgress.shared
    @ObservedObject private var shelf = BookShelf.shared
    @ObservedObject private var desk = BookDesk.shared
    @State private var idea: Int?
    @State private var showing: Showing?

    enum Showing: Identifiable {
        case opening, chapter(Book.Chapter), sheet(Book.Chapter), round([BookDrill], daily: Bool), room, walk, blank(exam: Bool), cafe, contents, read(Book.Chapter)
        var id: String {
            switch self {
            case .opening: "opening"
            case .chapter(let chapter): "chapter\(chapter.number)"
            case .sheet(let chapter): "sheet\(chapter.number)"
            case .round(let items, _): "round" + (items.first?.id ?? "")
            case .room: "room"
            case .walk: "walk"
            case .blank(let exam): "blank\(exam)"
            case .cafe: "cafe"
            case .contents: "contents"
            case .read(let chapter): "read\(chapter.number)"
            }
        }
    }

    private var book: Book { .shared }
    private var due: [Int] { progress.due() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("החוט").font(Gallery.display(60))
                    Text("לחשוב מהר, לחשוב לאט · דניאל כהנמן").font(.subheadline.weight(.semibold)).foregroundStyle(Loom.quiet)
                }
                .padding(.horizontal, 22).padding(.top, 58)
                chips
                LoomMap(tied: Set(progress.knots.keys), slack: Set(due), next: progress.opened ? progress.next?.number : nil, idea: idea) { number in
                    guard let chapter = book.chapter(number) else { return }
                    Juice.tap()
                    showing = progress.tied(number) ? .sheet(chapter) : .chapter(chapter)
                }
                .padding(.top, 6)
                footer.padding(.horizontal, 16)
            }
            .padding(.bottom, 190)
        }
        .background(Loom.night)
        .foregroundStyle(Loom.cream)
        .overlay(alignment: .bottom) { nextStep }
        .overlay(alignment: .topLeading) {
            Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 30, height: 30) }
                .buttonStyle(.glass).accessibilityLabel("סגירה")
                .padding(.horizontal, 16).padding(.top, 6)
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $showing) { item in
            Group {
                switch item {
                case .opening: Opening { showing = nil }
                case .chapter(let chapter):
                    ChapterPlayer(chapter: chapter) { showing = nil }
                        .tracked("book", "\(chapter.number)") { progress.tied(chapter.number) }
                case .sheet(let chapter):
                    ChapterSheet(chapter: chapter, read: { showing = .read(chapter) }, again: { showing = .chapter(chapter) }) { showing = nil }
                case .round(let items, let daily): DailyRound(items: items, daily: daily) { showing = nil }.tracked("book", daily ? "round" : "training") { true }
                case .walk: WalkPlay { showing = nil }
                case .room: TrainingRoom(start: { items in showing = .round(items, daily: false) }) { showing = nil }
                case .blank(let exam): BlankMap(numbers: exam ? Book.trunk : Array(progress.knots.keys).sorted(), exam: exam) { showing = nil }.tracked("book", "map") { true }
                case .cafe: Cafe { showing = nil }
                case .contents: BookContents { showing = nil }
                case .read(let chapter): Reading(number: chapter.number) { showing = nil }.tracked("book", "read\(chapter.number)") { desk.finished(chapter.number) }
                }
            }
            .preferredColorScheme(.dark)
        }
        .onAppear(perform: stage)
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("חמישה רעיונות שחוזרים לאורך הספר. הקש כדי לראות איפה.").font(.footnote).foregroundStyle(Loom.quiet).padding(.horizontal, 22)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(book.ideas.indices, id: \.self) { index in
                        let on = idea == index
                        Button {
                            Juice.tap()
                            withAnimation(Gallery.land) { idea = on ? nil : index }
                        } label: {
                            Text(book.ideas[index]).font(.subheadline.weight(.bold))
                                .foregroundStyle(on ? Loom.night : Loom.ideas[index])
                                .padding(.horizontal, 14).padding(.vertical, 11)
                                .background(on ? Loom.ideas[index] : Loom.table, in: .capsule)
                        }
                        .buttonStyle(Press())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    /// The one thing to do now. The next chapter is always open: what comes
    /// back waits beside it, and never stands in the way.
    private var step: (small: String, big: String, button: String, go: Showing)? {
        if !progress.opened { return ("לפני הכול", "סרט קצר, והודעה אחת שלא נענתה", "להתחיל · 4 דק׳", .opening) }
        if !shelf.stands { return ("הספר עצמו", "לטעון פעם אחת את הטקסט המלא של כהנמן", "לטעון את הספר", .contents) }
        // In the order of the book: a chapter counts once it was read and tied.
        if let next = book.chapters.first(where: { !progress.tied($0.number) || !desk.finished($0.number) }) {
            let middle = desk.begun(next.number) && !desk.finished(next.number)
            let small = middle ? "פרק \(next.number) · באמצע הקריאה" : "פרק \(next.number)"
            if progress.tied(next.number) { return (small, next.ask, middle ? "להמשיך לקרוא" : "לקרוא את הפרק המלא", .read(next)) }
            return (small, next.ask, middle ? "להמשיך לקרוא" : "חוויה, סרט, ואז הפרק המלא", .chapter(next))
        }
        if let date = progress.examDate, progress.examScore == nil, date <= .now {
            return ("עברו שבועיים", "כמה מהגזע נשאר לך?", "למבחן המפה", .blank(exam: true))
        }
        return nil
    }

    /// Four things from different chapters, once a day.
    private var second: (text: String, go: Showing)? {
        guard progress.opened else { return nil }
        if !desk.roundDone {
            let items = DailyMix.today()
            if !items.isEmpty { return ("הסיבוב של היום · כ־\(items.count * 2) דק׳", .round(items, daily: true)) }
        }
        return due.isEmpty ? nil : ("לשחזר את המפה מהראש", .blank(exam: false))
    }

    @ViewBuilder
    private var nextStep: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let step {
                Text(step.small).font(.caption.weight(.heavy)).foregroundStyle(Loom.gold)
                Text(step.big).font(Gallery.serif(21)).fixedSize(horizontal: false, vertical: true)
                Button { Juice.tap(); showing = step.go } label: {
                    Text(step.button).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.red, text: .white)
                if let second {
                    Button { Juice.tap(); showing = second.go } label: {
                        Label(second.text, systemImage: "arrow.triangle.2.circlepath").font(.headline).foregroundStyle(Loom.mint).frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(Loom.mint.opacity(0.13), in: .capsule)
                    }
                    .buttonStyle(Press())
                }
            } else {
                Text("הכול קשור").font(Gallery.serif(21))
                Text(waiting).font(.subheadline).foregroundStyle(Loom.quiet)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Loom.table.opacity(0.97), in: .rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Loom.cream.opacity(0.12)) }
        .padding(.horizontal, 12).padding(.bottom, 8)
        .background(alignment: .bottom) {
            LinearGradient(colors: [.clear, Loom.night], startPoint: .top, endPoint: .bottom).frame(height: 220).allowsHitTesting(false).ignoresSafeArea()
        }
    }

    private var waiting: String {
        if let date = progress.examDate, progress.examScore == nil {
            return "מבחן המפה נפתח ב־\(date.formatted(.dateTime.day().month(.wide))). עד אז יחזרו אליך מצבים קצרים."
        }
        if let score = progress.examScore { return "במבחן המפה שחזרת \(score) מתוך 9 פרקים עם ההוכחה שלהם." }
        return "מצבים קצרים יחזרו אליך בדיוק לפני שזה נשכח."
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if progress.opened { row("play.rectangle.fill", "הסרט הראשון", "על מה כל זה, בחצי דקה", Loom.coral) { showing = .opening } }
            row("books.vertical.fill", "הספר", shelf.stands ? "הטקסט המלא, מהמבוא ועד המסקנות" : "לטעון את הטקסט המלא", Loom.mint) { showing = .contents }
            row("dumbbell.fill", "חדר האימונים", "לזהות, להוכיח ולהתווכח, בלי הספר ביד", Loom.sky) { showing = .room }
            if desk.finished(3) || progress.tied(3) {
                row("figure.walk", "ללכת ולחשב", "ההדגמה של כהנמן, עם הרגליים שלך", Loom.coral) { showing = .walk }
            }
            if progress.trunkDone {
                row("cup.and.saucer.fill", "קפה רימון", "שלושה אנשים שלא מסכימים איתך", Loom.gold) { showing = .cafe }
            }
            if progress.knots.count >= 2 {
                row("circle.dotted", "מפה ריקה", "לשחזר מהראש את כל מה שקשרת", Loom.sky) { showing = .blank(exam: false) }
            }
            Text("הנקודות הקטנות הן פרקים שעוד לא נבנו. הסיווג לחמישה רעיונות וחלק מהמעברים בין הפרקים הם שלנו, לא של כהנמן.")
                .font(.footnote).foregroundStyle(Loom.quiet).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
        }
    }

    private func row(_ symbol: String, _ title: String, _ detail: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.title2).foregroundStyle(color).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.footnote).foregroundStyle(Loom.quiet)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.backward").foregroundStyle(Loom.quiet)
            }
            .padding(16).background(Loom.table, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(Press())
    }

    /// Photograph hook: 1 the opening, 7 its film, 2 a round of situations, 3 the café,
    /// 4 a chapter's sheet, 5 the blank map, 6 a lit idea; from 10 up a
    /// chapter and its part, as chapter times ten plus part (7 for its film).
    private func stage() {
        guard Stagehand.screen == "book", showing == nil else { return }
        switch Stagehand.stage {
        case 1, 7: showing = .opening
        case 2: showing = .round([.situation(4)], daily: true)
        case 3: showing = .cafe
        case 4: showing = book.chapter(4).map { .sheet($0) }
        case 5: showing = .blank(exam: false)
        case 6: idea = 1
        case 8: showing = .contents
        case 9: showing = .round([.master("1.0")], daily: true)
        case 201: showing = .round([.scene("s01")], daily: false)
        case 202: showing = .round([.bench("b01")], daily: false)
        case 203: showing = .round([.table("t01")], daily: false)
        case 204: showing = .room
        case 205: showing = .walk
        case 10...: showing = book.chapter(Stagehand.stage / 10).map { .chapter($0) }
        default: break
        }
    }
}

/// The full chapter for someone who already tied it, with the way in to the
/// file when the book is not on the phone yet.
private struct Reading: View {
    var number: Int
    var close: () -> Void
    @ObservedObject private var shelf = BookShelf.shared

    var body: some View {
        if shelf.has(number) { BookReader(number: number, close: close, finish: close) } else {
            ScrollView { BookGate(skip: close) }.background(Loom.night.ignoresSafeArea())
        }
    }
}

/// First the film that says what this is, and then the message from Omer.
private struct Opening: View {
    var close: () -> Void
    @State private var seen = Stagehand.screen == "book" && Stagehand.stage == 1

    var body: some View {
        if !seen, let film = Film.of(0) {
            LoomFilm(number: 0, title: "החוט", film: film, button: "להתחיל", close: close) { withAnimation(Gallery.land) { seen = true } }
        } else {
            MessageOpening(close: close)
        }
    }
}

/// The way in from the other screens: the knot itself, and what waits.
struct BookBanner: View {
    @ObservedObject private var progress = BookProgress.shared

    var body: some View {
        let due = progress.due().count
        ZStack(alignment: .bottomLeading) {
            Loom.night
            if let picture = ArtBanner.picture(Film.face(progress.opened ? progress.next?.number ?? 0 : 0)) {
                Color.clear.overlay { Image(uiImage: picture).resizable().scaledToFill() }.clipped()
                LinearGradient(colors: [Loom.night.opacity(0.1), Loom.night.opacity(0.92)], startPoint: .top, endPoint: .bottom)
            } else { BannerYarn() }
            VStack(alignment: .leading, spacing: 4) {
                Text("לחשוב מהר, לחשוב לאט").font(.caption.weight(.heavy)).foregroundStyle(Loom.gold)
                Text(due > 0 ? (due == 1 ? "קשר אחד התרופף" : "\(due) קשרים התרופפו") : (progress.opened ? progress.next?.ask ?? "הגזע קשור" : "החוט שמחבר את הכול"))
                    .font(Gallery.serif(24)).lineLimit(2)
                Text("\(progress.knots.count) מתוך \(Book.shared.chapters.count) פרקים קשורים").font(.subheadline).foregroundStyle(Loom.quiet)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Loom.cream)
            .padding(18)
        }
        .frame(height: 170).frame(maxWidth: .infinity)
        .clipShape(.rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}

private struct BannerYarn: View {
    var body: some View {
        Canvas { context, size in
            for (index, color) in [Loom.gold, Loom.coral, Loom.mint].enumerated() {
                let start = CGFloat(index) * 26 + 14
                let line = LoomMap.curve([CGPoint(x: -20, y: start), CGPoint(x: size.width * 0.18, y: start + CGFloat(index % 2 == 0 ? 22 : -8)),
                                          CGPoint(x: size.width * 0.36, y: 52), CGPoint(x: size.width * 0.6, y: 30 + CGFloat(index) * 16), CGPoint(x: size.width + 20, y: CGFloat(index) * 40 + 4)], steps: 20)
                for fibre in 0..<3 {
                    var path = Path()
                    for (step, point) in line.enumerated() {
                        let shifted = CGPoint(x: point.x, y: point.y + CGFloat(sin(Double(step) * 0.6 + Double(fibre) * 2.09) * 2.6))
                        if step == 0 { path.move(to: shifted) } else { path.addLine(to: shifted) }
                    }
                    context.stroke(path, with: .color(color.opacity(0.95 - Double(fibre) * 0.25)), lineWidth: 2.4)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
