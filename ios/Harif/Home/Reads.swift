import SwiftUI

/// A short piece to be read for pleasure: one story that carries one thing
/// worth keeping. It opens with a question that wants an answer, tells what
/// happened as a story, and ends with a surprise that hangs on the same
/// point, never beside it. Nothing is asked afterwards.
struct Read: Codable, Identifiable, Equatable {
    var id: String
    var world: Atom.World
    var title: String
    /// The question the piece answers. It is shown first, alone.
    var teaser: String
    var image: String?
    var body: [String]
    /// A surprising detail tied to the point of the piece.
    var fact: String
    /// The one line to take away.
    var keep: String

    static let all: [Read] = {
        guard let url = Bundle.main.url(forResource: "reads", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let reads = try? JSONDecoder().decode([Read].self, from: data) else { return [] }
        return reads.map { read in
            var read = read
            read.teaser = read.teaser.clear
            read.body = read.body.map(\.clear)
            read.fact = read.fact.clear
            read.keep = read.keep.clear
            return read
        }
    }()

    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "reads.done") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "reads.done") }
    }

    /// The next unread piece, taking the worlds in turn so that two days in
    /// a row never bring the same subject.
    static var next: Read? {
        let unread = all.filter { !done.contains($0.id) }
        guard !unread.isEmpty else { return all.first }
        let turn = done.count % Atom.World.allCases.count
        let order = Array(Atom.World.allCases[turn...] + Atom.World.allCases[..<turn])
        for world in order {
            if let read = unread.first(where: { $0.world == world }) { return read }
        }
        return unread.first
    }

    var minutes: Int { max(1, body.joined(separator: " ").split(separator: " ").count / 170) }
}

/// The piece itself, laid out like a page of a good magazine.
struct ReadPage: View {
    var read: Read
    /// What the closing button says and does.
    var done: String = "קראתי"
    var finish: () -> Void

    var body: some View {
        let color = Gallery.color(of: read.world)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let image = read.image, Juice.has(image) {
                    Color.clear.frame(height: 300)
                        .overlay { Image(image).resizable().scaledToFill() }
                        .clipShape(.rect(cornerRadius: 30))
                } else {
                    Color.clear.frame(height: 40)
                }
                HStack(spacing: 8) {
                    Text(Gallery.name(of: read.world))
                        .font(.caption.weight(.heavy))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(color, in: .capsule)
                        .foregroundStyle(.white)
                    Text("קריאה של \(read.minutes == 1 ? "דקה" : "\(read.minutes) דקות")")
                        .font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                }
                Text(read.title).font(Gallery.display(40)).fixedSize(horizontal: false, vertical: true)
                Text(read.teaser).font(Gallery.serif(21)).foregroundStyle(color)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(Array(read.body.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph).font(.system(size: 18)).lineSpacing(7)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("ועוד דבר", systemImage: "sparkles").font(.caption.weight(.heavy)).foregroundStyle(color)
                    Text(read.fact).font(.system(size: 17)).lineSpacing(5)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 6) {
                    Text("מה לקחת מכאן").font(.caption.weight(.heavy)).opacity(0.8)
                    Text(read.keep).font(Gallery.serif(20)).fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.white)
                .background(color, in: .rect(cornerRadius: 24))

                Button {
                    Read.done.insert(read.id)
                    finish()
                } label: {
                    Text(done).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            }
            .padding(20)
            .padding(.bottom, 30)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
    }
}

/// A piece opened by itself, from a shelf.
struct ReadView: View {
    var read: Read
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ReadPage(read: read) { dismiss() }
            .overlay(alignment: .topLeading) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass)
                    .padding(16)
            }
    }
}

/// A piece on a shelf.
struct ReadCard: View {
    var read: Read
    var wide = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if Read.done.contains(read.id) {
                Image(systemName: "checkmark.circle.fill").font(.headline)
            } else {
                Image(systemName: "book.fill").font(.footnote.bold())
                    .padding(7).background(.black.opacity(0.4), in: .circle)
            }
            Spacer(minLength: 0)
            Text(read.title).font(Gallery.serif(wide ? 26 : 18)).multilineTextAlignment(.leading)
            Text(wide ? read.teaser : Gallery.name(of: read.world))
                .font(wide ? .subheadline : .caption).opacity(0.92).multilineTextAlignment(.leading)
                .lineLimit(wide ? 3 : 1)
        }
        .padding(16)
        .frame(width: wide ? nil : 170, height: wide ? 260 : 200, alignment: .leading)
        .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
        .foregroundStyle(.white)
        .background {
            ZStack {
                Gallery.color(of: read.world)
                if let image = read.image, Juice.has(image) {
                    Color.clear.overlay { Image(image).resizable().scaledToFill() }.clipped()
                }
                LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.88)], startPoint: UnitPoint(x: 0.5, y: 0.25), endPoint: .bottom)
            }
        }
        .clipShape(.rect(cornerRadius: 28))
    }
}
