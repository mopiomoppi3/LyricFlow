import SwiftUI

@main
struct LyricFlowApp: App {
    @StateObject private var player = PlayerController()
    @StateObject private var library = LibraryStore()
    @State private var pendingBackup: LyricFlowBackup?
    @State private var importMessage: String?

    init() {
        // Artwork is all AsyncImage over the shared
        // URLCache, whose default capacity evicts
        // thumbnails almost immediately in a long list;
        // every scroll back then refetched (and any
        // transient failure stuck as a grey box).
        URLCache.shared = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .onOpenURL { url in
                    // A backup file shared to the app
                    //:
                    // decode it and ask before replacing
                    // the current data, same as the
                    // Settings import.
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let data = try? Data(contentsOf: url)
                    // The copy iOS put in the app's Inbox
                    // contains login credentials; don't
                    // leave it lying around.
                    try? FileManager.default.removeItem(at: url)
                    if let data, let backup = BackupManager.decodeBackup(data) {
                        pendingBackup = backup
                    } else {
                        importMessage = "このファイルは読み込めませんでした。LyricFlowの書き出しファイルを選んでください。"
                    }
                }
                .confirmationDialog("現在のデータを置き換えますか？",
                                    isPresented: Binding(get: { pendingBackup != nil },
                                                         set: { if !$0 { pendingBackup = nil } }),
                                    titleVisibility: .visible) {
                    Button("置き換える", role: .destructive) {
                        if let backup = pendingBackup {
                            BackupManager.apply(backup, library: library)
                            importMessage = "読み込みが完了しました。反映されない設定がある場合は、アプリを再起動してください。"
                        }
                        pendingBackup = nil
                    }
                    Button("キャンセル", role: .cancel) { pendingBackup = nil }
                } message: {
                    Text("ライブラリ、設定、YouTubeログインがファイルの内容に置き換わります。")
                }
                .alert("データ", isPresented: Binding(get: { importMessage != nil },
                                                     set: { if !$0 { importMessage = nil } })) {
                    Button("OK", role: .cancel) { importMessage = nil }
                } message: {
                    Text(importMessage ?? "")
                }
                .task {
                    // Refresh the account name/avatar
                    // on every launch: the one fetch
                    // right after login can fail, and
                    // without a retry the tab icons
                    // stay on the grey default forever
                    await InnertubeClient.shared.fetchYouTubeAccount()
                }
        }

        // The auxiliary Window scene does not exist
        // on iOS (only Mac Catalyst / macOS), so the
        // standalone mini player window is compiled
        // in for Catalyst only. The iOS build keeps
        // just the main WindowGroup.
        #if targetEnvironment(macCatalyst)
        Window("ミニプレイヤー", id: "mini-player") {
            StandaloneMiniPlayerView()
                .environmentObject(player)
                .environmentObject(library)
        }
        .defaultSize(width: 320, height: 440)
        .windowResizability(.contentSize)
        #endif
    }
}
