import SwiftUI

/// "Where does it belong?": a short timeline of things already met, with gaps
/// between them. The learner taps the gap where the atom happened. Knowing
/// what came before and after what is how dates turn into a story.
struct PlaceProbe: View {
    var atom: Atom
    /// Other atoms with years, earliest first.
    var anchors: [Atom]
    /// The gap that was tapped: 0 is before the first anchor.
    @Binding var picked: Int?

    /// The gap where the atom truly belongs.
    var answer: Int { anchors.filter { ($0.year ?? 0) < (atom.year ?? 0) }.count }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0...anchors.count, id: \.self) { gap in
                gapButton(gap)
                if gap < anchors.count {
                    HStack {
                        Text(anchors[gap].title ?? anchors[gap].answer).font(.callout.weight(.semibold))
                        Spacer()
                        Text((anchors[gap].year ?? 0).yearLabel).font(Gallery.serif(17))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Gallery.raised, in: .rect(cornerRadius: 16))
                }
            }
        }
    }

    @ViewBuilder
    private func gapButton(_ gap: Int) -> some View {
        if let picked {
            if gap == answer {
                label(atom.title ?? atom.answer, year: atom.year, color: Gallery.green)
            } else if gap == picked {
                label("לא כאן", year: nil, color: Gallery.red)
            } else {
                Color.clear.frame(height: 10)
            }
        } else {
            Button {
                withAnimation(Gallery.land) { picked = gap }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                    Rectangle().frame(height: 1.5).opacity(0.3)
                }
                .foregroundStyle(Gallery.accent)
                .padding(.vertical, 9)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func label(_ text: String, year: Int?, color: Color) -> some View {
        HStack {
            Text(text).font(.callout.bold())
            Spacer()
            if let year { Text(year.yearLabel).font(Gallery.serif(17)) }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(color, in: .rect(cornerRadius: 16))
        .padding(.vertical, 6)
        .transition(.scale.combined(with: .opacity))
    }
}
