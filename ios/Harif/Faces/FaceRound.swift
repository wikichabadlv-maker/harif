import SwiftUI

/// One thing to do in a sitting with faces.
enum FaceTask {
    /// A first meeting: the face is developed, then the man is told about.
    case meet(FacePack.Person)
    /// A face, and four names.
    case name(FacePack.Person, FacePack.Photo)
    /// A name, and four faces.
    case pick(FacePack.Person)
    /// A face, and no help: the name is written.
    case write(FacePack.Person, FacePack.Photo)
    /// Something about the man, asked over his face and without his name.
    case fact(FacePack.Person, FacePack.Fact, FacePack.Photo)
    /// Four faces and four names to join.
    case join([FacePack.Person])
    /// A whole photograph: find each of these men in it.
    case find(FacePack.Photo, [String])
    /// A whole photograph: who is the one lit up?
    case who(FacePack.Photo, Int)
    /// Is this the same man in two photographs?
    case same(FacePack.Person, FacePack.Photo, FacePack.Person, FacePack.Photo)

    /// Only what was met in this sitting or before it is asked.
    var title: String {
        switch self {
        case .meet: "להכיר"
        case .name: "מי זה?"
        case .pick: "מצא אותו"
        case .write: "בלי רמזים"
        case .fact: "מה אתה זוכר עליו?"
        case .join: "לחבר פנים לשם"
        case .find: "מי עומד איפה?"
        case .who: "מי זה כאן?"
        case .same: "אותו אדם?"
        }
    }
}

struct FacePlan: Identifiable {
    let id = UUID()
    var title: String
    var tasks: [FaceTask]
    /// Practice for its own sake leaves the schedule alone.
    var practice = false
}

/// Puts sittings together. The order follows what is known about learning
/// faces: few at a time, several photographs of each man so that the man is
/// learned and not the picture, and those who look alike side by side.
@MainActor
enum FacePlanner {
    static func lesson(_ hall: FacePack.Hall, _ shelf: FaceShelf, _ mind: Mind, size: Int = 4) -> FacePlan {
        let new = Array(mind.freshFaces(in: hall, shelf).prefix(size))
        var tasks: [FaceTask] = []
        for (index, person) in new.enumerated() {
            tasks.append(.meet(person))
            tasks.append(.name(person, other(person, shelf, turn: 0)))
            // The one before comes back while the new one is still fresh.
            if index > 0 { tasks.append(.pick(new[index - 1])) }
        }
        if new.count >= 3 { tasks.append(.join(new)) }
        for person in new.shuffled() {
            if let fact = person.facts.first(where: { !($0.lures ?? []).isEmpty }) { tasks.append(.fact(person, fact, other(person, shelf, turn: 1))) }
        }
        tasks += scenes(hall, shelf, mind, also: Set(new.map(\.id)), limit: 1)
        for person in new.shuffled() { tasks.append(.write(person, other(person, shelf, turn: 2))) }
        return FacePlan(title: hall.title, tasks: tasks)
    }

    static func review(_ shelf: FaceShelf, _ mind: Mind, limit: Int = 14) -> FacePlan {
        let due = Array(mind.dueFaces(shelf.pack).prefix(limit))
        var tasks = due.flatMap { ask($0, shelf, mind) }
        if due.count >= 4 { tasks.insert(.join(Array(due.shuffled().prefix(4))), at: min(3, tasks.count)) }
        return FacePlan(title: "חזרה", tasks: tasks)
    }

    /// A mixed round over what is already known, the weakest first.
    static func mix(_ shelf: FaceShelf, _ mind: Mind, hall: FacePack.Hall? = nil) -> FacePlan {
        let people = (hall?.people.compactMap(shelf.person) ?? shelf.pack?.people ?? []).filter { mind.knows($0) && !shelf.photos(of: $0.id).isEmpty }
            .sorted { mind.strength($0.key) < mind.strength($1.key) }
        var tasks: [FaceTask] = people.prefix(8).shuffled().flatMap { ask($0, shelf, mind) }
        for person in people.shuffled().prefix(2) {
            if let task = same(person, shelf) { tasks.append(task) }
        }
        for hall in hall.map({ [$0] }) ?? shelf.pack?.halls ?? [] { tasks += scenes(hall, shelf, mind, also: [], limit: 1) }
        return FacePlan(title: "ערבוב", tasks: Array(tasks.prefix(16)), practice: true)
    }

