import SwiftUI

/// A round of questions from the dossier. A card is first picked out of
/// four, and once it was right twice it is asked with no options: the
/// learner answers in his head or aloud, turns the card and says honestly
/// whether he knew. A miss comes back three cards later, in the same round.
struct DossierQuiz: View {
    struct Plan: Identifiable {
        let id = UUID()
        var title: String
        var cards: [Dossier.Card]
        /// A mock test: no options, no hints, no second tries, a score at the end.
        var exam = false
    }

    enum Mode { case choice, recall, order, open }

    var plan: Plan
    @ObservedObject private var store = DossierStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var queue: [Dossier.Card] = []
    @State private var index = 0
    @State private var right = 0
    @State private var asked = 0
    @State private var missed: [Dossier.Card] = []
    @State private var started = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if index < queue.count {
                let card = queue[index]
                QuizCard(card: card, mode: mode(for: card), exam: plan.exam) { knew in
                    record(card, knew: knew)
                }
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
            } else if started {
                summary
            }
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
        .onAppear {
            guard !started else { return }
            queue = plan.cards
            started = true
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                .buttonStyle(.glass)
            VStack(alignment: .leading, spacing: 5) {
                Text(plan.title.clear).font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                GeometryReader { box in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Gallery.quiet.opacity(0.18))
                        Capsule().fill(Gallery.red)
                            .frame(width: box.size.width * (queue.isEmpty ? 0 : Double(min(index, queue.count)) / Double(queue.count)))
                    }
                }
                .frame(height: 8)
            }
            Text("\(min(index + 1, max(queue.count, 1)))/\(queue.count)")
                .font(.footnote.weight(.bold).monospacedDigit()).foregroundStyle(Gallery.quiet)
        }
        .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 8)
    }

    private func mode(for card: Dossier.Card) -> Mode {
        if card.order != nil { return .order }
        if card.points != nil { return .open }
        if plan.exam || card.lures.count < 2 { return .recall }
        return store.mark(card.id).box < 2 ? .choice : .recall
    }

    private func record(_ card: Dossier.Card, knew: Bool) {
        store.answer(card, right: knew)
        let again = missed.contains { $0.id == card.id }
        if !again { asked += 1 }
        if knew {
            if !again { right += 1 }
        } else {
            if !again { missed.append(card) }
            // The same card returns three cards later, until it is known.
            if !plan.exam { queue.insert(card, at: min(index + 4, queue.count)) }
        }
        withAnimation(Gallery.snap) { index += 1 }
    }

    private var summary: some View {
        let share = asked == 0 ? 0 : Double(right) / Double(asked)
        return ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(plan.exam ? "תוצאת המבחן" : "סוף הסבב").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        Text("\(right)").font(Gallery.display(72))
                        Text("מתוך \(asked) בניסיון הראשון").font(.headline).foregroundStyle(Gallery.quiet)
                    }
                    Text(verdict(share)).font(.title3.weight(.semibold))
                    if !missed.isEmpty {
                        Text("מה שנפל, לעבור עליו עכשיו").font(Gallery.serif(22)).padding(.top, 10)
                        ForEach(missed) { card in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(card.q.clear).font(.subheadline.weight(.bold))
                                Text(card.a.clear).font(.subheadline).foregroundStyle(Gallery.green)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Gallery.raised, in: .rect(cornerRadius: 20))
                        }
                    }
                    Button { dismiss() } label: {
                        Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.red)
                    .padding(.top, 10)
                }
                .padding(20)
            }
            if share >= 0.9 && asked >= 3 { Confetti() }
        }
        .onAppear { if share >= 0.9 { Juice.success() } }
    }

    private func verdict(_ share: Double) -> String {
        if share >= 0.9 { return "מצוין. זה יושב." }
        if share >= 0.7 { return "טוב. עוד סבב אחד על מה שנפל, וזה שם." }
        return "זה עוד לא יושב, וזה בסדר: כל שאלה שנפלה עכשיו תיזכר טוב יותר בפעם הבאה."
    }
}

