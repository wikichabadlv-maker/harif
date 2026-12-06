import Foundation

/// One arithmetic question, made fresh every time it is asked, so that what
/// is remembered is the skill and not one particular exercise.
struct MathProblem: Equatable {
    /// Written left to right, e.g. "6 × 7".
    var text: String
    /// A whole number or a fraction such as "3/4".
    var answer: String
    /// The way to the answer for these exact numbers, one short line a step.
    var steps: [String] = []
    /// When not empty the question is answered by picking one of these.
    var choices: [String] = []

    /// True when what was typed is worth the same as the answer.
    /// Fractions may be given in any equivalent form.
    func accepts(_ typed: String) -> Bool {
        if !choices.isEmpty { return typed == answer }
        guard let mine = Self.value(answer), let theirs = Self.value(typed) else { return false }
        return mine.0 * theirs.1 == theirs.0 * mine.1
    }

    /// A typed number as a fraction: "12", "3/4" or "2.75".
    private static func value(_ text: String) -> (Int, Int)? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map(decimal)
        switch parts.count {
        case 1: return parts[0]
        case 2:
            guard let top = parts[0], let bottom = parts[1], bottom.0 != 0 else { return nil }
            return (top.0 * bottom.1, top.1 * bottom.0)
        default: return nil
        }
    }

    private static func decimal(_ text: Substring) -> (Int, Int)? {
        let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
        guard pieces.count <= 2, let whole = Int(pieces[0].isEmpty ? "0" : pieces[0]) else { return nil }
        guard pieces.count == 2 else { return (whole, 1) }
        guard pieces[1].count <= 4, let part = Int(pieces[1].isEmpty ? "0" : pieces[1]) else { return nil }
        var scale = 1
        for _ in 0..<pieces[1].count { scale *= 10 }
        return (whole * scale + part, scale)
    }
}

/// Makes problems for a skill key. The key is stored on the atom
/// (`Atom.generator`), so the memory engine schedules skills like facts.
/// Keys: "add1", "times:6x7", "pct10" and so on.
enum MathDrill {
    /// A number of tenths written as a decimal: 35 is "3.5", 40 is "4".
    private static func tenths(_ value: Int) -> String {
        value % 10 == 0 ? "\(value / 10)" : "\(value / 10).\(value % 10)"
    }

    static func problem(for key: String, using rng: inout some RandomNumberGenerator) -> MathProblem {
        func pick(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng) }
        func flip() -> Bool { Bool.random(using: &rng) }

        if key.hasPrefix("times:") {
            let pair = key.dropFirst("times:".count).split(separator: "x").compactMap { Int($0) }
            let a = pair.first ?? 2, b = pair.last ?? 2
            switch pick(0...3) {
            case 0: return MathProblem(text: "\(a) × \(b)", answer: "\(a * b)")
            case 1: return MathProblem(text: "\(b) × \(a)", answer: "\(a * b)")
            case 2: return MathProblem(text: "\(a * b) ÷ \(a)", answer: "\(b)")
            default: return MathProblem(text: "\(a * b) ÷ \(b)", answer: "\(a)")
            }
        }

