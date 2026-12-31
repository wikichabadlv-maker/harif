import SwiftUI

/// Where the games take their material from: what was already studied, and
/// while that is still too little, the whole content, so a game can be played
/// from the first day and teaches as it goes.
extension Mind {
    func gamePool(minimum: Int, where fits: (Atom) -> Bool) -> [Atom] {
        // The course is met in its own stations first, never as a surprise in a game.
        let all = atoms.filter { fits($0) && (!$0.world.isCourse || state($0.id).mastery > .new) }
        let known = all.filter { state($0.id).mastery > .new }
        return known.count >= minimum ? known : all
    }
}

// MARK: Quartets

/// Sixteen tiles hide four groups of four. Find what belongs together:
/// one Rebbe, one century, one war. Four mistakes and the board is revealed.
struct QuartetGame: View {
    struct Quartet: Identifiable, Equatable {
        var name: String
        var atoms: [Atom]
        var id: String { name }
    }

    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var hidden: [Quartet] = []
    @State private var solved: [Quartet] = []
    @State private var tiles: [Atom] = []
    @State private var chosen: Set<String> = []
    @State private var mistakes = 0
    @State private var note = ""
    private let colors = [Gallery.blue, Gallery.green, Gallery.ochre, Gallery.red]

    static func belongs(_ atom: Atom, to name: String) -> Bool {
        atom.tags.contains(name) || century(atom) == name
    }

    static func century(_ atom: Atom) -> String? {
        guard let year = atom.year, year > 0 else { return nil }
        return "המאה ה־\(year / 100 + 1)"
    }

    /// Picks four groups that cannot be confused: no tile of one group may
    /// also belong to another.
    static func deal(_ mind: Mind) -> [Quartet] {
        let pool = mind.gamePool(minimum: 60) { $0.generator == nil && $0.title != nil && $0.world != .english }
        let dull: Set<String> = ["סיפורים", "מיומנות", "יהודים", "חסידים"]
        var names = Set<String>()
        for atom in pool {
            for tag in atom.tags where !tag.hasPrefix("cause:") && !dull.contains(tag) { names.insert(tag) }
            if let century = century(atom) { names.insert(century) }
        }
        var picked: [Quartet] = []
        for name in names.shuffled() where picked.count < 4 {
            let taken = picked.flatMap(\.atoms)
            if taken.contains(where: { belongs($0, to: name) }) { continue }
            var titles = Set<String>()
            let members = pool.shuffled().filter { atom in
                belongs(atom, to: name) && !picked.contains { belongs(atom, to: $0.name) }
                    && titles.insert(atom.title ?? "").inserted
            }
            if members.count >= 4 { picked.append(Quartet(name: name, atoms: Array(members.prefix(4)))) }
        }
        return picked.count == 4 ? picked : []
    }

