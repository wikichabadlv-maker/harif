import SwiftUI

/// The frame of every experience: a line of what to do, the thing itself,
/// and the one button. The name of the chapter is not told yet.
struct PlayPage<Content: View>: View {
    var title: String
    var text: String?
    var button: String?
    var enabled = true
    var action: () -> Void = {}
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title).font(Gallery.serif(27)).fixedSize(horizontal: false, vertical: true)
                        if let text { Text(text).font(.body).lineSpacing(3).foregroundStyle(Loom.quiet).fixedSize(horizontal: false, vertical: true) }
                    }
                    content
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            }
            if let button { CourseButton(title: button, enabled: enabled, action: action) }
        }
    }
}

/// What came out, said plainly, also when the trick did not work on him.
struct Finding: View {
    var big: String
    var text: String
    var color = Loom.gold

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(big).font(Gallery.serif(25)).foregroundStyle(color)
            Text(text).font(.body).lineSpacing(4)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(Loom.table, in: .rect(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(color.opacity(0.5), lineWidth: 1.5) }
        .transition(.scale(scale: 0.96).combined(with: .opacity))
    }
}

// MARK: 1 · Two lines

struct LinesPlay: View {
    var done: () -> Void
    @State private var length: Double = Stagehand.demo ? 1.14 : 0.72
    @State private var chosen: Double? = Stagehand.demo ? 1.14 : nil
    @State private var measured = false

    var body: some View {
        PlayPage(title: chosen == nil ? "כוון את הקו התחתון עד ששניהם שווים" : (measured ? "עכשיו הם שווים. הסתכל שוב" : "נמדוד"),
                 text: chosen == nil ? "רק את הקו עצמו, בלי הכנפיים. לפי העין, בלי סרגל." : nil,
                 button: chosen == nil ? "שווים" : (measured ? "ומה זה אומר?" : "להשוות אותם באמת"), action: step) {
            Canvas { context, size in
                let base = size.width * 0.52
                line(&context, size: size, y: size.height * 0.28, length: base, out: true, color: Loom.coral)
                line(&context, size: size, y: size.height * 0.72, length: base * length, out: false, color: Loom.gold)
                if chosen != nil {
                    // A ruler from the ends of the upper line.
                    for x in [size.width / 2 - base / 2, size.width / 2 + base / 2] {
                        var rule = Path()
                        rule.move(to: CGPoint(x: x, y: size.height * 0.1))
                        rule.addLine(to: CGPoint(x: x, y: size.height * 0.9))
                        context.stroke(rule, with: .color(Loom.mint), style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
                    }
                }
            }
            .frame(height: 290).background(Loom.table, in: .rect(cornerRadius: 28))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("שני קווים. לעליון כנפיים פתוחות החוצה, לתחתון ראשי חץ")
            if chosen == nil {
                Slider(value: $length, in: 0.6...1.45).tint(Loom.gold).environment(\.layoutDirection, .leftToRight)
                    .accessibilityLabel("אורך הקו התחתון")
            }
            if let chosen, !measured { Finding(big: gap(chosen), text: "הקווים המקווקווים מסמנים את הקצוות של הקו העליון.") }
            if measured { Finding(big: "הידיעה לא עזרה", text: "אתה יודע שהם שווים, כי מדדנו. ואם אתה כמו רוב האנשים, העליון עדיין נראה ארוך יותר. הרושם הזה קפץ לבד, ואתה לא יכול לכבות אותו.", color: Loom.mint) }
        }
    }

    private func gap(_ value: Double) -> String {
        let percent = Int(((value - 1) * 100).rounded())
        if abs(percent) < 2 { return "כמעט מושלם. העין שלך טובה" }
        return percent > 0 ? "הקו שלך ארוך ב־\(percent)%" : "הקו שלך קצר ב־\(-percent)%"
    }

    private func step() {
        Juice.tap()
        if chosen == nil { withAnimation(Gallery.land) { chosen = length } }
        else if !measured { withAnimation(Gallery.land) { length = 1; measured = true } }
        else { done() }
    }

    private func line(_ context: inout GraphicsContext, size: CGSize, y: CGFloat, length: CGFloat, out: Bool, color: Color) {
        let left = CGPoint(x: size.width / 2 - length / 2, y: y), right = CGPoint(x: size.width / 2 + length / 2, y: y)
        var path = Path()
        path.move(to: left)
        path.addLine(to: right)
        let wing: CGFloat = 30
        for (end, side) in [(left, CGFloat(-1)), (right, CGFloat(1))] {
            for up in [CGFloat(-1), 1] {
                path.move(to: end)
                path.addLine(to: CGPoint(x: end.x + wing * side * (out ? 1 : -1), y: end.y + wing * 0.8 * up))
            }
        }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 5, lineCap: .round))
    }
}

