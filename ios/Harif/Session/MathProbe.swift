import SwiftUI

/// A fresh exercise with a keypad. No choices to pick from: the answer has to
/// come out of the head, and the time it takes is part of what is measured.
struct MathProbe: View {
    var atom: Atom
    /// Called once, when the learner commits to an answer.
    var answered: (Bool) -> Void
    @State private var problem = MathProblem(text: "", answer: "")
    @State private var typed = ""
    @State private var verdict: Bool?

    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "/"]

    var body: some View {
        VStack(spacing: 18) {
            Text(problem.text.clear)
                .font(Gallery.display(problem.text.count > 24 ? 30 : 54))
                .minimumScaleFactor(0.5)
                .lineLimit(4)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            if problem.choices.isEmpty || verdict != nil {
            Text(typed.isEmpty ? " " : typed.clear)
                .font(Gallery.serif(problem.choices.isEmpty ? 40 : 26))
                .frame(maxWidth: .infinity, minHeight: 64)
                .foregroundStyle(verdict == nil ? Gallery.ink : .white)
                .background(verdict == nil ? Gallery.raised : (verdict == true ? Gallery.green : Gallery.red),
                            in: .rect(cornerRadius: 22))
            }

            if verdict == false {
                Text("התשובה: \(problem.answer)".clear).font(.title3.bold())
            }
            if verdict != nil {
                // The way to the answer, for these very numbers.
                VStack(spacing: 6) {
                    if !problem.steps.isEmpty {
                        Text("הדרך").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                        ForEach(Array(problem.steps.enumerated()), id: \.offset) { _, step in
                            Text(step.clear).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                        }
                    } else if let hook = atom.hook {
                        Text(hook).font(.callout).foregroundStyle(Gallery.quiet).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(problem.steps.isEmpty ? 0 : 14)
                .background(problem.steps.isEmpty ? Color.clear : Gallery.raised, in: .rect(cornerRadius: 22))
            }

            if verdict == nil, !problem.choices.isEmpty {
                VStack(spacing: 10) {
                    ForEach(problem.choices, id: \.self) { choice in
                        Button { typed = choice; check() } label: {
                            Text(choice.clear).font(.title2.bold()).frame(maxWidth: .infinity).padding(.vertical, 12)
                        }
                        .buttonStyle(.glass)
                    }
                }
            } else if verdict == nil {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(keys, id: \.self) { key in
                        Button { press(key) } label: {
                            Text(key).font(.title2.bold()).frame(maxWidth: .infinity).padding(.vertical, 10)
                        }
                        .buttonStyle(.glass)
                    }
                }
                HStack(spacing: 10) {
                    Button { press("±") } label: {
                        Text("−").font(.title2.bold()).padding(.vertical, 4).padding(.horizontal, 12)
                    }
                    .buttonStyle(.glass)
                    Button { press("⌫") } label: {
                        Image(systemName: "delete.backward").font(.title3).padding(.vertical, 8).padding(.horizontal, 10)
                    }
                    .buttonStyle(.glass)
                    Button { check() } label: {
                        Text("בדוק").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .prominent(Gallery.ink, text: Gallery.onInk)
                    .disabled(typed.isEmpty || typed == "-")
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            var rng = SystemRandomNumberGenerator()
            problem = MathDrill.problem(for: atom.generator ?? "", using: &rng)
        }
    }

    private func press(_ key: String) {
        switch key {
        case "⌫": if !typed.isEmpty { typed.removeLast() }
        case "±": if typed.hasPrefix("-") { typed.removeFirst() } else { typed = "-" + typed }
        case "/": if typed != "-" && !typed.isEmpty && !typed.contains("/") && !typed.contains(".") { typed.append(key) }
        case ".": if typed != "-" && !typed.isEmpty && !typed.contains(".") && !typed.contains("/") { typed.append(key) }
        default: if typed.count < 9 { typed.append(key) }
        }
    }

    private func check() {
        let right = problem.accepts(typed)
        withAnimation(Gallery.snap) { verdict = right }
        answered(right)
    }
}
