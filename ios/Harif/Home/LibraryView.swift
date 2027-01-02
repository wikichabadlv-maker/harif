import SwiftUI

/// Everything that is chosen rather than scheduled: pieces to read, deep
/// dives and films, talks, pictures and live conversations, the one-minute
/// talks and the road of time. The home screen keeps only the next step;
/// the choice lives here, ordered by kind, each kind showing what is not yet done first.
struct LibraryView: View {
    @EnvironmentObject private var mind: Mind
    @State private var path = NavigationPath()
    @State private var reading: Read?
    @State private var talking: Talk?
    @State private var picturing: Picture?
    @State private var living: Mission?
    @State private var filming: StudyUnit?
    @State private var speaking: TalkTopic?
    @State private var road = false
    @State private var course = false
    @State private var studio = false
    @State private var book = false
    @State private var faces = false
    @State private var arena = false
    @State private var shelf: Shelf = .all

    enum Shelf: String, CaseIterable, Identifiable {
        case all = "הכול", read = "לקרוא", speak = "לדבר", watch = "לצפות"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("ספרייה").font(Gallery.display(56)).padding(.horizontal, 22).padding(.top, 8)
                    Text("מה שבוחרים לפי מצב הרוח. מה שעוד לא עשית מופיע ראשון.")
                        .font(.subheadline).foregroundStyle(Gallery.quiet).padding(.horizontal, 22)

                    Button { arena = true } label: { ArenaBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    courseBanner
                    Button { book = true } label: { BookBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    Button { faces = true } label: { FacesBanner() }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)

                    Picker("מדף", selection: $shelf) {
                        ForEach(Shelf.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    if shelf == .all || shelf == .watch { roadBanner }
                    if shelf == .all || shelf == .read { reads }
                    if shelf == .all || shelf == .watch || shelf == .read { dives }
                    if shelf == .all || shelf == .speak { speeches; missions; pictures; talks }
                }
                .padding(.bottom, 120)
            }
            .background(Gallery.paper)
            .foregroundStyle(Gallery.ink)
            .navigationDestination(for: String.self) { id in
                if let unit = mind.units.first(where: { $0.id == id }) {
                    if unit.isDeep { StoryView(unit: unit).tracked("story", unit.id, world: unit.world) { mind.read.contains(unit.id) } } else { UnitReader(unit: unit) }
                }
            }
        }
        .fullScreenCover(item: $reading) { read in ReadView(read: read).tracked("read", read.id, world: read.world) { Read.done.contains(read.id) } }
        .fullScreenCover(item: $talking) { talk in TalkView(talk: talk).tracked("talk", talk.id) { Talk.done.contains(talk.id) } }
        .fullScreenCover(item: $picturing) { picture in PictureTalk(picture: picture).tracked("picture", picture.id) { Picture.done.contains(picture.id) } }
        .fullScreenCover(item: $living) { mission in LiveTalk(mission: mission).tracked("live", mission.id) { Mission.done.contains(mission.id) } }
        .fullScreenCover(item: $filming) { unit in FilmView(unit: unit).tracked("film", unit.id, world: unit.world) }
        .fullScreenCover(item: $speaking) { topic in Monologue(speech: topic).tracked("speech", topic.id) { TalkTopic.done.contains(topic.id) } }
        .fullScreenCover(isPresented: $road) {
            EraRoad().overlay(alignment: .topLeading) {
                Button { road = false } label: { Image(systemName: "xmark").padding(8) }
                    .buttonStyle(.glass).padding(.horizontal, 16).padding(.top, 8)
            }
        }
        .fullScreenCover(isPresented: $course) { CourseView { course = false } }
        .fullScreenCover(isPresented: $studio) { CourseView(track: .studio) { studio = false } }
        .fullScreenCover(isPresented: $arena) { ArenaView { arena = false } }
        .fullScreenCover(isPresented: $book) { BookView { book = false } }
        .fullScreenCover(isPresented: $faces) { FacesView { faces = false } }
        .onAppear {
            switch Stagehand.screen {
            case "library": shelf = Shelf.allCases[min(Stagehand.stage, 3)]
            case "road": road = true
            case "ux": course = true
            case "studio": studio = true
            case "book": book = true
            case "faces": faces = true
            case "arena": arena = true
            case "speech": speaking = TalkTopic.all.first
            default: break
            }
        }
    }

    private func title(_ text: String, _ detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text).font(Gallery.serif(24))
            if let detail { Text(detail).font(.footnote).foregroundStyle(Gallery.quiet) }
        }
        .padding(.horizontal, 22).padding(.top, 8)
    }

    /// What he is learning right now stands above the shelves.
    private var courseBanner: some View {
        VStack(spacing: 14) {
            Button { course = true } label: { CourseBanner() }
            Button { studio = true } label: { CourseBanner(track: .studio) }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }

    private var roadBanner: some View {
        Button { road = true } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("ציר הזמן").font(Gallery.serif(28))
                Text("ההיסטוריה של העולם ושל חב״ד על מסילה אחת").font(.subheadline).opacity(0.9)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .bottomLeading)
            .foregroundStyle(.white)
            .background {
                ZStack {
                    Color(hex: 0x14204A)
                    if Juice.has("art-road") { Color.clear.overlay { Image("art-road").resizable().scaledToFill() }.clipped() }
                    LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                }
            }
            .clipShape(.rect(cornerRadius: 26))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }

    private var reads: some View {
        let all = Read.all.sorted { !Read.done.contains($0.id) && Read.done.contains($1.id) }
        return VStack(alignment: .leading, spacing: 12) {
            title("קריאות", "\(Read.done.count) מתוך \(Read.all.count) נקראו")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(all) { read in
                        Button { reading = read } label: { ReadCard(read: read) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var dives: some View {
        let units = mind.units.filter(\.isDeep)
        if !units.isEmpty {
            title("העמקות", "סיפור ארוך בפרקים, או אותו סיפור כסרט")
            ForEach(units) { unit in
                HStack(spacing: 10) {
                    NavigationLink(value: unit.id) { DiveRow(unit: unit) }.buttonStyle(.plain)
                    Button { filming = unit } label: { Image(systemName: "play.fill").font(.title3).padding(10) }
                        .buttonStyle(.glass)
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var speeches: some View {
        if !TalkTopic.all.isEmpty {
            title("נאום דקה", "אותו נושא שלוש פעמים, בכל פעם בפחות זמן. כך נבנה שטף")
            let topics = TalkTopic.all.sorted { !TalkTopic.done.contains($0.id) && TalkTopic.done.contains($1.id) }
            ForEach(topics.prefix(shelf == .speak ? 16 : 4)) { topic in
                Button { speaking = topic } label: { SpeechCard(speech: topic) }.buttonStyle(.plain)
                    .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var missions: some View {
        if !Mission.all.isEmpty {
            title("שיחה חיה", "דמות שעונה למה שאמרת. הטעויות שלך נכנסות לחזרות")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Mission.all) { mission in
                        Button { living = mission } label: { MissionCard(mission: mission) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var pictures: some View {
        if !Picture.all.isEmpty {
            title("לתאר תמונה", "מתארים בקול, והמילים שאמרת נדלקות")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Picture.all) { picture in
                        Button { picturing = picture } label: { PictureCard(picture: picture).frame(width: 300) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var talks: some View {
        if !Talk.all.isEmpty {
            title("שיחות מוכנות", "דיאלוג שמתרגלים בקול, שורה אחר שורה")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Talk.all) { talk in
                        Button { talking = talk } label: { TalkCard(talk: talk) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
