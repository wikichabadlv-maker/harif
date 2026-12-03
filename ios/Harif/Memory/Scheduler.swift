import Foundation

/// How well an item was recalled.
enum Recall: Int, Codable {
    case again = 1, hard, good, easy
}

/// Where an item stands in its life.
enum Phase: Int, Codable {
    case learning = 1, review, relearning
}

/// What the scheduler remembers about one item.
struct Trace: Codable, Equatable {
    var stage: Phase = .learning
    var step: Int? = 0
    var stability: Double?
    var difficulty: Double?
    var due: Date = .now
    var lastReview: Date?
}

/// The FSRS-6 spaced-repetition scheduler, ported from the open-source
/// reference implementation (py-fsrs 6.3, MIT license, Open Spaced Repetition).
/// It decides when each item should come back so that it is recalled just
/// before it would be forgotten.
struct Scheduler {
    var retention = 0.9
    var learningSteps: [TimeInterval] = [60, 600]
    var relearningSteps: [TimeInterval] = [600]
    var maximumInterval = 36_500
    var fuzz = true

    /// The 21 FSRS-6 weights. They start at the published defaults and are
    /// replaced by weights fitted to the learner's own history (see Optimizer).
    var w: [Double] = Scheduler.defaultWeights

    static let defaultWeights: [Double] = [
        0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796,
        1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542,
    ]
    var decay: Double { -w[20] }
    var factor: Double { pow(0.9, 1 / decay) - 1 }

    /// Recall chance after `days` for a memory of the given stability.
    func forgettingCurve(days: Double, stability: Double) -> Double {
        pow(1 + factor * days / stability, decay)
    }

    private static let day: TimeInterval = 86_400

    /// The chance, from 0 to 1, that the item would be recalled right now.
    func retrievability(_ trace: Trace, at now: Date = .now) -> Double {
        guard let last = trace.lastReview, let stability = trace.stability else { return 0 }
        let days = max(0, floor(now.timeIntervalSince(last) / Self.day))
        return pow(1 + factor * days / stability, decay)
    }

    /// The item after one answer, with its next due time.
    func review(_ old: Trace, _ recall: Recall, at now: Date = .now) -> Trace {
        var trace = old
        let daysSince = trace.lastReview.map { floor(now.timeIntervalSince($0) / Self.day) }
        let sameDay = daysSince.map { $0 < 1 } ?? false
        var interval: TimeInterval

        func longTerm(_ stability: Double, _ difficulty: Double) -> Double {
            nextStability(difficulty: difficulty, stability: stability,
                          retrievability: retrievability(trace, at: now), recall: recall)
        }

        switch trace.stage {
        case .learning, .relearning:
            let steps = trace.stage == .learning ? learningSteps : relearningSteps
            if let stability = trace.stability, let difficulty = trace.difficulty {
                trace.stability = sameDay ? shortTerm(stability, recall) : longTerm(stability, difficulty)
                trace.difficulty = nextDifficulty(difficulty, recall)
            } else {
                trace.stability = max(w[recall.rawValue - 1], 0.001)
                trace.difficulty = clamp(initialDifficulty(recall))
            }
            let step = trace.step ?? 0
            if steps.isEmpty || (step >= steps.count && recall != .again) {
                interval = graduate(&trace)
            } else {
                switch recall {
                case .again:
                    trace.step = 0
                    interval = steps[0]
                case .hard:
                    if step == 0 && steps.count == 1 {
                        interval = steps[0] * 1.5
                    } else if step == 0 && steps.count >= 2 {
                        interval = (steps[0] + steps[1]) / 2
                    } else {
                        interval = steps[min(step, steps.count - 1)]
                    }
                case .good:
                    if step + 1 >= steps.count {
                        interval = graduate(&trace)
                    } else {
                        trace.step = step + 1
                        interval = steps[step + 1]
                    }
                case .easy:
                    interval = graduate(&trace)
                }
            }

        case .review:
            let stability = trace.stability ?? w[2]
            let difficulty = trace.difficulty ?? clamp(initialDifficulty(.good))
            trace.stability = sameDay ? shortTerm(stability, recall) : longTerm(stability, difficulty)
            trace.difficulty = nextDifficulty(difficulty, recall)
            if recall == .again && !relearningSteps.isEmpty {
                trace.stage = .relearning
                trace.step = 0
                interval = relearningSteps[0]
            } else {
                interval = Double(days(for: trace.stability ?? stability)) * Self.day
            }
        }

        if fuzz && trace.stage == .review {
            interval = fuzzed(interval)
        }
        trace.due = now.addingTimeInterval(interval)
        trace.lastReview = now
        return trace
    }

