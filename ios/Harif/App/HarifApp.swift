import SwiftUI

@main
struct HarifApp: App {
    init() { Sound.settle() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he"))
        }
    }
}
