import SwiftUI

/// The home screen of Harif 2: a full-bleed illustration, today's session on a
/// glass card, how much is locked into long-term memory, and the worlds.
struct TodayView: View {
    @EnvironmentObject private var mind: Mind
    @Environment(\.colorScheme) private var scheme
    @State private var studying: StudyPlan?
    @State private var path = NavigationPath()
    @State private var talking: Talk?
    @State private var picturing: Picture?
    @State private var living: Mission?
    @State private var filming: StudyUnit?
    @State private var reading: Read?
    @State private var speaking: TalkTopic?
    @State private var placing = false
    @ObservedObject private var journal = Journal.shared
    /// The sealed dossier of material for a test (see Intake/).
    @State private var intake = false
    @State private var course = false
    @State private var studio = false
    @State private var book = false
    @State private var faces = false
    @State private var arena = false

    var body: some View {
        let due = mind.due().count
        NavigationStack(path: $path) {
            ScrollView {
                ZStack(alignment: .top) {
                    ArtHeader(image: scheme == .dark ? "art-c4-arrest" : "art-h4-retreat", height: 400)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.footnote.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .glassEffect(.regular, in: .capsule)
                            .padding(.top, 70)
                        Spacer(minLength: 90)
                        session(due: due)
                    }
                    .padding(.horizontal, 16)
                }

                VStack(alignment: .leading, spacing: 18) {
                    // What has a deadline comes before everything else.
                    Button { intake = true } label: { DossierCard() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Button { arena = true } label: { ArenaBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Button { course = true } label: { CourseBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Button { studio = true } label: { CourseBanner(track: .studio) }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Button { book = true } label: { BookBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Button { faces = true } label: { FacesBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    dayPlan
                    week

                    if mind.atoms.contains(where: { $0.id.hasPrefix("m1-") && mind.state($0.id).mastery == .new }) {
                        // The basics are never sat through: three minutes sort out what is known.
                        Button { placing = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "forward.fill").font(.title3).foregroundStyle(Gallery.ochre)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("לדלג על החשבון הקל").font(.headline)
                                    Text("מבחן מיקום של שלוש דקות, ומתחילים מהרמה שלך")
                                        .font(.footnote).foregroundStyle(Gallery.quiet)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
                            }
                            .padding(16)
                            .background(Gallery.raised, in: .rect(cornerRadius: 24))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    }

                    Text("התחומים").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Atom.World.allCases, id: \.self) { world in
                                NavigationLink(value: world) {
                                    WorldTile(world: world, detail: detail(for: world))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 120)
            }
            .ignoresSafeArea(edges: .top)
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .navigationDestination(for: Atom.World.self) { world in
                if world.isCourse { CourseView(track: world == .studio ? .studio : .ux) } else { WorldView(world: world) }
            }
            .navigationDestination(for: String.self) { id in
                if let unit = mind.units.first(where: { $0.id == id }) {
                    if unit.isDeep { StoryView(unit: unit).tracked("story", unit.id, world: unit.world) { mind.read.contains(unit.id) } } else { UnitReader(unit: unit) }
                }
            }
        }
        .fullScreenCover(item: $studying) { plan in
            StudyView(plan: plan)
        }
        .fullScreenCover(item: $talking) { talk in TalkView(talk: talk).tracked("talk", talk.id) { Talk.done.contains(talk.id) } }
        .fullScreenCover(item: $picturing) { picture in PictureTalk(picture: picture).tracked("picture", picture.id) { Picture.done.contains(picture.id) } }
        .fullScreenCover(item: $living) { mission in LiveTalk(mission: mission).tracked("live", mission.id) { Mission.done.contains(mission.id) } }
        .fullScreenCover(item: $filming) { unit in FilmView(unit: unit).tracked("film", unit.id, world: unit.world) }
        .fullScreenCover(item: $reading) { read in ReadView(read: read).tracked("read", read.id, world: read.world) { Read.done.contains(read.id) } }
        .fullScreenCover(item: $speaking) { topic in Monologue(speech: topic).tracked("speech", topic.id) { TalkTopic.done.contains(topic.id) } }
        .fullScreenCover(isPresented: $placing) { PlacementView().tracked("place", "math") }
        .fullScreenCover(isPresented: $intake) { DossierView().tracked("intake", "dossier") }
        .fullScreenCover(isPresented: $course) { CourseView { course = false } }
        .fullScreenCover(isPresented: $arena) { ArenaView { arena = false } }
        .fullScreenCover(isPresented: $studio) { CourseView(track: .studio) { studio = false } }
        .fullScreenCover(isPresented: $book) { BookView { book = false } }
        .fullScreenCover(isPresented: $faces) { FacesView { faces = false } }
        .task { mind.maintain() }
        .onAppear {
            // Photograph hook: open straight onto one kind of question.
            if path.isEmpty {
                switch Stagehand.screen {
                case "world": path.append(Atom.World.allCases[min(Stagehand.stage, 3)])
                case "place": placing = true
                case "speech-today": speaking = TalkTopic.all.first
                case "story": path.append("history-deep-1-revolution")
                case "talk": talking = Talk.all.first
                case "picture": picturing = Picture.all.first
                case "live": living = Mission.all.first
                case "film": filming = mind.units.first(where: \.isDeep)
                case "dossier": intake = true
                case "read": reading = Read.all.dropFirst(Stagehand.stage).first
                case "reader": path.append(Stagehand.stage == 1 ? "english-01" : "history-04")
                default: break
                }
            }
            guard Stagehand.screen == "study", studying == nil else { return }
            let pick: [Atom]
            var opening: StudyView.Step.Kind? = .ask
            switch Stagehand.stage {
            case 6: pick = mind.atoms.filter { $0.image != nil }; opening = nil
            case 7: pick = mind.atoms.filter { $0.world == .english }; opening = .match
            case 8: pick = mind.atoms.filter { $0.world == .history }.shuffled(); opening = .order
            case 9: pick = mind.atoms.filter { $0.generator.map(MathPicture.has) ?? false }.shuffled(); opening = nil
            case 10: pick = mind.atoms.filter { $0.world == .english }; opening = nil
            case 11: pick = mind.due().filter { mind.state($0.id).bestProbe == .place && $0.why != nil }
            case 13: pick = mind.atoms.filter { $0.id.hasPrefix("m4-") }.shuffled(); opening = nil
            case 14: pick = mind.atoms.filter { ["m5-perUnit", "m5-estimate", "m5-deal"].contains($0.id) }.shuffled()
            case 15: pick = mind.atoms.filter { $0.id.hasPrefix("m5-") && !["m5-perUnit", "m5-estimate", "m5-deal", "m5-compareFrac"].contains($0.id) }.shuffled()
            case 16, 17: pick = mind.atoms.filter { $0.world == .english && $0.audio == nil && $0.lures.count >= 2 }; opening = .ask
            case 12:
                studying = StudyPlan(atoms: mind.drill(), practice: true, endless: true)
                return
            case 1: pick = mind.atoms.filter { $0.world == .math }
            case 2: pick = mind.atoms.filter { $0.world == .english }
            case 3: pick = mind.due()
            case 4: pick = mind.atoms.filter { $0.audio != nil }
            case 5: pick = mind.atoms.filter { $0.image != nil }
            default: pick = mind.fresh(limit: 8); opening = nil
            }
            studying = StudyPlan(atoms: Array(pick.prefix(8)), opening: opening)
        }
    }

    /// A sitting opens with a piece not yet read, while there is one.
    private var unread: Read? { Read.all.first { !Read.done.contains($0.id) }.flatMap { _ in Read.next } }

    /// The length offered first: his own usual sitting once the diary knows
    /// it, shortened when sittings are often left in the middle; else half an hour.
    private var suggested: Int {
        guard let usual = journal.usualMinutes else { return 30 }
        let fitted = (journal.quitRate ?? 0) > 0.4 ? Double(usual) * 0.8 : Double(usual)
        return min(45, max(5, Int((fitted / 5).rounded()) * 5))
    }

    /// The one next step, on glass: a single prominent button, and the other lengths beside it, small.
    private func session(due: Int) -> some View {
        let waiting = !mind.plan(minutes: 10).isEmpty
        let minutes = suggested
        return VStack(alignment: .leading, spacing: 8) {
            Text("הצעד הבא").font(.caption.weight(.heavy)).opacity(0.7)
            Text(!waiting ? "הכול מחוזק להיום" : (due > 0 ? "\(due) זיכרונות לחזק\nוחומר חדש" : "חומר חדש מחכה לך"))
                .font(Gallery.serif(28))
                .lineSpacing(-2)
            Button {
                studying = StudyPlan(atoms: mind.plan(minutes: minutes), read: unread)
            } label: {
                Label("להתחיל · כ־\(minutes) דק׳", systemImage: "play.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.red, text: .white)
            .disabled(!waiting)
            .padding(.top, 4)
            HStack(spacing: 8) {
                ForEach([10, 30].filter { $0 != minutes }, id: \.self) { length in
                    Button("\(length) דק׳") { studying = StudyPlan(atoms: mind.plan(minutes: length), read: unread) }
                        .buttonStyle(.glass)
                        .disabled(!waiting)
                }
                if mind.studiedCount > 0 {
                    Button {
                        studying = StudyPlan(atoms: mind.drill(), practice: true, endless: true)
                    } label: {
                        Label("שינון נטו", systemImage: "repeat").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                }
            }
            .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(Gallery.ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
    }

    /// Whether something of this kind was finished since midnight.
    private func didToday(_ kind: String) -> Bool {
        let start = Calendar.current.startOfDay(for: .now)
        return journal.entries.reversed().prefix { $0.at >= start }.contains { $0.kind == kind && $0.done == true }
    }

    /// One thing to say aloud today. The kind he spends most time on comes
    /// first; a kind he keeps opening and leaving is not pushed at him.
    private var spoken: (kind: String, title: String, detail: String, open: () -> Void)? {
        var offers: [(kind: String, title: String, detail: String, open: () -> Void)] = []
        if let topic = TalkTopic.next {
            offers.append(("speech", "נאום דקה: " + topic.title, "אותו נושא שלוש פעמים, בכל פעם מהר יותר", { speaking = topic }))
        }
        if let mission = Mission.all.first(where: { !Mission.done.contains($0.id) }) ?? Mission.all.randomElement() {
            offers.append(("live", "שיחה חיה: " + mission.title, mission.place, { living = mission }))
        }
        if let picture = Picture.next {
            offers.append(("picture", "לתאר תמונה", "מתארים בקול, והמילים נדלקות", { picturing = picture }))
        }
        if let talk = Talk.next {
            offers.append(("talk", "שיחה מוכנה: " + talk.title, "מקשיבים, חוזרים, ומשחקים תפקיד", { talking = talk }))
        }
        let left = Set(journal.abandoned)
        let liked = journal.minutesByKind.map(\.kind)
        let kept = offers.filter { !left.contains($0.kind) }
        let pool = kept.isEmpty ? offers : kept
        // Without a clear favourite the kinds take turns by the day.
        if let favourite = liked.first(where: { kind in pool.contains { $0.kind == kind } }),
           (Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0) % 3 != 0 {
            return pool.first { $0.kind == favourite }
        }
        guard !pool.isEmpty else { return nil }
        return pool[(Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0) % pool.count]
    }

    /// Today as a short list: remember, read, speak, go deep. Each line is
    /// ticked when done, so the day has a visible end and nothing nags.
    private var dayPlan: some View {
        let goal = 30
        let minutes = mind.minutesToday
        let waiting = !mind.plan(minutes: 10).isEmpty
        let dive = mind.units.first { $0.isDeep && !mind.read.contains($0.id) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("התוכנית להיום").font(Gallery.serif(24))
                Spacer()
                Text("\(minutes) מתוך \(goal) דק׳").font(.footnote.weight(.bold)).foregroundStyle(Gallery.quiet)
                    .contentTransition(.numericText())
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.18))
                    Capsule().fill(minutes >= goal ? Gallery.green : Gallery.accent)
                        .frame(width: box.size.width * min(1, Double(minutes) / Double(goal)))
                }
            }
            .frame(height: 8)

            planRow(done: !waiting && mind.answeredToday > 0, symbol: "brain.head.profile",
                    title: "לחזק ולהוסיף", detail: mind.answeredToday > 0 ? "\(mind.answeredToday) תשובות היום" : "חזרות וחומר חדש, לפי הזיכרון שלך") {
                studying = StudyPlan(atoms: mind.plan(minutes: suggested), read: nil)
            }
            if let read = Read.next {
                planRow(done: didToday("read"), symbol: "text.book.closed.fill",
                        title: "לקרוא: " + read.title, detail: "\(read.minutes) דק׳ · \(Gallery.name(of: read.world))") { reading = read }
            }
            if let offer = spoken {
                planRow(done: ["speech", "live", "picture", "talk"].contains(where: didToday), symbol: "waveform",
                        title: offer.title, detail: offer.detail, action: offer.open)
            }
            if let dive {
                planRow(done: didToday("story") || didToday("film"), symbol: "film.fill",
                        title: "להעמיק: " + dive.title, detail: dive.years) { path.append(dive.id) }
            }
        }
        .padding(18)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
        .padding(.horizontal, 16)
    }

    private func planRow(done: Bool, symbol: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : symbol)
                    .font(.title3)
                    .foregroundStyle(done ? Gallery.green : Gallery.accent)
                    .frame(width: 30)
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.headline).multilineTextAlignment(.leading).lineLimit(2)
                    Text(detail).font(.footnote).foregroundStyle(Gallery.quiet).multilineTextAlignment(.leading).lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.backward").font(.footnote.bold()).foregroundStyle(Gallery.quiet)
            }
            .opacity(done ? 0.55 : 1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The week in three numbers that move every day, instead of one that
    /// stays at zero for a month.
    private var week: some View {
        HStack(spacing: 10) {
            stat("\(mind.learnedThisWeek)", "חדשים השבוע")
            stat(mind.weekAccuracy.map { "\(Int(($0 * 100).rounded()))%" } ?? "–", "הצלחה השבוע")
            stat("\(mind.lockedCount)", "מקובעים לתמיד")
        }
        .padding(.horizontal, 16)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Gallery.display(34)).minimumScaleFactor(0.6).lineLimit(1)
                .foregroundStyle(scheme == .dark ? Gallery.ochre : Gallery.ink)
                .contentTransition(.numericText())
            Text(label).font(.caption).foregroundStyle(Gallery.quiet)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private func detail(for world: Atom.World) -> String {
        let atoms = mind.atoms.filter { $0.world == world }
        if atoms.isEmpty { return "בקרוב" }
        let due = mind.due().filter { $0.world == world }.count
        return due > 0 ? "\(due) לחזרה" : "\(atoms.count) פריטים"
    }
}

/// The atoms of one sitting.
struct StudyPlan: Identifiable {
    let id = UUID()
    var atoms: [Atom]
    /// For photographs: open straight onto one kind of step.
    var opening: StudyView.Step.Kind?
    /// Free practice: answers are logged but never move the schedule early.
    var practice = false
    /// A piece to read before the first question of the sitting.
    var read: Read?
    /// Pure repetition with no end: more of what is already known keeps coming.
    var endless = false
}

/// One deep dive in a list: its picture, its name and whether it was read.
struct DiveRow: View {
    var unit: StudyUnit
    @EnvironmentObject private var mind: Mind

    var body: some View {
        HStack(spacing: 14) {
            if let art = unit.art {
                Image(art).resizable().scaledToFill()
                    .frame(width: 84, height: 84)
                    .clipShape(.rect(cornerRadius: 20))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(unit.title).font(Gallery.serif(20))
                Text(unit.years).font(.footnote).foregroundStyle(Gallery.quiet)
                Text(mind.read.contains(unit.id) ? "נקרא · \(unit.atoms.count) פריטים בזיכרון" : "\((unit.story ?? []).count) פרקים · כ־\(max((unit.story ?? []).count, 1)) דקות")
                    .font(.caption.bold())
                    .foregroundStyle(Gallery.color(of: unit.world))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.backward").foregroundStyle(Gallery.quiet)
        }
        .padding(12)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }
}