// MARK: 2 · Add three

struct PlusPlay: View {
    var done: () -> Void

    private enum Phase { case ready, showing, typing, asked, result }
    @State private var phase: Phase = Stagehand.demo ? .result : .ready
    @State private var round = 0
    @State private var digits: [Int] = []
    @State private var at = 0
    @State private var typed: [Int] = []
    @State private var began = Date.now
    @State private var scores: [(right: Int, seconds: Double)] = Stagehand.demo ? [(4, 5.2), (2, 11.8)] : []
    @State private var iris = Loom.sky
    @State private var saw: Bool?

    private var plus: Int { round == 0 ? 1 : 3 }

    var body: some View {
        switch phase {
        case .ready:
            PlayPage(title: round == 0 ? "ארבע ספרות. לכל אחת הוסף 1" : "עכשיו אותו דבר, אבל הוסף 3",
                     text: round == 0 ? "הן יופיעו אחת אחרי השנייה. למשל 5294 הופך ל־6305." : "למשל 5294 הופך ל־8527. אחרי 9 מתחילים שוב מאפס.",
                     button: "קדימה", action: show) { eye(0.38 + 0.12 * CGFloat(round)) }
        case .showing:
            PlayPage(title: "זכור, והוסף \(plus)") {
                eye(0.45 + CGFloat(at) * (round == 0 ? 0.05 : 0.11))
                Text(digits.indices.contains(at) ? "\(digits[at])" : " ").font(.system(size: 110, weight: .black, design: .rounded))
                    .frame(maxWidth: .infinity).id(at).transition(.opacity)
            }
        case .typing:
            PlayPage(title: "מה יצא? (כל ספרה ועוד \(plus))") {
                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { index in
                        Text(typed.indices.contains(index) ? "\(typed[index])" : " ").font(.system(size: 40, weight: .black, design: .rounded))
                            .frame(maxWidth: .infinity, minHeight: 70).background(Loom.table, in: .rect(cornerRadius: 16))
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 0], id: \.self) { digit in
                        Button { type(digit) } label: {
                            Text("\(digit)").font(.title.weight(.bold)).frame(maxWidth: .infinity, minHeight: 58).background(Loom.table, in: .rect(cornerRadius: 16))
                        }
                        .buttonStyle(Press())
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
            }
        case .asked:
            PlayPage(title: "שאלה קטנה: בזמן שהספרות הופיעו, השתנה משהו במסך?") {
                PlainChoice(text: "לא שמתי לב לכלום") { answer(false) }
                PlainChoice(text: "כן, צבע העין השתנה") { answer(true) }
                PlainChoice(text: "כן, הספרות נעשו גדולות יותר") { answer(false) }
            }
        case .result:
            PlayPage(title: "כמה זה עלה לך?", button: "ומה זה אומר?", action: done) {
                eye(0.9)
                HStack(spacing: 12) {
                    ForEach(scores.indices, id: \.self) { index in
                        VStack(spacing: 4) {
                            Text(index == 0 ? "הוסף 1" : "הוסף 3").font(.headline).foregroundStyle(index == 0 ? Loom.mint : Loom.coral)
                            Text(String(format: "%.1f", scores[index].seconds)).font(Gallery.display(44))
                            Text("שניות · \(scores[index].right) מתוך 4 נכונות").font(.footnote).foregroundStyle(Loom.quiet).multilineTextAlignment(.center)
                        }
                        .padding(14).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 22))
                    }
                }
                Finding(big: saw == true ? "ראית את העין מתחלפת" : "צבע העין התחלף באמצע",
                        text: saw == true ? "רבים מחמיצים את זה, כי כל הקשב תפוס בספרות. נשאר לך עודף." : "זה קרה מול העיניים שלך, בסיבוב השני. כשהתקציב תפוס בספרות, הראש מפיל את כל השאר.")
                Text("העין כאן מצוירת. אצל אנשים אמיתיים האישון באמת מתרחב כשקשה.").font(.footnote).foregroundStyle(Loom.quiet)
            }
        }
    }

    private func eye(_ open: CGFloat) -> some View {
        ZStack {
            Capsule().fill(Loom.cream).frame(width: 210, height: 118)
            Circle().fill(iris).frame(width: 108, height: 108)
            Circle().fill(.black).frame(width: 108, height: 108).scaleEffect(min(0.88, open))
            Circle().fill(.white.opacity(0.85)).frame(width: 16, height: 16).offset(x: 20, y: -22)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 6)
        .animation(.easeInOut(duration: 0.8), value: open)
        .accessibilityHidden(true)
    }

    private func show() {
        Juice.tap()
        digits = (0..<4).map { _ in Int.random(in: 0...9) }
        typed = []
        at = 0
        phase = .showing
        Task { @MainActor in
            for index in 0..<4 {
                withAnimation(.easeIn(duration: 0.12)) { at = index }
                if round == 1, index == 2 { iris = Loom.mint }
                try? await Task.sleep(for: .milliseconds(1_000))
            }
            began = .now
            withAnimation(Gallery.land) { phase = .typing }
        }
    }

    private func type(_ digit: Int) {
        guard typed.count < 4 else { return }
        Juice.tap()
        typed.append(digit)
        guard typed.count == 4 else { return }
        let right = zip(digits, typed).filter { ($0 + plus) % 10 == $1 }.count
        scores.append((right, Date.now.timeIntervalSince(began)))
        withAnimation(Gallery.land) {
            if round == 0 { round = 1; phase = .ready } else { phase = .asked }
        }
    }

    private func answer(_ yes: Bool) { withAnimation(Gallery.land) { saw = yes; phase = .result } }
}

