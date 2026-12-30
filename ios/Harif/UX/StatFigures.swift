import SwiftUI

/// The experiments of the statistics chapter. Each one lets the finger find
/// out what the paragraph beside it claims about samples and numbers.

/// The same numbers every time, so that a picture can be spoken about.
private func chance(_ seed: Int) -> Double {
    let value = sin(Double(seed) * 127.1 + 311.7) * 43758.5453
    return value - value.rounded(.down)
}

/// A row of two or three choices, as in the other figures.
private struct Choices: View {
    var names: [String]
    @Binding var chosen: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(names.indices, id: \.self) { index in
                Button { Juice.tap(); withAnimation(Gallery.land) { chosen = index } } label: {
                    Text(names[index]).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
                        .foregroundStyle(chosen == index ? Juice.ink : .white)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen == index ? Gallery.ochre : Color.white.opacity(0.18), in: .capsule)
                }
                .buttonStyle(Press())
                .accessibilityAddTraits(chosen == index ? .isSelected : [])
            }
        }
    }
}

// MARK: Pot

/// A pot and one spoon. Before it is stirred, the spoon tells about the place
/// it was put in; after, about the whole pot.
struct PotFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var stir = 0.0
    @State private var tasted: [Bool] = []
    @State private var settling = false

    static let share = 0.4

    var body: some View {
        VStack(spacing: 14) {
            PotPicture(stir: stir)
                .frame(height: 240)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityElement()
                .accessibilityLabel(stir > 0.5 ? "סיר מעורבב, שני הצבעים מפוזרים" : "סיר שלא עורבב, כל צבע בצד אחר")
            HStack(spacing: 5) {
                ForEach(0..<10, id: \.self) { index in
                    Circle().fill(tasted.indices.contains(index) ? (tasted[index] ? Gallery.ochre : .white) : .white.opacity(0.16))
                        .frame(maxWidth: 24).aspectRatio(1, contentMode: .fit)
                }
            }
            .accessibilityHidden(true)
            FigureText(text: words, lines: 3)
            HStack {
                FigureButton(title: "לטעום", symbol: "fork.knife", on: !settling) { taste() }
                FigureButton(title: stir > 0.5 ? "מההתחלה" : "לערבב", symbol: stir > 0.5 ? "arrow.counterclockwise" : "tornado", on: !settling) { turn() }
            }
        }
        .onAppear { if Stagehand.demo { stir = 1; tasted = PotPicture.spoon(1) } }
    }

    private var words: String {
        guard !tasted.isEmpty else { return stir > 0.5 ? "עכשיו הצבעים מפוזרים. טעם שוב מאותו מקום." : "בסיר יש 40 אחוז זהובים. הכפית נכנסת תמיד מהצד השמאלי, הקרוב ליד." }
        let gold = tasted.filter(\.self).count
        return "בכפית \(gold * 10) אחוז זהובים, ובסיר 40. " + (stir > 0.5 ? "קרוב, ואותה כפית בדיוק. מה שהשתנה הוא הערבוב." : "הכפית לא שיקרה. היא סיפרה רק על הצד שלה.")
    }

    private func taste() {
        Sound.play(.coin)
        withAnimation(still ? nil : Gallery.land) { tasted = PotPicture.spoon(stir) }
    }

    private func turn() {
        Sound.play(.slide)
        settling = true
        tasted = []
        withAnimation(still ? nil : .easeInOut(duration: 1.6)) { stir = stir > 0.5 ? 0 : 1 } completion: { settling = false }
    }
}

private struct PotPicture: View, Animatable {
    var stir: Double
    var animatableData: Double { get { stir } set { stir = newValue } }

    private static let count = 260

