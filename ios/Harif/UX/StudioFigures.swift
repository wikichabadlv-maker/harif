import SwiftUI

/// The living figures of the product design course. Each one is a small
/// thing of paper that answers the finger.
struct StudioFigure: View {
    var name: String
    var rows: Rows
    var seen: Bool

    var body: some View {
        switch name {
        case "states": StatesFigure()
        case "squint": SquintFigure()
        case "interrupt": InterruptFigure()
        case "slots": SlotsFigure()
        case "strike": StrikeFigure(rows: rows)
        case "zoom": ZoomFigure()
        case "box": BoxFigure()
        case "rtl": DirectionFigure()
        case "groups": GroupsFigure()
        case "center": CentreFigure()
        case "stretch": StretchFigure()
        case "photo": PhotoFigure()
        case "gestalt": GestaltFigure()
        case "ground": GroundFigure()
        case "back": BackFigure()
        case "secret": SecretFigure()
        case "sorted": SortedFigure()
        case "steal": StealFigure()
        case "nest": NestFigure()
        case "door": DoorFigure()
        case "hick": FindFigure()
        case "fitts": ReachFigure()
        default: EmptyView()
        }
    }
}

private struct LabDone: EnvironmentKey { static let defaultValue: @MainActor () -> Void = {} }
extension EnvironmentValues {
    /// Called by a figure that stands as an exercise, once it was really tried.
    var labDone: @MainActor () -> Void {
        get { self[LabDone.self] }
        set { self[LabDone.self] = newValue }
    }
}

/// A figure that comes before the words: first it is felt.
struct LabStep: View {
    var step: Chapter.Step
    var next: () -> Void
    @State private var tried = Stagehand.demo

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(step.title ?? "").font(Gallery.serif(34)).fixedSize(horizontal: false, vertical: true)
                    Text(step.text ?? "").font(.title3.weight(.medium)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                    Figure(part: Chapter.Part(k: .fig, h: "", t: "", f: step.lab, d: [])).padding(.horizontal, -6)
                        .environment(\.labDone) { withAnimation(Gallery.land) { tried = true } }
                }
                .padding(20)
            }
            CourseButton(title: tried ? "הלאה" : "נסה קודם", enabled: tried, action: next)
        }
    }
}

// MARK: Shared paper

/// A sheet of thick paper that floats a little over the figure.
private struct Sheet<Content: View>: View {
    var width: CGFloat? = nil
    @ViewBuilder var content: Content

    var body: some View {
        content
            .foregroundStyle(Juice.ink)
            .padding(18)
            .frame(maxWidth: width ?? .infinity, alignment: .leading)
            .background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.28), radius: 12, y: 8)
    }
}

private struct Pull: View {
    var name: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var shown: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(.subheadline.weight(.heavy))
                Spacer()
                Text(shown).font(.subheadline.weight(.heavy).monospacedDigit()).contentTransition(.numericText())
            }
            Slider(value: $value, in: range).tint(Gallery.ochre).accessibilityLabel(name).accessibilityValue(shown)
        }
    }
}

private struct Pair: View {
    var names: [String]
    @Binding var chosen: Int
    var changed: (Int) -> Void = { _ in }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(names.indices, id: \.self) { index in
                Button { Juice.tap(); withAnimation(Gallery.land) { chosen = index }; changed(index) } label: {
                    Text(names[index]).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
                        .foregroundStyle(chosen == index ? Juice.ink : .white).padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen == index ? Gallery.ochre : Color.white.opacity(0.18), in: .capsule)
                }
                .buttonStyle(Press()).accessibilityAddTraits(chosen == index ? .isSelected : [])
            }
        }
    }
}

// MARK: States

/// He is the system. The same press waits for an answer, and he gives it.
private struct StatesFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var answer = -1
    @State private var pressed = false
    @State private var met: Set<Int> = []
    @State private var spin = false

    private let words = ["בודקים אם נשאר מקום", "נרשמת לסדנה", "המקום האחרון נתפס"]
    private var state: Int { !pressed ? -1 : (answer < 0 ? 0 : answer) }

    var body: some View {
        VStack(spacing: 16) {
            Sheet(width: 270) {
                VStack(spacing: 12) {
                    Text("סדנת קדרות").font(.title3.weight(.heavy)).frame(maxWidth: .infinity, alignment: .leading)
                    Text("יום ד׳ 18:30, נשאר מקום אחד").font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        switch state {
                        case 0:
                            HStack(spacing: 10) {
                                Image(systemName: "circle.dotted").rotationEffect(.degrees(spin ? 360 : 0))
                                Text(words[0])
                            }
                        case 1: Label(words[1], systemImage: "checkmark.circle.fill")
                        case 2: VStack(spacing: 2) { Text(words[2]); Text("יש מקום ביום ה׳").font(.caption.weight(.medium)) }
                        case 3: Text(" ")
                        default: Text("הרשמה")
                        }
                    }
                    .font(.headline).foregroundStyle(state == 0 ? Juice.ink : .white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background([-1: Gallery.teal, 0: Gallery.ochre, 1: Gallery.green, 2: Gallery.red, 3: Color.gray.opacity(0.35)][state] ?? Gallery.teal, in: .rect(cornerRadius: state <= 0 ? 28 : 16))
                    .id(state).transition(still ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                    .onTapGesture { press() }
                    .accessibilityAddTraits(.isButton)
                }
            }
            if pressed, answer < 0 {
                HStack(spacing: 8) {
                    FigureButton(title: "יש מקום", symbol: "checkmark") { decide(1) }
                    FigureButton(title: "נתפס", symbol: "xmark") { decide(2) }
                    FigureButton(title: "לשתוק") { decide(3) }
                }
                .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            } else {
                FigureButton(title: pressed ? "שוב, אחרת" : "מישהי לוחצת על הרשמה", symbol: pressed ? "arrow.counterclockwise" : "hand.tap.fill") { pressed ? reset() : press() }
            }
            FigureText(text: line, lines: 3)
        }
        .onAppear { if Stagehand.demo { pressed = true; answer = 2 } }
    }

    private var line: String {
        switch state {
        case 0: "היא לחצה, ורק אתה יודע אם נשאר מקום. מה יופיע אצלה?"
        case 1: "עכשיו מותר לברך. ההודעה הופיעה אחרי שהמערכת ידעה."
        case 2: "אותה לחיצה בדיוק, וסוף אחר. היא יודעת מה קרה ולאן אפשר ללכת."
        case 3: "שתקת. היא לא יודעת אם יש לה מקום, ותלחץ שוב. גם זו החלטה של מעצב."
        default: met.count >= 3 ? "ראית את שלושת הסופים. כרזה לא הייתה מסתבכת כך." : "בכרזה הסיפור היה נגמר כאן."
        }
    }

    private func press() {
        guard !pressed else { return }
        Juice.tap(.medium); Sound.play(.jump)
        withAnimation(still ? nil : Gallery.land) { pressed = true }
        // The loop starts apart from the layout, so the layout does not loop with it.
        guard !still else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) { spin = true }
        }
    }

    private func decide(_ index: Int) {
        Sound.play(index == 1 ? .cheer : index == 2 ? .tock : .creak)
        withAnimation(still ? nil : Gallery.land) { answer = index; _ = met.insert(index) }
    }

    private func reset() { withAnimation(still ? nil : Gallery.land) { pressed = false; answer = -1; spin = false } }
}

// MARK: Squint

