import SwiftUI

/// The first meeting with an atom. Nothing is asked: the fact is told, with
/// its picture, its story and its reason. The question comes a little later
/// in the same sitting, after a few other things have passed in between.
struct LessonCard: View {
    var atom: Atom
    @ObservedObject var voice: Voice
    @EnvironmentObject private var mind: Mind
    @State private var drift = false
    var next: () -> Void
    /// "I already know this": the atom is not taught and comes back as a check in weeks.
    var known: (() -> Void)? = nil

    /// The Hebrew side of an English atom, without the standing question.
    private var meaning: String {
        atom.cue.split(separator: "\n").last.map(String.init) ?? atom.cue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let image = atom.image {
                Color.clear.frame(height: 260)
                    .overlay {
                        Image(image).resizable().scaledToFill()
                            .scaleEffect(drift ? 1.14 : 1.02, anchor: drift ? .bottomLeading : .topTrailing)
                    }
                    .clipShape(.rect(cornerRadius: 26))
                    .onAppear { withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true } }
            }
            HStack(spacing: 8) {
                Text("חדש")
                    .font(.caption.weight(.heavy))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Gallery.color(of: atom.world), in: .capsule)
                    .foregroundStyle(.white)
                Text(Gallery.name(of: atom.world))
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Gallery.color(of: atom.world))
            }

            if let audio = atom.audio {
                english(audio)
                Text(atom.answer).font(.title3)
            } else if atom.world == .english {
                Text(meaning).font(.title3).foregroundStyle(Gallery.quiet)
                english(atom.answer)
                // The same pattern in other sentences, so the rule is seen and not one sentence.
                if !atom.variants.isEmpty {
                    Text("אותו דפוס במשפטים אחרים").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                }
                ForEach(atom.variants, id: \.en) { other in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(other.en).font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, .leftToRight)
                        Text(other.he).font(.footnote).foregroundStyle(Gallery.quiet)
                    }
                    .contentShape(.rect)
                    .onTapGesture { voice.say(other.en) }
                }
            } else if atom.generator != nil {
                Text(atom.title ?? atom.cue).font(Gallery.serif(32))
                if let key = atom.generator, MathPicture.has(key) { MathPicture(key: key) }
                if let key = atom.generator { Worked(key: key) }
            } else if atom.kind == .story {
                // A story is simply told; what it is asked about comes later.
                Text(atom.title ?? atom.cue).font(Gallery.serif(30)).fixedSize(horizontal: false, vertical: true)
            } else {
                if let year = atom.year {
                    Text(year.yearLabel).font(Gallery.display(56)).foregroundStyle(Gallery.color(of: atom.world))
                    if let link = mind.link(for: atom) {
                        Label(link, systemImage: "link").font(.footnote.weight(.semibold)).foregroundStyle(Gallery.quiet)
                    }
                    if let other = mind.meanwhile(for: atom) {
                        Label(other, systemImage: "arrow.left.arrow.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Gallery.color(of: atom.world == .history ? .chabad : .history))
                    }
                }
                Text(atom.title ?? atom.cue).font(Gallery.serif(30)).fixedSize(horizontal: false, vertical: true)
                if atom.answer != atom.title, atom.answer != atom.year.map(String.init) {
                    Text(atom.cue).font(.callout).foregroundStyle(Gallery.quiet)
                    Text(atom.answer).font(.title3.bold())
                }
            }

            if atom.hook != nil || atom.why != nil {
                VStack(alignment: .leading, spacing: 10) {
                    if let hook = atom.hook {
                        Label { Text(hook) } icon: { Image(systemName: "eye.fill").foregroundStyle(Gallery.color(of: atom.world)) }
                            .font(.body.weight(.medium))
                    }
                    if atom.kind == .story, let source = atom.source {
                        Text(source.replacingOccurrences(of: "קורפוס: ", with: "")).font(.caption).foregroundStyle(Gallery.quiet)
                    }
                    if let why = atom.why {
                        Label { Text(why) } icon: { Image(systemName: "questionmark.bubble.fill").foregroundStyle(Gallery.quiet) }
                    }
                }
                .lineSpacing(6)
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Gallery.raised, in: .rect(cornerRadius: 24))
            }

            Button(action: next) {
                Text(atom.generator != nil ? "לנסות" : "הבנתי, הלאה").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.ink, text: Gallery.onInk)
            if let known {
                // Material below his level is skipped in one tap, not sat through.
                Button(action: known) {
                    Label("את זה אני כבר יודע", systemImage: "forward.fill")
                        .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.glass)
            }
        }
        .padding(22)
        .onAppear {
            if let audio = atom.audio { voice.say(audio) } else if atom.world == .english { voice.say(atom.answer) }
        }
    }

    private func english(_ text: String) -> some View {
        HStack(alignment: .top) {
            SpokenLine(text: text, voice: voice, font: Gallery.serif(28))
            Spacer()
            Button { voice.say(text) } label: { Image(systemName: "speaker.wave.2.fill").padding(6) }
                .buttonStyle(.glass)
        }
    }
}

/// A solved example of a skill, with fresh numbers and every step shown,
/// so the method is seen once before it is tried.
struct Worked: View {
    var key: String
    @State private var problem = MathProblem(text: "", answer: "")

    var body: some View {
        VStack(spacing: 8) {
            if !problem.steps.isEmpty {
                Text("דוגמה פתורה").font(.caption.weight(.heavy)).foregroundStyle(Gallery.quiet)
                Text(problem.text.clear).font(Gallery.serif(problem.text.count > 24 ? 20 : 30)).multilineTextAlignment(.center)
                ForEach(Array(problem.steps.enumerated()), id: \.offset) { _, step in
                    Text(step.clear).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                }
                Text("התשובה: \(problem.answer)".clear).font(.headline).foregroundStyle(Gallery.green)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(problem.steps.isEmpty ? 0 : 18)
        .background(problem.steps.isEmpty ? Color.clear : Gallery.raised, in: .rect(cornerRadius: 24))
        .onAppear {
            var rng = SystemRandomNumberGenerator()
            problem = MathDrill.problem(for: key, using: &rng)
        }
    }
}
