import Foundation

/// One arithmetic question, made fresh every time it is asked, so that what
/// is remembered is the skill and not one particular exercise.
struct MathProblem: Equatable {
    /// Written left to right, e.g. "6 × 7".
    var text: String
    /// A whole number or a fraction such as "3/4".
    var answer: String

    /// True when what was typed is worth the same as the answer.
    /// Fractions may be given in any equivalent form.
    func accepts(_ typed: String) -> Bool {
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
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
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
            return MathProblem(text: "\(a) × \(b)", answer: "\(a * b)")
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
            return MathProblem(text: "1/\(small) + \(b)/\(large)", answer: "\(large / small + b)/\(large)")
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
            return MathProblem(text: "\(a) ₪ בהנחה של \(percent)%", answer: "\(a - a * percent / 100)")
        case "pctWhat":
            let percent = [10, 20, 25, 40, 50, 75][pick(0...5)], whole = pick(1...15) * 20
            return MathProblem(text: "\(whole * percent / 100) הם כמה אחוזים מ־\(whole)?", answer: "\(percent)")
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
            return MathProblem(text: "\(a) ₪ ועוד מע״מ 18%", answer: "\(a + a * 18 / 100)")
        case "tip":
            let a = pick(4...30) * 10
            return MathProblem(text: "טיפ של 15% על \(a) ₪", answer: tenths(a * 15 / 10))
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
            return MathProblem(text: "\(a)x + \(b) = \(a * x + b)   x = ?", answer: "\(x)")
        case "pctBack":
            let percent = [10, 20, 25, 50][pick(0...3)], full = pick(2...20) * 20
            return MathProblem(text: "אחרי הנחה של \(percent)% המחיר \(full - full * percent / 100) ₪. כמה היה לפני?", answer: "\(full)")
        case "mul2x2":
            let a = pick(11...29), b = pick(11...19)
            return MathProblem(text: "\(a) × \(b)", answer: "\(a * b)")
        default:
            let a = pick(2...9), b = pick(2...9)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
        }
    }
}
