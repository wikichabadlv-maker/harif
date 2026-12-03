import SwiftUI

struct RootView: View {
    @StateObject private var mind = Mind()
    @StateObject private var library = Library()

    var body: some View {
        TabView {
            Tab("היום", systemImage: "sun.max.fill") { TodayView() }
            Tab("כרוניקה", systemImage: "rectangle.stack.fill") { ChronicleView() }
            Tab("הגדרות", systemImage: "gearshape.fill") { SettingsView() }
        }
        .environmentObject(mind)
        .environmentObject(library)
        .tint(Gallery.accent)
    }
}
