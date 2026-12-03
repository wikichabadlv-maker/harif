import Foundation

/// The rules of Chronicle, the card game. No drawing code here: this is the
/// engine the game screens drive, kept pure so the rules can be tested alone.
///
/// A run is eight eras. Each era has a score target and a few hands. In a hand
/// you lay up to five cards on a timeline in the order you think they happened.
/// Every card is an atom you have studied, and its base power is how strong
/// that memory is now, so reviewing makes your deck stronger.
struct Chronicle {
    struct Card: Identifiable, Equatable {
        var id: String          // the atom's id
        var title: String
        var year: Int?
        var world: Atom.World
        var tags: [String]
        /// Recall chance now, 0 to 1, from the memory engine.
        var strength: Double
        /// Set when the card was misplaced this run; it plays at half power.
        var cracked = false
        /// How many times the card was placed right in this run. Every time
        /// polishes it a little, so knowing a card makes it grow.
        var polish = 0

        var power: Int {
            let base = 10 + Int((strength * 40).rounded()) + polish * 4
            return cracked ? base / 2 : base
        }
    }

    /// A passive bonus bought in the shop between eras. Each one bends the
    /// scoring in one direction, so runs differ by what you pick.
    enum Relic: String, CaseIterable, Codable {
        /// Events from 1789 to 1815 score triple.
        case revolutionMap
        /// Every Chabad card adds +1 to the multiplier.
        case candle
        /// A chain of five scores an extra ×2.
        case longThread
        /// English cards played after being said aloud score double power.
        case loudVoice
        /// Cards with a strength under 50% score as if they were at 80%.
        case secondChance
        /// One more hand in every era.
        case archive
        /// One more swap in every era.
        case quill
        /// "One generation" multiplies by 3 instead of 1.5.
        case hourglass
        /// Cause and effect is worth double.
        case seal
        /// The first card of the chain scores double power.
        case lantern

        var title: String {
            switch self {
            case .revolutionMap: "מפת המהפכות"
            case .candle: "נר"
            case .longThread: "חוט ארוך"
            case .loudVoice: "קול רם"
            case .secondChance: "הזדמנות שנייה"
            case .archive: "ארכיון"
            case .quill: "קולמוס"
            case .hourglass: "שעון חול"
            case .seal: "חותם"
            case .lantern: "פנס"
            }
        }

        var detail: String {
            switch self {
            case .revolutionMap: "אירועים מ־1789 עד 1815 שווים פי שלושה"
            case .candle: "כל קלף חב״ד מוסיף חצי למכפיל"
            case .longThread: "שרשרת מושלמת של חמישה מוכפלת שוב פי שניים"
            case .loudVoice: "קלף אנגלית שנאמר בקול שווה כפול"
            case .secondChance: "זיכרון חלש משחק כאילו היה חזק"
            case .archive: "יד נוספת בכל עידן"
            case .quill: "החלפה נוספת בכל עידן"
            case .hourglass: "״דור אחד״ מכפיל פי שלושה"
            case .seal: "״סיבה ותוצאה״ שווה כפול"
            case .lantern: "הקלף הראשון בשרשרת שווה כפול"
            }
        }
    }

    /// A twist on the boss era (every third era).
    enum Twist: String, CaseIterable, Codable {
        /// No swaps in this era: you play what you are dealt.
        case fog
        /// Each hand must be played within 40 seconds.
        case clock
        /// The chain is laid backwards, latest first.
        case mirror

        var title: String {
            switch self {
            case .fog: "ערפל"
            case .clock: "שעון"
            case .mirror: "מראה"
            }
        }

        var detail: String {
            switch self {
            case .fog: "אין החלפות בעידן הזה"
            case .clock: "40 שניות לכל יד"
            case .mirror: "מניחים מהמאוחר אל המוקדם"
            }
        }
    }

    /// One combination found in a played chain.
    struct Combo: Equatable {
        var name: String
        var bonus: Int          // added to the base
        var multiplier: Double  // multiplies the total
    }

    struct Result: Equatable {
        var correct: [Bool]     // per position, was the card in the right order
        var base: Int
        var combos: [Combo]
        var score: Int
        /// Cards that were out of order. They crack and go to review.
        var misplaced: [String]
    }

    var relics: [Relic] = []
    var spokenAloud: Set<String> = []

