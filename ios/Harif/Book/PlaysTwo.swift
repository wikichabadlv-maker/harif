import SwiftUI

// MARK: 7 · The drawer nobody mentions

struct DrawerPlay: View {
    var done: () -> Void

    private struct File { var title: String; var letter: String; var note: String; var first: String; var second: String; var drawer: [String]; var end: String }
    private let files: [File] = [
        File(title: "מכתב על השולחן",
             letter: "עבדתי שם 12 שנה. שבוע לפני החג קראו לי לחדר, ובחמש דקות סגרו לי את החיים. לא שאלו מה עם הילדים. לחצו לי יד, ולא הסתכלו לי בעיניים.",
             note: "למנהל יש גרסה משלו.", first: "העובד צודק", second: "המנהל צודק",
             drawer: ["שלוש אזהרות בכתב, חתומות בידי העובד", "הצעה של המנהל לממן לו קורס ולחזור", "תאריך הפיטורים נקבע לבקשת העובד"],
             end: "במגירה חיכתה גרסה שלמה. היא הייתה על השולחן כל הזמן, ושום דבר לא צלצל."),
        File(title: "מכתב שני",
             letter: "הקבלן לקח מקדמה של 30,000 שקלים, הביא שני שקי מלט ונעלם. כבר חודשיים אין לי מטבח, והוא לא עונה.",
             note: "ניסינו להשיג את הקבלן.", first: "הדיירת צודקת", second: "הקבלן צודק", drawer: [],
             end: "המגירה ריקה. הפעם אין צד שני, והרושם הראשון היה נכון. לפתוח היה שווה בכל זאת."),
    ]

    @State private var index = 0
    @State private var ruling: Int? = Stagehand.demo ? 0 : nil
    @State private var sure = Stagehand.demo ? 85.0 : 50.0
    @State private var open = Stagehand.demo
    @State private var closed = Stagehand.demo
    @State private var early: Set<Int> = []
    @State private var sures: [Int] = []
    @State private var summary = false

    private var file: File { files[index] }