    /// One man asked on the rung he has reached, and now and then a fact with him.
    private static func ask(_ person: FacePack.Person, _ shelf: FaceShelf, _ mind: Mind) -> [FaceTask] {
        let state = mind.state(person.key)
        let photo = other(person, shelf, turn: state.reviews)
        var tasks: [FaceTask] = []
        switch state.nextProbe(available: [.recognize, .cloze, .recall]) {
        case .recognize: tasks.append(.name(person, photo))
        case .cloze: tasks.append(.pick(person))
        default: tasks.append(.write(person, photo))
        }
        let open = person.facts.filter { fact in !(fact.lures ?? []).isEmpty && mind.state(person.key(fact)).trace.due <= .now }
        if state.bestProbe ?? .recognize > .recognize, let fact = open.randomElement() { tasks.append(.fact(person, fact, photo)) }
        return tasks
    }

    /// The photographs of a man take turns, so that it is never the same one twice running.
    static func other(_ person: FacePack.Person, _ shelf: FaceShelf, turn: Int) -> FacePack.Photo {
        let all = shelf.photos(of: person.id)
        return all[(turn + 1) % all.count]
    }

    static func same(_ person: FacePack.Person, _ shelf: FaceShelf) -> FaceTask? {
        let mine = shelf.photos(of: person.id).shuffled()
        guard let first = mine.first else { return nil }
        if mine.count > 1, Bool.random() { return .same(person, first, person, mine[1]) }
        guard let twin = shelf.lures(for: person.id, count: 3).randomElement(), let second = shelf.photos(of: twin.id).randomElement() else { return nil }
        return .same(person, first, twin, second)
    }

    static func scenes(_ hall: FacePack.Hall, _ shelf: FaceShelf, _ mind: Mind, also: Set<String>, limit: Int) -> [FaceTask] {
        let known = also.union(hall.people.filter { shelf.person($0).map(mind.knows) ?? false })
        return (hall.scenes ?? []).compactMap(shelf.photo).shuffled().compactMap { photo -> [FaceTask]? in
            let here = photo.faces.compactMap(\.p).filter(known.contains)
            guard !here.isEmpty, photo.isScene else { return nil }
            var tasks: [FaceTask] = [.find(photo, Array(here.shuffled().prefix(4)))]
            if let index = photo.faces.indices.filter({ photo.faces[$0].p.map(known.contains) ?? false }).randomElement() { tasks.append(.who(photo, index)) }
            return tasks
        }
        .prefix(limit).flatMap { $0 }
    }
}

/// A sitting: one task after another, and what was missed comes back before the end.
struct FaceRound: View {
    var plan: FacePlan
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var mind: Mind
    @State private var queue: [FaceTask] = []
    @State private var at = 0
    @State private var right = 0
    @State private var asked = 0
    @State private var missed: [String] = []
    @State private var returned = Set<String>()
    @State private var met: [String] = []