// MARK: 3 · Do you check?

struct CheckPlay: View {
    var done: () -> Void

    private struct Riddle { var text: String; var options: [(t: String, ok: Bool, check: String)] }
    private let riddles: [Riddle] = [
        Riddle(text: "עט ומחברת עולים יחד 22 שקלים. המחברת יקרה מהעט ב־20 שקלים. כמה עולה העט?",
               options: [("2 שקלים", false, "אם העט 2, המחברת 22. יחד 24. לא מסתדר."), ("שקל אחד", true, "אם העט 1, המחברת 21. יחד 22. מסתדר."), ("11 שקלים", false, "אם העט 11, המחברת 31. יחד 42. לא מסתדר.")]),
        Riddle(text: "חמישה כרטיסים עולים 50 שקלים. כמה עולים עשרה?",
               options: [("100 שקלים", true, "כרטיס אחד עולה 10. עשרה עולים 100. מסתדר."), ("55 שקלים", false, "עשרה הם פי שניים מחמישה. 55 לא מסתדר."), ("75 שקלים", false, "עשרה הם פי שניים מחמישה. 75 לא מסתדר.")]),
        Riddle(text: "כתם עובש מכפיל את עצמו בכל יום. ביום ה־30 הוא מכסה את כל הקיר. באיזה יום כיסה חצי קיר?",
               options: [("ביום ה־15", false, "אם ביום 15 הוא חצי, ביום 16 הוא כבר כל הקיר. לא מסתדר."), ("ביום ה־29", true, "חצי ביום 29, ולמחרת כפול: כל הקיר ביום 30. מסתדר."), ("ביום ה־20", false, "אם ביום 20 הוא חצי, ביום 21 הוא כבר כל הקיר. לא מסתדר.")]),
        Riddle(text: "כל המורים קוראים ספרים. חלק מקוראי הספרים גרים בחיפה. אז בטוח שחלק מהמורים גרים בחיפה?",
               options: [("כן, בטוח", false, "אולי כל קוראי הספרים שגרים בחיפה הם רופאים. אז זה לא בטוח."), ("לא בהכרח", true, "אולי כל קוראי הספרים שגרים בחיפה הם רופאים. נכון, לא בהכרח.")]),
    ]

