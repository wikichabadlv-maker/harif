import SwiftUI

/// The road of time: every era as a painted banner, and under it its events
/// on one rail, in order. World history and Chabad history share the rail, so
/// it shows at a glance what happened in the world when. An event that was
/// studied is filled in; one that is locked for good carries a star. Nothing
/// is asked here: tap an event and it is simply told.
struct EraRoad: View {
    struct Era: Identifiable {
        var unit: StudyUnit
        var events: [Atom]
        var id: String { unit.id }
    }

    @EnvironmentObject private var mind: Mind
    @StateObject private var voice = Voice()
    @State private var shown: Atom?
    @State private var eras: [Era] = []

    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: []) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("ציר הזמן").font(Gallery.display(60))
                            Text("\(known) מתוך \(total) אירועים כבר אצלך בזיכרון")
                                .font(.subheadline).opacity(0.9)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, minHeight: 330, alignment: .bottomLeading)
                        .foregroundStyle(.white)
                        .background {
                            ZStack {
                                Color(hex: 0x14204A)
                                if Juice.has("art-road") {
                                    Color.clear.overlay { Image("art-road").resizable().scaledToFill() }.clipped()
                                }
                                LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(eras) { era in
                                    Button { withAnimation(Gallery.land) { reader.scrollTo(era.id, anchor: .top) } } label: {
                                        Text(era.unit.title).font(.footnote.weight(.semibold))
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(Gallery.raised, in: .capsule)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.vertical, 14)

                        ForEach(eras) { era in
                            section(era).id(era.id)
                        }
                    }
                    .padding(.bottom, 120)
                }
            }
            .ignoresSafeArea(edges: .top)
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .navigationDestination(for: String.self) { id in
                if let unit = mind.units.first(where: { $0.id == id }) { UnitReader(unit: unit) }
            }
        }
        .sheet(item: $shown) { atom in
            ScrollView {
                LessonCard(atom: atom, voice: voice) { shown = nil }
            }
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .presentationDetents([.medium, .large])
        }
        .onAppear {
            if eras.isEmpty { eras = build() }
            if Stagehand.screen == "road", Stagehand.stage == 1 { shown = eras.first?.events.first { $0.image != nil } ?? eras.first?.events.first }
        }
    }

    private var total: Int { eras.reduce(0) { $0 + $1.events.count } }
    private var known: Int {
        eras.reduce(0) { sum, era in sum + era.events.filter { mind.state($0.id).mastery > .new }.count }
    }

    /// The survey units of history are the eras; dated Chabad atoms from
    /// other units join the era whose years hold them.
    private func build() -> [Era] {
        var eras = mind.units
            .filter { $0.world == .history && !$0.isDeep }
            .map { unit in Era(unit: unit, events: unit.atoms.filter { $0.year != nil }) }
        let taken = Set(eras.flatMap { $0.events.map(\.id) })
        for atom in mind.atoms where atom.world == .chabad && !taken.contains(atom.id) {
            guard let year = atom.year else { continue }
            let home = eras.firstIndex { era in
                let years = era.events.compactMap(\.year)
                return (years.min() ?? Int.max) <= year && year <= (years.max() ?? Int.min)
            }
            if let home { eras[home].events.append(atom) }
        }
        for index in eras.indices {
            eras[index].events.sort { ($0.year ?? 0) < ($1.year ?? 0) }
        }
        return eras
    }

    private func art(of era: Era) -> String? {
        if let art = era.unit.art, Juice.has(art) { return art }
        return era.events.compactMap(\.image).first { Juice.has($0) }
    }

    private func section(_ era: Era) -> some View {
        let studied = era.events.filter { mind.state($0.id).mastery > .new }.count
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: era.unit.id) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(era.unit.years).font(Gallery.display(34))
                    Text(era.unit.title).font(Gallery.serif(28))
                    Text("\(studied) מתוך \(era.events.count) נלמדו").font(.caption.bold()).opacity(0.9)
                }
                .padding(18)
                .frame(maxWidth: .infinity, minHeight: 210, alignment: .bottomLeading)
                .foregroundStyle(.white)
                .background {
                    ZStack {
                        Gallery.blue
                        if let art = art(of: era) {
                            Color.clear.overlay { Image(art).resizable().scaledToFill() }.clipped()
                        }
                        LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: .bottom)
                    }
                }
                .clipShape(.rect(cornerRadius: 28))
                .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 8)

            ForEach(era.events) { atom in
                row(atom)
            }
        }
    }

    private func row(_ atom: Atom) -> some View {
        let mastery = mind.state(atom.id).mastery
        let color = Gallery.color(of: atom.world)
        return Button { shown = atom } label: {
            HStack(alignment: .center, spacing: 10) {
                Text(atom.year?.yearLabel ?? "")
                    .font(.subheadline.weight(.heavy)).monospacedDigit()
                    .foregroundStyle(color)
                    .frame(width: 92, alignment: .trailing)
                    .lineLimit(1).minimumScaleFactor(0.7)
                ZStack {
                    Rectangle().fill(Gallery.quiet.opacity(0.3)).frame(width: 2)
                    if mastery == .locked {
                        Image(systemName: "star.circle.fill").font(.system(size: 20))
                            .foregroundStyle(Gallery.ochre).background(Gallery.paper, in: .circle)
                    } else {
                        Circle().fill(mastery > .new ? color : Gallery.paper)
                            .overlay { Circle().strokeBorder(color, lineWidth: 2.5) }
                            .frame(width: 14, height: 14)
                    }
                }
                .frame(width: 24)
                Text(atom.title ?? atom.cue)
                    .font(.body.weight(mastery > .new ? .semibold : .regular))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                if let image = atom.image, Juice.has(image) {
                    Image(image).resizable().scaledToFill()
                        .frame(width: 52, height: 52)
                        .clipShape(.rect(cornerRadius: 12))
                        .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
