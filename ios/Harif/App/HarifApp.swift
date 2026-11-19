import SwiftUI

@main
struct HarifApp: App {
    var body: some Scene {
        WindowGroup {
            TrialView()
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}