    /// Where each piece stands in a pot of radius one, and whether it is gold.
    static func pieces(_ stir: Double) -> [(x: Double, y: Double, gold: Bool)] {
        (0..<count).map { index in
            let far = ((Double(index) + 0.5) / Double(count)).squareRoot()
            let angle = Double(index) * 2.39996
            let x = far * cos(angle), y = far * sin(angle)
            // The gold side holds two fifths of the pot.
            let before = x + 0.08 * sin(y * 5) < -0.158
            let after = chance(index + 3) < PotFigure.share
            let turned = angle + stir * 9 * (1.25 - far * 0.6)
            return (far * cos(turned) * 0.93, far * sin(turned) * 0.93, chance(index + 700) < stir ? after : before)
        }
    }

    /// The ten pieces nearest to the place the spoon always goes to.
    static func spoon(_ stir: Double) -> [Bool] {
        pieces(stir).sorted { hypot($0.x + 0.62, $0.y - 0.1) < hypot($1.x + 0.62, $1.y - 0.1) }.prefix(10).map(\.gold)
    }

    var body: some View {
        Canvas { canvas, size in
            let middle = CGPoint(x: size.width / 2, y: size.height / 2), radius = min(size.width, size.height) / 2 - 12
            func disc(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
            for side in [-1.0, 1.0] {
                canvas.fill(Path(roundedRect: CGRect(x: middle.x + side * (radius + 14) - 12, y: middle.y - 24, width: 24, height: 48), cornerRadius: 10), with: .color(.white.opacity(0.5)))
            }
            canvas.fill(disc(middle.x, middle.y, radius + 11), with: .color(.white.opacity(0.65)))
            canvas.fill(disc(middle.x, middle.y, radius), with: .color(Color(hex: 0x3A2A22)))
            for piece in Self.pieces(stir) {
                canvas.fill(disc(middle.x + piece.x * radius, middle.y + piece.y * radius, radius * 0.047), with: .color(piece.gold ? Gallery.ochre : .white))
            }
            canvas.stroke(disc(middle.x - 0.62 * radius, middle.y + 0.1 * radius, radius * 0.24), with: .color(.white), style: StrokeStyle(lineWidth: 4, dash: [7, 5]))
        }
    }
}

// MARK: Seesaw

/// Five waits for a bus. The last one can be dragged far away: the mean goes
/// after it, and the median stays with the others.
struct SeesawFigure: View {
    @State private var last = 6.0

    private var waits: [Double] { [2, 3, 4, 5, last] }
    private var mean: Double { waits.reduce(0, +) / 5 }

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                let place = { (value: Double) in 16 + (box.size.width - 32) * value / 60 }
                ZStack {
                    Capsule().fill(.white.opacity(0.35)).frame(height: 5).position(x: box.size.width / 2, y: 92)
                    ForEach(waits.indices, id: \.self) { index in
                        Circle().fill(index == 4 ? Gallery.ochre : .white).frame(width: 22, height: 22).position(x: place(waits[index]), y: 78)
                    }
                    Triangle().fill(Gallery.ochre).frame(width: 30, height: 26).position(x: place(mean), y: 110)
                    Text("ממוצע \(mean.formatted(.number.precision(.fractionLength(0...1))))").font(.subheadline.weight(.heavy))
                        .position(x: min(max(place(mean), 52), box.size.width - 52), y: 140)
                    Text("חציון 4").font(.subheadline.weight(.heavy)).position(x: max(place(4), 40), y: 22)
                    Path { $0.move(to: CGPoint(x: place(4), y: 34)); $0.addLine(to: CGPoint(x: place(4), y: 64)) }.stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
            .frame(height: 156)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            Slider(value: $last, in: 6...60, step: 1).tint(Gallery.ochre)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel("ההמתנה החמישית").accessibilityValue("\(Int(last)) דקות")
            FigureText(text: words, lines: 3)
        }
        .onAppear { if Stagehand.demo { last = 46 } }
    }

