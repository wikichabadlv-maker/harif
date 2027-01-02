import SwiftUI
import UniformTypeIdentifiers

/// The division of faces: halls of people who stood together, a daily
/// return, the games, and the album of everyone already known.
struct FacesView: View {
    var close: (() -> Void)?
    @EnvironmentObject private var mind: Mind
    @ObservedObject private var shelf = FaceShelf.shared
    @State private var plan: FacePlan?
    @State private var game: FaceGame?
    @State private var card: FacePack.Person?
    @State private var scene: FacePack.Photo?
    @State private var choosing = false
    @State private var trouble: String?

    var body: some View {
        ZStack {
            DarkRoom()
            if let pack = shelf.pack { hall(pack) } else { gate }
        }
        .overlay(alignment: .topLeading) {
            if let close {
                Button(action: close) { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                    .padding(.horizontal, 16).padding(.top, 8).accessibilityLabel("סגירה")
            }
        }
        .foregroundStyle(Dark.paper)
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $plan) { plan in FaceRound(plan: plan).tracked("faces", plan.title) }
        .fullScreenCover(item: $game) { game in FaceGameView(game: game, people: known).tracked("faces-game", game.rawValue) }
        .sheet(item: $card) { PersonCard(person: $0) }
        .sheet(item: $scene) { SceneSheet(photo: $0) }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [UTType("app.harif.faces") ?? .data, .data]) { result in
            do {
                try shelf.bring(try result.get())
                trouble = nil
                Sound.play(.build)
                Juice.success()
            } catch { trouble = error.localizedDescription }
        }
        .onAppear(perform: stage)
    }

    private var known: [FacePack.Person] { (shelf.pack?.people ?? []).filter { mind.knows($0) && !shelf.photos(of: $0.id).isEmpty } }

    /// Before the file was brought in.
    private var gate: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("פנים").font(Gallery.display(76)).padding(.top, 70)
                Text("לדעת מי עומד שם.").font(Gallery.serif(28)).foregroundStyle(Dark.amber)
                Text("התמונות לא נמצאות בתוך האפליקציה, כי הן שייכות לאחרים ומראות אנשים אמיתיים. הן מגיעות בקובץ אחד, ונשארות רק בטלפון שלך.")
                    .font(.body).lineSpacing(5)
                step(1, "שומרים את הקובץ faces.safrafaces באפליקציית הקבצים.")
                step(2, "בוחרים אותו כאן, פעם אחת.")
                step(3, "קובץ חדש יותר מחליף את הקודם. מה שלמדת נשאר.")
                Button { choosing = true } label: { Text("לבחור את הקובץ").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
                    .prominent(Dark.light)
                if let trouble { Text(trouble).font(.subheadline.bold()).foregroundStyle(Dark.amber) }
            }
            .padding(24)
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)").font(Gallery.serif(22)).foregroundStyle(Dark.light)
            Text(text)
        }
    }

    private func hall(_ pack: FacePack) -> some View {
        let due = mind.dueFaces(pack).count
        let known = self.known
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                FaceFan(people: fan(pack)).frame(height: 230).padding(.top, 58)
                VStack(alignment: .leading, spacing: 4) {
                    Text("פנים").font(Gallery.display(64))
                    Text("\(known.count) מתוך \(pack.people.count) אנשים כבר מוכרים לך").font(.headline).foregroundStyle(Dark.amber)
                }
                .padding(.horizontal, 20)

                Button { plan = due > 0 ? FacePlanner.review(shelf, mind) : next(pack) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(due > 0 ? "\(due) פנים לחזק" : "להכיר ארבעה חדשים").font(Gallery.serif(25))
                            Text(due > 0 ? "לפני שהם נשכחים" : "כ־8 דקות").font(.subheadline).opacity(0.85)
                        }
                        Spacer()
                        Image(systemName: "play.fill").font(.title2)
                    }
                    .padding(20).frame(maxWidth: .infinity)
                    .foregroundStyle(.white).background(Dark.light, in: .rect(cornerRadius: 26))
                }
                .buttonStyle(.plain)
                .disabled(due == 0 && next(pack) == nil)
                .padding(.horizontal, 16)

                title("האולמות", "כל אולם הוא קבוצה של אנשים ששייכים יחד")
                ForEach(pack.halls) { hall in hallCard(hall) }

                title("משחקים", known.count < 4 ? "נפתחים אחרי ארבעת האנשים הראשונים" : "עם מי שכבר הכרת")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(FaceGame.allCases) { game in
                            Button { self.game = game } label: { gameCard(game) }
                                .buttonStyle(.plain)
                                .disabled(known.count < game.least || (game == .behind && scenes(known).isEmpty))
                        }
                    }
                    .padding(.horizontal, 16)
                }
                if known.count >= 4 {
                    Button { plan = FacePlanner.mix(shelf, mind) } label: { Label("סיבוב מעורב, בלי לשנות את לוח החזרות", systemImage: "shuffle").frame(maxWidth: .infinity).padding(.vertical, 4) }
                        .buttonStyle(.glass).padding(.horizontal, 16)
                }

                let open = pack.photos.filter(\.isScene)
                if !open.isEmpty {
                    title("תמונות לחקור", "גע בפנים כדי לדעת מי זה")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(open) { photo in
                                Button { scene = photo } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Print { Color.clear.frame(width: 230, height: 150).overlay { if let image = shelf.image(photo) { Image(uiImage: image).resizable().scaledToFill() } }.clipped() }
                                        Text(photo.caption ?? "").font(.caption).lineLimit(2).frame(width: 240, alignment: .leading)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 8)
                    }
                }

                if !known.isEmpty {
                    title("האלבום שלי", "ככל שהזיכרון חזק יותר, התמונה צבעונית יותר")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 12)], spacing: 14) {
                        ForEach(known) { person in
                            if let photo = shelf.photos(of: person.id).first {
                                Button { card = person } label: {
                                    VStack(spacing: 4) {
                                        Print { FaceTile(person: person.id, photo: photo).saturation(mind.strength(person.key)) }
                                        Text(person.short).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                Button("להחליף את קובץ התמונות") { choosing = true }.font(.footnote).foregroundStyle(Dark.quiet).padding(.horizontal, 20)
                if let trouble { Text(trouble).font(.footnote).foregroundStyle(Dark.amber).padding(.horizontal, 20) }
            }
            .padding(.bottom, 60)
        }
    }

    private func title(_ text: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text).font(Gallery.serif(25))
            Text(detail).font(.footnote).foregroundStyle(Dark.quiet)
        }
        .padding(.horizontal, 20).padding(.top, 8)
    }

    private func hallCard(_ hall: FacePack.Hall) -> some View {
        let people = hall.people.compactMap(shelf.person)
        let met = people.filter(mind.knows)
        let fresh = mind.freshFaces(in: hall, shelf)
        return VStack(alignment: .leading, spacing: 10) {
            Text(hall.title).font(Gallery.serif(23))
            Text(hall.ask).font(.subheadline.bold()).foregroundStyle(Dark.amber)
            Text(hall.intro).font(.subheadline).foregroundStyle(Dark.quiet).lineSpacing(3)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(people) { person in
                        let knows = mind.knows(person)
                        Button { card = person } label: {
                            Group {
                                if let photo = shelf.photos(of: person.id).first { FaceTile(person: person.id, photo: photo).blur(radius: knows ? 0 : 7).saturation(knows ? 1 : 0) } else { Dark.bench }
                            }
                            .frame(width: 54, height: 54).clipShape(.circle)
                            .overlay { Circle().strokeBorder(knows ? Dark.amber : Dark.quiet.opacity(0.3), lineWidth: 2) }
                        }
                        .buttonStyle(.plain).disabled(!knows)
                        .accessibilityLabel(knows ? person.name : "עוד לא הכרת")
                    }
                }
            }
            HStack {
                Text("\(met.count) מתוך \(people.count)").font(.footnote.bold())
                Spacer()
                if met.count >= 2 { Button("לתרגל") { plan = FacePlanner.mix(shelf, mind, hall: hall) }.buttonStyle(.glass) }
                if !fresh.isEmpty { Button(met.isEmpty ? "להיכנס" : "להמשיך") { plan = FacePlanner.lesson(hall, shelf, mind) }.prominent(Dark.light) }
            }
        }
        .padding(18)
        .background(Dark.bench.opacity(0.9), in: .rect(cornerRadius: 26))
        .padding(.horizontal, 16)
    }

    private func gameCard(_ game: FaceGame) -> some View {
        let open = known.count >= game.least && (game != .behind || !scenes(known).isEmpty)
        return VStack(alignment: .leading, spacing: 8) {
            Image(systemName: game.symbol).font(.system(size: 34)).foregroundStyle(Dark.amber)
            Spacer(minLength: 0)
            Text(game.title).font(Gallery.serif(21))
            Text(game.line).font(.caption).foregroundStyle(Dark.quiet).lineLimit(4).multilineTextAlignment(.leading)
        }
        .padding(16).frame(width: 176, height: 196, alignment: .leading)
        .background(Dark.bench, in: .rect(cornerRadius: 24))
        .opacity(open ? 1 : 0.45)
    }

    private func scenes(_ people: [FacePack.Person]) -> [FacePack.Photo] {
        let ids = Set(people.map(\.id))
        return (shelf.pack?.photos ?? []).filter { photo in photo.isScene && photo.faces.contains { $0.p.map(ids.contains) ?? false } }
    }

    private func next(_ pack: FacePack) -> FacePlan? {
        pack.halls.first { !mind.freshFaces(in: $0, shelf).isEmpty }.map { FacePlanner.lesson($0, shelf, mind) }
    }

    /// Five prints for the top of the page: those who wait to be met, else old friends.
    private func fan(_ pack: FacePack) -> [FacePack.Person] {
        let new = pack.halls.flatMap { mind.freshFaces(in: $0, shelf) }
        return Array((new + known).prefix(5))
    }

    /// Photograph hooks for the build machine.
    private func stage() {
        guard Stagehand.screen == "faces", Stagehand.demo, let pack = shelf.pack, plan == nil, game == nil else { return }
        let people = pack.people
        if Stagehand.stage > 0 { for person in people { mind.answer(person.key, correct: true, latency: 2, probe: .recognize, at: .now.addingTimeInterval(-9 * 86_400)) } }
        func show(_ task: FaceTask) { plan = FacePlan(title: "", tasks: [task], practice: true) }
        let one = people[0], photo = shelf.photos(of: one.id)[0]
        switch Stagehand.stage {
        case 1: show(.meet(one))
        case 2: show(.name(one, photo))
        case 3: show(.pick(one))
        case 4: show(.write(one, photo))
        case 5: if let fact = one.facts.first { show(.fact(one, fact, photo)) }
        case 6: show(.join(Array(people.prefix(4))))
        case 7: if let wide = pack.photos.first(where: \.isScene) { show(.find(wide, Array(wide.faces.compactMap(\.p).prefix(3)))) }
        case 8: if let wide = pack.photos.first(where: \.isScene) { show(.who(wide, 1)) }
        case 9: show(.same(one, photo, people[1], shelf.photos(of: people[1].id)[0]))
        case 11...15: game = FaceGame.allCases[Stagehand.stage - 11]
        case 16: card = one
        default: break
        }
    }
}

