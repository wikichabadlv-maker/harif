import Foundation

/// Launch options used when the build machine photographs the app:
/// `-screen session -stage 1 -turned YES` opens straight onto that view.
enum Stagehand {
    static var screen: String { UserDefaults.standard.string(forKey: "screen") ?? "" }
    static var stage: Int { UserDefaults.standard.integer(forKey: "stage") }
    static var turned: Bool { UserDefaults.standard.bool(forKey: "turned") }
}