    private var words: String {
        if last < 9 { return "חמישה נוסעים חיכו 2, 3, 4, 5 ו־\(Int(last)) דקות. הממוצע והחציון שכנים. גרור את האחרון ימינה." }
        if mean <= 5 { return "אדם אחד חיכה \(Int(last)) דקות. הממוצע מתחיל לזוז אחריו, והחציון לא." }
        return "הממוצע הוא \(mean.formatted(.number.precision(.fractionLength(0...1)))) דקות, וארבעה מתוך חמישה חיכו פחות ממנו. החציון עדיין יושב על אדם שהיה שם."
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

// MARK: Net

/// The same sixty percent from ever larger samples, and how wide the net
/// around it must be to catch the truth.
struct NetFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var step = 0.0

    private let sizes = [5, 10, 20, 40, 100, 400, 1000]

    /// Wilson's interval, which holds for small samples too.
    static func net(_ share: Double, _ people: Int) -> (low: Double, high: Double) {
        let n = Double(people), z = 1.96, base = 1 + z * z / n
        let middle = (share + z * z / (2 * n)) / base
        let half = z * (share * (1 - share) / n + z * z / (4 * n * n)).squareRoot() / base
        return (middle - half, middle + half)
    }

    var body: some View {
        let people = sizes[Int(step)], net = Self.net(0.6, people)
        let low = Int((net.low * 100).rounded()), high = Int((net.high * 100).rounded())
        VStack(spacing: 14) {
            Text("\(people) אנשים").font(Gallery.display(40)).contentTransition(.numericText())
            GeometryReader { box in
                let place = { (value: Double) in 8 + (box.size.width - 16) * value }
                ZStack {
                    Capsule().fill(.white.opacity(0.3)).frame(height: 5).position(x: box.size.width / 2, y: 60)
                    RoundedRectangle(cornerRadius: 14).fill(Gallery.ochre.opacity(0.45))
                        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Gallery.ochre, lineWidth: 3) }
                        .frame(width: place(net.high) - place(net.low), height: 54).position(x: (place(net.low) + place(net.high)) / 2, y: 60)
                    Circle().fill(.white).frame(width: 22, height: 22).position(x: place(0.6), y: 60)
                    Text("\(low)%").font(.headline).position(x: max(22, place(net.low)), y: 16)
                    Text("\(high)%").font(.headline).position(x: min(box.size.width - 22, place(net.high)), y: 16)
                    ForEach([0, 50, 100], id: \.self) { mark in
                        Text("\(mark)").font(.caption.weight(.bold)).opacity(0.8).position(x: min(max(place(Double(mark) / 100), 12), box.size.width - 14), y: 104)
                    }
                }
            }
            .frame(height: 116)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            Slider(value: $step, in: 0...Double(sizes.count - 1), step: 1).tint(Gallery.ochre)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel("גודל המדגם").accessibilityValue("\(people) אנשים, הרשת בין \(low) ל־\(high) אחוז")
            FigureText(text: words(people, high - low), lines: 3)
        }
        .animation(still ? nil : Gallery.land, value: step)
        .onAppear { if Stagehand.demo { step = 2 } }
    }

    private func words(_ people: Int, _ width: Int) -> String {
        switch people {
        case 5: "שלושה מתוך חמישה ענו כן. זה 60 אחוז, והרשת כמעט בגודל הים."
        case 10, 20: "אותם 60 אחוז, והרשת ברוחב \(width) נקודות. עדיין אי אפשר לומר ״רוב״."
        case 40: "רוחב הרשת \(width) נקודות. היא עדיין כוללת את 50."
        case 100: "פי עשרה אנשים מאשר בעשרה, והרשת הצטמצמה רק לקצת יותר משליש."
        default: "רוחב הרשת \(width) נקודות. בסקרים קוראים לחצי ממנה ״טעות הדגימה״."
        }
    }
}

// MARK: Shots

