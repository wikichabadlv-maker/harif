import SwiftUI

/// The two lengths of a daily session.
enum Length: String, Identifiable, Hashable {
    case full, short
    var id: String { rawValue }

    var minutes: Int { stages.reduce(0) { $0 + $1.minutes } }

    var stages: [Stage] {
        switch self {
        case .full:
            [Stage(.warmup, 2), Stage(.reviews, 5), Stage(.speaking, 12), Stage(.story, 6), Stage(.math, 5), Stage(.closing, 1)]
        case .short:
            [Stage(.reviews, 4), Stage(.speaking, 4), Stage(.math, 2)]
        }
    }
}

struct Stage: Identifiable, Hashable {
    enum Kind: String {
        case warmup, reviews, speaking, story, math, closing
    }

    let kind: Kind
    let minutes: Int
    var id: String { kind.rawValue }

    init(_ kind: Kind, _ minutes: Int) {
        self.kind = kind
        self.minutes = minutes
    }

    var title: String {
        switch kind {
        case .warmup: "חימום"
        case .reviews: "חזרות"
        case .speaking: "אנגלית: משימת דיבור"
        case .story: "סיפור"
        case .math: "מתמטיקה"
        case .closing: "סגירה"
        }
    }

    var realm: Realm? {
        switch kind {
        case .warmup: .wit
        case .reviews: nil
        case .speaking: .english
        case .story: .chabad
        case .math: .math
        case .closing: nil
        }
    }

    var symbol: String {
        switch kind {
        case .warmup: "bolt.fill"
        case .reviews: "arrow.triangle.2.circlepath"
        case .speaking: "mic.fill"
        case .story: "book.pages.fill"
        case .math: "function"
        case .closing: "moon.stars.fill"
        }
    }

    /// What will stand here once its stage of the build is done.
    var promise: String {
        switch kind {
        case .warmup: "כאן יבוא חימום של שתי דקות: פרץ קטגוריות ואנלוגיות."
        case .reviews: ""
        case .speaking: "כאן תבוא משימת דיבור עם מטרה, תיקון של שגיאה או שתיים, ואותה משימה שוב בזמן קצר יותר."
        case .story: "כאן יבוא סיפור: ניחוש, הסיפור עצמו, ואז אתה מספר אותו בחזרה בקול."
        case .math: "כאן יבואו עובדות יסוד, מיומנות חדשה אחת ושלושה תרגילים מעורבים."
        case .closing: "מה למדת היום, במשפט אחד?"
        }
    }

    var tones: [Color] { realm?.tones ?? Palette.night }
}
