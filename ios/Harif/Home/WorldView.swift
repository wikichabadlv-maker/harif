import SwiftUI

/// One world: its units in order, how far each one has come, and a way to
/// study a single unit instead of the mixed daily sitting.
struct WorldView: View {
    var world: Atom.World
    @EnvironmentObject private var mind: Mind
    @State private var studying: StudyPlan?
    @State private var talking: Talk?
    @State private var reading: Read?
    @State private var placing = Stagehand.screen == "place"

    var body: some View {
        let units = mind.units.filter { $0.world == world || $0.atoms.contains { $0.world == world } }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let art = Gallery.art(of: world) {
                    ArtHeader(image: art, height: 300)
                } else {
                    Gallery.color(of: world).frame(height: 160)
                }
                Text(Gallery.name(of: world))
                    .font(Gallery.display(64))
                    .padding(.horizontal, 20)
                    .padding(.top, -70)

                let known = mind.practice(world)
                Button {
                    studying = StudyPlan(atoms: known, practice: true)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("תרגול חופשי").font(Gallery.serif(21))
                            Text(known.isEmpty ? "ייפתח אחרי הלימוד הראשון בתחום"
                                               : "\(known.count) פריטים מהחלשים ביותר, בלי לשנות את לוח החזרות")
                                .font(.caption).opacity(0.85)
                        }
                        Spacer()
                        Image(systemName: "bolt.fill").font(.title2)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.white)
                    .background(Gallery.color(of: world).opacity(known.isEmpty ? 0.45 : 1), in: .rect(cornerRadius: 24))
                }
                .buttonStyle(.plain)
                .disabled(known.isEmpty)
                .padding(.horizontal, 16)

                if world == .math, mind.atoms.contains(where: { $0.id.hasPrefix("m1-") && mind.state($0.id).mastery == .new }) {
                    Button { placing = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("מבחן מיקום").font(Gallery.serif(21))
                                Text("מדלגים על מה שכבר ידוע לך, ומגיעים מהר לחומר המעניין")
                                    .font(.caption).foregroundStyle(Gallery.quiet)
                            }
                            Spacer()
                            Image(systemName: "forward.fill").font(.title2)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(Gallery.raised, in: .rect(cornerRadius: 24))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }

                let reads = Read.all.filter { $0.world == world }
                if !reads.isEmpty {
                    Text("לקריאה").font(Gallery.serif(24)).padding(.horizontal, 20).padding(.top, 6)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(reads) { read in
                                Button { reading = read } label: { ReadCard(read: read) }.buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }

                if world == .english, !Talk.all.isEmpty {
                    Text("שיחות").font(Gallery.serif(24)).padding(.horizontal, 20).padding(.top, 6)
                    Text("בלי שאלות: מקשיבים, חוזרים בקול, ואז משחקים את התפקיד שלך.")
                        .font(.footnote).foregroundStyle(Gallery.quiet).padding(.horizontal, 20)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Talk.all) { talk in
                                Button { talking = talk } label: { TalkCard(talk: talk) }.buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    Text("יחידות").font(Gallery.serif(24)).padding(.horizontal, 20).padding(.top, 6)
                }

                ForEach(units) { unit in
                    let atoms = unit.atoms.filter { $0.world == world }
                    let progress = mind.progress(atoms)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(unit.title).font(Gallery.serif(21))
                            Spacer()
                            Text("\(atoms.count)").font(.footnote.bold()).foregroundStyle(Gallery.quiet)
                        }
                        Text(unit.years).font(.footnote).foregroundStyle(Gallery.quiet)
                        GeometryReader { box in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Gallery.quiet.opacity(0.2))
                                Capsule().fill(Gallery.color(of: world).opacity(0.45))
                                    .frame(width: box.size.width * progress.studied)
                                Capsule().fill(Gallery.color(of: world))
                                    .frame(width: box.size.width * progress.locked)
                            }
                        }
                        .frame(height: 8)
                        HStack {
                            Text(progress.studied == 0 ? "עוד לא התחלת"
                                 : "\(Int(progress.studied * 100))% נלמדו · \(Int(progress.locked * 100))% מקובעים")
                                .font(.caption).foregroundStyle(Gallery.quiet)
                            Spacer()
                            if atoms.contains(where: { $0.generator == nil }) {
                                NavigationLink(unit.isDeep ? "לקרוא" : "לעיין", value: unit.id).buttonStyle(.glass)
                            }
                            if !unit.isDeep || mind.read.contains(unit.id) {
                                Button("ללמוד") { studying = StudyPlan(atoms: mind.plan(for: unit).filter { $0.world == world }) }
                                    .buttonStyle(.glass)
                                    .disabled(mind.plan(for: unit).isEmpty)
                            }
                        }
                    }
                    .padding(16)
                    .background(Gallery.raised, in: .rect(cornerRadius: 24))
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 120)
        }
        .ignoresSafeArea(edges: .top)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .fullScreenCover(item: $studying) { StudyView(plan: $0) }
        .fullScreenCover(item: $talking) { talk in TalkView(talk: talk).tracked("talk", talk.id) { Talk.done.contains(talk.id) } }
        .fullScreenCover(item: $reading) { read in ReadView(read: read).tracked("read", read.id, world: read.world) { Read.done.contains(read.id) } }
        .fullScreenCover(isPresented: $placing) { PlacementView().tracked("place", "math") }
    }
}