/// A target that was drawn before the shots, and one drawn after them.
struct ShotsFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var mode = 0
    @State private var round = 0
    @State private var drawn = false

    private var shots: [CGPoint] { round == 0 ? [] : (0..<26).map { CGPoint(x: 0.05 + 0.9 * chance(round * 97 + $0 * 2), y: 0.07 + 0.86 * chance(round * 97 + $0 * 2 + 1)) } }
    private let reach = 0.17

    var body: some View {
        VStack(spacing: 14) {
            Choices(names: ["מטרה קודם", "מטרה אחר כך"], chosen: $mode)
            GeometryReader { box in
                let size = box.size, spot = target, wide = reach * size.width
                ZStack {
                    ForEach(1..<6, id: \.self) { board in
                        Rectangle().fill(.black.opacity(0.18)).frame(width: 2).position(x: size.width * CGFloat(board) / 6, y: size.height / 2)
                    }
                    if mode == 0 || drawn {
                        ZStack {
                            ForEach(0..<4, id: \.self) { ring in Circle().fill(ring % 2 == 0 ? .white : Gallery.red).padding(wide * CGFloat(ring) * 0.25) }
                        }
                        .frame(width: wide * 2, height: wide * 2).position(x: spot.x * size.width, y: spot.y * size.height)
                        .transition(still ? .opacity : .scale.combined(with: .opacity))
                    }
                    ForEach(shots.indices, id: \.self) { index in
                        Circle().fill(Juice.ink).overlay { Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2) }.frame(width: 13, height: 13)
                            .position(x: shots[index].x * size.width, y: shots[index].y * size.height)
                    }
                }
            }
            .aspectRatio(1.5, contentMode: .fit)
            .background(Color(hex: 0x9A7650), in: .rect(cornerRadius: 18))
            .clipShape(.rect(cornerRadius: 18))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            FigureText(text: words, lines: 3)
            HStack {
                FigureButton(title: "לירות בעיניים עצומות", symbol: "scope") {
                    Sound.play(.snap)
                    withAnimation(still ? nil : Gallery.land) { round += 1; drawn = false }
                }
                if mode == 1 {
                    FigureButton(title: "לצייר", symbol: "paintbrush.fill", on: round > 0 && !drawn) {
                        Sound.play(.cheer)
                        withAnimation(still ? nil : .spring(response: 0.5, dampingFraction: 0.6)) { drawn = true }
                    }
                }
            }
        }
        .onChange(of: mode) { round = 0; drawn = false }
        .onAppear { if Stagehand.demo { mode = 1; Task { round = 3; drawn = true } } }
    }

    /// Set in advance it stands in the middle; set after, it goes to the crowd.
    private var target: CGPoint {
        guard mode == 1 else { return CGPoint(x: 0.5, y: 0.5) }
        return shots.max { hits($0) < hits($1) } ?? CGPoint(x: 0.5, y: 0.5)
    }

    private func hits(_ spot: CGPoint) -> Int { shots.filter { hypot($0.x - spot.x, ($0.y - spot.y) / 1.5) <= reach }.count }

    private var words: String {
        guard round > 0 else { return mode == 0 ? "המטרה כבר על הקיר. 26 יריות אקראיות." : "קיר ריק. קודם יורים, ואז מחפשים איפה יצא צפוף." }
        if mode == 1, !drawn { return "איפה הכי צפוף? שם נצייר את המטרה." }
        return mode == 0 ? "\(hits(target)) פגיעות מתוך 26. זה מה שמזל נותן, וזה מספר כן." : "\(hits(target)) פגיעות מתוך 26, והיורה עדיין עיוור. מטרה שצוירה אחרי היריות לא מודדת שום דבר."
    }
}

// MARK: Luck

