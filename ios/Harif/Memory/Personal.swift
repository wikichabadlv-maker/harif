import Foundation

/// The part of the memory engine that learns the learner. It turns raw answers
/// into grades using his own speed, measures how well the model predicts his
/// recall, and refits the forgetting model on his history.
struct Personal: Codable, Equatable {
    /// Median answer time, per probe, from his own correct answers.
    var medianLatency: [Probe: Double] = [:]
    /// Fitted FSRS weights, once there is enough history. Nil = defaults.
    var weights: [Double]?
    /// When the weights were last fitted, and on how many answers.
    var fittedAt: Date?
    var fittedOn = 0
    /// Log loss on held-out atoms, before and after the last fit.
    var lossBefore: Double?
    var lossAfter: Double?

    /// Answers needed before a fit is attempted.
    static let minimumForFit = 1_000

    // MARK: Grading

    /// A correct answer that came fast is a stronger memory than one that took
    /// long. Instead of asking him to rate himself, the grade follows from his
    /// speed compared with his usual speed on the same kind of question.
    func grade(correct: Bool, latency: Double, probe: Probe) -> Recall {
        guard correct else { return .again }
        guard probe >= .cloze, let usual = medianLatency[probe], usual > 0 else { return .good }
        let ratio = latency / usual
        if ratio < 0.6 { return .easy }
        if ratio > 1.8 { return .hard }
        return .good
    }

    /// Recomputes the usual answer times from the log.
    mutating func learnSpeed(from log: [ReviewEvent]) {
        var byProbe: [Probe: [Double]] = [:]
        for event in log.suffix(2_000) where event.recall != .again && !event.inGame {
            byProbe[event.probe, default: []].append(event.latency)
        }
        for (probe, times) in byProbe where times.count >= 20 {
            let sorted = times.sorted()
            medianLatency[probe] = sorted[sorted.count / 2]
        }
    }

    // MARK: Calibration

    /// One row of the calibration chart: answers the model gave about the same
    /// chance, and how many of them he actually got right.
    struct Bucket: Equatable {
        var predicted: Double
        var actual: Double
        var count: Int
    }

    /// Groups recent answers into ten bands by predicted chance. When the model
    /// fits him, predicted and actual are close in every band.
    static func calibration(_ log: [ReviewEvent], recent: Int = 1_500) -> [Bucket] {
        var sums = Array(repeating: (p: 0.0, hit: 0.0, n: 0), count: 10)
        for event in log.suffix(recent) where event.predicted > 0 {
            let band = min(Int(event.predicted * 10), 9)
            sums[band].p += event.predicted
            sums[band].hit += event.recall == .again ? 0 : 1
            sums[band].n += 1
        }
        return sums.filter { $0.n > 0 }.map {
            Bucket(predicted: $0.p / Double($0.n), actual: $0.hit / Double($0.n), count: $0.n)
        }
    }

    // MARK: Fitting

    /// Refits the forgetting model on his history, if there is enough of it.
    /// The new weights are kept only if they predict held-out atoms better than
    /// the weights in use now, so a fit can never make the schedule worse.
    mutating func refit(log: [ReviewEvent], now: Date = .now) {
        guard log.count >= Self.minimumForFit else { return }
        let histories = Optimizer.histories(from: log)
        // Every fifth atom is held out to judge the fit.
        let held = histories.enumerated().filter { $0.offset % 5 == 0 }.map(\.element)
        let train = histories.enumerated().filter { $0.offset % 5 != 0 }.map(\.element)
        let current = weights ?? Scheduler.defaultWeights
        let fitted = Optimizer.fit(train, start: current)
        let before = Optimizer.loss(held, weights: current)
        let after = Optimizer.loss(held, weights: fitted)
        lossBefore = before
        lossAfter = after
        fittedAt = now
        fittedOn = log.count
        if after < before { weights = fitted }
    }
}

/// Fits the 21 FSRS weights to one learner's answers by gradient descent on
/// log loss: for every answer after the first, how surprised the model was by
/// the outcome. Small enough to run on the phone in a few seconds once a week.
enum Optimizer {
    /// One atom's answers in time order, reduced to what the model needs.
    struct History {
        var steps: [(days: Double, recall: Recall, weight: Double)]
    }

