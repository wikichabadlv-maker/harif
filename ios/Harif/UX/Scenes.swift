import SwiftUI

// MARK: The interview

/// Sitting in front of a person. Each question opens them or closes them,
/// and a wrong one can be taken back, which real interviews do not allow.
struct InterviewStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var talk: [Line] = []
    @State private var turn = 0
    @State private var order: [Int] = []
    @State private var tried: Set<Int> = []
    @State private var trust = 1
    @State private var waiting = false
    @State private var lesson: (right: Bool, text: String)?

    private struct Line: Identifiable {
        let id = UUID()
        var text: String
        var mine: Bool
    }

    private var turns: [[Chapter.Option]] { step.turns ?? [] }
    private var ended: Bool { turn >= turns.count }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 10) {
                        Text(step.text ?? "").font(.callout).foregroundStyle(Gallery.quiet)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 4)
                        ForEach(talk) { line in
                            bubble(line).transition(still ? .opacity : .scale(scale: 0.85, anchor: line.mine ? .bottomLeading : .bottomTrailing).combined(with: .opacity))
                        }
                        if waiting {
                            CourseDots().frame(maxWidth: .infinity, alignment: .trailing).transition(.opacity)
                        }
                        if let lesson { Verdict(right: lesson.right, title: lesson.right ? "נפתח" : "נסגר", text: lesson.text).transition(.opacity) }
                        if ended, !waiting, let truth = step.truth { secret(truth) }
                        Color.clear.frame(height: 8).id("foot")
                    }
                    .padding(.horizontal, 20).padding(.vertical, 12)
                }
                .onChange(of: talk.count) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
                .onChange(of: waiting) { withAnimation(Gallery.land) { scroll.scrollTo("foot", anchor: .bottom) } }
            }
            if ended {
                CourseButton(enabled: !waiting, action: next)
            } else {
                choices
            }
        }
        .onAppear {
            guard order.isEmpty else { return }
            deal()
            if Stagehand.demo { ask(turns[0].firstIndex(where: \.ok) ?? 0) }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            if let picture = ArtBanner.picture(step.art) {
                Image(uiImage: picture).resizable().scaledToFill().frame(width: 76, height: 76).clipShape(.rect(cornerRadius: 22))
            } else {
                Image(systemName: "person.fill").font(.largeTitle).foregroundStyle(.white)
                    .frame(width: 76, height: 76).background(Gallery.color(of: .ux), in: .rect(cornerRadius: 22))
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(step.who ?? "").font(Gallery.serif(22))
                Text(step.need ?? "").font(.footnote).foregroundStyle(Gallery.quiet)
                HStack(spacing: 6) {
                    Text("אמון").font(.caption.weight(.bold))
                    ForEach(0..<4, id: \.self) { level in
                        Image(systemName: level < trust ? "heart.fill" : "heart").font(.caption)
                            .foregroundStyle(level < trust ? Gallery.red : Gallery.quiet)
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("רמת האמון: \(trust) מתוך 4")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20).padding(.vertical, 8)
    }

    private func bubble(_ line: Line) -> some View {
        HStack {
            if !line.mine { Spacer(minLength: 44) }
            Text(line.text).font(.body).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .foregroundStyle(line.mine ? .white : Gallery.ink)
                .background(line.mine ? Gallery.color(of: .ux) : Gallery.raised, in: .rect(cornerRadius: 22))
            if line.mine { Spacer(minLength: 44) }
        }
    }

    private func secret(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("מה גילית", systemImage: "sparkles").font(.subheadline.weight(.heavy))
            Text(text).font(Gallery.serif(20)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color(hex: 0x17130E))
        .background(Gallery.ochre, in: .rect(cornerRadius: 24))
        .rotationEffect(.degrees(still ? 0 : -1))
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }

    private var choices: some View {
        VStack(spacing: 8) {
            ForEach(order.filter { !tried.contains($0) }, id: \.self) { index in
                Button { ask(index) } label: {
                    Text(turns[turn][index].t).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(Gallery.raised, in: .rect(cornerRadius: 18))
                }
                .buttonStyle(Press())
            }
        }
        .disabled(waiting)
        .opacity(waiting ? 0.4 : 1)
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12)
    }

    private func deal() {
        guard turns.indices.contains(turn) else { return }
        order = Array(turns[turn].indices).shuffled()
        tried = []
    }

    private func ask(_ index: Int) {
        let option = turns[turn][index]
        Juice.tap()
        withAnimation(Gallery.land) {
            lesson = nil
            talk.append(Line(text: option.t, mine: true))
            waiting = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(still ? 200 : 1100))
            withAnimation(Gallery.land) {
                waiting = false
                talk.append(Line(text: option.says ?? "", mine: false))
                lesson = (option.ok, option.why)
                trust = min(4, max(0, trust + (option.ok ? 1 : -1)))
                if option.ok { turn += 1 } else { tried.insert(index) }
            }
            if option.ok {
                Juice.success()
                Sound.play(ended ? .power : .coin)
                deal()
            } else {
                Juice.failure()
                Sound.play(.slide)
            }
        }
    }
}

