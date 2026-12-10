import SwiftUI

@main
struct LyricFlowApp: App {
    @StateObject private var player = PlayerController()
    @StateObject private var library = LibraryStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .task {
                    // Refresh the account name/avatar
                    // on every launch: the one fetch
                    // right after login can fail, and
                    // without a retry the tab icons
                    // stay on the grey default forever
                    // (the user's report, 2026-12-10).
                    await InnertubeClient.shared.fetchYouTubeAccount()
                }
        }
    }
}
