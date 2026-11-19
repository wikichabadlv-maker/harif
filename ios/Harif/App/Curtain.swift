import SwiftUI

/// The opening: the name gathers out of the dark, holds for a breath, and the
/// app is revealed through it.
struct Curtain: View {
    var onDone: () -> Void

    @State private var gathered = false
    @State private var leaving = false
    @State private var wave = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let letters = Array("חריף")

    var body: some View {
        ZStack {
            Aurora(tones: Palette.night, speed: 2.2, energy: 1.6)
                .shockwave(trigger: wave)
                .ignoresSafeArea()
            HStack(spacing: gathered ? 2 : 34) {
                ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                    Text(String(letter))
                        .font(.system(size: 92, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: Palette.night[2].opacity(0.9), radius: gathered ? 22 : 0)
                        .blur(radius: gathered ? 0 : 18)
                        .opacity(gathered ? 1 : 0)
                        .scaleEffect(gathered ? 1 : 2.4)
                        .rotation3DEffect(.degrees(gathered ? 0 : 70), axis: (x: 1, y: 0.4, z: 0))
                        .animation(.spring(duration: 0.9, bounce: 0.35).delay(0.09 * Double(index)), value: gathered)
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .scaleEffect(leaving ? 7 : 1)
            .blur(radius: leaving ? 30 : 0)
            .opacity(leaving ? 0 : 1)
        }
        .opacity(leaving ? 0 : 1)
        .sensoryFeedback(.impact(weight: .heavy), trigger: wave)
        .task {
            if reduceMotion {
                onDone()
                return
            }
            gathered = true
            try? await Task.sleep(for: .seconds(1.25))
            wave += 1
            try? await Task.sleep(for: .seconds(0.45))
            withAnimation(.easeIn(duration: 0.55)) { leaving = true }
            try? await Task.sleep(for: .seconds(0.6))
            onDone()
        }
    }
}