    var body: some View {
        ZStack {
            DarkRoom()
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                        .accessibilityLabel("סגירה")
                    GeometryReader { box in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Dark.bench)
                            Capsule().fill(Dark.light).frame(width: box.size.width * Double(at) / Double(max(queue.count, 1)))
                        }
                    }
                    .frame(height: 6)
                }
                if queue.indices.contains(at) {
                    task(queue[at]).id(at)
                        .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
                } else if !queue.isEmpty { ending }
            }
            .padding(.horizontal, 18).padding(.top, 8)
        }
        .foregroundStyle(Dark.paper)
        .preferredColorScheme(.dark)
        .onAppear { if queue.isEmpty { queue = plan.tasks } }
    }

    @ViewBuilder
    private func task(_ task: FaceTask) -> some View {
        switch task {
        case .meet(let person):
            MeetStep(person: person) {
                // Meeting a man is not remembering him: the first answer comes next.
                met.append(person.id)
                next()
            }
        case .name(let person, let photo): NameStep(person: person, photo: photo) { score(person, $0, $1, .recognize) }
        case .pick(let person): PickStep(person: person) { score(person, $0, $1, .cloze) }
        case .write(let person, let photo): WriteStep(person: person, photo: photo) { score(person, $0, $1, .recall) }
        case .fact(let person, let fact, let photo):
            FactStep(person: person, fact: fact, photo: photo) { ok, seconds in
                if !plan.practice { mind.answer(person.key(fact), correct: ok, latency: seconds, probe: .recognize) }
                count(ok, nil)
            }
        case .join(let people): JoinStep(people: people) { slips in count(slips == 0, nil) }
        case .find(let photo, let people): FindStep(photo: photo, people: people) { count($0, nil) }
        case .who(let photo, let index):
            WhoStep(photo: photo, index: index) { ok, seconds in
                if let id = photo.faces[index].p, let person = FaceShelf.shared.person(id) { score(person, ok, seconds, .recognize) }
            }
        case .same(let a, let first, let b, let second):
            SameStep(a: a, first: first, b: b, second: second) { count($0, $0 ? nil : a.id) }
        }
    }

    private func score(_ person: FacePack.Person, _ ok: Bool, _ seconds: Double, _ probe: Probe) {
        if !plan.practice { mind.answer(person.key, correct: ok, latency: seconds, probe: probe) }
        count(ok, ok ? nil : person.id)
    }

    private func count(_ ok: Bool, _ miss: String?) {
        asked += 1
        if ok { right += 1 }
        if let miss, let person = FaceShelf.shared.person(miss) {
            if !missed.contains(miss) { missed.append(miss) }
            // Once more in this sitting, after a few others.
            if returned.insert(miss).inserted {
                queue.insert(.name(person, FacePlanner.other(person, FaceShelf.shared, turn: asked)), at: min(at + 4, queue.count))
            }
        }
        next()
    }

    private func next() {
        withAnimation(Gallery.land) { at += 1 }
        if at >= queue.count { Sound.play(.cheer); Juice.success() }
    }

    private var ending: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text(met.isEmpty ? "החזרה הושלמה" : "\(met.count) אנשים חדשים").font(Gallery.display(44)).padding(.top, 30)
                if asked > 0 { Text("\(right) נכונות מתוך \(asked)").font(.headline).foregroundStyle(Dark.amber) }
                let people = (met + missed.filter { !met.contains($0) }).compactMap(FaceShelf.shared.person)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 14)], spacing: 16) {
                    ForEach(people) { person in
                        if let photo = FaceShelf.shared.photos(of: person.id).first {
                            VStack(spacing: 6) {
                                Print(tilt: missed.contains(person.id) ? -3 : 1.5) { FaceTile(person: person.id, photo: photo) }
                                Text(person.short).font(.footnote.bold()).multilineTextAlignment(.center)
                            }
                        }
                    }
                }
                if !missed.isEmpty { Text("התמונות הנטויות הן של מי שהתבלבלת בו. הוא יחזור קודם.").font(.footnote).foregroundStyle(Dark.quiet) }
                Button { dismiss() } label: { Text("סיום").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                    .prominent(Dark.light)
            }
            .padding(.bottom, 30)
        }
        .overlay { if asked > 0, right == asked { Confetti() } }
    }
}

// MARK: The steps

private struct StepTitle: View {
    var text: String
    var body: some View {
        Text(text).font(Gallery.serif(27)).multilineTextAlignment(.center).frame(maxWidth: .infinity).fixedSize(horizontal: false, vertical: true)
    }
}

private struct NextButton: View {
    var title = "הלאה"
    var action: () -> Void
    var body: some View {
        Button(action: action) { Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
            .prominent(Dark.light)
            .padding(.bottom, 10)
    }
}

/// First meeting. First only the face, then the name, and then the man.
private struct MeetStep: View {
    var person: FacePack.Person
    var done: () -> Void
    @State private var seen = false
    @State private var turned = 0

