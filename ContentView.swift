import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var player: PlayerController
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"

    var body: some View {
        TabView {
            NavigationStack {
                HomeView()
            }
            .tabItem {
                Label("ホーム", systemImage: "house")
            }

            NavigationStack {
                NewReleasesView()
            }
            .tabItem {
                Label("新着", systemImage: "sparkles")
            }

            NavigationStack {
                LibraryView()
            }
            .tabItem {
                Label("ライブラリ", systemImage: "rectangle.stack")
            }

            NavigationStack {
                SearchView()
            }
            .tabItem {
                Label("検索", systemImage: "magnifyingglass")
            }
        }
        .tint(AppSettings.accentColor(for: accentName))
        .safeAreaInset(edge: .bottom) {
            MiniPlayerView()
        }
        .fullScreenCover(isPresented: $player.isFullPlayerPresented) {
            PlayerView()
                .preferredColorScheme(.dark)
        }
        .preferredColorScheme(AppSettings.colorScheme(for: appearanceMode))
    }
}
