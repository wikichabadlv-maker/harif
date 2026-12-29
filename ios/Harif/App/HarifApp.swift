import SwiftUI

@main
struct HarifApp: App {
    init() { Sound.settle() }
    @StateObject private var shelf = BookShelf.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he"))
                .onOpenURL { shelf.arrive($0) }
                .alert(shelf.news ?? "", isPresented: Binding(get: { shelf.news != nil }, set: { if !$0 { shelf.news = nil } })) { Button("מצוין") {} }
        }
    }
}
