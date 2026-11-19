import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var library: Library
    @Namespace private var space
    @State private var shown = false
    @State private var path: [Route] = []

    enum Route: Hashable {
        case session(Length)
        case realm(Realm)
        case more
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    greeting
                        .arrives(shown, order: 0)
                    hero
                        .arrives(shown, order: 1)
                    Text("העולמות")
                        .font(.title2.weight(.heavy))
                        .padding(.top, 6)
                        .arrives(shown, order: 2)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                        ForEach(Array(Realm.allCases.enumerated()), id: \.element) { index, realm in
                            realmCard(realm)
                                .arrives(shown, order: 3 + index)
                        }
                        moreCard
                            .arrives(shown, order: 3 + Realm.allCases.count)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(backdrop)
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
        .onAppear {
            shown = true
            switch Stagehand.screen {
            case "session": path = [.session(.full)]
            case "realm": path = [.realm(.english)]
            case "more": path = [.more]
            default: break
            }
        }
    }

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground)
            Aurora(tones: Palette.night, speed: 0.6)
                .frame(height: 330)
                .mask(LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom))
                .opacity(0.55)
        }
        .ignoresSafeArea()
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "he"))))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(hello)
                .font(.system(size: 40, weight: .heavy, design: .rounded))
        }
        .padding(.top, 8)
    }

    private var hello: String {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "בוקר טוב"
        case 12..<17: "צהריים טובים"
        case 17..<21: "ערב טוב"
        default: "לילה טוב"
        }
    }

    // MARK: Today's session

    private var hero: some View {
        let due = library.due().count
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("הסשן של היום")
                    .font(.footnote.weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.2), in: Capsule())
                Spacer()
                Image(systemName: "sparkles")
                    .font(.title2)
                    .symbolEffect(.variableColor.iterative.reversing)
            }
            Spacer(minLength: 36)
            Text(due == 0 ? "הכול בזיכרון" : "\(due) פריטים מחכים")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .contentTransition(.numericText())
            Text("חצי מהזמן אנגלית מדוברת, ואחריה סיפור, חזרות ומתמטיקה.")
                .font(.callout)
                .opacity(0.85)
            Strip(count: Length.full.stages.count, current: 0, fill: 0)
                .padding(.vertical, 4)
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    start(.full, "חצי שעה", "play.fill")
                    start(.short, "עשר דקות", "hare.fill")
                }
            }
        }
        .foregroundStyle(.white)
        .padding(22)
        .background {
            ZStack {
                Aurora(tones: Palette.night)
                Fireflies(count: 22)
            }
            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        }
        .shadow(color: Palette.night[1].opacity(0.45), radius: 28, y: 16)
        .matchedTransitionSource(id: "hero", in: space)
    }

    private func start(_ length: Length, _ title: String, _ symbol: String) -> some View {
        Button {
            path.append(.session(length))
        } label: {
            Label(title, systemImage: symbol)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        }
        .buttonStyle(.glass)
    }

    // MARK: Realms

    private func realmCard(_ realm: Realm) -> some View {
        Button {
            path.append(.realm(realm))
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: realm.symbol)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(realm.gradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .shadow(color: realm.tint.opacity(0.5), radius: 10, y: 6)
                Spacer(minLength: 8)
                Text(realm.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(library.count(in: realm) == 0 ? "בקרוב" : "\(library.count(in: realm)) פריטים")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .leading)
            .padding(16)
            .glassPane(cornerRadius: 26, tint: realm.tint)
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: realm.id, in: space)
    }

    private var moreCard: some View {
        Button {
            path.append(.more)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "infinity")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(LinearGradient(colors: [Palette.night[2], Palette.night[1]], startPoint: .top, endPoint: .bottom),
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                Spacer(minLength: 8)
                Text("עוד")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("להמשיך בלי הגבלה")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .leading)
            .padding(16)
            .glassPane(cornerRadius: 26)
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: "more", in: space)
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
                ZStack(alignment: .bottomLeading) {
                    Aurora(tones: realm.tones)
                    Fireflies(count: 18)
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: realm.symbol)
                            .font(.system(size: 44, weight: .bold))
                            .symbolEffect(.bounce, value: shown)
                        Text(realm.name)
                            .font(.system(size: 38, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(22)
                }
                .frame(height: 230)
                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))

                if items.isEmpty {
                    Text("התוכן של העולם הזה ייכנס בשלב שלו בבנייה.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    row(item)
                        .arrives(shown, order: index)
                }
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { shown = true }
    }

    private func row(_ item: Item) -> some View {
        let strength = library.strength(of: item)
        return VStack(alignment: .leading, spacing: 8) {
            Text(item.prompt)
                .font(.headline)
            HStack(spacing: 10) {
                Capsule()
                    .fill(realm.tint.opacity(0.18))
                    .overlay(alignment: .leading) {
                        GeometryReader { box in
                            Capsule()
                                .fill(realm.gradient)
                                .frame(width: box.size.width * (shown ? strength : 0))
                                .animation(.spring(duration: 0.9, bounce: 0.2).delay(0.15), value: shown)
                        }
                    }
                    .frame(height: 7)
                Text(item.reviews == 0 ? "חדש" : "\(Int((strength * 100).rounded()))%")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
