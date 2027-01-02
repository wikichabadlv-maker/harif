import SwiftUI

/// The home of the debates: the two that are taught through and through, what
/// to hear on the way, and real ones from YouTube.
struct ArenaView: View {
    var close: () -> Void

    struct Pick: Identifiable {
        var debate: Arena.Debate
        var round: Arena.Round
        var id: String { round.id }
    }

    @ObservedObject private var progress = ArenaProgress.shared
    @State private var playing: Pick?
    @State private var hearing: Arena.Show?
    @State private var watching: TubeVideo?
    @State private var adding = false
    @State private var address = ""

    private let arena = Arena.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero
                if !progress.marks.isEmpty { ladder.padding(.horizontal, 16) }
                ForEach(arena.debates) { debate in card(debate).padding(.horizontal, 16) }
                heading("בדרך, באוזניות", "פודקאסט על הדיבייט, ושיר שהביטויים נתקעים ממנו בראש")
                ForEach(arena.shows) { show in
                    Button { hearing = show } label: { row(show) }.buttonStyle(Press()).padding(.horizontal, 16)
                }
                heading("דיבייטים אמיתיים", "מיוטיוב, שלוש דקות בכל פעם. כאן אין עדיין טקסט מלא, רק חזרה על מה שאבד")
                ForEach(TubeVideo.found + progress.own) { video in
                    Button { watching = video } label: { row(video) }.buttonStyle(Press()).padding(.horizontal, 16)
                }
                Button { adding = true } label: { Label("להוסיף קישור משלך", systemImage: "plus").font(.headline).padding(.vertical, 6).frame(maxWidth: .infinity) }
                    .buttonStyle(.glass).padding(.horizontal, 16)
            }
            .padding(.bottom, 60)
        }
        .ignoresSafeArea(edges: .top)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .overlay(alignment: .topLeading) {
            Button(action: close) { Image(systemName: "xmark").font(.headline).frame(width: 30, height: 30) }
                .buttonStyle(.glass).accessibilityLabel("סגירה").padding(.horizontal, 16).padding(.top, 6)
        }
        .fullScreenCover(item: $playing) { pick in
            RoundPlayer(debate: pick.debate, round: pick.round)
                .tracked("arena", pick.round.id, world: .english) { progress.marks[pick.round.id] != nil }
        }
        .fullScreenCover(item: $hearing) { show in ShowPlayer(show: show).tracked("arena-show", show.id, world: .english) }
        .fullScreenCover(item: $watching) { video in TubeWatch(video: video).tracked("arena-tube", video.id, world: .english) }
        .alert("קישור מיוטיוב", isPresented: $adding) {
            TextField("https://youtu.be/…", text: $address).textInputAutocapitalization(.never).autocorrectionDisabled()
            Button("להוסיף") { add() }
            Button("ביטול", role: .cancel) { address = "" }
        }
        .onAppear(perform: stage)
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            if let debate = arena.debates.first {
                StageScene(debate: debate, who: nil, level: 0, height: 400, names: false)
            }
            LinearGradient(colors: [.clear, Gallery.paper], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text("הזירה").font(Gallery.display(70))
                Text("אנגלית מתוך ויכוחים. שומעים, מאבדים, מצילים, עונים.").font(.headline)
            }
            .padding(.horizontal, 22)
        }
        .frame(height: 400)
    }

    private var ladder: some View {
        let marks = arena.debates.flatMap(\.rounds).compactMap { round in progress.marks[round.id].map { (round, $0) } }
        return VStack(alignment: .leading, spacing: 12) {
            Text("כמה הבנת, לפני ואחרי").font(.headline)
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(marks, id: \.0.id) { round, mark in
                    VStack(spacing: 6) {
                        Text("\(Int(mark.best * 100))%").font(.caption.weight(.heavy)).foregroundStyle(Gallery.green)
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Gallery.green.opacity(0.8)).frame(width: 26, height: 96 * mark.best)
                            Capsule().fill(Gallery.coral).frame(width: 26, height: max(26, 96 * mark.first))
                        }
                        .frame(height: 96, alignment: .bottom)
                        Text(round.title).font(.caption2).lineLimit(2).multilineTextAlignment(.center).frame(height: 28, alignment: .top)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(round.title): מ־\(Int(mark.first * 100)) ל־\(Int(mark.best * 100)) אחוז")
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
    }

    private func card(_ debate: Arena.Debate) -> some View {
        let next = debate.rounds.first { progress.marks[$0.id] == nil }
        return VStack(alignment: .leading, spacing: 14) {
            StageScene(debate: debate, who: debate.speakers.first { $0.role == .for }?.id, level: 0, height: 190)
                .clipShape(.rect(cornerRadius: 22))
            VStack(alignment: .leading, spacing: 4) {
                Text(debate.title).font(Gallery.serif(30))
                Text(debate.motion).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                Text(debate.motionHe).font(.subheadline).foregroundStyle(Gallery.quiet)
            }
            .padding(.horizontal, 6)
            ForEach(Array(debate.rounds.enumerated()), id: \.element.id) { index, round in
                Button { Juice.tap(); playing = Pick(debate: debate, round: round) } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(progress.marks[round.id] != nil ? Gallery.green : (next?.id == round.id ? Gallery.red : Gallery.quiet.opacity(0.25)))
                            if progress.marks[round.id] != nil { Image(systemName: "checkmark").font(.subheadline.weight(.black)) } else { Text("\(index + 1)").font(.subheadline.weight(.black)) }
                        }
                        .foregroundStyle(progress.marks[round.id] != nil || next?.id == round.id ? .white : Gallery.ink)
                        .frame(width: 38, height: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(round.title).font(.headline)
                            Text(round.ask).font(.footnote).foregroundStyle(Gallery.quiet).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "play.fill").font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(Press())
            }
            .padding(.horizontal, 6)
            Text("הדוברים והדיבייט הומצאו לצורך הלימוד. הקולות מלאכותיים.").font(.caption2).foregroundStyle(Gallery.quiet).padding(.horizontal, 6)
        }
        .padding(14)
        .background(Gallery.raised, in: .rect(cornerRadius: 32))
    }

    private func heading(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(Gallery.serif(26))
            Text(detail).font(.footnote).foregroundStyle(Gallery.quiet)
        }
        .padding(.horizontal, 22)
    }

    private func row(_ show: Arena.Show) -> some View {
        HStack(spacing: 14) {
            Image(systemName: show.kind == .song ? "music.mic" : "headphones").font(.title2).foregroundStyle(.white)
                .frame(width: 56, height: 56).background(show.kind == .song ? Gallery.red : Gallery.teal, in: .rect(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 2) {
                Text(show.title).font(.headline).multilineTextAlignment(.leading)
                Text(show.kind == .song ? "שיר · \(Int(show.seconds)) שניות" : "פודקאסט · \(Int(show.seconds)) שניות").font(.footnote).foregroundStyle(Gallery.quiet)
            }
            Spacer(minLength: 0)
        }
        .padding(12).background(Gallery.raised, in: .rect(cornerRadius: 24))
    }

    private func row(_ video: TubeVideo) -> some View {
        HStack(spacing: 14) {
            AsyncImage(url: URL(string: "https://i.ytimg.com/vi/\(video.id)/mqdefault.jpg")) { $0.resizable().scaledToFill() } placeholder: {
                ZStack { Color(hex: 0x2A1430); Image(systemName: "play.rectangle.fill").foregroundStyle(.white) }
            }
            .frame(width: 112, height: 63).clipShape(.rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(video.title).font(.subheadline.weight(.bold)).lineLimit(2).multilineTextAlignment(.leading)
                Text(video.note).font(.footnote).foregroundStyle(Gallery.quiet)
            }
            Spacer(minLength: 0)
        }
        .padding(12).background(Gallery.raised, in: .rect(cornerRadius: 24))
        .contextMenu {
            if progress.own.contains(video) { Button("להסיר מהרשימה", role: .destructive) { progress.own.removeAll { $0.id == video.id } } }
        }
    }

    private func add() {
        defer { address = "" }
        guard let key = TubeVideo.key(in: address) else { return Juice.failure() }
        let video = (TubeVideo.found + progress.own).first { $0.id == key } ?? TubeVideo(id: key, title: "דיבייט שהוספת", note: "youtu.be/\(key)")
        if !(TubeVideo.found + progress.own).contains(where: { $0.id == key }) { progress.own.append(video) }
        watching = video
    }

    /// Photograph hook: 0 is this page; debate, round and step, one digit each (118 = first debate, first round, the end);
    /// 1 to 4 are the shows, 5 is a film.
    private func stage() {
        guard Stagehand.screen == "arena" else { return }
        let code = Stagehand.stage
        if code >= 100, arena.debates.indices.contains(code / 100 - 1) {
            let debate = arena.debates[code / 100 - 1]
            let index = code / 10 % 10 - 1
            if debate.rounds.indices.contains(index) { playing = Pick(debate: debate, round: debate.rounds[index]) }
        } else if arena.shows.indices.contains(code - 1) {
            hearing = arena.shows[code - 1]
        } else if code == 5 { watching = TubeVideo.found.first }
    }
}

