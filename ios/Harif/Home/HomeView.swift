import SwiftUI

struct HomeView: View {
    var opened = true

    @EnvironmentObject private var library: Library
    @Namespace private var space
    @State private var shown = false
    @State private var path: [Route] = []
    @State private var counted = 0

    enum Route: Hashable {
        case session(Length)
        case realm(Realm)
        case more
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    Text("העולמות")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .shine()
                        .arrives(shown, order: 3)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                        ForEach(Array(Realm.allCases.enumerated()), id: \.element) { index, realm in
                            realmCard(realm, index)
                                .arrives(shown, order: 4 + index)
                        }
                        moreCard
                            .arrives(shown, order: 4 + Realm.allCases.count)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background {
                Aurora(tones: Palette.night, speed: 0.8)
                    .ignoresSafeArea()
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .session(let length):
                    SessionView(length: length)
                        .navigationTransition(.zoom(sourceID: "hero", in: space))
                case .realm(let realm):
                    RealmView(realm: realm)
                        .navigationTransition(.zoom(sourceID: realm.id, in: space))
                case .more:
                    MoreView()
                        .navigationTransition(.zoom(sourceID: "more", in: space))
                }
            }
        }
        .onChange(of: opened, initial: true) { _, value in
            guard value else { return }
            shown = true
            withAnimation(.spring(duration: 1.4, bounce: 0.2).delay(0.5)) { counted = library.due().count }
            switch Stagehand.screen {
            case "session": path = [.session(.full)]
            case "realm": path = [.realm(.english)]
            case "more": path = [.more]
            default: break
            }
        }
    }

    private var hello: String {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "בוקר טוב"
        case 12..<17: "צהריים טובים"
        case 17..<21: "ערב טוב"
        default: "לילה טוב"
        }
    }

    // MARK: The sky and today's session

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "he"))))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                Text(hello)
                    .font(.system(size: 46, weight: .black, design: .rounded))
                    .shine()
            }
            .padding(.top, 6)
            .arrives(shown, order: 0)

            Sky(items: library.items, strength: { library.strength(of: $0) })
                .frame(height: 300)
                .padding(.horizontal, -20)
                .scaleEffect(shown ? 1 : 0.3)
                .opacity(shown ? 1 : 0)
                .animation(.spring(duration: 1.6, bounce: 0.25).delay(0.15), value: shown)
                .visualEffect { content, proxy in
                    // The galaxy sinks back and dims as the page scrolls over it.
                    let moved = min(0, proxy.frame(in: .scrollView).minY - 90)
                    return content
                        .scaleEffect(1 + moved / 900)
                        .opacity(1 + moved / 260)
                        .blur(radius: -moved / 40)
                }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(counted)")
                        .font(.system(size: 64, weight: .black, design: .rounded))
                        .contentTransition(.numericText(value: Double(counted)))
                        .shine()
                    Text(counted == 0 ? "הכול בזיכרון" : "כוכבים מחכים לך")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }
                Text("כל כוכב הוא דבר שלמדת. כוכב שמהבהב מבקש חזרה, רגע לפני שיישכח.")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.75))
                GlassEffectContainer(spacing: 12) {
                    HStack(spacing: 12) {
                        start(.full, "חצי שעה", "play.fill")
                        start(.short, "עשר דקות", "hare.fill")
                    }
                }
                .padding(.top, 4)
            }
            .arrives(shown, order: 2)
            .matchedTransitionSource(id: "hero", in: space)
        }
    }

    private func start(_ length: Length, _ title: String, _ symbol: String) -> some View {
        Button {
            path.append(.session(length))
        } label: {
            Label(title, systemImage: symbol)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.glassProminent)
        .tint(length == .full ? Palette.night[2].opacity(0.85) : Palette.night[1].opacity(0.85))
    }

    // MARK: Realms

    private func realmCard(_ realm: Realm, _ index: Int) -> some View {
        Button {
            path.append(.realm(realm))
        } label: {
            tile(symbol: realm.symbol, title: realm.name,
                 line: library.count(in: realm) == 0 ? "בקרוב" : "\(library.count(in: realm)) כוכבים",
                 tones: realm.tones, seed: Double(index))
        }
        .buttonStyle(.pressable)
        .floats(Double(index) * 0.7)
        .matchedTransitionSource(id: realm.id, in: space)
    }

    private var moreCard: some View {
        Button {
            path.append(.more)
        } label: {
            tile(symbol: "infinity", title: "עוד", line: "להמשיך בלי הגבלה",
                 tones: [Color(hex: 0x151538), Color(hex: 0x4B4BD6), Color(hex: 0xF27BD0)], seed: 9)
        }
        .buttonStyle(.pressable)
        .floats(3.3)
        .matchedTransitionSource(id: "more", in: space)
    }

    /// A small window into a realm: its own nebula, under a holographic sheen.
    private func tile(symbol: String, title: String, line: String, tones: [Color], seed: Double) -> some View {
        ZStack(alignment: .bottomLeading) {
            Aurora(tones: tones, speed: 1.4 + seed * 0.15, energy: 1.5)
                .foil(strength: 0.45)
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: tones[2], radius: 14)
                    .symbolEffect(.breathe.plain.byLayer)
                Spacer(minLength: 20)
                Text(title)
                    .font(.system(.title3, design: .rounded, weight: .heavy))
                    .foregroundStyle(.white)
                Text(line)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 158)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05), tones[2].opacity(0.4)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2)
        }
        .shadow(color: tones[1].opacity(0.55), radius: 22, y: 12)
    }
}

/// One realm from the inside: what is in it and how firmly each item is held.
struct RealmView: View {
    let realm: Realm
    @EnvironmentObject private var library: Library
    @State private var shown = false

    private var items: [Item] { library.items.filter { $0.realm == realm } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    ZStack {
                        Pulse(color: realm.tones[2])
                            .frame(width: 150, height: 150)
                        Image(systemName: realm.symbol)
                            .font(.system(size: 54, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(color: realm.tones[2], radius: 20)
                            .symbolEffect(.bounce, value: shown)
                    }
                    .frame(maxWidth: .infinity)
                    Text(realm.name)
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .shine(realm.tones)
                }
                .arrives(shown, order: 0)

                if items.isEmpty {
                    Text("התוכן של העולם הזה ייכנס בשלב שלו בבנייה.")
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.top, 8)
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    row(item)
                        .arrives(shown, order: index + 1)
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background {
            Aurora(tones: realm.tones, energy: 1.2)
                .ignoresSafeArea()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { shown = true }
    }

    private func row(_ item: Item) -> some View {
        let strength = library.strength(of: item)
        return VStack(alignment: .leading, spacing: 10) {
            Text(item.prompt)
                .font(.headline)
                .foregroundStyle(.white)
            HStack(spacing: 10) {
                Capsule()
                    .fill(.white.opacity(0.16))
                    .overlay(alignment: .leading) {
                        GeometryReader { box in
                            Capsule()
                                .fill(LinearGradient(colors: [realm.tones[2], .white], startPoint: .leading, endPoint: .trailing))
                                .frame(width: box.size.width * (shown ? max(strength, 0.03) : 0))
                                .shadow(color: realm.tones[2], radius: 6)
                                .animation(.spring(duration: 1.1, bounce: 0.25).delay(0.3), value: shown)
                        }
                    }
                    .frame(height: 7)
                Text(item.reviews == 0 ? "חדש" : "\(Int((strength * 100).rounded()))%")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 44, alignment: .trailing)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPane(cornerRadius: 22)
    }
}