    var body: some View {
        if summary {
            PlayPage(title: early.isEmpty ? "פסקת פעמיים, והמגירה נשארה סגורה" : "פתחת את המגירה ב־\(early.count) מתוך 2 לפני שפסקת", button: "ומה זה אומר?", action: done) {
                HStack(spacing: 12) {
                    ForEach(sures.indices, id: \.self) { item in
                        VStack(spacing: 4) {
                            Text("מקרה \(item + 1)").font(.headline).foregroundStyle(Loom.quiet)
                            Text("\(sures[item])%").font(Gallery.display(46)).foregroundStyle(Loom.gold)
                            Text(early.contains(item) ? "בטוח, אחרי שפתחת" : "בטוח, בלי לפתוח").font(.footnote)
                        }
                        .padding(14).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 22))
                    }
                }
                Finding(big: early.isEmpty ? "לא הרגשת שמשהו חסר" : "עצרת לשאול מה חסר",
                        text: early.isEmpty ? "המספר החשוב הוא לא מי צודק. הוא הביטחון שלך לפני שראית את כל מה שהיה על השולחן." : "זה לא קורה לבד. אף אחד לא הזכיר את המגירה, וגם במקרה הבא איש לא יזכיר אותה.")
            }
        } else {
            PlayPage(title: file.title, text: "קרא ופסוק. אין תשובה אחת שמחכה לך.",
                     button: closed ? (index == 0 ? "למקרה הבא" : "מה יצא?") : "זו ההכרעה שלי", enabled: ruling != nil, action: step) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(file.letter).font(.title3).lineSpacing(6).italic()
                    Text(file.note).font(.footnote).opacity(0.65)
                }
                .foregroundStyle(Loom.night).fixedSize(horizontal: false, vertical: true)
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                .background(Loom.cream, in: .rect(cornerRadius: 6)).rotationEffect(.degrees(-0.8)).shadow(color: .black.opacity(0.5), radius: 12, y: 8)
                drawer
                if closed {
                    Finding(big: file.drawer.isEmpty ? "ריקה" : "זה היה במגירה", text: file.end, color: file.drawer.isEmpty ? Loom.mint : Loom.coral)
                } else {
                    HStack(spacing: 10) {
                        ForEach([0, 1], id: \.self) { side in
                            PlainChoice(text: side == 0 ? file.first : file.second) { withAnimation(Gallery.snap) { ruling = side } }
                                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(ruling == side ? Loom.gold : .clear, lineWidth: 2.5) }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("כמה אתה בטוח? \(Int(sure))%").font(.headline).monospacedDigit()
                        Slider(value: $sure, in: 0...100, step: 5).tint(Loom.gold).accessibilityLabel("כמה אתה בטוח")
                    }
                }
            }
            .id(index)
        }
    }

    private var drawer: some View {
        Button {
            guard !open else { return }
            early.insert(index)
            Juice.tap(.rigid)
            Sound.play(.slide)
            withAnimation(Gallery.land) { open = true }
        } label: {
            VStack(spacing: 0) {
                if open {
                    VStack(alignment: .leading, spacing: 8) {
                        if file.drawer.isEmpty { Text("אין כאן כלום.").font(.callout).foregroundStyle(Loom.quiet) }
                        ForEach(file.drawer, id: \.self) { Label($0, systemImage: "doc.text.fill").font(.callout.weight(.semibold)).multilineTextAlignment(.leading) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16).background(.black.opacity(0.45))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x6B4630), Color(hex: 0x4E3121)], startPoint: .top, endPoint: .bottom)
                    Capsule().fill(Loom.gold.opacity(0.75)).frame(width: 54, height: 9)
                }
                .frame(height: 58)
            }
            .clipShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? "מגירה פתוחה" : "מגירה")
    }

    private func step() {
        Juice.tap()
        if !closed {
            sures.append(Int(sure))
            Sound.play(.slide)
            withAnimation(Gallery.land) { open = true; closed = true }
        } else if index == 0 {
            if sures.isEmpty { sures = [Int(sure)] }
            withAnimation(Gallery.land) { index = 1; ruling = nil; sure = 50; open = false; closed = false }
        } else {
            withAnimation(Gallery.land) { summary = true }
        }
    }
}

// MARK: 8 · Average and sum

struct AveragePlay: View {
    var done: () -> Void

    private enum Phase { case ready, flash, average, total, result }
    @State private var phase: Phase = Stagehand.demo ? .result : .ready
    @State private var lines: [CGFloat] = [0.30, 0.52, 0.42, 0.64, 0.24, 0.48]
    @State private var average = Stagehand.demo ? 0.41 : 0.8
    @State private var total = Stagehand.demo ? 1.8 : 1.0

    private var trueAverage: Double { Double(lines.reduce(0, +)) / Double(lines.count) }
    private var trueTotal: Double { Double(lines.reduce(0, +)) }
    private func miss(_ guess: Double, _ real: Double) -> Int { Int((abs(guess - real) / real * 100).rounded()) }

