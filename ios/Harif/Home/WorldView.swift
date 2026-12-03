import SwiftUI

/// One world: its units in order, how far each one has come, and a way to
/// study a single unit instead of the mixed daily sitting.
struct WorldView: View {
    var world: Atom.World
    @EnvironmentObject private var mind: Mind
    @State private var studying: StudyPlan?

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
                            if unit.isDeep && !mind.read.contains(unit.id) {
                                NavigationLink("לקרוא", value: unit.id).buttonStyle(.glass)
                            } else {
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
