import SwiftUI

struct RootView: View {
    @StateObject private var library = Library()
    @State private var tab = Stagehand.screen == "settings" ? 1 : 0

    var body: some View {
        TabView(selection: $tab) {
            Tab("היום", systemImage: "sun.max.fill", value: 0) {
                HomeView()
            }
            Tab("הגדרות", systemImage: "gearshape.fill", value: 1) {
                SettingsView()
            }
        }
        .environmentObject(library)
        .tint(Palette.night[1])
    }
}