    @State private var index = Stagehand.demo ? 4 : 0
    @State private var pick: Int?
    @State private var checking = false
    @State private var checks = Stagehand.demo ? 1 : 0
    @State private var right = Stagehand.demo ? 2 : 0

    var body: some View {
        if riddles.indices.contains(index) {
            let riddle = riddles[index]
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("חידה \(index + 1) מתוך \(riddles.count)").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold)
                        Text(riddle.text).font(Gallery.serif(25)).lineSpacing(4).fixedSize(horizontal: false, vertical: true).padding(.bottom, 6)
                        ForEach(riddle.options.indices, id: \.self) { option in
                            PlainChoice(text: riddle.options[option].t) { withAnimation(Gallery.snap) { pick = option; checking = false } }
                                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(pick == option ? Loom.gold : .clear, lineWidth: 2.5) }
                        }
                        if checking, let pick { Finding(big: "בודקים", text: riddle.options[pick].check, color: Loom.sky) }
                    }
                    .padding(20)
                }
                HStack(spacing: 10) {
                    Button {
                        if !checking { checks += 1 }
                        Juice.tap()
                        withAnimation(Gallery.land) { checking = true }
                    } label: { Text("לבדוק").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
                        .buttonStyle(.glass)
                    Button { send(riddle) } label: { Text("זו התשובה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
                        .prominent(Gallery.red)
                }
                .disabled(pick == nil)
                .padding(.horizontal, 20).padding(.vertical, 12)
            }
            .id(index)
        } else {
            PlayPage(title: "\(right) מתוך 4 נכונות", button: "ומה זה אומר?", action: done) {
                Finding(big: checks == 0 ? "לא בדקת אף פעם" : (checks == 1 ? "בדקת פעם אחת" : "בדקת \(checks) פעמים"), text: summary)
                Text("בחידת הכרטיסים התשובה הראשונה הייתה נכונה. לא כל אינטואיציה טועה, ולכן כל כך קשה לדעת מתי לעצור.").font(.callout).foregroundStyle(Loom.quiet)
            }
        }
    }

    private var summary: String {
        if checks >= 3 { return "היית דרוך. אולי כי הרגשת שמחכה לך מלכודת. ביום רגיל אף אחד לא מזהיר." }
        if right == 4 { return "ענית נכון על הכול גם כמעט בלי לבדוק. הבדיקה הייתה כל הזמן במרחק לחיצה." }
        return "הכפתור היה שם כל הזמן, והבדיקה לוקחת שנייה. תשובה שמרגישה נכונה פשוט לא מבקשת בדיקה."
    }

    private func send(_ riddle: Riddle) {
        guard let pick else { return }
        if riddle.options[pick].ok { right += 1 }
        Juice.tap(.medium)
        withAnimation(Gallery.land) { index += 1; self.pick = nil; checking = false }
    }
}

// MARK: 4 · The same three letters

struct WordPlay: View {
    var done: () -> Void

    private let rounds: [(words: [String], letter: String, whole: String)] = [
        (["תנור", "כף", "בישול", "אורז"], "י", "סיר"),
        (["מדף", "עמוד", "ספרייה", "לקרוא"], "פ", "ספר"),
        (["מצה", "הגדה", "אפיקומן", "אביב"], "ד", "סדר"),
    ]
    private let letters = ["ד", "י", "ג", "פ"]
    private let whole = ["ד": "סדר", "י": "סיר", "ג": "סגר", "פ": "ספר"]