/// The title, the size and the gaps are tuned, and then the eyes are half closed.
private struct SquintFigure: View {
    @State private var size = 17.0
    @State private var order = 0.0
    @State private var blur = 0.0

    private var clear: Bool { size > 27 && order > 0.7 }

    var body: some View {
        VStack(spacing: 16) {
            Sheet(width: 290) {
                VStack(alignment: .leading, spacing: 6 + 4 * order) {
                    Text("ציור לילדים").font(.system(size: size, weight: size > 22 ? .black : .regular)).lineLimit(1).minimumScaleFactor(0.6)
                    Text("יום ד׳ 17:00").font(.system(size: 17)).padding(.leading, 70 * (1 - order))
                    Text("המרכז ברחוב האורן").font(.system(size: 17)).padding(.leading, 26 * (1 - order)).padding(.bottom, 16 * order)
                    Text("הרשמה").font(.system(size: 17, weight: .bold)).foregroundStyle(order > 0.5 ? .white : Juice.ink)
                        .frame(maxWidth: order > 0.5 ? .infinity : nil, minHeight: 44).padding(.horizontal, order > 0.5 ? 0 : 4)
                        .background(Gallery.teal.opacity(order > 0.5 ? 1 : 0), in: .capsule)
                }
                .frame(height: 210, alignment: .top)
            }
            .blur(radius: blur * 9)
            Pull(name: "גודל השם", value: $size, range: 15...36, shown: "\(Int(size))")
            Pull(name: "יישור ורווח", value: $order, range: 0...1, shown: order > 0.7 ? "מסודר" : "מפוזר")
            Pull(name: "לכווץ עיניים", value: $blur, range: 0...1, shown: "\(Int(blur * 100))%")
            FigureText(text: blur < 0.45 ? "סדר קודם, ואז כווץ עיניים." : clear ? "גם מטושטש רואים: שם, פרטים, פעולה. זה הסדר שהיא תקבל בחצי שנייה." : "הכול אותו כתם אפור. אין מאיפה להתחיל.", lines: 2)
        }
        .animation(Gallery.snap, value: order > 0.5)
        .onAppear { if Stagehand.demo { size = 32; order = 1; blur = 0.5 } }
    }
}

// MARK: Interrupt

/// A booking that is cut by a call at the worst moment.
private struct InterruptFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var keeps = 0
    @State private var day: Int?
    @State private var hour: Int?
    @State private var ringing = false
    @State private var called = false
    @State private var shake = false

    private let days = ["ד׳", "ה׳", "ו׳"], hours = ["17:00", "19:00", "21:00"]

    var body: some View {
        VStack(spacing: 14) {
            Pair(names: ["מסך ששוכח", "מסך שזוכר"], chosen: $keeps) { _ in reset() }
            ZStack {
                Sheet {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("חדר חזרות").font(.title3.weight(.heavy))
                        line(days, $day)
                        line(hours, $hour)
                        Text(called ? (keeps == 1 ? "שמרנו לך את מה שבחרת" : "בחר יום ושעה") : " ").font(.footnote.weight(.semibold)).foregroundStyle(keeps == 1 ? Gallery.green : Juice.ink.opacity(0.6))
                    }
                }
                .blur(radius: ringing ? 5 : 0)
                if ringing {
                    VStack(spacing: 14) {
                        Image(systemName: "phone.fill").font(.largeTitle).foregroundStyle(.white).frame(width: 78, height: 78).background(Gallery.green, in: .circle)
                            .rotationEffect(.degrees(shake ? 12 : -12))
                            .background { ForEach(0..<3, id: \.self) { ring in Circle().stroke(.white.opacity(0.5), lineWidth: 2).scaleEffect(shake ? 1.3 + Double(ring) * 0.4 : 1).opacity(shake ? 0.1 : 0.7) } }
                        Text("המתופף מתקשר").font(.headline).foregroundStyle(.white)
                        FigureButton(title: "לדבר שלוש דקות", symbol: "phone.down.fill") { hang() }
                    }
                    .padding(20).background(.black.opacity(0.62), in: .rect(cornerRadius: 26))
                    .transition(still ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .frame(minHeight: 236)
            FigureText(text: text, lines: 3)
        }
        .onAppear { if Stagehand.demo { day = 1; hour = 1; ringing = true } }
    }

    private var text: String {
        if ringing { return "בדיוק עכשיו." }
        guard called else { return "בחר יום, ואז שעה." }
        if keeps == 1 { return "חזרת, והכול במקום. השיחה עלתה לך שלוש דקות ולא התחלה מחדש. נסה גם את המסך ששוכח." }
        return day == nil ? "חזרת, והבחירה איננה. זוכר מה בחרת? לא קרתה שום תקלה. עכשיו נסה את המסך שזוכר." : "ומתחילים מהתחלה."
    }

    private func line(_ names: [String], _ value: Binding<Int?>) -> some View {
        HStack(spacing: 8) {
            ForEach(names.indices, id: \.self) { index in
                Button { pick(value, index) } label: {
                    Text(names[index]).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(value.wrappedValue == index ? .white : Juice.ink)
                        .background(value.wrappedValue == index ? Gallery.teal : Color.black.opacity(0.07), in: .rect(cornerRadius: 14))
                }
                .buttonStyle(Press())
            }
        }
    }

    private func pick(_ value: Binding<Int?>, _ index: Int) {
        Juice.tap()
        withAnimation(Gallery.snap) { value.wrappedValue = index }
        guard day != nil, hour != nil, !called else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(420))
            Juice.failure(); Sound.play(.beads)
            withAnimation(still ? nil : Gallery.land) { ringing = true }
            guard !still else { return }
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true)) { shake = true }
        }
    }

    private func hang() {
        withAnimation(still ? nil : Gallery.land) {
            ringing = false; called = true; shake = false
            if keeps == 0 { day = nil; hour = nil }
        }
        Sound.play(keeps == 1 ? .power : .crash)
    }

    private func reset() { withAnimation(Gallery.land) { day = nil; hour = nil; ringing = false; called = false; shake = false } }
}

// MARK: Slots

