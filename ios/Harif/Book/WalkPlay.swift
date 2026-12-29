import AVFoundation
import CoreMotion
import SwiftUI
import UIKit

/// Kahneman's demonstration, done with his own legs: he walks, a hard
/// question falls on him, and the phone shows what happened to his steps.
struct WalkPlay: View {
    var done: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var walker = Walker()
    @State private var down = false

    var body: some View {
        ZStack {
            (moving ? Color(hex: 0x07070C) : Loom.night).ignoresSafeArea()
            switch walker.stage {
            case .idle: intro
            case .walking, .asked: road
            case .over: result
            }
        }
        .foregroundStyle(Loom.cream)
        .overlay(alignment: .topLeading) {
            Button { walker.stop(); dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }
                .buttonStyle(.glass).opacity(moving ? 0.5 : 1).padding(.horizontal, 16).padding(.top, 8)
                .accessibilityLabel("יציאה מההדגמה")
        }
        .statusBarHidden(moving)
        .animation(still ? nil : .easeInOut(duration: 0.4), value: walker.stage)
        .onChange(of: phase) { if phase == .background { walker.stop() } }
        .onDisappear { walker.stop() }
    }

    private var moving: Bool { walker.stage == .walking || walker.stage == .asked }

    // MARK: Before

    private var intro: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("עכשיו קמים").font(Gallery.serif(34)).padding(.top, 54)
                    Text("הטלפון ימדוד את הקצב של הצעדים שלך במשך כחצי דקה. לך כרגיל, בקצב נוח. באמצע תגיע שאלה: המשך ללכת, ונסה לענות עליה בראש.").font(.title3).lineSpacing(5)
                    VStack(alignment: .leading, spacing: 14) {
                        point("figure.walk", "מצא דרך ישרה, פנויה ובטוחה. בלי כביש, בלי מדרגות ובלי אנשים בדרך.")
                        point("eye", "הסתכל קדימה ולא במסך. אין בו שום דבר שצריך לעקוב אחריו.")
                        point("iphone", "החזק את הטלפון ביד, קרוב לגוף.")
                        point(Sound.quiet || Sound.muted ? "iphone.radiowaves.left.and.right" : "speaker.wave.2.fill",
                              Sound.quiet || Sound.muted ? "הצלילים כבויים, ולכן השאלה תגיע ברטט ותופיע על המסך." : "הגבר את עוצמת הקול, ובדוק שהטלפון לא על שקט. השאלה תיאמר בקול.")
                    }
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 24))
                    Text("המדידה נשארת כאן, ונמחקת כשתצא מההדגמה.").font(.footnote).foregroundStyle(Loom.quiet)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(20)
            }
            if Walker.able { CourseButton(title: "יש לי דרך פנויה, להתחיל") { walker.begin(seated: false) } }
            Button { walker.begin(seated: true) } label: {
                Text(Walker.able ? "אני יושב. לתופף באצבע במקום ללכת" : "לתופף באצבע במקום ללכת").font(.headline).foregroundStyle(Loom.gold).padding(.vertical, 12)
            }
            .padding(.bottom, 8)
        }
    }

    private func point(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Loom.gold).frame(width: 26).accessibilityHidden(true)
            Text(text).font(.body).lineSpacing(3)
        }
    }

    // MARK: On the way

    private var road: some View {
        VStack(spacing: 34) {
            Spacer()
            if walker.stage == .asked {
                Text("23 × 78").font(Gallery.display(86)).minimumScaleFactor(0.5).lineLimit(1).environment(\.layoutDirection, .leftToRight)
                    .accessibilityLabel("כמה זה 23 כפול 78?")
                Text(walker.seated ? "המשך לתופף, ופתור בראש" : "המשך ללכת, ופתור בראש").font(.title3.weight(.semibold)).foregroundStyle(Loom.quiet)
            } else {
                Text(hint).font(.title2.weight(.semibold)).foregroundStyle(Loom.quiet).multilineTextAlignment(.center).padding(.horizontal, 30)
            }
            LiveThread(count: walker.steps.count).frame(height: 90)
            Text("\(walker.steps.count)").font(Gallery.serif(30)).foregroundStyle(Loom.gold.opacity(0.7)).monospacedDigit()
                .accessibilityLabel("\(walker.steps.count) \(walker.seated ? "הקשות" : "צעדים")")
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        // A beat counts when the finger lands, not when it leaves.
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard walker.seated, !down else { return }
                down = true
                walker.tap()
            }
            .onEnded { _ in down = false }, including: walker.seated ? .all : .subviews)
        .accessibilityAction { walker.tap() }
    }

    private var hint: String {
        if walker.seated { return "תופף על המסך בקצב קבוע ונוח, כמו הליכה" }
        return walker.steps.isEmpty ? "התחל ללכת" : "המשך כך, והסתכל קדימה"
    }

    // MARK: After

    private var result: some View {
        let walk = walker.walk
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if Stagehand.demo {
                        Text("דוגמה").font(.caption.weight(.heavy)).foregroundStyle(Loom.night).padding(.horizontal, 10).padding(.vertical, 5).background(Loom.gold, in: .capsule)
                    }
                    Text(title(walk)).font(Gallery.serif(30))
                    if walk.steps.count > 1 {
                        WalkThread(walk: walk)
                        Text(walker.seated ? "כל תפר הוא הקשה, משמאל לימין. המרחק ביניהם הוא הזמן שעבר." : "כל תפר הוא צעד, משמאל לימין. המרחק ביניהם הוא הזמן שעבר.").font(.footnote).foregroundStyle(Loom.quiet)
                    }
                    if walk.verdict != .few { numbers(walk) }
                    Text(meaning(walk)).font(.body).lineSpacing(6)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("למה זה קורה, לפי כהנמן").font(.headline).foregroundStyle(Loom.gold)
                        Text("הליכה נינוחה כמעט אינה מבקשת ניהול, ולכן אפשר להרהר תוך כדי. כפל כזה הוא עניין אחר: צריך להחזיק תוצאת ביניים, לחשב עוד אחת, ולא לאבד את הראשונה. כהנמן חושב שמחשבה מאומצת ושמירה על קצב שואבות מאותו משאב מוגבל. כשהחשבון תופס אותו, משהו צריך לוותר, והרגליים מוותרות בלי לשאול אותך.").font(.body).lineSpacing(6)
                    }
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 24))
                    Text("ואם נשארת עם החשבון באוויר: התשובה היא 1,794.").font(.body.weight(.semibold))
                    Button("לנסות שוב") { walker.reset() }.font(.headline).foregroundStyle(Loom.gold).padding(.vertical, 6)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(20).padding(.top, 44)
            }
            CourseButton(title: "חזרה לפרק") { walker.stop(); done() }
        }
    }

    private func numbers(_ walk: Walk) -> some View {
        HStack(alignment: .top, spacing: 10) {
            number("לפני השאלה", walk.before, Loom.mint)
            number("אחרי השאלה", walk.after, Loom.gold)
            number("הרווח הארוך ביותר אחריה", walk.longest, Loom.coral)
        }
    }

    private func number(_ name: String, _ value: Double?, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value.map { String(format: "%.2f", $0) } ?? "אין").font(Gallery.serif(28)).foregroundStyle(color).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(name).font(.footnote.weight(.semibold)).foregroundStyle(Loom.quiet).multilineTextAlignment(.center)
            Text("שניות").font(.caption2).foregroundStyle(Loom.quiet)
        }
        .padding(12).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private func title(_ walk: Walk) -> String {
        switch walk.verdict {
        case .few: walker.seated ? "לא היו מספיק הקשות" : "לא נקלטו מספיק צעדים"
        case .stopped: walker.seated ? "האצבע נעצרה" : "כנראה נעצרת"
        case .slowed: walker.seated ? "האצבע האטה" : "האטת"
        case .same: "הקצב לא האט"
        }
    }

    private func meaning(_ walk: Walk) -> String {
        switch walk.verdict {
        case .few:
            return walker.seated
                ? "כדי להשוות צריך קצב יציב עוד לפני השאלה, וכאן אין מספיק. זה לא אומר עליך דבר. נסה שוב, ותופף מהרגע הראשון."
                : "כדי להשוות צריך קצב יציב עוד לפני השאלה, וכאן אין מספיק. זה לא אומר עליך דבר: אולי הדרך קצרה, ואולי הטלפון היה בתיק או שהצעדים רכים. נסה שוב, או עבור לתיפוף באצבע."
        case .stopped:
            return "אחרי השאלה היה רווח ארוך בהרבה מהקצב הרגיל שלך. החיישן אינו מושלם ועלול לפספס פעימה, אבל אם הרגשת שעצרת, זה בדיוק מה שכהנמן מתאר. וכדאי לזכור שזו מדידה אחת, ולא ניסוי."
        case .slowed:
            return "הרווח הממוצע התארך אחרי השאלה. ייתכן שהסיבה היא החשבון, וייתכן שסתם הגעת לסוף הדרך. זו מדידה אחת ולא ניסוי, אבל הכיוון הוא זה שכהנמן מתאר."
        case .same:
            return "גם זו תוצאה. אולי ויתרת על החשבון, אולי פתרת אותו בדרך קלה, ואולי ידעת למה לצפות והתאמצת לשמור על הקצב. שאל את עצמך מה קרה לחשבון בזמן שהגוף המשיך."
        }
    }
}