    var body: some View {
        switch phase {
        case .ready:
            PlayPage(title: "שישה קווים יופיעו לשנייה וחצי", text: "רק תסתכל.", button: "קדימה") {
                Juice.tap()
                lines.shuffle()
                phase = .flash
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1_500))
                    withAnimation(.easeOut(duration: 0.2)) { phase = .average }
                }
            } content: { board(show: false) }
        case .flash:
            PlayPage(title: " ", text: " ") { board(show: true) }
        case .average:
            PlayPage(title: "מה היה האורך הממוצע?", text: "הזז את הקו עד שהוא נראה לך כמו קו ממוצע.", button: "כזה") {
                Juice.tap(); withAnimation(Gallery.land) { phase = .total }
            } content: {
                ruler(CGFloat(average), Loom.gold)
                Slider(value: $average, in: 0.1...0.95).tint(Loom.gold).environment(\.layoutDirection, .leftToRight).accessibilityLabel("אורך ממוצע")
            }
        case .total:
            PlayPage(title: "ואם מניחים את כולם אחד אחרי השני?", text: "כמה פעמים הם ימלאו את רוחב המסגרת?", button: "זה הסכום") {
                Juice.tap(); withAnimation(Gallery.land) { phase = .result }
            } content: {
                Text(String(format: "%.1f", total)).font(Gallery.display(84)).foregroundStyle(Loom.sky).frame(maxWidth: .infinity).contentTransition(.numericText())
                Slider(value: $total, in: 0.5...6, step: 0.1).tint(Loom.sky).environment(\.layoutDirection, .leftToRight).accessibilityLabel("אורך כולל")
            }
        case .result:
            PlayPage(title: "שתי שאלות על אותם קווים", button: "ומה זה אומר?", action: done) {
                board(show: true)
                HStack(spacing: 12) {
                    score("הממוצע", miss(average, trueAverage), Loom.gold)
                    score("הסכום", miss(total, trueTotal), Loom.sky)
                }
                if miss(average, trueAverage) < miss(total, trueTotal) {
                    Finding(big: "הממוצע פשוט היה שם", text: "על הממוצע ענית כמעט בלי לחשוב. את הסכום היה צריך לחשב, ולא הייתה לך תשובה מוכנה. הראש המהיר טוב בדוגמה אחת טיפוסית, וגרוע בכמות.")
                } else {
                    Finding(big: "אצלך הסכום יצא מדויק יותר", text: "זה קורה, ואולי חישבת. שים לב רק להרגשה: הממוצע קפץ לבד, והסכום דרש עבודה. הראש המהיר טוב בדוגמה אחת טיפוסית, וגרוע בכמות.")
                }
            }
        }
    }

    private func board(show: Bool) -> some View {
        GeometryReader { box in
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    Capsule().fill(Loom.cream).frame(width: box.size.width * line, height: 7)
                        .offset(x: box.size.width * (1 - line) * [0.1, 0.7, 0.35, 0.9, 0.2, 0.6][index])
                        .frame(maxHeight: .infinity)
                }
            }
            .opacity(show ? 1 : 0)
        }
        .frame(height: 250).padding(.vertical, 12).background(Loom.table, in: .rect(cornerRadius: 26))
        .environment(\.layoutDirection, .leftToRight).accessibilityLabel("שישה קווים באורכים שונים")
    }

    private func ruler(_ share: CGFloat, _ color: Color) -> some View {
        GeometryReader { box in Capsule().fill(color).frame(width: box.size.width * share, height: 9).frame(maxWidth: .infinity, maxHeight: .infinity) }
            .frame(height: 110).background(Loom.table, in: .rect(cornerRadius: 26)).environment(\.layoutDirection, .leftToRight)
    }

    private func score(_ title: String, _ miss: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.headline)
            Text("\(miss)%").font(Gallery.display(48)).foregroundStyle(color)
            Text("רחוק מהאמת").font(.footnote).foregroundStyle(Loom.quiet)
        }
        .padding(14).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 22))
    }
}

// MARK: 9 · The stolen question

