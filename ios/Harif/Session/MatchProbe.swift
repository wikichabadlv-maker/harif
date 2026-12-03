import SwiftUI

/// Four things just met, to be joined in pairs: an event with its year, or a
/// Hebrew sentence with its English. A break from single questions that
/// makes neighbours be told apart.
struct MatchProbe: View {
    var atoms: [Atom]
    var done: () -> Void
    @State private var right: [Atom] = []
    @State private var chosen: String?
    @State private var joined: Set<String> = []
    @State private var wrong: String?

    static func fits(_ atom: Atom) -> Bool {
        if atom.generator != nil || atom.audio != nil { return false }
        return atom.world == .english || (atom.year != nil && atom.title != nil)
    }

    private func left(_ atom: Atom) -> String {
        atom.world == .english ? (atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue) : (atom.title ?? atom.cue)
    }

    private func side(_ atom: Atom) -> String {
        atom.world == .english ? atom.answer : (atom.year?.yearLabel ?? atom.answer)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("חיבור זוגות").font(.caption.weight(.heavy)).foregroundStyle(Gallery.accent)
            Text("מה שייך למה?").font(Gallery.serif(28))
            HStack(alignment: .top, spacing: 10) {
                VStack(spacing: 10) {
                    ForEach(atoms) { atom in
                        tile(left(atom), on: chosen == atom.id, done: joined.contains(atom.id), bad: false) {
                            chosen = atom.id
                        }
                    }
                }
                VStack(spacing: 10) {
                    ForEach(right) { atom in
                        tile(side(atom), on: false, done: joined.contains(atom.id), bad: wrong == atom.id) {
                            guard let pick = chosen else { return }
                            // Two atoms may share a year; either is right.
                            let wanted = atoms.first { $0.id == pick }
                            if pick == atom.id || wanted.map(side) == side(atom) {
                                withAnimation(Gallery.snap) {
                                    joined.insert(pick)
                                    joined.insert(atom.id)
                                    chosen = nil
                                }
                            } else {
                                withAnimation(Gallery.snap) { wrong = atom.id }
                                Task {
                                    try? await Task.sleep(for: .milliseconds(500))
                                    withAnimation(Gallery.snap) { wrong = nil }
                                }
                            }
                        }
                        .environment(\.layoutDirection, atom.world == .english ? .leftToRight : .rightToLeft)
                    }
                }
            }
            if joined.count >= atoms.count {
                Button(action: done) {
                    Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            } else {
                Text("הקש על פריט מימין ואז על בן הזוג שלו.").font(.callout).foregroundStyle(Gallery.quiet)
            }
        }
        .padding(22)
        .onAppear { if right.isEmpty { right = atoms.shuffled() } }
    }

    private func tile(_ text: String, on: Bool, done: Bool, bad: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 74)
                .padding(.horizontal, 8)
                .foregroundStyle(done ? .white : Gallery.ink)
                .background(done ? Gallery.green : (bad ? Gallery.red.opacity(0.35) : Gallery.raised), in: .rect(cornerRadius: 20))
                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(on ? Gallery.accent : .clear, lineWidth: 3) }
        }
        .buttonStyle(.plain)
        .disabled(done)
    }
}

/// Four events to be put in the order they happened, earliest first. The
/// years stay hidden until the order is checked.
struct OrderProbe: View {
    var atoms: [Atom]
    var done: () -> Void
    @State private var pool: [Atom] = []
    @State private var line: [Atom] = []
    @State private var checked = false

    private var sorted: [Atom] { atoms.sorted { ($0.year ?? 0) < ($1.year ?? 0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("סדר בזמן").font(.caption.weight(.heavy)).foregroundStyle(Gallery.accent)
            Text("מה קרה קודם?").font(Gallery.serif(28))
            VStack(spacing: 8) {
                ForEach(0..<atoms.count, id: \.self) { slot in
                    let atom = line.indices.contains(slot) ? line[slot] : nil
                    let right = atom.map { $0.year == sorted[slot].year } ?? false
                    HStack(spacing: 12) {
                        Text("\(slot + 1)").font(Gallery.display(26)).frame(width: 30)
                            .foregroundStyle(Gallery.quiet)
                        Text(atom.map { $0.title ?? $0.answer } ?? " ")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if checked, let atom, let year = atom.year {
                            Text(year.yearLabel).font(.subheadline.bold())
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 54)
                    .foregroundStyle(checked && atom != nil ? .white : Gallery.ink)
                    .background(!checked ? (atom == nil ? Gallery.quiet.opacity(0.12) : Gallery.raised)
                                         : (right ? Gallery.green : Gallery.red), in: .rect(cornerRadius: 18))
                    .onTapGesture {
                        guard !checked, let atom else { return }
                        withAnimation(Gallery.snap) {
                            line.removeAll { $0.id == atom.id }
                            pool.append(atom)
                        }
                    }
                }
            }
            if !pool.isEmpty {
                Text("הקש לפי הסדר, מהמוקדם למאוחר:").font(.callout).foregroundStyle(Gallery.quiet)
                ForEach(pool) { atom in
                    Button {
                        withAnimation(Gallery.snap) {
                            pool.removeAll { $0.id == atom.id }
                            line.append(atom)
                        }
                    } label: {
                        Text(atom.title ?? atom.answer).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                }
            } else if !checked {
                Button { withAnimation(Gallery.land) { checked = true } } label: {
                    Text("לבדוק").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.accent, text: Gallery.onAccent)
            } else {
                Button(action: done) {
                    Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .prominent(Gallery.ink, text: Gallery.onInk)
            }
        }
        .padding(22)
        .onAppear { if pool.isEmpty && line.isEmpty { pool = atoms.shuffled() } }
    }
}
