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

    private static func value(_ text: String) -> (Int, Int)? {
        let parts = text.split(separator: "/").map { Int($0) }
        switch parts.count {
        case 1: return parts[0].map { ($0, 1) }
        case 2:
            guard let top = parts[0], let bottom = parts[1], bottom != 0 else { return nil }
            return (top, bottom)
        default: return nil
        }
    }
}

/// Makes problems for a skill key. The key is stored on the atom
/// (`Atom.generator`), so the memory engine schedules skills like facts.
/// Keys: "add1", "times:6x7", "pct10" and so on.
enum MathDrill {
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
        default:
            let a = pick(2...9), b = pick(2...9)
            return MathProblem(text: "\(a) + \(b)", answer: "\(a + b)")
        }
    }
}
