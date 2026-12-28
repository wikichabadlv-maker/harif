import SwiftUI

/// The screen goes dark and only the words of a screen reader are left. Once
/// as many sites are built, and once as they should be. The task is the same.
struct BlindStep: View {
    var step: Chapter.Step
    var next: () -> Void

    @State private var round = 0
    @State private var place = -1
    @State private var moves = [0, 0]
    @State private var misses = [0, 0]
    @State private var verdict: Bool?
    @State private var over = false

    /// `t` is what a careless build says, `why` is what a careful one says.
    private var parts: [Chapter.Item] { step.items ?? [] }
    private var said: String {
        guard parts.indices.contains(place) else { return "התחלת הדף" }
        return round == 0 ? parts[place].t : (parts[place].why ?? parts[place].t)
    }

    var body: some View {
        if over { result } else { dark }
    }

    private var dark: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(round == 0 ? (step.title ?? "") : "אותו אתר, אחרי תיקון").font(Gallery.serif(28))
            Text(step.text ?? "").font(.callout).lineSpacing(3).foregroundStyle(.white.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 10) {
                Label("קורא המסך אומר", systemImage: "speaker.wave.2.fill").font(.footnote.weight(.bold)).foregroundStyle(.white.opacity(0.6))
                Text(said).font(Gallery.serif(32)).lineLimit(3).minimumScaleFactor(0.6)
                    .id("\(round)-\(place)").transition(.opacity)
            }
            .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
            if verdict == false {
                Text("לא זה. לחצת על משהו אחר, ורק עכשיו גילית.").font(.callout.weight(.semibold))
                    .foregroundStyle(Color(hex: 0xF0C04A)).transition(.opacity)
            }
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                key("הקודם", "arrow.right") { move(-1) }.disabled(place <= 0).opacity(place <= 0 ? 0.4 : 1)
                key("הבא", "arrow.left") { move(1) }.disabled(place >= parts.count - 1).opacity(place >= parts.count - 1 ? 0.4 : 1)
            }
            Button(action: press) {
                Text("ללחוץ כאן").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .foregroundStyle(.black).background(.white, in: .capsule)
            }
            .buttonStyle(.plain)
            .disabled(place < 0).opacity(place < 0 ? 0.4 : 1)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea(edges: .bottom))
        .onAppear {
            guard Stagehand.demo else { return }
            place = 2; moves[0] = 3
        }
    }

    private func key(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(.white.opacity(0.14), in: .capsule)
        }
        .buttonStyle(.plain)
    }

    private func move(_ by: Int) {
        Juice.tap()
        moves[round] += 1
        withAnimation(Gallery.snap) { place = min(parts.count - 1, max(0, place + by)); verdict = nil }
    }

    private func press() {
        guard parts.indices.contains(place) else { return }
        guard parts[place].b == 1 else {
            misses[round] += 1
            Juice.failure()
            withAnimation(Gallery.snap) { verdict = false }
            return
        }
        Juice.success()
        withAnimation(Gallery.land) {
            verdict = nil
            if round == 0 { round = 1; place = -1 } else { over = true }
        }
    }

    private var result: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("אותו אתר, שתי חוויות").font(Gallery.serif(30))
                    HStack(spacing: 12) {
                        tally("בלי תיאורים", 0)
                        tally("עם תיאורים", 1)
                    }
                    Text("שום דבר לא זז במסך. השתנו רק המילים שמאחורי התמונות והכפתורים. מי שרואה לא היה מרגיש בהבדל, ומי שלא רואה קיבל אתר אחר.")
                        .font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(parts.indices, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(parts[index].t).font(.footnote).foregroundStyle(Gallery.quiet).strikethrough()
                                Text(parts[index].why ?? "").font(.callout.weight(.semibold))
                            }
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Gallery.raised, in: .rect(cornerRadius: 22))
                }
                .padding(20)
            }
            CourseButton(action: next)
        }
    }

    private func tally(_ title: String, _ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.bold))
            Text("\(moves[index])").font(Gallery.serif(40)).monospacedDigit().foregroundStyle(index == 0 ? Gallery.red : Gallery.green)
            Text("צעדים, ו־\(misses[index]) לחיצות שגויות").font(.footnote).foregroundStyle(Gallery.quiet)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}

/// The same date, once typed and once picked, against his own clock. Then the
/// sum that would have told the answer before anyone touched the screen.
struct RaceStep: View {
    var step: Chapter.Step
    var next: () -> Void

    private enum Stage { case ready, typing, between, picking, done }
    @State private var stage = Stage.ready
    @State private var typed = ""
    @State private var opened = false
    @State private var began = Date()
    @State private var times = [0.0, 0.0]
    @State private var slips = 0

    private let goal = "14032027"

