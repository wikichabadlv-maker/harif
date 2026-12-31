import SwiftUI

/// The lesson itself: a long, continuous reading that carries one argument
/// from beginning to end. It stops to ask, it doubts itself, and it can be
/// read aloud from any paragraph. The place is kept between visits.
struct LessonStep: View {
    var step: Chapter.Step
    var station: String
    var art: String?
    var source: URL? = nil
    var next: () -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    @StateObject private var voice = ReelVoice()
    @State private var at: Int?
    @State private var speaking: Int?
    @State private var open: Set<Int> = []
    @State private var asking = false

    private var parts: [Chapter.Part] {
        let all = step.parts ?? []
        // For photographs: only what moves.
        return UserDefaults.standard.bool(forKey: "figs") ? all.filter { $0.k == .fig || $0.k == .story } : all
    }
    private var place: String { "ux.place.\(station)" }
    private var tint: Color { Gallery.course }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                LivingArt(name: art)
                    .visualEffect { [still] content, box in
                        let y = still ? 0 : box.frame(in: .scrollView).minY
                        return content
                            .scaleEffect(y > 0 ? 1 + y / 320 : max(0.86, 1 + y / 1400), anchor: .bottom)
                            .opacity(y < 0 ? max(0.2, 1 + Double(y) / 260) : 1)
                    }
                    .padding(.bottom, 18)
                ForEach(parts.indices, id: \.self) { index in
                    part(index)
                        .arrives(still)
                        .padding(.bottom, gap(after: index))
                        .id(index)
                }
                CourseButton(title: "סיימתי, לתרגול", action: finish)
                    .padding(.horizontal, -20).padding(.top, 12).padding(.bottom, 72)
            }
            .scrollTargetLayout()
            .padding(.horizontal, 22).padding(.top, 8)
        }
        .scrollPosition(id: $at, anchor: .top)
        .overlay(alignment: .bottom) { bar }
        .onAppear {
            if Stagehand.demo { open = Set(parts.indices) }
            let saved = Stagehand.course ? UserDefaults.standard.integer(forKey: "part") : UserDefaults.standard.integer(forKey: place)
            guard saved > 0, saved < parts.count else { return }
            // The layout has to exist before it can be scrolled.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                at = saved
            }
        }
        .onChange(of: at) {
            guard let at, at < parts.count, !Stagehand.course else { return }
            UserDefaults.standard.set(at, forKey: place)
        }
        .onDisappear { voice.hush() }
        .confirmationDialog("מצב שקט פעיל", isPresented: $asking, titleVisibility: .visible) {
            Button("להשמיע בכל זאת") {
                voice.overQuiet = true
                read(from: at ?? 0)
            }
            Button("לא עכשיו", role: .cancel) {}
        }
    }

    // MARK: The parts

    @ViewBuilder
    private func part(_ index: Int) -> some View {
        let part = parts[index]
        switch part.k {
        case .text:
            paragraph(part.t, lead: index == 0)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(speaking == index ? tint.opacity(0.13) : .clear, in: .rect(cornerRadius: 14))
                .padding(.horizontal, -10)
                .contentShape(.rect)
                .onTapGesture { if speaking != nil { read(from: index) } }
        case .head:
            PartHeading(text: part.t, tint: tint).padding(.top, 26)
        case .story: StoryScenes(part: part, speaking: speaking == index).padding(.horizontal, -8)
        case .fig: Figure(part: part).padding(.horizontal, -8)
        case .doubt: box(part, index: index, symbol: "exclamationmark.bubble.fill", label: "ומה אם לא?", tint: Gallery.red)
        case .link: box(part, index: index, symbol: "link", label: nil, tint: Gallery.green)
        case .ask: question(part, index: index)
        case .row:
            VStack(alignment: .leading, spacing: 4) {
                Text(part.h ?? "").font(.headline).foregroundStyle(Gallery.ink)
                Text(part.t).font(.callout).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(speaking == index ? tint.opacity(0.13) : Gallery.raised, in: .rect(cornerRadius: 18))
            .accessibilityElement(children: .combine)
        }
    }

    /// Set as a page of a book: large, open and easy to stay with.
    private func paragraph(_ text: String, lead: Bool = false) -> some View {
        MarkedText(text).font(lead ? .title3.weight(.medium) : .body).lineSpacing(lead ? 7 : 8)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func box(_ part: Chapter.Part, index: Int, symbol: String, label: String?, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 34, height: 34).background(tint, in: .circle)
                    .accessibilityHidden(true)
                if let label { Text(label).font(.subheadline.weight(.heavy)).foregroundStyle(Gallery.quiet) }
            }
            Text(part.h ?? "").font(Gallery.serif(22)).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(part.t.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in paragraph(line) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(tint.opacity(speaking == index ? 0.9 : 0.25), lineWidth: speaking == index ? 2.5 : 1) }
    }

    /// A question in the middle of the reading. The answer waits until he
    /// has had a moment to think of his own.
    private func question(_ part: Chapter.Part, index: Int) -> some View {
        let shown = open.contains(index)
        return VStack(alignment: .leading, spacing: 14) {
            Label("עצור וחשוב", systemImage: "hand.raised.fill").font(.subheadline.weight(.heavy)).opacity(0.85)
            Text(part.h ?? "").font(.title3.weight(.bold)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            if shown {
                MarkedText(part.t, ink: .white.opacity(0.28)).font(.body).lineSpacing(7).fixedSize(horizontal: false, vertical: true)
                    .transition(still ? .opacity : .move(edge: .top).combined(with: .opacity))
            } else {
                Button {
                    Juice.tap(.medium)
                    withAnimation(still ? .easeOut(duration: 0.15) : Gallery.land) { _ = open.insert(index) }
                } label: {
                    Text("יש לי תשובה, הראה").font(.headline).foregroundStyle(tint)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(.white, in: .capsule)
                }
                .buttonStyle(Press())
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint, in: .rect(cornerRadius: 26))
        .clipped()
    }

    private func gap(after index: Int) -> CGFloat {
        guard index + 1 < parts.count else { return 20 }
        let here = parts[index].k, then = parts[index + 1].k
        if here == .row, then == .row { return 8 }
        if here == .head { return 8 }
        if here == .fig || then == .fig || here == .story || then == .story { return 26 }
        return here == .text && then == .text ? 8 : 20
    }

    // MARK: The bar

    private var bar: some View {
        let headings = parts.indices.filter { parts[$0].k == .head }
        return HStack(spacing: 14) {
            Button { toggle() } label: {
                Image(systemName: speaking == nil ? "speaker.wave.2.fill" : "pause.fill")
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel(speaking == nil ? "להקריא מכאן" : "עצירת ההקראה")
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.25))
                    Capsule().fill(tint).frame(width: box.size.width * progress)
                }
            }
            .frame(height: 5)
            .accessibilityElement()
            .accessibilityLabel("נקראו \(Int(progress * 100)) אחוז מהשיעור")
            Menu {
                ForEach(headings, id: \.self) { index in
                    Button(parts[index].t) { withAnimation(still ? nil : Gallery.land) { at = index } }
                }
                if let source { Section { Link(destination: source) { Label("השיעור באתר", systemImage: "safari") } } }
            } label: {
                Image(systemName: "list.bullet").frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel("תוכן השיעור")
        }
        .font(.headline)
        .foregroundStyle(Gallery.ink)
        .padding(.horizontal, 10).padding(.vertical, 4)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 20).padding(.bottom, 8)
    }

    private var progress: Double {
        guard parts.count > 1 else { return 0 }
        return min(1, Double(at ?? 0) / Double(parts.count - 1))
    }

    // MARK: The voice

    private func toggle() {
        if speaking != nil { return hush() }
        if Sound.quiet, !voice.overQuiet { asking = true } else { read(from: at ?? 0) }
    }

    private func hush() {
        speaking = nil
        voice.hush()
    }

    private func read(from index: Int) {
        guard parts.indices.contains(index) else { return hush() }
        let part = parts[index]
        speaking = index
        withAnimation(still ? nil : .easeInOut(duration: 0.5)) { at = index }
        // A question is read, and the reading waits there for an answer.
        let waits = part.k == .ask && !open.contains(index)
        voice.say(waits ? (part.h ?? "") : MarkedText.plain([part.h, part.t].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ". "))) {
            guard speaking == index else { return }
            if waits { speaking = nil } else { read(from: index + 1) }
        }
    }

    private func finish() {
        hush()
        UserDefaults.standard.removeObject(forKey: place)
        next()
    }
}