/// One need, three ways to it, and a counter of touches.
private struct SlotsFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var way = 0
    @State private var taps = [0, 0, 0]
    @State private var won: Set<Int> = []
    @State private var day = 0
    @State private var evening = false
    @State private var no = 0.0

    private let days = ["א׳", "ב׳", "ג׳", "ד׳"]
    private let hours = [["08:00", "10:00"], ["09:00", "12:00"], ["07:00", "18:30"], ["11:00", "20:00"]]

    var body: some View {
        VStack(spacing: 14) {
            Pair(names: ["הכול גלוי", "מסנן", "הצעה"], chosen: $way) { _ in evening = false; day = 0 }
            Sheet {
                Group {
                    if way == 0 {
                        HStack(alignment: .top, spacing: 8) {
                            ForEach(days.indices, id: \.self) { d in
                                VStack(spacing: 8) { Text(days[d]).font(.caption.weight(.heavy)); ForEach(hours[d], id: \.self) { cell($0) } }.frame(maxWidth: .infinity)
                            }
                        }
                    } else if way == 1 {
                        VStack(alignment: .leading, spacing: 12) {
                            Button { count(); withAnimation(Gallery.land) { evening.toggle() } } label: {
                                Label("אחרי 17:00", systemImage: evening ? "checkmark.circle.fill" : "circle").font(.subheadline.weight(.bold)).padding(.horizontal, 14).frame(minHeight: 44)
                                    .background(evening ? Gallery.ochre : .black.opacity(0.07), in: .capsule)
                            }
                            .buttonStyle(Press())
                            HStack(spacing: 8) {
                                ForEach(evening ? ["18:30", "20:00"] : ["07:00", "08:00", "09:00"], id: \.self) { cell($0) }
                                if !evening { Text("ועוד 5").font(.caption.weight(.bold)).opacity(0.55) }
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("הכי קרוב אחרי העבודה").font(.footnote.weight(.bold)).opacity(0.65)
                            cell("18:30", big: true)
                            Text("כי בחרת בערב גם בשבוע שעבר").font(.caption)
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
                .modifier(Shake(turns: no))
            }
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { index in
                    VStack(spacing: 2) {
                        Text("\(taps[index])").font(Gallery.display(30)).contentTransition(.numericText())
                        Image(systemName: won.contains(index) ? "checkmark.circle.fill" : "hand.tap.fill").font(.footnote)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 6).background(.white.opacity(index == way ? 0.25 : 0.1), in: .rect(cornerRadius: 14))
                }
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("נגיעות: \(taps[0]), \(taps[1]), \(taps[2])")
            FigureText(text: won.count == 3 ? "שלוש דרכים, ואותו צורך. ההצעה הייתה הכי קצרה, ורק היא הניחה משהו עליך." : ["חפש בעין שעה אחרי 17:00 והקש עליה.", "קודם הדלק את המסנן.", "המערכת כבר בחרה. האם ברור למה?"][way], lines: 2)
        }
        .onAppear { if Stagehand.demo { taps = [1, 2, 1]; won = [0, 1, 2] } }
    }

    private func cell(_ hour: String, big: Bool = false) -> some View {
        Button { touch(hour) } label: {
            Text(hour).font((big ? Font.title2 : .footnote).weight(.bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(big ? .white : Juice.ink)
                .frame(maxWidth: .infinity, minHeight: big ? 56 : 44)
                .background(big ? Gallery.teal : Color.black.opacity(0.07), in: .rect(cornerRadius: 12))
        }
        .buttonStyle(Press())
    }

    private func count() { Juice.tap(); withAnimation(Gallery.snap) { taps[way] += 1 } }

    private func touch(_ hour: String) {
        count()
        if ["18:30", "20:00"].contains(hour) { Sound.play(.coin); Juice.success(); withAnimation(Gallery.land) { _ = won.insert(way) } }
        else if !still { withAnimation(.linear(duration: 0.35)) { no += 1 } }
    }
}

// MARK: Strike

/// Sentences on paper. What nobody saw is struck out with the finger.
private struct StrikeFigure: View {
    var rows: Rows
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var struck: Set<Int> = []
    @State private var last: Int?
    @State private var no = 0.0

    private var wrong: Set<Int> { Set(rows.indices.filter { rows[$0].at(1) == "1" }) }

    var body: some View {
        VStack(spacing: 14) {
            Sheet {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(rows.indices, id: \.self) { index in
                        Button { touch(index) } label: {
                            Text(rows[index].at(0)).font(.body.weight(.medium)).multilineTextAlignment(.leading)
                                .foregroundStyle(struck.contains(index) ? Juice.ink.opacity(0.4) : Juice.ink)
                                .padding(.vertical, 9).padding(.horizontal, 8)
                                .background(last == index && !struck.contains(index) ? Gallery.green.opacity(0.18) : .clear, in: .rect(cornerRadius: 10))
                                .overlay(alignment: .leading) {
                                    GeometryReader { box in
                                        Scribble().trim(from: 0, to: struck.contains(index) ? 1 : 0)
                                            .stroke(Gallery.red, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                                            .frame(width: box.size.width, height: 14).position(x: box.size.width / 2, y: box.size.height / 2)
                                    }
                                    .allowsHitTesting(false)
                                }
                        }
                        .buttonStyle(Press())
                        .modifier(Shake(turns: last == index ? no : 0))
                        .accessibilityValue(struck.contains(index) ? "נמחק" : "")
                    }
                }
            }
            FigureText(title: last.map { struck.contains($0) ? "נמחק" : "זה נשאר" } ?? "", text: struck == wrong && last != nil ? "\(rows[last ?? 0].at(2)) מה שנשאר על הדף אפשר להגן עליו." : last.map { rows[$0].at(2) } ?? "הקש על כל חלק שאי אפשר להצביע עליו.", lines: 3)
        }
        .onAppear { if Stagehand.demo { struck = wrong; last = wrong.max() } }
    }

    private func touch(_ index: Int) {
        if wrong.contains(index) {
            Juice.success(); Sound.play(struck.count + 1 == wrong.count ? .cheer : .slide)
            withAnimation(still ? nil : .easeOut(duration: 0.4)) { last = index; _ = struck.insert(index) }
        } else {
            Juice.tap()
            withAnimation(Gallery.snap) { last = index }
            if !still { withAnimation(.linear(duration: 0.3)) { no += 0.5 } }
        }
    }
}

private struct Scribble: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.maxX, y: rect.midY))
            for step in 1...12 {
                path.addLine(to: CGPoint(x: rect.maxX - rect.width * CGFloat(step) / 12, y: rect.midY + (step % 2 == 0 ? 3 : -3)))
            }
        }
    }
}

// MARK: Zoom and size

/// Two sliders that look alike for a moment: one moves him, one changes the thing.
private struct ZoomFigure: View {
    @State private var zoom = 1.0
    @State private var width = 160.0

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                MatGrid(gap: 26 * zoom).stroke(.white.opacity(0.22), lineWidth: 1)
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 12 * zoom).fill(Gallery.coral).frame(width: width * zoom, height: 72 * zoom)
                        .shadow(color: .black.opacity(0.3), radius: 8 * zoom, y: 6 * zoom)
                    Text("W \(Int(width))").font(.headline.monospacedDigit()).foregroundStyle(Juice.ink)
                        .padding(.horizontal, 12).padding(.vertical, 5).background(Gallery.ochre, in: .capsule)
                        .contentTransition(.numericText())
                }
            }
            .frame(maxWidth: .infinity).frame(height: 220).background(.black.opacity(0.2), in: .rect(cornerRadius: 20)).clipShape(.rect(cornerRadius: 20))
            Pull(name: "המרחק שלך (זום)", value: $zoom, range: 0.3...1.6, shown: "\(Int(zoom * 100))%")
            Pull(name: "רוחב המלבן", value: $width, range: 60...300, shown: "\(Int(width))")
            FigureText(text: zoom < 0.7 && width == 160 ? "הוא נראה קטן, ו־W לא זז. אתה התרחקת." : width != 160 ? "עכשיו המספר השתנה. זה כבר מלבן אחר." : "משוך קודם את הזום, והסתכל על המספר.", lines: 2)
        }
        .onAppear { if Stagehand.demo { zoom = 0.5 } }
    }
}

// MARK: Box and rubber band

