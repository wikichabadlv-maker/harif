import SwiftUI

// MARK: - Moving things

/// Slow cloud shadows and a few birds crossing the town.
struct CityWeather: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                Canvas { g, size in
                    for index in 0..<4 {
                        let seed = Double(index)
                        let speed = 0.008 + seed * 0.003
                        let p = (t * speed + seed * 0.37).truncatingRemainder(dividingBy: 1)
                        let width = size.width * (0.7 + seed * 0.12)
                        let x = -width + p * (size.width + 2 * width)
                        let y = size.height * (0.24 + seed * 0.19)
                        let rect = CGRect(x: x, y: y, width: width, height: width * 0.36)
                        g.fill(Path(ellipseIn: rect), with: .color(.black.opacity(0.13)))
                    }
                }
                .blur(radius: 26)
                Canvas { g, size in
                    for index in 0..<3 {
                        let seed = Double(index)
                        let p = (t * (0.028 + seed * 0.006) + seed * 0.41).truncatingRemainder(dividingBy: 1)
                        let x = size.width * 1.1 - p * size.width * 1.3
                        let y = size.height * (0.2 + seed * 0.07) + sin(t * 0.7 + seed) * 8
                        let flap = sin(t * 7 + seed * 2) * 4
                        var bird = Path()
                        bird.move(to: CGPoint(x: x - 7, y: y - flap))
                        bird.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - 3, y: y - 3 - flap))
                        bird.addQuadCurve(to: CGPoint(x: x + 7, y: y - flap), control: CGPoint(x: x + 3, y: y - 3 - flap))
                        g.stroke(bird, with: .color(.black.opacity(0.55)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    }
                }
            }
        }
    }
}

/// Puffs rising from a workshop's chimney.
struct CitySmoke: View {
    var dark = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { context in
            Canvas { g, size in
                let t = context.date.timeIntervalSinceReferenceDate
                for index in 0..<6 {
                    let seed = Double(index)
                    let p = (t * 0.22 + seed / 6).truncatingRemainder(dividingBy: 1)
                    let radius = size.width * (0.08 + 0.2 * p)
                    let x = size.width * 0.4 + sin(p * 4 + seed) * size.width * 0.06 + p * size.width * 0.28
                    let y = size.height * (1 - p)
                    let fade = (1 - p) * min(1, p * 5)
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    g.fill(Path(ellipseIn: rect), with: .color((dark ? Color(white: 0.25) : .white).opacity(0.55 * fade)))
                }
            }
        }
        .blur(radius: 3)
        .allowsHitTesting(false)
    }
}

/// A short flourish on one plot: dust when a building lands, stars on an
/// upgrade, a number floating up from a collected bag.
struct CityBurst: View {
    var sort: City.Burst.Sort
    var size: Double
    @State private var go = false

    var body: some View {
        ZStack {
            switch sort {
            case .dust:
                ForEach(0..<8, id: \.self) { index in
                    let side = index % 2 == 0 ? 1.0 : -1.0
                    let reach = size * (0.3 + 0.07 * Double(index))
                    Circle()
                        .fill(Color(hex: 0xEADBB8))
                        .frame(width: size * 0.2, height: size * 0.2)
                        .scaleEffect(go ? 1.5 : 0.3)
                        .offset(x: go ? side * reach : 0, y: size * 0.34 - (go ? size * 0.05 * Double(index % 3) : 0))
                        .opacity(go ? 0 : 0.9)
                }
            case .sparkle:
                ForEach(0..<9, id: \.self) { index in
                    let angle = Double(index) / 9 * 2 * .pi
                    Image(systemName: "sparkle")
                        .font(.system(size: size * 0.16, weight: .black))
                        .foregroundStyle(index % 2 == 0 ? Gallery.ochre : .white)
                        .scaleEffect(go ? 0.3 : 1.2)
                        .offset(x: go ? cos(angle) * size * 0.62 : 0, y: go ? sin(angle) * size * 0.62 : 0)
                        .opacity(go ? 0 : 1)
                }
            case .pop(let text):
                Text(text)
                    .font(Gallery.display(24))
                    .foregroundStyle(Gallery.ochre)
                    .shadow(color: .black.opacity(0.8), radius: 3, y: 1)
                    .offset(y: go ? -size * 0.75 : -size * 0.3)
                    .scaleEffect(go ? 1.25 : 0.7)
                    .opacity(go ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeOut(duration: 1.1)) { go = true } }
    }
}

/// The beating dot on the messenger's banner.
struct CityPulse: View {
    @State private var wide = false

