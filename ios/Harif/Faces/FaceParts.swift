import SwiftUI

/// The colours of a photographer's darkroom: near black, a red safe light,
/// warm paper. They are the same by day and by night.
enum Dark {
    static let room = Color(hex: 0x160B09)
    static let bench = Color(hex: 0x2A1613)
    static let light = Color(hex: 0xE5483A)
    static let paper = Color(hex: 0xF4E9D8)
    static let amber = Color(hex: 0xE9A95B)
    static let quiet = Color(hex: 0xBFA694)
    static let right = Color(hex: 0x6CBF84)
}

/// The room behind every screen of this division.
struct DarkRoom: View {
    @State private var sway = false

    var body: some View {
        ZStack {
            Dark.room
            RadialGradient(colors: [Dark.light.opacity(0.42), .clear], center: UnitPoint(x: sway ? 0.58 : 0.42, y: -0.05), startRadius: 10, endRadius: 520)
        }
        .ignoresSafeArea()
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { sway = true }
        }
    }
}

/// A print on photographic paper, with its white border.
struct Print<Content: View>: View {
    var tilt: Double = 0
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .clipShape(.rect(cornerRadius: 3))
            .padding(8)
            .background(Dark.paper, in: .rect(cornerRadius: 6))
            .shadow(color: .black.opacity(0.5), radius: 10, y: 6)
            .rotationEffect(.degrees(tilt))
    }
}

/// One man's face, square.
struct FaceTile: View {
    var person: String
    var photo: FacePack.Photo
    var tight = false

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image = FaceShelf.shared.face(person, in: photo, tight: tight) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else { Dark.bench }
            }
            .clipped()
            .accessibilityLabel("תמונת פנים")
    }
}

/// The face comes up in the developer as the finger moves over it: looking
/// closely, piece by piece, is the first exercise.
struct Developing: View {
    var person: String
    var photo: FacePack.Photo
    var done: () -> Void
    @State private var strokes: [CGPoint] = []
    @State private var out = false
    @State private var cells = Set<Int>()

    var body: some View {
        GeometryReader { box in
            ZStack {
                FaceTile(person: person, photo: photo).blur(radius: 16).saturation(0).brightness(-0.35)
                FaceTile(person: person, photo: photo)
                    .mask {
                        if out { Rectangle() } else {
                            Canvas { context, _ in
                                for point in strokes {
                                    context.fill(Path(ellipseIn: CGRect(x: point.x - 46, y: point.y - 46, width: 92, height: 92)), with: .color(.white))
                                }
                            }
                            .blur(radius: 9)
                        }
                    }
                if !out, strokes.isEmpty {
                    Label("העבר אצבע כדי לפתח", systemImage: "hand.draw.fill")
                        .font(.headline).padding(.horizontal, 16).padding(.vertical, 10)
                        .glassEffect(.regular, in: .capsule)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                guard !out else { return }
                strokes.append(drag.location)
                let column = Int(drag.location.x / max(box.size.width, 1) * 5), row = Int(drag.location.y / max(box.size.height, 1) * 5)
                if (0..<5).contains(column), (0..<5).contains(row), cells.insert(row * 5 + column).inserted { Juice.tap(.soft) }
                if cells.count >= 11 { finish() }
            })
        }
        .aspectRatio(1, contentMode: .fit)
        .task {
            guard Stagehand.demo else { return }
            try? await Task.sleep(for: .seconds(Stagehand.turned ? 1 : 60))
            finish()
        }
        .accessibilityAction(named: "להראות את כל התמונה") { finish() }
    }

    private func finish() {
        guard !out else { return }
        withAnimation(.easeOut(duration: 0.9)) { out = true }
        Juice.success()
        done()
    }
}

/// A whole photograph with a mark on each known face. Everything that is
/// measured from the left is laid out from the left, whatever the language.
struct ScenePhoto: View {
    var photo: FacePack.Photo
    /// The face to light up, by its place in the list.
    var lit: Int?
    /// What to write under a face, by its place in the list.
    var names: [Int: String] = [:]
    var marks = true
    var tapped: (Int?) -> Void = { _ in }
    @State private var zoom = 1.0
    @State private var held = 1.0
    @State private var shift = CGSize.zero
    @State private var heldShift = CGSize.zero

