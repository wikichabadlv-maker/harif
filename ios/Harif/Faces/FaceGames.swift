import SwiftUI

/// The games of this division. They practise; they never move the schedule.
enum FaceGame: String, CaseIterable, Identifiable {
    case keyhole, lightning, pairs, detective, behind
    var id: String { rawValue }

    var title: String {
        switch self {
        case .keyhole: "חור המנעול"
        case .lightning: "זה הוא?"
        case .pairs: "זיכרון"
        case .detective: "הבלש"
        case .behind: "מאחורי הרבי"
        }
    }

    var line: String {
        switch self {
        case .keyhole: "רואים קצת מהפנים, והחור נפתח לאט. מי שמזהה מוקדם מרוויח יותר"
        case .lightning: "דקה אחת. שם, תמונה, והחלקה: כן או לא"
        case .pairs: "לוח הפוך: לכל תמונה יש שם שמחכה לה"
        case .detective: "רמז אחר רמז. כל רמז נוסף עולה נקודות"
        case .behind: "תצלום אמיתי, וצריך לומר מי כל אחד מהעומדים בו"
        }
    }

    var symbol: String {
        switch self {
        case .keyhole: "key.fill"
        case .lightning: "bolt.fill"
        case .pairs: "square.grid.2x2.fill"
        case .detective: "magnifyingglass"
        case .behind: "person.3.fill"
        }
    }

    /// How many known people the game needs to be a game.
    var least: Int { self == .behind ? 2 : 4 }
}

struct FaceGameView: View {
    var game: FaceGame
    var people: [FacePack.Person]
    @Environment(\.dismiss) private var dismiss
    @State private var score = 0
    @State private var over = false
    @State private var round = 0

    private var bestKey: String { "faces.best.\(game.rawValue)" }

    var body: some View {
        ZStack {
            DarkRoom()
            VStack(spacing: 14) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass).accessibilityLabel("סגירה")
                    Text(game.title).font(Gallery.serif(22))
                    Spacer()
                    Text("\(score)").font(Gallery.display(32)).foregroundStyle(Dark.amber).contentTransition(.numericText())
                }
                if over { ending } else {
                    Group {
                        switch game {
                        case .keyhole: Keyhole(people: people, score: $score, over: $over)
                        case .lightning: Lightning(people: people, score: $score, over: $over)
                        case .pairs: PairsBoard(people: people, score: $score, over: $over)
                        case .detective: Detective(people: people, score: $score, over: $over)
                        case .behind: BehindGame(people: people, score: $score, over: $over)
                        }
                    }
                    .id(round)
                }
            }
            .padding(.horizontal, 18).padding(.top, 8)
        }
        .foregroundStyle(Dark.paper)
        .preferredColorScheme(.dark)
        .onChange(of: over) {
            guard over else { return }
            Sound.play(.cheer)
            if score > UserDefaults.standard.integer(forKey: bestKey) { UserDefaults.standard.set(score, forKey: bestKey) }
        }
    }

    private var ending: some View {
        VStack(spacing: 16) {
            Spacer()
            CountUp(value: score, font: Gallery.display(110))
            Text("השיא שלך: \(UserDefaults.standard.integer(forKey: bestKey))").font(.headline).foregroundStyle(Dark.amber)
            Spacer()
            Button { score = 0; round += 1; over = false } label: { Text("עוד סיבוב").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                .prominent(Dark.light)
            Button("סיום") { dismiss() }.buttonStyle(.glass).padding(.bottom, 20)
        }
    }
}

/// Part of a face through a keyhole that opens slowly.
private struct Keyhole: View {
    var people: [FacePack.Person]
    @Binding var score: Int
    @Binding var over: Bool
    @State private var order: [FacePack.Person] = []
    @State private var at = 0
    @State private var photo: FacePack.Photo?
    @State private var options: [FacePack.Person] = []
    @State private var start = Date.now
    @State private var spot = UnitPoint.center
    @State private var chosen: String?
    private let length = 11.0

