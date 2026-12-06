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
        }
    }
}
