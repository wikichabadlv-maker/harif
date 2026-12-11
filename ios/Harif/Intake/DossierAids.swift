import SwiftUI

/// Reading aids for the dossier: an expansion that reads easily, a plain
/// explanation, a "did you know" card, tiles that explain a list of things
/// in simple words, and a chart of who stands above whom on two lines.

/// A long text broken into lines that are easy on the eye. A line such as
/// "term = meaning" becomes a small two-part row; "lead: rest" gets a bold lead.
struct EasyLines: View {
    var text: String
    var tint: Color

    private struct Line: Identifiable {
        var id: Int
        var lead: String
        var rest: String
        var term: Bool
    }

    private var lines: [Line] {
        var out: [Line] = []
        for (index, raw) in text.split(separator: "\n").enumerated() {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if let cut = line.range(of: " = "), line.distance(from: line.startIndex, to: cut.lowerBound) <= 22 {
                out.append(Line(id: index, lead: String(line[..<cut.lowerBound]), rest: String(line[cut.upperBound...]), term: true))
            } else if let cut = line.range(of: ": "), line.distance(from: line.startIndex, to: cut.lowerBound) <= 34 {
                out.append(Line(id: index, lead: String(line[..<cut.lowerBound]), rest: String(line[cut.upperBound...]), term: false))
            } else {
                out.append(Line(id: index, lead: "", rest: line, term: false))
            }
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(lines) { line in
                if line.term {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(line.lead.clear).font(.subheadline.weight(.heavy))
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(tint.opacity(0.16), in: .rect(cornerRadius: 8))
                        Text(line.rest.clear).font(.subheadline).lineSpacing(3)
                    }
                } else if line.lead.isEmpty {
                    Text(line.rest.clear).font(.subheadline).lineSpacing(5)
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.lead.clear).font(.subheadline.weight(.heavy))
                        Text(line.rest.clear).font(.subheadline).lineSpacing(5)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The small line that tells where a thing comes from; closed until asked for.
struct SourceLine: View {
    var source: String?
    @State private var open = false

    var body: some View {
        if let source, !source.isEmpty {
            Button { withAnimation(Gallery.snap) { open.toggle() } } label: {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Image(systemName: open ? "chevron.down" : "info.circle")
                    Text(open ? ("מקור: " + source).clear : "מקור")
                        .multilineTextAlignment(.leading)
                }
                .font(.caption).foregroundStyle(Gallery.quiet)
            }
            .buttonStyle(.plain)
        }
    }
}

/// An expansion: not from the source pages, and says so quietly.
struct ExtraCard: View {
    var block: Dossier.Block

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(Gallery.blue).frame(width: 4)
            VStack(alignment: .leading, spacing: 10) {
                Label("להרחבה · לא מהדפים", systemImage: "plus.magnifyingglass")
                    .font(.caption.weight(.heavy)).foregroundStyle(Gallery.blue)
                EasyLines(text: block.text ?? "", tint: Gallery.blue)
                SourceLine(source: block.source)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.blue.opacity(0.07), in: .rect(cornerRadius: 20))
    }
}

/// The same thing said in everyday words.
struct PlainCard: View {
    var block: Dossier.Block

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("בפשטות", systemImage: "bubble.left.and.text.bubble.right.fill")
                .font(.caption.weight(.heavy)).foregroundStyle(Gallery.green)
            EasyLines(text: block.text ?? "", tint: Gallery.green)
            SourceLine(source: block.source)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.green.opacity(0.1), in: .rect(cornerRadius: 20))
    }
}

/// A small surprising fact, for pleasure and for a hook in memory.
struct FactCard: View {
    var block: Dossier.Block

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("?!").font(Gallery.display(30)).foregroundStyle(Gallery.red)
                .frame(width: 44, height: 44)
                .background(Gallery.raised, in: .circle)
            VStack(alignment: .leading, spacing: 8) {
                Text("הידעת?").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text((block.text ?? "").clear).font(.subheadline.weight(.medium)).lineSpacing(5)
                SourceLine(source: block.source)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.ochre.opacity(0.28), in: .rect(cornerRadius: 22))
    }
}