private struct BoxFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var items = [0, 1, 2]
    private let tints = [Gallery.coral, Gallery.ochre, Color(hex: 0xD8E9E7)]

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                holder("Frame", "קופסה", fixed: true)
                holder("Group", "גומייה", fixed: false)
            }
            .frame(height: 250, alignment: .top)
            HStack(spacing: 10) {
                FigureButton(title: "להוציא", symbol: "arrow.up", on: !items.isEmpty) { change { items.removeFirst() } }
                FigureButton(title: "להחזיר", symbol: "arrow.down", on: items.count < 3) { change { items = Array((3 - items.count - 1)..<3) } }
            }
            FigureText(text: items.isEmpty ? "הקופסה ריקה ועדיין שם. לגומייה אין במה להיאחז, והיא נעלמה." : items.count < 3 ? "הגומייה התכווצה מעצמה. הקופסה נשארה בגודל שלה." : "אותם שלושה פריטים בשתיהן. הוצא אחד.", lines: 2)
        }
        .onAppear { if Stagehand.demo { items = [2] } }
    }

    private func holder(_ latin: String, _ name: String, fixed: Bool) -> some View {
        VStack(spacing: 8) {
            Text(name).font(.headline)
            Text(latin).font(.caption.weight(.semibold)).opacity(0.75)
            VStack(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    RoundedRectangle(cornerRadius: 10).fill(tints[item]).frame(height: 40)
                        .transition(still ? .opacity : .asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .offset(y: -80).combined(with: .opacity)))
                }
                if fixed { Spacer(minLength: 0) }
            }
            .padding(fixed ? 12 : 7)
            .frame(maxWidth: .infinity).frame(height: fixed ? 184 : nil)
            .background(fixed ? AnyShapeStyle(Color(hex: 0xFFFBF2)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 16))
            .overlay {
                if fixed || !items.isEmpty {
                    RoundedRectangle(cornerRadius: fixed ? 16 : 20).strokeBorder(fixed ? .white : Gallery.ochre, style: StrokeStyle(lineWidth: fixed ? 5 : 4, dash: fixed ? [] : [10, 5]))
                }
            }
        }
    }

    private func change(_ act: () -> Void) {
        Sound.play(.snap)
        withAnimation(still ? nil : .spring(response: 0.45, dampingFraction: 0.5)) { act() }
    }
}

// MARK: Direction

private struct DirectionFigure: View {
    @State private var align = 0
    @State private var way = 0

    var body: some View {
        VStack(spacing: 14) {
            Sheet {
                Text(verbatim: (way == 1 ? "\u{202B}" : "\u{202A}") + "סדנת DIY, ב־18:30!" + "\u{202C}")
                    .font(.title2.weight(.heavy))
                    .frame(maxWidth: .infinity, minHeight: 80, alignment: align == 1 ? .trailing : .leading)
                    .environment(\.layoutDirection, .leftToRight)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("יישור").font(.caption.weight(.heavy))
                Pair(names: ["לשמאל", "לימין"], chosen: $align)
                Text("כיוון קריאה").font(.caption.weight(.heavy)).padding(.top, 4)
                Pair(names: ["משמאל לימין", "מימין לשמאל"], chosen: $way)
            }
            FigureText(text: align == 1 && way == 0 ? "עומד בימין, ונקרא הפוך: סימן הקריאה בצד הלא נכון, והמילים התחלפו." : align == 0 && way == 1 ? "הסדר נכון, והשורה עומדת בצד השני." : align == 1 ? "שני המתגים במקום. עכשיו זו עברית." : "שני המתגים כבויים. הזז קודם רק את היישור.", lines: 2)
        }
        .onAppear { if Stagehand.demo { align = 1 } }
    }
}

// MARK: Groups

private struct EventLines: View {
    var name: String, time: String, place: String, tint: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.headline)
            Text(time).font(.subheadline)
            Text(place).font(.subheadline)
        }
    }
}

private struct GroupsFigure: View {
    @State private var gap = 4.0

    var body: some View {
        VStack(spacing: 14) {
            Sheet {
                VStack(alignment: .leading, spacing: 0) {
                    EventLines(name: "נגרות", time: "יום ב׳ 18:00", place: "הנגרייה", tint: Gallery.teal)
                    Color.clear.frame(height: gap)
                    EventLines(name: "יוגה", time: "יום ב׳ 19:00", place: "אולם הספורט", tint: Gallery.coral)
                }
                .overlay(alignment: .trailing) {
                    // The brackets the eye draws by itself.
                    VStack(spacing: gap) {
                        ForEach(0..<2, id: \.self) { _ in Bracket().stroke(Gallery.coral, style: StrokeStyle(lineWidth: 4, lineCap: .round)).frame(width: 14).opacity(gap > 18 ? 1 : 0) }
                    }
                }
                .frame(height: 210, alignment: .center)
            }
            Pull(name: "הרווח ביניהם", value: $gap, range: 4...56, shown: "\(Int(gap))")
            FigureText(text: gap < 12 ? "שש שורות. איפה נגמר האחד ומתחיל השני?" : gap < 20 ? "מתחיל להיפרד. העין עוד מהססת." : "שתי קבוצות, בלי קו ובלי מסגרת.", lines: 2)
        }
        .animation(Gallery.snap, value: gap > 18)
        .onAppear { if Stagehand.demo { gap = 38 } }
    }
}

private struct Bracket: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)); path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
    }
}

/// The hour slides from one event to the other, and the eye goes with it.
private struct StealFigure: View {
    @Environment(\.labDone) private var done
    @State private var shift = 0.0
    @State private var owner = 0

    var body: some View {
        VStack(spacing: 14) {
            Sheet {
                VStack(alignment: .leading, spacing: 0) {
                    Text("נגרות").font(.title3.weight(.heavy)).foregroundStyle(owner == 0 ? Gallery.teal : Juice.ink)
                    ZStack(alignment: .topLeading) {
                        Color.clear.frame(height: 110)
                        Label("18:00", systemImage: "clock.fill").font(.title3.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background((owner == 0 ? Gallery.teal : owner == 1 ? Gallery.ochre : Gallery.coral).opacity(0.3), in: .capsule)
                            .offset(y: 4 + shift * 66)
                    }
                    Text("יוגה").font(.title3.weight(.heavy)).foregroundStyle(owner == 2 ? Gallery.red : Juice.ink)
                    Text("אולם הספורט").font(.subheadline)
                }
            }
            Pull(name: "המקום של השעה", value: $shift, range: 0...1, shown: ["של נגרות", "של מי?", "של יוגה"][owner])
            FigureText(text: ["הנגרות ב־18:00. ברור.", "כאן העין מהססת. שום מילה לא השתנתה.", "עכשיו היוגה ב־18:00. לא כתבת שום דבר לא נכון, ומישהו יגיע עם מזרן לנגרייה."][owner], lines: 3)
        }
        .onChange(of: shift) {
            let now = shift < 0.38 ? 0 : shift < 0.62 ? 1 : 2
            if now != owner { Juice.tap(.medium); withAnimation(Gallery.snap) { owner = now }; if now == 2 { Sound.play(.snap); done() } }
        }
        .onAppear { if Stagehand.demo { shift = 0.95; owner = 2 } }
    }
}

// MARK: Nest

/// Two cards that look the same. Only one of them is of a piece.
private struct NestFigure: View {
    @Environment(\.labDone) private var done
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var move = [CGSize.zero, .zero]
    @State private var tried: Set<Int> = []

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 16) { card(0); card(1) }.frame(height: 210)
                .environment(\.layoutDirection, .leftToRight)
            FigureText(text: tried.count == 2 ? "בכרטיס אחד המילה באה עם הרקע. בשני היא נשארה באוויר, כי היא רק הייתה מונחת מעליו. בעין אי אפשר היה לדעת." : "גרור כל כפתור קצת הצידה ושחרר.", lines: 3)
        }
        .onAppear { if Stagehand.demo { move[1] = CGSize(width: -22, height: 52); tried = [0, 1] } }
    }

    private func card(_ index: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.4), style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0xFFFBF2)).frame(height: 62)
                    .shadow(color: .black.opacity(0.35), radius: move[index] == .zero ? 5 : 14, y: move[index] == .zero ? 3 : 12)
                    .offset(move[index])
                Text("הרשמה").font(.headline).foregroundStyle(index == 1 && move[1] != .zero ? .white : Juice.ink)
                    .offset(index == 0 ? move[0] : .zero)
            }
            .padding(10)
        }
        .contentShape(.rect)
        .gesture(DragGesture().onChanged { value in move[index] = value.translation }.onEnded { _ in
            Juice.tap(.medium); Sound.play(index == 0 ? .snap : .creak)
            withAnimation(Gallery.snap) { _ = tried.insert(index) }
            if tried.count == 2 { done() }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.4))
                withAnimation(still ? nil : Gallery.land) { move[index] = .zero }
            }
        })
        .accessibilityLabel(index == 0 ? "כפתור ראשון" : "כפתור שני")
        .accessibilityAction(named: "להזיז") { move[index] = CGSize(width: 0, height: 50); tried.insert(index); if tried.count == 2 { done() } }
    }
}

