import MapKit
import SwiftUI

/// Pictures for the dossier, all drawn in code from a few words in the
/// content file: rank insignia, an organisation chart, a strip map of a
/// region from north to south, and rising steps.

/// One rank badge. The spec is `picture|kind:count:mark`:
/// `bars:3:leaf` (flat stripes), `chev:2:star` (chevrons), `obar:2`
/// (upright officer bars), `leaf:3` (leaves), `cross:1` (crossed sword and
/// branch, with leaves beside it).
struct Insignia: View {
    var spec: String
    var size: CGFloat = 56

    /// A spec is "image|drawing": the real insignia picture from the bundle (the
    /// ground-forces images shown in the Hebrew Wikipedia entry on army ranks,
    /// from Wikimedia Commons), and a simple drawing used only if it is missing.
    private var picture: UIImage? {
        guard let name = spec.split(separator: "|").first, name.hasPrefix("rank-") else { return nil }
        return UIImage(named: String(name))
    }
    private var drawing: String { String(spec.split(separator: "|").last ?? "") }
    private var parts: [String] { drawing.split(separator: ":").map(String.init) }
    private var kind: String { parts.first ?? "" }
    private var count: Int { parts.count > 1 ? Int(parts[1]) ?? 0 : 0 }
    private var mark: String { parts.count > 2 ? parts[2] : "" }

    static let cloth = Color(hex: 0x232B20)
    static let thread = Color(hex: 0xF3EEE4)
    static let brass = Color(hex: 0xE0B95B)

    var body: some View {
        if let picture {
            Image(uiImage: picture).resizable().scaledToFit()
                .clipShape(.rect(cornerRadius: size * 0.08))
                .frame(width: size * 1.55, height: size * 1.5)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.18).fill(Self.cloth)
                badge
            }
            .frame(width: size * 1.55, height: size)
            .environment(\.layoutDirection, .leftToRight)
        }
    }

    @ViewBuilder private var badge: some View {
        switch kind {
        case "bars": bars
        case "chev": chevrons
        case "obar": officerBars
        case "leaf": leaves(count)
        case "cross": crossed
        default: EmptyView()
        }
    }

    private var bars: some View {
        ZStack {
            VStack(spacing: size * 0.09) {
                ForEach(0..<max(count, 1), id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 2).fill(Self.thread)
                        .frame(width: size * 1.15, height: size * 0.13)
                }
            }
            if mark == "leaf" {
                Circle().fill(Self.cloth).frame(width: size * 0.5, height: size * 0.5)
                Image(systemName: "leaf.fill").font(.system(size: size * 0.3)).foregroundStyle(Self.brass)
            }
        }
    }

    private var chevrons: some View {
        HStack(spacing: size * 0.02) {
            ForEach(0..<max(count, 1), id: \.self) { _ in
                Chevron().stroke(Self.thread, style: StrokeStyle(lineWidth: size * 0.1, lineJoin: .miter))
                    .frame(width: size * 0.26, height: size * 0.58)
            }
            if mark == "star" {
                SixStar().fill(Self.thread).frame(width: size * 0.3, height: size * 0.3)
                    .padding(.leading, size * 0.08)
            }
        }
    }

    private var officerBars: some View {
        HStack(spacing: size * 0.1) {
            ForEach(0..<max(count, 1), id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2).fill(Self.brass)
                    .frame(width: size * 0.13, height: size * 0.56)
            }
        }
    }

    private func leaves(_ number: Int) -> some View {
        HStack(spacing: size * 0.06) {
            ForEach(0..<max(number, 0), id: \.self) { _ in
                Image(systemName: "leaf.fill").font(.system(size: size * 0.32)).foregroundStyle(Self.brass)
            }
        }
    }

    private var crossed: some View {
        HStack(spacing: size * 0.08) {
            ZStack {
                Capsule().fill(Self.brass).frame(width: size * 0.09, height: size * 0.66).rotationEffect(.degrees(38))
                Capsule().fill(Self.brass).frame(width: size * 0.09, height: size * 0.66).rotationEffect(.degrees(-38))
                Capsule().fill(Self.brass).frame(width: size * 0.26, height: size * 0.06)
                    .rotationEffect(.degrees(38)).offset(x: -size * 0.1, y: size * 0.13)
            }
            .frame(width: size * 0.56, height: size * 0.7)
            if count > 0 { leaves(count) }
        }
    }
}

struct Chevron: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

struct SixStar: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for turn in [0.0, 180.0] {
            for corner in 0..<3 {
                let angle = (turn - 90 + Double(corner) * 120) * .pi / 180
                let point = CGPoint(x: c.x + r * CGFloat(cos(angle)), y: c.y + r * CGFloat(sin(angle)))
                if corner == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
        return path
    }
}

