import SwiftUI

/// The place of every one of them. The page itself gives way: the paper
/// opens from side to side, and under it lies the dark felt table.
struct ExhibitCard: View {
    var live: Exhibit
    /// The full answer of the guess it stands for.
    var answer: String?
    var paper: Paper

    @ObservedObject private var desk = BookDesk.shared
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var more = BookDesk.answered
    private var done: Bool { desk.state.picked[live.key] != nil }

    /// First what it means, in a line or two. The rest is there for whoever asks.
    private var note: (first: String, rest: String) {
        var ends: [String.Index] = []
        live.note.enumerateSubstrings(in: live.note.startIndex..., options: .bySentences) { _, range, _, _ in ends.append(range.upperBound) }
        guard ends.count > 2 else { return (live.note, "") }
        return (String(live.note[..<ends[1]]).trimmingCharacters(in: .whitespaces), String(live.note[ends[1]...]).trimmingCharacters(in: .whitespaces))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(live.title).font(Gallery.serif(27)).foregroundStyle(Loom.gold)
                Text(live.ask).font(.body).lineSpacing(5)
            }
            stage
            if done { told.transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity)) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 22).padding(.vertical, 38).frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Loom.cream)
        .background {
            Torn().fill(paper.dark ? Color(hex: 0x23233A) : Loom.night)
            Torn(inset: 9).stroke(Loom.gold.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [7, 6]))
        }
        .environment(\.colorScheme, .dark)
        // Out to both edges of the screen, past the margins of the page.
        .padding(.horizontal, -22).padding(.vertical, 6)
    }

    private var told: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(note.first).font(.body.weight(.semibold)).lineSpacing(6)
            if more {
                if !note.rest.isEmpty { Text(note.rest).font(.body).lineSpacing(6) }
                if let answer { Text(answer).font(.body).lineSpacing(6).foregroundStyle(Loom.cream.opacity(0.85)) }
            } else if !note.rest.isEmpty || answer != nil {
                Button {
                    Juice.tap()
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { more = true }
                } label: { Label("ולמה זה כך", systemImage: "chevron.down").font(.subheadline.weight(.bold)).foregroundStyle(Loom.gold).padding(.vertical, 6).contentShape(.rect) }
                    .buttonStyle(Press())
            }
        }
    }

    @ViewBuilder
    private var stage: some View {
        switch live.kind {
        case .bars: BarsLive(live: live, done: done, finish: finish)
        case .curve: CurveLive(live: live, done: done, finish: finish)
        case .crowd: CrowdLive(live: live, done: done, finish: finish)
        case .sort: SortLive(live: live, done: done, finish: finish)
        case .chain: ChainLive(live: live, done: done, finish: finish)
        case .flash: FlashLive(live: live, done: done, finish: finish)
        case .dial: DialLive(live: live, finish: finish)
        case .sim: SimLive(name: live.sim ?? "", done: done, finish: finish)
        }
    }

    private func finish() {
        guard !done else { return }
        withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { desk.pick(live.key, 0) }
    }
}

/// A band of felt whose upper and lower edges were cut by hand.
struct Torn: Shape {
    var inset: CGFloat = 0
    func path(in rect: CGRect) -> Path {
        func wave(_ x: CGFloat, _ shift: CGFloat) -> CGFloat { sin(x / 41 + shift) * 3.4 + sin(x / 17 + shift * 2) * 1.5 }
        let top = rect.minY + 6 + inset, bottom = rect.maxY - 6 - inset
        return Path { path in
            path.move(to: CGPoint(x: rect.minX - 4, y: top + wave(0, 0)))
            var x = rect.minX
            while x <= rect.maxX + 4 { path.addLine(to: CGPoint(x: x, y: top + wave(x, 0))); x += 5 }
            path.addLine(to: CGPoint(x: rect.maxX + 6, y: bottom))
            while x >= rect.minX - 4 { path.addLine(to: CGPoint(x: x, y: bottom + wave(x, 2.1))); x -= 5 }
            path.closeSubpath()
        }
    }
}
