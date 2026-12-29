import SwiftUI

/// The dossier's own place in the app: its chapters, the smart review, the
/// mock test and the plan for the days before the test.
struct DossierView: View {
    @ObservedObject private var store = DossierStore.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("dossier.extras") private var extras = true
    @State private var quiz: DossierQuiz.Plan?
    @State private var drill: Drill?
    @State private var visit: StationVisit?
    /// 1 is the way of stations, 0 is reading chapters and answering cards.
    @AppStorage("dossier.track") private var track = 1
    /// True for the tour of the paper material, false for the older material.
    @AppStorage("dossier.tour") private var touring = true
    @State private var path: [String] = []
    @State private var staged = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let dossier = store.dossier {
                    home(dossier)
                } else {
                    DossierLock()
                }
            }
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                }
            }
            .navigationDestination(for: String.self) { id in
                if let chapter = store.dossier?.chapters.first(where: { $0.id == id }) {
                    ChapterPage(chapter: chapter, number: (store.dossier?.chapters.firstIndex(where: { $0.id == id }) ?? 0) + 1) {
                        store.finish(chapter.id)
                        quiz = DossierQuiz.Plan(title: chapter.title, cards: chapter.cards.filter { extras || !$0.extra })
                    }
                }
            }
        }
        .tint(Gallery.accent)
        .fullScreenCover(item: $quiz) { DossierQuiz(plan: $0) }
        .fullScreenCover(item: $drill) { DrillView(drill: $0, extras: extras) }
        .fullScreenCover(item: $visit) { StationRun(station: $0.station, start: $0.start) }
        .onAppear(perform: stage)
    }

    /// Photograph hook: `-screen dossier -stage N`.
    private func stage() {
        guard Stagehand.screen == "dossier", !staged, let dossier = store.dossier else { return }
        staged = true
        let cards = dossier.chapters[0].cards
        // The older photographs show the older material.
        touring = Stagehand.stage >= 22
        switch Stagehand.stage {
        case 1: path = [dossier.chapters[0].id]
        case 2: quiz = DossierQuiz.Plan(title: "תרגול", cards: cards)
        case 3: quiz = DossierQuiz.Plan(title: "מבחן דמה", cards: cards, exam: true)
        case 4: quiz = DossierQuiz.Plan(title: "תרגול", cards: cards.filter { $0.order != nil })
        case 5, 6, 7: path = [dossier.chapters[Stagehand.stage - 4].id]
        case 12: path = [dossier.chapters[0].id]
        case 13: quiz = DossierQuiz.Plan(title: "שאלות פתוחות", cards: cards.filter { $0.points != nil })
        case 8: drill = .senior
        case 9: drill = .match
        case 10: drill = .chart
        case 11: drill = .sprint
        case 14: track = 1
        case 15, 16, 17, 18, 19, 20, 21:
            if let station = dossier.stations?[Stagehand.stage == 17 ? 1 : 0] {
                visit = StationVisit(station: station, start: Stagehand.stage == 21 ? 0 : Stagehand.stage - 15)
            }
        default: break
        }
    }

    // MARK: Home

    private func home(_ dossier: Dossier) -> some View {
        let all = store.cards(extras: extras)
        let held = store.heldCount(in: all)
        let tour = touring ? dossier.tour : nil
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let other = dossier.tour {
                    Picker("החומר", selection: $touring) {
                        Text(other.title.clear).tag(true)
                        Text(dossier.title.clear).tag(false)
                    }
                    .pickerStyle(.segmented)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(dossier.subtitle.clear)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Gallery.red)
                    Text((tour?.title ?? dossier.title).clear).font(Gallery.serif(36))
                    Text((tour?.lead ?? dossier.about).clear).font(.subheadline).foregroundStyle(Gallery.quiet)
                }
                .padding(.horizontal, 6)

                if let tour {
                    TourHome(tour: tour)
                } else {

                let stations = dossier.stations ?? []
                if !stations.isEmpty {
                    Picker("דרך הלימוד", selection: $track) {
                        Text("מסלול התחנות").tag(1)
                        Text("קריאה ותרגול").tag(0)
                    }
                    .pickerStyle(.segmented)
                }
                if track == 1, !stations.isEmpty {
                    StationShelf(stations: stations) { visit = StationVisit(station: $0, start: nil) }
                } else {
                    reading(dossier, held: held, total: all.count)
                }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 60)
        }
    }

    /// The first way of learning: chapters to read, cards, drills and the plan.
    private func reading(_ dossier: Dossier, held: Int, total: Int) -> some View {
        Group {
                progress(held: held, total: total)
                actions(dossier)

                Text("לתרגל אחרת").font(Gallery.serif(24)).padding(.horizontal, 6).padding(.top, 6)
                DrillShelf(material: DrillMaterial(dossier, extras: extras)) { drill = $0 }

                Text("הפרקים").font(Gallery.serif(24)).padding(.horizontal, 6).padding(.top, 6)
                ForEach(Array(dossier.chapters.enumerated()), id: \.element.id) { index, chapter in
                    NavigationLink(value: chapter.id) { chapterRow(chapter, number: index + 1) }
                        .buttonStyle(.plain)
                }

                Text("התוכנית עד המבחן").font(Gallery.serif(24)).padding(.horizontal, 6).padding(.top, 6)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(dossier.plan.enumerated()), id: \.offset) { index, step in
                        VStack(alignment: .leading, spacing: 3) {
                            Text((step.first ?? "").clear).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.blue)
                            Text((step.last ?? "").clear).font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        if index < dossier.plan.count - 1 { Divider().padding(.horizontal, 14) }
                    }
                }
                .background(Gallery.raised, in: .rect(cornerRadius: 24))

                Toggle(isOn: $extras) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("לתרגל גם את ההרחבות").font(.subheadline.weight(.bold))
                        Text("שאלות על מה שאינו כתוב בדפים עצמם. הן מסומנות.").font(.caption).foregroundStyle(Gallery.quiet)
                    }
                }
                .tint(Gallery.blue)
                .padding(14)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))
        }
    }

    private func progress(held: Int, total: Int) -> some View {
        let share = total == 0 ? 0 : Double(held) / Double(total)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(held)").font(Gallery.display(52))
                Text("מתוך \(total) שאלות יושבות בזיכרון").font(.subheadline).foregroundStyle(Gallery.quiet)
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.18))
                    Capsule().fill(Gallery.green).frame(width: max(box.size.width * share, share > 0 ? 10 : 0))
                }
            }
            .frame(height: 10)
            Text("שאלה ״יושבת״ אחרי שלוש תשובות נכונות ברצף, במרווחים שהולכים וגדלים.")
                .font(.caption).foregroundStyle(Gallery.quiet)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
    }

    private func actions(_ dossier: Dossier) -> some View {
        let round = store.round(extras: extras)
        let due = store.due(extras: extras).count
        let weak = store.weak(extras: extras)
        return VStack(spacing: 10) {
            Button {
                quiz = DossierQuiz.Plan(title: "חזרה חכמה", cards: round)
            } label: {
                actionLabel(icon: "arrow.triangle.2.circlepath", title: "חזרה חכמה", detail: reviewDetail(round: round.count, due: due))
            }
            .prominent(Gallery.red)
            .disabled(round.isEmpty)

            HStack(spacing: 10) {
                Button {
                    let pool = store.cards(extras: false).shuffled()
                    quiz = DossierQuiz.Plan(title: "מבחן דמה", cards: Array(pool.prefix(25)), exam: true)
                } label: {
                    actionLabel(icon: "checklist", title: "מבחן דמה", detail: "25 שאלות, בלי רמזים")
                }
                .buttonStyle(.glass)

                Button {
                    quiz = DossierQuiz.Plan(title: "מה שנופל לי", cards: Array(weak.prefix(20)))
                } label: {
                    actionLabel(icon: "exclamationmark.triangle", title: "מה שנופל לי", detail: weak.isEmpty ? "אין כרגע" : "\(weak.count) שאלות")
                }
                .buttonStyle(.glass)
                .disabled(weak.isEmpty)
            }

            let open = store.cards(extras: extras).filter { $0.points != nil }
            if !open.isEmpty {
                Button {
                    quiz = DossierQuiz.Plan(title: "שאלות פתוחות", cards: Array(open.shuffled().prefix(6)))
                } label: {
                    actionLabel(icon: "square.and.pencil", title: "שאלות פתוחות", detail: "\(open.count) שאלות לענות עליהן במילים שלך, עם בדיקה עצמית")
                }
                .buttonStyle(.glass)
            }
        }
    }

    private func reviewDetail(round: Int, due: Int) -> String {
        if round > 0 { return due > 0 ? "\(due) מחכות לחזרה עכשיו" : "\(round) שאלות חדשות" }
        if let next = store.nextDue(extras: extras) {
            let minutes = max(Int(next.timeIntervalSinceNow / 60), 1)
            return minutes < 60 ? "הכול מחוזק. הבאה בעוד \(minutes) דק׳" : "הכול מחוזק. הבאה בעוד כ־\(minutes / 60) שע׳"
        }
        return "אין שאלות"
    }

    private func actionLabel(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.title3.weight(.bold))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline)
                Text(detail).font(.caption).opacity(0.85)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chapterRow(_ chapter: Dossier.Chapter, number: Int) -> some View {
        let cards = chapter.cards.filter { extras || !$0.extra }
        let held = store.heldCount(in: cards)
        let met = cards.filter { store.mark($0.id).seen > 0 }.count
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Self.tints[(number - 1) % Self.tints.count])
                Image(systemName: chapter.icon).font(.title3.weight(.bold)).foregroundStyle(.white)
            }
            .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(number). " + chapter.title.clear).font(Gallery.serif(19)).multilineTextAlignment(.leading)
                Text(chapter.lead.clear).font(.footnote).foregroundStyle(Gallery.quiet).lineLimit(2).multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    if chapter.bonus == true {
                        Label("העשרה", systemImage: "sparkles").foregroundStyle(Gallery.blue)
                    }
                    if store.read.contains(chapter.id) {
                        Label("נקרא", systemImage: "checkmark.circle.fill").foregroundStyle(Gallery.green)
                    }
                    Text(met == 0 ? "\(cards.count) שאלות" : "\(held) מתוך \(cards.count) בזיכרון")
                        .foregroundStyle(held == cards.count && !cards.isEmpty ? Gallery.green : Gallery.quiet)
                }
                .font(.caption.weight(.bold))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
        }
        .padding(12)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }

    static let tints: [Color] = [Gallery.red, Gallery.blue, Gallery.green, Color(hex: 0xC98A12), Color(hex: 0x7A4BC2)]
}

