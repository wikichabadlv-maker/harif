import SwiftUI

/// Eight small squares and a clock, one idea drawn in each. The clock is the
/// teacher here: it leaves no time to judge. Nothing drawn is graded or kept.
struct SprintStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var sketches: [[[CGPoint]]] = Array(repeating: [], count: 8)
    @State private var square = 0
    @State private var left = SprintStep.pace
    @State private var stage = Stage.ready
    @State private var chosen: Int?
    /// Kept as state, because a running task sees the environment as it was when it began.
    @State private var awake = true

    private enum Stage { case ready, drawing, wall }
    private static let pace = 30.0

    private var nudges: [Chapter.Item] { step.items ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            switch stage {
            case .ready: ready.transition(.opacity)
            case .drawing: drawing.transition(.opacity)
            case .wall: wall.transition(.opacity)
            }
        }
        .onAppear(perform: rehearse)
        .onChange(of: phase) { awake = phase == .active }
    }

    // MARK: - Before

    private var ready: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(step.title ?? "").font(Gallery.serif(30))
                    question
                    grid { _ in Color.clear }.accessibilityHidden(true)
                    Text("שמונה ריבועים, חצי דקה לכל אחד. מציירים באצבע, מכוער ומהר. כשהזמן נגמר עוברים הלאה, גם באמצע קו.")
                        .font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            CourseButton(title: "להפעיל את השעון") {
                Juice.tap(.medium)
                left = Self.pace
                withAnimation(Gallery.land) { stage = .drawing }
            }
            Button("לדלג על הציור", action: next)
                .font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.quiet)
                .buttonStyle(.plain).padding(.bottom, 14)
        }
    }

    private var question: some View {
        Text(step.text ?? "").font(.headline).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    // MARK: - Drawing

    private var drawing: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(step.text ?? "").font(.subheadline.weight(.semibold)).foregroundStyle(Gallery.quiet)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline) {
                Text(nudges.indices.contains(square) ? nudges[square].t : "עוד רעיון").font(Gallery.serif(26))
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .contentTransition(.opacity)
                Spacer(minLength: 12)
                Text("\(Int(left.rounded(.up)))").font(Gallery.serif(30)).monospacedDigit()
                    .foregroundStyle(left <= 5 ? Gallery.red : Gallery.ink)
                    .accessibilityLabel("נשארו \(Int(left.rounded(.up))) שניות")
            }
            clock
            SketchPad(strokes: $sketches[square])
                .id(square)
                .transition(still ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(0..<8, id: \.self) { index in
                    Sketch(strokes: sketches[index], width: 1.5)
                        .aspectRatio(1, contentMode: .fit)
                        .background(Gallery.raised, in: .rect(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(index == square ? Gallery.color(of: .ux) : Gallery.quiet.opacity(0.25), lineWidth: index == square ? 2.5 : 1)
                        }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("ריבוע \(square + 1) מתוך 8")
            CourseButton(title: square == 7 ? "סיימתי" : "לריבוע הבא", action: turn).padding(.horizontal, -20)
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .task(id: square) { await run() }
    }

    private var clock: some View {
        Capsule().fill(Gallery.quiet.opacity(0.2)).frame(height: 8)
            .overlay {
                Capsule().fill(left <= 5 ? Gallery.red : Gallery.color(of: .ux))
                    .scaleEffect(x: max(0, left / Self.pace), anchor: .leading)
            }
            .clipShape(.capsule)
            .accessibilityHidden(true)
    }

    /// Counts one square down. Leaving the app stops the clock.
    private func run() async {
        while left > 0 {
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled, stage == .drawing else { return }
            guard awake else { continue }
            let before = Int(left.rounded(.up))
            left -= 0.1
            if before <= 4, Int(left.rounded(.up)) < before { Juice.tap() }
        }
        turn()
    }

    private func turn() {
        guard stage == .drawing else { return }
        Juice.tap(.medium)
        left = Self.pace
        withAnimation(Gallery.land) {
            if square < 7 { square += 1 } else { stage = .wall }
        }
    }

    // MARK: - After

    private var wall: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("הקיר שלך").font(Gallery.serif(30))
                    Text("עכשיו מותר לשפוט. הקש על הרעיון שהיית מראה למישהו מחר.").font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                    grid { index in
                        Button {
                            Juice.tap()
                            withAnimation(Gallery.snap) { chosen = index }
                        } label: {
                            Sketch(strokes: sketches[index], width: 2.5)
                                .contentShape(.rect)
                                .overlay(alignment: .topTrailing) {
                                    if chosen == index {
                                        Image(systemName: "star.circle.fill").font(.title2)
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, Gallery.color(of: .ux))
                                            .padding(6).transition(.scale.combined(with: .opacity))
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(nudges.indices.contains(index) ? nudges[index].t : "רעיון \(index + 1)")
                        .accessibilityAddTraits(chosen == index ? .isSelected : [])
                    }
                    if let chosen {
                        Verdict(right: true, title: nudges.indices.contains(chosen) ? nudges[chosen].t : "נבחר",
                                text: (nudges.indices.contains(chosen) ? nudges[chosen].why : nil) ?? "")
                            .id(chosen).transition(.opacity)
                    }
                }
                .padding(20)
            }
            CourseButton(enabled: chosen != nil, action: next)
        }
    }

    private func grid<Cell: View>(@ViewBuilder cell: @escaping (Int) -> Cell) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(0..<8, id: \.self) { index in
                cell(index)
                    .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                    .background(Gallery.raised, in: .rect(cornerRadius: 16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(chosen == index ? Gallery.color(of: .ux) : Gallery.quiet.opacity(0.3), lineWidth: chosen == index ? 3 : 1)
                    }
            }
        }
    }

    /// For the photographs: a wall that was already drawn.
    private func rehearse() {
        guard Stagehand.demo else { return }
        sketches = (0..<8).map { index in
            let turns = Double(index + 2)
            let wave = stride(from: 0.0, through: 1.0, by: 0.05).map { CGPoint(x: 0.15 + 0.7 * $0, y: 0.5 + 0.25 * sin($0 * turns * 2)) }
            return [wave, [CGPoint(x: 0.2, y: 0.8), CGPoint(x: 0.8, y: 0.8)]]
        }
        chosen = 5
        stage = .wall
    }
}