    @State private var order: [Int] = [0, 1, 2]
    @State private var round = Stagehand.demo ? 3 : 0
    @State private var word = -1
    @State private var asking = false
    @State private var made: [String] = Stagehand.demo ? ["ספר", "סיר", "סדר"] : []

    var body: some View {
        if round >= rounds.count {
            PlayPage(title: "אותן שתי אותיות, \(Set(made).count == 1 ? "אותה מילה" : "\(Set(made).count) מילים")", button: "ומה זה אומר?", action: done) {
                HStack(spacing: 10) {
                    ForEach(Array(made.enumerated()), id: \.offset) { index, text in
                        VStack(spacing: 8) {
                            Text(text).font(Gallery.serif(32)).foregroundStyle([Loom.gold, Loom.coral, Loom.mint][index % 3])
                            Text(rounds[order[index]].words.joined(separator: "\n")).font(.footnote).foregroundStyle(Loom.quiet).multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 18).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 22))
                    }
                }
                Finding(big: hits == 3 ? "כולן הלכו אחרי המילים שלפני" : "\(hits) מתוך 3 הלכו אחרי המילים שלפני",
                        text: hits >= 2 ? "לא ביקשתי ממך להתחשב במילים שהופיעו. הן העירו את השכנים שלהן, והמילה המתאימה הגיעה ראשונה." : "אצלך זה כמעט לא עבד. זה קורה, ובמיוחד כשמרגישים שיש טריק. בניסויים, על הרבה אנשים, הדפוס ברור.")
            }
        } else {
            VStack {
                Text("סיבוב \(round + 1) מתוך 3").font(.subheadline.weight(.heavy)).foregroundStyle(Loom.gold).padding(.top, 12)
                Spacer()
                if asking {
                    VStack(spacing: 34) {
                        Text("ס _ ר").font(.system(size: 78, weight: .black))
                            .environment(\.layoutDirection, .rightToLeft).accessibilityLabel("סמך, אות חסרה, ריש")
                        Text("המילה הראשונה שעולה").font(.headline).foregroundStyle(Loom.quiet)
                        HStack(spacing: 12) {
                            ForEach(letters, id: \.self) { letter in
                                Button { choose(letter) } label: {
                                    Text(letter).font(.system(size: 36, weight: .black)).frame(maxWidth: .infinity, minHeight: 78).background(Loom.table, in: .rect(cornerRadius: 20))
                                }
                                .buttonStyle(Press())
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                } else {
                    let words = rounds[order[round]].words
                    Text(words.indices.contains(word) ? words[word] : "קרא").font(Gallery.serif(52)).foregroundStyle(words.indices.contains(word) ? Loom.cream : Loom.quiet)
                        .id(word).transition(.opacity)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .task(id: round) { await flash() }
            .onAppear { if round == 0, made.isEmpty { order.shuffle() } }
        }
    }

    private var hits: Int { made.enumerated().filter { rounds[order[$0.offset]].whole == $0.element }.count }

    private func flash() async {
        asking = false
        word = -1
        try? await Task.sleep(for: .milliseconds(700))
        for index in 0..<4 {
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.15)) { word = index }
            try? await Task.sleep(for: .milliseconds(850))
        }
        guard !Task.isCancelled else { return }
        withAnimation(Gallery.land) { asking = true }
    }

    private func choose(_ letter: String) {
        Juice.tap(.medium)
        Sound.play(.coin)
        made.append(whole[letter] ?? "")
        withAnimation(Gallery.land) { round += 1 }
    }
}

// MARK: 5 · Which ones sound true

struct TruthPlay: View {
    var done: () -> Void

    private struct Claim { var t: String; var ok: Bool; var fact: String }
    private let claims: [Claim] = [
        Claim(t: "על כוכב הלכת נוגה, יום אחד ארוך משנה שלמה", ok: true, fact: "נכון. הוא מסתובב סביב עצמו לאט יותר משהוא מקיף את השמש."),
        Claim(t: "מבחינת הבוטנאים, בננה היא ענבה", ok: true, fact: "נכון. לפי ההגדרה הבוטנית, הבננה ענבה והתות לא."),
        Claim(t: "אוניברסיטת אוקספורד עתיקה יותר מעיר הבירה של האצטקים", ok: true, fact: "נכון. לימדו בה כבר במאה ה־11, והעיר נוסדה במאה ה־14."),
        Claim(t: "באוסטרליה חי עדר גדול מאוד של גמלים פראיים", ok: true, fact: "נכון. הביאו אותם כבהמות משא, והם נשארו."),
        Claim(t: "העור של הזברה, מתחת לפרווה, לבן", ok: false, fact: "לא נכון. העור שמתחת שחור."),
        Claim(t: "הר הגעש הגבוה במערכת השמש נמצא על נוגה", ok: false, fact: "לא נכון. הוא נמצא על מאדים."),
        Claim(t: "פינגווין קיסרי מטילה שתי ביצים בכל עונה", ok: false, fact: "לא נכון. היא מטילה ביצה אחת."),
        Claim(t: "הדנובה עוברת בשבע מדינות", ok: false, fact: "לא נכון. היא עוברת בעשר."),
    ]

    @State private var before: [Int] = []
    @State private var order: [Int] = []
    @State private var step = 0
    @State private var marks: [Int: Int] = [:]

    private var reading: Bool { step < before.count }

    var body: some View {
        // Not a Group: an empty one never appears, and the lists are drawn on appearing.
        ZStack {
            Color.clear
            if reading {
                PlayPage(title: claims[before[step]].t, text: "רק תגיד: מעניין אותך?") {
                    PlainChoice(text: "מעניין") { move() }
                    PlainChoice(text: "לא במיוחד") { move() }
                }
                .id(step)
            } else if step - before.count < order.count, let current = order[safe: step - before.count] {
                PlayPage(title: claims[current].t, text: "ועכשיו: כמה זה נשמע לך נכון?") {
                    ForEach([(5, "נשמע נכון מאוד"), (4, "כנראה נכון"), (3, "אין לי מושג"), (2, "כנראה לא"), (1, "בטוח לא")], id: \.0) { mark, text in
                        PlainChoice(text: text) { marks[current] = mark; move() }
                    }
                }
                .id(step)
            } else if !order.isEmpty {
                PlayPage(title: "מה נשמע לך נכון יותר?", button: "ומה זה אומר?", action: done) {
                    HStack(spacing: 12) {
                        bar("כבר ראית קודם", average(seen: true), Loom.gold)
                        bar("חדשים", average(seen: false), Loom.sky)
                    }
                    Finding(big: average(seen: true) > average(seen: false) + 0.05 ? "המוכרים נשמעו נכונים יותר" : "אצלך המוכרים לא ניצחו",
                            text: average(seen: true) > average(seen: false) + 0.05
                                ? "בשתי הקבוצות חצי נכונים וחצי לא. מה שהיה שונה הוא שארבעה מהם כבר עברו לך בראש פעם אחת."
                                : "שמונה משפטים ואדם אחד הם מעט מדי. בניסויים על הרבה אנשים, משפט שחזר פעם אחת כבר נשמע נכון יותר.")
                    Text("ומה באמת נכון").font(.headline)
                    ForEach(claims.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(claims[index].t).font(.subheadline.weight(.bold))
                            Text(claims[index].fact).font(.footnote).foregroundStyle(claims[index].ok ? Loom.mint : Loom.coral)
                        }
                    }
                }
            }
        }
        .onAppear {
            guard order.isEmpty else { return }
            before = (Array([0, 1, 2, 3].shuffled().prefix(2)) + Array([4, 5, 6, 7].shuffled().prefix(2))).shuffled()
            order = Array(claims.indices).shuffled()
            if Stagehand.demo {
                step = before.count + order.count
                for index in claims.indices { marks[index] = before.contains(index) ? 4 : 3 }
            }
        }
    }

    private func move() { withAnimation(Gallery.land) { step += 1 } }

    private func average(seen: Bool) -> Double {
        let own = marks.filter { before.contains($0.key) == seen }.map(\.value)
        return own.isEmpty ? 0 : Double(own.reduce(0, +)) / Double(own.count)
    }

    private func bar(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 8) {
            Text(String(format: "%.1f", value)).font(Gallery.display(46)).foregroundStyle(color)
            RoundedRectangle(cornerRadius: 10).fill(color).frame(height: 24 * value).frame(height: 124, alignment: .bottom)
            Text(title).font(.footnote.weight(.bold))
        }
        .padding(14).frame(maxWidth: .infinity).background(Loom.table, in: .rect(cornerRadius: 22))
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

// MARK: 6 · A film of three shapes

struct ShapesPlay: View {
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var start = Date.now
    @State private var ended = Stagehand.demo
    @State private var picks: Set<Int> = Stagehand.demo ? [0, 1] : []
    @State private var open = Stagehand.demo
    private let length = 17.0

    private struct Track { var name: String; var keys: [(t: Double, x: CGFloat, y: CGFloat)] }
    /// The whole film: where each shape is, and when. Nothing else is written here.
    private let big = Track(name: "big", keys: [(0, 0.27, 0.62), (2, 0.27, 0.62), (3.2, 0.52, 0.45), (4, 0.60, 0.42), (4.4, 0.54, 0.44), (4.9, 0.66, 0.40), (5.3, 0.60, 0.42), (5.8, 0.73, 0.38), (7, 0.60, 0.45), (8.2, 0.45, 0.60), (9.2, 0.27, 0.62), (10.2, 0.22, 0.50), (11, 0.30, 0.70), (12.6, 0.30, 0.66), (13.4, 0.50, 0.55), (14.6, 0.66, 0.50), (15.2, 0.50, 0.58), (15.8, 0.60, 0.50), (17, 0.45, 0.60)])
    private let small = Track(name: "small", keys: [(0, 0.92, 0.20), (2, 0.74, 0.34), (3.6, 0.66, 0.38), (4, 0.68, 0.37), (4.9, 0.74, 0.35), (5.8, 0.84, 0.30), (7, 0.88, 0.40), (9, 0.70, 0.62), (10.4, 0.50, 0.66), (11.4, 0.47, 0.62), (12.4, 0.48, 0.60), (13.2, 0.62, 0.50), (14.2, 0.80, 0.30), (15.4, 0.94, 0.14), (17, 1.15, 0.0)])
    private let dot = Track(name: "dot", keys: [(0, 0.98, 0.26), (2, 0.82, 0.38), (4, 0.80, 0.48), (5.8, 0.70, 0.66), (7.4, 0.45, 0.68), (8.4, 0.32, 0.60), (9.2, 0.20, 0.72), (10.2, 0.18, 0.74), (11, 0.18, 0.55), (12.2, 0.38, 0.62), (13, 0.56, 0.52), (14.2, 0.76, 0.34), (15.4, 0.88, 0.18), (17, 1.1, 0.04)])

    var body: some View {
        PlayPage(title: ended ? "מה קרה שם? סמן כל מה שמתאים" : "צפה בסרט קצר",
                 text: ended ? nil : "אין מה לזכור, רק להסתכל.",
                 button: ended ? (open ? "ומה זה אומר?" : "לראות מה יש בקובץ") : nil, enabled: !picks.isEmpty, action: step) {
            TimelineView(.animation(paused: ended)) { clock in
                let time = ended ? 5.3 : min(length, clock.date.timeIntervalSince(start) * (still ? 0.6 : 1))
                Canvas { context, size in film(&context, size, time) }
            }
            .frame(height: ended ? 190 : 340)
            .background(Loom.cream, in: .rect(cornerRadius: 28)).clipShape(.rect(cornerRadius: 28))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("סרט: משולש גדול, משולש קטן ועיגול זזים סביב מלבן פתוח")
            if ended {
                Button { withAnimation(Gallery.land) { ended = false; open = false }; start = .now; wait() } label: { Label("שוב", systemImage: "arrow.counterclockwise").font(.headline) }
                    .buttonStyle(.glass)
                let lines = ["הגדול הציק לקטן", "העיגול פחד והסתתר", "הקטן בא לעזור לעיגול", "הם ברחו יחד", "שלוש צורות שינו מקום"]
                ForEach(lines.indices, id: \.self) { index in
                    TickRow(text: lines[index], on: picks.contains(index)) { if picks.contains(index) { picks.remove(index) } else { picks.insert(index) } }
                }
                if open {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(["t=4.0  big   → 0.60, 0.42", "t=4.9  big   → 0.66, 0.40", "t=5.8  small → 0.84, 0.30", "t=8.4  dot   → 0.32, 0.60", "t=17   dot   → 1.10, 0.04"], id: \.self) { Text($0).font(.footnote.monospaced()) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16).background(.black, in: .rect(cornerRadius: 18))
                    .foregroundStyle(Loom.mint).environment(\.layoutDirection, .leftToRight)
                    Finding(big: "אין בריון בקובץ", text: picks == [4] ? "ענית רק את מה שהיה שם. אבל שים לב אם הסיפור על הבריון בכל זאת עלה לך, ודחית אותו." : "כתובים בו רק מספרים: איזו צורה, איפה ומתי. את הפחד, את ההצקה ואת העזרה הוספת אתה, ולא הרגשת שהוספת.")
                }
            }
        }
        .onAppear { start = .now; if !ended { wait() } }
    }

    private func wait() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(length / (still ? 0.6 : 1)))
            withAnimation(Gallery.land) { ended = true }
        }
    }

    private func step() {
        Juice.tap()
        if open { done() } else { withAnimation(Gallery.land) { open = true } }
    }

    private func at(_ track: Track, _ time: Double, _ size: CGSize) -> CGPoint {
        let keys = track.keys
        guard let next = keys.firstIndex(where: { $0.t > time }), next > 0 else {
            let edge = time <= keys[0].t ? keys[0] : keys[keys.count - 1]
            return CGPoint(x: edge.x * size.width, y: edge.y * size.height)
        }
        let a = keys[next - 1], b = keys[next]
        let part = CGFloat((time - a.t) / (b.t - a.t))
        let ease = part * part * (3 - 2 * part)
        return CGPoint(x: (a.x + (b.x - a.x) * ease) * size.width, y: (a.y + (b.y - a.y) * ease) * size.height)
    }

    private func film(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double) {
        // A box with an opening on its right side.
        var box = Path()
        box.move(to: CGPoint(x: size.width * 0.42, y: size.height * 0.50))
        box.addLine(to: CGPoint(x: size.width * 0.42, y: size.height * 0.36))
        box.addLine(to: CGPoint(x: size.width * 0.08, y: size.height * 0.36))
        box.addLine(to: CGPoint(x: size.width * 0.08, y: size.height * 0.86))
        box.addLine(to: CGPoint(x: size.width * 0.42, y: size.height * 0.86))
        box.addLine(to: CGPoint(x: size.width * 0.42, y: size.height * 0.72))
        context.stroke(box, with: .color(.black), lineWidth: 4)
        for (track, side) in [(big, size.width * 0.13), (small, size.width * 0.07)] {
            let spot = at(track, time, size), ahead = at(track, time + 0.1, size)
            let angle = abs(ahead.x - spot.x) + abs(ahead.y - spot.y) > 0.4 ? atan2(ahead.y - spot.y, ahead.x - spot.x) : -.pi / 2
            var path = Path()
            for corner in 0..<3 {
                let turn = angle + CGFloat(corner) * 2 * .pi / 3
                let point = CGPoint(x: spot.x + cos(turn) * side * 0.62, y: spot.y + sin(turn) * side * 0.62)
                if corner == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
            context.fill(path, with: .color(.black))
        }
        let spot = at(dot, time, size), r = size.width * 0.03
        context.fill(Path(ellipseIn: CGRect(x: spot.x - r, y: spot.y - r, width: r * 2, height: r * 2)), with: .color(.black))
    }
}