/// Prints fanned out on the bench; they spread when the page opens.
private struct FaceFan: View {
    var people: [FacePack.Person]
    @State private var spread = false

    var body: some View {
        ZStack {
            ForEach(Array(people.enumerated()), id: \.element.id) { index, person in
                let place = Double(index) - Double(people.count - 1) / 2
                if let photo = FaceShelf.shared.photos(of: person.id).first {
                    Print { FaceTile(person: person.id, photo: photo).saturation(0.15) }
                        .frame(width: 142)
                        .rotationEffect(.degrees(spread ? place * 9 : 0), anchor: .bottom)
                        .offset(x: spread ? place * 56 : 0, y: spread ? abs(place) * 12 : 40)
                        .zIndex(-abs(place))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.spring(response: 0.8, dampingFraction: 0.68)) { spread = true }
        }
    }
}

/// A photograph to walk around in: every touch tells a name.
struct SceneSheet: View {
    var photo: FacePack.Photo
    @State private var names: [Int: String] = [:]
    @State private var lit: Int?
    @State private var card: FacePack.Person?

    var body: some View {
        VStack(spacing: 14) {
            ScenePhoto(photo: photo, lit: lit, names: names) { index in
                guard let index, let id = photo.faces[index].p, let person = FaceShelf.shared.person(id) else { return }
                Juice.tap()
                withAnimation(Gallery.snap) { names = [index: person.short]; lit = index }
            }
            if let lit, let id = photo.faces[lit].p, let person = FaceShelf.shared.person(id) {
                Text(person.name).font(Gallery.serif(28))
                Text(person.role).font(.headline).foregroundStyle(Dark.amber)
                Button("עוד עליו") { card = person }.buttonStyle(.glass)
            } else { Text("גע בפנים של מישהו").font(.headline) }
            Spacer()
            Text(photo.caption ?? "").font(.subheadline).multilineTextAlignment(.center)
            Text([photo.year, photo.place, "צילום: " + photo.credit].compactMap { $0 }.joined(separator: " · ")).font(.caption2).foregroundStyle(Dark.quiet)
        }
        .padding(.top, 30).padding(.bottom, 20).padding(.horizontal, 12)
        .foregroundStyle(Dark.paper)
        .presentationBackground(Dark.room)
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .sheet(item: $card) { PersonCard(person: $0) }
    }
}

/// The way in, from the home screen and from the library.
struct FacesBanner: View {
    @EnvironmentObject private var mind: Mind
    @ObservedObject private var shelf = FaceShelf.shared