    /// Scores a chain laid on the timeline, earliest first.
    /// A card is in order when its year is not earlier than the card before it.
    func score(_ chain: [Card]) -> Result {
        var correct = Array(repeating: true, count: chain.count)
        for index in chain.indices.dropFirst() {
            if let year = chain[index].year, let before = chain[index - 1].year, year < before {
                correct[index] = false
            }
        }
        let placed = chain.enumerated().filter { correct[$0.offset] }.map(\.element)
        var base = 0
        for (index, card) in placed.enumerated() {
            var power = card.power
            if relics.contains(.secondChance) && card.strength < 0.5 && !card.cracked {
                power = 10 + 32
            }
            if relics.contains(.loudVoice) && card.world == .english && spokenAloud.contains(card.id) {
                power *= 2
            }
            if relics.contains(.revolutionMap), let year = card.year, (1789...1815).contains(year) {
                power *= 3
            }
            if relics.contains(.lantern) && index == 0 { power *= 2 }
            base += power
        }

        var combos: [Combo] = []
        let years = placed.compactMap(\.year)
        if years.count >= 3 {
            let centuries = Set(years.map { $0 / 100 })
            if centuries.count == 1 { combos.append(Combo(name: "אותה מאה", bonus: 0, multiplier: 2)) }
            if let first = years.first, let last = years.last, last - first <= 25 {
                combos.append(Combo(name: "דור אחד", bonus: 0, multiplier: relics.contains(.hourglass) ? 3 : 1.5))
            }
        }
        // Shared tags: a person, a court, a war. Each tag on 2+ cards adds +30.
        var tagCount: [String: Int] = [:]
        for card in placed { for tag in Set(card.tags) { tagCount[tag, default: 0] += 1 } }
        for (tag, count) in tagCount.sorted(by: { $0.key < $1.key }) where count >= 2 && !tag.hasPrefix("cause:") {
            combos.append(Combo(name: "חוט משותף: \(tag)", bonus: 30 * (count - 1), multiplier: 1))
        }
        // Cause and effect: a card tagged "cause:X" followed later by card X.
        let ids = Set(placed.map(\.id))
        for card in placed {
            for tag in card.tags where tag.hasPrefix("cause:") {
                let effect = String(tag.dropFirst("cause:".count))
                if ids.contains(effect),
                   let causeAt = placed.firstIndex(where: { $0.id == card.id }),
                   let effectAt = placed.firstIndex(where: { $0.id == effect }), causeAt < effectAt {
                    combos.append(Combo(name: "סיבה ותוצאה", bonus: relics.contains(.seal) ? 160 : 80, multiplier: 1))
                }
            }
        }
        if placed.count == 5 && correct.allSatisfy({ $0 }) {
            combos.append(Combo(name: "שרשרת מושלמת", bonus: 50, multiplier: 1))
            if relics.contains(.longThread) { combos.append(Combo(name: "חוט ארוך", bonus: 0, multiplier: 2)) }
        }
        if relics.contains(.candle) {
            let chabad = placed.filter { $0.world == .chabad }.count
            if chabad > 0 { combos.append(Combo(name: "נר", bonus: 0, multiplier: 1 + Double(chabad) * 0.5)) }
        }

        let bonus = combos.reduce(0) { $0 + $1.bonus }
        let multiplier = combos.reduce(1.0) { $0 * $1.multiplier }
        let score = Int((Double(base + bonus) * multiplier).rounded())
        let misplaced = chain.enumerated().filter { !correct[$0.offset] }.map(\.element.id)
        return Result(correct: correct, base: base, combos: combos, score: score, misplaced: misplaced)
    }

    /// Score target of each era. Grows steadily; boss eras ask a little more.
    static func target(era: Int) -> Int {
        let base = 300 * era + 60 * era * era
        return era % 3 == 0 ? Int(Double(base) * 1.25) : base
    }

    static func twist(era: Int, seed: Int) -> Twist? {
        guard era % 3 == 0 else { return nil }
        return Twist.allCases[(seed + era) % Twist.allCases.count]
    }

    /// Builds a deck for a run: the learner's studied cards, with the weakest
    /// memories over-represented so the game also works as review.
    static func deck(from cards: [Card], size: Int = 24, using rng: inout some RandomNumberGenerator) -> [Card] {
        let pool = cards.filter { $0.year != nil }
        guard pool.count > size else { return pool.shuffled(using: &rng) }
        let weighted = pool.map { card -> (Card, Double) in
            // Weaker memories are drawn more often: weight from 1 (strong) to 3 (weak).
            (card, 1 + 2 * (1 - card.strength) * Double.random(in: 0.5...1, using: &rng))
        }
        return weighted.sorted { $0.1 > $1.1 }.prefix(size).map(\.0).shuffled(using: &rng)
    }
}