    var body: some View {
        VStack(spacing: 18) {
            Text("\(min(at + 1, max(order.count, 1))) מתוך \(order.count)").font(.footnote).foregroundStyle(Dark.quiet)
            if order.indices.contains(at), let photo {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: chosen != nil)) { clock in
                    let share = chosen != nil ? 1 : min(1, max(0, clock.date.timeIntervalSince(start) / length))
                    FaceTile(person: order[at].id, photo: photo, tight: true)
                        .mask {
                            GeometryReader { box in
                                let side = box.size.width * (0.17 + 1.9 * pow(share, 1.7))
                                Circle().frame(width: side, height: side)
                                    .position(x: box.size.width * spot.x, y: box.size.height * spot.y)
                            }
                            .environment(\.layoutDirection, .leftToRight)
                        }
                        .background(.black)
                        .clipShape(.rect(cornerRadius: 24))
                        .overlay(alignment: .bottom) {
                            GeometryReader { box in Capsule().fill(Dark.amber).frame(width: box.size.width * (1 - share), height: 5) }.frame(height: 5).padding(12)
                        }
                }
                .frame(maxWidth: 340)
            }
            Spacer(minLength: 0)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(options) { option in
                    FaceChoice(text: option.name, state: mark(option.id)) { choose(option.id) }
                }
            }
            .padding(.bottom, 24)
        }
        .onAppear { if order.isEmpty { order = Array(people.shuffled().prefix(8)); deal() } }
    }

    private func mark(_ id: String) -> FaceChoice.Mark {
        guard let chosen else { return .open }
        return id == order[at].id ? .right : (id == chosen ? .wrong : .faded)
    }

    private func deal() {
        let person = order[at]
        photo = FaceShelf.shared.photos(of: person.id).randomElement()
        options = (FaceShelf.shared.lures(for: person.id, among: people.map(\.id)) + [person]).shuffled()
        spot = [UnitPoint(x: 0.36, y: 0.42), UnitPoint(x: 0.64, y: 0.42), UnitPoint(x: 0.5, y: 0.66), UnitPoint(x: 0.5, y: 0.52)].randomElement() ?? .center
        chosen = nil
        start = .now
    }

    private func choose(_ id: String) {
        let gone = Date.now.timeIntervalSince(start)
        let ok = id == order[at].id
        withAnimation(Gallery.land) {
            chosen = id
            if ok { score += max(10, Int(100 * (1 - gone / length))) }
        }
        feel(ok)
        Task {
            try? await Task.sleep(for: .seconds(ok ? 1.1 : 2.2))
            if at + 1 < order.count { withAnimation(Gallery.snap) { at += 1; deal() } } else { withAnimation { over = true } }
        }
    }
}