    var body: some View {
        ZStack {
            Circle().fill(Gallery.red.opacity(0.35)).frame(width: 34, height: 34).scaleEffect(wide ? 1.25 : 0.7)
            Image(systemName: "envelope.badge.fill").font(.headline).foregroundStyle(Gallery.red)
        }
        .onAppear { withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { wide = true } }
    }
}

// MARK: - Cards

/// The paper card that events and new ages are told on.
private struct CityPaper<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content }
                    .foregroundStyle(Juice.ink)
                    .padding(18)
                    .background(Juice.paper, in: .rect(cornerRadius: 28))
                    .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 70)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .environment(\.colorScheme, .light)
    }
}

/// A painted scene when the art is there, and a drawn emblem when it is not.
private struct CityScene: View {
    var image: String
    var symbol: String
    var tint: Color

    var body: some View {
        ZStack {
            if Juice.has(image) {
                Color.clear.overlay { Image(image).resizable().scaledToFill() }
            } else {
                LinearGradient(colors: [tint.opacity(0.9), tint.opacity(0.45), Color(hex: 0x2B2218)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: symbol)
                    .font(.system(size: 76, weight: .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
            }
        }
        .frame(height: 180)
        .clipShape(.rect(cornerRadius: 20))
    }
}

/// A dilemma a real town once faced: two rulings, what came of yours,
/// and what really happened.
struct CityEventCard: View {
    @ObservedObject var city: City
    var event: CityLore.Event
    var close: () -> Void

    static let symbols: [String: String] = [
        "caravan": "shippingbox.fill", "drought": "sun.max.fill", "well": "drop.fill", "plague": "cross.case.fill",
        "fair": "flag.2.crossed.fill", "fire": "flame.fill", "cholera": "drop.triangle.fill", "strike": "person.3.fill",
        "rail": "tram.fill", "school": "graduationcap.fill", "blackout": "bolt.slash.fill", "cars": "car.2.fill",
    ]

    private var tint: Color { [Gallery.ochre, Gallery.red, Gallery.blue, Gallery.green][event.era] }

    var body: some View {
        CityPaper {
            CityScene(image: event.image, symbol: Self.symbols[event.id] ?? "scroll.fill", tint: tint)
            VStack(alignment: .leading, spacing: 4) {
                Text(CityKind.eras[event.era]).font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text(event.title).font(Gallery.serif(30))
            }
            if let verdict = city.verdict {
                let choice = event.choices[verdict.choice]
                Text(choice.outcome).font(.body.weight(.medium)).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if verdict.coins != 0 {
                        mark("circle.hexagongrid.circle.fill", (verdict.coins > 0 ? "+" : "−") + City.short(abs(verdict.coins)), good: verdict.coins > 0)
                    }
                    if choice.spirit != 0 {
                        mark(choice.spirit > 0 ? "face.smiling.inverse" : "cloud.rain.fill",
                             choice.spirit > 0 ? "העיר שמחה" : "העיר רוטנת", good: choice.spirit > 0)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Label("מה קרה באמת", systemImage: "book.closed.fill")
                        .font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                    Text(event.truth).font(.callout).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Juice.ink.opacity(0.07), in: .rect(cornerRadius: 18))
                Button(action: close) {
                    Text("הלאה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Juice.ink, text: Juice.paper)
            } else {
                Text(event.text).font(.body.weight(.medium)).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                Text("מה תחליט, כבוד ראש העיר?").font(.subheadline.weight(.heavy)).opacity(0.6)
                ForEach(event.choices.indices, id: \.self) { index in
                    let choice = event.choices[index]
                    let coins = city.stake(choice)
                    Button { city.decide(index) } label: {
                        HStack {
                            Text(choice.label).font(.headline).multilineTextAlignment(.leading)
                            Spacer()
                            if coins != 0 {
                                Label((coins > 0 ? "+" : "−") + City.short(abs(coins)), systemImage: "circle.hexagongrid.circle.fill")
                                    .font(.subheadline.weight(.black)).monospacedDigit()
                            }
                        }
                        .foregroundStyle(Juice.ink)
                        .padding(.horizontal, 16).padding(.vertical, 14)
                        .background(index == 0 ? Gallery.ochre : Gallery.ochre.opacity(0.4), in: .rect(cornerRadius: 18))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func mark(_ icon: String, _ text: String, good: Bool) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline.weight(.heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(good ? Gallery.green : Gallery.red, in: .capsule)
    }
}

/// The page that opens an age: what a town of that time was like.
struct CityEraCard: View {
    var era: Int
    var close: () -> Void

    private var kinds: [CityKind] { CityKind.all.filter { $0.era == era } }

    var body: some View {
        CityPaper {
            if Juice.has("city-era-\(era)") {
                CityScene(image: "city-era-\(era)", symbol: "building.columns.fill", tint: Gallery.ochre)
            } else {
                HStack(alignment: .bottom, spacing: -14) {
                    ForEach(kinds.filter { Juice.has($0.art) }.prefix(4)) { kind in
                        Image(kind.art).resizable().scaledToFit()
                            .frame(height: kind.role == .wonder ? 150 : 104)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 160, alignment: .bottom)
                .padding(.vertical, 10)
                .background(LinearGradient(colors: [Color(hex: 0xE9C877), Color(hex: 0x9DB16A)], startPoint: .top, endPoint: .bottom),
                            in: .rect(cornerRadius: 20))
                .environment(\.layoutDirection, .leftToRight)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(era == 0 ? "כאן מתחילים" : "עידן חדש").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text(CityLore.era[era].title).font(Gallery.serif(32))
            }
            Text(CityLore.era[era].text).font(.body.weight(.medium)).lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            Text("לבנייה: " + kinds.map(\.name).joined(separator: " · "))
                .font(.footnote.weight(.semibold)).opacity(0.65)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: close) {
                Text(era == 0 ? "לבנות עיר" : "קדימה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Juice.ink, text: Juice.paper)
        }
    }
}

// MARK: - The town's book

/// Everything the mayor has uncovered: each kind of building with its
/// history, the ages, and the events the town has lived through.
struct CityBook: View {
    @ObservedObject var city: City
    @Environment(\.dismiss) private var dismiss
    @State private var open: String?

    private var known: Set<String> { Set(city.state.known ?? []) }
    private var lived: [CityLore.Event] {
        let ids = city.state.events ?? []
        return ids.compactMap { id in CityLore.events.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ספר העיר").font(Gallery.serif(34))
                        Text("\(known.count) מתוך \(CityKind.all.count) בניינים · \(lived.count) מתוך \(CityLore.events.count) אירועים")
                            .font(.footnote.weight(.semibold)).opacity(0.7)
                    }
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                }
                ForEach(0..<4, id: \.self) { era in chapter(era) }
                if !lived.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("מה עבר על העיר").font(Gallery.serif(24))
                        ForEach(lived) { event in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(event.title).font(.headline)
                                Text(event.truth).font(.callout).lineSpacing(3).opacity(0.85)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.1), in: .rect(cornerRadius: 18))
                        }
                    }
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .onAppear { if Stagehand.screen == "city" { open = "a-gate" } }
    }

    @ViewBuilder private func chapter(_ era: Int) -> some View {
        let kinds = CityKind.all.filter { $0.era == era }
        let reached = era <= city.state.era
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(CityLore.era[era].title).font(Gallery.serif(24))
                Spacer()
                if !reached { Image(systemName: "lock.fill").opacity(0.5) }
            }
            if reached {
                Text(CityLore.era[era].text).font(.callout).lineSpacing(3).opacity(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("ייפתח כשהעיר תגיע לעידן הזה.").font(.callout).opacity(0.5)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(kinds) { kind in tile(kind) }
            }
            if let open, let kind = kinds.first(where: { $0.id == open }), let lore = CityLore.building[open] {
                VStack(alignment: .leading, spacing: 6) {
                    Text(kind.name).font(.headline)
                    Text(lore).font(.callout).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Juice.ink)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Juice.paper, in: .rect(cornerRadius: 18))
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }
        }
    }

    private func tile(_ kind: CityKind) -> some View {
        let found = known.contains(kind.id)
        return Button {
            guard found else { return }
            Juice.tap(.light)
            withAnimation(Gallery.snap) { open = open == kind.id ? nil : kind.id }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if Juice.has(kind.art) {
                        Image(kind.art).resizable().scaledToFit()
                            .colorMultiply(found ? .white : .black)
                            .opacity(found ? 1 : 0.35)
                    }
                    if !found { Image(systemName: "questionmark").font(.title2.bold()).opacity(0.8) }
                }
                .frame(height: 64)
                Text(found ? kind.name : "עוד לא נבנה")
                    .font(.caption2.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                    .opacity(found ? 1 : 0.5)
            }
            .padding(6)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(open == kind.id ? 0.24 : 0.09), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