/// Tiles that explain several things in simple words. A row is: symbol,
/// name, what it does in plain words, an example, and the name of a picture.
struct PlainTiles: View {
    var block: Dossier.Block

    var body: some View {
        let rows = (block.rows ?? []).filter { $0.count > 2 }
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                let tint = DossierView.tints[index % DossierView.tints.count]
                VStack(alignment: .leading, spacing: 0) {
                    if row.count > 4, let picture = UIImage(named: row[4]) {
                        Image(uiImage: picture).resizable().scaledToFill()
                            .frame(maxWidth: .infinity).frame(height: 150).clipped()
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(tint)
                                Image(systemName: row[0]).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            }
                            .frame(width: 38, height: 38)
                            Text(row[1].clear).font(Gallery.serif(20))
                        }
                        Text(row[2].clear).font(.subheadline).lineSpacing(5)
                        if row.count > 3, !row[3].isEmpty {
                            Label(row[3].clear, systemImage: "hand.point.left.fill")
                                .font(.footnote.weight(.semibold)).foregroundStyle(tint).lineSpacing(3)
                        }
                    }
                    .padding(14)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 22))
                .clipShape(.rect(cornerRadius: 22))
            }
            SourceLine(source: block.source)
        }
    }
}

/// Who stands above whom, when there are two lines of authority that meet.
/// A row is: place ("t" top, "a" first line, "b" second line, "m" after
/// they meet), title, a few words, and a rank picture. The block's items
/// name the two lines and the meeting point.
struct RoleChain: View {
    var block: Dossier.Block

    private func rows(_ place: String) -> [[String]] {
        (block.rows ?? []).filter { $0.count > 2 && $0[0] == place }
    }

    private func item(_ index: Int) -> String {
        let items = block.items ?? []
        return index < items.count ? items[index] : ""
    }

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(rows("t").enumerated()), id: \.offset) { _, row in
                node(row, tint: Gallery.ink)
                arrow(Gallery.quiet)
            }
            HStack(alignment: .top, spacing: 10) {
                lane(rows("a"), title: item(0), tint: Gallery.red)
                lane(rows("b"), title: item(1), tint: Gallery.blue)
            }
            if !item(2).isEmpty {
                Text(item(2).clear).font(.footnote.weight(.bold)).multilineTextAlignment(.center)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(Gallery.ochre.opacity(0.35), in: .rect(cornerRadius: 14))
            }
            ForEach(Array(rows("m").enumerated()), id: \.offset) { index, row in
                if index > 0 { arrow(Gallery.quiet) }
                node(row, tint: Color(hex: 0x7A4BC2))
            }
            SourceLine(source: block.source).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Gallery.raised, in: .rect(cornerRadius: 24))
    }

    private func lane(_ rows: [[String]], title: String, tint: Color) -> some View {
        VStack(spacing: 6) {
            Text(title.clear).font(.caption.weight(.heavy)).foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8).padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(tint, in: .rect(cornerRadius: 10))
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                node(row, tint: tint)
                arrow(tint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    private func arrow(_ tint: Color) -> some View {
        Image(systemName: "arrow.down").font(.caption.weight(.heavy)).foregroundStyle(tint)
    }

    private func node(_ row: [String], tint: Color) -> some View {
        VStack(spacing: 5) {
            if row.count > 3, !row[3].isEmpty {
                Insignia(spec: row[3], size: 26)
            }
            Text(row[1].clear).font(.subheadline.weight(.heavy)).multilineTextAlignment(.center)
            Text(row[2].clear).font(.caption).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center).lineSpacing(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(tint.opacity(0.09), in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(tint.opacity(0.55), lineWidth: 1.2) }
    }
}