/// Six people. First they were only liked or not; later comes the question
/// of who would run a city well.
enum Townsfolk {
    struct Person { var name: String; var warm: String; var fact: String; var skill: Int; var color: Color }
    static let all: [Person] = [
        Person(name: "נועה", warm: "זוכרת את ימי ההולדת של כולם, וצוחקת מהר.", fact: "מעולם לא ניהלה צוות או תקציב.", skill: 1, color: Loom.gold),
        Person(name: "גדעון", warm: "עונה קצר, ולא אומר שלום במעלית.", fact: "ניהל עשר שנים את כספי העירייה השכנה, בלי גירעון.", skill: 6, color: Loom.sky),
        Person(name: "רותם", warm: "תמיד מאחר, אבל מביא קפה לכולם.", fact: "הקים עמותה עם 40 מתנדבים.", skill: 4, color: Loom.mint),
        Person(name: "דליה", warm: "מתקנת לאנשים טעויות באמצע משפט.", fact: "הייתה סגנית ראש עיר במשך שש שנים.", skill: 5, color: Loom.lilac),
        Person(name: "איתי", warm: "שר במקהלה, וכל השכונה אוהבת אותו.", fact: "פתח שני עסקים, ושניהם נסגרו בתוך שנה.", skill: 2, color: Loom.coral),
        Person(name: "מירב", warm: "שותקת בישיבות, ולא באה למסיבות.", fact: "מנהלת מחלקה של 12 עובדים.", skill: 3, color: Loom.cream),
    ]
}

/// One heart scale for all six, on one page.
private struct PeopleMarks: View {
    var symbol: String
    @Binding var marks: [String: Int]

    var body: some View {
        ForEach(Townsfolk.all, id: \.name) { person in
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    Text(String(person.name.prefix(1))).font(.title2.weight(.black)).foregroundStyle(Loom.night).frame(width: 46, height: 46).background(person.color, in: .circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(person.name).font(.headline)
                        Text(person.warm).font(.callout)
                        Text(person.fact).font(.callout).foregroundStyle(Loom.quiet)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 0) {
                    ForEach(1...5, id: \.self) { value in
                        Button { Juice.tap(); withAnimation(Gallery.snap) { marks[person.name] = value } } label: {
                            Image(systemName: value <= (marks[person.name] ?? 0) ? symbol + ".fill" : symbol).font(.title2)
                                .foregroundStyle(value <= (marks[person.name] ?? 0) ? Loom.gold : Loom.quiet).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(Press()).accessibilityLabel("\(value) מתוך 5 ל\(person.name)")
                    }
                }
            }
            .padding(16).background(Loom.table, in: .rect(cornerRadius: 22))
        }
    }
}

struct LikingPlay: View {
    var done: () -> Void
    @State private var marks: [String: Int] = [:]

    var body: some View {
        PlayPage(title: "ועוד שאלה, על משהו אחר לגמרי", text: "שישה אנשים. כמה כל אחד מהם נחמד בעיניך?", button: "זהו", enabled: marks.count == Townsfolk.all.count) {
            BookProgress.shared.like(marks)
            done()
        } content: { PeopleMarks(symbol: "heart", marks: $marks) }
    }
}

struct StolenPlay: View {
    var done: () -> Void
    @ObservedObject private var progress = BookProgress.shared
    @State private var warm: [String: Int] = [:]
    @State private var marks: [String: Int] = Stagehand.demo ? ["נועה": 4, "גדעון": 3, "רותם": 4, "דליה": 2, "איתי": 4, "מירב": 2] : [:]
    @State private var shown = Stagehand.demo
    @State private var late = false

    private var liking: [String: Int] { Stagehand.demo ? ["נועה": 5, "גדעון": 2, "רותם": 4, "דליה": 1, "איתי": 5, "מירב": 2] : progress.liking }