    var body: some View {
        VStack(spacing: 0) {
            switch stage {
            case .ready: gate(step.title ?? "", step.text ?? "", "להתחיל בהקלדה") { start(.typing) }
            case .typing: typing
            case .between: gate("\(clock(times[0])) שניות", "עכשיו אותו תאריך בדיוק, הפעם מלוח שנה.", "להתחיל בלוח") { start(.picking) }
            case .picking: picking
            case .done: done
            }
        }
        .onAppear {
            guard Stagehand.demo else { return }
            times = [6.8, 2.9]; stage = .done
        }
    }

    private func clock(_ time: Double) -> String { String(format: "%.1f", time) }

    private func start(_ to: Stage) {
        Juice.tap(.medium)
        began = Date()
        withAnimation(Gallery.land) { stage = to }
    }

    private func gate(_ title: String, _ text: String, _ button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text(title).font(Gallery.serif(34)).padding(.horizontal, 20)
            Text(text).font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 20)
            target.padding(.horizontal, 20)
            Spacer()
            CourseButton(title: button, action: action)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var target: some View {
        Text("14.03.2027").font(Gallery.serif(34)).monospacedDigit()
            .environment(\.layoutDirection, .leftToRight)
            .frame(maxWidth: .infinity).padding(.vertical, 18)
            .background(Gallery.raised, in: .rect(cornerRadius: 22))
            .accessibilityLabel("ארבעה עשר במרץ 2027")
    }

    private var typing: some View {
        VStack(spacing: 18) {
            target
            HStack(spacing: 6) {
                ForEach(0..<8, id: \.self) { index in
                    let digits = Array(typed)
                    Text(index < digits.count ? String(digits[index]) : " ").font(.title2.weight(.bold)).monospacedDigit()
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(Gallery.raised, in: .rect(cornerRadius: 12))
                        .padding(.trailing, index == 1 || index == 3 ? 8 : 0)
                }
            }
            .modifier(Shake(turns: CGFloat(slips)))
            Spacer(minLength: 0)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0"], id: \.self) { digit in
                    if digit.isEmpty { Color.clear.frame(height: 1) } else {
                        Button { type(digit) } label: {
                            Text(digit).font(.title.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Gallery.raised, in: .rect(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(20)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func type(_ digit: String) {
        guard stage == .typing, typed.count < goal.count else { return }
        guard goal.hasPrefix(typed + digit) else {
            Juice.failure()
            withAnimation(.linear(duration: 0.3)) { slips += 1 }
            return
        }
        Juice.tap()
        typed += digit
        guard typed == goal else { return }
        times[0] = Date().timeIntervalSince(began)
        Juice.success()
        withAnimation(Gallery.land) { stage = .between }
    }

    private var picking: some View {
        VStack(spacing: 18) {
            target
            if opened {
                VStack(spacing: 12) {
                    Text("מרץ 2027").font(.headline)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                        // March 2027 begins on a Monday, the second day of the week here.
                        ForEach(0..<32, id: \.self) { cell in
                            if cell == 0 { Color.clear.frame(height: 1) } else {
                                Button { pick(cell) } label: {
                                    Text("\(cell)").font(.body.weight(.semibold)).monospacedDigit()
                                        .frame(maxWidth: .infinity).frame(height: 44).contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(14).background(Gallery.raised, in: .rect(cornerRadius: 22))
                .modifier(Shake(turns: CGFloat(slips)))
                .transition(.scale(scale: 0.94, anchor: .top).combined(with: .opacity))
            } else {
                Button {
                    Juice.tap()
                    withAnimation(Gallery.snap) { opened = true }
                } label: {
                    Label("לבחור תאריך", systemImage: "calendar").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18)
                        .background(Gallery.raised, in: .rect(cornerRadius: 22))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
    }

    private func pick(_ day: Int) {
        guard stage == .picking else { return }
        guard day == 14 else {
            Juice.failure()
            withAnimation(.linear(duration: 0.3)) { slips += 1 }
            return
        }
        times[1] = Date().timeIntervalSince(began)
        Juice.success()
        withAnimation(Gallery.land) { stage = .done }
    }

    private var done: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(times[0] > times[1] ? "הלוח ניצח" : "ההקלדה ניצחה").font(Gallery.serif(34))
                    line("הקלדה", times[0], Gallery.red)
                    line("לוח שנה", times[1], Gallery.green)
                    ForEach(Array((step.items ?? []).enumerated()), id: \.offset) { _, item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.t).font(.headline)
                            Text(item.why ?? "").font(.callout).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(20)
            }
            CourseButton(action: next)
        }
    }

    private func line(_ title: String, _ time: Double, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline.weight(.bold))
                Spacer()
                Text("\(clock(time)) שנ׳").font(.subheadline.weight(.heavy)).monospacedDigit()
            }
            Capsule().fill(Gallery.quiet.opacity(0.2)).frame(height: 16)
                .overlay { Capsule().fill(tint).scaleEffect(x: max(0.03, time / max(times[0], times[1], 0.1)), anchor: .leading) }
                .clipShape(.capsule)
        }
        .accessibilityElement(children: .combine)
    }
}