private struct CourseDots: View {
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(paused: still)) { clock in
            let time = clock.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { dot in
                    Circle().fill(Gallery.quiet).frame(width: 8, height: 8)
                        .offset(y: still ? 0 : 3 * sin(time * 7 - Double(dot) * 0.8))
                }
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
        .accessibilityLabel("חושב")
    }
}

// MARK: The two levers

/// The cockpit from the story, played twice: first with twin levers, then
/// with levers the hand can tell apart. The number of mistakes is the lesson.
struct LeversStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.accessibilityVoiceOverEnabled) private var spoken
    @State private var phase: Phase = .brief
    @State private var shaped = false
    @State private var round = 0
    @State private var gear = true
    @State private var swapped = false
    @State private var left: Double = 1
    @State private var misses: [Bool: Int] = [:]
    @State private var pulled: Bool?
    @State private var flash: Bool?
    @State private var ticket = 0
    @State private var rattle: CGFloat = 0

    private enum Phase { case brief, fly, change, end }
    private let rounds = 6

    var body: some View {
        VStack(spacing: 0) {
            switch phase {
            case .brief:
                page(title: step.title ?? "", text: step.text ?? "", art: step.art, button: "להתחיל נחיתה") { start(shaped: false) }
            case .change:
                page(title: "\(misses[false] ?? 0) טעויות מתוך \(rounds)",
                     text: "לא היית עייף מדי. הידיות היו זהות. עכשיו צ׳פניס מדביק על הידית של הגלגלים חתיכת גומי עגולה, ועל הידית של המדפים חתיכה בצורת משולש. אותו לחץ, אותו זמן.",
                     art: nil, button: "לנסות שוב") { start(shaped: true) }
            case .end:
                result
            case .fly:
                cockpit
            }
        }
        .onAppear {
            guard Stagehand.demo else { return }
            shaped = true
            misses = [false: 3]
            phase = .fly
        }
        .onDisappear { ticket += 1 }
    }

    private func page(title: String, text: String, art: String?, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtBanner(name: art, height: 260, corner: 30)
                    Text(title).font(Gallery.display(46))
                    Text(text).font(.title3).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            CourseButton(title: button, action: action)
        }
        .transition(.opacity)
    }

    private var cockpit: some View {
        VStack(spacing: 18) {
            HStack {
                ForEach(0..<rounds, id: \.self) { index in
                    Capsule().fill(index < round ? Color.white : .white.opacity(0.25)).frame(height: 5)
                }
            }
            Spacer(minLength: 0)
            Text(gear ? "גלגלים!" : "מדפים!").font(Gallery.display(64)).foregroundStyle(.white)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule().fill(left < 0.35 ? Gallery.red : Gallery.ochre).frame(width: box.size.width * left)
                }
            }
            .frame(height: 12)
            Text(flash.map { $0 ? "ידית נכונה" : "הידית הלא נכונה" } ?? " ")
                .font(.headline).foregroundStyle(flash == true ? Color(hex: 0x7FE0AE) : Color(hex: 0xFFB3A5))
            Spacer(minLength: 0)
            HStack(spacing: 34) {
                lever(isGear: !swapped)
                lever(isGear: swapped)
            }
            .frame(height: 300)
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            LinearGradient(colors: [Color(hex: 0x1C2B33), Color(hex: 0x0B1114)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .modifier(Shake(turns: rattle))
        .transition(.opacity)
    }

    private func lever(isGear: Bool) -> some View {
        let down = pulled == isGear
        return Button { pull(isGear) } label: {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 26).fill(.black.opacity(0.45))
                Capsule().fill(.black).frame(width: 16).padding(.vertical, 30)
                VStack(spacing: 0) {
                    knob(isGear: isGear)
                    Capsule().fill(LinearGradient(colors: [Color(hex: 0xC9CFD2), Color(hex: 0x6E787D)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 18, height: 90)
                }
                .padding(.top, 20)
                .offset(y: down ? 90 : 0)
                if !shaped, round < 2 {
                    Text(isGear ? "גלגלים" : "מדפים").font(.caption.weight(.heavy)).foregroundStyle(.white)
                        .frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 12)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(Gallery.snap, value: pulled)
        .accessibilityLabel(shaped ? (isGear ? "ידית עגולה" : "ידית משולשת") : "ידית")
    }

    @ViewBuilder
    private func knob(isGear: Bool) -> some View {
        if shaped, isGear {
            ZStack {
                Circle().fill(Color(hex: 0x2B2B2B))
                Circle().strokeBorder(Gallery.ochre, lineWidth: 9)
                Circle().fill(Gallery.ochre).frame(width: 18)
            }
            .frame(width: 84, height: 84)
        } else if shaped {
            CourseWedge().fill(Color(hex: 0x4E8BEF)).frame(width: 96, height: 78)
        } else {
            Circle().fill(RadialGradient(colors: [Color(hex: 0xE05A43), Color(hex: 0x8E2413)], center: .topLeading, startRadius: 4, endRadius: 70))
                .frame(width: 70, height: 70)
        }
    }

    private var result: some View {
        let before = misses[false] ?? 0, after = misses[true] ?? 0
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("אותו טייס").font(Gallery.display(52))
                    HStack(spacing: 12) {
                        score(before, "ידיות תאומות", Gallery.red)
                        score(after, "ידיות עם צורה", Gallery.green)
                    }
                    Text(after < before
                         ? "לא נעשית טייס טוב יותר בדקה אחת. רק הידית השתנתה, והיד הפסיקה לטעות."
                         : "גם כשהמספרים קרובים, שים לב מה עשתה העין: בפעם השנייה היא לא הייתה צריכה לחפש.")
                        .font(.title3.weight(.medium)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                    Text("הסימונים, חילופי המקום והזמן הם שלי, כדי שתרגיש את הלחץ. הידיות הזהות והצורות של צ׳פניס הן מההיסטוריה.")
                        .font(.footnote).foregroundStyle(Gallery.quiet)
                }
                .padding(20)
            }
            CourseButton(action: next)
        }
        .transition(.opacity)
    }

    private func score(_ value: Int, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 2) {
            CountUp(value: value, font: Gallery.display(64))
            Text("טעויות").font(.caption.weight(.bold))
            Text(label).font(.footnote).multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity).padding(.vertical, 20)
        .background(tint, in: .rect(cornerRadius: 26))
    }

    // MARK: Flying

    private func start(shaped: Bool) {
        self.shaped = shaped
        round = 0
        misses[shaped] = 0
        withAnimation(.easeInOut(duration: 0.3)) { phase = .fly }
        order(after: 0.7)
    }

    private func order(after pause: Double) {
        ticket += 1
        let mine = ticket
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(pause))
            guard mine == ticket else { return }
            pulled = nil
            flash = nil
            gear = Bool.random()
            // Another plane, another order: the eye has to look again.
            if round >= 2 { swapped = Bool.random() }
            left = 1
            // The full bar has to be drawn once before it starts to run down.
            try? await Task.sleep(for: .milliseconds(60))
            guard mine == ticket else { return }
            let time = spoken ? 6.0 : (round < 2 ? 2.2 : 1.35)
            withAnimation(.linear(duration: time)) { left = 0 }
            try? await Task.sleep(for: .seconds(time))
            guard mine == ticket else { return }
            settle(right: false)
        }
    }

    private func pull(_ isGear: Bool) {
        guard phase == .fly, pulled == nil, flash == nil, left < 1 || Stagehand.demo else { return }
        pulled = isGear
        settle(right: isGear == gear)
    }

    private func settle(right: Bool) {
        ticket += 1
        flash = right
        if right {
            Sound.play(.build)
            Juice.tap(.heavy)
        } else {
            misses[shaped, default: 0] += 1
            Sound.play(.crash)
            Juice.failure()
            if !still { withAnimation(.linear(duration: 0.45)) { rattle += 1 } }
        }
        round += 1
        guard round >= rounds else { return order(after: 0.8) }
        let mine = ticket
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.9))
            guard mine == ticket else { return }
            withAnimation(.easeInOut(duration: 0.35)) { phase = shaped ? .end : .change }
        }
    }
}