    var body: some View {
        GeometryReader { box in
            let size = box.size
            ZStack(alignment: .topLeading) {
                if let image = FaceShelf.shared.image(photo) { Image(uiImage: image).resizable() }
                if let lit, photo.faces.indices.contains(lit) {
                    let spot = frame(photo.faces[lit], in: size)
                    Rectangle().fill(.black.opacity(0.58))
                        .overlay {
                            Ellipse().frame(width: spot.width * 1.5, height: spot.height * 1.6)
                                .position(x: spot.midX, y: spot.midY)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                        .allowsHitTesting(false)
                }
                ForEach(photo.faces.indices, id: \.self) { index in
                    let spot = frame(photo.faces[index], in: size)
                    if photo.faces[index].p != nil {
                        if marks || lit == index {
                            Ellipse()
                                .strokeBorder(lit == index ? Dark.amber : Dark.paper.opacity(0.75), lineWidth: (lit == index ? 3 : 1.5) / zoom)
                                .frame(width: spot.width * 1.35, height: spot.height * 1.45)
                                .position(x: spot.midX, y: spot.midY)
                                .allowsHitTesting(false)
                        }
                        if let name = names[index] {
                            Text(name)
                                .font(.system(size: 12 / zoom, weight: .bold))
                                .padding(.horizontal, 6 / zoom).padding(.vertical, 2 / zoom)
                                .foregroundStyle(.black).background(Dark.amber, in: .capsule)
                                .fixedSize()
                                .position(x: spot.midX, y: min(spot.maxY + spot.height * 0.3 + 8, size.height - 8))
                                .allowsHitTesting(false)
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height)
            .contentShape(.rect)
            .onTapGesture { place in tapped(nearest(place, in: size)) }
            .scaleEffect(zoom)
            .offset(shift)
            .gesture(MagnifyGesture()
                .onChanged { zoom = min(max(held * $0.magnification, 1), 4) }
                .onEnded { _ in
                    held = zoom
                    if zoom < 1.05 { withAnimation(Gallery.land) { zoom = 1; held = 1; shift = .zero; heldShift = .zero } }
                })
            .simultaneousGesture(DragGesture(minimumDistance: 12)
                .onChanged { drag in
                    guard zoom > 1 else { return }
                    let wide = size.width * (zoom - 1) / 2, high = size.height * (zoom - 1) / 2
                    shift = CGSize(width: min(max(heldShift.width + drag.translation.width, -wide), wide),
                                   height: min(max(heldShift.height + drag.translation.height, -high), high))
                }
                .onEnded { _ in heldShift = shift }, including: zoom > 1 ? .all : .subviews)
        }
        .aspectRatio(photo.ratio, contentMode: .fit)
        .clipped()
        .environment(\.layoutDirection, .leftToRight)
    }

    private func frame(_ face: FacePack.Face, in size: CGSize) -> CGRect {
        CGRect(x: face.box.minX * size.width, y: face.box.minY * size.height, width: face.box.width * size.width, height: face.box.height * size.height)
    }

    /// The face under the finger, or the closest one within reach of it.
    private func nearest(_ place: CGPoint, in size: CGSize) -> Int? {
        photo.faces.indices.compactMap { index -> (Int, CGFloat)? in
            let spot = frame(photo.faces[index], in: size)
            let away = hypot(place.x - spot.midX, place.y - spot.midY)
            return away <= max(spot.height * 1.1, 26) ? (index, away) : nil
        }
        .min { $0.1 < $1.1 }?.0
    }
}

/// An answer to choose: paper that turns green or red once chosen.
struct FaceChoice: View {
    var text: String
    var state: Mark
    var action: () -> Void
    enum Mark { case open, right, wrong, faded }

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.headline)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 54)
                .padding(.horizontal, 10)
                .foregroundStyle(state == .right || state == .wrong ? .black : Dark.paper)
                .background(fill, in: .rect(cornerRadius: 18))
                .opacity(state == .faded ? 0.4 : 1)
        }
        .buttonStyle(.plain)
        .disabled(state != .open)
        .animation(Gallery.snap, value: state)
    }

    private var fill: Color {
        switch state {
        case .open, .faded: Dark.bench
        case .right: Dark.right
        case .wrong: Dark.light
        }
    }
}

/// What is known about a man, laid out as the back of his photograph.
struct PersonCard: View {
    var person: FacePack.Person
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var mind: Mind
    @State private var shown = 0
    @State private var note = ""

    var body: some View {
        let photos = FaceShelf.shared.photos(of: person.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !photos.isEmpty {
                    TabView(selection: $shown) {
                        ForEach(Array(photos.enumerated()), id: \.offset) { index, photo in
                            VStack(spacing: 8) {
                                Print { FaceTile(person: person.id, photo: photo) }.frame(maxHeight: 290)
                                Text([photo.year, photo.place].compactMap { $0 }.joined(separator: " · ")).font(.footnote)
                                Text("צילום: " + photo.credit).font(.caption2).foregroundStyle(Dark.quiet).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.bottom, photos.count > 1 ? 44 : 0)
                            .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .always : .never))
                    .frame(height: photos.count > 1 ? 412 : 372)
                }
                Text(person.name).font(Gallery.display(38)).minimumScaleFactor(0.6).lineLimit(2)
                Text([person.role, person.years].compactMap { $0 }.joined(separator: " · ")).font(.headline).foregroundStyle(Dark.amber)
                TellButton(person: person)
                if let story = person.story { Text(story).font(.body).lineSpacing(5) }
                ForEach(person.facts) { fact in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(fact.q).font(.caption).foregroundStyle(Dark.quiet)
                        Text(fact.t).font(.headline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).background(Dark.bench, in: .rect(cornerRadius: 16))
                }
                if let look = person.look { aid("על מה להסתכל", look, "eye.fill") }
                if let hook = person.hook { aid("חיבור לשם", hook, "link") }
                VStack(alignment: .leading, spacing: 6) {
                    Label("הסימן שלי", systemImage: "pencil").font(.caption.bold()).foregroundStyle(Dark.amber)
                    TextField("מה יזכיר לך אותו?", text: $note, axis: .vertical).onSubmit { mind.note(person.key, note) }
                }
                .padding(14).background(Dark.bench, in: .rect(cornerRadius: 16))
                if let source = person.source { Text("מקור: " + source).font(.caption2).foregroundStyle(Dark.quiet) }
            }
            .padding(20)
        }
        .foregroundStyle(Dark.paper)
        .background(Dark.room)
        .onAppear { note = mind.notes[person.key] ?? "" }
        .onDisappear { mind.note(person.key, note) }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func aid(_ title: String, _ text: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol).font(.caption.bold()).foregroundStyle(Dark.amber)
            Text(text).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