    var body: some View {
        QuickGame(title: "רביעיות", seconds: 0, score: $score, over: $over, bestKey: "quartet.best",
                  summary: over ? (solved + hidden).map { "\($0.name): " + $0.atoms.compactMap(\.title).joined(separator: " · ") } : []) {
            VStack(spacing: 10) {
                Text("מצא ארבע קבוצות של ארבעה. טעויות שנותרו: \(4 - mistakes)")
                    .font(.subheadline).foregroundStyle(Gallery.quiet)
                ForEach(Array(solved.enumerated()), id: \.element.id) { index, quartet in
                    VStack(spacing: 2) {
                        Text(quartet.name).font(.headline)
                        Text(quartet.atoms.compactMap(\.title).joined(separator: " · "))
                            .font(.caption).multilineTextAlignment(.center)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.white)
                    .background(colors[index % 4], in: .rect(cornerRadius: 18))
                    .transition(.scale.combined(with: .opacity))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(tiles) { atom in
                        let on = chosen.contains(atom.id)
                        Button {
                            if on { chosen.remove(atom.id) } else if chosen.count < 4 { chosen.insert(atom.id) }
                        } label: {
                            Text(atom.title ?? "")
                                .font(.caption.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.6)
                                .padding(4)
                                .frame(maxWidth: .infinity, minHeight: 78)
                                .foregroundStyle(Juice.ink)
                                .background(on ? Gallery.ochre : Juice.paper, in: .rect(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.5), lineWidth: 1))
                                .shadow(color: .black.opacity(0.45), radius: on ? 2 : 6, y: on ? 1 : 5)
                                .scaleEffect(on ? 0.94 : 1)
                                .animation(Gallery.snap, value: on)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(note).font(.subheadline.bold()).foregroundStyle(Gallery.accent).frame(height: 22)
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    Button { withAnimation(Gallery.snap) { tiles.shuffle() } } label: {
                        Text("ערבב").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    Button(action: check) {
                        Text("בדוק").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                    .disabled(chosen.count != 4)
                }
                .font(.headline)
            }
        }
        .onAppear {
            guard hidden.isEmpty, solved.isEmpty else { return }
            hidden = Self.deal(mind)
            tiles = hidden.flatMap(\.atoms).shuffled()
            if hidden.isEmpty { over = true }
        }
    }

    private func check() {
        let picked = tiles.filter { chosen.contains($0.id) }
        if let quartet = hidden.first(where: { quartet in picked.allSatisfy { atom in quartet.atoms.contains { $0.id == atom.id } } }) {
            withAnimation(Gallery.land) {
                solved.append(quartet)
                hidden.removeAll { $0.id == quartet.id }
                tiles.removeAll { chosen.contains($0.id) }
                chosen = []
                score += 25
                note = ""
            }
            if hidden.isEmpty { over = true }
        } else {
            let best = hidden.map { quartet in picked.filter { atom in quartet.atoms.contains { $0.id == atom.id } }.count }.max() ?? 0
            mistakes += 1
            score = max(0, score - 5)
            note = best == 3 ? "שלושה מתוך ארבעה. אחד לא שייך." : "לא קבוצה."
            if mistakes >= 4 { over = true }
        }
    }
}

// MARK: Memory

/// The classic: twelve cards face down, six pairs. Here a pair is an event
/// and its year, or a Hebrew sentence and its English.
struct MemoryGame: View {
    struct Face: Identifiable, Equatable {
        let id: Int
        var atom: String
        var text: String
        var english: Bool
    }

    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var faces: [Face] = []
    @State private var open: [Int] = []
    @State private var matched: Set<String> = []
    @State private var moves = 0
    @State private var busy = false

    var body: some View {
        QuickGame(title: "זיכרון", seconds: 0, score: $score, over: $over, bestKey: "memory.best", summary: []) {
            VStack(spacing: 12) {
                Text("מצא את הזוגות: אירוע והשנה שלו, או משפט והתרגום שלו. מהלכים: \(moves)")
                    .font(.subheadline).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(faces) { face in
                        let up = open.contains(face.id) || matched.contains(face.atom)
                        Button { flip(face) } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18)
                                    .fill(matched.contains(face.atom) ? Gallery.green : (up ? Juice.paper : Gallery.blue))
                                if !up, Juice.has("game-back") {
                                    // The overlay keeps the painting from stretching the card.
                                    Color.clear
                                        .overlay { Image("game-back").resizable().scaledToFill() }
                                        .clipShape(.rect(cornerRadius: 18))
                                }
                                RoundedRectangle(cornerRadius: 18).strokeBorder(Juice.paper, lineWidth: 3)
                                if up {
                                    Text(face.text)
                                        .font(.footnote.weight(.semibold))
                                        .multilineTextAlignment(.center)
                                        .minimumScaleFactor(0.5)
                                        .padding(6)
                                        .foregroundStyle(matched.contains(face.atom) ? .white : Juice.ink)
                                        .environment(\.layoutDirection, face.english ? .leftToRight : .rightToLeft)
                                } else {
                                    Image(systemName: "sparkle").font(.title2).foregroundStyle(.white.opacity(0.7))
                                }
                            }
                            .frame(height: 118)
                            .shadow(color: .black.opacity(0.45), radius: 6, y: 5)
                            .rotation3DEffect(.degrees(up ? 0 : 180), axis: (x: 0, y: 1, z: 0))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .onAppear {
            guard faces.isEmpty else { return }
            var years = Set<Int>()
            let english = Bool.random()
            var pool = mind.gamePool(minimum: 6) { atom in
                english ? (atom.world == .english && MatchProbe.fits(atom) && atom.answer.count < 44)
                        : (atom.world != .english && MatchProbe.fits(atom))
            }.shuffled()
            if !english { pool = pool.filter { years.insert($0.year ?? 0).inserted } }
            var made: [Face] = []
            for atom in pool.prefix(6) {
                let left = english ? (atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue) : (atom.title ?? atom.cue)
                let right = english ? atom.answer : (atom.year?.yearLabel ?? atom.answer)
                made.append(Face(id: made.count, atom: atom.id, text: left, english: false))
                made.append(Face(id: made.count, atom: atom.id, text: right, english: english))
            }
            faces = made.shuffled()
        }
    }

    private func flip(_ face: Face) {
        guard !busy, !open.contains(face.id), !matched.contains(face.atom) else { return }
        withAnimation(Gallery.snap) { open.append(face.id) }
        guard open.count == 2 else { return }
        moves += 1
        let pair = faces.filter { open.contains($0.id) }
        if pair.count == 2, pair[0].atom == pair[1].atom {
            withAnimation(Gallery.land) {
                matched.insert(pair[0].atom)
                open = []
            }
            if matched.count * 2 == faces.count {
                score = max(10, 100 - (moves - faces.count / 2) * 6)
                over = true
            }
        } else {
            busy = true
            Task {
                try? await Task.sleep(for: .milliseconds(1100))
                withAnimation(Gallery.snap) { open = [] }
                busy = false
            }
        }
    }
}

// MARK: Year guess

/// Guess the year in six tries. After each try every digit is coloured:
/// green in its place, yellow somewhere else in the year, grey not there.
struct YearGame: View {
    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var atom: Atom?
    @State private var guesses: [String] = []
    @State private var typed = ""
    @State private var missed: [String] = []
    @State private var won = false

    private var target: String { atom.flatMap(\.year).map(String.init) ?? "" }

    var body: some View {
        QuickGame(title: "נחש את השנה", seconds: 0, score: $score, over: $over, bestKey: "year.best", summary: missed) {
            VStack(spacing: 10) {
                Text(atom?.title ?? "").font(Gallery.serif(24)).multilineTextAlignment(.center)
                    .frame(minHeight: 60)
                ForEach(0..<6, id: \.self) { row in
                    let text = row < guesses.count ? guesses[row] : (row == guesses.count ? typed : "")
                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { column in
                            let digit = column < text.count ? String(Array(text)[column]) : ""
                            Text(digit)
                                .font(Gallery.display(26))
                                .frame(width: 52, height: 48)
                                .foregroundStyle(row < guesses.count ? .white : Juice.ink)
                                .background(row < guesses.count ? color(text, column) : Juice.paper.opacity(row == guesses.count ? 1 : 0.35),
                                            in: .rect(cornerRadius: 12))
                                .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
                        }
                        Image(systemName: arrow(row))
                            .font(.headline).frame(width: 26)
                            .foregroundStyle(Gallery.accent)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                Spacer(minLength: 0)
                if won {
                    Button { withAnimation(Gallery.land) { deal() } } label: {
                        Text("עוד אחד").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.green, text: .white)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(["1", "2", "3", "4", "5", "⌫", "6", "7", "8", "9", "0", "✓"], id: \.self) { key in
                            Button { press(key) } label: {
                                Text(key).font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 8)
                            }
                            .buttonStyle(.glass)
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
            }
        }
        .onAppear { if atom == nil { deal() } }
    }

    private func deal() {
        let pool = mind.gamePool(minimum: 8) { $0.title != nil && ($0.year ?? 0) >= 1000 }
        atom = pool.filter { $0.id != atom?.id }.randomElement()
        guesses = []
        typed = ""
        won = false
    }

    private func color(_ guess: String, _ column: Int) -> Color {
        let digits = Array(guess), goal = Array(target)
        guard column < digits.count, column < goal.count else { return Gallery.quiet }
        if digits[column] == goal[column] { return Gallery.green }
        // Yellow only for as many copies as the year still has unplaced.
        let free = goal.indices.filter { goal[$0] != digits[$0] && goal[$0] == digits[column] }.count
        let before = digits.indices.filter { $0 < column && digits[$0] == digits[column] && goal[$0] != digits[$0] }.count
        return before < free ? Gallery.ochre : Gallery.quiet.opacity(0.7)
    }

    /// Up when the real year is later than the guess, down when earlier.
    private func arrow(_ row: Int) -> String {
        guard row < guesses.count, let guess = Int(guesses[row]), let goal = Int(target), guess != goal else {
            return row < guesses.count ? "checkmark" : "circle.dotted"
        }
        return goal > guess ? "arrow.up" : "arrow.down"
    }

    private func press(_ key: String) {
        switch key {
        case "⌫": if !typed.isEmpty { typed.removeLast() }
        case "✓":
            guard typed.count == 4 else { return }
            let guess = typed
            typed = ""
            withAnimation(Gallery.snap) { guesses.append(guess) }
            if guess == target {
                score += 7 - guesses.count
                won = true
            } else if guesses.count == 6 {
                missed.append("\(atom?.title ?? ""): \(target)")
                over = true
            }
        default: if typed.count < 4 { typed.append(key) }
        }
    }
}

// MARK: Number rain

/// Exercises fall from the top. Type an answer and the exercise that it
/// solves pops. Three may reach the bottom; the rain gets faster.
struct RainGame: View {
    struct Drop: Identifiable, Equatable {
        let id: Int
        var problem: MathProblem
        var born: Date
        var seconds: Double
        var lane: Int
    }

    @EnvironmentObject private var mind: Mind
    @State private var score = 0
    @State private var over = false
    @State private var drops: [Drop] = []
    @State private var typed = ""
    @State private var lives = 3
    @State private var count = 0
    @State private var missed: [String] = []

    var body: some View {
        QuickGame(title: "מטר מספרים", seconds: 0, score: $score, over: $over, bestKey: "rain.best", summary: missed) {
            VStack(spacing: 10) {
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { index in
                        Image(systemName: index < lives ? "heart.fill" : "heart").foregroundStyle(Gallery.red)
                    }
                    Spacer()
                }
                GeometryReader { box in
                    TimelineView(.animation) { clock in
                        ZStack(alignment: .topLeading) {
                            RoundedRectangle(cornerRadius: 24).fill(.black.opacity(0.12))
                            RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.15), lineWidth: 1)
                            ForEach(drops) { drop in
                                let progress = clock.date.timeIntervalSince(drop.born) / drop.seconds
                                Text(drop.problem.text)
                                    .font(.title3.bold())
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .foregroundStyle(progress > 0.75 ? .white : Juice.ink)
                                    .background(progress > 0.75 ? Gallery.red : Gallery.ochre, in: .capsule)
                                    .shadow(color: (progress > 0.75 ? Gallery.red : Gallery.ochre).opacity(0.8), radius: 12)
                                    .position(x: box.size.width * (0.2 + 0.3 * Double(drop.lane)),
                                              y: 24 + (box.size.height - 48) * min(max(progress, 0), 1))
                            }
                        }
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                Text(typed.isEmpty ? " " : typed)
                    .font(Gallery.serif(30))
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(Gallery.raised, in: .rect(cornerRadius: 16))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                    ForEach(["1", "2", "3", "4", "5", "⌫", "6", "7", "8", "9", "0", "C"], id: \.self) { key in
                        Button { press(key) } label: {
                            Text(key).font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .buttonStyle(.glass)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
            }
        }
        .task {
            // One loop drives the rain: it spawns drops and notices the ones
            // that reached the bottom.
            var next = Date.now
            while !Task.isCancelled, !over {
                let now = Date.now
                if now >= next, drops.count < 5 {
                    spawn(at: now)
                    next = now.addingTimeInterval(max(1.3, 3.4 - Double(count) * 0.08))
                }
                for drop in drops where now.timeIntervalSince(drop.born) >= drop.seconds {
                    drops.removeAll { $0.id == drop.id }
                    missed.append("\(drop.problem.text) = \(drop.problem.answer)")
                    lives -= 1
                    if lives <= 0 { over = true }
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    private func spawn(at now: Date) {
        var skills = mind.atoms.filter { $0.generator != nil && mind.state($0.id).mastery > .new }.compactMap(\.generator)
        if skills.isEmpty { skills = ["add1", "sub1", "add2", "times:2x5", "times:3x4", "double"] }
        var rng = SystemRandomNumberGenerator()
        var problem = MathDrill.problem(for: "add1", using: &rng)
        // Only short exercises with a whole answer fit a falling drop.
        for _ in 0..<12 {
            let made = MathDrill.problem(for: skills.randomElement() ?? "add1", using: &rng)
            if made.text.count <= 12, Int(made.answer) != nil, !made.answer.hasPrefix("-") {
                problem = made
                break
            }
        }
        let used = Set(drops.suffix(2).map(\.lane))
        let lane = [0, 1, 2].filter { !used.contains($0) }.randomElement() ?? 0
        count += 1
        drops.append(Drop(id: count, problem: problem, born: now, seconds: max(5, 11 - Double(count) * 0.15), lane: lane))
    }

    private func press(_ key: String) {
        switch key {
        case "⌫": if !typed.isEmpty { typed.removeLast() }
        case "C": typed = ""
        default: if typed.count < 6 { typed.append(key) }
        }
        if let hit = drops.first(where: { $0.problem.answer == typed }) {
            withAnimation(Gallery.snap) {
                drops.removeAll { $0.id == hit.id }
                score += 1
            }
            typed = ""
        }
    }
}

// MARK: Letters

/// A word is missing from an English sentence. Guess it letter by letter;
/// six wrong letters and the word is lost.
struct LettersGame: View {
    @EnvironmentObject private var mind: Mind
    @StateObject private var voice = Voice()
    @State private var score = 0
    @State private var over = false
    @State private var atom: Atom?
    @State private var word = ""
    @State private var tried: Set<Character> = []
    @State private var missed: [String] = []
    private let rows = ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]

    private var wrong: Int { tried.filter { !word.uppercased().contains($0) }.count }
    private var done: Bool { !word.isEmpty && word.uppercased().allSatisfy { tried.contains($0) } }

    static func hidden(in sentence: String) -> String {
        // Whole words only: "didn't" and the like are left alone.
        let words = sentence.split(separator: " ").map { String($0).trimmingCharacters(in: .punctuationCharacters) }
        let plain = words.filter { $0.count >= 4 && $0.allSatisfy { $0.isLetter && $0.isASCII } }
        return plain.max { $0.count < $1.count } ?? ""
    }

    var body: some View {
        QuickGame(title: "אות אחר אות", seconds: 0, score: $score, over: $over, bestKey: "letters.best", summary: missed) {
            VStack(spacing: 14) {
                Text(atom.map { $0.cue.split(separator: "\n").last.map(String.init) ?? $0.cue } ?? "")
                    .font(Gallery.serif(22)).multilineTextAlignment(.center)
                Text(masked)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(done ? Gallery.green.opacity(0.25) : Gallery.raised, in: .rect(cornerRadius: 22))
                HStack(spacing: 5) {
                    ForEach(0..<6, id: \.self) { index in
                        Circle().fill(index < wrong ? Gallery.red : Gallery.quiet.opacity(0.25)).frame(width: 14, height: 14)
                    }
                }
                Spacer(minLength: 0)
                if done {
                    Button { withAnimation(Gallery.land) { deal() } } label: {
                        Text("הבא").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.green, text: .white)
                } else {
                    VStack(spacing: 8) {
                        ForEach(rows, id: \.self) { row in
                            HStack(spacing: 5) {
                                ForEach(Array(row), id: \.self) { letter in
                                    let used = tried.contains(letter)
                                    let good = word.uppercased().contains(letter)
                                    Button { press(letter) } label: {
                                        Text(String(letter))
                                            .font(.headline)
                                            .frame(maxWidth: .infinity, minHeight: 44)
                                            .foregroundStyle(used ? .white : Gallery.ink)
                                            .background(used ? (good ? Gallery.green : Gallery.quiet.opacity(0.6)) : Gallery.raised,
                                                        in: .rect(cornerRadius: 9))
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(used)
                                }
                            }
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
            }
        }
        .onAppear { if atom == nil { deal() } }
    }

    /// The sentence with the hidden word shown as the letters found so far.
    private var masked: String {
        guard let atom, !word.isEmpty else { return "" }
        let shown = word.map { tried.contains(Character($0.uppercased())) ? String($0) : "_" }.joined(separator: " ")
        return atom.answer.replacingOccurrences(of: word, with: shown)
    }

    private func deal() {
        let pool = mind.gamePool(minimum: 8) { $0.world == .english && $0.audio == nil && !Self.hidden(in: $0.answer).isEmpty }
        atom = pool.filter { $0.id != atom?.id }.randomElement()
        word = atom.map { Self.hidden(in: $0.answer) } ?? ""
        tried = []
        if word.isEmpty { over = true }
    }

    private func press(_ letter: Character) {
        withAnimation(Gallery.snap) { _ = tried.insert(letter) }
        if done {
            score += 1
            if let atom { voice.say(atom.answer) }
        } else if wrong >= 6 {
            missed.append(atom?.answer ?? "")
            over = true
        }
    }
}
