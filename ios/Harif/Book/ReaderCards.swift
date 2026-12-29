import SwiftUI

/// A stop in the middle of the reading. A guess has to be made before the
/// result is seen: being wrong first is what makes the result stay.
struct StopCard: View {
    var stop: Guide.Stop
    var id: String
    var paper: Paper

    @ObservedObject private var desk = BookDesk.shared
    @Environment(\.accessibilityReduceMotion) private var still

    private var picked: Int? { desk.state.picked[id] }
    private var look: (String, String) {
        switch stop.kind {
        case .guess: ("נחש לפני שתדע", "hand.raised.fill")
        case .try: ("נסה בעצמך עכשיו", "hand.tap.fill")
        case .think: ("עצור וחשוב", "brain.head.profile")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(look.0, systemImage: look.1).font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold)
            Text(stop.q).font(.title3.weight(.semibold)).lineSpacing(5)
            if let options = stop.options, !options.isEmpty {
                VStack(spacing: 8) { ForEach(options.indices, id: \.self) { option($0, options[$0]) } }
            } else if picked == nil {
                WordsField(id: id, hint: "מה דעתך?", dark: true)
                Button { pick(0) } label: { Text(stop.kind == .guess ? "ניחשתי, אפשר לגלות" : "חשבתי, אפשר לראות").font(.headline).padding(.horizontal, 8).padding(.vertical, 4) }
                    .prominent(Loom.gold, text: Loom.night)
            } else if let mine = desk.state.words[id], !mine.isEmpty {
                Text("כתבת: \(mine)").font(.callout).foregroundStyle(Loom.quiet)
            }
            if picked != nil {
                Text(stop.a).font(.body).lineSpacing(7).transition(.opacity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Loom.cream)
        .background(paper.dark ? Color(hex: 0x2A2A42) : Loom.night, in: .rect(cornerRadius: 26))
    }

    private func option(_ index: Int, _ text: String) -> some View {
        let right = stop.right == index, mine = picked == index
        return Button { pick(index) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if picked != nil { Image(systemName: right ? "checkmark.circle.fill" : (mine ? "xmark.circle" : "circle")).foregroundStyle(right ? Loom.mint : (mine ? Loom.coral : Loom.quiet)) }
                Text(text).font(.body.weight(mine ? .bold : .medium)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .background(Loom.cream.opacity(picked != nil && right ? 0.2 : 0.09), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(Press())
        .allowsHitTesting(picked == nil)
        .accessibilityAddTraits(mine ? .isSelected : [])
    }

    private func pick(_ index: Int) {
        guard picked == nil else { return }
        if stop.right == index { Sound.play(.coin); Juice.success() } else { Juice.tap(.medium) }
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { desk.pick(id, index) }
    }
}

/// A question that needs an explanation. The whole answer and the points a
/// good one must hold appear only after he tried.
struct AskCard: View {
    var question: Guide.Question
    var id: String
    var paper: Paper
    var graded = false
    var done: (() -> Void)?

    @ObservedObject private var desk = BookDesk.shared
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var open = BookDesk.answered
    @State private var held: Set<Int> = []
    @State private var marked: Int?
    @State private var draft = ""

    /// What he said the last time. It stays shut until he answered again.
    private var before: BookDesk.Try? { desk.state.tries?[id]?.last }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(graded ? "שאלת עומק" : "עכשיו אתה מסביר", systemImage: graded ? "bubble.left.and.text.bubble.right.fill" : "mouth.fill")
                .font(.subheadline.weight(.heavy)).foregroundStyle(paper.lilac)
            Text(question.q).font(.title3.weight(.semibold)).lineSpacing(5)
            if graded {
                EchoBar(key: "q\(id)", ask: "להסביר בקול", ground: paper.ink.opacity(0.07), ink: paper.ink)
                TextField("או כאן בכתב", text: $draft, prompt: Text("או כאן בכתב").foregroundStyle(paper.ink.opacity(0.55)), axis: .vertical)
                    .lineLimit(2...10).font(.body).padding(14).background(paper.ink.opacity(0.07), in: .rect(cornerRadius: 16))
            } else { WordsField(id: id, hint: "בקול, או כאן בכתב", dark: paper.dark) }
            if open {
                VStack(alignment: .leading, spacing: 12) {
                    Text("תשובה שלמה").font(.caption.weight(.heavy)).foregroundStyle(paper.mint)
                    ForEach(question.a, id: \.self) { Text($0).font(.body).lineSpacing(7) }
                }
                Text("מה מזה היה אצלך?").font(.headline).padding(.top, 4)
                ForEach(question.points.indices, id: \.self) { index in
                    Button {
                        Juice.tap()
                        withAnimation(Gallery.snap) { if held.contains(index) { held.remove(index) } else { held.insert(index) } }
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Image(systemName: held.contains(index) ? "checkmark.circle.fill" : "circle").foregroundStyle(held.contains(index) ? paper.mint : paper.quiet)
                            Text(question.points[index]).font(.callout).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(Press()).accessibilityAddTraits(held.contains(index) ? .isSelected : [])
                }
                if graded, let before, marked == nil, !before.text.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("כך ענית ב־\(before.at.formatted(.dateTime.day().month(.wide))) · \(before.held) מתוך \(before.of)").font(.caption.weight(.heavy)).foregroundStyle(paper.gold)
                        Text(before.text).font(.callout).lineSpacing(5)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(paper.gold.opacity(0.1), in: .rect(cornerRadius: 16))
                }
                if graded { grades }
            } else {
                Button {
                    Juice.tap(.medium)
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { open = true }
                } label: { Text("הסברתי, להשוות").font(.headline).padding(.horizontal, 8).padding(.vertical, 4) }
                    .prominent(paper.lilac, text: paper.dark ? Loom.night : .white)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(paper.card, in: .rect(cornerRadius: 26))
        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(paper.lilac.opacity(0.35), lineWidth: 1.5) }
    }

    /// What the points he ticked say about it.
    private var fair: Int? {
        guard !held.isEmpty else { return nil }
        return held.count == question.points.count ? 2 : (held.count * 2 >= question.points.count ? 1 : 0)
    }

    private var grades: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let marked {
                Label(["תחזור מחר", "תחזור בעוד יומיים", "תחזור כשהיא כמעט תישכח"][marked], systemImage: "calendar").font(.subheadline.weight(.bold)).foregroundStyle(paper.mint)
            } else {
                Text(held.isEmpty ? "הייתי מסביר את זה לאדם זר" : "סימנת \(held.count) מתוך \(question.points.count). היית מסביר את זה לאדם זר?").font(.subheadline.weight(.bold)).foregroundStyle(paper.quiet)
                HStack(spacing: 8) {
                    ForEach(Array(["עוד לא", "בערך", "כן"].enumerated()), id: \.offset) { level, name in
                        Button {
                            if level == 2 { Sound.play(.coin); Juice.success() } else { Juice.tap() }
                            desk.attempt(id, draft, held: held.count, of: question.points.count)
                            desk.mark(id, level)
                            withAnimation(Gallery.land) { marked = level }
                            done?()
                        } label: {
                            Text(name).font(.headline).foregroundStyle([paper.coral, paper.gold, paper.mint][level]).frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background([paper.coral, paper.gold, paper.mint][level].opacity(0.14), in: .rect(cornerRadius: 16))
                                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder([paper.coral, paper.gold, paper.mint][level].opacity(level == fair ? 1 : 0), lineWidth: 2) }
                        }
                        .buttonStyle(Press())
                    }
                }
            }
        }
        .padding(.top, 4)
    }
}