/// The door: the material is sealed until the code is typed once.
struct DossierLock: View {
    @ObservedObject private var store = DossierStore.shared
    @State private var code = ""
    @State private var wrong = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Image(systemName: "lock.fill").font(.system(size: 44, weight: .bold)).foregroundStyle(Gallery.red)
            Text("חומר נעול").font(Gallery.serif(34))
            Text("החומר שמור באפליקציה מוצפן. הדבק כאן את הקוד שקיבלת, פעם אחת, והוא ייפתח ויישאר פתוח במכשיר הזה.")
                .font(.subheadline).foregroundStyle(Gallery.quiet)
            TextField("הקוד", text: $code)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.title3.monospaced())
                .multilineTextAlignment(.center)
                .environment(\.layoutDirection, .leftToRight)
                .padding(14)
                .background(Gallery.raised, in: .rect(cornerRadius: 18))
            if wrong {
                Text("הקוד לא פותח את החומר. בדוק שהועתק במלואו.").font(.footnote.weight(.bold)).foregroundStyle(Gallery.red)
            }
            Button {
                wrong = !store.unlock(code)
                if wrong { Juice.failure() } else { Juice.success() }
            } label: {
                Text("לפתוח").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.red)
            .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
            Spacer()
            Spacer()
        }
        .padding(24)
    }
}

