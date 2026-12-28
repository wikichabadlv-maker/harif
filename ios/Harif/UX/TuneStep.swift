import SwiftUI

/// A screen that says everything in one voice, and a row of switches that
/// repair it. Each switch is one principle, felt before it is named.
/// The last one spoils it again: when all is loud, nothing is.
struct TuneStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var on: Set<Int> = []
    @State private var tried: Set<Int> = []
    @State private var last: Int?

    private var switches: [Chapter.Item] { step.items ?? [] }
    private var big: Bool { on.contains(0) }
    private var contrast: Bool { on.contains(1) }
    private var near: Bool { on.contains(2) }
    private var airy: Bool { on.contains(3) }
    private var loud: Bool { on.contains(4) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(step.title ?? "").font(Gallery.serif(28))
                    Text(step.text ?? "").font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    screen
                    chips
                    if let last {
                        Text(switches[last].why ?? "").font(.callout.weight(.medium)).lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Gallery.raised, in: .rect(cornerRadius: 22))
                            .id(last).transition(.opacity)
                    }
                    Color.clear.frame(height: 1).id("why")
                }
                .padding(20)
            }
            .onChange(of: last) {
                // The reason must be seen without hunting for it.
                withAnimation(still ? nil : Gallery.land) { reader.scrollTo("why", anchor: .bottom) }
            }
            }
            CourseButton(enabled: tried.count == switches.count, action: next)
        }
        .onAppear {
            guard Stagehand.demo else { return }
            on = [0, 1, 2, 3]; tried = [0, 1, 2, 3]; last = 3
        }
    }

    private var screen: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("הספר מחכה לך")
                .font(.system(size: big ? 28 : 15, weight: big || loud ? .black : .regular))
                .foregroundStyle(loud ? Gallery.red : Gallery.ink)
                .padding(.bottom, airy ? 16 : 4)
            pair("ספר", "הזקן והים")
            pair("סניף", "מרכז העיר")
            pair("עד מתי", "יום חמישי, 19:00")
            Text("אני בדרך")
                .font(.system(size: 15, weight: contrast || loud ? .bold : .regular))
                .foregroundStyle(contrast ? .white : (loud ? Gallery.red : Gallery.ink))
                .frame(maxWidth: .infinity)
                .padding(.vertical, airy ? 14 : 8)
                .background(contrast ? Gallery.color(of: .ux) : Gallery.quiet.opacity(0.18), in: .rect(cornerRadius: 14))
                .padding(.top, airy ? 12 : 2)
            Text("לבטל את ההזמנה")
                .font(.system(size: 15, weight: loud ? .bold : .regular))
                .foregroundStyle(loud ? .white : (contrast ? Gallery.quiet : Gallery.ink))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(loud ? Gallery.red : (contrast ? .clear : Gallery.quiet.opacity(0.18)), in: .rect(cornerRadius: 14))
                .padding(.top, airy ? 6 : 2)
        }
        .padding(airy ? 22 : 10)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Gallery.quiet.opacity(0.25), lineWidth: 1) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("מסך לדוגמה: הספר מחכה לך")
    }

    /// A label and its value. Until they are brought close, the label sits
    /// nearer to the line above it than to what it names.
    private func pair(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: near ? 1 : 12) {
            Text(label).font(.system(size: 13, weight: loud ? .bold : .regular)).foregroundStyle(loud ? Gallery.red : Gallery.quiet)
            Text(value).font(.system(size: 15, weight: loud ? .bold : (near ? .semibold : .regular)))
        }
        .padding(.bottom, near ? (airy ? 16 : 10) : 2)
    }

    private var chips: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
            ForEach(switches.indices, id: \.self) { index in
                let active = on.contains(index)
                Button {
                    Juice.tap(.medium)
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) {
                        if active { on.remove(index) } else { on.insert(index) }
                        tried.insert(index)
                        last = index
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: active ? "checkmark.circle.fill" : "circle").contentTransition(.symbolEffect(.replace))
                        Text(switches[index].t).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(active ? .white : Gallery.ink)
                    .padding(.horizontal, 14).padding(.vertical, 14)
                    .background(active ? Gallery.color(of: .ux) : Gallery.raised, in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
    }
}
