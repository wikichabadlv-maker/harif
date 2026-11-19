import SwiftUI

/// One item, asked and then revealed. The answer is on the back of the card:
/// you bring it up from memory first, and only then turn the card over.
struct RecallCard: View {
    let item: Item
    var onAnswer: (Recall) -> Void

    @State private var turned = Stagehand.turned
    @State private var angle = Stagehand.turned ? 180.0 : 0.0
    @State private var drag: CGSize = .zero

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                face(front: true)
                    .opacity(angle < 90 ? 1 : 0)
                face(front: false)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(angle < 90 ? 0 : 1)
            }
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(Double(drag.width) / 14), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(Double(-drag.height) / 18), axis: (x: 1, y: 0, z: 0))
            .gesture(
                DragGesture()
                    .onChanged { drag = $0.translation }
                    .onEnded { _ in withAnimation(.spring(duration: 0.5, bounce: 0.5)) { drag = .zero } }
            )
            .onTapGesture { turn() }
            .sensoryFeedback(.impact(weight: .medium), trigger: turned)

            if turned {
                grades
                    .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 24)), removal: .opacity))
            } else {
                Button {
                    turn()
                } label: {
                    Text("נזכרתי, להפוך")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .tint(item.realm.tint)
            }
        }
    }

    private func turn() {
        guard !turned else { return }
        withAnimation(.spring(duration: 0.7, bounce: 0.25)) {
            angle = 180
            turned = true
        }
    }

    private func face(front: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(front ? AnyShapeStyle(item.realm.gradient) : AnyShapeStyle(LinearGradient(colors: [.white, item.realm.tones[2].opacity(0.55)], startPoint: .top, endPoint: .bottom)))
            if front {
                Fireflies(count: 14)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
            }
            VStack(spacing: 14) {
                Label(item.realm.name, systemImage: item.realm.symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(front ? AnyShapeStyle(.white.opacity(0.8)) : AnyShapeStyle(item.realm.tones[0]))
                Spacer(minLength: 0)
                if front {
                    Text(item.prompt)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                } else {
                    Text(item.answer)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(Palette.ink)
                        .environment(\.layoutDirection, item.answerIsEnglish ? .leftToRight : .rightToLeft)
                    if let note = item.note {
                        Text(note)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(Palette.ink.opacity(0.6))
                            .multilineTextAlignment(.center)
                    }
                }
                Spacer(minLength: 0)
                if front {
                    Text("לענות בקול או בלב, ואז להפוך")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(26)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 380)
        .shadow(color: item.realm.tones[0].opacity(0.45), radius: 30, y: 18)
    }

    private var grades: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                grade("שכחתי", .again, .red)
                grade("בקושי", .hard, .orange)
                grade("ידעתי", .good, .green)
                grade("בקלות", .easy, .blue)
            }
        }
    }

    private func grade(_ title: String, _ recall: Recall, _ color: Color) -> some View {
        Button {
            onAnswer(recall)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.glass)
        .tint(color)
    }
}