        switch key {
        case "add1":
            let a = pick(2...9), b = pick(2...9)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
        case "sub1":
            let b = pick(2...9), result = pick(2...9)
            return MathProblem(text: "\(b + result) − \(b)", answer: "\(result)")
        case "add2":
            // No carrying: each column stays under ten.
            let a1 = pick(1...7), a0 = pick(0...8)
            let b1 = pick(1...(8 - a1)), b0 = pick(0...(9 - a0))
            return MathProblem(text: "\(a1 * 10 + a0) + \(b1 * 10 + b0)", answer: "\((a1 + b1) * 10 + a0 + b0)")
        case "add2c":
            let a = pick(15...79), b = pick(13...89)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)",
                               steps: ["\(a) + \(b / 10 * 10) = \(a + b / 10 * 10)", "\(a + b / 10 * 10) + \(b % 10) = \(a + b)"])
        case "sub2":
            let b = pick(13...68), result = pick(7...29)
            return MathProblem(text: "\(b + result) − \(b)", answer: "\(result)")
        case "add3":
            let a = pick(120...780), b = pick(115...890)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
        case "sub3":
            let b = pick(115...560), result = pick(48...430)
            return MathProblem(text: "\(b + result) − \(b)", answer: "\(result)")
        case "mul10":
            let a = pick(3...95), by = flip() ? 10 : 100
            return MathProblem(text: "\(a) × \(by)", answer: "\(a * by)")
        case "double":
            let a = pick(12...95)
            return flip() ? MathProblem(text: "\(a) × 2", answer: "\(a * 2)")
                          : MathProblem(text: "\(a * 2) ÷ 2", answer: "\(a)")
        case "mul2x1":
            let a = pick(12...48), b = pick(3...9)
            return MathProblem(text: "\(a) × \(b)", answer: "\(a * b)",
                               steps: ["\(a / 10 * 10) × \(b) = \(a / 10 * 10 * b)", "\(a % 10) × \(b) = \(a % 10 * b)",
                                       "\(a / 10 * 10 * b) + \(a % 10 * b) = \(a * b)"])
        case "div2x1":
            let b = pick(3...9), result = pick(11...29)
            return MathProblem(text: "\(b * result) ÷ \(b)", answer: "\(result)")
        case "fracOf":
            let bottom = pick(2...6), top = pick(1...(bottom - 1)), unit = pick(2...12)
            return MathProblem(text: "\(top)/\(bottom) של \(bottom * unit)", answer: "\(top * unit)")
        case "fracEqual":
            let bottom = pick(2...6), top = pick(1...(bottom - 1)), by = pick(2...5)
            return MathProblem(text: "\(top * by)/\(bottom * by) = ?/\(bottom)", answer: "\(top)")
        case "fracAddSame":
            let bottom = pick(5...12), a = pick(1...(bottom - 3)), b = pick(1...(bottom - a - 1))
            return MathProblem(text: "\(a)/\(bottom) + \(b)/\(bottom)", answer: "\(a + b)/\(bottom)")
        case "fracAddDiff":
            let pairs = [(2, 4), (2, 6), (3, 6), (2, 8), (4, 8), (5, 10), (2, 10), (3, 9), (3, 12), (4, 12)]
            let (small, large) = pairs[pick(0...(pairs.count - 1))]
            let b = pick(1...(large / small - 1))
            return MathProblem(text: "1/\(small) + \(b)/\(large)", answer: "\(large / small + b)/\(large)",
                               steps: ["1/\(small) = \(large / small)/\(large)",
                                       "\(large / small)/\(large) + \(b)/\(large) = \(large / small + b)/\(large)"])
        case "pct10":
            let a = pick(3...95) * 10
            return MathProblem(text: "10% של \(a)", answer: "\(a / 10)")
        case "pctHalf":
            let which = pick(0...2)
            let a = pick(3...60) * 4
            let percent = [50, 25, 75][which]
            return MathProblem(text: "\(percent)% של \(a)", answer: "\(a * percent / 100)")
        case "pctAny":
            let percent = [5, 15, 20, 30, 40, 60, 70][pick(0...6)], a = pick(2...30) * 20
            return MathProblem(text: "\(percent)% של \(a)", answer: "\(a * percent / 100)")
        case "pctOff":
            let percent = [10, 20, 25, 30, 50][pick(0...4)], a = pick(2...25) * 20
            return MathProblem(text: "\(a) ₪ בהנחה של \(percent)%", answer: "\(a - a * percent / 100)",
                               steps: ["\(percent)% של \(a) = \(a * percent / 100)", "\(a) − \(a * percent / 100) = \(a - a * percent / 100)"])
        case "pctWhat":
            let percent = [10, 20, 25, 40, 50, 75][pick(0...5)], whole = pick(1...15) * 20
            return MathProblem(text: "\(whole * percent / 100) הם כמה אחוזים מ־\(whole)?", answer: "\(percent)",
                               steps: ["\(whole * percent / 100) ÷ \(whole) = \(percent)/100"])
        case "decAdd":
            let a = pick(11...95), b = pick(12...89)
            return MathProblem(text: "\(tenths(a)) + \(tenths(b))", answer: tenths(a + b))
        case "decSub":
            let b = pick(12...58), result = pick(6...39)
            return MathProblem(text: "\(tenths(b + result)) − \(tenths(b))", answer: tenths(result))
        case "decMul":
            let a = pick(12...98), by = flip() ? 10 : 100
            return MathProblem(text: "\(tenths(a)) × \(by)", answer: "\(a * by / 10)")
        case "half":
            let a = pick(11...49) * 2 + 1
            return MathProblem(text: "חצי של \(a)", answer: tenths(a * 5))
        case "round":
            let a = pick(1_130...9_870), to = flip() ? 100 : 1_000
            return MathProblem(text: "עגל את \(a) ל\(to == 100 ? "מאות" : "אלפים")", answer: "\((a + to / 2) / to * to)")
        case "order":
            let a = pick(2...9), b = pick(2...9), c = pick(2...9)
            return flip() ? MathProblem(text: "\(a) + \(b) × \(c)", answer: "\(a + b * c)")
                          : MathProblem(text: "(\(a) + \(b)) × \(c)", answer: "\((a + b) * c)")
        case "square":
            let a = pick(4...15)
            return MathProblem(text: "\(a)²", answer: "\(a * a)")
        case "average":
            let mean = pick(6...40), spread = pick(1...5)
            return MathProblem(text: "הממוצע של \(mean - spread), \(mean) ו־\(mean + spread)", answer: "\(mean)")
        case "average2":
            let mean = pick(14...60), low = pick(1...6), high = pick(1...6)
            return MathProblem(text: "הממוצע של \(mean - low - high), \(mean + low) ו־\(mean + high)", answer: "\(mean)")
        case "unitPrice":
            let count = pick(3...8), price = pick(4...15)
            return MathProblem(text: "\(count) ב־\(count * price) ₪. כמה עולה אחד?", answer: "\(price)")
        case "scale":
            let price = pick(3...15), have = pick(2...5), want = pick(6...9)
            return MathProblem(text: "\(have) עולים \(have * price) ₪. כמה עולים \(want)?", answer: "\(want * price)")
        case "vat":
            let a = pick(1...12) * 50
            return MathProblem(text: "\(a) ₪ ועוד מע״מ 18%", answer: "\(a + a * 18 / 100)",
                               steps: ["10% = \(a / 10)", "8% = \(a * 8 / 100)", "\(a) + \(a / 10) + \(a * 8 / 100) = \(a + a * 18 / 100)"])
        case "tip":
            let a = pick(4...30) * 10
            return MathProblem(text: "טיפ של 15% על \(a) ₪", answer: tenths(a * 15 / 10),
                               steps: ["10% = \(a / 10)", "5% = \(tenths(a / 2))", "\(a / 10) + \(tenths(a / 2)) = \(tenths(a * 15 / 10))"])
        case "minutes":
            let hours = pick(1...3), minutes = pick(1...11) * 5, more = pick(3...11) * 5
            return MathProblem(text: "\(hours):\(minutes < 10 ? "0" : "")\(minutes) שעות ועוד \(more) דקות. כמה דקות בסך הכול?", answer: "\(hours * 60 + minutes + more)")
        case "pctUp":
            let percent = [10, 20, 25, 50][pick(0...3)], a = pick(2...20) * 20
            return MathProblem(text: "\(a) עלה ב־\(percent)%. כמה עכשיו?", answer: "\(a + a * percent / 100)")
        case "neg":
            let a = pick(1...12), b = pick(2...15)
            return flip() ? MathProblem(text: "\(a) − \(a + b)", answer: "-\(b)")
                          : MathProblem(text: "−\(a) + \(a + b)", answer: "\(b)")
        case "pow10":
            let a = pick(12...987), power = [10, 100, 1000][pick(0...2)]
            if flip() { return MathProblem(text: "\(tenths(a)) × \(power)", answer: "\(a * power / 10)") }
            let whole = a * power
            return MathProblem(text: "\(whole) ÷ \(power)", answer: "\(a)")
        case "area":
            let a = pick(3...12), b = pick(3...12)
            return MathProblem(text: "שטח מלבן \(a) על \(b)", answer: "\(a * b)")
        case "perimeter":
            let a = pick(3...20), b = pick(3...20)
            return MathProblem(text: "היקף מלבן \(a) על \(b)", answer: "\(2 * (a + b))")
        case "speed":
            let speed = pick(4...12) * 10, halves = pick(2...7)
            if flip() {
                return MathProblem(text: "\(speed) קמ״ש במשך \(tenths(halves * 5)) שעות. כמה ק״מ?", answer: "\(speed * halves / 2)")
            }
            return MathProblem(text: "\(speed * halves / 2) ק״מ ב־\(speed) קמ״ש. כמה שעות?", answer: tenths(halves * 5))
        case "ratio":
            let a = pick(1...4), b = pick(a + 1...6), unit = pick(2...12) * 5
            return MathProblem(text: "מחלקים \((a + b) * unit) ₪ ביחס \(a):\(b). כמה מקבל החלק הגדול?", answer: "\(b * unit)")
        case "fracMul":
            let a = pick(1...3), b = pick(a + 1...5), c = pick(1...3), d = pick(c + 1...5)
            return MathProblem(text: "\(a)/\(b) × \(c)/\(d)", answer: "\(a * c)/\(b * d)")
        case "fracPct":
            let pairs = [(1, 2), (1, 4), (3, 4), (1, 5), (2, 5), (3, 5), (4, 5), (1, 10), (3, 10), (1, 8), (1, 20)]
            let pair = pairs[pick(0...pairs.count - 1)]
            return MathProblem(text: "\(pair.0)/\(pair.1) באחוזים", answer: tenths(pair.0 * 1000 / pair.1))
        case "root":
            let a = pick(2...15)
            return MathProblem(text: "√\(a * a)", answer: "\(a)")
        case "solve":
            let a = pick(2...9), x = pick(2...12), b = pick(1...20)
            return MathProblem(text: "\(a)x + \(b) = \(a * x + b)   x = ?", answer: "\(x)",
                               steps: ["\(a)x = \(a * x + b) − \(b) = \(a * x)", "x = \(a * x) ÷ \(a) = \(x)"])
        case "pctBack":
            let percent = [10, 20, 25, 50][pick(0...3)], full = pick(2...20) * 20
            return MathProblem(text: "אחרי הנחה של \(percent)% המחיר \(full - full * percent / 100) ₪. כמה היה לפני?", answer: "\(full)",
                               steps: ["שילמת \(100 - percent)% מהמחיר המלא",
                                       "\(full - full * percent / 100) ÷ \(100 - percent) × 100 = \(full)"])
        case "mul2x2":
            let a = pick(11...29), b = pick(11...19)
            return MathProblem(text: "\(a) × \(b)", answer: "\(a * b)",
                               steps: ["\(a) × 10 = \(a * 10)", "\(a) × \(b - 10) = \(a * (b - 10))",
                                       "\(a * 10) + \(a * (b - 10)) = \(a * b)"])
        // MARK: Quick in the head

        case "x11":
            let a = pick(12...89)
            return MathProblem(text: "\(a) × 11", answer: "\(a * 11)",
                               steps: ["\(a) × 10 = \(a * 10)", "\(a * 10) + \(a) = \(a * 11)"])
        case "x9":
            let a = pick(12...89)
            return MathProblem(text: "\(a) × 9", answer: "\(a * 9)",
                               steps: ["\(a) × 10 = \(a * 10)", "\(a * 10) − \(a) = \(a * 9)"])
        case "x5":
            let a = pick(13...97)
            return MathProblem(text: "\(a) × 5", answer: "\(a * 5)",
                               steps: ["\(a) × 10 = \(a * 10)", "\(a * 10) ÷ 2 = \(a * 5)"])
        case "div5":
            let a = pick(13...99) * 5
            return MathProblem(text: "\(a) ÷ 5", answer: "\(a / 5)",
                               steps: ["\(a) × 2 = \(a * 2)", "\(a * 2) ÷ 10 = \(a / 5)"])
        case "x25":
            let a = pick(9...48)
            return MathProblem(text: "\(a) × 25", answer: "\(a * 25)",
                               steps: ["\(a) × 100 = \(a * 100)", "\(a * 100) ÷ 4 = \(a * 25)"])
        case "x15":
            let a = pick(6...34) * 2
            return MathProblem(text: "\(a) × 15", answer: "\(a * 15)",
                               steps: ["\(a) × 10 = \(a * 10)", "חצי מזה: \(a * 5)", "\(a * 10) + \(a * 5) = \(a * 15)"])
        case "double2":
            let a = pick(13...75), by = flip() ? 4 : 8
            var steps = ["\(a) × 2 = \(a * 2)", "\(a * 2) × 2 = \(a * 4)"]
            if by == 8 { steps.append("\(a * 4) × 2 = \(a * 8)") }
            return MathProblem(text: "\(a) × \(by)", answer: "\(a * by)", steps: steps)
        case "near100":
            let a = pick(3...48), d = pick(1...3)
            return MathProblem(text: "\(a) × \(100 - d)", answer: "\(a * (100 - d))",
                               steps: ["\(a) × 100 = \(a * 100)", "\(a) × \(d) = \(a * d)",
                                       "\(a * 100) − \(a * d) = \(a * (100 - d))"])
        case "sq5":
            let n = pick(1...9), result = n * (n + 1) * 100 + 25
            return MathProblem(text: "\(n)5²", answer: "\(result)",
                               steps: ["\(n) × \(n + 1) = \(n * (n + 1))", "מצמידים 25: \(result)"])
        case "diffSq":
            let n = [20, 30, 40, 50, 60, 25, 15][pick(0...6)], d = pick(1...3)
            return MathProblem(text: "\(n - d) × \(n + d)", answer: "\(n * n - d * d)",
                               steps: ["\(n - d) × \(n + d) = \(n)² − \(d)²", "\(n * n) − \(d * d) = \(n * n - d * d)"])
        case "complement":
            let a = pick(11...88) * 10 + pick(1...9)
            return MathProblem(text: "\(a) + ? = 1000", answer: "\(1000 - a)",
                               steps: ["משלימים כל ספרה ל־9 ואת האחרונה ל־10",
                                       "\(a / 100) → \(9 - a / 100),  \(a / 10 % 10) → \(9 - a / 10 % 10),  \(a % 10) → \(10 - a % 10)"])
        case "pctSwap":
            let base = [25, 50, 20, 75][pick(0...3)], a = pick(2...12) * 4
            return MathProblem(text: "\(a)% של \(base)", answer: tenths(a * base / 10),
                               steps: ["אפשר להחליף: \(base)% של \(a)", "\(base)% של \(a) = \(tenths(a * base / 10))"])
        case "subNear":
            let a = pick(312...940), h = pick(1...2) * 100, d = pick(1...3)
            return MathProblem(text: "\(a) − \(h - d)", answer: "\(a - h + d)",
                               steps: ["\(a) − \(h) = \(a - h)", "\(a - h) + \(d) = \(a - h + d)"])
        case "addLeft":
            let a = pick(123...589), b = pick(123...389)
            let first = a + b / 100 * 100, second = first + b / 10 % 10 * 10
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)",
                               steps: ["\(a) + \(b / 100 * 100) = \(first)", "\(first) + \(b / 10 % 10 * 10) = \(second)",
                                       "\(second) + \(b % 10) = \(a + b)"])

        // MARK: Money, sense and estimation

        case "twoOff":
            let a = pick(2...12) * 100, first = [20, 30, 50][pick(0...2)], second = [10, 20][pick(0...1)]
            let mid = a * (100 - first) / 100, end = mid * (100 - second) / 100
            return MathProblem(text: "\(a) ₪, הנחה של \(first)% ואז עוד \(second)%. כמה משלמים?", answer: "\(end)",
                               steps: ["אחרי \(first)%: \(mid)", "אחרי עוד \(second)%: \(end)",
                                       "ביחד זו הנחה של \(100 - end * 100 / a)%, לא \(first + second)%"])
        case "pctChange":
            let percent = [10, 20, 25, 50, 75][pick(0...4)], a = pick(2...15) * 20, up = flip()
            let gap = a * percent / 100, b = up ? a + gap : a - gap
            return MathProblem(text: "המחיר \(up ? "עלה" : "ירד") מ־\(a) ל־\(b). בכמה אחוזים?", answer: "\(percent)",
                               steps: ["ההפרש: \(gap)", "\(gap) ÷ \(a) = \(percent)%", "תמיד מחלקים במחיר שממנו יצאנו"])
        case "upDown":
            let a = pick(1...9) * 100, p = [10, 20, 50][pick(0...2)]
            let high = a + a * p / 100, drop = high * p / 100
            return MathProblem(text: "\(a) עלה ב־\(p)% ואז ירד ב־\(p)%. כמה עכשיו?", answer: "\(high - drop)",
                               steps: ["אחרי העלייה: \(high)", "\(p)% של \(high) = \(drop)", "\(high) − \(drop) = \(high - drop)",
                                       "הירידה נלקחת ממספר גדול יותר, ולכן לא חוזרים ל־\(a)"])
        case "compound":
            let a = pick(1...9) * 1000, p = [10, 20][pick(0...1)]
            let one = a + a * p / 100, two = one + one * p / 100
            return MathProblem(text: "\(a) ₪ בריבית של \(p)% לשנה. כמה יש אחרי שנתיים?", answer: "\(two)",
                               steps: ["אחרי שנה: \(one)", "\(p)% של \(one) = \(one * p / 100)", "אחרי שנתיים: \(two)",
                                       "בשנה השנייה הריבית היא גם על הריבית"])
        case "rule72":
            let p = [2, 3, 4, 6, 8, 9, 12][pick(0...6)]
            return MathProblem(text: "ריבית של \(p)% לשנה. בערך תוך כמה שנים הכסף מוכפל?", answer: "\(72 / p)",
                               steps: ["כלל 72: מחלקים 72 בריבית", "72 ÷ \(p) = \(72 / p)"])
        case "perUnit":
            let n1 = pick(3...6), p1 = pick(4...9), n2 = n1 + pick(2...4), p2 = p1 + (flip() ? 1 : -1)
            let one = "\(n1) ב־\(n1 * p1) ₪", two = "\(n2) ב־\(n2 * p2) ₪"
            return MathProblem(text: "מה משתלם יותר?", answer: p1 < p2 ? one : two,
                               steps: ["\(n1 * p1) ÷ \(n1) = \(p1) ₪ ליחידה", "\(n2 * p2) ÷ \(n2) = \(p2) ₪ ליחידה"],
                               choices: [one, two])
        case "estimate":
            let a = pick(21...89), b = pick(21...89)
            let ra = (a + 5) / 10 * 10, rb = (b + 5) / 10 * 10, right = ra * rb
            let sets = [[right, right * 2, right * 4], [right / 2, right, right * 2], [right / 4, right / 2, right]]
            return MathProblem(text: "בערך כמה זה \(a) × \(b)?", answer: "\(right)",
                               steps: ["מעגלים: \(ra) × \(rb)", "\(ra / 10) × \(rb / 10) = \(right / 100)", "ועוד שני אפסים: \(right)"],
                               choices: sets[pick(0...2)].map { "\($0)" })
        case "compareFrac":
            var a = 1, b = 2, c = 1, d = 3
            for _ in 0..<20 {
                b = pick(3...9); d = pick(3...9); a = pick(1...(b - 1)); c = pick(1...(d - 1))
                if a * d != c * b && b != d { break }
            }
            if a * d == c * b { a = 1; b = 2; c = 1; d = 3 }
            return MathProblem(text: "מה גדול יותר?", answer: a * d > c * b ? "\(a)/\(b)" : "\(c)/\(d)",
                               steps: ["מכפילים בהצלבה", "\(a) × \(d) = \(a * d)", "\(c) × \(b) = \(c * b)",
                                       "המכפלה הגדולה שייכת לשבר הגדול"],
                               choices: ["\(a)/\(b)", "\(c)/\(d)"])
        case "split":
            let n = pick(2...6), k = pick(3...9), bill = n * k * 10
            return MathProblem(text: "חשבון של \(bill) ₪ ועוד טיפ של 10%, מתחלקים \(n). כמה משלם כל אחד?", answer: "\(11 * k)",
                               steps: ["\(bill) + \(bill / 10) = \(bill * 11 / 10)", "\(bill * 11 / 10) ÷ \(n) = \(11 * k)"])
        case "exchange":
            let rate = [35, 36, 37, 40][pick(0...3)], a = pick(2...30) * 10
            var steps = ["\(a) × \(rate / 10) = \(a * (rate / 10))"]
            if rate % 10 != 0 {
                steps += ["\(a) × 0.\(rate % 10) = \(a * (rate % 10) / 10)",
                          "\(a * (rate / 10)) + \(a * (rate % 10) / 10) = \(a * rate / 10)"]
            }
            return MathProblem(text: "דולר שווה \(tenths(rate)) ₪. כמה שקלים הם \(a) דולר?", answer: "\(a * rate / 10)", steps: steps)
        case "chance":
            let red = pick(1...5), blue = pick(1...6)
            return MathProblem(text: "בשקית \(red) כדורים אדומים ו־\(blue) כחולים. מה הסיכוי לשלוף אדום?", answer: "\(red)/\(red + blue)",
                               steps: ["\(red) אדומים מתוך \(red + blue) כדורים", "\(red)/\(red + blue)"])
        case "median":
            var numbers: Set<Int> = []
            while numbers.count < 5 { numbers.insert(pick(3...60)) }
            let sorted = numbers.sorted(), mixed = sorted.shuffled(using: &rng)
            return MathProblem(text: "החציון של \(mixed.map(String.init).joined(separator: ", "))", answer: "\(sorted[2])",
                               steps: ["מסדרים: \(sorted.map(String.init).joined(separator: ", "))", "האמצעי: \(sorted[2])"])
        case "fuel":
            let per = [10, 12, 15, 20][pick(0...3)], litres = pick(2...9), price = pick(6...8)
            return MathProblem(text: "הרכב נוסע \(per) ק״מ בליטר, וליטר עולה \(price) ₪. כמה עולה נסיעה של \(per * litres) ק״מ?",
                               answer: "\(litres * price)",
                               steps: ["\(per * litres) ÷ \(per) = \(litres) ליטרים", "\(litres) × \(price) = \(litres * price) ₪"])
        case "weighted":
            let a = pick(5...10) * 10, b = pick(5...10) * 10, w = [60, 70, 80][pick(0...2)]
            return MathProblem(text: "ציון \(a) במשקל \(w)% וציון \(b) במשקל \(100 - w)%. מה הציון הסופי?",
                               answer: "\((a * w + b * (100 - w)) / 100)",
                               steps: ["\(a) × 0.\(w / 10) = \(a * w / 100)", "\(b) × 0.\((100 - w) / 10) = \(b * (100 - w) / 100)",
                                       "\(a * w / 100) + \(b * (100 - w) / 100) = \((a * w + b * (100 - w)) / 100)"])
        case "deal":
            let p = flip() ? 20 : 30
            let half = "השני בחצי מחיר", off = "\(p)% הנחה על שניהם"
            return MathProblem(text: "קונים שני פריטים זהים. מה עדיף?", answer: p == 30 ? off : half,
                               steps: ["השני בחצי מחיר: משלמים 1.5 במקום 2", "זו הנחה של 25% על שניהם",
                                       p == 30 ? "30% גדול מ־25%" : "25% גדול מ־20%"],
                               choices: [half, off])
        default:
            let a = pick(2...9), b = pick(2...9)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
        }
    }
}