    var body: some View {
        let photos = FaceShelf.shared.photos(of: person.id)
        VStack(spacing: 12) {
            ScrollView {
                VStack(spacing: 16) {
                    if let photo = photos.first {
                        Print { Developing(person: person.id, photo: photo) { withAnimation(Gallery.land.delay(0.5)) { seen = true } } }
                            .frame(maxWidth: seen ? 250 : 340)
                            .padding(.top, 6)
                    }
                    if seen {
                        VStack(spacing: 4) {
                            Text(person.name).font(Gallery.display(38)).minimumScaleFactor(0.55).lineLimit(2).multilineTextAlignment(.center)
                            Text([person.role, person.years].compactMap { $0 }.joined(separator: " · "))
                                .font(.headline).foregroundStyle(Dark.amber).multilineTextAlignment(.center)
                        }
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        if let look = person.look {
                            Label(look, systemImage: "eye.fill").font(.subheadline)
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Dark.light.opacity(0.28), in: .rect(cornerRadius: 18))
                        }
                        TellButton(person: person)
                        if let story = person.story {
                            Text(story).font(.body).lineSpacing(5).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        ForEach(Array(person.facts.enumerated()), id: \.offset) { index, fact in
                            Button {
                                guard index >= turned else { return }
                                Juice.tap()
                                withAnimation(Gallery.land) { turned = index + 1 }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(fact.q).font(.caption).foregroundStyle(Dark.quiet)
                                    if index < turned { Text(fact.t).font(.headline).transition(.opacity) } else {
                                        Label("נחש, ואז גע", systemImage: "hand.tap.fill").font(.subheadline).foregroundStyle(Dark.amber)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14).background(Dark.bench, in: .rect(cornerRadius: 18))
                            }
                            .buttonStyle(.plain)
                        }
                        if photos.count > 1 {
                            Text("אותו אדם, בתמונות אחרות").font(.caption.bold()).foregroundStyle(Dark.quiet)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(photos.dropFirst()) { photo in
                                        VStack(spacing: 4) {
                                            Print { FaceTile(person: person.id, photo: photo) }.frame(width: 132)
                                            Text(photo.year ?? "").font(.caption2)
                                        }
                                    }
                                }
                                .padding(10)
                            }
                        }
                        if let hook = person.hook {
                            Label(hook, systemImage: "link").font(.subheadline).foregroundStyle(Dark.amber).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        Text("עוד לפני השם: מה בולט בפנים האלה?").font(.headline).foregroundStyle(Dark.quiet)
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollDisabled(!seen)
            if seen { NextButton(title: "הכרתי", action: done) }
        }
    }
}

private struct NameStep: View {
    var person: FacePack.Person
    var photo: FacePack.Photo
    var done: (Bool, Double) -> Void
    @State private var options: [FacePack.Person] = []
    @State private var chosen: String?
    @State private var start = Date.now
    @State private var seconds = 0.0

    var body: some View {
        VStack(spacing: 16) {
            StepTitle(text: "מי זה?")
            Print { FaceTile(person: person.id, photo: photo) }.frame(maxWidth: 300)
            if let chosen, chosen != person.id, let other = FaceShelf.shared.person(chosen), let twin = FaceShelf.shared.photos(of: chosen).first {
                // The two who were mixed up, side by side.
                HStack(spacing: 12) {
                    FaceTile(person: chosen, photo: twin).frame(width: 64).clipShape(.rect(cornerRadius: 10))
                    Text("זה \(other.short). כאן בתמונה: \(person.name)").font(.subheadline)
                }
                .transition(.opacity)
            }
            Spacer(minLength: 0)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(options) { option in
                    FaceChoice(text: option.name, state: mark(option.id)) { choose(option.id) }
                }
            }
            if let chosen { NextButton { done(chosen == person.id, seconds) } } else { Color.clear.frame(height: 20) }
        }
        .onAppear { if options.isEmpty { options = (FaceShelf.shared.lures(for: person.id) + [person]).shuffled(); start = .now } }
    }

    private func mark(_ id: String) -> FaceChoice.Mark {
        guard let chosen else { return .open }
        return id == person.id ? .right : (id == chosen ? .wrong : .faded)
    }

    private func choose(_ id: String) {
        seconds = Date.now.timeIntervalSince(start)
        withAnimation(Gallery.snap) { chosen = id }
        feel(id == person.id)
    }
}

private struct PickStep: View {
    var person: FacePack.Person
    var done: (Bool, Double) -> Void
    @State private var options: [(FacePack.Person, FacePack.Photo)] = []
    @State private var chosen: String?
    @State private var start = Date.now
    @State private var seconds = 0.0