/// A minute of yes and no.
private struct Lightning: View {
    var people: [FacePack.Person]
    @Binding var score: Int
    @Binding var over: Bool
    @State private var shown: (face: FacePack.Person, photo: FacePack.Photo, name: FacePack.Person)?
    @State private var ends = Date.now.addingTimeInterval(60)
    @State private var drag = CGSize.zero
    @State private var said: String?
    @State private var chain = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text(timerInterval: Date.now...max(ends, .now), countsDown: true).monospacedDigit().font(.headline)
                Spacer()
                if chain > 2 { Text("רצף \(chain)").font(.headline).foregroundStyle(Dark.amber) }
            }
            if let shown {
                Text(shown.name.name).font(Gallery.display(34)).minimumScaleFactor(0.5).lineLimit(2).multilineTextAlignment(.center).frame(height: 84)
                Print(tilt: drag.width / 22) { FaceTile(person: shown.face.id, photo: shown.photo) }
                    .frame(maxWidth: 300)
                    .overlay {
                        if abs(drag.width) > 30 {
                            Text(drag.width > 0 ? "כן" : "לא").font(Gallery.display(60)).foregroundStyle(drag.width > 0 ? Dark.right : Dark.light)
                        }
                    }
                    .offset(x: screen(drag.width), y: drag.height / 5)
                    .gesture(DragGesture().onChanged { drag = $0.translation }.onEnded { end in
                        if abs(end.translation.width) > 90 { answer(end.translation.width > 0) } else { withAnimation(Gallery.land) { drag = .zero } }
                    })
                Text(said ?? " ").font(.headline).foregroundStyle(Dark.amber)
            }
            Spacer(minLength: 0)
            // Yes stands on the right, the side a yes is swiped to.
            HStack(spacing: 12) {
                FaceChoice(text: "לא", state: .open) { answer(false) }
                FaceChoice(text: "כן", state: .open) { answer(true) }
            }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.bottom, 24)
        }
        .onAppear { deal() }
        .task {
            try? await Task.sleep(for: .seconds(60))
            if !Task.isCancelled { withAnimation { over = true } }
        }
    }

    /// A drag is measured on the glass; an offset follows the language.
    private func screen(_ x: CGFloat) -> CGFloat { -x }

    private func deal() {
        guard let face = people.filter({ $0 != shown?.face }).randomElement(), let photo = FaceShelf.shared.photos(of: face.id).randomElement() else { return }
        let other = FaceShelf.shared.lures(for: face.id, count: 1, among: people.map(\.id)).first
        shown = (face, photo, Bool.random() ? face : (other ?? face))
        drag = .zero
    }

    private func answer(_ yes: Bool) {
        guard let shown, !over else { return }
        let ok = yes == (shown.face == shown.name)
        feel(ok)
        chain = ok ? chain + 1 : 0
        said = ok ? nil : "זה היה \(shown.face.short)"
        withAnimation(Gallery.snap) { score += ok ? 10 + min(chain, 5) * 2 : 0; deal() }
    }
}

/// Six faces and six names, face down.
private struct PairsBoard: View {
    var people: [FacePack.Person]
    @Binding var score: Int
    @Binding var over: Bool

    private struct Card: Identifiable {
        var id: Int
        var person: FacePack.Person
        /// Nothing here means that the card carries the name.
        var photo: FacePack.Photo?
    }

    @State private var cards: [Card] = []
    @State private var open: [Int] = []
    @State private var gone = Set<Int>()
    @State private var turns = 0

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(cards) { card in
                    let up = open.contains(card.id) || gone.contains(card.id)
                    Button { turn(card) } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14).fill(up ? Dark.paper : Dark.bench)
                            if up {
                                Group {
                                    if let photo = card.photo { FaceTile(person: card.person.id, photo: photo).clipShape(.rect(cornerRadius: 10)).padding(6) } else {
                                        Text(card.person.name).font(.subheadline.bold()).foregroundStyle(.black).multilineTextAlignment(.center).minimumScaleFactor(0.6).padding(6)
                                    }
                                }
                                .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                            } else {
                                Image(systemName: "camera.aperture").font(.title).foregroundStyle(Dark.light.opacity(0.7))
                            }
                        }
                        .aspectRatio(0.88, contentMode: .fit)
                        .rotation3DEffect(.degrees(up ? 180 : 0), axis: (0, 1, 0))
                        .opacity(gone.contains(card.id) ? 0.55 : 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(up ? card.person.name : "קלף הפוך")
                }
            }
            Text("\(turns) מהלכים").font(.footnote).foregroundStyle(Dark.quiet)
            Spacer(minLength: 0)
        }
        .onAppear {
            guard cards.isEmpty else { return }
            let chosen = people.shuffled().prefix(6)
            let faces = chosen.map { ($0, FaceShelf.shared.photos(of: $0.id).randomElement()) }
            let names = chosen.map { ($0, FacePack.Photo?.none) }
            cards = (faces + names).shuffled().enumerated().map { Card(id: $0.offset, person: $0.element.0, photo: $0.element.1) }
        }
    }

    private func turn(_ card: Card) {
        guard open.count < 2, !open.contains(card.id), !gone.contains(card.id) else { return }
        Juice.tap()
        withAnimation(Gallery.land) { open.append(card.id) }
        guard open.count == 2 else { return }
        turns += 1
        let pair = open.map { cards[$0] }
        let match = pair[0].person == pair[1].person
        Task {
            try? await Task.sleep(for: .milliseconds(match ? 500 : 1100))
            if match { feel(true) }
            withAnimation(Gallery.land) {
                if match { gone.formUnion(open); score += max(20, 60 - turns * 2) }
                open = []
            }
            if gone.count == cards.count {
                try? await Task.sleep(for: .milliseconds(700))
                withAnimation { over = true }
            }
        }
    }
}

