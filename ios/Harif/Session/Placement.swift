import SwiftUI

/// A short test of the arithmetic basics. What is answered right is marked
/// as known and is not taught; whatever is missed stays in the course. It
/// can be stopped at any point, and what was shown until then is kept.
struct PlacementView: View {
    @EnvironmentObject private var mind: Mind
    @Environment(\.dismiss) private var dismiss
    @State private var queue: [Atom] = []
    @State private var index = 0
    @State private var known: [String] = []
    @State private var tables = (right: 0, asked: 0)
    @State private var solved: Bool?
    @State private var skipped = 0
    @State private var done = false

    private static func basic(_ atom: Atom) -> Bool {
        atom.generator != nil && ["m1-", "m2-", "m3-"].contains { atom.id.hasPrefix($0) }
    }

    private static func table(_ atom: Atom) -> Bool { atom.generator?.hasPrefix("times:") ?? false }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button { finish(); dismiss() } label: { Image(systemName: "xmark").font(.headline).padding(8) }
                    .buttonStyle(.glass)
                Spacer()
                Text("מבחן מיקום").font(.headline)
                Spacer()
                Text(queue.isEmpty || done ? " " : "\(index + 1) מתוך \(queue.count)")
                    .font(.footnote.bold()).foregroundStyle(Gallery.quiet)
            }
            if done || queue.isEmpty {
                Spacer()
                Text(skipped == 0 ? "הכול נשאר בתוכנית" : "\(skipped) מיומנויות סומנו כידועות")
                    .font(Gallery.serif(30)).multilineTextAlignment(.center)
                Text("מה שסומן לא יילמד מחדש. הוא יחזור רק לבדיקה קצרה בעוד כמה שבועות. מה שלא נענה נכון נשאר ללימוד רגיל.")
                    .font(.callout).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                Spacer()
                Button { dismiss() } label: { Text("סיום").frame(maxWidth: .infinity).padding(.vertical, 6) }
                    .prominent(Gallery.ink, text: Gallery.onInk)
            } else {
                let atom = queue[index]
                Text(atom.title ?? atom.cue).font(.headline).foregroundStyle(Gallery.quiet)
                MathProbe(atom: atom) { right in
                    solved = right
                    if Self.table(atom) {
                        tables.asked += 1
                        if right { tables.right += 1 }
                    }
                    if right { known.append(atom.id) }
                }
                .id(index)
                Spacer(minLength: 0)
                if solved != nil {
                    Button { next() } label: { Text("הבא").frame(maxWidth: .infinity).padding(.vertical, 6) }
                        .prominent(Gallery.ink, text: Gallery.onInk)
                } else {
                    Button("את זה כדאי ללמד אותי") { next() }.font(.footnote.bold()).foregroundStyle(Gallery.quiet)
                }
            }
        }
        .padding(22)
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
        .onAppear {
            guard queue.isEmpty else { return }
            let new = mind.atoms.filter { Self.basic($0) && mind.state($0.id).mastery == .new }
            // Every skill once, the harder ones first, and a sample of the times tables.
            queue = Array(new.filter { !Self.table($0) }.reversed()) + new.filter(Self.table).shuffled().prefix(8)
        }
    }

    private func next() {
        solved = nil
        if index + 1 < queue.count { index += 1 } else { finish() }
    }

    private func finish() {
        guard !done else { return }
        var ids = known
        // Seven of eight sampled products right: the tables are known as a whole.
        if tables.asked >= 8, tables.right >= 7 {
            ids += mind.atoms.filter { Self.basic($0) && Self.table($0) }.map(\.id)
        }
        let before = mind.atoms.filter { mind.state($0.id).mastery == .new }.count
        mind.skip(ids)
        skipped = before - mind.atoms.filter { mind.state($0.id).mastery == .new }.count
        done = true
    }
}
