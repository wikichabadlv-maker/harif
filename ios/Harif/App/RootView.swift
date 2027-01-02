import SwiftUI

struct RootView: View {
    @StateObject private var mind = Mind()
    @AppStorage("textSize") private var textSize = 0
    @State private var tab = ["games", "duel", "sprint", "builder", "quartet", "memory", "year", "rain", "letters", "blocks", "city", "runner"].contains(Stagehand.screen) ? "game" : (["game", "brain", "settings"].contains(Stagehand.screen) ? Stagehand.screen : (["library", "road", "speech", "ux", "studio", "book", "faces", "arena"].contains(Stagehand.screen) ? "library" : "today"))

    /// The reading size he chose, as a type size for everything that is read.
    private var reading: DynamicTypeSize { [.large, .xLarge, .xxLarge][min(max(textSize, 0), 2)] }

    var body: some View {
        TabView(selection: $tab) {
            Tab("היום", systemImage: "sun.max.fill", value: "today") { TodayView().dynamicTypeSize(reading) }
            Tab("ספרייה", systemImage: "books.vertical.fill", value: "library") { LibraryView().dynamicTypeSize(reading) }
            Tab("משחקים", systemImage: "rectangle.stack.fill", value: "game") { GamesView() }
            Tab("המוח שלי", systemImage: "brain.head.profile", value: "brain") { BrainView().dynamicTypeSize(reading) }
            Tab("הגדרות", systemImage: "gearshape.fill", value: "settings") { SettingsView() }
        }
        .environmentObject(mind)
        .tint(Gallery.accent)
        .onChange(of: tab) { Journal.shared.note("tab", tab) }
        .onAppear { Journal.shared.note("open", tab) }
    }
}
