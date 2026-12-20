import SwiftUI

@main
struct LyricFlowApp: App {
    @StateObject private var player = PlayerController()
    @StateObject private var library = LibraryStore()
    @State private var pendingBackup: LyricFlowBackup?
    @State private var importMessage: String?
    @State private var availableUpdate: UpdateChecker.Release?
    @Environment(\.openURL) private var openURL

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
                    // Only file URLs are backup imports.
                    // SideStore/AltStore's Open button
                    // launches the app through the
                    // sidestore-<bundle-id>:// (or
                    // altstore-…) scheme they embed at
                    // resign time; treating that scheme
                    // URL as a backup file made every
                    // Open from SideStore show the
                    // "couldn't read this file" alert.
                    guard url.isFileURL else { return }
                    // A backup file shared to the app:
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
                // On a background view so it cannot clash
                // with the data alert above (SwiftUI only
                // honours one alert per view).
                .background {
                    Color.clear.alert("アップデートがあります",
                       isPresented: Binding(get: { availableUpdate != nil },
                                            set: { if !$0 { availableUpdate = nil } })) {
                    Button("アップデート") {
                        if let url = availableUpdate?.url { openURL(url) }
                        availableUpdate = nil
                    }
                    Button("あとで", role: .cancel) { availableUpdate = nil }
                    Button("このバージョンをスキップ") {
                        if let version = availableUpdate?.version {
                            UserDefaults.standard.set(version, forKey: UpdateChecker.skippedVersionKey)
                        }
                        availableUpdate = nil
                    }
                } message: {
                    Text(availableUpdate.map {
                        "LyricFlow v\($0.version) が公開されています。SideStoreでアップデートするか、リリースページからIPAをダウンロードしてください。"
                    } ?? "")
                    }
                }
                .task {
                    // Refresh the account name/avatar
                    // on every launch: the one fetch
                    // right after login can fail, and
                    // without a retry the tab icons
                    // stay on the grey default forever
                    await InnertubeClient.shared.fetchYouTubeAccount()
                    availableUpdate = await UpdateChecker.checkForUpdate()
                }
        }

    }
}

/// Checks the newest GitHub Release on launch (no server of
/// our own needed) and reports it when it is newer than the
/// running build and the user has not skipped that version.
/// Installing still happens in SideStore/AltStore (via the
/// altstore.json source in the repo) or by hand from the
/// release page; iOS does not let a sideloaded app replace
/// itself.
enum UpdateChecker {
    struct Release {
        let version: String
        let url: URL
    }

    static let skippedVersionKey = "skippedUpdateVersion"
    private static let latestReleaseAPI =
        URL(string: "https://api.github.com/repos/nununununununununununununu/LyricFlow/releases/latest")!

    static func checkForUpdate() async -> Release? {
        guard let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            return nil
        }
        var request = URLRequest(url: latestReleaseAPI)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String,
              let htmlURL = (json["html_url"] as? String).flatMap(URL.init(string:))
        else { return nil }
        let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard isNewer(latest, than: current),
              UserDefaults.standard.string(forKey: skippedVersionKey) != latest
        else { return nil }
        return Release(version: latest, url: htmlURL)
    }

    /// Numeric dotted-version compare ("16.76" > "16.9").
    static func isNewer(_ lhs: String, than rhs: String) -> Bool {
        let a = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let b = rhs.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}
