import SwiftUI

/// The page he reads from: warm paper by day, a night table by night.
struct Paper {
    var dark: Bool
    var ground: Color { dark ? Loom.night : Color(hex: 0xF7F0E3) }
    var ink: Color { dark ? Loom.cream : Color(hex: 0x231F1A) }
    var quiet: Color { dark ? Loom.quiet : Color(hex: 0x6E655A) }
    var card: Color { dark ? Loom.table : .white }
    var gold: Color { dark ? Loom.gold : Color(hex: 0x8A5B00) }
    var mint: Color { dark ? Loom.mint : Color(hex: 0x19705A) }
    var coral: Color { dark ? Loom.coral : Color(hex: 0xB23A1E) }
    var sky: Color { dark ? Loom.sky : Color(hex: 0x2A5DB0) }
    var lilac: Color { dark ? Loom.lilac : Color(hex: 0x7440B0) }

    func role(_ role: Guide.Role) -> (name: String, symbol: String, color: Color) {
        switch role {
        case .claim: ("הטענה", "flag.fill", gold)
        case .proof: ("ראיה", "checkmark.seal.fill", mint)
        case .example: ("דוגמה", "eye.fill", sky)
        case .term: ("מושג", "character.book.closed.fill", lilac)
        case .limit: ("סייג", "exclamationmark.triangle.fill", coral)
        case .turn: ("תפנית", "arrow.triangle.turn.up.right.diamond.fill", coral)
        case .step: ("צעד בטיעון", "arrow.down.circle.fill", gold)
        case .aside: ("הערת אגב", "text.bubble.fill", quiet)
        }
    }

    func deep(_ kind: Guide.Deep.Kind) -> (name: String, symbol: String, color: Color) {
        switch kind {
        case .study: ("המחקר מבפנים", "flask.fill", mint)
        case .term: ("המושג לעומק", "character.book.closed.fill", lilac)
        case .person: ("האיש מאחורי הרעיון", "person.fill", sky)
        case .link: ("החוט לפרקים אחרים", "link", gold)
        case .doubt: ("ומה אם הוא טועה?", "questionmark.diamond.fill", coral)
        case .life: ("בחיים עצמם", "figure.walk", sky)
        }
    }
}

/// A chapter of the book, read whole. The text is Kahneman's; what is in
/// colour is the teacher. Every part ends with something to explain.
struct BookReader: View {
    var number: Int
    var close: () -> Void
    var finish: () -> Void

    @ObservedObject private var desk = BookDesk.shared
    @AppStorage("book.dark") private var dark = false
    @AppStorage("book.margin.open") private var margin = false
    @AppStorage("book.size") private var size = 19.0
    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var voice = ReelVoice()
    @State private var speaking: String?
    @State private var asking = false
    @State private var at: String?
    @State private var page: Int
    @State private var rebuilt = BookDesk.answered

    private let text: BookText.Chapter?
    private let guide: Guide?
    private let live: Exhibit.Page
    /// He comes back after a day, and first has to find the thread again.
    @State private var lost: Bool
    @State private var recalled = false
    @State private var all = BookDesk.answered
    @Namespace private var trail

    init(number: Int, close: @escaping () -> Void, finish: @escaping () -> Void) {
        self.number = number
        self.close = close
        self.finish = finish
        let guide = Guide.of(number)
        var text = BookShelf.shared.chapter(number)
        for word in guide?.fix ?? [] where word.count == 3 {
            guard let place = text?.body.firstIndex(where: { $0.id == word[0] }), let old = text?.body[place].t else { continue }
            text?.body[place].t = old.replacingOccurrences(of: word[1], with: word[2])
        }
        self.text = text
        self.guide = guide
        live = Exhibit.of(number)
        let staged = Stagehand.screen == "book"
        let page = staged ? UserDefaults.standard.integer(forKey: "page") : BookDesk.shared.state.page[number] ?? 0
        _page = State(initialValue: page)
        let inside = (1...max(guide?.parts.count ?? 1, 1)).contains(page) && guide != nil
        _lost = State(initialValue: inside && (staged ? UserDefaults.standard.bool(forKey: "lost") : BookDesk.shared.away(number)))
    }

    private var paper: Paper { Paper(dark: dark) }
    private var parts: [Guide.Part] { guide?.parts ?? [] }
    /// The opening, the parts, the chapter in one view, and its questions.
    private var pages: Int { guide == nil ? 1 : parts.count + 3 }

