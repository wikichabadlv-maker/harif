import Foundation

/// Hebrew text that carries a formula or an English phrase inside it. Left
/// alone, the system lays such a line out piece by piece, and a formula like
/// "8 + 6 = 14" comes out mirrored, or the whole line turns left to right
/// because it happens to open with an English word. Here every formula and
/// every English phrase is fenced off as one left-to-right unit, and the
/// line itself is pinned to read from the right.
enum Bidi {
    private static let token = "[A-Za-z0-9√(?][A-Za-z0-9'’%²√()?₪]*(?:[.,:/][0-9A-Za-z]+[%²)?₪]*)*"
    private static let joint = "(?:\\s*[+\\-−–×÷=<>→]\\s*|,?\\s+)"
    private static let run = try? NSRegularExpression(
        pattern: "(?<![\\u0590-\\u05FFA-Za-z0-9])[−\\-]?" + token + "(?:" + joint + token + ")*")
    private static let sign = try? NSRegularExpression(pattern: "[+−–×÷=<>→]|\\s-\\s")
    private static let mark = "\u{200F}", open = "\u{2066}", close = "\u{2069}"

    static func tidy(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: hebrew) else { return text }
        return text.components(separatedBy: "\n").map(line).joined(separator: "\n")
    }

    private static func hebrew(_ scalar: Unicode.Scalar) -> Bool { (0x0590...0x05FF).contains(scalar.value) }

    private static func line(_ text: String) -> String {
        guard let run, let sign, !text.hasPrefix(mark), text.unicodeScalars.contains(where: hebrew) else { return text }
        var result = text as NSString
        let found = run.matches(in: text, range: NSRange(location: 0, length: result.length))
        for match in found.reversed() {
            let piece = result.substring(with: match.range)
            let signed = sign.firstMatch(in: piece, range: NSRange(location: 0, length: (piece as NSString).length)) != nil
            let spaced = piece.contains(" ")
            let latin = piece.unicodeScalars.contains { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
            // One word or one number sits well as it is; so does a plain list of numbers.
            guard (spaced || signed) && (latin || signed) else { continue }
            result = result.replacingCharacters(in: match.range, with: open + piece + close) as NSString
        }
        return mark + (result as String)
    }
}

extension String {
    /// The same text, safe to show where Hebrew, formulas and English meet.
    var clear: String { Bidi.tidy(self) }
}