// MARK: Centre

private struct CentreFigure: View {
    @State private var height = 56.0
    @State private var fixed = true
    private let line = 24.0

    private var spare: Double { height - line }

    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 16).fill(Color(hex: 0xFFFBF2)).frame(height: height * 1.7)
                VStack(spacing: 0) {
                    stripe(fixed ? spare / 2 : 16)
                    Text("הרשמה").font(.system(size: 27, weight: .heavy)).foregroundStyle(Juice.ink).frame(height: line * 1.7)
                    stripe(fixed ? spare / 2 : spare - 16)
                }
            }
            .frame(height: 170, alignment: .top)
            Pull(name: "גובה הרקע", value: $height, range: 40...96, shown: "\(Int(height / 2) * 2)")
            FigureButton(title: fixed ? "ממורכז" : "לחשב מחדש", symbol: fixed ? "checkmark" : "equal", on: !fixed) { Sound.play(.snap); withAnimation(Gallery.land) { fixed = true } }
            FigureText(text: "(\(Int(height / 2) * 2) פחות 24) חלקי 2 הם \((Int(height / 2) * 2 - 24) / 2).".clear + (fixed ? " אותו רווח למעלה ולמטה." : " הרקע גדל כלפי מטה, והמילה נשארה למעלה."), lines: 2)
        }
        .onChange(of: height) { if fixed, !Stagehand.demo { withAnimation(Gallery.snap) { fixed = false } } }
        .onAppear { if Stagehand.demo { height = 80 } }
    }

    private func stripe(_ size: Double) -> some View {
        ZStack {
            Rectangle().fill(Gallery.coral.opacity(0.3))
            Text("\(Int(size.rounded()))").font(.caption.weight(.heavy).monospacedDigit()).foregroundStyle(Gallery.red).opacity(size > 7 ? 1 : 0)
        }
        .frame(width: 90, height: max(0, size * 1.7))
    }
}

// MARK: Stretch

/// Real words arrive. Either the letters shrink, or what is below makes room.
private struct StretchFigure: View {
    @State private var long = 0.0
    @State private var way = 0
    private let words = ["סטודיו כנרת", "האולם הגדול במרכז הקהילתי", "האולם הגדול במרכז הקהילתי, קומה שנייה", "האולם הגדול במרכז הקהילתי, קומה שנייה, כניסה מהחצר"]

    private var at: Int { min(3, Int((long * 3).rounded())) }

    var body: some View {
        VStack(spacing: 14) {
            Pair(names: ["להקטין אותיות", "לתת מקום"], chosen: $way)
            Sheet(width: 250) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("סדנת קדרות").font(.title2.weight(.heavy))
                    Text("יום ד׳ 18:30").font(.body)
                    Text(words[at]).font(.system(size: way == 0 ? [17, 15, 11, 8.5][at] : 17)).lineLimit(way == 0 ? 1 : nil)
                        .fixedSize(horizontal: way == 0 && at < 1, vertical: true)
                    Text("הרשמה").font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 46).background(Gallery.teal, in: .capsule).padding(.top, 12)
                }
            }
            .frame(height: 262, alignment: .top)
            Pull(name: "אורך הכתובת", value: $long, range: 0...1, shown: "\(words[at].count) אותיות")
            FigureText(text: way == 0 ? (at == 3 ? "הכול נכנס, ואף אחד לא יקרא את זה." : "כל עוד הכתובת קצרה, זה עובד.") : (at == 3 ? "הכרטיס גדל, והכתובת נשארה כתובת." : "מה שמתחת זז לפי הצורך."), lines: 2)
        }
        .animation(Gallery.land, value: at)
        .onAppear { if Stagehand.demo { long = 1; way = 1 } }
    }
}

// MARK: Photo

/// A live card and a picture of it. The picture does not know what happened since.
private struct PhotoFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var word = 0
    @State private var shot: Int?
    @State private var flash = false
    private let words = ["הרשמה", "שמירת מקום", "אני בא"]

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 18) {
                VStack(spacing: 8) { Text("הקובץ").font(.caption.weight(.heavy)); card(word) }
                VStack(spacing: 8) {
                    Text("PNG").font(.caption.weight(.heavy))
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.4), style: StrokeStyle(lineWidth: 2, dash: [6, 6])).frame(width: 132, height: 172)
                        if let shot {
                            card(shot).padding(8).padding(.bottom, 16).background(.white, in: .rect(cornerRadius: 6)).saturation(0.8)
                                .rotationEffect(.degrees(-5)).shadow(color: .black.opacity(0.4), radius: 10, y: 8)
                                .id(shot).transition(still ? .opacity : .asymmetric(insertion: .offset(x: 120, y: -40).combined(with: .scale(scale: 1.4)).combined(with: .opacity), removal: .opacity))
                        }
                    }
                }
            }
            .frame(height: 214)
            .overlay { Color.white.opacity(flash ? 0.9 : 0).allowsHitTesting(false).clipShape(.rect(cornerRadius: 18)) }
            HStack(spacing: 10) {
                FigureButton(title: "לצלם", symbol: "camera.fill") { snap() }
                FigureButton(title: "לשנות מילה", symbol: "pencil") { Sound.play(.slide); withAnimation(Gallery.land) { word = (word + 1) % 3 } }
            }
            FigureText(text: shot == nil ? "צלם את הכרטיס כמו שהוא עכשיו." : shot == word ? "הם אותו דבר, לרגע אחד. עכשיו שנה מילה." : "הקובץ המשיך הלאה. התמונה נשארה ברגע שבו צילמת, וזה מה שכנרת תדפיס.", lines: 3)
        }
        .onAppear { if Stagehand.demo { shot = 0; word = 1 } }
    }

    private func card(_ index: Int) -> some View {
        VStack(spacing: 10) {
            Circle().fill(Gallery.coral).frame(width: 46)
            Text("קדרות").font(.headline)
            Text(words[index]).font(.caption.weight(.heavy)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 32).background(Gallery.teal, in: .capsule).contentTransition(.opacity)
        }
        .foregroundStyle(Juice.ink).padding(12).frame(width: 116, height: 152).background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 12))
    }

    private func snap() {
        Sound.play(.snap); Juice.tap(.heavy)
        flash = !still
        withAnimation(.easeOut(duration: 0.5)) { flash = false }
        withAnimation(still ? nil : Gallery.land) { shot = word }
    }
}

// MARK: Gestalt