/// A ladder of ranks: badge, name, and what it takes to get there.
/// Each row is [spec, name, condition].
struct RankLadder: View {
    var rows: [[String]]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 12) {
                    Text("\(index + 1)").font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Gallery.quiet).frame(width: 18)
                    Insignia(spec: row.first ?? "", size: 54)
                    VStack(alignment: .leading, spacing: 2) {
                        Text((row.count > 1 ? row[1] : "").clear).font(.subheadline.weight(.heavy))
                        Text((row.count > 2 ? row[2] : "").clear).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12).padding(.vertical, 9)
                if index < rows.count - 1 {
                    Image(systemName: "arrow.down").font(.caption2.weight(.bold))
                        .foregroundStyle(Gallery.quiet.opacity(0.6)).padding(.leading, 12)
                }
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }
}

/// An organisation chart: the head on top, a trunk, and under it a box for
/// every branch with whatever hangs from it written inside.
struct OrgChart: View {
    var nodes: [Dossier.Block.Node]

    private struct Branch: Identifiable {
        var id: Int
        var title: String
        var leaves: [Dossier.Block.Node]
    }

    private var head: String { nodes.first(where: { $0.level == 0 })?.text ?? "" }

    private var branches: [Branch] {
        var list: [Branch] = []
        for node in nodes where node.level > 0 {
            if node.level == 1 || list.isEmpty {
                list.append(Branch(id: list.count, title: node.text, leaves: []))
            } else {
                list[list.count - 1].leaves.append(node)
            }
        }
        return list
    }

