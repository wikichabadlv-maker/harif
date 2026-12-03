import SwiftUI

struct RootView: View {
    @StateObject private var mind = Mind()
    @State private var tab = ["game", "brain", "settings"].contains(Stagehand.screen) ? Stagehand.screen : "today"

    var body: some View {
        TabView(selection: $tab) {
            Tab("היום", systemImage: "sun.max.fill", value: "today") { TodayView() }
            Tab("כרוניקה", systemImage: "rectangle.stack.fill", value: "game") { ChronicleView() }
            Tab("המוח שלי", systemImage: "brain.head.profile", value: "brain") { BrainView() }
            Tab("הגדרות", systemImage: "gearshape.fill", value: "settings") { SettingsView() }
        }
        .environmentObject(mind)
        .tint(Gallery.accent)
    }
}
