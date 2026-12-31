import SwiftUI

/// One sitting: each atom is asked at the rung its memory has earned:
/// picking from options, free recall (spoken aloud for English), placing on a
/// timeline, a fresh exercise for a skill, or listening.
struct StudyView: View {
    var plan: StudyPlan
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    /// What the sitting is made of, in order: lessons, questions and games.
    @State private var steps: [Step] = []
    @State private var shown = Date.now
    @State private var revealed = false
    @State private var picked: String?
    @State private var placed: Int?
    @State private var anchors: [Atom] = []
    @State private var options: [String] = []
    /// When the learner first committed to an answer.
    @State private var committed: Date?
    /// The verdict of an exercise that checks itself.
    @State private var solved: Bool?
    @StateObject private var listener = Listener()
    @StateObject private var voice = Voice()
    /// The piece that opens the sitting, until it has been read.
    @State private var reading: Read?
    /// What was missed in this sitting, shown once more at its end.
    @State private var missed: [Atom] = []
    /// A memory aid being typed for an atom that keeps slipping.
    @State private var aid = ""
    /// Counts right answers; each one sets off a burst.
    @State private var cheers = 0
    @State private var answered = 0
    /// New atoms in a row he said he already knows; at three the rest of the unit is offered.
    @State private var easyRun: [String] = []
    @State private var offerUnit = false
    /// Worlds whose easy first rung is skipped for him; worked out once a sitting.
    @State private var easyWorlds: Set<Atom.World> = []
    @State private var opened = Date.now

    /// One thing on the screen: a new atom being told, an atom being asked,
    /// or a small game with a few atoms met earlier in the sitting.
    struct Step: Identifiable {
        enum Kind { case teach, ask, match, order }
        let id = UUID()
        var kind: Kind
        var atoms: [Atom]
    }

    private var step: Step? { steps.indices.contains(index) ? steps[index] : nil }
    private var asked: [Atom] { steps.filter { $0.kind == .ask }.flatMap(\.atoms) }

    /// Lays a sitting out. New atoms are told first, three at a time, and
    /// only then asked, so the question is a first recall and not a guess.
    /// After every six questions comes a game with what was just met.
    private func build(_ atoms: [Atom]) -> [Step] {
        var steps: [Step] = []
        var told: [Atom] = []
        var met: [Atom] = []
        var games = 0
        func ask() {
            steps += told.map { Step(kind: .ask, atoms: [facing($0)]) }
            met += told
            told = []
        }
        func play() {
            guard met.count >= 6 else { return }
            var years = Set<Int>()
            let dated = met.filter { $0.generator == nil && $0.title != nil && $0.year.map { years.insert($0).inserted } ?? false }
            let english = met.filter { $0.world == .english && MatchProbe.fits($0) }
            if dated.count >= 4, games % 2 == 0 {
                steps.append(Step(kind: .order, atoms: Array(dated.suffix(4))))
            } else if english.count >= 4 {
                steps.append(Step(kind: .match, atoms: Array(english.suffix(4))))
            } else if dated.count >= 4 {
                steps.append(Step(kind: .match, atoms: Array(dated.suffix(4))))
            } else {
                return
            }
            games += 1
            met = []
        }
        for atom in atoms {
            if mind.state(atom.id).mastery == .new {
                steps.append(Step(kind: .teach, atoms: [atom]))
                told.append(atom)
                if told.count == 3 { ask() }
            } else {
                steps.append(Step(kind: .ask, atoms: [facing(atom)]))
                met.append(atom)
            }
            if told.isEmpty { play() }
        }
        ask()
        play()
        return steps
    }