/// A deep dive, read scene by scene like a short illustrated book. Reading it
/// to the end releases its atoms into the daily sittings.
struct StoryView: View {
    var unit: StudyUnit
    @EnvironmentObject private var mind: Mind
    @State private var page = 0
    @State private var studying: StudyPlan?

    var body: some View {
        let scenes = unit.story ?? []
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(scenes.indices, id: \.self) { index in
                    Capsule().fill(index <= page ? Gallery.ink : Gallery.quiet.opacity(0.3)).frame(height: 4)
                }
            }
            .padding(.horizontal, 20).padding(.top, 8)

            TabView(selection: $page) {
                ForEach(Array(scenes.enumerated()), id: \.offset) { index, scene in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if let image = scene.image ?? (index == 0 ? unit.art : nil) {
                                Image(image).resizable().scaledToFill()
                                    .frame(height: 300).frame(maxWidth: .infinity)
                                    .clipShape(.rect(cornerRadius: 30))
                            }
                            if index == 0 {
                                Text(unit.title).font(Gallery.display(46))
                                Text(unit.years).font(Gallery.serif(18)).foregroundStyle(Gallery.accent)
                            }
                            Text(scene.title).font(Gallery.serif(26))
                            Text(scene.text).font(.body).lineSpacing(5)
                        }
                        .padding(20)
                        .padding(.bottom, 40)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            Button {
                if page < scenes.count - 1 {
                    withAnimation(Gallery.land) { page += 1 }
                } else {
                    mind.markRead(unit)
                    studying = StudyPlan(atoms: mind.plan(for: unit))
                }
            } label: {
                Text(page < scenes.count - 1 ? "הלאה" : "לזכור את זה")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.accent, text: Gallery.onAccent)
            .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(item: $studying) { StudyView(plan: $0) }
    }
}

/// A survey unit laid out to be read at leisure, with no questions: every
/// fact in order, with its year, its story and its reason.
struct UnitReader: View {
    var unit: StudyUnit
    @EnvironmentObject private var mind: Mind
    @StateObject private var voice = Voice()

    var body: some View {
        let atoms = unit.atoms.filter { $0.generator == nil }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(unit.title).font(Gallery.display(44)).padding(.top, 8)
                Text(unit.years).font(Gallery.serif(18)).foregroundStyle(Gallery.color(of: unit.world))
                ForEach(atoms) { atom in
                    VStack(alignment: .leading, spacing: 8) {
                        if let image = atom.image {
                            Image(image).resizable().scaledToFill()
                                .frame(height: 190).frame(maxWidth: .infinity)
                                .clipShape(.rect(cornerRadius: 18))
                        }
                        HStack(alignment: .firstTextBaseline) {
                            if let year = atom.year {
                                Text(year.yearLabel).font(Gallery.display(24))
                                    .foregroundStyle(Gallery.color(of: atom.world))
                            }
                            Spacer()
                            Circle().fill(mind.state(atom.id).mastery == .locked ? Gallery.green
                                          : (mind.state(atom.id).mastery > .new ? Gallery.ochre : Gallery.quiet.opacity(0.3)))
                                .frame(width: 10, height: 10)
                        }
                        if atom.audio != nil || atom.world == .english {
                            let text = atom.audio ?? atom.answer
                            HStack(alignment: .top) {
                                Text(text).font(Gallery.serif(20))
                                    .environment(\.layoutDirection, .leftToRight)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Button { voice.say(text) } label: { Image(systemName: "speaker.wave.2.fill") }
                                    .buttonStyle(.glass)
                            }
                            Text(atom.audio != nil ? atom.answer : (atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue))
                                .foregroundStyle(Gallery.quiet)
                        } else {
                            Text(atom.title ?? atom.cue).font(Gallery.serif(21))
                            if atom.answer != atom.title, atom.answer != atom.year.map(String.init) {
                                Text(atom.answer).bold()
                            }
                        }
                        if let hook = atom.hook { Text(hook).font(.callout) }
                        if let why = atom.why { Text(why).font(.callout).foregroundStyle(Gallery.quiet) }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Gallery.raised, in: .rect(cornerRadius: 24))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
    }
}
