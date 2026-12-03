import SwiftUI

struct RootView: View {
    @StateObject private var mind = Mind()
    @State private var tab = ["games", "duel", "sprint", "builder", "quartet", "memory", "year", "rain", "letters"].contains(Stagehand.screen) ? "game" : (["game", "brain", "settings"].contains(Stagehand.screen) ? Stagehand.screen : "today")

    var body: some View {
        TabView(selection: $tab) {
            Tab("היום", systemImage: "sun.max.fill", value: "today") { TodayView() }
            Tab("משחקים", systemImage: "rectangle.stack.fill", value: "game") { GamesView() }
            Tab("המוח שלי", systemImage: "brain.head.profile", value: "brain") { BrainView() }
            Tab("הגדרות", systemImage: "gearshape.fill", value: "settings") { SettingsView() }
        }
        .environmentObject(mind)
        .tint(Gallery.accent)
    }
}