// MARK: The thread

/// The golden thread on the way: the newest stitch is always in the same
/// place, and the ones before it move off to the left.
private struct LiveThread: View {
    var count: Int
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { box in
            let middle: CGFloat = box.size.height / 2
            let front: CGFloat = box.size.width * 0.72
            ZStack {
                Capsule().fill(Loom.gold.opacity(0.35)).frame(width: box.size.width, height: 2).position(x: box.size.width / 2, y: middle)
                ForEach(max(0, count - 14)..<count, id: \.self) { index in
                    let back = CGFloat(count - 1 - index)
                    Capsule().fill(Loom.gold).frame(width: 5, height: 26).rotationEffect(.degrees(24))
                        .position(x: front - back * 26, y: middle)
                        .opacity(max(0.1, 1 - Double(back) * 0.07))
                        .transition(still ? .opacity : .scale(scale: 0.2).combined(with: .opacity))
                }
            }
            .animation(still ? nil : .spring(response: 0.25, dampingFraction: 0.75), value: count)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// The whole walk, sewn at its real intervals, folded into rows like a page.
private struct WalkThread: View {
    var walk: Walk
    private let row: CGFloat = 58
    private var rows: Int { max(1, min(5, Int((walk.length / 9).rounded(.up)))) }

    var body: some View {
        Canvas { context, size in draw(&context, size) }
            .frame(height: CGFloat(rows) * row + 16)
            .background(Loom.table, in: .rect(cornerRadius: 24))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("ציור ההליכה: \(walk.steps.count) תפרים, והרגע של השאלה מסומן")
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize) {
        let slice: Double = max(1, walk.length) / Double(rows)
        let wide: CGFloat = size.width - 36
        func place(_ time: Double) -> CGPoint {
            let line = min(rows - 1, max(0, Int(time / slice)))
            let part = CGFloat((time - Double(line) * slice) / slice)
            return CGPoint(x: 18 + wide * min(1, part), y: 8 + (CGFloat(line) + 0.62) * row)
        }
        for line in 0..<rows {
            let y: CGFloat = 8 + (CGFloat(line) + 0.62) * row
            var thread = Path()
            thread.move(to: CGPoint(x: 18, y: y))
            thread.addLine(to: CGPoint(x: size.width - 18, y: y))
            context.stroke(thread, with: .color(Loom.gold.opacity(0.25)), lineWidth: 1.5)
        }
        for time in walk.steps {
            let spot = place(time)
            var stitch = Path()
            stitch.move(to: CGPoint(x: spot.x - 3, y: spot.y + 9))
            stitch.addLine(to: CGPoint(x: spot.x + 3, y: spot.y - 9))
            let color = time > walk.asked ? Loom.gold : Loom.mint
            context.stroke(stitch, with: .color(color), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
        let spot = place(walk.asked)
        var mark = Path()
        mark.move(to: CGPoint(x: spot.x, y: spot.y - 18))
        mark.addLine(to: CGPoint(x: spot.x, y: spot.y + 14))
        context.stroke(mark, with: .color(Loom.coral), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        let label = context.resolve(Text("23 × 78").font(.caption.weight(.heavy)).foregroundStyle(Loom.coral))
        context.draw(label, at: CGPoint(x: min(size.width - 42, max(42, spot.x)), y: spot.y - 26))
    }
}

// MARK: What was measured

/// Seconds from the start: every step, the question, and the end.
private struct Walk {
    enum Verdict { case few, stopped, slowed, same }
    var steps: [Double] = []
    var asked: Double = 0
    var length: Double = 0

    private var early: [Double] {
        // The first two steps are still a start and not a pace.
        let list = Array(steps.filter { $0 <= asked }.dropFirst(2))
        return zip(list.dropFirst(), list).map { $0 - $1 }
    }

    private var late: [Double] {
        let next = steps.filter { $0 > asked }
        let anchor: Double? = steps.last(where: { $0 <= asked })
        let list: [Double] = (anchor.map { [$0] } ?? []) + next
        return zip(list.dropFirst(), list).map { $0 - $1 }
    }

    private static func mean(_ list: [Double]) -> Double? {
        list.isEmpty ? nil : list.reduce(0, +) / Double(list.count)
    }

    var before: Double? { Self.mean(early) }
    var after: Double? { Self.mean(late) }

    /// If he stopped for good there is no step to close the last gap; the end closes it.
    var longest: Double? {
        let tail: Double = length - max(asked, steps.last ?? 0)
        return max(late.max() ?? 0, tail)
    }

    var verdict: Verdict {
        guard early.count >= 5, let before else { return .few }
        if let longest, longest > max(1.3, before * 2.4) { return .stopped }
        if let after, after > before * 1.08 { return .slowed }
        return .same
    }

    /// A made-up walk for the photographs, and it is labelled as one.
    static let sample: Walk = {
        let gaps: [Double] = [0.9, 0.62, 0.56, 0.55, 0.57, 0.54, 0.56, 0.55, 0.56, 0.54, 0.57, 0.55, 0.56, 0.55, 0.54, 0.56, 0.57, 0.55, 0.56, 0.55,
                              0.63, 0.78, 0.96, 1.84, 0.92, 0.81, 0.86, 0.74, 0.79, 0.7, 0.72, 0.68]
        var time = 0.0
        let steps = gaps.map { gap -> Double in
            time += gap
            return time
        }
        return Walk(steps: steps, asked: steps[19] + 0.1, length: time + 0.4)
    }()
}

/// Finds steps in the pull of the phone: a hill that is high enough next to
/// the hills before it, and not too close to the last one.
private struct Gait {
    private var mean: Double = 1
    private var now: Double = 0
    private var last: Double = 0
    private var older: Double = 0
    private var hill: Double = 0
    private var stepped: Double = -1

    init() {}

    mutating func step(_ force: Double, at time: Double) -> Bool {
        mean += (force - mean) * 0.02
        now += (force - mean - now) * 0.35
        defer {
            older = last
            last = now
            // The bar comes down slowly, so a gait that turned gentle is still heard.
            hill *= 0.995
        }
        let bar = max(0.045, hill * 0.5)
        guard last > older, last >= now, last > bar, time - stepped > 0.32, time > 0.5 else { return false }
        hill = hill == 0 ? last : hill * 0.7 + last * 0.3
        stepped = time
        return true
    }
}

@MainActor
private final class Walker: ObservableObject {
    enum Stage { case idle, walking, asked, over }

    @Published private(set) var stage: Stage = Stagehand.demo ? .over : .idle
    @Published private(set) var steps: [Double] = []
    private(set) var walk = Stagehand.demo ? Walk.sample : Walk()
    private(set) var seated = false

    static var able: Bool { Motion.manager.isAccelerometerAvailable }

    private var gait = Gait()
    private var start = Date.now
    /// What the sensor's own clock showed when the walk started.
    private var zero: Double?
    private var asked: Double = 0
    private var loop: Task<Void, Never>?
    private let voice = AVSpeechSynthesizer()

    private var time: Double { Date.now.timeIntervalSince(start) }

    func begin(seated: Bool) {
        stop()
        self.seated = seated
        steps = []
        gait = Gait()
        zero = nil
        asked = 0
        start = .now
        stage = .walking
        Juice.tap(.medium)
        UIApplication.shared.isIdleTimerDisabled = true
        if !seated { listen() }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled, let self else { return }
                self.beat()
            }
        }
    }

    /// Leaves everything as it was before the walk, unless it was finished.
    func stop() {
        halt()
        if stage != .over { stage = .idle }
    }

    func reset() {
        halt()
        steps = []
        stage = .idle
    }

    func tap() {
        guard seated, stage == .walking || stage == .asked else { return }
        steps.append(time)
    }

    private func halt() {
        loop?.cancel()
        loop = nil
        guard stage == .walking || stage == .asked else { return }
        if !seated { Motion.manager.stopAccelerometerUpdates() }
        voice.stopSpeaking(at: .immediate)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func listen() {
        let manager = Motion.manager
        manager.stopAccelerometerUpdates()
        manager.accelerometerUpdateInterval = 1.0 / 50
        manager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let data else { return }
            let a = data.acceleration
            let force = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            let stamp = data.timestamp
            MainActor.assumeIsolated { self?.hear(force, stamp) }
        }
    }

    /// The sensor's stamp and not the time of arrival: a busy screen must not look like a slow step.
    private func hear(_ force: Double, _ stamp: Double) {
        guard stage == .walking || stage == .asked else { return }
        let base = zero ?? stamp - time
        zero = base
        let at = stamp - base
        if gait.step(force, at: at) { steps.append(at) }
    }

    private func beat() {
        switch stage {
        case .walking:
            // Twenty steps, or fourteen seconds from the first one.
            let walked = steps.first.map { time - $0 } ?? 0
            if steps.count >= 20 || walked >= 14 || time >= 20 { ask() }
        case .asked:
            if time - asked >= 12 { finish() }
        default: break
        }
    }

    private func ask() {
        asked = time
        stage = .asked
        // One buzz only when there is no voice: shaking the phone also shakes the measurement.
        guard !Sound.quiet, !Sound.muted, let speaker = ReelVoice.hebrew else {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        Sound.settle()
        let line = AVSpeechUtterance(string: "כמה זה, עשרים ושלוש, כפול שבעים ושמונה?")
        line.voice = speaker
        line.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        voice.speak(line)
    }

    private func finish() {
        let end = time
        halt()
        walk = Walk(steps: steps, asked: asked, length: end)
        stage = .over
        Juice.success()
    }
}