/// A place to write, kept between visits.
struct WordsField: View {
    var id: String
    var hint: String
    var dark: Bool

    @State private var text = ""

    var body: some View {
        TextField(hint, text: $text, prompt: Text(hint).foregroundStyle((dark ? Loom.cream : Color.black).opacity(0.5)), axis: .vertical)
            .lineLimit(2...10).font(.body).padding(14)
            .background((dark ? Loom.cream : Color.black).opacity(0.07), in: .rect(cornerRadius: 16))
            .onAppear { text = BookDesk.shared.state.words[id] ?? "" }
            .onDisappear { BookDesk.shared.write(id, text) }
            .onChange(of: text) { BookDesk.shared.write(id, text) }
    }
}

/// What stands behind the line in the book: closed until he wants it.
struct DeepCard: View {
    var deep: Guide.Deep
    var paper: Paper

    @Environment(\.accessibilityReduceMotion) private var still
    @State var open = BookDesk.answered

    var body: some View {
        let look = paper.deep(deep.kind)
        VStack(alignment: .leading, spacing: 16) {
            Button {
                Juice.tap()
                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { open.toggle() }
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: look.symbol).font(.headline).foregroundStyle(paper.dark ? Loom.night : .white).frame(width: 40, height: 40).background(look.color, in: .circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(look.name).font(.caption.weight(.heavy)).foregroundStyle(look.color)
                        Text(deep.title).font(.headline).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").font(.subheadline.weight(.bold)).foregroundStyle(paper.quiet).rotationEffect(.degrees(open ? 180 : 0))
                }
                .contentShape(.rect)
            }
            .buttonStyle(Press()).accessibilityHint(open ? "לסגור" : "לפתוח")
            if open {
                if let facts = deep.facts, !facts.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(facts.filter { $0.count == 2 }, id: \.self) { fact in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fact[0]).font(.caption.weight(.heavy)).foregroundStyle(look.color)
                                Text(fact[1]).font(.callout).lineSpacing(4)
                            }
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(look.color.opacity(0.09), in: .rect(cornerRadius: 18))
                }
                ForEach(deep.text, id: \.self) { Text($0).font(.body).lineSpacing(7) }
                if let src = deep.src, !src.isEmpty {
                    VStack(alignment: .leading, spacing: 4) { ForEach(src, id: \.self) { Text($0) } }.font(.footnote).foregroundStyle(paper.quiet)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(paper.card, in: .rect(cornerRadius: 24))
    }
}