/// One card on the table, in one of its three forms.
private struct QuizCard: View {
    var card: Dossier.Card
    var mode: DossierQuiz.Mode
    var exam: Bool
    var done: (Bool) -> Void

    @State private var options: [String]
    @State private var picked: String?
    @State private var turned = false
    @State private var chain: [String] = []
    @State private var slips = 0
    @State private var wrongChip: String?
    @State private var written = ""
    @State private var ticked: Set<Int> = []

    init(card: Dossier.Card, mode: DossierQuiz.Mode, exam: Bool, done: @escaping (Bool) -> Void) {
        self.card = card
        self.mode = mode
        self.exam = exam
        self.done = done
        let pool: [String]
        switch mode {
        case .choice: pool = (Array(card.lures.prefix(3)) + [card.a]).shuffled()
        case .order: pool = (card.order ?? []).shuffled()
        case .recall, .open: pool = []
        }
        _options = State(initialValue: pool)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if card.extra {
                    Label("הרחבה · לא מהדפים", systemImage: "globe")
                        .font(.caption.weight(.heavy)).foregroundStyle(Gallery.blue)
                }
                if let pic = card.pic {
                    Insignia(spec: pic, size: 96)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10)
                }
                Text(card.q.clear)
                    .font(Gallery.serif(26, black: false))
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 14)
                switch mode {
                case .choice: choice
                case .recall: recall
                case .order: ordering
                case .open: open
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
    }

    // MARK: Pick one

    private var choice: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(options, id: \.self) { option in
                Button {
                    guard picked == nil else { return }
                    picked = option
                    if option == card.a { Juice.success() } else { Juice.failure() }
                } label: {
                    HStack {
                        Text(option.clear).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if picked != nil, option == card.a { Image(systemName: "checkmark.circle.fill") }
                        if picked == option, option != card.a { Image(systemName: "xmark.circle.fill") }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(tint(option) == nil ? Gallery.ink : Color.white)
                    .background(tint(option) ?? Gallery.raised, in: .rect(cornerRadius: 20))
                }
                .buttonStyle(.plain)
            }
            if let picked {
                if picked != card.a { hint }
                next(knew: picked == card.a)
            }
        }
    }

    private func tint(_ option: String) -> Color? {
        guard let picked else { return nil }
        if option == card.a { return Gallery.green }
        return option == picked ? Gallery.red : nil
    }

    // MARK: Recall with no help

    private var recall: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !turned {
                Text("ענה בראש או בקול, ורק אז הפוך את הכרטיס.")
                    .font(.subheadline).foregroundStyle(Gallery.quiet)
                Button {
                    Juice.tap()
                    withAnimation(Gallery.land) { turned = true }
                } label: {
                    Text("להפוך").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.glass)
            } else {
                answer
                if !exam { hint }
                HStack(spacing: 10) {
                    Button { Juice.failure(); done(false) } label: {
                        Text("לא ידעתי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.glass)
                    Button { Juice.success(); done(true) } label: {
                        Text("ידעתי").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .prominent(Gallery.green)
                }
            }
        }
    }

    // MARK: An open question

    /// The learner answers in his own words, then checks himself against
    /// the points a full answer makes. Seven points in ten count as knowing.
    private var open: some View {
        let points = card.points ?? []
        return VStack(alignment: .leading, spacing: 14) {
            Label("שאלה פתוחה", systemImage: "square.and.pencil")
                .font(.caption.weight(.heavy)).foregroundStyle(Color(hex: 0x7A4BC2))
            if !turned {
                Text("ענה במילים שלך: בכתב כאן, בקול או בראש. נסה לכסות \(points.count) נקודות.")
                    .font(.subheadline).foregroundStyle(Gallery.quiet)
                TextEditor(text: $written)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 130)
                    .padding(10)
                    .background(Gallery.raised, in: .rect(cornerRadius: 18))
                Button {
                    Juice.tap()
                    withAnimation(Gallery.land) { turned = true }
                } label: {
                    Text("להשוות לתשובה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.glass)
            } else {
                if !written.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("מה שכתבת").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                        Text(written.clear).font(.subheadline)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Gallery.raised, in: .rect(cornerRadius: 18))
                }
                answer
                Text("סמן כל נקודה שהופיעה בתשובה שלך:").font(.subheadline.weight(.bold))
                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    Button {
                        Juice.tap()
                        if ticked.contains(index) { ticked.remove(index) } else { ticked.insert(index) }
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: ticked.contains(index) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(ticked.contains(index) ? Gallery.green : Gallery.quiet)
                            Text(point.clear).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ticked.contains(index) ? Gallery.green.opacity(0.14) : Gallery.raised, in: .rect(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                let enough = ticked.count * 10 >= points.count * 7
                Text("\(ticked.count) מתוך \(points.count) נקודות." + (enough ? "" : " השאלה תחזור."))
                    .font(.footnote.weight(.bold)).foregroundStyle(enough ? Gallery.green : Gallery.red)
                next(knew: enough)
            }
        }
    }

    private var answer: some View {
        Text(card.a.clear)
            .font(.title3.weight(.bold))
            .lineSpacing(4)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.green.opacity(0.16), in: .rect(cornerRadius: 22))
            .transition(.scale(scale: 0.96).combined(with: .opacity))
    }

    @ViewBuilder private var hint: some View {
        if let hint = card.hint, !hint.isEmpty {
            Label(hint.clear, systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(hex: 0xC98A12))
        }
    }

    private func next(knew: Bool) -> some View {
        Button { done(knew) } label: {
            Text("הבא").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .prominent(knew ? Gallery.green : Gallery.red)
        .padding(.top, 6)
    }

    // MARK: Put in order

    private var ordering: some View {
        let target = card.order ?? []
        let complete = chain.count == target.count
        return VStack(alignment: .leading, spacing: 14) {
            Text("הקש על הפריטים לפי הסדר הנכון.").font(.subheadline).foregroundStyle(Gallery.quiet)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(chain.enumerated()), id: \.offset) { place, item in
                    HStack(spacing: 10) {
                        Text("\(place + 1)").font(.footnote.weight(.heavy).monospacedDigit())
                            .frame(width: 26, height: 26)
                            .background(Gallery.green, in: .circle)
                            .foregroundStyle(.white)
                        Text(item.clear).font(.body.weight(.semibold))
                    }
                }
                if chain.isEmpty {
                    Text("כאן ייבנה הסדר").font(.footnote).foregroundStyle(Gallery.quiet)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))

            if !complete {
                VStack(spacing: 8) {
                    ForEach(options.filter { !chain.contains($0) }, id: \.self) { item in
                        Button {
                            if item == target[chain.count] {
                                Juice.tap()
                                withAnimation(Gallery.snap) { chain.append(item) }
                            } else {
                                Juice.failure()
                                slips += 1
                                wrongChip = item
                            }
                        } label: {
                            Text(item.clear).font(.body.weight(.semibold))
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                                .foregroundStyle(wrongChip == item ? Color.white : Gallery.ink)
                                .background(wrongChip == item ? Gallery.red : Gallery.raised, in: .rect(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                }
                if slips > 0 {
                    Text("טעויות בדרך: \(slips)").font(.footnote.weight(.bold)).foregroundStyle(Gallery.red)
                }
            } else {
                if slips > 0, !exam { hint }
                Text(slips == 0 ? "בלי טעות אחת." : "הושלם, עם \(slips) טעויות. הכרטיס יחזור.")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(slips == 0 ? Gallery.green : Gallery.red)
                next(knew: slips == 0)
            }
        }
    }
}