    var body: some View {
        VStack(spacing: 0) {
            bar
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if lost, let guide, let part = parts[safe: page - 1] { welcome(guide, part) } else if let guide {
                        switch page {
                        case 0: opening(guide)
                        case 1...parts.count: section(guide, parts[page - 1])
                        case parts.count + 1: gather(guide)
                        default: questions(guide)
                        }
                    } else { plain }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 40)
            }
            .id(lost ? -1 : page)
            .scrollPosition(id: $at, anchor: .top)
            .scrollDismissesKeyboard(.interactively)
        }
        .foregroundStyle(paper.ink)
        .background(paper.ground.ignoresSafeArea())
        .environment(\.colorScheme, dark ? .dark : .light)
        .tint(paper.gold)
        .statusBarHidden(!dark)
        .onAppear(perform: settle)
        .onChange(of: at) { if let at, at.hasPrefix("\(number).") { desk.rest(number, at: at) } }
        .onDisappear { hush(); desk.visit(number) }
        .confirmationDialog("מצב שקט פעיל", isPresented: $asking, titleVisibility: .visible) {
            Button("להשמיע בכל זאת") { voice.overQuiet = true; read(from: at) }
            Button("לא עכשיו", role: .cancel) {}
        }
    }

    /// Back to the paragraph he left, once the page exists.
    private func settle() {
        let spot = Stagehand.screen == "book" ? UserDefaults.standard.string(forKey: "spot") : desk.state.spot[number]
        guard let spot, !lost else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            at = spot
        }
    }

    private func go(_ next: Int) {
        hush()
        Juice.tap()
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        at = nil
        lost = false
        desk.turn(number, to: next)
        withAnimation(still ? nil : Gallery.land) { page = next }
    }

    // MARK: The bar

    private var bar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button { hush(); close() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                    .buttonStyle(.glass).accessibilityLabel("סגירה, המקום נשמר")
                Spacer(minLength: 4)
                Text(text?.title ?? "").font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if guide == nil || (1...max(parts.count, 1)).contains(page) {
                    Button { speaking == nil ? speak() : hush() } label: {
                        Image(systemName: speaking == nil ? "speaker.wave.2.fill" : "pause.fill").frame(width: 26, height: 26)
                    }
                    .buttonStyle(.glass).accessibilityLabel(speaking == nil ? "להקריא מכאן" : "לעצור את ההקראה")
                }
                Menu {
                    Toggle("לפתוח את כל הערות המורה", systemImage: "text.alignright", isOn: $margin)
                    Toggle("דף כהה", systemImage: "moon.fill", isOn: $dark)
                    Section("גודל האותיות") {
                        Button("גדול יותר", systemImage: "textformat.size.larger") { size = min(size + 2, 27) }
                        Button("קטן יותר", systemImage: "textformat.size.smaller") { size = max(size - 2, 15) }
                    }
                    if guide != nil {
                        Section("לעבור אל") {
                            ForEach(0..<pages, id: \.self) { index in Button(name(of: index)) { go(index) } }
                        }
                    }
                } label: { Image(systemName: "textformat.size").frame(width: 26, height: 26) }
                    .buttonStyle(.glass).accessibilityLabel("תצוגה ומעבר בין חלקים")
            }
            if pages > 1 {
                HStack(spacing: 4) {
                    ForEach(0..<pages, id: \.self) { index in
                        Capsule().fill(index < page ? paper.mint : (index == page ? paper.gold : paper.quiet.opacity(0.25))).frame(height: 5)
                    }
                }
                .accessibilityElement().accessibilityLabel("דף \(page + 1) מתוך \(pages)")
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }

    private func name(of index: Int) -> String {
        switch index {
        case 0: "פתיחה"
        case 1...max(parts.count, 1): "\(index). \(parts[index - 1].title)"
        case parts.count + 1: "הפרק במבט אחד"
        default: "שאלות עומק"
        }
    }

    // MARK: The opening

    @ViewBuilder
    private func opening(_ guide: Guide) -> some View {
        ArtBanner(name: Film.face(number), height: 210, corner: 26).padding(.bottom, 22)
        Text("פרק \(number)").font(.subheadline.weight(.heavy)).foregroundStyle(paper.gold)
        Text(guide.open.q).font(Gallery.serif(31)).lineSpacing(3).padding(.top, 4).padding(.bottom, 18)
            .fixedSize(horizontal: false, vertical: true)
        ForEach(guide.open.text, id: \.self) { teacher($0).padding(.bottom, 16) }
        VStack(alignment: .leading, spacing: 8) {
            Label("להחזיק בראש בזמן הקריאה", systemImage: "hand.point.up.left.fill").font(.subheadline.weight(.heavy)).foregroundStyle(paper.gold)
            Text(guide.open.carry).font(.title3.weight(.semibold)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(paper.card, in: .rect(cornerRadius: 24))
        VStack(alignment: .leading, spacing: 0) {
            Text("הדרך").font(Gallery.serif(22)).padding(.bottom, 8)
            ForEach(parts.indices, id: \.self) { index in
                Button { go(index + 1) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text("\(index + 1)").font(Gallery.serif(19)).foregroundStyle(paper.gold).frame(width: 24, alignment: .leading)
                        Text(parts[index].title).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        let time = minutes(parts[index])
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("\(time.read) דק׳ קריאה")
                            Text("\(time.all) עם הכול")
                        }
                        .font(.footnote).foregroundStyle(paper.quiet)
                    }
                    .padding(.vertical, 12).contentShape(.rect)
                }
                .buttonStyle(Press())
                if index < parts.count - 1 { Divider() }
            }
        }
        .padding(.top, 28).padding(.bottom, 24)
        forward("להתחיל לקרוא")
    }

    /// The book alone, and the book with everything that stands beside it.
    private func minutes(_ part: Guide.Part) -> (read: Int, all: Int) {
        let blocks = self.blocks(part), ids = Set(blocks.map(\.id))
        var book = 0, notes = 0
        for block in blocks where block.k != .img {
            book += block.t.split(separator: " ").count
            notes += guide?.margin[block.id]?.t.split(separator: " ").count ?? 0
        }
        let things = Double(live.live.filter { ids.contains($0.at) }.count) + 0.5 * Double(guide?.stops.filter { ids.contains($0.at) }.count ?? 0)
        let read = max(1, Int((Double(book) / 170).rounded()))
        return (read, read + Int((Double(notes) / 170 + things + 1.5 * Double(part.ask.count)).rounded()))
    }

    // MARK: Coming back

    /// Where he stopped, what was said so far, and one question before he goes on.
    @ViewBuilder
    private func welcome(_ guide: Guide, _ part: Guide.Part) -> some View {
        ArtBanner(name: Film.face(number), height: 190, corner: 26).padding(.bottom, 22)
        Text("כאן עצרת").font(.subheadline.weight(.heavy)).foregroundStyle(paper.gold)
        Text("חלק \(page): \(part.title)").font(Gallery.serif(30)).lineSpacing(3).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
        Text("השאלה של הפרק").font(.headline).padding(.top, 24)
        teacher(guide.open.q).padding(.top, 4)
        if page > 1 {
            Text("הדרך שכבר עברת").font(.headline).padding(.top, 24).padding(.bottom, 8)
            ForEach(0..<(page - 1), id: \.self) { index in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Image(systemName: "checkmark").font(.caption.weight(.black)).foregroundStyle(paper.ground).frame(width: 26, height: 26).background(paper.mint, in: .circle)
                        Yarn().stroke(paper.mint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round)).frame(width: 12).frame(maxHeight: .infinity)
                    }
                    Text(parts[index].title).font(.body.weight(.semibold)).padding(.top, 2).padding(.bottom, 16)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        if let ask = parts[safe: page - 2]?.ask.first {
            VStack(alignment: .leading, spacing: 14) {
                Label("לפני שממשיכים, מהראש", systemImage: "mouth.fill").font(.subheadline.weight(.heavy)).foregroundStyle(paper.lilac)
                Text(ask.q).font(.title3.weight(.semibold)).lineSpacing(5)
                if recalled {
                    ForEach(ask.points, id: \.self) { Label($0, systemImage: "circle.fill").font(.callout).labelStyle(PointLabel(color: paper.lilac)) }
                } else {
                    Button { Juice.tap(); withAnimation(still ? nil : Gallery.land) { recalled = true } } label: { Text("אמרתי, להשוות").font(.headline).padding(.horizontal, 8).padding(.vertical, 4) }
                        .prominent(paper.lilac, text: paper.dark ? Loom.night : .white)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(paper.card, in: .rect(cornerRadius: 26)).padding(.top, 14)
        }
        Button { Juice.tap(.medium); withAnimation(still ? nil : Gallery.land) { lost = false }; settle() } label: {
            Text("להמשיך מהמקום שעצרת").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 7)
        }
        .prominent(Gallery.red).padding(.top, 26)
    }

    // MARK: A part of the chapter

    private func blocks(_ part: Guide.Part) -> ArraySlice<BookText.Block> {
        guard let body = text?.body, let from = body.firstIndex(where: { $0.id == part.from }), let to = body.firstIndex(where: { $0.id == part.to }), from <= to else { return [] }
        return body[from...to]
    }

    private func key(_ stop: Guide.Stop) -> String { "\(stop.at)|\(stop.when.rawValue)" }
    private func stops(_ id: String, _ when: Guide.Stop.When) -> [Guide.Stop] { guide?.stops.filter { $0.at == id && $0.when == when } ?? [] }

    /// What is open to him now. A guess closes the page behind it until he
    /// has committed to an answer.
    private func open(_ part: Guide.Part) -> (blocks: ArraySlice<BookText.Block>, gate: Guide.Stop?) {
        let all = blocks(part)
        for index in all.indices {
            if let gate = stops(all[index].id, .before).first(where: { $0.kind == .guess && desk.state.picked[key($0)] == nil }) {
                return (all[all.startIndex..<index], gate)
            }
        }
        return (all, nil)
    }

    @ViewBuilder
    private func section(_ guide: Guide, _ part: Guide.Part) -> some View {
        let (shown, gate) = open(part)
        let folded = self.folded(shown)
        if let art = live.art[safe: page - 1] ?? nil {
            ArtBanner(name: art, height: 230, corner: 26).padding(.bottom, 20)
                .scrollTransition { view, phase in view.scaleEffect(1 + abs(phase.value) * 0.08).opacity(1 - abs(phase.value) * 0.4) }
        }
        Text("חלק \(page) מתוך \(parts.count)").font(.subheadline.weight(.heavy)).foregroundStyle(paper.gold)
        Text(part.title).font(Gallery.serif(30)).lineSpacing(2).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
        teacher(part.lead).padding(.top, 12).padding(.bottom, page == 1 && !margin ? 14 : 26)
        if page == 1 && !margin {
            Label("לצד כל פסקה עובר חוט. הצבע שלו אומר מה הפסקה עושה בטיעון, והקשה עליו פותחת את דברי המורה.", systemImage: "hand.tap.fill")
                .font(.footnote.weight(.semibold)).lineSpacing(3).foregroundStyle(paper.gold).padding(.bottom, 24)
        }
        ForEach(shown) { block in
            VStack(alignment: .leading, spacing: 0) {
                around(block.id, .before, folded)
                threaded(block, guide.margin[block.id], guide.deep.filter { $0.at == block.id })
                around(block.id, .after, folded)
            }
            .id(block.id)
        }
        if let gate {
            Group {
                if let exhibit = exhibit(for: gate) { ExhibitCard(live: exhibit, answer: gate.a, paper: paper) } else { StopCard(stop: gate, id: key(gate), paper: paper) }
            }
            .id("gate")
            Text("ההמשך ייפתח אחרי שתנחש.").font(.footnote).foregroundStyle(paper.quiet).padding(.top, 12)
        } else {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(part.ask.indices, id: \.self) { index in
                    AskCard(question: part.ask[index], id: "\(number).p\(page).\(index)", paper: paper)
                }
                forward(page < parts.count ? "הלאה: \(parts[page].title)" : "הפרק במבט אחד")
                Button {
                    Juice.tap()
                    hush()
                    desk.turn(number, to: page + 1)
                    close()
                } label: { Text("די להיום. לשמור את המקום").font(.subheadline.weight(.bold)).foregroundStyle(paper.quiet).frame(maxWidth: .infinity).padding(.vertical, 8) }
                    .buttonStyle(Press())
            }
            .padding(.top, 10)
        }
    }

    private func exhibit(for stop: Guide.Stop) -> Exhibit? { live.live.first { $0.stop == key(stop) } }

    /// Whatever stands beside a paragraph: a question, or something to do.
    @ViewBuilder
    private func around(_ id: String, _ when: Guide.Stop.When, _ folded: Set<String>) -> some View {
        ForEach(stops(id, when), id: \.q) { stop in
            if let exhibit = exhibit(for: stop) {
                maybe(folded.contains(stop.q), "hand.draw.fill", exhibit.title) { ExhibitCard(live: exhibit, answer: stop.a, paper: paper) }
            } else {
                maybe(folded.contains(stop.q), "questionmark", stop.q) { StopCard(stop: stop, id: key(stop), paper: paper) }
            }
        }
        ForEach(beside(id, when), id: \.title) { item in
            maybe(folded.contains(item.title), "hand.draw.fill", item.title) { ExhibitCard(live: item, answer: nil, paper: paper) }
        }
    }

    private func beside(_ id: String, _ when: Guide.Stop.When) -> [Exhibit] { live.live.filter { $0.at == id && $0.when == when && $0.stop == nil } }

    @ViewBuilder
    private func maybe(_ shut: Bool, _ symbol: String, _ title: String, @ViewBuilder _ card: () -> some View) -> some View {
        Group { if shut { Bead(symbol: symbol, title: title, paper: paper, inside: card) } else { card() } }.padding(.bottom, 24)
    }

    /// One thing at a time: whatever comes less than two paragraphs after the
    /// last interruption waits as a bead. A guess that holds the page never does.
    private func folded(_ shown: ArraySlice<BookText.Block>) -> Set<String> {
        var out: Set<String> = [], last = -9
        for (index, block) in shown.enumerated() {
            for when in [Guide.Stop.When.before, .after] {
                for stop in stops(block.id, when) {
                    if (stop.kind == .guess && when == .before) || index - last >= 2 { last = index } else { out.insert(stop.q) }
                }
                for item in beside(block.id, when) {
                    if index - last >= 2 { last = index } else { out.insert(item.title) }
                }
            }
        }
        return out
    }

    /// The paragraph and the thread that runs beside it. The thread takes the
    /// colour of what the paragraph does, and a touch opens what the teacher
    /// wrote there.
    @ViewBuilder
    private func threaded(_ block: BookText.Block, _ note: Guide.Margin?, _ deep: [Guide.Deep]) -> some View {
        let gap: CGFloat = block.k == .li ? 10 : 28
        if let note {
            let look = paper.role(note.r)
            let open = margin || desk.state.told?.contains(block.id) == true
            HStack(alignment: .top, spacing: 12) {
                Button {
                    Juice.tap()
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { desk.tell(block.id) }
                } label: {
                    VStack(spacing: 0) {
                        Image(systemName: look.symbol).font(.system(size: 13, weight: .bold)).foregroundStyle(paper.dark ? Loom.night : .white)
                            .frame(width: 28, height: 28).background(look.color, in: .circle)
                            .overlay(alignment: .bottom) {
                                // The hare runs down the thread with him.
                                if at == block.id {
                                    Image(systemName: "hare.fill").font(.system(size: 17)).foregroundStyle(paper.coral).offset(y: 21)
                                        .matchedGeometryEffect(id: "hare", in: trail).accessibilityHidden(true)
                                }
                            }
                            .zIndex(1)
                        Yarn().stroke(look.color.opacity(open ? 1 : 0.55), style: StrokeStyle(lineWidth: open ? 4 : 2.5, lineCap: .round)).frame(width: 12).frame(maxHeight: .infinity)
                    }
                    .frame(width: 30).contentShape(.rect)
                    .animation(still ? nil : .spring(response: 0.5, dampingFraction: 0.65), value: at)
                }
                .buttonStyle(.plain).padding(.leading, -8)
                .accessibilityLabel("\(look.name), הערת המורה").accessibilityHint(open ? "לסגור" : "לפתוח")
                VStack(alignment: .leading, spacing: 12) {
                    words(block)
                    if open { side(note).transition(still ? .opacity : .move(edge: .leading).combined(with: .opacity)) }
                    if !deep.isEmpty { VStack(alignment: .leading, spacing: 2) { ForEach(deep, id: \.title) { DeepLine(deep: $0, paper: paper) } } }
                }
                // The gap belongs to the paragraph, so that the thread runs on through it.
                .padding(.bottom, gap)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                words(block)
                ForEach(deep, id: \.title) { DeepLine(deep: $0, paper: paper) }
            }
            .padding(.bottom, gap)
        }
    }

    /// The text of the book.
    @ViewBuilder
    private func words(_ block: BookText.Block) -> some View {
        switch block.k {
        case .h:
            Text(block.t).font(Gallery.serif(size + 5)).fixedSize(horizontal: false, vertical: true).padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
        case .img: FigureView(block: block, paper: paper)
        case .li:
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Circle().fill(paper.gold).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                running(block)
            }
        case .p: running(block)
        }
    }

    private func running(_ block: BookText.Block) -> some View {
        Text(marked(block.t)).font(.system(size: size)).lineSpacing(size * 0.46)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(speaking == block.id ? paper.gold.opacity(0.16) : .clear, in: .rect(cornerRadius: 12))
            .padding(.horizontal, -10).padding(.vertical, -6)
            .textSelection(.enabled)
    }

    /// The numbers of the notes stand small and high, as they were printed.
    private func marked(_ text: String) -> AttributedString {
        var out = AttributedString(text)
        for match in text.matches(of: #/[א-ת"”״)][.,;:!?"”״]+(\d{1,2})(?=\s|$)/#) {
            let digits = match.output.1
            guard let range = Range(digits.startIndex..<digits.endIndex, in: out) else { continue }
            out[range].font = .system(size: size * 0.6)
            out[range].baselineOffset = size * 0.4
            out[range].foregroundColor = paper.quiet
        }
        return out
    }

    /// The teacher's pencil beside the paragraph.
    private func side(_ note: Guide.Margin) -> some View {
        let look = paper.role(note.r)
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Text(look.name).font(.caption.weight(.heavy))
                Text(note.t).font(.system(size: size * 0.84)).lineSpacing(size * 0.26).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(look.color)
            Spacer(minLength: 0)
        }
        .padding(14).background(look.color.opacity(0.1), in: .rect(cornerRadius: 18))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func teacher(_ text: String) -> some View {
        Text(text).font(.system(size: size * 0.95)).lineSpacing(size * 0.42).foregroundStyle(paper.ink.opacity(0.82))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func forward(_ title: String) -> some View {
        Button { page == pages - 1 ? end() : go(page + 1) } label: {
            Text(title).font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 7)
        }
        .prominent(Gallery.red)
    }

    // MARK: The chapter in one view

    @ViewBuilder
    private func gather(_ guide: Guide) -> some View {
        Text("הטיעון כולו").font(Gallery.serif(30))
        if !rebuilt {
            teacher("הנה השלד של הפרק, מפורק. הרכב אותו מחדש, צעד אחר צעד.").padding(.top, 8).padding(.bottom, 20)
            OrderGame(links: guide.outline, paper: paper) { withAnimation(still ? nil : Gallery.land) { rebuilt = true } }
        } else {
            skeleton(guide)
        }
    }

    @ViewBuilder
    private func skeleton(_ guide: Guide) -> some View {
        teacher("כך הפרק נראה כשמורידים את הדוגמאות. נסה לומר כל צעד לפני שאתה קורא אותו.").padding(.top, 8).padding(.bottom, 20)
        ForEach(guide.outline.indices, id: \.self) { index in
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 0) {
                    Text("\(index + 1)").font(Gallery.serif(15)).foregroundStyle(paper.ground).frame(width: 30, height: 30).background(paper.gold, in: .circle)
                    if index < guide.outline.count - 1 { Capsule().fill(paper.gold.opacity(0.35)).frame(width: 3).frame(maxHeight: .infinity) }
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    if !guide.outline[index].j.isEmpty { Text(guide.outline[index].j).font(.subheadline.weight(.heavy)).foregroundStyle(paper.gold) }
                    Text(guide.outline[index].t).font(.system(size: size * 0.95)).lineSpacing(size * 0.34)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4).padding(.bottom, 20)
            }
            .accessibilityElement(children: .combine)
        }
        Text("המושגים").font(Gallery.serif(26)).padding(.top, 18).padding(.bottom, 12)
        VStack(spacing: 12) { ForEach(guide.terms, id: \.he) { TermCard(term: $0, paper: paper) } }
        if let notes = text?.notes, !notes.isEmpty {
            DisclosureGroup("ההערות והמקורות של כהנמן") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("כאן נשארו טעויות סריקה.").font(.footnote.weight(.semibold)).foregroundStyle(paper.quiet)
                    ForEach(notes.indices, id: \.self) { Text(notes[$0]).font(.footnote).fixedSize(horizontal: false, vertical: true) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
            }
            .font(.headline).padding(18).background(paper.card, in: .rect(cornerRadius: 22)).padding(.top, 22)
        }
        forward("לשאלות העומק").padding(.top, 26)
    }

    // MARK: The deep questions

    @ViewBuilder
    private func questions(_ guide: Guide) -> some View {
        Text("להסביר, להוכיח, להתווכח").font(Gallery.serif(30)).fixedSize(horizontal: false, vertical: true)
        teacher("שתי שאלות לעכשיו. ענה בקול או בכתב, ורק אז השווה. האחרות יגיעו אליך בסיבובים היומיים, אחת בכל פעם, כשכבר תצטרך להתאמץ כדי להיזכר.").padding(.top, 8).padding(.bottom, 20)
        VStack(alignment: .leading, spacing: 22) {
            ForEach(guide.master.indices.prefix(all ? guide.master.count : 2), id: \.self) { index in
                AskCard(question: guide.master[index], id: "\(number).\(index)", paper: paper, graded: true)
            }
            if !all && guide.master.count > 2 {
                Button { Juice.tap(); withAnimation(still ? nil : Gallery.land) { all = true } } label: {
                    Text("לפתוח כבר עכשיו עוד \(guide.master.count - 2)").font(.subheadline.weight(.bold)).foregroundStyle(paper.quiet).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(Press())
            }
            forward("לסיים את הפרק")
        }
    }

    private func end() {
        hush()
        // What he did not reach comes one by one, never as a pile.
        for index in guide?.master.indices ?? 0..<0 { desk.plan("\(number).\(index)", days: Double(1 + index * 2)) }
        desk.finish(number)
        finish()
    }

    // MARK: A chapter without a teacher yet

    @ViewBuilder
    private var plain: some View {
        Text(text?.title ?? "").font(Gallery.serif(32)).fixedSize(horizontal: false, vertical: true)
        Text("המורה עוד לא הגיע לפרק הזה, והטקסט כאן עדיין עם טעויות סריקה פה ושם.").font(.callout).foregroundStyle(paper.quiet).padding(.top, 8).padding(.bottom, 24)
        ForEach(text?.body ?? []) { block in words(block).padding(.bottom, block.k == .li ? 10 : 20).id(block.id) }
        Button { hush(); close() } label: { Text("חזרה לתוכן העניינים").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 7) }
            .prominent(Gallery.red).padding(.top, 10)
    }

    // MARK: Reading aloud

    private var audible: [BookText.Block] {
        let list = guide == nil ? (text?.body ?? [])[...] : (1...max(parts.count, 1)).contains(page) ? open(parts[page - 1]).blocks : []
        return list.filter { $0.k != .img }
    }

    private func speak() {
        if Sound.quiet && !voice.overQuiet { asking = true } else { read(from: at) }
    }

    private func read(from id: String?) {
        guard let block = audible.first(where: { $0.id == id }) ?? audible.first else { return }
        speaking = block.id
        withAnimation(still ? nil : .easeInOut(duration: 0.5)) { at = block.id }
        voice.say(block.t) {
            guard speaking == block.id else { return }
            if let index = audible.firstIndex(where: { $0.id == block.id }), index + 1 < audible.count { read(from: audible[index + 1].id) } else { speaking = nil }
        }
    }

    private func hush() { speaking = nil; voice.hush() }
}

/// A strand that wavers a little on its way down the page.
struct Yarn: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            var y: CGFloat = 0
            while y < rect.height {
                y += 4
                // Straight at both ends, so that one piece runs into the next.
                let calm = max(0, min(1, min(y, rect.height - y) / 18))
                path.addLine(to: CGPoint(x: rect.midX + sin(y / 17) * 3.2 * calm, y: rect.minY + min(y, rect.height)))
            }
        }
    }
}

private struct PointLabel: LabelStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            configuration.icon.font(.system(size: 7)).foregroundStyle(color)
            configuration.title.lineSpacing(4)
        }
    }
}