/// A world in which nothing happens: eight people toss coins, a hundred times
/// over. How often does luck alone reach the line?
struct LuckFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var heights = Array(repeating: 0, count: 9)
    @State private var line = 1

    private var total: Int { heights.reduce(0, +) }
    private var bar: Int { line + 5 }

    var body: some View {
        VStack(spacing: 14) {
            Choices(names: ["קו: 5 מ־8", "6 מ־8", "7 מ־8"], chosen: Binding(get: { line }, set: { line = $0 }))
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(0..<9, id: \.self) { yes in
                    VStack(spacing: 4) {
                        Text(heights[yes] == 0 ? " " : "\(heights[yes])").font(.caption2.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                        RoundedRectangle(cornerRadius: 5).fill(yes >= line + 5 ? Gallery.ochre : .white.opacity(0.75))
                            .frame(height: max(3, 130 * CGFloat(heights[yes]) / CGFloat(max(heights.max() ?? 1, 1))))
                        Text("\(yes)").font(.caption.weight(.heavy))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 172, alignment: .bottom)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            FigureText(text: words, lines: 3)
            HStack {
                FigureButton(title: "עוד 100 עולמות", symbol: "dice.fill") { toss(100) }
                FigureButton(title: "מחדש", symbol: "arrow.counterclockwise", on: total > 0) { withAnimation(still ? nil : Gallery.land) { heights = Array(repeating: 0, count: 9) } }
            }
        }
        .onAppear { if Stagehand.demo { heights = [2, 14, 47, 85, 112, 83, 43, 12, 2] } }
    }

    private var words: String {
        guard total > 0 else { return "בכל עולם שמונה אנשים מטילים מטבע, ואין שום השפעה. כמה פעמים בכל זאת יצאו \(bar) או יותר?" }
        let lucky = heights[bar...].reduce(0, +)
        return "ב־\(lucky) מתוך \(total) עולמות, שהם \(Int((Double(lucky) / Double(total) * 100).rounded())) אחוז, המזל לבדו הגיע לקו. " + (line == 0 ? "קו כזה לא מגן מפני כלום." : line == 1 ? "די הרבה בשביל מקרה." : "כאן כבר קשה למזל, ולכן התוצאה אומרת יותר.")
    }

    private func toss(_ times: Int) {
        Sound.play(.beads)
        var next = heights
        for _ in 0..<times { next[(0..<8).filter { _ in Bool.random() }.count] += 1 }
        withAnimation(still ? nil : Gallery.land) { heights = next }
    }
}

// MARK: Rain

/// Two things that go together because of a third. Once the days are parted
/// by the rain, nothing is left between them.
struct RainFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var view = 0

    private var days: [(x: Double, y: Double, wet: Bool)] {
        (0..<28).map { index in
            let wet = index % 2 == 0, shift = wet ? 0.5 : 0.0
            return (0.06 + shift + 0.38 * chance(index * 3 + 11), 0.06 + shift + 0.38 * chance(index * 3 + 1322), wet)
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            Choices(names: ["כל הימים", "לפי גשם", "רק יבשים"], chosen: $view)
            GeometryReader { box in
                let size = box.size
                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: 2, y: 0)); path.addLine(to: CGPoint(x: 2, y: size.height - 2)); path.addLine(to: CGPoint(x: size.width, y: size.height - 2))
                    }
                    .stroke(.white.opacity(0.5), lineWidth: 3)
                    ForEach(days.indices, id: \.self) { index in
                        let day = days[index]
                        Image(systemName: view == 0 ? "circle.fill" : day.wet ? "cloud.rain.fill" : "sun.max.fill").font(.system(size: view == 0 ? 15 : 20, weight: .bold))
                            .foregroundStyle(view == 0 ? .white : day.wet ? .white : Gallery.ochre)
                            .opacity(view == 2 && day.wet ? 0.12 : 1)
                            .position(x: size.width * day.x, y: size.height * (1 - day.y))
                    }
                }
            }
            .frame(height: 220)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            Text("לרוחב: מטריות שנמכרו. לגובה: דקות בפקק.").font(.caption.weight(.bold)).opacity(0.85).frame(maxWidth: .infinity, alignment: .leading)
            FigureText(text: ["ככל שנמכרו יותר מטריות, הפקק היה ארוך יותר. כל נקודה היא יום. האם מטריות עושות פקקים?",
                              "עכשיו רואים מי עומד מאחור. בימי גשם גם קונים מטריות וגם נוסעים לאט.",
                              "בין הימים היבשים לבדם לא נשאר כמעט קשר. הגשם הסביר את הכול."][view], lines: 3)
        }
        .animation(still ? nil : Gallery.land, value: view)
        .onAppear { if Stagehand.demo { view = 1 } }
    }
}