    var body: some View {
        VStack(spacing: 16) {
            StepTitle(text: "איפה \(person.name)?")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                ForEach(options, id: \.0.id) { option, photo in
                    Button {
                        guard chosen == nil else { return }
                        seconds = Date.now.timeIntervalSince(start)
                        withAnimation(Gallery.land) { chosen = option.id }
                        feel(option.id == person.id)
                    } label: {
                        VStack(spacing: 6) {
                            Print(tilt: chosen == option.id && option.id != person.id ? -4 : 0) { FaceTile(person: option.id, photo: photo) }
                                .overlay {
                                    if chosen != nil, option.id == person.id { RoundedRectangle(cornerRadius: 8).strokeBorder(Dark.right, lineWidth: 5) }
                                }
                            Text(chosen == nil ? " " : option.short).font(.footnote.bold())
                        }
                        .opacity(chosen != nil && option.id != person.id && option.id != chosen ? 0.5 : 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer(minLength: 0)
            if let chosen { NextButton { done(chosen == person.id, seconds) } }
        }
        .onAppear {
            guard options.isEmpty else { return }
            options = (FaceShelf.shared.lures(for: person.id) + [person]).shuffled().compactMap { one in
                FaceShelf.shared.photos(of: one.id).randomElement().map { (one, $0) }
            }
            start = .now
        }
    }
}

/// The name with no list to choose from: the rung that really builds memory.
private struct WriteStep: View {
    var person: FacePack.Person
    var photo: FacePack.Photo
    var done: (Bool, Double) -> Void
    @State private var typed = ""
    @State private var hint = 0
    @State private var result: Bool?
    @State private var start = Date.now
    @State private var seconds = 0.0
    @FocusState private var writing: Bool

    var body: some View {
        VStack(spacing: 14) {
            StepTitle(text: "מי זה?")
            Print { FaceTile(person: person.id, photo: photo) }.frame(maxWidth: writing ? 190 : 290)
            if let result {
                Text(person.name).font(Gallery.display(36)).minimumScaleFactor(0.6).lineLimit(2).multilineTextAlignment(.center)
                    .foregroundStyle(result ? Dark.right : Dark.amber)
                Text(person.role).font(.headline)
                Spacer(minLength: 0)
                NextButton { done(result && hint < 2, seconds) }
            } else {
                if hint > 0 {
                    Text(hint == 1 ? person.role : "מתחיל ב־\(String(person.short.prefix(2)))").font(.headline).foregroundStyle(Dark.amber)
                }
                TextField("שם משפחה מספיק", text: $typed)
                    .font(.title3.bold()).multilineTextAlignment(.center)
                    .focused($writing).submitLabel(.done).autocorrectionDisabled()
                    .padding(14).background(Dark.bench, in: .rect(cornerRadius: 18))
                    .onSubmit(check)
                HStack(spacing: 10) {
                    Button(hint == 0 ? "רמז" : "עוד רמז") { withAnimation { hint += 1 } }.buttonStyle(.glass).disabled(hint >= 2)
                    Button("לא זוכר") { finish(false) }.buttonStyle(.glass)
                    Button("בדיקה", action: check).prominent(Dark.light).disabled(typed.count < 2)
                }
                .font(.headline)
                Spacer(minLength: 0)
            }
        }
        .animation(Gallery.snap, value: writing)
        .onAppear { start = .now }
    }

    private func check() {
        guard typed.count >= 2 else { return }
        finish(person.answers(to: typed))
    }

    private func finish(_ ok: Bool) {
        seconds = Date.now.timeIntervalSince(start)
        writing = false
        withAnimation(Gallery.land) { result = ok }
        feel(ok)
    }
}

private struct FactStep: View {
    var person: FacePack.Person
    var fact: FacePack.Fact
    var photo: FacePack.Photo
    var done: (Bool, Double) -> Void
    @State private var options: [String] = []
    @State private var chosen: String?
    @State private var start = Date.now
    @State private var seconds = 0.0

    var body: some View {
        VStack(spacing: 14) {
            Print { FaceTile(person: person.id, photo: photo) }.frame(maxWidth: 210)
            StepTitle(text: fact.q)
            if chosen != nil { Text(person.name).font(.headline).foregroundStyle(Dark.amber) }
            Spacer(minLength: 0)
            ForEach(options, id: \.self) { option in
                FaceChoice(text: option, state: chosen == nil ? .open : (option == fact.t ? .right : (option == chosen ? .wrong : .faded))) {
                    seconds = Date.now.timeIntervalSince(start)
                    withAnimation(Gallery.snap) { chosen = option }
                    feel(option == fact.t)
                }
            }
            if let chosen { NextButton { done(chosen == fact.t, seconds) } } else { Color.clear.frame(height: 20) }
        }
        .onAppear { if options.isEmpty { options = ((fact.lures ?? []).prefix(3) + [fact.t]).shuffled(); start = .now } }
    }
}

/// Names are dragged, or tapped, onto the faces they belong to.
private struct JoinStep: View {
    var people: [FacePack.Person]
    var done: (Int) -> Void
    @State private var tiles: [(FacePack.Person, FacePack.Photo)] = []
    @State private var names: [FacePack.Person] = []
    @State private var held: String?
    @State private var placed = Set<String>()
    @State private var slips = 0
    @State private var shaken: String?

    var body: some View {
        VStack(spacing: 14) {
            StepTitle(text: "שים לכל אחד את השם שלו")
            Text("גוררים שם אל תמונה, או נוגעים בשם ואז בתמונה").font(.footnote).foregroundStyle(Dark.quiet)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 12) {
                ForEach(tiles, id: \.0.id) { person, photo in
                    VStack(spacing: 4) {
                        Print(tilt: shaken == person.id ? 4 : 0) { FaceTile(person: person.id, photo: photo) }.frame(maxWidth: 150)
                        Text(placed.contains(person.id) ? person.short : "?").font(.subheadline.bold())
                            .foregroundStyle(placed.contains(person.id) ? Dark.right : Dark.quiet)
                    }
                    .contentShape(.rect)
                    .onTapGesture { if let held { put(held, on: person.id) } }
                    .dropDestination(for: String.self) { items, _ in
                        guard let name = items.first else { return false }
                        put(name, on: person.id)
                        return true
                    }
                }
            }
            Spacer(minLength: 0)
            if placed.count == tiles.count, !tiles.isEmpty { NextButton { done(slips) } } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(names.filter { !placed.contains($0.id) }) { person in
                        Text(person.short).font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(held == person.id ? .black : Dark.paper)
                            .background(held == person.id ? Dark.amber : Dark.bench, in: .rect(cornerRadius: 16))
                            .onTapGesture { Juice.tap(); held = held == person.id ? nil : person.id }
                            .draggable(person.id)
                            .accessibilityAddTraits(.isButton)
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .onAppear {
            guard tiles.isEmpty else { return }
            tiles = people.prefix(4).shuffled().compactMap { one in FaceShelf.shared.photos(of: one.id).randomElement().map { (one, $0) } }
            names = tiles.map(\.0).shuffled()
        }
    }

    private func put(_ name: String, on person: String) {
        guard !placed.contains(person), names.contains(where: { $0.id == name }) else { return }
        held = nil
        if name == person {
            withAnimation(Gallery.land) { _ = placed.insert(person) }
            feel(true)
        } else {
            slips += 1
            feel(false)
            withAnimation(Gallery.snap) { shaken = person }
            Task { try? await Task.sleep(for: .milliseconds(260)); withAnimation(Gallery.snap) { shaken = nil } }
        }
    }
}

/// "Where is he standing?": each man is looked for in the whole photograph.
struct FindStep: View {
    var photo: FacePack.Photo
    var people: [String]
    var done: (Bool) -> Void
    @State private var at = 0
    @State private var found: [Int: String] = [:]
    @State private var slips = 0
    @State private var said: String?

    var body: some View {
        let person = people.indices.contains(at) ? FaceShelf.shared.person(people[at]) : nil
        VStack(spacing: 14) {
            StepTitle(text: person.map { "איפה \($0.name)?" } ?? "מצאת את כולם")
            Text(said ?? "אפשר להגדיל בשתי אצבעות").font(.subheadline).foregroundStyle(said == nil ? Dark.quiet : Dark.amber)
            ScenePhoto(photo: photo, names: found, marks: person != nil) { index in
                guard let person, let index, found[index] == nil else { return }
                let who = photo.faces[index].p
                if who == person.id {
                    found[index] = person.short
                    said = nil
                    feel(true)
                    withAnimation(Gallery.land) { at += 1 }
                } else {
                    slips += 1
                    feel(false)
                    withAnimation { said = who.flatMap(FaceShelf.shared.person).map { "זה \($0.short). חפש שוב" } ?? "השם של זה לא ידוע לנו" }
                }
            }
            .clipShape(.rect(cornerRadius: 10))
            Text([photo.year, photo.place].compactMap { $0 }.joined(separator: " · ")).font(.footnote).foregroundStyle(Dark.quiet)
            Spacer(minLength: 0)
            if person == nil { NextButton { done(slips == 0) } }
        }
    }
}

private struct WhoStep: View {
    var photo: FacePack.Photo
    var index: Int
    var done: (Bool, Double) -> Void
    @State private var options: [FacePack.Person] = []
    @State private var chosen: String?
    @State private var start = Date.now
    @State private var seconds = 0.0

    var body: some View {
        let id = photo.faces[index].p ?? ""
        VStack(spacing: 14) {
            StepTitle(text: "מי עומד כאן?")
            ScenePhoto(photo: photo, lit: index, names: chosen == nil ? [:] : [index: FaceShelf.shared.person(id)?.short ?? ""], marks: false)
                .clipShape(.rect(cornerRadius: 10))
            Spacer(minLength: 0)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(options) { option in
                    FaceChoice(text: option.name, state: chosen == nil ? .open : (option.id == id ? .right : (option.id == chosen ? .wrong : .faded))) {
                        seconds = Date.now.timeIntervalSince(start)
                        withAnimation(Gallery.snap) { chosen = option.id }
                        feel(option.id == id)
                    }
                }
            }
            if let chosen { NextButton { done(chosen == id, seconds) } } else { Color.clear.frame(height: 20) }
        }
        .onAppear {
            guard options.isEmpty, let person = FaceShelf.shared.person(id) else { return }
            options = (FaceShelf.shared.lures(for: id) + [person]).shuffled()
            start = .now
        }
    }
}

/// Two photographs, perhaps decades apart: one man or two?
private struct SameStep: View {
    var a: FacePack.Person
    var first: FacePack.Photo
    var b: FacePack.Person
    var second: FacePack.Photo
    var done: (Bool) -> Void
    @State private var said: Bool?

    var body: some View {
        VStack(spacing: 18) {
            StepTitle(text: "אותו אדם, או שניים?")
            HStack(spacing: 14) {
                side(a, first, tilt: -2)
                side(b, second, tilt: 2)
            }
            if let said {
                Text(said == (a == b) ? "נכון" : "לא הפעם").font(Gallery.display(34)).foregroundStyle(said == (a == b) ? Dark.right : Dark.amber)
                if a != b, let look = a.look { Text("\(a.short): \(look)").font(.subheadline).multilineTextAlignment(.center) }
            }
            Spacer(minLength: 0)
            if let said { NextButton { done(said == (a == b)) } } else {
                HStack(spacing: 10) {
                    FaceChoice(text: "אותו אדם", state: .open) { answer(true) }
                    FaceChoice(text: "שניים שונים", state: .open) { answer(false) }
                }
                .padding(.bottom, 20)
            }
        }
    }

    private func side(_ person: FacePack.Person, _ photo: FacePack.Photo, tilt: Double) -> some View {
        VStack(spacing: 6) {
            Print(tilt: tilt) { FaceTile(person: person.id, photo: photo) }
            Text(said == nil ? " " : person.short).font(.subheadline.bold())
            Text(said == nil ? " " : (photo.year ?? "")).font(.caption)
        }
    }

    private func answer(_ same: Bool) {
        withAnimation(Gallery.land) { said = same }
        feel(same == (a == b))
    }
}

/// The hand and the ear, after every answer.
@MainActor
func feel(_ ok: Bool) {
    if ok { Juice.success(); Sound.play(.coin) } else { Juice.failure(); Sound.play(.tock) }
}
