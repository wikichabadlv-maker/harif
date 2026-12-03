import SwiftUI

struct RootView: View {
    @StateObject private var mind = Mind()
    @StateObject private var library = Library()
    @State private var tab = Stagehand.screen == "game" ? "game" : (Stagehand.screen == "settings" ? "settings" : "today")

    var body: some View {
        TabView(selection: $tab) {
            Tab("היום", systemImage: "sun.max.fill", value: "today") { TodayView() }
            Tab("כרוניקה", systemImage: "rectangle.stack.fill", value: "game") { ChronicleView() }
            Tab("הגדרות", systemImage: "gearshape.fill", value: "settings") { SettingsView() }
        }
        .environmentObject(mind)
        .environmentObject(library)
        .tint(Gallery.accent)
    }
}