/// The same twelve dots. Only the rule that joins them changes.
private struct GestaltFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var rule = 0

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                ZStack {
                    if rule == 3 { RoundedRectangle(cornerRadius: 24).fill(.white.opacity(0.92)).frame(width: box.size.width * 0.44, height: 200).position(x: box.size.width * 0.27, y: 110).transition(.scale.combined(with: .opacity)) }
                    ForEach(0..<12, id: \.self) { index in
                        Circle().fill(tint(index)).frame(width: 34, height: 34).shadow(color: .black.opacity(0.25), radius: 4, y: 3)
                            .position(spot(index, box.size.width))
                            .animation(still ? nil : .spring(response: 0.6, dampingFraction: 0.65).delay(Double(index) * 0.025), value: rule)
                    }
                }
            }
            .frame(height: 220).environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
            HStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { index in
                    Button { Juice.tap(); Sound.play(.beads); withAnimation(still ? nil : Gallery.land) { rule = index } } label: {
                        Text(["כלום", "קרבה", "דמיון", "רקע"][index]).font(.subheadline.weight(.heavy)).foregroundStyle(rule == index ? Juice.ink : .white)
                            .frame(maxWidth: .infinity, minHeight: 44).background(rule == index ? Gallery.ochre : .white.opacity(0.18), in: .capsule)
                    }
                    .buttonStyle(Press()).accessibilityAddTraits(rule == index ? .isSelected : [])
                }
            }
            FigureText(text: ["שנים עשר עיגולים. כמה קבוצות אתה רואה?", "אותם עיגולים, קצת קרוב יותר לשכן. עכשיו אלה זוגות של עמודות.", "אף אחד לא זז. הצבע לבדו יצר שורות.", "חלק מהם עלו על משטח, והפכו לדבר אחד."][rule], lines: 2)
        }
        .onAppear { if Stagehand.demo { rule = 1 } }
    }

    private func spot(_ index: Int, _ width: CGFloat) -> CGPoint {
        let column = index % 4, row = index / 4
        let shares: [CGFloat] = rule == 1 ? [0.14, 0.28, 0.72, 0.86] : [0.14, 0.38, 0.62, 0.86]
        return CGPoint(x: width * (rule == 3 ? [0.16, 0.38, 0.66, 0.88][column] : shares[column]), y: 40 + CGFloat(row) * 70)
    }

    private func tint(_ index: Int) -> Color {
        if rule == 2 { return [Gallery.coral, .white, Gallery.ochre][index / 4] }
        return rule == 3 && index % 4 < 2 ? Gallery.teal : .white
    }
}

// MARK: Figure and ground

private struct GroundFigure: View {
    @State private var far = 0.0

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                VStack(spacing: 8) {
                    ForEach(0..<5, id: \.self) { row in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 8).fill([Gallery.coral, Gallery.ochre, Gallery.teal, Gallery.blue, Gallery.violet][row]).frame(width: 40, height: 40)
                            VStack(alignment: .leading, spacing: 5) { Capsule().fill(Juice.ink.opacity(0.7)).frame(width: 130, height: 8); Capsule().fill(Juice.ink.opacity(0.35)).frame(width: 90, height: 7) }
                            Spacer()
                        }
                    }
                }
                .padding(16).background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 20))
                .overlay { RoundedRectangle(cornerRadius: 20).fill(.black.opacity(far * 0.6)) }
                .scaleEffect(1 - far * 0.07).blur(radius: far * 2.5)
                VStack(spacing: 10) {
                    Text("לבטל את ההרשמה?").font(.headline)
                    HStack { Text("להשאיר").frame(maxWidth: .infinity, minHeight: 40).background(.black.opacity(0.08), in: .capsule); Text("לבטל").foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 40).background(Gallery.red, in: .capsule) }
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Juice.ink).padding(18).frame(width: 236).background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 20))
                .shadow(color: .black.opacity(far * 0.5), radius: 26 * far, y: 18 * far)
                .scaleEffect(0.96 + far * 0.08)
            }
            .frame(height: 280)
            Pull(name: "להרחיק את הרקע", value: $far, range: 0...1, shown: "\(Int(far * 100))%")
            FigureText(text: far < 0.4 ? "חלון על רשימה, והכול באותו מישור. מה כאן הדבר, ומה סתם סביבו?" : "הרקע יודע עכשיו שהוא רקע. נשאר דבר אחד לענות עליו.", lines: 2)
        }
        .onAppear { if Stagehand.demo { far = 0.9 } }
    }
}

// MARK: Door

/// A handle that says pull, on a door that only opens when pushed.
private struct DoorFigure: View {
    @Environment(\.labDone) private var done
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pulls = 0
    @State private var open = false
    @State private var plate = false
    @State private var rattle = 0.0
    @State private var lean = 0.0

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(LinearGradient(colors: [Color(hex: 0xFFE6A8), Gallery.ochre], startPoint: .top, endPoint: .bottom)).frame(width: 156, height: 256)
                    .overlay { Image(systemName: "sun.max.fill").font(.system(size: 54)).foregroundStyle(.white).scaleEffect(open ? 1 : 0.3).opacity(open ? 1 : 0) }
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: [Gallery.coral, Gallery.red], startPoint: .topLeading, endPoint: .bottomTrailing))
                    VStack(spacing: 14) { ForEach(0..<2, id: \.self) { _ in RoundedRectangle(cornerRadius: 6).strokeBorder(.black.opacity(0.14), lineWidth: 3) } }.padding(20)
                    Group {
                        if plate { RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0xE9E2D2)).frame(width: 38, height: 84) }
                        else { Capsule().strokeBorder(Color(hex: 0xF3EEE4), lineWidth: 8).frame(width: 26, height: 92) }
                    }
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 4).padding(.leading, 12)
                }
                .frame(width: 156, height: 256)
                .rotation3DEffect(.degrees(open ? -68 : lean), axis: (x: 0, y: 1, z: 0), anchor: .trailing, perspective: 0.55)
                .modifier(Shake(turns: rattle))
                RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: 0xFFFBF2), lineWidth: 12).frame(width: 180, height: 280)
            }
            .frame(height: 290).environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel(open ? "דלת פתוחה" : plate ? "דלת עם לוח חלק" : "דלת עם ידית משיכה")
            if open {
                HStack(spacing: 10) {
                    FigureButton(title: "שוב", symbol: "arrow.counterclockwise") { withAnimation(Gallery.land) { open = false; pulls = 0 } }
                    FigureButton(title: plate ? "עם ידית" : "להחליף ידית בלוח", symbol: "wrench.fill") { Sound.play(.build); withAnimation(Gallery.land) { open = false; plate.toggle(); pulls = 0 } }
                }
            } else {
                HStack(spacing: 10) {
                    FigureButton(title: "למשוך", symbol: "arrow.down.backward") { pull() }
                    FigureButton(title: "לדחוף", symbol: "arrow.up.forward") { push() }
                }
            }
            FigureText(text: line, lines: 3)
        }
        .onAppear { if Stagehand.demo { open = true; pulls = 1 } }
    }

    private var line: String {
        if open { return pulls > 0 ? "רק בדחיפה. הידית אמרה לך למשוך, והאמנת לה. זו לא טעות שלך." : plate ? "לוח חלק אין איך למשוך. נשארה רק האפשרות הנכונה, בלי אף מילה." : "דחפת מיד. רוב האנשים רואים ידית כזאת ומושכים." }
        return pulls == 0 ? "מה היד שלך רוצה לעשות?" : "היא לא זזה. ועוד רגע תחשוב שזה אתה."
    }

    private func pull() {
        Sound.play(.creak); Juice.failure()
        pulls += 1
        guard !still else { return }
        withAnimation(.easeOut(duration: 0.15)) { lean = 4 }
        withAnimation(.linear(duration: 0.4)) { rattle += 1 }
        withAnimation(.spring(duration: 0.4).delay(0.3)) { lean = 0 }
    }

    private func push() {
        Sound.play(.power); Juice.success()
        withAnimation(still ? .easeOut(duration: 0.2) : .spring(response: 0.7, dampingFraction: 0.6)) { open = true }
        done()
    }
}