    var body: some View {
        let branches = self.branches
        let tints: [Color] = [Gallery.blue, Gallery.red, Gallery.green, Color(hex: 0xC98A12), Color(hex: 0x7A4BC2), Gallery.quiet]
        VStack(spacing: 0) {
            Text(head.clear).font(.subheadline.weight(.heavy))
                .multilineTextAlignment(.center)
                .foregroundStyle(Gallery.onInk)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Gallery.ink, in: .rect(cornerRadius: 14))
            Rectangle().fill(Gallery.ink.opacity(0.55)).frame(width: 2, height: 16)
            Rectangle().fill(Gallery.ink.opacity(0.55)).frame(height: 2).padding(.horizontal, 24)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: branches.count > 4 ? 100 : 140), spacing: 8, alignment: .top)], spacing: 8) {
                ForEach(branches) { branch in
                    VStack(spacing: 0) {
                        Rectangle().fill(Gallery.ink.opacity(0.55)).frame(width: 2, height: 10)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(branch.title.clear).font(.footnote.weight(.heavy))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            ForEach(Array(branch.leaves.enumerated()), id: \.offset) { _, leaf in
                                Text((leaf.level > 2 ? "↳ " : "") + leaf.text.clear)
                                    .font(.caption)
                                    .padding(.leading, CGFloat(max(leaf.level - 2, 0)) * 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(tints[branch.id % tints.count].opacity(0.13), in: .rect(cornerRadius: 14))
                        .overlay(alignment: .top) {
                            Rectangle().fill(tints[branch.id % tints.count]).frame(height: 4)
                                .clipShape(.rect(cornerRadius: 2)).padding(.horizontal, 10)
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }
}

/// A region drawn as a wedge that narrows to the south, cut into bands.
/// Each row is [type, title, detail]; type "line" is a border or a stream
/// between two bands, anything else is a band.
struct StripMap: View {
    var rows: [[String]]

    private func tall(_ row: [String]) -> CGFloat { row.first == "line" ? 30 : 92 }

    var body: some View {
        let total = rows.map(tall).reduce(0, +)
        let tints: [Color] = [Gallery.ochre, Color(hex: 0xD98A3D), Gallery.red]
        var top: CGFloat = 0
        var band = 0
        var drawn: [(row: [String], from: CGFloat, to: CGFloat, tint: Color?)] = []
        for row in rows {
            let height = tall(row)
            let isLine = row.first == "line"
            let tint: Color? = isLine ? nil : tints[band % tints.count]
            drawn.append((row: row, from: top / max(total, 1), to: (top + height) / max(total, 1), tint: tint))
            if !isLine { band += 1 }
            top += height
        }
        return VStack(spacing: 0) {
            ForEach(Array(drawn.enumerated()), id: \.offset) { _, piece in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text((piece.row.count > 1 ? piece.row[1] : "").clear)
                            .font(piece.tint == nil ? Font.footnote.weight(.heavy) : Font.subheadline.weight(.heavy))
                            .foregroundStyle(piece.tint == nil ? Gallery.blue : Gallery.ink)
                        if piece.row.count > 2, !piece.row[2].isEmpty {
                            Text(piece.row[2].clear).font(.caption).foregroundStyle(Gallery.quiet)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        if let tint = piece.tint {
                            Wedge(from: 1 - piece.from * 0.86, to: 1 - piece.to * 0.86).fill(tint)
                        } else {
                            Wedge(from: 1 - piece.from * 0.86, to: 1 - piece.to * 0.86).fill(Gallery.blue.opacity(0.18))
                            Rectangle().fill(Gallery.blue).frame(width: 120 * (1 - (piece.from + piece.to) / 2 * 0.86), height: 3)
                        }
                    }
                    .frame(width: 120, height: tall(piece.row))
                }
            }
        }
        .padding(14)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }
}

/// A slice of a wedge: `from` and `to` are its widths at the top and at the
/// bottom, as shares of the full width.
struct Wedge: Shape {
    var from: CGFloat
    var to: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let a = rect.width * (1 - from) / 2, b = rect.width * (1 - to) / 2
        path.move(to: CGPoint(x: rect.minX + a, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - a, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - b, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + b, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Stages that grow: each row is [title, detail, example], drawn as a
/// taller and warmer column than the one before it.
struct RisingSteps: View {
    var rows: [[String]]

    var body: some View {
        let tints: [Color] = [Gallery.green, Color(hex: 0xC98A12), Gallery.red]
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    VStack(spacing: 6) {
                        Text((row.first ?? "").clear).font(.headline.weight(.heavy))
                        RoundedRectangle(cornerRadius: 10)
                            .fill(tints[index % tints.count])
                            .frame(height: 26 + CGFloat(index) * 34)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 3).fill(tints[index % tints.count]).frame(width: 5)
                    VStack(alignment: .leading, spacing: 3) {
                        Text((row.first ?? "").clear).font(.subheadline.weight(.heavy))
                        Text((row.count > 1 ? row[1] : "").clear).font(.subheadline)
                        if row.count > 2 {
                            Text(row[2].clear).font(.footnote).foregroundStyle(Gallery.quiet)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }
}

/// A real map with the places of a chapter marked where they are. Each row
/// is [name, latitude, longitude, kind, detail]; kind is "city", "water",
/// "peak" or "base" and only chooses the colour and the sign of the pin.
struct PlacesMap: View {
    var rows: [[String]]

    private struct Place: Identifiable {
        var id: Int
        var name: String
        var spot: CLLocationCoordinate2D
        var kind: String
        var detail: String
    }

    private var places: [Place] {
        rows.enumerated().compactMap { index, row in
            guard row.count >= 3, let lat = Double(row[1]), let lon = Double(row[2]) else { return nil }
            return Place(id: index, name: row[0], spot: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                         kind: row.count > 3 ? row[3] : "city", detail: row.count > 4 ? row[4] : "")
        }
    }

    private func tint(_ kind: String) -> Color {
        switch kind {
        case "water": Gallery.blue
        case "peak": Color(hex: 0x7A4BC2)
        case "base": Gallery.green
        default: Gallery.red
        }
    }

    private func sign(_ kind: String) -> String {
        switch kind {
        case "water": "water.waves"
        case "peak": "mountain.2.fill"
        case "base": "shield.fill"
        default: "mappin"
        }
    }

    private var region: MKCoordinateRegion {
        let all = places
        let lats = all.map(\.spot.latitude), lons = all.map(\.spot.longitude)
        guard let south = lats.min(), let north = lats.max(), let west = lons.min(), let east = lons.max() else {
            return MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 30.6, longitude: 34.9),
                                      span: MKCoordinateSpan(latitudeDelta: 3, longitudeDelta: 2))
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(latitudeDelta: (north - south) * 1.25 + 0.2, longitudeDelta: (east - west) * 1.4 + 0.3))
    }

    var body: some View {
        let places = self.places
        VStack(alignment: .leading, spacing: 10) {
            Map(initialPosition: .region(region)) {
                ForEach(places) { place in
                    Annotation(place.name, coordinate: place.spot) {
                        Image(systemName: sign(place.kind))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(tint(place.kind), in: .circle)
                            .overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .frame(height: 460)
            .clipShape(.rect(cornerRadius: 18))
            .environment(\.layoutDirection, .leftToRight)

            ForEach(places) { place in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: sign(place.kind)).font(.caption.weight(.bold)).foregroundStyle(tint(place.kind)).frame(width: 20)
                    Text(place.name.clear).font(.footnote.weight(.heavy))
                    if !place.detail.isEmpty {
                        Text(place.detail.clear).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }
}
