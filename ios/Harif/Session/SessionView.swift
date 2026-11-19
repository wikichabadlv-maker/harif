import SwiftUI

/// The daily session: a few stages one after another, each in the colours of
/// its realm, and at the end an open door to keep going.
struct SessionView: View {
    let length: Length

    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss

    @State private var index = Stagehand.stage
    @State private var stageStart = Date.now
    @State private var finished = false
    @State private var answered = 0
    @State private var celebrate = 0

    private var stages: [Stage] { length.stages }
    private var stage: Stage { stages[min(index, stages.count - 1)] }

    var body: some View {
        ZStack {
            Aurora(tones: finished ? Palette.night : stage.tones, speed: 1.2, energy: 1.2)
                .shockwave(trigger: celebrate)
                .ignoresSafeArea()
                .id(finished ? "end" : stage.id)
                .transition(.opacity.animation(.easeInOut(duration: 0.9)))

            VStack(spacing: 18) {
                header
                if finished {
                    ending
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                } else {
                    content
                        .id(stage.id)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 1.5).combined(with: .opacity),
                            removal: .scale(scale: 0.5).combined(with: .opacity)))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)

            Sparks(trigger: celebrate, colors: [.white, .yellow, stage.tones[2], stage.tones[1]])
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .tint(.white)
            }
        }
        .sensoryFeedback(.success, trigger: celebrate)
        .preferredColorScheme(.dark)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            TimelineView(.periodic(from: .now, by: 1)) { moment in
                let spent = moment.date.timeIntervalSince(stageStart)
                Strip(count: stages.count,
                      current: finished ? stages.count : index,
                      fill: spent / Double(stage.minutes * 60))
            }
            if !finished {
                HStack(spacing: 10) {
                    Image(systemName: stage.symbol)
                        .font(.title3.weight(.bold))
                        .symbolEffect(.bounce, value: index)
                    Text(stage.title)
                        .font(.system(.title, design: .rounded, weight: .black))
                        .id(stage.id)
                        .transition(.blurReplace)
                    Spacer()
                    Text("\(stage.minutes) דק׳")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.18), in: Capsule())
                }
                .foregroundStyle(.white)
            }
        }
        .padding(.top, 6)
    }

    // MARK: Stage content

    @ViewBuilder
    private var content: some View {
        if stage.kind == .reviews {
            ReviewDeck(items: library.due(), emptyLine: "אין חזרות שהגיע זמנן. המתזמן יחזיר כל פריט רגע לפני שיישכח.") { correct in
                answered += 1
                if correct { celebrate += 1 }
            } onDone: {
                advance()
            }
        } else {
            VStack(spacing: 20) {
                Spacer()
                ZStack {
                    Pulse(color: stage.tones[2])
                        .frame(width: 280, height: 280)
                    Image(systemName: stage.symbol)
                        .font(.system(size: 92, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: stage.tones[2], radius: 30)
                        .symbolEffect(.breathe)
                }
                Text(stage.promise)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 8)
                    .multilineTextAlignment(.center)
                Spacer()
                Button {
                    advance()
                } label: {
                    Text(index == stages.count - 1 ? "לסיים" : "הבא")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .tint(stage.tones[1])
            }
        }
    }

    private func advance() {
        withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
            if index + 1 < stages.count {
                index += 1
                stageStart = .now
            } else {
                finished = true
                celebrate += 1
            }
        }
    }

    // MARK: Ending

    private var ending: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Pulse(color: Palette.night[2])
                    .frame(width: 300, height: 300)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 110, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.night[2], radius: 34)
                    .symbolEffect(.bounce, value: finished)
            }
            Text("הסשן הושלם")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .shine()
            Text(answered == 0 ? "לא היו היום חזרות." : "\(answered) שליפות מהזיכרון.")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            NavigationLink {
                MoreView()
            } label: {
                Text("להמשיך ללמוד עוד")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.night[1])
            Button("לסגור") { dismiss() }
                .buttonStyle(.glass)
        }
    }
}

/// A run of recall cards, one at a time.
struct ReviewDeck: View {
    let items: [Item]
    var emptyLine: String
    var onAnswer: (Bool) -> Void
    var onDone: () -> Void

    @EnvironmentObject private var library: Library
    @State private var position = 0

    var body: some View {
        VStack(spacing: 16) {
            if position < items.count {
                Text("\(position + 1) מתוך \(items.count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .contentTransition(.numericText())
                Spacer(minLength: 0)
                RecallCard(item: items[position]) { recall in
                    library.record(recall, for: items[position].id)
                    onAnswer(recall != .again)
                    position += 1
                }
                .id(items[position].id)
                .transition(.identity)
                Spacer(minLength: 0)
            } else {
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
                    .symbolEffect(.variableColor.iterative)
                Text(items.isEmpty ? emptyLine : "כל החזרות נעשו.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Spacer()
                Button {
                    onDone()
                } label: {
                    Text("הבא")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
            }
        }
    }
}

/// Free practice after the session, or whenever you want more: the items you
/// hold most weakly come first.
struct MoreView: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    @State private var items: [Item] = []
    @State private var celebrate = 0

    var body: some View {
        ZStack {
            Aurora(tones: Palette.night, speed: 1.2, energy: 1.2)
                .shockwave(trigger: celebrate)
                .ignoresSafeArea()
            ReviewDeck(items: items, emptyLine: "עוד אין פריטים שנלמדו. אחרי הסשן הראשון יהיה כאן במה להמשיך.") { correct in
                if correct { celebrate += 1 }
            } onDone: {
                dismiss()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            Sparks(trigger: celebrate, colors: [.white, .yellow, .pink])
        }
        .navigationTitle("עוד")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .preferredColorScheme(.dark)
        .onAppear {
            if items.isEmpty { items = library.due() + library.extra() }
        }
    }
}