// MARK: Back

private struct BackFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var kind = 0
    @State private var step = 0
    @State private var pick: Int?
    @State private var lost = false
    @State private var rounds = 0

    var body: some View {
        VStack(spacing: 14) {
            Pair(names: ["חזרה שמוחקת", "חזרה ששומרת"], chosen: $kind) { _ in step = 0; pick = nil; lost = false }
            Sheet {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 6) { ForEach(0..<2, id: \.self) { Capsule().fill($0 <= step ? Gallery.teal : .black.opacity(0.12)).frame(height: 6) } }
                    if step == 0 {
                        Text("באיזה יום?").font(.title3.weight(.heavy))
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { index in
                                Button { Juice.tap(); withAnimation(Gallery.snap) { pick = index; lost = false } } label: {
                                    Text(["ב׳", "ג׳", "ד׳"][index]).font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                                        .foregroundStyle(pick == index ? .white : Juice.ink).background(pick == index ? Gallery.teal : .black.opacity(0.07), in: .rect(cornerRadius: 14))
                                }
                                .buttonStyle(Press())
                            }
                        }
                        Button { go() } label: { Text("הלאה").font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 46).background(Gallery.teal.opacity(pick == nil ? 0.3 : 1), in: .capsule) }.buttonStyle(Press()).disabled(pick == nil)
                    } else {
                        Text("הפרטים שלך").font(.title3.weight(.heavy))
                        Text("רגע, זה היה יום ב׳ או ג׳?").font(.subheadline.italic()).opacity(0.7)
                        RoundedRectangle(cornerRadius: 12).strokeBorder(.black.opacity(0.2)).frame(height: 46)
                        Button { back() } label: { Label("חזרה", systemImage: "arrow.uturn.backward").font(.headline).foregroundStyle(Gallery.teal).frame(maxWidth: .infinity, minHeight: 46).overlay { Capsule().strokeBorder(Gallery.teal, lineWidth: 2) } }.buttonStyle(Press())
                    }
                }
                .id(step).transition(still ? .opacity : .asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
                .frame(minHeight: 206, alignment: .top)
            }
            .clipped()
            FigureText(text: lost ? "היום נמחק. באת לבדוק, ונענשת. בפעם הבאה כבר לא תבדוק." : step == 0 && rounds > 0 && kind == 1 && pick != nil ? "הנה היום, בדיוק כמו שהשארת אותו. ככה חזרה מתנהגת בראש שלך." : step == 1 ? "חזור לבדוק." : "בחר יום והמשך.", lines: 2)
        }
        .onAppear { if Stagehand.demo { lost = true; rounds = 1 } }
    }

    private func go() { Juice.tap(); Sound.play(.slide); withAnimation(still ? nil : Gallery.land) { step = 1 } }

    private func back() {
        rounds += 1
        withAnimation(still ? nil : Gallery.land) { step = 0; if kind == 0 { pick = nil; lost = true } }
        if kind == 0 { Juice.failure(); Sound.play(.crash) } else { Juice.success(); Sound.play(.coin) }
    }
}

// MARK: Secret

/// A card that can be pulled aside. How much it tells about it can be turned up.
private struct SecretFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var tells = 0
    @State private var pull = 0.0
    @State private var kept = false
    @State private var wave = false

    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 20).fill(Gallery.green).overlay(alignment: .leading) { Image(systemName: kept ? "heart.fill" : "heart").font(.title).foregroundStyle(.white).padding(.leading, 24).symbolEffect(.bounce, value: kept) }
                HStack(spacing: 14) {
                    if tells >= 1 { VStack(spacing: 4) { ForEach(0..<3, id: \.self) { _ in Capsule().fill(.black.opacity(0.3)).frame(width: 18, height: 3) } }.transition(.opacity) }
                    VStack(alignment: .leading) { Text("חוג צילום").font(.headline); Text("יום ה׳ 19:00").font(.footnote) }
                    Spacer()
                    if tells == 2 {
                        Button { keep() } label: { Text(kept ? "נשמר" : "לשמור").font(.subheadline.weight(.heavy)).foregroundStyle(.white).padding(.horizontal, 16).frame(minHeight: 44).background(Gallery.teal, in: .capsule) }.buttonStyle(Press()).transition(.scale.combined(with: .opacity))
                    }
                }
                .foregroundStyle(Juice.ink).padding(18).frame(height: 92).background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 20))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 5)
                .offset(x: -(pull + (wave ? 26 : 0)))
                .gesture(DragGesture(minimumDistance: 6).onChanged { pull = min(110, max(0, -$0.translation.width)) }.onEnded { _ in
                    if pull > 70 { keep() }
                    withAnimation(Gallery.land) { pull = 0 }
                })
            }
            .environment(\.layoutDirection, .rightToLeft)
            .frame(height: 92).clipShape(.rect(cornerRadius: 20))
            Pair(names: ["שותק", "רומז", "אומר"], chosen: $tells) { index in kept = false; if index == 1 { hint() } }
            FigureText(text: kept ? ["מצאת לבד! רוב האנשים לא היו מנסים.", "הרמז הספיק לך. מישהו אחר אולי יצטרך מילה.", "מילה ברורה. וגם מי שלא יכול לגרור מצליח."][tells] : ["אפשר לעשות משהו עם הכרטיס הזה. מה?", "פס אחיזה ותזוזה קטנה. עכשיו?", "גם רמז וגם כפתור."][tells], lines: 2)
        }
        .onAppear { if Stagehand.demo { tells = 2 } }
    }

    private func keep() { Juice.success(); Sound.play(.coin); withAnimation(Gallery.land) { kept = true } }

    private func hint() {
        guard !still else { return }
        withAnimation(.easeInOut(duration: 0.35).delay(0.3)) { wave = true }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.7)) { wave = false }
    }
}

// MARK: Finding in a list

private let clubs = ["אפייה", "בישול", "גינון", "דרמה", "הליכה", "ויטראז׳", "זמרה", "חלילית", "טאי צ׳י", "יוגה", "כדורסל", "לחימה", "מוזיקה", "נגרות", "סריגה", "עברית", "צילום", "קדרות"]
private let mixed = [13, 4, 9, 0, 16, 7, 2, 11, 17, 5, 14, 1, 10, 6, 15, 3, 12, 8]
private let mixedAgain = [6, 10, 1, 15, 8, 3, 12, 0, 5, 9, 17, 14, 2, 13, 4, 16, 7, 11]

/// The same eighteen names, once as they came and once in order, against the clock.
private struct FindFigure: View {
    @Environment(\.labDone) private var done
    @State private var round = -1
    @State private var start = Date.now
    @State private var times: [Double] = []
    @State private var no = 0.0

    private var list: [String] { round == 0 ? mixed.map { clubs[$0] } : clubs }