    var body: some View {
        if liking.count < Townsfolk.all.count {
            PlayPage(title: "שישה אנשים", text: "כמה כל אחד מהם נחמד בעיניך?", button: "הלאה", enabled: warm.count == Townsfolk.all.count) {
                late = true
                withAnimation(Gallery.land) { progress.like(warm) }
            } content: { PeopleMarks(symbol: "heart", marks: $warm) }
        } else if !shown {
            PlayPage(title: "מי ינהל היטב עיר?", text: late ? "אותם שישה. עכשיו שאלה אחרת: מי יהיה ראש עיר טוב?" : "אלה השישה שפגשת אחרי פרק 6. שאלה אחרת: מי מהם יהיה ראש עיר טוב?",
                     button: "להשוות", enabled: marks.count == Townsfolk.all.count) { Juice.tap(); withAnimation(Gallery.land) { shown = true } } content: { PeopleMarks(symbol: "star", marks: $marks) }
        } else {
            let heart = link(liking), fact = link(Dictionary(uniqueKeysWithValues: Townsfolk.all.map { ($0.name, $0.skill) }))
            PlayPage(title: "על איזו שאלה ענית?", button: "ומה זה אומר?", action: done) {
                chart
                HStack(spacing: 12) {
                    tie("קשר לחיבה", heart, Loom.coral)
                    tie("קשר לניסיון", fact, Loom.mint)
                }
                if heart > fact + 0.1 {
                    Finding(big: "החיבה גנבה את השאלה", text: "נשאלת מי ינהל עיר, והציונים שלך דומים יותר לאלה שנתת על חיבה. הניסיון היה כתוב מול העיניים.", color: Loom.coral)
                } else if fact > heart + 0.1 {
                    Finding(big: "ענית על השאלה שנשאלה", text: "הציונים שלך הולכים אחרי הניסיון, לא אחרי החיבה. כאן הניסיון היה כתוב. בחיים הוא בדרך כלל לא כתוב, ואז החיבה קופצת ראשונה.", color: Loom.mint)
                } else {
                    Finding(big: "קצת מזה וקצת מזה", text: "החיבה והניסיון משכו באותה מידה. שים לב מי קיבל ממך יותר ממה שמגיע לו לפי הניסיון.")
                }
            }
        }
    }

    /// Two columns of the same six people, and a line from each heart to each star.
    private var chart: some View {
        VStack(spacing: 8) {
            HStack { Text("כמה חיבבת").foregroundStyle(Loom.coral); Spacer(); Text("כמה מתאים").foregroundStyle(Loom.gold) }.font(.subheadline.weight(.heavy))
            Canvas { context, size in
                let left = Self.spread(marks, height: size.height), right = Self.spread(liking, height: size.height)
                for person in Townsfolk.all {
                    let from = CGPoint(x: size.width - 62, y: right[person.name] ?? 0), to = CGPoint(x: 62, y: left[person.name] ?? 0)
                    var path = Path()
                    path.move(to: from)
                    path.addCurve(to: to, control1: CGPoint(x: size.width * 0.6, y: from.y), control2: CGPoint(x: size.width * 0.4, y: to.y))
                    context.stroke(path, with: .color(person.color), lineWidth: 3)
                    context.draw(Text(person.name).font(.footnote.weight(.bold)).foregroundStyle(person.color), at: CGPoint(x: size.width - 28, y: from.y))
                    context.draw(Text(person.name).font(.footnote.weight(.bold)).foregroundStyle(person.color), at: CGPoint(x: 28, y: to.y))
                }
            }
            .frame(height: 230).environment(\.layoutDirection, .leftToRight)
        }
        .padding(16).background(Loom.table, in: .rect(cornerRadius: 24))
        .accessibilityHidden(true)
    }

    /// Where each name stands: by its mark, and never on top of another name.
    private static func spread(_ marks: [String: Int], height: CGFloat) -> [String: CGFloat] {
        let gap: CGFloat = 21, top: CGFloat = 14, bottom = height - 14
        let order = Townsfolk.all.map(\.name).sorted { (marks[$0] ?? 1, $1) > (marks[$1] ?? 1, $0) }
        var spots = order.map { top + (bottom - top) * CGFloat(5 - (marks[$0] ?? 1)) / 4 }
        for index in spots.indices.dropFirst() { spots[index] = max(spots[index], spots[index - 1] + gap) }
        var limit = bottom
        for index in spots.indices.reversed() { spots[index] = min(spots[index], limit); limit = spots[index] - gap }
        return Dictionary(uniqueKeysWithValues: zip(order, spots))
    }

