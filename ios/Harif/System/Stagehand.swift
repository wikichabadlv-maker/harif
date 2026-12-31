import Foundation

/// Launch options used when the build machine photographs the app:
/// `-screen session -stage 1 -turned YES` opens straight onto that view, and
/// `-demo YES` plays a card by itself so its motion can be filmed.
enum Stagehand {
    static var screen: String { UserDefaults.standard.string(forKey: "screen") ?? "" }
    static var stage: Int { UserDefaults.standard.integer(forKey: "stage") }
    /// One of the two courses is being photographed.
    static var course: Bool { ["ux", "studio"].contains(screen) }
    static var turned: Bool { UserDefaults.standard.bool(forKey: "turned") }
    static var demo: Bool { UserDefaults.standard.bool(forKey: "demo") }
    static var skipCurtain: Bool { UserDefaults.standard.bool(forKey: "nocurtain") }
}
