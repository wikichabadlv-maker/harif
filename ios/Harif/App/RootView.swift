import SwiftUI

struct RootView: View {
    @StateObject private var library = Library()

    var body: some View {
        TabView {
            Tab("היום", systemImage: "sun.max.fill") {
                HomeView()
            }
            Tab("הגדרות", systemImage: "gearshape.fill") {
                SettingsView()
            }
        }
        .environmentObject(library)
        .tint(Palette.night[1])
    }
}