/// The way to it from the page: a line, not a card, so that the reading goes on.
struct DeepLine: View {
    var deep: Guide.Deep
    var paper: Paper
    @State private var open = false

    var body: some View {
        let look = paper.deep(deep.kind)
        Button { Juice.tap(); open = true } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: look.symbol).font(.footnote.weight(.bold))
                Text(deep.title).font(.subheadline.weight(.bold)).multilineTextAlignment(.leading).underline(pattern: .dot)
                Spacer(minLength: 0)
            }
            .foregroundStyle(look.color).padding(.vertical, 5).contentShape(.rect)
        }
        .buttonStyle(Press()).accessibilityHint("נפתח בגיליון")
        .sheet(isPresented: $open) {
            ScrollView { DeepCard(deep: deep, paper: paper, open: true).padding(16).padding(.top, 14) }
                .foregroundStyle(paper.ink).background(paper.ground.ignoresSafeArea())
                .environment(\.colorScheme, paper.dark ? .dark : .light)
                .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
    }
}

/// Something to do that waits its turn beside the thread. Two in a row would
/// break the reading, so the second one is a bead until he wants it.
struct Bead<Inside: View>: View {
    var symbol: String
    var title: String
    var paper: Paper
    @ViewBuilder var inside: Inside
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var open = false

    var body: some View {
        if open { inside } else {
            Button {
                Juice.tap()
                withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { open = true }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: symbol).font(.system(size: 14, weight: .bold)).foregroundStyle(Loom.night).frame(width: 34, height: 34).background(Loom.gold, in: .circle)
                    Text(title).font(.subheadline.weight(.bold)).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "plus").font(.footnote.weight(.heavy)).foregroundStyle(paper.quiet)
                }
                .padding(.trailing, 14).padding(6).contentShape(.capsule)
                .overlay { Capsule().strokeBorder(paper.gold.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])) }
            }
            .buttonStyle(Press()).accessibilityHint("לפתוח")
        }
    }
}