    var body: some View {
        let due = mind.dueFaces(shelf.pack).count
        let met = (shelf.pack?.people ?? []).filter(mind.knows).count
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("פנים").font(.caption.weight(.heavy)).foregroundStyle(Dark.amber)
                Text("מי עומד שם?").font(Gallery.serif(26))
                Text(shelf.pack == nil ? "חסידים ואישים, ממתין לקובץ התמונות" : (due > 0 ? "\(due) פנים לחזק" : "\(met) מתוך \(shelf.pack?.people.count ?? 0) מוכרים לך"))
                    .font(.subheadline).opacity(0.9)
            }
            Spacer(minLength: 0)
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Print { ZStack { Dark.bench; Image(systemName: "person.fill").font(.system(size: 34)).foregroundStyle(Dark.quiet.opacity(0.7)) }.frame(width: 58, height: 66) }
                        .rotationEffect(.degrees(Double(index - 1) * 12), anchor: .bottom)
                        .offset(x: Double(index - 1) * 20)
                }
            }
            .frame(width: 120)
        }
        .foregroundStyle(Dark.paper)
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 150)
        .background {
            ZStack {
                Dark.room
                RadialGradient(colors: [Dark.light.opacity(0.6), .clear], center: .topLeading, startRadius: 5, endRadius: 330)
            }
        }
        .clipShape(.rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}
