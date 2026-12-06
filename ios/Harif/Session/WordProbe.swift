import SwiftUI

/// Two more ways to ask an English sentence, so it is not always said or
/// built the same way: filling in the one word the sentence turns on, and
/// finding the mistake a Hebrew speaker typically makes in it.
struct WordProbe: View {
    enum Mode { case gap, slip }

    var atom: Atom
    var mode: Mode
    var answered: (Bool) -> Void
    @State private var typed = ""
    @State private var tapped: Int?
    @State private var verdict: Bool?
    @FocusState private var focused: Bool

    private static func plain(_ word: String) -> String {
        word.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "'" || $0 == "’" }.replacingOccurrences(of: "’", with: "'")
    }

    private static func words(_ text: String) -> [String] { text.split(separator: " ").map(String.init) }

    /// The wrong version closest to the sentence, and which of its words are wrong.
    static func slip(in atom: Atom) -> (words: [String], wrong: Set<Int>)? {
        let right = words(atom.answer).map(plain)
        var best: (words: [String], wrong: Set<Int>)?
        for lure in atom.lures {
            let tried = words(lure), mine = tried.map(plain)
            guard tried.count >= 3, !right.isEmpty else { continue }
            // The longest run of words the two share, in order; what falls outside it is the mistake.
            var table = Array(repeating: Array(repeating: 0, count: right.count + 1), count: mine.count + 1)
            for i in mine.indices.reversed() {
                for j in right.indices.reversed() {
                    table[i][j] = mine[i] == right[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
                }
            }
            var wrong: Set<Int> = []
            var i = 0, j = 0
            while i < mine.count {
                if j < right.count, mine[i] == right[j], table[i][j] == table[i + 1][j + 1] + 1 {
                    i += 1; j += 1
                } else if j < right.count, table[i][j + 1] >= table[i + 1][j] {
                    j += 1
                } else {
                    wrong.insert(i); i += 1
                }
            }
            guard (1...2).contains(wrong.count), tried.count - wrong.count >= max(2, right.count / 2) else { continue }
            if wrong.count < (best?.wrong.count ?? 9) { best = (tried, wrong) }
        }
        return best
    }

    /// The word to leave out: one that the wrong versions never use, since
    /// that is the word the sentence is there to teach. Otherwise the longest.
    static func gap(in atom: Atom) -> Int? {
        let all = words(atom.answer)
        guard all.count >= 4 else { return nil }
        let traps = Set(atom.lures.flatMap { words($0).map(plain) })
        let open = all.indices.filter { plain(all[$0]).count >= 2 }
        let shared = open.filter { traps.contains(plain(all[$0])) }
        let longest: ([Int]) -> Int? = { list in list.max { plain(all[$0]).count < plain(all[$1]).count } }
        if shared.count * 2 >= open.count, let key = longest(open.filter { !traps.contains(plain(all[$0])) }) { return key }
        return longest(Array(open.dropFirst()))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch mode {
            case .gap: gapView
            case .slip: slipView
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: The missing word

    @ViewBuilder private var gapView: some View {
        let all = Self.words(atom.answer)
        let at = Self.gap(in: atom) ?? 0
        let word = all[at]
        Text("השלם את המילה החסרה").font(.footnote.weight(.heavy)).foregroundStyle(Gallery.quiet)
            .frame(maxWidth: .infinity, alignment: .trailing)
        Flow(spacing: 7) {
            ForEach(Array(all.enumerated()), id: \.offset) { index, piece in
                if index == at {
                    Text(verdict == nil ? hint(word) : piece)
                        .font(.title3.bold())
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .foregroundStyle(.white)
                        .background(verdict == nil ? Gallery.ink : (verdict == true ? Gallery.green : Gallery.red), in: .rect(cornerRadius: 10))
                } else {
                    Text(piece).font(.title3.weight(.semibold)).padding(.vertical, 6)
                }
            }
        }
        if verdict == nil {
            HStack(spacing: 10) {
                TextField("", text: $typed)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.title3)
                    .padding(12)
                    .background(Gallery.raised, in: .rect(cornerRadius: 16))
                    .focused($focused)
                    .onSubmit { check(word) }
                Button { check(word) } label: { Text("בדוק").font(.headline).padding(.vertical, 6).padding(.horizontal, 10) }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                    .disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .onAppear { focused = true }
        } else if verdict == false {
            Text("כתבת: \(typed)".clear).font(.footnote).foregroundStyle(Gallery.quiet)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    /// The first letter, and a dash for every letter after it.
    private func hint(_ word: String) -> String {
        let letters = Self.plain(word)
        return String(letters.prefix(1)) + String(repeating: " _", count: max(letters.count - 1, 1))
    }

    private func check(_ word: String) {
        guard verdict == nil, !typed.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let right = Self.plain(typed) == Self.plain(word)
        focused = false
        withAnimation(Gallery.snap) { verdict = right }
        answered(right)
    }

    // MARK: The mistake

    @ViewBuilder private var slipView: some View {
        if let slip = Self.slip(in: atom) {
            Text(verdict == nil ? "במשפט הזה יש טעות. הקש על המילה השגויה." : (verdict == true ? "מצאת את הטעות." : "הטעות מסומנת באדום."))
                .font(.footnote.weight(.heavy)).foregroundStyle(Gallery.quiet)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Flow(spacing: 7) {
                ForEach(Array(slip.words.enumerated()), id: \.offset) { index, piece in
                    Button {
                        guard verdict == nil else { return }
                        tapped = index
                        let right = slip.wrong.contains(index)
                        withAnimation(Gallery.snap) { verdict = right }
                        answered(right)
                    } label: {
                        Text(piece).font(.title3.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 8)
                            .strikethrough(verdict != nil && slip.wrong.contains(index))
                            .foregroundStyle(verdict != nil && slip.wrong.contains(index) ? .white : Gallery.ink)
                            .background(verdict != nil && slip.wrong.contains(index) ? Gallery.red
                                        : (tapped == index ? Gallery.quiet.opacity(0.3) : Gallery.raised), in: .rect(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