private struct CourseWedge: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

// MARK: Two lines

/// An assumption, a line that confirms it and a line that refutes it, set
/// before anyone is asked. Then people are asked, and asked again: a small
/// sample jumps, a larger one settles.
struct GaugeStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var confirm = 70.0
    @State private var refute = 30.0
    @State private var people = 10
    @State private var answers: [Bool] = []
    @State private var past: [(people: Int, share: Int)] = []
    @State private var asking = false

    /// What is true of everyone. The learner never sees it until the end.
    private let truth = 0.58
    private var share: Int { answers.isEmpty ? 0 : Int((Double(answers.filter { $0 }.count) / Double(answers.count) * 100).rounded()) }
    private var settled: Bool { !asking && !answers.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(step.title ?? "").font(Gallery.serif(28))
                    Text(step.text ?? "").font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    scale
                    VStack(spacing: 10) {
                        line("מאשר מ־\(Int(confirm))% ומעלה", value: Binding(get: { confirm }, set: { confirm = min(95, max($0, refute + 10)) }), tint: Gallery.green)
                        line("מפריך מ־\(Int(refute))% ומטה", value: Binding(get: { refute }, set: { refute = max(5, min($0, confirm - 10)) }), tint: Gallery.red)
                    }
                    .disabled(!past.isEmpty || asking)
                    .opacity(past.isEmpty ? 1 : 0.5)
                    if !past.isEmpty {
                        Label("הקווים ננעלו. מזיזים אותם רק לפני ששואלים.", systemImage: "lock.fill").font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                    Picker("כמה אנשים", selection: $people) {
                        ForEach([10, 20, 40], id: \.self) { Text("\($0) אנשים").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .disabled(asking)
                    crowd
                    if settled { verdict.transition(.opacity) }
                    if past.count >= 2 { history }
                }
                .padding(20)
            }
            HStack(spacing: 0) {
                Button { ask() } label: {
                    Text(past.isEmpty ? "לשאול אותם" : "לשאול אחרים").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .prominent(Gallery.color(of: .ux), text: .white)
                .disabled(asking)
                .padding(.leading, 20).padding(.top, 8).padding(.bottom, 12)
                CourseButton(enabled: past.count >= 2 && !asking, action: next)
            }
        }
        .onAppear {
            guard Stagehand.demo else { return }
            answers = [true, false, true, true, false, true, false, true, true, false]
            past = [(10, 40), (10, 60)]
        }
    }

    /// The scale from nobody to everybody, with the grey land between the lines.
    private var scale: some View {
        GeometryReader { box in
            let width = box.size.width
            ZStack(alignment: .leading) {
                HStack(spacing: 0) {
                    Gallery.red.opacity(0.85).frame(width: width * refute / 100)
                    Gallery.quiet.opacity(0.3)
                    Gallery.green.opacity(0.9).frame(width: width * (100 - confirm) / 100)
                }
                .clipShape(.capsule)
                .frame(height: 30)
                if !answers.isEmpty {
                    Text("\(share)%").font(.subheadline.weight(.black)).monospacedDigit()
                        .foregroundStyle(Gallery.onInk)
                        .frame(width: 58, height: 42)
                        .background(Gallery.ink, in: .capsule)
                        .padding(.leading, min(max(0, width * CGFloat(share) / 100 - 29), width - 58))
                }
            }
            .frame(height: 42)
        }
        .frame(height: 42)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("מפריך עד \(Int(refute)) אחוז, מאשר מ־\(Int(confirm)) אחוז. התוצאה: \(answers.isEmpty ? "עוד לא נשאלו" : "\(share) אחוז")")
    }

    private func line(_ title: String, value: Binding<Double>, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.bold)).monospacedDigit()
            Slider(value: value, in: 0...100, step: 5).tint(tint).accessibilityLabel(title)
        }
    }

    private var crowd: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 10), spacing: 6) {
            ForEach(0..<people, id: \.self) { index in
                let said = answers.indices.contains(index) ? answers[index] : nil
                Image(systemName: said == false ? "person" : "person.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(said == nil ? Gallery.quiet.opacity(0.35) : (said == true ? Gallery.color(of: .ux) : Gallery.ink))
                    .scaleEffect(said == nil ? 0.85 : 1)
                    .frame(height: 28)
            }
        }
        .accessibilityHidden(true)
        .onChange(of: people) { withAnimation(Gallery.snap) { answers = [] } }
    }

    private var verdict: some View {
        let yes = Double(share) >= confirm, no = Double(share) <= refute
        let each = Int((100 / Double(answers.count)).rounded())
        return VStack(alignment: .leading, spacing: 4) {
            Text(yes ? "אושר" : (no ? "הופרך" : "לא ברור")).font(Gallery.serif(26))
                .foregroundStyle(yes ? Gallery.green : (no ? Gallery.red : Gallery.ink))
            Text("כל אדם כאן שווה \(each)%. " + (past.count < 2
                 ? "שאל עכשיו קבוצה אחרת ובדוק אם זה חוזר."
                 : "אותה אוכלוסייה, ותשובה אחרת. לכן כותבים גם כמה אתה בטוח."))
                .font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("מה יצא בכל פעם").font(.subheadline.weight(.heavy))
            ForEach(Array(past.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 10) {
                    Text("\(item.people) אנשים").font(.footnote).frame(width: 74, alignment: .leading)
                    GeometryReader { box in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Gallery.quiet.opacity(0.18))
                            Capsule().fill(Gallery.color(of: .ux)).frame(width: box.size.width * CGFloat(item.share) / 100)
                        }
                    }
                    .frame(height: 10)
                    Text("\(item.share)%").font(.footnote.weight(.bold)).monospacedDigit().frame(width: 44, alignment: .trailing)
                }
            }
        }
        .padding(16)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private func ask() {
        asking = true
        answers = []
        let count = people
        Task { @MainActor in
            for index in 0..<count {
                if !still { try? await Task.sleep(for: .milliseconds(count > 20 ? 45 : 110)) }
                withAnimation(Gallery.snap) { answers.append(Double.random(in: 0..<1) < truth) }
                if index % 3 == 0 { Juice.tap(.soft) }
            }
            Sound.play(.coin)
            withAnimation(Gallery.land) {
                past.append((count, share))
                asking = false
            }
        }
    }
}
