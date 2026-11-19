import SwiftUI

struct RootView: View {
    @StateObject private var library = Library()
    @State private var tab = Stagehand.screen == "settings" ? 1 : 0
    @State private var opened = Stagehand.skipCurtain

    var body: some View {
        ZStack {
            TabView(selection: $tab) {
                Tab("היום", systemImage: "sparkles", value: 0) {
                    HomeView(opened: opened)
                }
                Tab("הגדרות", systemImage: "gearshape.fill", value: 1) {
                    SettingsView()
                }
            }
            .environmentObject(library)
            .tint(Palette.glow)

            if !opened {
                Curtain { opened = true }
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .animation(.easeOut(duration: 0.35), value: opened)
        .preferredColorScheme(.dark)
    }
}
