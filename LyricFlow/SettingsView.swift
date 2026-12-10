import SwiftUI
import WebKit

struct SettingsView: View {
    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @AppStorage(AppSettings.soundCheckKey) private var soundCheck: Bool = true
    @AppStorage(AppSettings.providerKey) private var lyricsProvider: String = "auto"
    @AppStorage(AppSettings.airPodsNameKey) private var airPodsName: String = ""
    @AppStorage(AppSettings.routeNameVisibleKey) private var routeNameVisible: Bool = true
    @AppStorage(AppSettings.airpodsIconKey) private var airpodsIconChoice: String = "pro1"
    @AppStorage(AppSettings.crossfadeSecondsKey) private var crossfadeSeconds: Double = 4
    @AppStorage(AppSettings.showDotsKey) private var showDots: Bool = true
    @EnvironmentObject private var library: LibraryStore
    @State private var confirmClearHistory = false
    @State private var confirmResetTrackPrefs = false
    @State private var cacheCleared = false
    @State private var cacheSizeText = AppSettings.formattedCacheSize()
    @Environment(\.dismiss) private var dismiss
    @State private var showLog = false
    @State private var logText = ""
    @State private var showYouTubeLogin = false
    @ObservedObject private var youTubeAuth = YouTubeAuth.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("アクセントカラー", selection: $accentName) {
                        ForEach(AppSettings.accentNames, id: \.self) { name in
                            Text(AppSettings.accentLabel(for: name)).tag(name)
                        }
                    }
                    Picker("外観", selection: $appearanceMode) {
                        Text("システム").tag("system")
                        Text("ライト").tag("light")
                        Text("ダーク").tag("dark")
                    }
                } header: {
                    Text("見た目")
                } footer: {
                    Text("アクセントカラーはタブ・ボタン・スライダー・お気に入り・歌詞のハイライトに使われます。外観は「システム」のとき端末の設定に従います。")
                }

                Section {
                    VStack(alignment: .leading) {
                        Text("歌詞の文字サイズ: \(Int(fontSize)) pt")
                        Slider(value: $fontSize, in: 20...44, step: 1)
                    }
                    Picker("歌詞の文字の太さ", selection: $fontWeightName) {
                        Text("細め").tag("medium")
                        Text("標準").tag("semibold")
                        Text("太め").tag("bold")
                    }
                    Picker("歌詞の提供元", selection: $lyricsProvider) {
                        Text("自動").tag("auto")
                        Text("QQ Music").tag("qq")
                        Text("LyricsPlus").tag("lyricsplus")
                        Text("LRCLIB").tag("lrclib")
                        Text("YouTube Music").tag("ytmusic")
                    }
                    Toggle("歌詞の提供元を表示", isOn: $showProvider)
                    Toggle("間奏ドットを表示", isOn: $showDots)
                    VStack(alignment: .leading) {
                        Text("歌詞のタイミング調整: \(offset, specifier: "%.1f") 秒")
                        Slider(value: $offset, in: -2.0...2.0, step: 0.1)
                    }
                } header: {
                    Text("歌詞")
                } footer: {
                    Text("提供元は、選んだものを最初に試して、見つからなければ他の提供元にフォールバックします。「自動」は QQ Music → LyricsPlus → LRCLIB → YouTube Music の順です。提供元の変更は次に読み込む曲から反映されます。タイミング調整をプラスにするとハイライトが遅くなります。")
                }

                Section {
                    Toggle("音量を自動調整", isOn: $soundCheck)
                    TextField("AirPods の名前", text: $airPodsName)
                        .autocorrectionDisabled()
                    Toggle("デバイス名を表示", isOn: $routeNameVisible)
                    Picker("AirPods のアイコン", selection: $airpodsIconChoice) {
                        ForEach(AppSettings.airpodsIconOptions, id: \.id) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    Picker("クロスフェードの長さ", selection: $crossfadeSeconds) {
                        Text("2秒").tag(2.0)
                        Text("4秒").tag(4.0)
                        Text("6秒").tag(6.0)
                        Text("8秒").tag(8.0)
                    }
                } header: {
                    Text("再生")
                } footer: {
                    Text("曲ごとの音量のばらつきを揃えます（Apple Musicのサウンドチェックと同じ考え方）。YouTube側のラウドネスデータを使い、音量の大きい曲を少し下げて揃えます。AirPods の名前は、Bluetooth 設定に表示される名前をそのまま入力してください。その名前の機器に接続中は、プレイヤーの出力ボタンが AirPods マークになります（名前を変更している場合用）。デバイス名を表示を切ると、出力ボタンの下の接続先の名前が出なくなります。AirPods のアイコンは、出力ボタンに出る絵柄の世代・モデルです。")
                }

                Section {
                    if youTubeAuth.isLoggedIn {
                        HStack(spacing: 10) {
                            if let url = youTubeAuth.avatarURL {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().scaledToFill()
                                    } else {
                                        Color.secondary.opacity(0.2)
                                    }
                                }
                                .frame(width: 32, height: 32)
                                .clipShape(Circle())
                            }
                            Text(youTubeAuth.accountName ?? "ログイン中")
                        }
                        Button("ログアウト", role: .destructive) {
                            youTubeAuth.logout()
                            // Clear the web view's own
                            // session too, so the next
                            // login starts signed out.
                            let store = WKWebsiteDataStore.default().httpCookieStore
                            store.getAllCookies { cookies in
                                for cookie in cookies where cookie.domain.contains("youtube.com") || cookie.domain.contains("google.com") {
                                    store.delete(cookie)
                                }
                            }
                        }
                    } else {
                        Button("YouTube にログイン") { showYouTubeLogin = true }
                    }
                } header: {
                    Text("YouTube")
                } footer: {
                    Text("ログインすると、YouTube 側の「ボット確認」で止められた再生が通るようになる場合があります。ログイン情報は端末のキーチェーンに保存され、YouTube へのリクエストにだけ使われます。")
                }

                Section {
                    Button {
                        AppSettings.clearCaches()
                        cacheCleared = true
                        cacheSizeText = AppSettings.formattedCacheSize()
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            cacheCleared = false
                        }
                    } label: {
                        HStack {
                            Text(cacheCleared ? "キャッシュを削除しました" : "キャッシュを削除")
                            Spacer()
                            Text(cacheSizeText)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Button("再生履歴を消去", role: .destructive) {
                        confirmClearHistory = true
                    }
                    Button("曲ごとの歌詞設定をすべてリセット", role: .destructive) {
                        confirmResetTrackPrefs = true
                    }
                    HStack {
                        Text("バージョン")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("データと情報")
                } footer: {
                    Text("キャッシュは画像やアーティスト情報などの一時データです。消してもライブラリやお気に入りは消えません。再生履歴を消去すると、ライブラリの「最近再生した曲」とプレイヤーの履歴が空になります（リプレイの記録は消えません）。")
                }

                Section {
                    Button("エラーログを見る") {
                        logText = AppLog.text
                        showLog = true
                    }
                    Button("エラーログをコピー") {
                        UIPasteboard.general.string = AppLog.text
                    }
                    Button("エラーログを消去", role: .destructive) {
                        AppLog.clear()
                    }
                } header: {
                    Text("エラーログ")
                } footer: {
                    Text("再生に失敗したときの詳細（試したクライアントごとの応答など）が時刻つきで記録されます。")
                }
            }
            .navigationTitle("設定")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
            .sheet(isPresented: $showYouTubeLogin) {
                YouTubeLoginView()
            }
            .confirmationDialog("再生履歴を消去しますか？", isPresented: $confirmClearHistory, titleVisibility: .visible) {
                        Button("消去", role: .destructive) { library.clearHistory() }
                        Button("キャンセル", role: .cancel) {}
                    }
                    .confirmationDialog("曲ごとの歌詞設定をすべてリセットしますか？", isPresented: $confirmResetTrackPrefs, titleVisibility: .visible) {
                        Button("リセット", role: .destructive) { LyricsPrefsStore.shared.clearAll() }
                        Button("キャンセル", role: .cancel) {}
                    }
                    .sheet(isPresented: $showLog) {
                NavigationStack {
                    ScrollView {
                        Text(logText)
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                    }
                    .navigationTitle("エラーログ")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("完了") { showLog = false }
                        }
                        ToolbarItem(placement: .cancellationAction) {
                            Button("コピー") {
                                UIPasteboard.general.string = logText
                            }
                        }
                    }
                }
            }
        }
    }
}