    static func histories(from log: [ReviewEvent]) -> [History] {
        var byAtom: [String: [ReviewEvent]] = [:]
        for event in log { byAtom[event.atom, default: []].append(event) }
        return byAtom.keys.sorted().compactMap { key in
            let events = byAtom[key]!.sorted { $0.at < $1.at }
            guard events.count >= 2 else { return nil }
            var steps: [(Double, Recall, Double)] = []
            var last: Date?
            for event in events {
                let days = last.map { max(0, floor(event.at.timeIntervalSince($0) / 86_400)) } ?? 0
                let weight = event.probe.evidence * (event.inGame ? 0.5 : 1)
                steps.append((days, event.recall, weight))
                last = event.at
            }
            return History(steps: steps)
        }
    }

    /// Mean weighted log loss of the model with these weights over the histories.
    /// Same-day answers update memory but are not scored, as in FSRS itself.
    static func loss(_ histories: [History], weights: [Double]) -> Double {
        var scheduler = Scheduler()
        scheduler.w = weights
        var total = 0.0
        var count = 0.0
        for history in histories {
            var stability = 0.0
            var difficulty = 0.0
            for (index, step) in history.steps.enumerated() {
                if index == 0 {
                    stability = max(weights[step.recall.rawValue - 1], 0.001)
                    difficulty = scheduler.clamp(scheduler.initialDifficulty(step.recall))
                    continue
                }
                if step.days < 1 {
                    stability = scheduler.shortTerm(stability, step.recall)
                } else {
                    let r = scheduler.forgettingCurve(days: step.days, stability: stability)
                    let p = min(max(r, 0.0001), 0.9999)
                    let hit = step.recall == .again ? 0.0 : 1.0
                    total -= step.weight * (hit * log(p) + (1 - hit) * log(1 - p))
                    count += step.weight
                    stability = scheduler.nextStability(difficulty: difficulty, stability: stability,
                                                        retrievability: r, recall: step.recall)
                }
                difficulty = scheduler.nextDifficulty(difficulty, step.recall)
            }
        }
        return count > 0 ? total / count : 0
    }

    /// Allowed range of each weight, as in the reference optimizer.
    static let bounds: [ClosedRange<Double>] = [
        0.001...100, 0.001...100, 0.001...100, 0.001...100, 1...10, 0.001...4, 0.001...4,
        0.001...0.75, 0...4.5, 0...0.8, 0.001...3.5, 0.001...5, 0.001...0.25, 0.001...0.9,
        0...4, 0...1, 1...6, 0...2, 0...2, 0...0.8, 0.1...0.8,
    ]

    /// Adam on central-difference gradients. 21 weights and a few thousand
    /// answers make this cheap; no automatic differentiation is needed.
    static func fit(_ histories: [History], start: [Double], epochs: Int = 120) -> [Double] {
        guard !histories.isEmpty else { return start }
        var w = start
        var m = Array(repeating: 0.0, count: w.count)
        var v = Array(repeating: 0.0, count: w.count)
        let rate = 0.04, beta1 = 0.9, beta2 = 0.999, epsilon = 1e-8
        var best = w
        var bestLoss = loss(histories, weights: w)
        for epoch in 1...epochs {
            var gradient = Array(repeating: 0.0, count: w.count)
            for i in w.indices {
                let h = max(abs(w[i]) * 1e-3, 1e-4)
                var up = w, down = w
                up[i] = min(w[i] + h, bounds[i].upperBound)
                down[i] = max(w[i] - h, bounds[i].lowerBound)
                let span = up[i] - down[i]
                guard span > 0 else { continue }
                gradient[i] = (loss(histories, weights: up) - loss(histories, weights: down)) / span
            }
            for i in w.indices {
                m[i] = beta1 * m[i] + (1 - beta1) * gradient[i]
                v[i] = beta2 * v[i] + (1 - beta2) * gradient[i] * gradient[i]
                let mHat = m[i] / (1 - pow(beta1, Double(epoch)))
                let vHat = v[i] / (1 - pow(beta2, Double(epoch)))
                // Steps are relative to each weight's own range.
                let scale = (bounds[i].upperBound - bounds[i].lowerBound) * 0.02
                w[i] -= rate * scale * mHat / (sqrt(vHat) + epsilon)
                w[i] = min(max(w[i], bounds[i].lowerBound), bounds[i].upperBound)
            }
            let current = loss(histories, weights: w)
            if current < bestLoss { bestLoss = current; best = w }
        }
        return best
    }
}