    /// An English pattern is recalled each time through another sentence, so
    /// it is tested in a new context and not recited. Picking from options
    /// keeps the sentence the wrong options were written for.
    private func facing(_ atom: Atom) -> Atom {
        let state = mind.state(atom.id)
        return state.nextProbe(available: available(for: atom)) == .recognize ? atom : atom.face(after: state.reviews)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass)
                if plan.endless {
                    Label("שינון נטו", systemImage: "repeat").font(.subheadline.weight(.heavy))
                    Spacer()
                    Text("\(answered) תשובות · \(cheers) נכונות")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Gallery.quiet)
                        .contentTransition(.numericText())
                } else {
                    ProgressView(value: Double(min(index, steps.count)), total: Double(max(steps.count, 1)))
                        .tint(Gallery.ink)
                }
            }
            .padding(16)

            if let reading {
                // A sitting opens with something worth reading, not with a question.
                ReadPage(read: reading, done: "ועכשיו לזכור") { withAnimation(Gallery.land) { self.reading = nil } }
            } else if let step, let atom = step.atoms.first {
                ScrollView {
                    switch step.kind {
                    case .teach:
                        LessonCard(atom: atom, voice: voice, next: { easyRun = []; advance() },
                                   known: plan.endless ? nil : { knew(atom) })
                    case .match:
                        MatchProbe(atoms: step.atoms) { advance() }
                    case .order:
                        OrderProbe(atoms: step.atoms) { advance() }
                    case .ask:
                        question(atom, Stagehand.screen == "study" && (16...17).contains(Stagehand.stage)
                                 ? .recall : mind.state(atom.id).nextProbe(available: available(for: atom)))
                            .onAppear {
                                anchors = mind.anchors(for: atom)
                                options = (atom.lures.prefix(3) + [atom.answer]).shuffled()
                                if let audio = atom.audio { voice.say(audio) }
                                shown = .now
                            }
                    }
                }
                .id(step.id)
                .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                        removal: .move(edge: .trailing).combined(with: .opacity)))
            } else if steps.isEmpty {
                Spacer()
            } else {
                Spacer()
                Text("סיימת").font(Gallery.display(64))
                Text("\(asked.count) שאלות. מה שהתקשית בו יחזור מוקדם יותר.")
                    .foregroundStyle(Gallery.quiet).padding(.top, 4)
                if !missed.isEmpty {
                    // A last look at what slipped: the final thing seen is the right answer.
                    VStack(alignment: .leading, spacing: 10) {
                        Text("מה שנפל היום").font(Gallery.serif(20))
                        ForEach(missed.prefix(6)) { atom in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(atom.audio ?? atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue)
                                    .font(.footnote).foregroundStyle(Gallery.quiet)
                                Text(atom.answer).font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(18)
                    .background(Gallery.raised, in: .rect(cornerRadius: 24))
                    .padding(.horizontal, 24).padding(.top, 18)
                }
                Spacer()
                let more = mind.plan(minutes: 10).filter { next in !asked.contains { $0.id == next.id } }
                if !more.isEmpty {
                    Button {
                        let next = build(more)
                        withAnimation(Gallery.land) { steps += next }
                    } label: {
                        Text("עוד עשר דקות").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    .padding(.horizontal, 24)
                }
                Button {
                    City.inspire()
                    dismiss()
                } label: {
                    Text("סגור").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.red, text: .white)
                .padding(.horizontal, 24).padding(.vertical, 12)
            }
        }
        .foregroundStyle(Gallery.ink)
        .background(Gallery.paper)
        .overlay { Burst(trigger: cheers).allowsHitTesting(false) }
        .confirmationDialog("נראה שהיחידה הזאת קלה לך", isPresented: $offerUnit, titleVisibility: .visible) {
            Button("לדלג על כל היחידה") {
                guard let last = easyRun.last else { return }
                let rest = mind.unitRest(of: last).map(\.id)
                mind.skip(rest)
                Journal.shared.note("skipUnit", last, counts: ["atoms": rest.count])
                withAnimation(Gallery.land) { drop(Set(rest), from: index) }
                easyRun = []
            }
            Button("להמשיך כרגיל", role: .cancel) { easyRun = [] }
        } message: {
            Text("מה שתדלג עליו לא יילמד עכשיו, ויחזור כבדיקה קצרה בעוד כמה שבועות. אם תטעה בו, הוא ייכנס ללימוד רגיל.")
        }
        .sensoryFeedback(.success, trigger: cheers)
        .onDisappear {
            let kind = plan.endless ? "drill" : (plan.practice ? "practice" : "plan")
            Journal.shared.note("sitting", kind, seconds: Date.now.timeIntervalSince(opened),
                                done: plan.endless || index >= steps.count,
                                counts: ["answered": answered, "right": cheers, "steps": steps.count, "reached": index])
        }
        .onAppear {
            guard steps.isEmpty else { return }
            opened = .now
            easyWorlds = Set(Atom.World.allCases.filter { mind.skipsEasyRung($0) })
            reading = plan.read
            switch plan.opening {
            case .match?: steps = [Step(kind: .match, atoms: Array(plan.atoms.filter(MatchProbe.fits).prefix(4)))]
            case .order?: steps = [Step(kind: .order, atoms: Array(plan.atoms.filter { $0.year != nil && $0.title != nil }.prefix(4)))]
            case .ask?: steps = plan.atoms.map { Step(kind: .ask, atoms: [$0]) }
            default:
                steps = build(plan.atoms)
                // Free practice has its games too, even when nothing in it is new.
                if plan.practice, !steps.contains(where: { $0.kind == .match || $0.kind == .order }) {
                    let pairs = plan.atoms.filter(MatchProbe.fits)
                    if pairs.count >= 4 { steps.insert(Step(kind: .match, atoms: Array(pairs.prefix(4))), at: min(4, steps.count)) }
                }
            }
        }
    }

    /// He already knows this atom: it is not asked later in the sitting, and
    /// after three in a row the rest of its unit can go the same way.
    private func knew(_ atom: Atom) {
        mind.known(atom.id)
        Journal.shared.note("known", atom.id, world: atom.world)
        drop([atom.id])
        easyRun.append(atom.id)
        if easyRun.count >= 3, mind.unitRest(of: atom.id).count > 2 { offerUnit = true }
        advance()
    }

    /// Takes the given atoms out of what is still ahead in the sitting.
    private func drop(_ ids: Set<String>, from start: Int? = nil) {
        let first = start ?? index + 1
        let ahead = steps.indices.filter { $0 >= first }
        let keep = ahead.filter { i in
            guard steps[i].kind == .ask || steps[i].kind == .teach, let id = steps[i].atoms.first?.id else { return true }
            return !ids.contains(id)
        }
        steps = Array(steps.prefix(first)) + keep.map { steps[$0] }
    }

    /// Moves on from a lesson or a game; nothing is recorded for those.
    private func advance() {
        withAnimation(Gallery.land) { index += 1 }
        refill()
    }

    /// Pure repetition never runs dry: near the end of what was laid out,
    /// more of what is known is added, leaving out what was just asked.
    private func refill() {
        guard plan.endless, index >= steps.count - 2 else { return }
        let recent = Set(asked.suffix(30).map(\.id))
        var more = mind.drill(skipping: recent)
        if more.isEmpty { more = mind.drill() }
        steps += build(more)
    }

    @ViewBuilder
    private func question(_ atom: Atom, _ probe: Probe) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if let image = atom.image {
                Image(image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 230)
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: 26))
            }
            Text(Gallery.name(of: atom.world))
                .font(.caption.weight(.heavy))
                .foregroundStyle(Gallery.color(of: atom.world))
            if atom.generator != nil {
                Text(atom.cue).font(.headline).foregroundStyle(Gallery.quiet)
                MathProbe(atom: atom) { right in
                    committed = .now
                    solved = right
                }
                if let solved {
                    Button { record(atom, correct: solved, probe: .recall) } label: {
                        Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                }
            } else {
                facts(atom, probe)
            }
        }
        .padding(22)
    }

    @ViewBuilder
    private func facts(_ atom: Atom, _ probe: Probe) -> some View {
        Group {
            Text(probe == .place ? "איפה זה על ציר הזמן?" : (probe == .explain ? (atom.title ?? atom.cue) : atom.cue))
                .font(Gallery.serif(28)).fixedSize(horizontal: false, vertical: true)
            if probe == .explain {
                // Explaining why is harder than naming, and it is what ties a fact to the others.
                Text(atom.kind == .person || atom.kind == .place
                     ? "ספר בקול, במילים שלך: מה אתה יודע על זה, ולמה זה חשוב? ורק אז הצץ."
                     : atom.world.isCourse ? "הסבר בקול, במילים שלך: מה זה אומר, ולמה זה חשוב? ורק אז הצץ."
                     : "הסבר בקול, במילים שלך: למה זה קרה, ולמה זה חשוב? ורק אז הצץ.")
                    .font(.callout).foregroundStyle(Gallery.quiet)
            }
            if let audio = atom.audio {
                Button { voice.say(audio) } label: {
                    Label("להשמיע שוב", systemImage: "speaker.wave.2.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .buttonStyle(.glass)
            }
            if probe == .place {
                Text(atom.title ?? atom.answer).font(.title3.bold()).foregroundStyle(Gallery.accent)
            }
            if revealed || picked != nil || placed != nil {
                VStack(alignment: .leading, spacing: 8) {
                    if let audio = atom.audio {
                        Text(audio).font(.title3.bold()).environment(\.layoutDirection, .leftToRight)
                        if atom.answer != audio { Text(atom.answer) }
                    } else if atom.world == .english {
                        HStack {
                            Text(atom.answer).font(.title3.bold())
                                .environment(\.layoutDirection, .leftToRight)
                            Spacer()
                            Button { voice.say(atom.answer) } label: { Image(systemName: "speaker.wave.2.fill") }
                                .buttonStyle(.glass)
                        }
                        if !listener.text.isEmpty {
                            let check = Spoken.compare(target: atom.answer, said: listener.text)
                            Text(check.marked).font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                            Text(check.missing == 0 ? "אמרת את כל המשפט." : "באדום: מה שלא נשמע בדיבור שלך. אמרת: \(listener.text)")
                                .font(.footnote).foregroundStyle(check.missing == 0 ? Gallery.green : Gallery.quiet)
                        }
                    } else {
                        if probe == .explain, let year = atom.year { Text(year.yearLabel).font(.headline).foregroundStyle(Gallery.accent) }
                        Text(atom.answer).font(.title3.bold())
                    }
                    if let hook = atom.hook { Text(hook).foregroundStyle(Gallery.quiet) }
                    if let why = atom.why { Text(why).font(.callout) }
                    if let link = mind.link(for: atom) {
                        Label(link, systemImage: "link").font(.footnote.weight(.semibold)).foregroundStyle(Gallery.quiet)
                    }
                    if let note = mind.notes[atom.id] {
                        Label("הסימן שלך: \(note)", systemImage: "lightbulb.fill").font(.callout).foregroundStyle(Gallery.accent)
                    } else if mind.state(atom.id).lapses >= 2, atom.generator == nil {
                        // What keeps slipping needs a hook, and the hooks that hold best are one's own.
                        Text("זה כבר נפל כמה פעמים. המצא לו סימן משלך: חרוז, תמונה מוזרה, קשר למשהו מוכר.")
                            .font(.footnote).foregroundStyle(Gallery.quiet)
                        TextField("הסימן שלי", text: $aid, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))
            }
            if probe == .place {
                let probeView = PlaceProbe(atom: atom, anchors: anchors, picked: $placed)
                probeView
                if let placed {
                    Button("הבא") { record(atom, correct: placed == probeView.answer, probe: probe) }
                        .prominent(Gallery.ink, text: Gallery.onInk).frame(maxWidth: .infinity)
                }
            } else if probe == .recognize {
                ForEach(options, id: \.self) { option in
                    Button {
                        guard picked == nil else { return }
                        committed = .now
                        picked = option
                    } label: {
                        Text(option).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    .tint(picked == nil ? nil : (option == atom.answer ? Gallery.green : (option == picked ? Gallery.red : nil)))
                }
                if let picked {
                    Button("הבא") { record(atom, correct: picked == atom.answer, probe: probe) }
                        .prominent(Gallery.ink, text: Gallery.onInk).frame(maxWidth: .infinity)
                }
            } else if let twist = twist(atom), !revealed || solved != nil {
                if solved == nil {
                    WordProbe(atom: atom, mode: twist) { right in
                        committed = .now
                        solved = right
                        withAnimation(Gallery.snap) { revealed = true }
                    }
                } else {
                    Button { record(atom, correct: solved ?? false, probe: probe) } label: {
                        Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                }
            } else if builds(atom), !revealed || solved != nil {
                if solved == nil {
                    BuildProbe(atom: atom) { right in
                        committed = .now
                        solved = right
                        revealed = true
                    }
                    .padding(-22)
                } else {
                    Button { record(atom, correct: solved ?? false, probe: probe) } label: {
                        Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                }
            } else if !revealed {
                if atom.world == .english && atom.audio == nil {
                    // Saying it aloud is the point: speech is what is being trained.
                    Button { listener.toggle() } label: {
                        Label(listener.isListening ? "מקשיב, הקש לסיום" : "אמור את זה בקול",
                              systemImage: listener.isListening ? "waveform" : "mic.fill")
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    .tint(listener.isListening ? Gallery.red : nil)
                    if !listener.text.isEmpty {
                        Text(listener.text).font(.callout).foregroundStyle(Gallery.quiet)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                }
                Button {
                    if listener.isListening { listener.toggle() }
                    committed = .now
                    withAnimation(Gallery.snap) { revealed = true }
                } label: {
                    Text("נזכרתי, להראות").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            } else {
                HStack(spacing: 12) {
                    Button { record(atom, correct: false, probe: probe) } label: {
                        Text("לא ידעתי").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    Button { record(atom, correct: true, probe: probe) } label: {
                        Text("ידעתי").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.green, text: .white)
                }
            }
        }
    }

    /// An English sentence comes back in four ways in turn: said aloud, built
    /// from tiles, with its key word missing, and with a mistake to find.
    private func twist(_ atom: Atom) -> WordProbe.Mode? {
        guard atom.world == .english, atom.audio == nil, atom.generator == nil else { return nil }
        let turn = Stagehand.screen == "study" && (16...17).contains(Stagehand.stage) ? Stagehand.stage - 14 : mind.state(atom.id).reviews % 4
        switch turn {
        case 2: return WordProbe.gap(in: atom) != nil ? .gap : nil
        case 3: return WordProbe.slip(in: atom) != nil ? .slip : (WordProbe.gap(in: atom) != nil ? .gap : nil)
        default: return nil
        }
    }

    /// Every other recall of an English sentence is built from word tiles
    /// instead of being said aloud.
    private func builds(_ atom: Atom) -> Bool {
        if atom.audio != nil { return atom.audio == atom.answer }
        return atom.world == .english && mind.state(atom.id).reviews % 2 == 1
            && atom.answer.split(separator: " ").count >= 4
    }

    /// The rungs this atom can be asked at. The timeline needs a year and
    /// enough neighbours to place it between.
    private func available(for atom: Atom) -> Set<Probe> {
        var probes: Set<Probe> = [.recall]
        if atom.generator != nil { return probes }
        // Where he almost never misses the pick-one question, it is skipped.
        if atom.lures.count >= 2, !easyWorlds.contains(atom.world) { probes.insert(.recognize) }
        if atom.why != nil, atom.title != nil, [.history, .chabad, .ux, .studio].contains(atom.world), atom.kind != .story {
            probes.insert(.explain)
        }
        if atom.year != nil, mind.anchors(for: atom).count >= 3 { probes.insert(.place) }
        return probes
    }

    /// The time to the first commitment (a pick, a tap on the timeline, or
    /// asking to see the answer) is what the personal model reads as recall speed.
    private func record(_ atom: Atom, correct: Bool, probe: Probe) {
        let latency = (committed ?? .now).timeIntervalSince(shown)
        mind.answer(atom.id, correct: correct, latency: latency, probe: probe, inGame: plan.practice)
        if !aid.isEmpty { mind.note(atom.id, aid) }
        answered += 1
        if correct {
            cheers += 1
            Sound.play(.coin)
        }
        if !correct, !missed.contains(where: { $0.id == atom.id }) { missed.append(atom) }
        // What was missed comes round once more before the sitting ends.
        if !correct, asked.filter({ $0.id == atom.id }).count < 2 { steps.append(Step(kind: .ask, atoms: [atom])) }
        withAnimation(Gallery.land) {
            index += 1
            revealed = false
            picked = nil
            placed = nil
            solved = nil
            committed = nil
            aid = ""
            listener.settled = ""
            listener.pending = ""
            shown = .now
        }
        refill()
    }
}

/// Sets what was said beside what should have been said, word by word.
enum Spoken {
    static func words(_ text: String) -> [String] {
        let kept = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "'"))
        return text.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
            .components(separatedBy: kept.inverted).filter { !$0.isEmpty }
    }

    /// The target sentence with the words that were not heard, in their
    /// place, marked in red; and how many they are.
    static func compare(target: String, said: String) -> (marked: AttributedString, missing: Int) {
        let shown = target.split(separator: " ").map(String.init)
        let want = shown.map { words($0).joined() }
        let got = words(said)
        // The longest run of words common to both, in order.
        var table = Array(repeating: Array(repeating: 0, count: got.count + 1), count: want.count + 1)
        for a in stride(from: want.count - 1, through: 0, by: -1) {
            for b in stride(from: got.count - 1, through: 0, by: -1) {
                table[a][b] = want[a] == got[b] ? table[a + 1][b + 1] + 1 : max(table[a + 1][b], table[a][b + 1])
            }
        }
        var heard = Array(repeating: false, count: want.count)
        var a = 0, b = 0
        while a < want.count, b < got.count {
            if want[a] == got[b] { heard[a] = true; a += 1; b += 1 }
            else if table[a + 1][b] >= table[a][b + 1] { a += 1 } else { b += 1 }
        }
        var marked = AttributedString()
        for (index, word) in shown.enumerated() {
            var piece = AttributedString(word + " ")
            if !heard[index], !want[index].isEmpty {
                piece.swiftUI.foregroundColor = Gallery.red
                piece.swiftUI.underlineStyle = .single
            }
            marked += piece
        }
        return (marked, zip(heard, want).filter { !$0.0 && !$0.1.isEmpty }.count)
    }
}

/// A short spray of coloured sparks from the middle of the screen, set off
/// whenever its trigger changes.
struct Burst: View {
    var trigger: Int
    @State private var started: Date?

    var body: some View {
        TimelineView(.animation(paused: started == nil)) { clock in
            Canvas { context, size in
                guard let started else { return }
                let age = clock.date.timeIntervalSince(started)
                guard age < 0.9 else { return }
                let colours = [Gallery.red, Gallery.ochre, Gallery.green, Gallery.accent]
                for spark in 0..<26 {
                    let angle = Double(spark) / 26 * 2 * .pi + Double(trigger)
                    let reach = (120 + Double((spark * 37) % 90)) * (1 - pow(1 - age / 0.9, 3))
                    let x = size.width / 2 + cos(angle) * reach
                    let y = size.height * 0.42 + sin(angle) * reach + 160 * age * age
                    let side = 9 * (1 - age / 0.9) + 2
                    context.opacity = 1 - age / 0.9
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: side, height: side)),
                                 with: .color(colours[spark % colours.count]))
                }
            }
        }
        .onChange(of: trigger) {
            started = .now
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { if let began = started, Date.now.timeIntervalSince(began) >= 0.9 { started = nil } }
        }
    }
}
