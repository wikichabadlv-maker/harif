import SwiftUI

/// One item, asked and then revealed. The answer is on the back of the card:
/// you bring it up from memory first, and only then turn the card over.
struct RecallCard: View {
    let item: Item
    var onAnswer: (Recall) -> Void

    @State private var turned = Stagehand.turned
    @State private var angle = Stagehand.turned ? 180.0 : 0.0
    @State private var drag: CGSize = .zero
    @State private var arrived = false
    @State private var leaving: Recall?
    @State private var shake = 0.0

    private let shape = RoundedRectangle(cornerRadius: 36, style: .continuous)

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                face(front: true)
                    .opacity(angle < 90 ? 1 : 0)
                face(front: false)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(angle < 90 ? 0 : 1)
            }
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
            .rotation3DEffect(.degrees(Double(drag.width) / 12), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(Double(-drag.height) / 16), axis: (x: 1, y: 0, z: 0))
            .offset(x: shake)
            .modifier(Exit(leaving: leaving))
            .scaleEffect(arrived ? 1 : 0.55)
            .rotation3DEffect(.degrees(arrived ? 0 : -50), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .opacity(arrived ? 1 : 0)
            .gesture(
                DragGesture()
                    .onChanged { drag = $0.translation }
                    .onEnded { _ in withAnimation(.spring(duration: 0.55, bounce: 0.55)) { drag = .zero } }
            )
            .onTapGesture { turn() }
            .sensoryFeedback(.impact(weight: .heavy), trigger: turned)

            ZStack {
                if turned {
                    grades
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.6).combined(with: .opacity).combined(with: .offset(y: 30)),
                            removal: .opacity))
                } else {
                    Button {
                        turn()
                    } label: {
                        Text("נזכרתי, להפוך")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(item.realm.tint)
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            .opacity(leaving == nil ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.4)) { arrived = true }
        }
        .task {
            guard Stagehand.demo else { return }
            try? await Task.sleep(for: .seconds(2.2))
            turn()
            try? await Task.sleep(for: .seconds(2.2))
            answer(.good)
        }
    }

    private func turn() {
        guard !turned else { return }
        withAnimation(.spring(duration: 0.85, bounce: 0.32)) {
            angle = 180
            turned = true
        }
    }

    private func answer(_ recall: Recall) {
        guard leaving == nil else { return }
        if recall == .again {
            // A forgotten card shudders before it sinks away.
            withAnimation(.linear(duration: 0.07).repeatCount(5, autoreverses: true)) { shake = 12 }
            Task {
                try? await Task.sleep(for: .seconds(0.38))
                shake = 0
                withAnimation(.easeIn(duration: 0.4)) { leaving = recall }
                try? await Task.sleep(for: .seconds(0.4))
                onAnswer(recall)
            }
        } else {
            withAnimation(.easeIn(duration: 0.42)) { leaving = recall }
            Task {
                try? await Task.sleep(for: .seconds(0.3))
                onAnswer(recall)
            }
        }
    }

    private func face(front: Bool) -> some View {
        ZStack {
            if front {
                Aurora(tones: item.realm.tones, speed: 1.6, energy: 1.7)
                    .foil(strength: 1.1, lean: drag)
            } else {
                Rectangle()
                    .fill(LinearGradient(colors: [.white, item.realm.tones[2].opacity(0.75)], startPoint: .top, endPoint: .bottom))
                    .foil(strength: 0.55, lean: drag)
            }
            VStack(spacing: 14) {
                Label(item.realm.name, systemImage: item.realm.symbol)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(front ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(item.realm.tones[0]))
                Spacer(minLength: 0)
                if front {
                    Text(item.prompt)
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                } else {
                    Text(item.answer)
                        .font(.system(size: 40, weight: .black, design: .rounded))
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
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
            .padding(26)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 400)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.05), item.realm.tones[2].opacity(0.6)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
        }
        .shadow(color: item.realm.tones[1].opacity(0.7), radius: 38, y: 18)
    }

    private var grades: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                grade("שכחתי", .again, .red)
                grade("בקושי", .hard, .orange)
                grade("ידעתי", .good, .green)
                grade("בקלות", .easy, .cyan)
            }
        }
    }

    private func grade(_ title: String, _ recall: Recall, _ color: Color) -> some View {
        Button {
            answer(recall)
        } label: {
            Text(title)
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
        }
        .buttonStyle(.glassProminent)
        .tint(color.opacity(0.55))
    }
}

/// How a card leaves: a remembered one shoots up into the sky and becomes
/// light, a forgotten one sinks and fades.
private struct Exit: ViewModifier {
    let leaving: Recall?

    func body(content: Content) -> some View {
        let gone = leaving != nil
        let forgot = leaving == .again
        content
            .scaleEffect(gone ? (forgot ? 0.8 : 0.12) : 1)
            .offset(y: gone ? (forgot ? 420 : -330) : 0)
            .rotationEffect(.degrees(gone ? (forgot ? -9 : 0) : 0))
            .blur(radius: gone ? (forgot ? 6 : 14) : 0)
            .brightness(gone && !forgot ? 0.6 : 0)
            .saturation(forgot ? 0.2 : 1)
            .opacity(gone ? 0 : 1)
    }
}