    private func tie(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.bold))
            GeometryReader { box in
                Capsule().fill(Loom.quiet.opacity(0.25)).overlay(alignment: .leading) { Capsule().fill(color).frame(width: box.size.width * max(0.03, value)) }
            }
            .frame(height: 12)
            Text(value > 0.7 ? "חזק" : (value > 0.35 ? "בינוני" : "חלש")).font(.footnote).foregroundStyle(Loom.quiet)
        }
        .padding(14).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 20))
    }

    /// How closely the marks for the mayor follow another set of marks, 0 to 1.
    private func link(_ other: [String: Int]) -> Double {
        let pairs = Townsfolk.all.map { (Double(marks[$0.name] ?? 0), Double(other[$0.name] ?? 0)) }
        let n = Double(pairs.count), a = pairs.map(\.0).reduce(0, +) / n, b = pairs.map(\.1).reduce(0, +) / n
        let top = pairs.reduce(0) { $0 + ($1.0 - a) * ($1.1 - b) }
        let left = pairs.reduce(0) { $0 + ($1.0 - a) * ($1.0 - a) }, right = pairs.reduce(0) { $0 + ($1.1 - b) * ($1.1 - b) }
        guard left > 0, right > 0 else { return 0 }
        return max(0, top / (left * right).squareRoot())
    }
}

// MARK: 17 · Flight school

/// He is the instructor. Twelve landings, and after each he praises, shouts
/// or keeps silent. The landings were written down before he began.
struct FlightPlay: View {
    var done: () -> Void

    private enum Word: String, CaseIterable { case praise = "כל הכבוד", silent = "לשתוק", shout = "מה זה היה?" }
    private enum Phase { case brief, fly, rule, truth }

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var phase: Phase = Stagehand.demo ? .truth : .brief
    @State private var sealed: [Int] = []
    @State private var said: [Word] = []
    @State private var index = 0
    @State private var landed = false
    @State private var fall: CGFloat = 0
    @State private var belief: Int? = Stagehand.demo ? 1 : nil

    var body: some View {
        Group {
            switch phase {
            case .brief:
                PlayPage(title: "היום אתה מדריך טיסה", text: "החניך ינחת 12 פעמים. אחרי כל נחיתה תגיב: לשבח, לשתוק או לצעוק. בסוף תכתוב כלל: מה עובד?", button: "לשדה התעופה") {
                    Juice.tap(); withAnimation(Gallery.land) { phase = .fly }; land()
                } content: {
                    HStack(spacing: 14) {
                        Image(systemName: "envelope.fill").font(.system(size: 44)).foregroundStyle(Loom.gold)
                        Text("המעטפה הזאת נשארת סגורה עד הסוף.").font(.headline).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Loom.table, in: .rect(cornerRadius: 24))
                }
            case .fly: flight
            case .rule:
                PlayPage(title: "אתה מדריך מנוסה עכשיו. מה עובד?", text: "ענה לפי מה שראית.") {
                    history
                    ForEach(Array(["השבחים שיפרו אותו", "הצעקות שיפרו אותו", "שניהם עזרו", "לא ראיתי שמשהו עובד"].enumerated()), id: \.offset) { item, text in
                        PlainChoice(text: text) { Sound.play(.slide); withAnimation(Gallery.land) { belief = item; phase = .truth } }
                    }
                }
            case .truth: truth
            }
        }
        .onAppear {
            guard sealed.isEmpty else { return }
            sealed = Self.write()
            if Stagehand.demo { said = sealed.map { $0 >= 7 ? .praise : ($0 <= 4 ? .shout : .silent) } }
        }
    }

