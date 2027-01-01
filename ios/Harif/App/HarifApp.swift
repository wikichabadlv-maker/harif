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
                .onOpenURL { url in
                    if url.pathExtension.lowercased() == OwnPage.ending { shelf.news = OwnPage.shared.arrive(url) } else if url.pathExtension.lowercased() == FaceShelf.ending { shelf.news = FaceShelf.shared.arrive(url) } else { shelf.arrive(url) }
                }
                .alert(shelf.news ?? "", isPresented: Binding(get: { shelf.news != nil }, set: { if !$0 { shelf.news = nil } })) { Button("מצוין") {} }
        }
    }
}
