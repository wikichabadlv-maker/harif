import SwiftUI

/// "My brain": what the app has learned about how he remembers. How many
/// memories are held and how firmly, whether the model's predictions come
/// true, how fast he answers, and what is coming up.
struct BrainView: View {
    @EnvironmentObject private var mind: Mind

    var body: some View {
        let studied = mind.studiedCount
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("המוח שלי").font(Gallery.display(60)).padding(.top, 30)

                HStack(spacing: 12) {
                    figure("\(studied)", "נלמדו")
                    figure("\(mind.lockedCount)", "מקובעים")
                    figure(studied == 0 ? "–" : "\(Int((mind.forecast() * 100).rounded()))%", "זכירה עכשיו")
                }

                InsightsCard()

                card("מה מחכה") {
                    row("עכשיו", "\(mind.due().count)")
                    row("עד מחר", "\(mind.dueWithin(days: 1))")
                    row("בשבוע הקרוב", "\(mind.dueWithin(days: 7))")
                }

                card("לפי תחום") {
                    ForEach(Atom.World.allCases, id: \.self) { world in
                        let progress = mind.progress(mind.atoms.filter { $0.world == world })
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(Gallery.name(of: world)).bold()
                                Spacer()
                                Text("\(Int(progress.studied * 100))% נלמדו").foregroundStyle(Gallery.quiet)
                            }
                            .font(.subheadline)
                            GeometryReader { box in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Gallery.quiet.opacity(0.2))
                                    Capsule().fill(Gallery.color(of: world).opacity(0.45))
                                        .frame(width: box.size.width * progress.studied)
                                    Capsule().fill(Gallery.color(of: world))
                                        .frame(width: box.size.width * progress.locked)
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }

                card("האם התחזית מתקיימת") {
                    let buckets = Personal.calibration(mind.log)
                    if buckets.isEmpty {
                        Text("אחרי כמה ימי לימוד יופיע כאן גרף: כמה ציפיתי שתזכור, מול כמה זכרת באמת. ככל שהעמודות קרובות יותר, התזמון מדויק יותר בשבילך.")
                            .font(.callout).foregroundStyle(Gallery.quiet)
                    } else {
                        HStack(alignment: .bottom, spacing: 6) {
                            ForEach(Array(buckets.enumerated()), id: \.offset) { _, bucket in
                                VStack(spacing: 4) {
                                    HStack(alignment: .bottom, spacing: 2) {
                                        Capsule().fill(Gallery.quiet.opacity(0.5))
                                            .frame(width: 8, height: max(4, 90 * bucket.predicted))
                                        Capsule().fill(Gallery.accent)
                                            .frame(width: 8, height: max(4, 90 * bucket.actual))
                                    }
                                    Text("\(Int(bucket.predicted * 100))").font(.caption2).foregroundStyle(Gallery.quiet)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: 112)
                        Text("אפור: מה שנחזה. צבע: מה שקרה. \(mind.personal.weights == nil ? "המודל האישי יכויל אחרי 1,000 תשובות; יש \(mind.log.count)." : "המודל כויל אישית.")")
                            .font(.caption).foregroundStyle(Gallery.quiet)
                    }
                }

                card("מהירות שליפה") {
                    let speeds = mind.personal.medianLatency.sorted { $0.key < $1.key }
                    if speeds.isEmpty {
                        Text("הזמן שלוקח לך לענות נמדד בשקט. תשובה מהירה מהרגיל נחשבת זיכרון חזק, ואיטית נחשבת זיכרון שצריך חיזוק מוקדם יותר.")
                            .font(.callout).foregroundStyle(Gallery.quiet)
                    } else {
                        ForEach(speeds, id: \.key) { probe, seconds in
                            row(name(of: probe), String(format: "%.1f שניות", seconds))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120)
        }
        .background(Gallery.paper)
        .foregroundStyle(Gallery.ink)
    }

    private func name(of probe: Probe) -> String {
        switch probe {
        case .recognize: "זיהוי"
        case .cloze: "השלמה"
        case .recall: "שליפה"
        case .place: "מיקום בזמן"
        case .explain: "הסבר"
        }
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Gallery.display(34)).minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(.caption).foregroundStyle(Gallery.quiet)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Gallery.raised, in: .rect(cornerRadius: 22))
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).bold()
        }
        .font(.subheadline)
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Gallery.serif(20))
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 26))
    }
}
