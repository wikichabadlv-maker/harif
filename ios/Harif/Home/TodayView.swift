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
    /// The sealed dossier of material for a test (see Intake/).
    @State private var intake = false

    var body: some View {
        let due = mind.due().count
        NavigationStack(path: $path) {
            ScrollView {
                ZStack(alignment: .top) {
                    ArtHeader(image: scheme == .dark ? "art-c4-arrest" : "art-h4-retreat")
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.footnote.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .glassEffect(.regular, in: .capsule)
                            .padding(.top, 70)
                        Spacer(minLength: 120)
                        session(due: due)
                    }
                    .padding(.horizontal, 16)
                }

                VStack(alignment: .leading, spacing: 18) {
                    Button { intake = true } label: { DossierCard() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    HStack(alignment: .lastTextBaseline, spacing: 12) {
                        Text("\(mind.lockedCount)")
                            .font(Gallery.display(64))
                            .foregroundStyle(scheme == .dark ? Gallery.ochre : Gallery.ink)
                            .contentTransition(.numericText())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("מקובעים לטווח ארוך").foregroundStyle(Gallery.quiet)
                            Text(mind.studiedCount == 0
                                 ? "מתחילים היום"
                                 : "תחזית זכירה \(Int((mind.forecast() * 100).rounded()))%").bold()
                        }
                        .font(.subheadline)
                    }
                    .padding(.horizontal, 22)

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

                    if let read = Read.next {
                        Text("קריאה של היום").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                        Button { reading = read } label: { ReadCard(read: read, wide: true) }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Read.all.filter { $0.id != read.id }) { other in
                                    Button { reading = other } label: { ReadCard(read: other) }.buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }

                    if !Mission.all.isEmpty {
                        Text("שיחה חיה").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                        Text("מדברים באנגלית עם דמות שעונה למה שאמרת. הטעויות שלך נכנסות לחזרות.")
                            .font(.footnote).foregroundStyle(Gallery.quiet).padding(.horizontal, 22)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Mission.all) { mission in
                                    Button { living = mission } label: { MissionCard(mission: mission) }.buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }

                    if let picture = Picture.next {
                        Text("תמונה של היום").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                        Button { picturing = picture } label: { PictureCard(picture: picture) }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                    }

                    if let talk = Talk.next {
                        Text("שיחה של היום").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                        Button { talking = talk } label: { TalkCard(talk: talk, wide: true) }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                    }

                    let dives = mind.units.filter(\.isDeep)
                    if !dives.isEmpty {
                        Text("העמקות").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 6)
                        ForEach(dives) { unit in
                            HStack(spacing: 10) {
                                NavigationLink(value: unit.id) { DiveRow(unit: unit) }
                                    .buttonStyle(.plain)
                                // The same story as a film: moving pictures, a voice and captions.
                                Button { filming = unit } label: {
                                    Image(systemName: "play.fill").font(.title3).padding(10)
                                }
                                .buttonStyle(.glass)
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 120)
            }
            .ignoresSafeArea(edges: .top)
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .navigationDestination(for: Atom.World.self) { WorldView(world: $0) }
            .navigationDestination(for: String.self) { id in
                if let unit = mind.units.first(where: { $0.id == id }) {
                    if unit.isDeep { StoryView(unit: unit) } else { UnitReader(unit: unit) }
                }
            }
        }
        .fullScreenCover(item: $studying) { plan in
            StudyView(plan: plan)
        }
        .fullScreenCover(item: $talking) { TalkView(talk: $0) }
        .fullScreenCover(item: $picturing) { PictureTalk(picture: $0) }
        .fullScreenCover(item: $living) { LiveTalk(mission: $0) }
        .fullScreenCover(item: $filming) { FilmView(unit: $0) }
        .fullScreenCover(item: $reading) { ReadView(read: $0) }
        .fullScreenCover(isPresented: $intake) { DossierView() }
        .task { mind.maintain() }
        .onAppear {
            // Photograph hook: open straight onto one kind of question.
            if path.isEmpty {
                switch Stagehand.screen {
                case "world": path.append(Atom.World.allCases[min(Stagehand.stage, 3)])
                case "place": path.append(Atom.World.math)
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

    private func session(due: Int) -> some View {
        let waiting = !mind.plan(minutes: 10).isEmpty
        return VStack(alignment: .leading, spacing: 6) {
            Text("הסשן של היום").font(.caption.weight(.heavy)).opacity(0.7)
            Text(!waiting ? "הכול מחוזק להיום" : (due > 0 ? "\(due) זיכרונות לחזק\nוחומר חדש" : "חומר חדש מחכה לך"))
                .font(Gallery.serif(28))
                .lineSpacing(-2)
            HStack(spacing: 10) {
                Spacer()
                Button("10 דק׳") { studying = StudyPlan(atoms: mind.plan(minutes: 10), read: unread) }
                    .buttonStyle(.glass)
                Button("30 דק׳") { studying = StudyPlan(atoms: mind.plan(minutes: 30), read: unread) }
                    .prominent(Gallery.red, text: .white)
            }
            .font(.headline)
            .disabled(!waiting)
            .padding(.top, 6)
            if mind.studiedCount > 0 {
                Button {
                    studying = StudyPlan(atoms: mind.drill(), practice: true, endless: true)
                } label: {
                    Label("שינון נטו: רק מה שכבר למדת, בלי הגבלת זמן", systemImage: "repeat")
                        .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .padding(.top, 4)
            }
        }
        .foregroundStyle(Gallery.ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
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