    var body: some View {
        VStack(spacing: 14) {
            if round == 0 || round == 1 {
                Text("איפה צילום?").font(.title3.weight(.heavy))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(list, id: \.self) { name in
                        Button { touch(name) } label: {
                            Text(name).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Juice.ink)
                                .frame(maxWidth: .infinity, minHeight: 44).background(Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 12))
                        }
                        .buttonStyle(Press())
                    }
                }
                .modifier(Shake(turns: no))
                .transition(.opacity)
            } else {
                HStack(alignment: .bottom, spacing: 26) {
                    ForEach(0..<2, id: \.self) { index in
                        VStack(spacing: 8) {
                            Text(times.indices.contains(index) ? times[index].formatted(.number.precision(.fractionLength(1))) : "?").font(Gallery.display(38))
                            RoundedRectangle(cornerRadius: 12).fill(index == 0 ? Gallery.coral : Gallery.ochre)
                                .frame(width: 84, height: times.indices.contains(index) ? min(150, 20 + times[index] * 24) : 14)
                            Text(index == 0 ? "מעורבב" : "לפי א״ב").font(.footnote.weight(.heavy))
                        }
                    }
                }
                .frame(minHeight: 230, alignment: .bottom)
                FigureButton(title: times.isEmpty ? "להתחיל" : times.count == 1 ? "ועכשיו מסודר" : "שוב", symbol: "stopwatch.fill") { begin() }
            }
            FigureText(text: line, lines: 3)
        }
        .onAppear { if Stagehand.demo { times = [4.2, 1.6] } }
    }

    private var line: String {
        guard times.count == 2, round < 0 || round == 2 else { return times.isEmpty ? "שמונה עשר חוגים, פעמיים. חפש את אותו שם." : "שניות. ועכשיו אותם שמות, מסודרים." }
        return times[1] < times[0] ? "אותם שמונה עשר שמות. בסיבוב הראשון סרקת אחד אחד. בשני קפצת לאות." : "הפעם הסדר לא עזר, אולי כי זכרת או שהיה לך מזל. נסה שוב."
    }

    private func begin() {
        if times.count == 2 { times = [] }
        withAnimation(Gallery.land) { round = times.count }
        start = .now
    }

    private func touch(_ name: String) {
        guard name == "צילום" else { Juice.tap(); withAnimation(.linear(duration: 0.3)) { no += 0.5 }; return }
        Juice.success(); Sound.play(.coin)
        withAnimation(Gallery.land) { times.append(Date.now.timeIntervalSince(start)); round = times.count == 2 ? 2 : -1 }
        if times.count == 2 { done() }
    }
}

private struct SortedFigure: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var tidy = 0

    private var list: [String] { tidy == 0 ? mixedAgain.map { clubs[$0] } : clubs }

    var body: some View {
        VStack(spacing: 14) {
            Pair(names: ["לפי תאריך הוספה", "לפי א״ב"], chosen: $tidy) { _ in Sound.play(.beads) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(list, id: \.self) { name in
                    Text(name).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Juice.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(name == "סריגה" ? Gallery.ochre : Color(hex: 0xFFFBF2), in: .rect(cornerRadius: 12))
                }
            }
            .animation(still ? nil : .spring(response: 0.7, dampingFraction: 0.75), value: tidy)
            FigureText(text: tidy == 0 ? "הצהוב הוא סריגה. נסה לחזות לאן הוא יעבור." : "ידעת מראש בערך איפה הוא יהיה. זו הוודאות שחוסכת זמן.", lines: 2)
        }
        .onAppear { if Stagehand.demo { tidy = 1 } }
    }
}

// MARK: Reach

/// Six targets, near and far, wide and narrow, and what each one cost.
private struct ReachFigure: View {
    @Environment(\.labDone) private var done
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var at = -1
    @State private var start = Date.now
    @State private var times: [Double] = []

    /// The width of the target, and how far up it stands from the thumb.
    private let targets: [(size: CGFloat, up: CGFloat, side: CGFloat)] = [(96, 0.3, 0.4), (30, 0.9, 0.82), (96, 0.85, 0.2), (30, 0.3, 0.7), (96, 0.35, 0.62), (30, 0.92, 0.14)]

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { box in
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(.black.opacity(0.2))
                    if targets.indices.contains(at) {
                        let target = targets[at]
                        Button { hit() } label: {
                            Circle().fill(Gallery.coral).overlay { Circle().strokeBorder(.white, lineWidth: 4) }
                                .frame(width: target.size, height: target.size).padding(4).contentShape(.circle)
                        }
                        .buttonStyle(Press()).accessibilityLabel("מטרה")
                        .position(x: box.size.width * target.side, y: max(24, box.size.height * (1 - target.up)))
                        .id(at).transition(still ? .opacity : .scale(scale: 0.2).combined(with: .opacity))
                    } else if times.count == targets.count {
                        chart(box.size)
                    }
                    if at != targets.count {
                        Button { if at < 0 || times.count == targets.count { begin() } } label: {
                            Text(at < 0 ? "הנח כאן אגודל ולחץ" : "חזור לכאן").font(.footnote.weight(.heavy)).foregroundStyle(Juice.ink).padding(.horizontal, 16).frame(minHeight: 44).background(Gallery.ochre, in: .capsule)
                        }
                        .buttonStyle(Press())
                        .position(x: box.size.width / 2, y: box.size.height - 28)
                    }
                }
            }
            .frame(height: 330).environment(\.layoutDirection, .leftToRight)
            if times.count == targets.count { FigureButton(title: "שוב", symbol: "arrow.counterclockwise") { withAnimation { times = []; at = -1 } } }
            FigureText(text: times.count == targets.count ? "הגדולות לקחו לך בממוצע \(mean(true)) שניות, והקטנות \(mean(false)). המרחק עלה גם הוא, ולכן מה שחשוב צריך להיות גדול וקרוב." : "אחרי כל פגיעה החזר את האגודל למטה.", lines: 3)
        }
        .onAppear { if Stagehand.demo { times = [0.42, 0.95, 0.6, 0.71, 0.44, 1.02]; at = targets.count } }
    }

    private func mean(_ large: Bool) -> String {
        let all = targets.indices.filter { (targets[$0].size > 50) == large }.map { times[$0] }
        return (all.reduce(0, +) / Double(max(1, all.count))).formatted(.number.precision(.fractionLength(2)))
    }

    private func chart(_ size: CGSize) -> some View {
        let order = targets.indices.sorted { times[$0] < times[$1] }
        let top = times.max() ?? 1
        return HStack(alignment: .bottom, spacing: 12) {
            ForEach(order, id: \.self) { index in
                VStack(spacing: 6) {
                    Text(times[index].formatted(.number.precision(.fractionLength(1)))).font(.caption.weight(.heavy))
                    Capsule().fill(targets[index].size > 50 ? Gallery.ochre : Gallery.coral).frame(width: 24, height: max(20, 170 * times[index] / top))
                    Circle().fill(.white).frame(width: targets[index].size > 50 ? 30 : 11, height: 30)
                    Image(systemName: targets[index].up > 0.6 ? "arrow.up" : "arrow.down").font(.caption.weight(.heavy))
                }
            }
        }
        .foregroundStyle(.white)
    }

    private func begin() { times = []; start = .now; withAnimation(Gallery.snap) { at = 0 } }

    private func hit() {
        Juice.tap(.medium); Sound.play(.tock)
        times.append(Date.now.timeIntervalSince(start)); start = .now
        withAnimation(still ? nil : Gallery.snap) { at += 1 }
        if at == targets.count { Sound.play(.cheer); done() }
    }
}