/// A man is described, clue after clue, and the line-up grows thinner.
private struct Detective: View {
    var people: [FacePack.Person]
    @Binding var score: Int
    @Binding var over: Bool
    @State private var cases: [FacePack.Person] = []
    @State private var at = 0
    @State private var line: [(FacePack.Person, FacePack.Photo)] = []
    @State private var clues: [String] = []
    @State private var open = 1
    @State private var out = Set<String>()
    @State private var solved = false

    var body: some View {
        VStack(spacing: 12) {
            Text("תיק \(min(at + 1, max(cases.count, 1))) מתוך \(cases.count)").font(.footnote).foregroundStyle(Dark.quiet)
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(clues.prefix(open).enumerated()), id: \.offset) { index, clue in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1)").font(Gallery.serif(20)).foregroundStyle(Dark.light)
                            Text(clue).font(.subheadline)
                            Spacer(minLength: 0)
                        }
                        .padding(12).background(Dark.bench, in: .rect(cornerRadius: 14))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
            .frame(maxHeight: 230)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(line, id: \.0.id) { person, photo in
                    Button { accuse(person) } label: {
                        VStack(spacing: 3) {
                            Print { FaceTile(person: person.id, photo: photo) }
                                .overlay { if solved, person == cases[at] { RoundedRectangle(cornerRadius: 8).strokeBorder(Dark.right, lineWidth: 5) } }
                            Text(solved || out.contains(person.id) ? person.short : " ").font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .opacity(out.contains(person.id) ? 0.3 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(solved || out.contains(person.id))
                }
            }
            Spacer(minLength: 0)
            if solved {
                Button { step() } label: { Text(at + 1 < cases.count ? "לתיק הבא" : "סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                    .prominent(Dark.light).padding(.bottom, 14)
            } else {
                Button("עוד רמז") { withAnimation(Gallery.land) { open += 1 } }.buttonStyle(.glass).disabled(open >= clues.count).padding(.bottom, 14)
            }
        }
        .onAppear {
            guard cases.isEmpty else { return }
            cases = Array(people.filter { clueList($0).count >= 2 }.shuffled().prefix(5))
            if cases.isEmpty { over = true } else { deal() }
        }
    }

    private func clueList(_ person: FacePack.Person) -> [String] {
        // From the far to the near: what he was comes last.
        person.facts.compactMap(\.clue) + [person.look.map { "בתמונה: " + $0 }].compactMap { $0 } + ["התפקיד: " + person.role]
    }

    private func deal() {
        let person = cases[at]
        clues = clueList(person)
        open = 1
        out = []
        solved = false
        line = (FaceShelf.shared.lures(for: person.id, count: 5, among: people.map(\.id)) + [person]).shuffled()
            .compactMap { one in FaceShelf.shared.photos(of: one.id).randomElement().map { (one, $0) } }
    }

    private func accuse(_ person: FacePack.Person) {
        let ok = person == cases[at]
        feel(ok)
        withAnimation(Gallery.land) {
            if ok {
                solved = true
                score += max(10, 100 - (open - 1) * 20 - out.count * 25)
                open = clues.count
            } else { out.insert(person.id) }
        }
    }

    private func step() {
        if at + 1 < cases.count { withAnimation(Gallery.land) { at += 1; deal() } } else { withAnimation { over = true } }
    }
}

/// The heart of the matter: real photographs, and a name for each man who
/// stands in them. One slip and his name is told; a clean row is worth more.
private struct BehindGame: View {
    var people: [FacePack.Person]
    @Binding var score: Int
    @Binding var over: Bool
    @State private var scenes: [FacePack.Photo] = []
    @State private var at = 0
    @State private var lit: Int?
    @State private var names: [Int: String] = [:]
    @State private var slips = 0
    @State private var ready = false

    var body: some View {
        VStack(spacing: 14) {
            if scenes.indices.contains(at) {
                let photo = scenes[at]
                Text([photo.year, photo.place].compactMap { $0 }.joined(separator: " · ")).font(.footnote).foregroundStyle(Dark.quiet)
                ScenePhoto(photo: photo, lit: lit, names: names) { index in
                    guard let index, names[index] == nil, photo.faces[index].p != nil else { return }
                    Juice.tap()
                    withAnimation(Gallery.snap) { lit = index }
                }
                .clipShape(.rect(cornerRadius: 10))
                if complete(photo) {
                    Text(photo.caption ?? "").font(.subheadline).multilineTextAlignment(.center)
                    Text("צילום: " + photo.credit).font(.caption2).foregroundStyle(Dark.quiet)
                    Spacer(minLength: 0)
                    Button { step() } label: { Text("הלאה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }.prominent(Dark.light).padding(.bottom, 14)
                } else if let lit {
                    Spacer(minLength: 0)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                        ForEach(choices(photo), id: \.id) { person in
                            FaceChoice(text: person.name, state: .open) { say(person, for: lit, in: photo) }
                        }
                    }
                    .padding(.bottom, 20)
                } else {
                    Text("גע בפנים של מישהו ואמור מי הוא").font(.headline)
                    Spacer(minLength: 0)
                }
            }
        }
        .onAppear {
            guard !ready else { return }
            ready = true
            let known = Set(people.map(\.id))
            scenes = Array((FaceShelf.shared.pack?.photos ?? []).filter { photo in
                photo.isScene && photo.faces.contains { $0.p.map(known.contains) ?? false }
            }.shuffled().prefix(4))
            if scenes.isEmpty { over = true }
        }
    }

    private func complete(_ photo: FacePack.Photo) -> Bool { photo.faces.indices.allSatisfy { photo.faces[$0].p == nil || names[$0] != nil } }

    /// The names still without a face in this photograph, and never fewer than four to choose from.
    private func choices(_ photo: FacePack.Photo) -> [FacePack.Person] {
        let left = photo.faces.indices.filter { names[$0] == nil }.compactMap { photo.faces[$0].p }.compactMap(FaceShelf.shared.person)
        guard left.count < 4, let first = left.first else { return left.sorted { $0.name < $1.name } }
        let here = Set(photo.faces.compactMap(\.p))
        let extra = (FaceShelf.shared.pack?.halls.first { $0.people.contains(first.id) }?.people ?? []).filter { !here.contains($0) }.compactMap(FaceShelf.shared.person)
        return (left + extra.prefix(4 - left.count)).sorted { $0.name < $1.name }
    }

    private func say(_ person: FacePack.Person, for index: Int, in photo: FacePack.Photo) {
        let ok = photo.faces[index].p == person.id
        feel(ok)
        if !ok { slips += 1 }
        withAnimation(Gallery.land) {
            names[index] = photo.faces[index].p.flatMap(FaceShelf.shared.person)?.short ?? ""
            if ok { score += 25 }
            lit = nil
            if complete(photo), slips == 0 { score += 50 }
        }
    }

    private func step() {
        if at + 1 < scenes.count { withAnimation(Gallery.land) { at += 1; names = [:]; lit = nil; slips = 0 } } else { withAnimation { over = true } }
    }
}
