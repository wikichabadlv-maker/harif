import SwiftUI

/// The home of the course: which question the chapter answers, the one next
/// station, and the road of stations below it.
struct CourseView: View {
    var track = CourseTrack.ux
    /// Given when the course covers the screen by itself.
    var close: (() -> Void)?

    @EnvironmentObject private var mind: Mind
    @ObservedObject private var progress = CourseProgress.shared
    @AppStorage private var number: Int
    /// The statistics chapter opens by itself once, when it is new.
    @AppStorage("ux.stats.met") private var met = false
    @State private var playing: Chapter.Station?
    @State private var reviewing: StudyPlan?

    /// The UX course opens in its third chapter, where he was when it began here.
    init(track: CourseTrack = .ux, close: (() -> Void)? = nil) {
        self.track = track
        self.close = close
        _number = AppStorage(wrappedValue: track == .ux ? 3 : 1, "\(track.rawValue).chapter")
        CourseTrack.open = track
    }

    private var chapters: [Chapter] { track.chapters }
    private var chapter: Chapter? { chapters.first { $0.number == number } ?? chapters.last }
    private var due: [Atom] { mind.due().filter { $0.world == track.world } }

    var body: some View {
        ScrollView {
            if let chapter {
                VStack(alignment: .leading, spacing: 20) {
                    hero(chapter)
                    picker
                    nextCard(chapter).padding(.horizontal, 16)
                    if track == .ux, chapter.number == 11 { OwnPageCard().padding(.horizontal, 16) }
                    if !due.isEmpty || walked >= 2 { memory.padding(.horizontal, 16) }
                    Text("התחנות").font(Gallery.serif(24)).padding(.horizontal, 22).padding(.top, 4)
                    CourseRoad(track: track, chapter: chapter, done: progress.done, next: progress.next(in: chapter)?.id) { playing = $0 }
                        .id(chapter.id)
                }
                .padding(.bottom, 120)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .overlay(alignment: .topLeading) {
            if let close {
                Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 30, height: 30) }
                    .buttonStyle(.glass)
                    .accessibilityLabel("סגירה")
                    .padding(.horizontal, 16).padding(.top, 6)
            }
        }
        .fullScreenCover(item: $playing) { station in
            StationPlayer(station: station)
                .tracked("course", station.id, world: track.world) { progress.done.contains(station.id) || station.isMix }
        }
        .fullScreenCover(item: $reviewing) { StudyView(plan: $0) }
        .onAppear {
            if track == .ux, !met, !Stagehand.course, chapters.contains(where: { $0.number == 11 }) { number = 11; met = true }
            stage()
        }
    }