/// A square that is drawn on with a finger. Points are kept as shares of the
/// side, so the same sketch can be shown small.
struct SketchPad: View {
    @Binding var strokes: [[CGPoint]]
    @State private var drawing = false

    var body: some View {
        GeometryReader { box in
            Sketch(strokes: strokes, width: 5)
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { touch in
                        let point = CGPoint(x: min(1, max(0, touch.location.x / box.size.width)),
                                            y: min(1, max(0, touch.location.y / box.size.height)))
                        if drawing, !strokes.isEmpty { strokes[strokes.count - 1].append(point) } else { strokes.append([point]); drawing = true }
                    }
                    .onEnded { _ in drawing = false })
        }
        .aspectRatio(1, contentMode: .fit)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
        .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Gallery.quiet.opacity(0.25), lineWidth: 1) }
        .overlay(alignment: .topLeading) {
            if !strokes.isEmpty {
                Button { strokes.removeLast() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 28, height: 28) }
                    .buttonStyle(.glass).padding(10)
                    .accessibilityLabel("ביטול הקו האחרון")
            }
        }
        // The finger and the line must agree, whichever way the text runs.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("משטח ציור")
    }
}

struct Sketch: View {
    var strokes: [[CGPoint]]
    var width: CGFloat

    var body: some View {
        Canvas { context, size in
            for stroke in strokes {
                guard let first = stroke.first else { continue }
                var path = Path()
                path.move(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
                if stroke.count == 1 { path.addLine(to: CGPoint(x: first.x * size.width + 0.5, y: first.y * size.height)) }
                for point in stroke.dropFirst() { path.addLine(to: CGPoint(x: point.x * size.width, y: point.y * size.height)) }
                context.stroke(path, with: .color(Gallery.ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}
