import Foundation

extension Chronicle {
    /// One run of the game from the first era to the last, or to defeat.
    /// It holds the piles, the score and the coins, and knows what may be done
    /// next. The screens only call its methods and draw what it says.
    struct Run {
        enum Stage: Equatable {
            /// Choosing cards from the hand.
            case playing
            /// A chain was just scored; its cards are shown with their years.
            case scored(Result, [Card])
            /// The era is won; relics are on offer.
            case shop([Relic])
            case won
            case lost
        }

        static let eras = 8
        static let handSize = 7
        static let relicPrice = 4
        static let repairPrice = 2
        static let clockSeconds = 40

        var rules = Chronicle()
        var seed: Int
        var era = 1
        var handsLeft = 0
        var swapsLeft = 0
        var eraScore = 0
        var total = 0
        var coins = 0
        /// Every card of the run, with its cracks.
        var deck: [Card]
        var pile: [Card] = []
        var hand: [Card] = []
        var stage = Stage.playing
        /// Cards misplaced at least once in this run, for the summary.
        var missed: [String] = []

        var target: Int { Chronicle.target(era: era) }
        var twist: Twist? { Chronicle.twist(era: era, seed: seed) }
        var handsPerEra: Int { 3 + (rules.relics.contains(.archive) ? 1 : 0) }
        var swapsPerEra: Int {
            twist == .fog ? 0 : 2 + (rules.relics.contains(.quill) ? 1 : 0)
        }
        var crackedCount: Int { deck.filter(\.cracked).count }

        init(cards: [Card], seed: Int = Int.random(in: 0..<1_000_000)) {
            var rng = SystemRandomNumberGenerator()
            self.seed = seed
            deck = Chronicle.deck(from: cards, using: &rng)
            startEra()
        }

        private mutating func startEra() {
            eraScore = 0
            handsLeft = handsPerEra
            swapsLeft = swapsPerEra
            pile = deck.shuffled()
            hand = []
            draw()
            stage = .playing
        }

        /// Fills the hand. When the pile runs out, the cards already played
        /// come back shuffled.
        private mutating func draw() {
            while hand.count < Self.handSize {
                if pile.isEmpty {
                    let held = Set(hand.map(\.id))
                    pile = deck.filter { !held.contains($0.id) }.shuffled()
                    if pile.isEmpty { return }
                }
                hand.append(pile.removeLast())
            }
        }

        /// Throws the chosen cards away and draws others. Costs one swap.
        mutating func swap(_ cards: [Card]) {
            guard stage == .playing, swapsLeft > 0, !cards.isEmpty else { return }
            let gone = Set(cards.map(\.id))
            hand.removeAll { gone.contains($0.id) }
            swapsLeft -= 1
            draw()
        }

        /// Plays a chain in the order it was laid. Under the mirror twist the
        /// chain was laid latest first, so it is turned before scoring.
        /// The result is also kept in `stage` until `proceed()` is called.
        @discardableResult
        mutating func play(_ laid: [Card], sure: Bool = false) -> (result: Result, chain: [Card]) {
            let chain = twist == .mirror ? Array(laid.reversed()) : laid
            var result = rules.score(chain)
            // "Sure": a bet on your own memory. Double if every card is in
            // its place, nothing at all if one is not.
            if sure {
                let won = result.misplaced.isEmpty
                result.combos.append(Combo(name: won ? "בטוח, וצדקת" : "בטוח, וטעית", bonus: 0, multiplier: won ? 2 : 0))
                result.score = won ? result.score * 2 : 0
            }
            for (index, card) in chain.enumerated() where result.correct[index] {
                if let at = deck.firstIndex(where: { $0.id == card.id }) { deck[at].polish += 1 }
            }
            for id in result.misplaced {
                if let index = deck.firstIndex(where: { $0.id == id }) { deck[index].cracked = true }
                if !missed.contains(id) { missed.append(id) }
            }
            let gone = Set(chain.map(\.id))
            hand.removeAll { gone.contains($0.id) }
            eraScore += result.score
            total += result.score
            handsLeft -= 1
            stage = .scored(result, chain)
            return (result, chain)
        }

        /// Moves on after a scored chain: next hand, the shop, or the end.
        mutating func proceed() {
            guard case .scored = stage else { return }
            if eraScore >= target {
                if era == Self.eras {
                    stage = .won
                } else {
                    coins += 3 + handsLeft
                    var offers = Relic.allCases.filter { !rules.relics.contains($0) && $0 != .loudVoice }
                    offers.shuffle()
                    stage = .shop(Array(offers.prefix(3)))
                }
            } else if handsLeft == 0 {
                stage = .lost
            } else {
                draw()
                stage = .playing
            }
        }

        mutating func buy(_ relic: Relic) {
            guard case .shop(let offers) = stage, offers.contains(relic), coins >= Self.relicPrice else { return }
            coins -= Self.relicPrice
            rules.relics.append(relic)
            stage = .shop(offers.filter { $0 != relic })
        }

        /// Mends every cracked card.
        mutating func repair() {
            guard case .shop = stage, coins >= Self.repairPrice, crackedCount > 0 else { return }
            coins -= Self.repairPrice
            for index in deck.indices { deck[index].cracked = false }
        }

        mutating func nextEra() {
            guard case .shop = stage else { return }
            era += 1
            startEra()
        }
    }
}