struct TermCard: View {
    var term: Guide.Term
    var paper: Paper
    @State private var open = BookDesk.answered

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { Juice.tap(); withAnimation(Gallery.land) { open.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(term.he).font(.headline).multilineTextAlignment(.leading)
                        Text(term.en).font(.footnote).foregroundStyle(paper.quiet)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: open ? "minus" : "plus").foregroundStyle(paper.quiet)
                }
                .contentShape(.rect)
            }
            .buttonStyle(Press())
            if open {
                Text(term.def).font(.body).lineSpacing(6)
                fact("למשל", term.eg, paper.sky)
                fact("לא לבלבל", term.mix, paper.coral)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(paper.card, in: .rect(cornerRadius: 20))
    }

    private func fact(_ title: String, _ text: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.heavy)).foregroundStyle(color)
            Text(text).font(.callout).lineSpacing(4)
        }
    }
}

/// A figure from the book, on white as it was printed, with words for what it shows.
struct FigureView: View {
    var block: BookText.Block
    var paper: Paper
    @State private var told = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let picture = BookShelf.shared.figure(block.t) {
                Image(uiImage: picture).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 460)
                    .padding(10).background(.white, in: .rect(cornerRadius: 18))
                    .accessibilityLabel(block.note ?? block.cap ?? "תרשים")
            }
            HStack(alignment: .firstTextBaseline) {
                if let cap = block.cap { Text(cap).font(.footnote.weight(.bold)) }
                Spacer(minLength: 0)
                if block.note != nil { Button(told ? "להסתיר" : "תיאור במילים") { withAnimation(Gallery.land) { told.toggle() } }.font(.footnote.weight(.bold)) }
            }
            if told, let note = block.note { Text(note).font(.callout).lineSpacing(4).foregroundStyle(paper.quiet).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

// MARK: Around the reader

/// The whole book, from its first page to its last.
struct BookContents: View {
    var close: () -> Void
    @ObservedObject private var shelf = BookShelf.shared
    @ObservedObject private var desk = BookDesk.shared
    @State private var reading: BookShelf.Entry?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }.buttonStyle(.glass).accessibilityLabel("סגירה")
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            ScrollView {
                if shelf.stands {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("הספר").font(Gallery.display(52))
                        Text("הטקסט המלא. בפרקים המסומנים מחכה לך מורה.").font(.subheadline).foregroundStyle(Loom.quiet).padding(.bottom, 8)
                        ForEach(shelf.index) { entry in row(entry) }
                    }
                    .padding(20)
                } else { BookGate() }
            }
        }
        .background(Loom.night.ignoresSafeArea()).foregroundStyle(Loom.cream)
        .fullScreenCover(item: $reading) { entry in
            BookReader(number: entry.number, close: { reading = nil }, finish: { reading = nil })
        }
    }

    private func row(_ entry: BookShelf.Entry) -> some View {
        let taught = Guide.numbers.contains(entry.number)
        let read = desk.finished(entry.number)
        let label: String = (1...38).contains(entry.number) ? "\(entry.number)" : "·"
        let tone: Color = taught ? Loom.gold : Loom.quiet
        return Button { Juice.tap(); reading = entry } label: {
            HStack(spacing: 14) {
                Text(label).font(Gallery.serif(20)).foregroundStyle(tone).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.title).font(.headline).multilineTextAlignment(.leading)
                    Text(status(entry, taught)).font(.footnote).foregroundStyle(tone)
                }
                Spacer(minLength: 0)
                Image(systemName: read ? "checkmark.circle.fill" : "chevron.backward").foregroundStyle(read ? Loom.mint : Loom.quiet)
            }
            .padding(16).background(Loom.table, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(Press())
    }

    private func status(_ entry: BookShelf.Entry, _ taught: Bool) -> String {
        if desk.finished(entry.number) { return "נקרא" }
        if let page = desk.state.page[entry.number], page > 0 { return "באמצע, המקום שמור" }
        return taught ? "עם מורה" : "\(max(1, entry.words / 180)) דק׳ קריאה"
    }
}