// MARK: - YouTube login sheet

/// Sign-in in an in-app browser on music.youtube.com.
/// While the sheet is open, the stored cookies are
/// polled; as soon as a SAPISID cookie exists the
/// login counts as complete, the cookies are saved to
/// the Keychain (YouTubeAuth) and the sheet dismisses
/// itself. Google sometimes refuses sign-in inside
/// embedded web views ("this browser may not be
/// secure") — if that page appears, there is no way
/// around it from inside the app.
private struct YouTubeLoginView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                YouTubeLoginWebView(onCookies: harvest)
                Text("YouTube Music にログインしてください。ログインが完了すると自動で閉じます。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .navigationTitle("YouTube ログイン")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
            }
        }
    }

    private func harvest(_ cookies: [HTTPCookie]) {
        var dict: [String: String] = [:]
        for cookie in cookies where cookie.domain.contains("youtube.com") || cookie.domain.contains("google.com") {
            dict[cookie.name] = cookie.value
        }
        guard dict["SAPISID"] != nil || dict["__Secure-3PAPISID"] != nil else { return }
        YouTubeAuth.shared.save(cookies: dict)
        Task { await InnertubeClient.shared.fetchYouTubeAccount() }
        dismiss()
    }
}

private struct YouTubeLoginWebView: UIViewRepresentable {
    var onCookies: ([HTTPCookie]) -> Void

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView
        webView.load(URLRequest(url: URL(string: "https://music.youtube.com")!))
        context.coordinator.startPolling()
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.stopPolling()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onCookies: onCookies)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let onCookies: ([HTTPCookie]) -> Void
        weak var webView: WKWebView?
        private var timer: Timer?

        init(onCookies: @escaping ([HTTPCookie]) -> Void) {
            self.onCookies = onCookies
        }

        func startPolling() {
            timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
                self?.poll()
            }
        }

        func stopPolling() {
            timer?.invalidate()
            timer = nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            poll()
        }

        private func poll() {
            WKWebsiteDataStore.default().httpCookieStore.getAllCookies { [weak self] cookies in
                self?.onCookies(cookies)
            }
        }
    }
}
