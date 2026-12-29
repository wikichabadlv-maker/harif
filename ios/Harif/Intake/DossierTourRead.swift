import SwiftUI

/// The full chapter of a unit, to read before anything is asked. Running text
/// with its reasoning, places to stop and think, and the source's own words.
struct UnitReader: View {
    var unit: Dossier.Unit
    var button = "קראתי. עכשיו בלי להציץ"
    var done: () -> Void

    @StateObject private var reader = ChapterReader()

    private var chapter: Dossier.Chapter {
        Dossier.Chapter(id: "t-" + unit.id, icon: unit.icon, title: unit.name ?? unit.title, lead: unit.lead ?? "",
                        blocks: unit.pages ?? [], cards: [], bonus: nil)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    Text("\(unit.title) · \(unit.readingMinutes) דק׳ קריאה".clear).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.red)
                    Spacer(minLength: 0)
                    if ChapterReader.available {
                        Button { reader.toggle(chapter) } label: {
                            Label(reader.speaking ? "לעצור" : "להאזין", systemImage: reader.speaking ? "stop.fill" : "headphones")
                                .font(.subheadline.weight(.bold))
                        }
                        .foregroundStyle(Gallery.red)
                    }
                }
                .padding(.top, 58)
                Text(chapter.title.clear).font(Gallery.serif(36))
                Text(chapter.lead.clear).font(.title3).foregroundStyle(Gallery.quiet).lineSpacing(4)
                ForEach(Array(chapter.blocks.enumerated()), id: \.offset) { _, block in
                    DossierBlock(block: block)
                }
                Button {
                    reader.stop()
                    Juice.tap(.medium)
                    done()
                } label: {
                    Text(button).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 9)
                }
                .prominent(Gallery.red)
                .padding(.top, 14)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 50)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onDisappear { reader.stop() }
    }
}

extension Dossier.Unit {
    /// At an easy reading pace, without the source's own words.
    var readingMinutes: Int {
        let words = (pages ?? []).filter { $0.kind != "origin" }.reduce(0) { sum, block in
            let rows = (block.rows ?? []).flatMap { $0 }
            let all = [block.text, block.by].compactMap { $0 } + (block.items ?? []) + rows
            return sum + all.reduce(0) { $0 + $1.split(separator: " ").count }
        }
        return max(1, Int((Double(words) / 160).rounded()))
    }
}

/// A place to stop: the question first, and the answer only when asked for.
struct ThinkCard: View {
    var block: Dossier.Block
    @State private var open = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("עצור וחשוב", systemImage: "brain.head.profile").font(.caption.weight(.heavy)).foregroundStyle(Gallery.ochre)
            Text((block.text ?? "").clear).font(.headline).lineSpacing(5)
            if open {
                Text((block.by ?? "").clear).font(.body).lineSpacing(6)
            } else {
                Button { withAnimation(Gallery.land) { open = true } } label: {
                    Text("עניתי לעצמי, הראה").font(.subheadline.weight(.bold)).foregroundStyle(Gallery.ochre)
                }
                .buttonStyle(.plain)
            }
        }
        .foregroundStyle(Juice.paper)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Juice.ink, in: .rect(cornerRadius: 24))
    }
}

/// The same matter from the learner's own chair.
struct SideCard: View {
    var block: Dossier.Block

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("מהצד שלך, במוצר", systemImage: "person.fill.viewfinder").font(.caption.weight(.heavy)).foregroundStyle(Gallery.blue)
            Text((block.text ?? "").clear).font(.body).lineSpacing(6)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.blue.opacity(0.1), in: .rect(cornerRadius: 22))
    }
}

/// The source, word for word, folded until wanted.
struct OriginCard: View {
    var block: Dossier.Block
    @State private var open = Stagehand.demo

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { withAnimation(Gallery.snap) { open.toggle() } } label: {
                HStack {
                    Label("לשון המקור, מילה במילה", systemImage: "doc.plaintext").font(.headline)
                    Spacer(minLength: 0)
                    Image(systemName: open ? "chevron.up" : "chevron.down")
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if open {
                ForEach(Array((block.items ?? []).enumerated()), id: \.offset) { _, line in
                    Text(line.clear).font(.subheadline).lineSpacing(5)
                    Divider()
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Gallery.quiet.opacity(0.5), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])) }
    }
}

/// All the chapters in a row, to read or read again at will.
struct TourShelf: View {
    var tour: Dossier.Tour
    @ObservedObject private var store = DossierStore.shared
    @State private var reading: Dossier.Unit?

    private var units: [Dossier.Unit] { tour.units.filter { !($0.pages ?? []).isEmpty } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("הפרקים המלאים").font(Gallery.serif(32)).padding(.top, 28)
                Text("\(units.count) פרקים, כ־\(units.reduce(0) { $0 + $1.readingMinutes }) דקות קריאה בסך הכול.")
                    .font(.subheadline).foregroundStyle(Gallery.quiet)
                ForEach(units) { unit in
                    let read = store.read.contains("t-" + unit.id)
                    Button { reading = unit } label: {
                        HStack(spacing: 14) {
                            Image(systemName: unit.icon).font(.title3.weight(.bold)).foregroundStyle(Gallery.red).frame(width: 34)
                            VStack(alignment: .leading, spacing: 3) {
                                Text((unit.name ?? unit.title).clear).font(.headline).multilineTextAlignment(.leading)
                                Text("\(unit.title) · \(unit.readingMinutes) דק׳".clear).font(.caption).foregroundStyle(Gallery.quiet)
                            }
                            Spacer(minLength: 0)
                            if read { Image(systemName: "checkmark.circle.fill").foregroundStyle(Gallery.green).accessibilityLabel("נקרא") }
                        }
                        .padding(14)
                        .background(Gallery.raised, in: .rect(cornerRadius: 22))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .fullScreenCover(item: $reading) { unit in TourStage(tour: tour, round: TourRound.reading(unit)) }
    }
}