    /// Twelve landings around the same ability, each with its own luck. A
    /// list with no very good or very bad landing teaches nothing, and is drawn again.
    private static func write() -> [Int] {
        for _ in 0..<200 {
            let list = (0..<12).map { _ in min(10, max(1, Int((5.5 + (Double.random(in: -1...1) + Double.random(in: -1...1) + Double.random(in: -1...1)) * 2.4).rounded()))) }
            if list.dropLast().filter({ $0 >= 8 }).count >= 2, list.dropLast().filter({ $0 <= 3 }).count >= 2 { return list }
        }
        return [6, 9, 5, 2, 6, 8, 6, 3, 5, 9, 4, 6]
    }

    private var flight: some View {
        let score = sealed[safe: index] ?? 5
        return VStack(spacing: 14) {
            HStack {
                Text("נחיתה \(index + 1) מתוך 12").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold)
                Spacer()
                Image(systemName: "envelope.fill").foregroundStyle(Loom.gold).accessibilityLabel("המעטפה סגורה")
            }
            .padding(.horizontal, 20).padding(.top, 10)
            GeometryReader { box in
                let w = box.size.width, h = box.size.height
                // A good landing touches the mark; a poor one falls short and hops.
                let touch = w * (0.5 + 0.035 * CGFloat(10 - score))
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x24345E), Color(hex: 0xE08A5B)], startPoint: .top, endPoint: .bottom)
                    Rectangle().fill(Color(hex: 0x2B2B33)).frame(height: h * 0.2).frame(maxHeight: .infinity, alignment: .bottom)
                    Capsule().fill(Loom.cream).frame(width: 46, height: 6).position(x: w * 0.5, y: h * 0.88)
                    Image(systemName: "airplane").font(.system(size: 52)).foregroundStyle(Loom.cream)
                        .rotationEffect(.degrees(180 - Double(1 - fall) * 18))
                        .position(x: w * 1.1 + (touch - w * 1.1) * fall, y: h * 0.12 + (h * 0.7) * fall)
                }
            }
            .frame(height: 260).clipShape(.rect(cornerRadius: 28)).padding(.horizontal, 16)
            .environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
            VStack(spacing: 0) {
                Text(landed ? "\(score)" : " ").font(Gallery.display(76)).foregroundStyle(score >= 7 ? Loom.mint : (score <= 4 ? Loom.coral : Loom.cream))
                Text(landed ? "ציון הנחיתה, מ־1 עד 10" : " ").font(.footnote).foregroundStyle(Loom.quiet)
            }
            history.padding(.horizontal, 16)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                ForEach(Word.allCases, id: \.self) { word in
                    Button { say(word) } label: {
                        VStack(spacing: 5) {
                            Image(systemName: Self.symbol(word)).font(.title2)
                            Text(word.rawValue).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .foregroundStyle(Loom.night).frame(maxWidth: .infinity, minHeight: 74)
                        .background(Self.color(word), in: .rect(cornerRadius: 20))
                    }
                    .buttonStyle(Press())
                }
            }
            .disabled(!landed).opacity(landed ? 1 : 0.4)
            .padding(.horizontal, 16).padding(.bottom, 14)
        }
    }

    private static func symbol(_ word: Word) -> String { word == .praise ? "hand.thumbsup.fill" : (word == .shout ? "megaphone.fill" : "ellipsis") }
    private static func color(_ word: Word) -> Color { word == .praise ? Loom.mint : (word == .shout ? Loom.coral : Loom.quiet) }

    /// Every landing so far, with what was said after it. Time runs from right to left.
    private var history: some View {
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(0..<12, id: \.self) { item in
                let known = item < index || (item == index && landed) || phase == .rule || phase == .truth
                VStack(spacing: 4) {
                    Text(known ? "\(sealed[safe: item] ?? 0)" : " ").font(.caption2.weight(.bold))
                    RoundedRectangle(cornerRadius: 4).fill(known ? Loom.cream : Loom.quiet.opacity(0.2)).frame(height: known ? CGFloat(sealed[safe: item] ?? 0) * 5 : 4)
                    Image(systemName: said[safe: item].map(Self.symbol) ?? "circle").font(.system(size: 10)).frame(height: 13).foregroundStyle(said[safe: item].map(Self.color) ?? Loom.quiet.opacity(0.3))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 88, alignment: .bottom).padding(12).background(Loom.table, in: .rect(cornerRadius: 20))
        .accessibilityHidden(true)
    }

    private func land() {
        landed = false
        fall = 0
        withAnimation(still ? nil : .easeOut(duration: 1.0)) { fall = 1 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(still ? 100 : 1_000))
            Sound.play((sealed[safe: index] ?? 5) >= 7 ? .coin : ((sealed[safe: index] ?? 5) <= 4 ? .crash : .build))
            Juice.tap(.medium)
            withAnimation(Gallery.land) { landed = true }
        }
    }

    private func say(_ word: Word) {
        guard landed else { return }
        said.append(word)
        Juice.tap()
        if index == 11 { withAnimation(Gallery.land) { phase = .rule } } else { index += 1; land() }
    }

    /// Of the landings followed by this word, how many moved this way next time.
    private func after(_ word: Word, better: Bool) -> (hits: Int, all: Int) {
        let spots = said.indices.dropLast().filter { said[$0] == word }
        return (spots.filter { better ? sealed[$0 + 1] > sealed[$0] : sealed[$0 + 1] < sealed[$0] }.count, spots.count)
    }

    private func edge(high: Bool) -> (hits: Int, all: Int) {
        let spots = sealed.indices.dropLast().filter { high ? sealed[$0] >= 7 : sealed[$0] <= 4 }
        return (spots.filter { high ? sealed[$0 + 1] < sealed[$0] : sealed[$0 + 1] > sealed[$0] }.count, spots.count)
    }

    private var truth: some View {
        let shout = after(.shout, better: true), praise = after(.praise, better: false)
        let low = sealed.isEmpty ? (0, 0) : edge(high: false), high = sealed.isEmpty ? (0, 0) : edge(high: true)
        return PlayPage(title: "פותחים את המעטפה", button: "ומה זה אומר?", action: done) {
            VStack(alignment: .leading, spacing: 12) {
                Text("נכתב לפני הנחיתה הראשונה").font(.caption.weight(.heavy)).foregroundStyle(Loom.night.opacity(0.6))
                // One number over each landing below, in the same order.
                HStack(spacing: 5) {
                    ForEach(sealed.indices, id: \.self) { item in Text("\(sealed[item])").font(.headline.weight(.black)).monospacedDigit().minimumScaleFactor(0.7).lineLimit(1).frame(maxWidth: .infinity) }
                }
            }
            .foregroundStyle(Loom.night).padding(.horizontal, 12).padding(.vertical, 18).frame(maxWidth: .infinity, alignment: .leading).background(Loom.cream, in: .rect(cornerRadius: 10))
            history
            Finding(big: "כל הציונים נקבעו מראש", text: "שום דבר שאמרת לא שינה נחיתה אחת." + (belief == 3 ? " וזה בדיוק מה שחשדת." : ""), color: Loom.coral)
            VStack(alignment: .leading, spacing: 10) {
                if shout.all > 0 { Text("אחרי צעקה הוא השתפר ב־\(shout.hits) מתוך \(shout.all) פעמים.") }
                if praise.all > 0 { Text("אחרי שבח הוא ירד ב־\(praise.hits) מתוך \(praise.all) פעמים.") }
                Text("ובלי קשר למה שאמרת: אחרי נחיתה גרועה בא שיפור ב־\(low.0) מתוך \(low.1), ואחרי נחיתה טובה באה ירידה ב־\(high.0) מתוך \(high.1).").foregroundStyle(Loom.gold)
            }
            .font(.body.weight(.semibold)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            Text("אחרי משהו קיצוני בא משהו רגיל יותר. מי שצועק רק אחרי נחיתות גרועות יראה שיפור, ויחשוב שהצעקה עבדה.").font(.body).lineSpacing(4)
        }
    }
}