/// One chapter as a page to read: short paragraphs, tables, trees, the
/// memory aids, and the expansions set apart with their source.
struct ChapterPage: View {
    var chapter: Dossier.Chapter
    var number: Int
    var practise: () -> Void
    @StateObject private var reader = ChapterReader()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("פרק \(number)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text(chapter.title.clear).font(Gallery.serif(34))
                Text(chapter.lead.clear).font(.title3).foregroundStyle(Gallery.quiet)
                ForEach(Array(chapter.blocks.enumerated()), id: \.offset) { _, block in
                    DossierBlock(block: block)
                }
                Button(action: practise) {
                    Label("לתרגל את הפרק · \(chapter.cards.count) שאלות", systemImage: "bolt.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.red)
                .padding(.top, 10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 60)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if ChapterReader.available {
                ToolbarItem(placement: .primaryAction) {
                    Button { reader.toggle(chapter) } label: {
                        Label(reader.speaking ? "לעצור" : "להאזין", systemImage: reader.speaking ? "stop.fill" : "headphones")
                    }
                }
            }
        }
        .onDisappear { reader.stop() }
    }
}

struct DossierBlock: View {
    var block: Dossier.Block

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title = block.title, !LivePiece.kinds.contains(block.kind) {
                Text(title.clear).font(.subheadline.weight(.heavy)).padding(.top, 4)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var text: String { (block.text ?? "").clear }

    @ViewBuilder private var content: some View {
        switch block.kind {
        case "h":
            if let icon = block.by {
                SectionPlate(icon: icon, text: text)
            } else {
                Text(text).font(Gallery.serif(22, black: false)).padding(.top, 12)
            }
        case _ where LivePiece.kinds.contains(block.kind):
            LivePiece(block: block)
        case "list":
            list
        case "pairs":
            pairs
        case "tree":
            if (block.nodes ?? []).contains(where: { $0.level == 0 }) {
                OrgChart(nodes: block.nodes ?? [])
            } else {
                tree
            }
        case "ranks":
            RankLadder(rows: block.rows ?? [])
        case "strip":
            StripMap(rows: block.rows ?? [])
        case "steps":
            RisingSteps(rows: block.rows ?? [])
        case "map":
            PlacesMap(rows: block.rows ?? [])
        case "quote":
            quote
        case "tip":
            boxed(label: "כדי לזכור", icon: "lightbulb.fill", tint: Color(hex: 0xC98A12), fill: Gallery.ochre.opacity(0.22))
        case "note":
            Text(text).font(.footnote).foregroundStyle(Gallery.quiet)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Gallery.quiet.opacity(0.5), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])) }
        case "extra":
            ExtraCard(block: block)
        case "plain":
            PlainCard(block: block)
        case "fact":
            FactCard(block: block)
        case "cards":
            PlainTiles(block: block)
        case "chain":
            RoleChain(block: block)
        case "think":
            ThinkCard(block: block)
        case "side":
            SideCard(block: block)
        case "origin":
            OriginCard(block: block)
        default:
            Text(text).font(.body).lineSpacing(5)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array((block.items ?? []).enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(Gallery.red).frame(width: 6, height: 6).offset(y: -3)
                    Text(item.clear).font(.body)
                }
            }
        }
    }

    private var pairs: some View {
        let rows = block.rows ?? []
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                VStack(alignment: .leading, spacing: 3) {
                    Text((row.first ?? "").clear).font(.subheadline.weight(.heavy))
                    Text((row.last ?? "").clear).font(.subheadline).lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14).padding(.vertical, 11)
                if index < rows.count - 1 { Divider().padding(.horizontal, 14) }
            }
        }
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private var tree: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array((block.nodes ?? []).enumerated()), id: \.offset) { _, node in
                if node.level == 0 {
                    Text(node.text.clear).font(.subheadline.weight(.heavy))
                        .foregroundStyle(Gallery.onInk)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Gallery.ink, in: .rect(cornerRadius: 12))
                } else {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill([Gallery.blue, Gallery.ochre, Gallery.green][min(node.level - 1, 2)])
                            .frame(width: 4)
                        Text(node.text.clear).font(node.level == 1 ? Font.subheadline.weight(.bold) : Font.subheadline)
                    }
                    .padding(.leading, CGFloat(node.level) * 16 - 6)
                    .padding(.vertical, 2)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private var quote: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(Gallery.red).frame(width: 5)
            VStack(alignment: .leading, spacing: 8) {
                Text("״" + text + "״").font(.body.weight(.semibold)).lineSpacing(5)
                if let by = block.by {
                    Text(by.clear).font(.footnote.weight(.bold)).foregroundStyle(Gallery.quiet)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 6)
    }

    private func boxed(label: String, icon: String, tint: Color, fill: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(label, systemImage: icon).font(.caption.weight(.heavy)).foregroundStyle(tint)
            Text(text).font(.subheadline).lineSpacing(4)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(fill, in: .rect(cornerRadius: 20))
    }
}

/// The dossier's door on the home screen.
struct DossierCard: View {
    @ObservedObject private var store = DossierStore.shared

    var body: some View {
        let due = store.due(extras: true).count
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(Gallery.ink)
                Image(systemName: store.dossier == nil ? "lock.fill" : "bolt.fill")
                    .font(.title2.weight(.bold)).foregroundStyle(Gallery.ochre)
            }
            .frame(width: 58, height: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text("חומר למבחן").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text((store.dossier?.title ?? "תיק נעול").clear).font(Gallery.serif(22))
                Text(store.dossier == nil ? "פותחים פעם אחת עם קוד" : (due > 0 ? "\(due) שאלות מחכות לחזרה" : "קריאה, תרגול ומבחן דמה"))
                    .font(.footnote.weight(.semibold)).foregroundStyle(Gallery.quiet)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
        }
        .padding(14)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Gallery.red.opacity(0.55), lineWidth: 1.5) }
    }
}