    private func graduate(_ trace: inout Trace) -> TimeInterval {
        trace.stage = .review
        trace.step = nil
        return Double(days(for: trace.stability ?? w[2])) * Self.day
    }

    func clamp(_ difficulty: Double) -> Double { min(max(difficulty, 1), 10) }

    func initialDifficulty(_ recall: Recall) -> Double {
        w[4] - exp(w[5] * Double(recall.rawValue - 1)) + 1
    }

    private func days(for stability: Double) -> Int {
        let raw = (stability / factor) * (pow(retention, 1 / decay) - 1)
        return min(max(Int(raw.rounded(.toNearestOrEven)), 1), maximumInterval)
    }

    func shortTerm(_ stability: Double, _ recall: Recall) -> Double {
        var gain = exp(w[17] * (Double(recall.rawValue - 3) + w[18])) * pow(stability, -w[19])
        if recall != .again { gain = max(gain, 1) }
        return max(stability * gain, 0.001)
    }

    func nextDifficulty(_ difficulty: Double, _ recall: Recall) -> Double {
        let delta = -(w[6] * Double(recall.rawValue - 3))
        let damped = difficulty + (10 - difficulty) * delta / 9
        return clamp(w[7] * initialDifficulty(.easy) + (1 - w[7]) * damped)
    }

    func nextStability(difficulty: Double, stability: Double, retrievability: Double, recall: Recall) -> Double {
        let next: Double
        if recall == .again {
            let longTerm = w[11] * pow(difficulty, -w[12]) * (pow(stability + 1, w[13]) - 1)
                * exp((1 - retrievability) * w[14])
            let shortTerm = stability / exp(w[17] * w[18])
            next = min(longTerm, shortTerm)
        } else {
            let hardPenalty = recall == .hard ? w[15] : 1
            let easyBonus = recall == .easy ? w[16] : 1
            next = stability * (1 + exp(w[8]) * (11 - difficulty) * pow(stability, -w[9])
                * (exp((1 - retrievability) * w[10]) - 1) * hardPenalty * easyBonus)
        }
        return max(next, 0.001)
    }

    /// Spreads due dates a little, so items learned together do not all
    /// return on the same day forever.
    private func fuzzed(_ interval: TimeInterval) -> TimeInterval {
        let whole = floor(interval / Self.day)
        guard whole >= 2.5 else { return interval }
        var delta = 1.0
        for (start, end, share) in [(2.5, 7.0, 0.15), (7.0, 20.0, 0.1), (20.0, Double.infinity, 0.05)] {
            delta += share * max(min(whole, end) - start, 0)
        }
        var low = max(2, Int((whole - delta).rounded(.toNearestOrEven)))
        let high = min(Int((whole + delta).rounded(.toNearestOrEven)), maximumInterval)
        low = min(low, high)
        return Double(Int.random(in: low...high)) * Self.day
    }

    /// Replays a known sequence and compares it with the reference
    /// implementation's results. True means the port is faithful.
    static func matchesReference() -> Bool {
        var scheduler = Scheduler()
        scheduler.fuzz = false
        let expected: [(Recall, Double, Double, TimeInterval)] = [
            (.good, 2.3065, 2.118104, 600),
            (.good, 2.3065, 2.111214, 172_800),
            (.good, 10.971048, 2.104331, 950_400),
            (.again, 1.539013, 7.389976, 600),
            (.good, 1.571842, 7.377814, 172_800),
            (.easy, 7.870268, 6.48683, 691_200),
            (.hard, 16.127353, 7.653023, 1_382_400),
            (.good, 34.323168, 7.640598, 2_937_600),
        ]
        var now = Date(timeIntervalSince1970: 1_767_254_400)
        var trace = Trace(due: now)
        for (recall, stability, difficulty, gap) in expected {
            trace = scheduler.review(trace, recall, at: now)
            guard abs((trace.stability ?? 0) - stability) < 0.0001,
                  abs((trace.difficulty ?? 0) - difficulty) < 0.0001,
                  abs(trace.due.timeIntervalSince(now) - gap) < 1 else { return false }
            now = trace.due
        }
        return true
    }
}
