import Lottie
import SwiftUI

/// A drawn animation from the bundle (`lottie-<name>.json`), played once.
/// With reduced motion it stands on its last drawing. The files are from
/// LottieFiles under the Lottie Simple License: "Using key to Unlock" by
/// Hoa Linh Mai, "Trophy" by Mahendra, "Confetti" by Tạ Sơn Quỳnh.
struct Drawn: View {
    enum Name: String { case unlock, trophy, confetti }

    var name: Name
    var fills = false
    /// Where to stop, 0 to 1: some of the drawings leave the stage at their end.
    var until: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var round = 0

    static func exists(_ name: Name) -> Bool { Bundle.main.url(forResource: "lottie-\(name.rawValue)", withExtension: "json") != nil }

    var body: some View {
        Group {
            if still {
                LottieView(animation: .named("lottie-\(name.rawValue)")).currentProgress(until * 0.98).resizable()
            } else {
                LottieView(animation: .named("lottie-\(name.rawValue)"))
                    .playing(.fromProgress(0, toProgress: until, loopMode: .playOnce))
                    .resizable()
                    .id(round)
            }
        }
        .aspectRatio(contentMode: fills ? .fill : .fit)
        .onTapGesture {
            guard !fills else { return }
            Juice.tap()
            round += 1
        }
        .allowsHitTesting(!fills)
        .accessibilityHidden(true)
    }
}