/// The way in from the other screens.
struct ArenaBanner: View {
    @ObservedObject private var progress = ArenaProgress.shared

    var body: some View {
        let rounds = Arena.shared.debates.flatMap { debate in debate.rounds.map { (debate, $0) } }
        let next = rounds.first { progress.marks[$0.1.id] == nil } ?? rounds.first
        ZStack(alignment: .bottomLeading) {
            if let debate = next?.0 { StageScene(debate: debate, who: nil, level: 0, height: 210, names: false) }
            LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 3) {
                Text("הזירה · אנגלית מדיבייטים").font(.caption.weight(.heavy)).opacity(0.9)
                Text(next?.1.ask ?? "").font(Gallery.serif(24)).lineLimit(2)
            }
            .multilineTextAlignment(.leading).foregroundStyle(.white).padding(18)
        }
        .frame(height: 210).frame(maxWidth: .infinity)
        .clipShape(.rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}

/// A podcast or a song: who is talking, the line that is heard, and its meaning when asked for.
struct ShowPlayer: View {
    var show: Arena.Show

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var reel = Reel()
    @State private var hebrew = true
    @State private var slow = false
    @State private var ended = false

    private var now: Int { show.lines.lastIndex { $0.t[0] <= reel.time + 0.1 } ?? 0 }
    private var song: Bool { show.kind == .song }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }.buttonStyle(.glass).accessibilityLabel("סגירה")
                Spacer()
                Button(hebrew ? "בלי תרגום" : "עם תרגום") { withAnimation { hebrew.toggle() } }.buttonStyle(.glass)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            Text(show.title).font(Gallery.serif(28)).multilineTextAlignment(.center).padding(.horizontal, 20)
            cast.frame(height: 220)
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(show.lines.indices, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 6) {
                                RunningLine(line: show.lines[index], time: index == now ? reel.time : (index < now ? .infinity : -1),
                                            font: song ? Gallery.serif(25) : .title3.weight(.semibold))
                                if hebrew, index == now || !song { Text(show.lines[index].he).font(.footnote).foregroundStyle(Gallery.quiet) }
                            }
                            .opacity(index == now ? 1 : 0.4)
                            .scaleEffect(index == now && song ? 1.03 : 1, anchor: .leading)
                            .contentShape(.rect)
                            .onTapGesture { play(from: max(0, show.lines[index].t[0] - 0.1)) }
                            .id(index)
                        }
                    }
                    .padding(22).padding(.bottom, 60)
                }
                .onChange(of: now) { withAnimation(still ? nil : Gallery.land) { reader.scrollTo(now, anchor: .center) } }
            }
            HStack(spacing: 18) {
                Button { slow.toggle(); play(from: reel.time) } label: { Image(systemName: slow ? "tortoise.fill" : "hare.fill").frame(width: 34, height: 34) }
                    .buttonStyle(.glass).accessibilityLabel(slow ? "קצב רגיל" : "קצב איטי")
                Button { reel.playing ? reel.pause() : (ended || reel.time == 0 ? play(from: 0) : reel.resume()) } label: {
                    Image(systemName: reel.playing ? "pause.fill" : "play.fill").font(.title).frame(width: 54, height: 54)
                }
                .prominent(song ? Gallery.red : Gallery.teal).accessibilityLabel(reel.playing ? "השהיה" : "ניגון")
                Button { play(from: max(0, show.lines[now].t[0] - 0.1)) } label: { Image(systemName: "arrow.counterclockwise").frame(width: 34, height: 34) }
                    .buttonStyle(.glass).accessibilityLabel("שוב את השורה")
            }
            .padding(.vertical, 12)
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
        .animation(Gallery.land, value: now)
        .asksForSound(reel)
        .onAppear {
            if Stagehand.screen == "arena" { reel.pose(at: show.lines[min(3, show.lines.count - 1)].w[2][0] + 0.05) } else { play(from: 0) }
        }
        .onDisappear { reel.close() }
    }

    private var cast: some View {
        let who = show.lines[now].who
        let names = song ? ["mc"] : ["sam", "jess"]
        return TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { clock in
            let t = clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                // Rings of sound around whoever is talking.
                for (index, name) in names.enumerated() {
                    let x = size.width * (names.count == 1 ? 0.5 : (index == 0 ? 0.3 : 0.7))
                    let y = size.height * 0.5
                    let loud = name == who ? reel.level : 0
                    for ring in 0..<3 {
                        let r = 62 + CGFloat(ring) * 15 + CGFloat(loud) * 20 * CGFloat(ring + 1) / 2
                        context.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                       with: .color((song ? Gallery.red : Gallery.teal).opacity(name == who ? 0.5 - 0.14 * Double(ring) : 0.1)), lineWidth: 3)
                    }
                    context.fill(Path(ellipseIn: CGRect(x: x - 60, y: y - 60, width: 120, height: 120)), with: .color(Gallery.ochre.opacity(0.75)))
                    var layer = context
                    layer.clip(to: Path(ellipseIn: CGRect(x: x - 60, y: y - 74, width: 120, height: 134)))
                    let bounce = song && reel.playing ? CGFloat(abs(sin(reel.time * .pi * 1.5))) * 5 : 0
                    layer.translateBy(x: x, y: y + 6 - bounce)
                    layer.scaleBy(x: 1.25, y: 1.25)
                    StageScene.Figure.of(name).draw(&layer, mouth: loud, t: t + Double(index))
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func play(from: Double) {
        ended = false
        reel.play(show.audio, from: from, rate: slow ? 0.75 : 1) { ended = true }
    }
}