    private func hero(_ chapter: Chapter) -> some View {
        ZStack(alignment: .bottomLeading) {
            if let art = chapter.art, Juice.has(art) {
                // A wide picture must not widen the page with it.
                Color.clear.frame(height: 380).frame(maxWidth: .infinity)
                    .overlay { ArtHeader(image: art, height: 380) }
                    .clipped()
            } else {
                LinearGradient(colors: [track.color, Gallery.paper], startPoint: .top, endPoint: .bottom).frame(height: 380)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("\(track.name) · פרק \(chapter.number)".clear)
                    .font(.footnote.weight(.bold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .glassEffect(.regular, in: .capsule)
                Text(chapter.title).font(Gallery.display(52)).lineLimit(2).minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 22)
        }
        .id(chapter.id)
        .transition(.opacity)
    }

    private var picker: some View {
        // Up to four chapters share the width; more of them slide.
        ScrollViewReader { reader in
        ScrollView(.horizontal) {
        HStack(spacing: 8) {
            ForEach(chapters) { item in
                let count = item.stations.filter { progress.done.contains($0.id) }.count
                Button {
                    Juice.tap()
                    withAnimation(Gallery.land) { number = item.number }
                } label: {
                    VStack(spacing: 6) {
                        Text("פרק \(item.number)").font(.subheadline.weight(.bold))
                        HStack(spacing: 3) {
                            ForEach(item.stations.indices, id: \.self) { index in
                                Capsule().fill(index < count ? Gallery.green : Gallery.quiet.opacity(0.3)).frame(height: 5)
                            }
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 12)
                    .containerRelativeFrame(.horizontal, count: 4, spacing: 8)
                    .background(Gallery.raised, in: .rect(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(item.number == number ? track.color : .clear, lineWidth: 2.5)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("פרק \(item.number), \(item.title). \(count) מתוך \(item.stations.count) תחנות")
                .accessibilityAddTraits(item.number == number ? .isSelected : [])
                .id(item.number)
            }
        }
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .scrollIndicators(.hidden)
        .onAppear { reader.scrollTo(number, anchor: .center) }
        .onChange(of: number) { withAnimation(Gallery.land) { reader.scrollTo(number, anchor: .center) } }
        }
    }

    private func nextCard(_ chapter: Chapter) -> some View {
        let next = progress.next(in: chapter)
        let station = next ?? chapter.stations[0]
        return VStack(alignment: .leading, spacing: 8) {
            Text(chapter.ask).font(.callout.weight(.medium)).foregroundStyle(Gallery.quiet)
                .fixedSize(horizontal: false, vertical: true)
            Text(next == nil ? "סיימת את הפרק" : station.ask).font(Gallery.serif(26))
                .fixedSize(horizontal: false, vertical: true)
            Button { playing = station } label: {
                Label(next == nil ? "לעבור עליו שוב" : "\(station.title) · כ־\(station.minutes) דק׳", systemImage: "play.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.red, text: .white)
            .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
        .contentTransition(.opacity)
    }

    private var walked: Int { chapters.flatMap(\.stations).filter { progress.done.contains($0.id) }.count }

    private var memory: some View {
        HStack(spacing: 10) {
            Button { reviewing = StudyPlan(atoms: Array(due.prefix(12))) } label: {
                tile("brain.head.profile", due.isEmpty ? "הכול טרי" : "\(due.count) לחיזוק", "לפני שזה נשכח")
            }
            .disabled(due.isEmpty)
            Button { playing = progress.mix(track) } label: {
                tile("shuffle", "ערבוב", "תרגילים מכל התחנות")
            }
            .disabled(walked < 2)
        }
        .buttonStyle(.plain)
    }

    private func tile(_ symbol: String, _ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol).font(.title2).foregroundStyle(track.color)
            Text(title).font(.headline)
            Text(detail).font(.caption).foregroundStyle(Gallery.quiet)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 24))
    }

    /// Photograph hook: stage 0 is this page; stage 100 and up opens a
    /// station at a step: chapter, station and step, one digit each.
    private func stage() {
        guard Stagehand.screen == track.rawValue, playing == nil else { return }
        let code = Stagehand.stage
        if (1...chapters.count).contains(code) { number = code }
        guard code >= 100, let chapter = chapters.first(where: { $0.number == code / 100 }) else { return }
        number = chapter.number
        let index = code / 10 % 10 - 1
        if chapter.stations.indices.contains(index) { playing = chapter.stations[index] }
    }
}

/// The stations as stops on a winding road. Nothing is locked: he chooses,
/// and the next one only stands out.
private struct CourseRoad: View {
    var track: CourseTrack
    var chapter: Chapter
    var done: Set<String>
    var next: String?
    var open: (Chapter.Station) -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var drawn = false
    @State private var pulse = false

    private let row: CGFloat = 128
    private let disc: CGFloat = 92

    /// Stops swing from side to side, as a share of the width.
    private func side(_ index: Int) -> CGFloat { index % 2 == 0 ? 0.2 : 0.34 }

    var body: some View {
        let count = chapter.stations.count
        GeometryReader { box in
            let points = (0..<count).map { CGPoint(x: box.size.width * side($0), y: row * CGFloat($0) + row / 2) }
            // Drawn from the left like any path, and so mirrored by hand to meet the stops.
            let line = points.map { CGPoint(x: box.size.width - $0.x, y: $0.y) }
            let reached = chapter.stations.prefix { done.contains($0.id) }.count
            ZStack(alignment: .topLeading) {
                ZStack {
                    road(line)
                        .trim(from: 0, to: drawn ? 1 : 0)
                        .stroke(Gallery.quiet.opacity(0.35), style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [1, 14]))
                    road(Array(line.prefix(reached + 1)))
                        .trim(from: 0, to: drawn ? 1 : 0)
                        .stroke(Gallery.green, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                }
                .environment(\.layoutDirection, .leftToRight)
                ForEach(Array(chapter.stations.enumerated()), id: \.element.id) { index, station in
                    stop(station, index: index, x: points[index].x)
                        .frame(width: box.size.width, height: row, alignment: .leading)
                        .offset(y: row * CGFloat(index))
                }
            }
        }
        .frame(height: row * CGFloat(count))
        .onAppear {
            withAnimation(still ? nil : .easeOut(duration: 1.1)) { drawn = true }
            guard !still else { return }
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    private func road(_ points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for (from, to) in zip(points, points.dropFirst()) {
                let half = (to.y - from.y) / 2
                path.addCurve(to: to, control1: CGPoint(x: from.x, y: from.y + half), control2: CGPoint(x: to.x, y: to.y - half))
            }
        }
    }

    private func stop(_ station: Chapter.Station, index: Int, x: CGFloat) -> some View {
        let finished = done.contains(station.id)
        let current = station.id == next
        return Button { Juice.tap(); open(station) } label: {
            HStack(spacing: 14) {
                ZStack {
                    if current {
                        Circle().stroke(Gallery.red.opacity(pulse ? 0.15 : 0.6), lineWidth: 5)
                            .frame(width: disc, height: disc).scaleEffect(pulse ? 1.2 : 1.04)
                    }
                    Circle().fill(track.color).frame(width: disc, height: disc)
                    if let art = station.art, Juice.has(art) {
                        Image(art).resizable().scaledToFill().frame(width: disc, height: disc).clipShape(.circle)
                    }
                    Circle().strokeBorder(finished ? Gallery.green : Gallery.raised, lineWidth: 5).frame(width: disc, height: disc)
                }
                .overlay(alignment: .bottomTrailing) {
                    Group {
                        if finished { Image(systemName: "checkmark").font(.footnote.weight(.black)) } else { Text("\(index + 1)").font(.footnote.weight(.black)) }
                    }
                    .foregroundStyle(finished ? .white : Gallery.onInk)
                    .frame(width: 28, height: 28)
                    .background(finished ? Gallery.green : Gallery.ink, in: .circle)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(station.title).font(Gallery.serif(20)).lineLimit(2)
                    Text(station.ask).font(.footnote).foregroundStyle(Gallery.quiet).lineLimit(3)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.leading, max(8, x - disc / 2))
            .padding(.trailing, 18)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("תחנה \(index + 1), \(station.title). \(station.ask)")
        .accessibilityValue(finished ? "הושלמה" : (current ? "הבאה" : ""))
        .accessibilityAddTraits(.isButton)
    }
}

/// The way in from the other screens.
struct CourseBanner: View {
    var track: CourseTrack
    @ObservedObject private var progress = CourseProgress.shared
    @AppStorage private var number: Int

    init(track: CourseTrack = .ux) {
        self.track = track
        _number = AppStorage(wrappedValue: track == .ux ? 3 : 1, "\(track.rawValue).chapter")
    }

    var body: some View {
        let chapter = track.chapters.first { $0.number == number } ?? track.chapters.last
        let next = chapter.flatMap { progress.next(in: $0) }
        ZStack(alignment: .bottomLeading) {
            track.color
            if let art = chapter?.art, Juice.has(art) {
                Color.clear.overlay { Image(art).resizable().scaledToFill() }.clipped()
            }
            LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(track.name) · פרק \(chapter?.number ?? 1)".clear).font(.caption.weight(.heavy)).opacity(0.9)
                Text(next?.ask ?? chapter?.title ?? "").font(Gallery.serif(24)).lineLimit(2)
                Text(next.map { "\($0.title) · כ־\($0.minutes) דק׳" } ?? "הפרק הושלם").font(.subheadline).opacity(0.9)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(.white)
            .padding(18)
        }
        .frame(height: 190)
        .frame(maxWidth: .infinity)
        .clipShape(.rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}
