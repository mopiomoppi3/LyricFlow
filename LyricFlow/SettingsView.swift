import SwiftUI
import WebKit
import PhotosUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @State private var settingsSearch = ""
    @State private var iconRefresh = 0
    @AppStorage("searchTabSeparation") private var searchTabSeparation = "compactOnly"
    @AppStorage("bgBrightnessLyrics") private var bgBrightnessLyrics: Double = 0
    @AppStorage("bgBrightnessNormal") private var bgBrightnessNormal: Double = 0
    @AppStorage("bgSaturation") private var bgSaturation: Double = 1
    @AppStorage("bgStyleLyrics") private var bgStyleLyrics = "current"
    @AppStorage("bgStyleNormal") private var bgStyleNormal = "current"
    @AppStorage("bgLyricifyPulse") private var bgLyricifyPulse = false
    @AppStorage("motionArtwork") private var motionArtwork = "wifi"
    @AppStorage("spatialAudio") private var spatialAudio = false
    @AppStorage("hiResAudio") private var hiResAudio = false
    @AppStorage("gapless") private var gapless = true
    @AppStorage("autoplay") private var autoplay = true
    @AppStorage("pauseOnDisconnect") private var pauseOnDisconnect = true
    @AppStorage("eqEnabled") private var eqEnabled = true
    @AppStorage("karaokeHighlight") private var karaokeHighlight = true
    @AppStorage("lyricsBlur") private var lyricsBlur = "standard"
    @AppStorage("keepScreenOn") private var keepScreenOn = false
    @AppStorage("lyricsReturnSeconds") private var lyricsReturnSeconds = 3.0
    @AppStorage("dynamicBackground") private var dynamicBackground = true
    @AppStorage("showVolumeSlider") private var showVolumeSlider = true
    @AppStorage("tabBarMinimize") private var tabBarMinimize = true
    @AppStorage("startupTab") private var startupTab = "home"
    @AppStorage("motionLowPowerOff") private var motionLowPowerOff = true
    @AppStorage("motionLightOff") private var motionLightOff = true
    @AppStorage("cacheLimitMB") private var cacheLimitMB = 1024.0
    @AppStorage("includeLocalMusic") private var includeLocalMusic = false
    @AppStorage("sourceClient") private var sourceClient = "visionOS"
    @AppStorage("codec") private var codec = "AAC"
    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = false
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @AppStorage(AppSettings.soundCheckKey) private var soundCheck: Bool = true
    @AppStorage(AppSettings.providerKey) private var lyricsProvider: String = "auto"
    @AppStorage(AppSettings.airPodsNameKey) private var airPodsName: String = ""
    @AppStorage(AppSettings.routeNameVisibleKey) private var routeNameVisible: Bool = true
    @AppStorage(AppSettings.airpodsIconKey) private var airpodsIconChoice: String = "pro1"
    @AppStorage(AppSettings.crossfadeSecondsKey) private var crossfadeSeconds: Double = 4
    @AppStorage(AppSettings.audioQualityWifiKey) private var audioQualityWifi: String = "high"
    @AppStorage(AppSettings.audioQualityCellularKey) private var audioQualityCellular: String = "standard"
    @AppStorage(AppSettings.showDotsKey) private var showDots: Bool = true
    @AppStorage("showTranslation") private var showTranslation: Bool = false
    @AppStorage("translationScale") private var translationScale: Double = 0.55
    @AppStorage("translationOpacity") private var translationOpacity: Double = 0.75
    @AppStorage(AppSettings.geminiApiKeyKey) private var geminiApiKey: String = ""
    @AppStorage(AppSettings.lastfmApiKeyKey) private var lastfmApiKey: String = ""
    @AppStorage(AppSettings.geminiModelKey) private var geminiModel: String = AppSettings.geminiDefaultModel
    @AppStorage(UpdateChecker.notificationsEnabledKey) private var updateNotifications: Bool = true
    @AppStorage(SeasonalGreeting.enabledKey) private var seasonalGreeting: Bool = true
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var confirmClearHistory = false
    @State private var confirmResetTrackPrefs = false
    @State private var cacheCleared = false
    @State private var cacheBreakdown = AppSettings.cacheStorageBreakdown()
    @Environment(\.dismiss) private var dismiss
    @State private var showLog = false
    @State private var logText = ""
    @State private var showYouTubeLogin = false
    @State private var showCopiedToast = false
    @State private var copiedToastTask: Task<Void, Never>?
    @State private var exportFile: ExportFile?
    @State private var showImporter = false
    @State private var pendingBackup: LyricFlowBackup?
    @State private var importMessage: String?
    @ObservedObject private var youTubeAuth = YouTubeAuth.shared

    private func copyToPasteboard(_ text: String) {
        UIPasteboard.general.string = text
        copiedToastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            showCopiedToast = true
        }
        copiedToastTask = Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                showCopiedToast = false
            }
        }
    }

    private func cacheStorageRow(_ title: String, bytes: Int64) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(AppSettings.formattedCacheBytes(bytes))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    @ViewBuilder private var copiedToast: some View {
        if showCopiedToast {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text("コピーしました")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .modifier(GlassCapsuleModifier())
            .shadow(radius: 8, y: 2)
            .padding(.bottom, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ViewBuilder private var settingsPage1: some View {
        Form {
            Section {
                Picker("アクセントカラー", selection: $accentName) {
                    ForEach(AppSettings.accentNames, id: \.self) { name in
                        Text(AppSettings.accentLabel(for: name)).tag(name)
                    }
                }
                Picker("検索タブを分ける", selection: $searchTabSeparation) {
                    Text("コンパクト時のみ").tag("compactOnly")
                    Text("常に分ける").tag("always")
                    Text("分けない").tag("never")
                }
                Picker("背景（歌詞モード）", selection: $bgStyleLyrics) {
                    Text("今の背景").tag("current")
                    Text("Lyricify現行").tag("lyricify")
                    Text("Lyricify Classic").tag("lyricifyClassic")
                    Text("ハイブリッド").tag("hybrid")
                    Text("現行色ハイブリッド").tag("currentHybrid")
                    Text("AMLL風").tag("amll")
                    Text("自動").tag("auto")
                }
                Picker("背景（通常）", selection: $bgStyleNormal) {
                    Text("今の背景").tag("current")
                    Text("Lyricify現行").tag("lyricify")
                    Text("Lyricify Classic").tag("lyricifyClassic")
                    Text("ハイブリッド").tag("hybrid")
                    Text("現行色ハイブリッド").tag("currentHybrid")
                    Text("AMLL風").tag("amll")
                    Text("自動").tag("auto")
                }
                Toggle("背景の鼓動（歌詞モード）", isOn: $bgLyricifyPulse)
                VStack(alignment: .leading) {
                    Text("背景の明るさ（歌詞モード）: \(Int(bgBrightnessLyrics * 100))%")
                    Slider(value: $bgBrightnessLyrics, in: -0.4...0.4, step: 0.02)
                }
                VStack(alignment: .leading) {
                    Text("背景の明るさ（通常）: \(Int(bgBrightnessNormal * 100))%")
                    Slider(value: $bgBrightnessNormal, in: -0.4...0.4, step: 0.02)
                    Text("背景の彩度: \(Int(bgSaturation * 100))%")
                    Slider(value: $bgSaturation, in: 0...1.5, step: 0.05)
                }
                Picker("外観", selection: $appearanceMode) {
                    Text("システム").tag("system")
                    Text("ライト").tag("light")
                    Text("ダーク").tag("dark")
                }
                NavigationLink {
                    AccountIconSettingsView()
                } label: {
                    HStack {
                        Text("アカウントアイコン")
                        Spacer()
                        AccountIconView()
                    }
                }
                NavigationLink {
                    AppIconPickerView()
                } label: {
                    HStack {
                        Text("アプリアイコン")
                        Spacer()
                        Image("IconPreview-\(AppIconChoice.currentPreviewName)")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .id(iconRefresh)
                    }
                }
            } header: {
                Text("見た目")
            } footer: {
                Text("アクセントカラーはタブ・ボタン・スライダー・お気に入り・歌詞のハイライトに使われます。背景は歌詞モードと通常で別々に選べます。「自動」は、色が多くコントラストの強いジャケットでは今の背景を、それ以外ではハイブリッド背景を使います。背景の鼓動は、歌詞モードでLyricify背景、ハイブリッド背景、現行色ハイブリッド背景、AMLL風背景のいずれかを選んだときに音に合わせて背景が脈打つ設定です。ハイブリッド背景は、Lyricifyのうねる模様のまま、色を今の背景のように散らして配置する背景です。現行色ハイブリッド背景は、模様はハイブリッドのまま、色味だけを今の背景の色にそろえた背景です。AMLL風背景は、ジャケット自体をゆっくりうねるメッシュでゆがませる背景です。外観は「システム」のとき端末の設定に従います。")
            }
        }
        .navigationTitle("見た目")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { iconRefresh += 1 }

    }

    @ViewBuilder private var settingsPage2: some View {
        Form {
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
                    Text("Musixmatch").tag("musixmatch")
                    Text("プチリリ").tag("petitlyrics")
                    Text("LRCLIB").tag("lrclib")
                    Text("YouTube Music").tag("ytmusic")
                }
                Toggle("歌詞の提供元を表示", isOn: $showProvider)
                Toggle("間奏ドットを表示", isOn: $showDots)
                Picker("モーションアートワーク", selection: $motionArtwork) {
                    Text("Wi-Fiのみ").tag("wifi")
                    Text("常にオン").tag("on")
                    Text("オフ").tag("off")
                }
                Toggle("歌詞の翻訳を表示", isOn: $showTranslation)
                VStack(alignment: .leading) {
                    Text("翻訳の文字サイズ: \(Int(translationScale * 100))%")
                    Slider(value: $translationScale, in: 0.35...0.9, step: 0.05)
                }
                VStack(alignment: .leading) {
                    Text("翻訳の濃さ: \(Int(translationOpacity * 100))%")
                    Slider(value: $translationOpacity, in: 0.3...1.0, step: 0.05)
                }
                VStack(alignment: .leading) {
                    Text("歌詞のタイミング調整: \(offset, specifier: "%.1f") 秒")
                    Slider(value: $offset, in: -2.0...2.0, step: 0.1)
                }
                SecureField("Gemini APIキー（歌詞の改行AI）", text: $geminiApiKey)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                TextField("Geminiモデル名", text: $geminiModel)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            } header: {
                Text("歌詞")
            } footer: {
                Text("提供元は、選んだものを最初に試して、見つからなければ他の提供元にフォールバックします。「自動」は QQ Music → LyricsPlus → LRCLIB → YouTube Music の順です。提供元の変更は次に読み込む曲から反映されます。タイミング調整をプラスにするとハイライトが遅くなります。Gemini APIキーを入れると、長い日本語の歌詞行の改行位置をAIが決めます（曲ごとに1回だけ取得してキャッシュします。無料枠を使い切った場合やキーが無い場合は通常の改行ルールになります）。")
            }
        }
        .navigationTitle("歌詞")
        .navigationBarTitleDisplayMode(.inline)

    }

    @ViewBuilder private var settingsPage3: some View {
        Form {
            Section {
                Picker("音質（Wi-Fi）", selection: $audioQualityWifi) {
                    Text("高音質").tag("high")
                    Text("標準").tag("standard")
                    Text("低音質（データ節約）").tag("low")
                }
                Picker("音質（モバイル通信）", selection: $audioQualityCellular) {
                    Text("高音質").tag("high")
                    Text("標準").tag("standard")
                    Text("低音質（データ節約）").tag("low")
                }
                Toggle("音量を自動調整", isOn: $soundCheck)
                TextField("AirPods の名前", text: $airPodsName)
                    .autocorrectionDisabled()
                Toggle("デバイス名を表示", isOn: $routeNameVisible)
                Picker("AirPods のアイコン", selection: $airpodsIconChoice) {
                    ForEach(AppSettings.airpodsIconOptions, id: \.id) { option in
                        Text(option.label).tag(option.id)
                    }
                }
                SecureField("Last.fm APIキー（おすすめの曲）", text: $lastfmApiKey)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Picker("クロスフェードの長さ", selection: $crossfadeSeconds) {
                    Text("2秒").tag(2.0)
                    Text("4秒").tag(4.0)
                    Text("6秒").tag(6.0)
                    Text("8秒").tag(8.0)
                }
            } header: {
                Text("再生")
            } footer: {
                Text("曲ごとの音量のばらつきを揃えます（Apple Musicのサウンドチェックと同じ考え方）。YouTube側のラウドネスデータを使い、音量の大きい曲を少し下げて揃えます。AirPods の名前は、Bluetooth 設定に表示される名前をそのまま入力してください。その名前の機器に接続中は、プレイヤーの出力ボタンが AirPods マークになります（名前を変更している場合用）。デバイス名を表示を切ると、出力ボタンの下の接続先の名前が出なくなります。おすすめの曲と自動再生は、最初から入っているListenBrainzの類似曲で選ばれます（キー不要）。Last.fm APIキーを入れると、Last.fmの類似曲（track.getSimilar）が優先されます。AirPods のアイコンは、出力ボタンに出る絵柄の世代・モデルです。")
            }
        }
        .navigationTitle("再生")
        .navigationBarTitleDisplayMode(.inline)

    }

    @ViewBuilder private var settingsPage4: some View {
        Form {
            Section {
                if youTubeAuth.isLoggedIn {
                    HStack(spacing: 10) {
                        if let url = youTubeAuth.avatarURL {
                            ArtworkImage(url: url) {
                                    Color.secondary.opacity(0.2)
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
        }
        .navigationTitle("YouTube")
        .navigationBarTitleDisplayMode(.inline)

    }

    @ViewBuilder private var settingsPage5: some View {
        Form {
            Section {
                Toggle("空間オーディオ（ステレオ拡張）", isOn: $spatialAudio)
                Toggle("ハイレゾ（高域補完）", isOn: $hiResAudio)
            }
            Section {
                cacheStorageRow("音源キャッシュ", bytes: cacheBreakdown.audioBytes)
                cacheStorageRow("画像・通信キャッシュ", bytes: cacheBreakdown.urlBytes)
                cacheStorageRow("Sing分離キャッシュ", bytes: cacheBreakdown.stemBytes)
                cacheStorageRow("Singモデル（全モデル）", bytes: cacheBreakdown.modelBytes)
                cacheStorageRow("その他一時データ", bytes: cacheBreakdown.otherBytes)
                Button {
                    let preserved = player.prepareForCacheClear()
                    AppSettings.clearCaches(preservingAudioURL: preserved)
                    cacheCleared = true
                    cacheBreakdown = AppSettings.cacheStorageBreakdown()
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 2_000_000_000)
                        cacheCleared = false
                        cacheBreakdown = AppSettings.cacheStorageBreakdown()
                    }
                } label: {
                    HStack {
                        Text(cacheCleared ? "キャッシュを削除しました" : "キャッシュを削除")
                        Spacer()
                        Text(AppSettings.formattedCacheBytes(cacheBreakdown.totalBytes))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                Button("再生履歴を消去", role: .destructive) {
                    confirmClearHistory = true
                }
                Button("曲ごとの歌詞設定をすべてリセット", role: .destructive) {
                    confirmResetTrackPrefs = true
                }
                Button("データを書き出す") {
                    if let url = BackupManager.makeBackupFile(library: library) {
                        exportFile = ExportFile(url: url)
                    } else {
                        importMessage = "書き出しに失敗しました。"
                    }
                }
                Button("データを読み込む") {
                    showImporter = true
                }
                Toggle("季節の挨拶を表示", isOn: $seasonalGreeting)
                Toggle("アップデート通知", isOn: $updateNotifications)
                    .onChange(of: updateNotifications) { _, on in
                        if on {
                            Task { await UpdateChecker.requestNotificationAuthorizationIfNeeded() }
                        }
                    }
                HStack {
                    Text("バージョン")
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("背景")
                    Spacer()
                    Text("Lyricify Backgrounds (Apache License 2.0)\nAMLL風背景はApple Music-like Lyrics（SteveXMH氏）に着想を得た独自実装です")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            } header: {
                Text("データと情報")
            } footer: {
                Text("キャッシュを削除すると、ダウンロード済みの音源、画像・通信キャッシュ、Singの分離キャッシュと全モデル、その他一時データをまとめて削除します。再生中の曲の音源だけは、再生が止まらないよう次の曲まで残ります。次にSingを使うときはモデルをまたダウンロードします。ライブラリ、お気に入り、再生履歴、設定、手動翻訳、カスタム歌詞、ログイン情報は消えません。再生履歴を消去すると、ライブラリの「最近再生した曲」とプレイヤーの履歴が空になります（リプレイの記録は消えません）。データの書き出しは、ライブラリ・設定・YouTubeログインを1つのファイルにまとめます。ログイン情報が含まれるため、ファイルは他人に渡さないでください。アップデート通知をオンにすると、新しいバージョンが公開されたときに通知でお知らせします。確認はアプリの起動時・復帰時とバックグラウンドで定期的に行いますが、バックグラウンドでの実行時刻はiOSが決めるため、公開直後に届くとは限りません。")
            }
        }
        .navigationTitle("データと情報")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            cacheBreakdown = AppSettings.cacheStorageBreakdown()
        }

    }

    @ViewBuilder private var settingsPage6: some View {
        Form {
            Section {
                Button("エラーログを見る") {
                    logText = AppLog.text
                    showLog = true
                }
                Button("エラーログをコピー") {
                    copyToPasteboard(AppLog.text)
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
        .navigationTitle("エラーログ")
        .navigationBarTitleDisplayMode(.inline)
        // The log sheet and copied toast live on THIS
        // page, where their buttons are. They used to be
        // attached to the settings root: the toast overlay
        // was covered by this pushed page, and the sheet
        // competed with the root's other sheets/importer/
        // dialogs on the same view, so it often never
        // presented (2026-12-18).
        .overlay(alignment: .bottom) { copiedToast }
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
                .overlay(alignment: .bottom) { copiedToast }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完了") { showLog = false }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("コピー") {
                            copyToPasteboard(logText)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var settingsPage7: some View {
        EqualizerView()

    }


    private func matches(_ keywords: String) -> Bool {
        settingsSearch.isEmpty || keywords.localizedCaseInsensitiveContains(settingsSearch)
    }

    private func settingsRow<Destination: View>(icon: String, title: String, subtitle: String, beta: Bool = false, @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .regular))
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                        if beta {
                            HStack(spacing: 3) {
                                Image(systemName: "flask.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                Text("beta")
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.16), in: Capsule())
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var settingsPage8: some View {
        Form {
            Section("音質とソース") {
                Picker("取得元クライアント", selection: $sourceClient) {
                    Text("visionOS").tag("visionOS"); Text("TVHTML5").tag("TVHTML5"); Text("IOS").tag("IOS")
                }
                Picker("コーデック", selection: $codec) {
                    Text("AAC").tag("AAC"); Text("Opus").tag("Opus")
                }
                Toggle("サウンドチェック", isOn: $soundCheck)
                Toggle("空間オーディオ", isOn: $spatialAudio)
                Toggle("ハイレゾ", isOn: $hiResAudio)
            }
            Section("再生・イコライザ") {
                Toggle("ギャップレス再生", isOn: $gapless)
                Toggle("自動おすすめ再生", isOn: $autoplay)
                Toggle("切断時に一時停止", isOn: $pauseOnDisconnect)
                Toggle("イコライザ有効", isOn: $eqEnabled)
            }
            Section("歌詞") {
                Toggle("カラオケハイライト", isOn: $karaokeHighlight)
                Picker("非アクティブ行のぼかし", selection: $lyricsBlur) {
                    Text("オフ").tag("off"); Text("弱め").tag("weak"); Text("標準").tag("standard")
                }
                Toggle("画面を常にオン", isOn: $keepScreenOn)
                VStack(alignment: .leading) {
                    Text("自動復帰 \(lyricsReturnSeconds, specifier: "%.1f")秒")
                    Slider(value: $lyricsReturnSeconds, in: 1.5...5, step: 0.5)
                }
            }
            Section("外観と操作") {
                Toggle("動的グラデーション", isOn: $dynamicBackground)
                Toggle("音量スライダーを表示", isOn: $showVolumeSlider)
                Toggle("タブバーを最小化", isOn: $tabBarMinimize)
                Picker("起動時に開くタブ", selection: $startupTab) {
                    Text("ホーム").tag("home"); Text("ライブラリ").tag("library"); Text("検索").tag("search")
                }
                Picker("モーションアートワーク", selection: $motionArtwork) {
                    Text("常にオン").tag("on"); Text("Wi-Fiのみ").tag("wifi"); Text("オフ").tag("off")
                }
                Toggle("低電力モード時はモーションアートワークをオフ", isOn: $motionLowPowerOff)
                Toggle("軽量モード時はモーションアートワークをオフ", isOn: $motionLightOff)
            }
            Section("ストレージとデータ") {
                VStack(alignment: .leading) {
                    Text("曲キャッシュ上限 \(Int(cacheLimitMB))MB")
                    Slider(value: $cacheLimitMB, in: 256...5120, step: 256)
                }
                Toggle("ローカル音楽を含める", isOn: $includeLocalMusic)
            }
        }
        .navigationTitle("詳細設定")
    }

    var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("設定を検索", text: $settingsSearch)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Color.secondary.opacity(0.18), in: Capsule())
                    VStack(spacing: 0) {
                        if matches("見た目 アクセントカラー 外観 アイコン アカウントアイコン プロフィール 写真 背景 自動 Lyricify ハイブリッド AMLL 鼓動 明るさ 彩度") { settingsRow(icon: "paintpalette", title: "見た目", subtitle: "アクセントカラー・背景・外観・アイコン") { settingsPage1 } }
                        if matches("歌詞 文字サイズ 太さ 提供元 翻訳") { settingsRow(icon: "text.quote", title: "歌詞", subtitle: "文字サイズ・太さ・提供元") { settingsPage2 } }
                        if matches("Sing ボーカル モデル 分離 カラオケ beta ベータ") { settingsRow(icon: "music.microphone", title: "Sing", subtitle: "モデル・分離キャッシュ・ボーカル音量", beta: true) { SingSettingsView() } }
                        if matches("再生 音質 クロスフェード 自動再生") { settingsRow(icon: "speaker.wave.2", title: "再生", subtitle: "音質・クロスフェード・自動再生") { settingsPage3 } }
                        if matches("イコライザ プリセット 空間 ハイレゾ") { settingsRow(icon: "slider.horizontal.3", title: "イコライザ", subtitle: "10バンド・プリセット") { settingsPage7 } }
                        if matches("YouTube ログイン アカウント") { settingsRow(icon: "person.crop.circle", title: "YouTube", subtitle: "ログイン・アカウント") { settingsPage4 } }
                        if matches("データ 情報 書き出し 読み込み キャッシュ 通知 季節 挨拶 クリスマス 年明け") { settingsRow(icon: "externaldrive", title: "データと情報", subtitle: "書き出し・読み込み・キャッシュ") { settingsPage5 } }
                        if matches("アップデート 更新 インストール SideStore TrollStore IPA ダウンロード") { settingsRow(icon: "arrow.down.circle", title: "アップデート", subtitle: "確認・インストール方法") { UpdateSettingsView() } }
                        if matches("詳細 アカウント 音質 ソース ストレージ") { settingsRow(icon: "gearshape", title: "詳細設定", subtitle: "アカウント・音質・ストレージ") { settingsPage8 } }
                        if matches("エラーログ 再生失敗") { settingsRow(icon: "doc.text", title: "エラーログ", subtitle: "再生失敗の詳細") { settingsPage6 } }
                    }
                    .padding(.horizontal, 16)
                    .background(Color.secondary.opacity(0.14), in: RoundedRectangle(cornerRadius: 28))
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .navigationTitle("設定")
            .sheet(isPresented: $showYouTubeLogin) {
                YouTubeLoginView()
            }
            .sheet(item: $exportFile) { file in
                ShareSheet(items: [file.url])
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .data, .item]) { result in
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url),
                       let backup = BackupManager.decodeBackup(data) {
                        pendingBackup = backup
                    } else {
                        importMessage = "このファイルは読み込めませんでした。LyricFlowの書き出しファイルを選んでください。"
                    }
                case .failure:
                    importMessage = "ファイルを開けませんでした。"
                }
            }
            .confirmationDialog("現在のデータを置き換えますか？",
                                isPresented: Binding(get: { pendingBackup != nil },
                                                     set: { if !$0 { pendingBackup = nil } }),
                                titleVisibility: .visible) {
                Button("置き換える", role: .destructive) {
                    if let backup = pendingBackup {
                        BackupManager.apply(backup, library: library)
                        cacheBreakdown = AppSettings.cacheStorageBreakdown()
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
            .confirmationDialog("再生履歴を消去しますか？", isPresented: $confirmClearHistory, titleVisibility: .visible) {
                        Button("消去", role: .destructive) { library.clearHistory() }
                        Button("キャンセル", role: .cancel) {}
                    }
                    .confirmationDialog("曲ごとの歌詞設定をすべてリセットしますか？", isPresented: $confirmResetTrackPrefs, titleVisibility: .visible) {
                        Button("リセット", role: .destructive) { LyricsPrefsStore.shared.clearAll() }
                        Button("キャンセル", role: .cancel) {}
                    }
    }



}

/// Update check and install choices. Reached from
/// the Settings list, and from the update popup's
/// install button with the found release already in
/// hand. Checking fetches the newest GitHub Release;
/// when it is newer than the running build, the
/// install section offers SideStore, TrollStore, or
/// downloading the IPA inside the app.
struct UpdateSettingsView: View {
    private let isPresentedAsSheet: Bool
    @State private var release: UpdateChecker.Release?
    @State private var checking = false
    @State private var statusMessage: String?
    @State private var openMessage: String?
    @State private var showDownloadedFile = false
    @StateObject private var downloader = IPADownloadModel()
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    init(initialRelease: UpdateChecker.Release? = nil,
         isPresentedAsSheet: Bool = false) {
        self.isPresentedAsSheet = isPresentedAsSheet
        _release = State(initialValue: initialRelease)
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Text("現在のバージョン")
                    Spacer()
                    Text(UpdateChecker.currentVersion.map { "v\($0)" } ?? "-")
                        .foregroundStyle(.secondary)
                }
                if let release {
                    HStack {
                        Text("新しいバージョン")
                        Spacer()
                        Text("v\(release.version)")
                            .foregroundStyle(.secondary)
                    }
                }
                Button {
                    Task { await check() }
                } label: {
                    HStack {
                        Text(checking ? "確認しています…" : "アップデートを確認")
                        if checking {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(checking)
                if let statusMessage {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("アップデート")
            } footer: {
                Text("新しいバージョンが公開されているかを確認します。")
            }
            if let release {
                Section {
                    Button("SideStoreでインストール") {
                        openInstaller(UpdateChecker.sideStoreInstallURL(for: release),
                                      name: "SideStore")
                    }
                    Button("TrollStoreでインストール") {
                        openInstaller(UpdateChecker.trollStoreInstallURL(for: release),
                                      name: "TrollStore")
                    }
                    Button(downloader.downloading
                           ? "IPAをダウンロードしています…"
                           : "IPAをダウンロード") {
                        if let ipaURL = release.ipaURL {
                            downloader.download(from: ipaURL)
                        } else {
                            openMessage = "IPAのダウンロード先が見つかりませんでした。"
                        }
                    }
                    .disabled(downloader.downloading)
                    if downloader.downloading {
                        ProgressView(value: downloader.progress)
                        Text("\(Int(downloader.progress * 100))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    if downloader.file != nil, !downloader.downloading {
                        Button("ダウンロードしたIPAを共有") {
                            showDownloadedFile = true
                        }
                    }
                    if let message = downloader.message ?? openMessage {
                        Text(message)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("インストール方法")
                } footer: {
                    Text("SideStore／TrollStoreがインストールされている端末では、それぞれのアプリが開いてインストールが始まります。TrollStoreが入っていない端末では、拡大鏡アプリが開く場合があります。IPAはアプリ内でダウンロードし、完了後に保存先や共有先を選べます。")
                }
            }
        }
        .navigationTitle("アップデート")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPresentedAsSheet {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
        .task {
            if release == nil { await check() }
        }
        .onChange(of: downloader.file?.id) { _, id in
            if id != nil { showDownloadedFile = true }
        }
        .sheet(isPresented: $showDownloadedFile) {
            if let file = downloader.file {
                ShareSheet(items: [file.url])
            }
        }
    }

    private func check() async {
        guard !checking else { return }
        checking = true
        let latest = await UpdateChecker.fetchLatestRelease()
        checking = false
        guard let latest else {
            statusMessage = "アップデートを確認できませんでした。通信環境をご確認のうえ、もう一度お試しください。"
            return
        }
        if let current = UpdateChecker.currentVersion,
           UpdateChecker.isNewer(latest.version, than: current) {
            release = latest
            statusMessage = nil
        } else {
            release = nil
            statusMessage = "最新バージョンです。"
        }
    }

    private func openInstaller(_ url: URL?, name: String) {
        guard let url else {
            openMessage = "IPAのダウンロード先が見つかりませんでした。"
            return
        }
        openMessage = nil
        openURL(url) { accepted in
            if !accepted {
                openMessage = "\(name)を開けませんでした。インストールされているかご確認ください。"
            }
        }
    }
}

/// Downloads the release IPA inside the app, with
/// progress, and hands the finished file to the
/// share sheet so it can be saved or sent on.
@MainActor
private final class IPADownloadModel: ObservableObject {
    @Published var downloading = false
    @Published var progress = 0.0
    @Published var file: ExportFile?
    @Published var message: String?
    private var observation: NSKeyValueObservation?

    func download(from url: URL) {
        guard !downloading else { return }
        downloading = true
        progress = 0
        file = nil
        message = nil
        let task = URLSession.shared.downloadTask(with: url) { [weak self] tempURL, response, _ in
            var savedURL: URL?
            if let tempURL,
               (response as? HTTPURLResponse)?.statusCode == 200 {
                let destination = FileManager.default.temporaryDirectory
                    .appendingPathComponent(url.lastPathComponent)
                try? FileManager.default.removeItem(at: destination)
                if (try? FileManager.default.moveItem(at: tempURL, to: destination)) != nil {
                    savedURL = destination
                }
            }
            Task { @MainActor in
                guard let self else { return }
                self.observation = nil
                self.downloading = false
                if let savedURL {
                    self.progress = 1
                    self.file = ExportFile(url: savedURL)
                } else {
                    self.message = "IPAをダウンロードできませんでした。通信環境をご確認のうえ、もう一度お試しください。"
                }
            }
        }
        observation = task.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] taskProgress, _ in
            let fraction = taskProgress.fractionCompleted
            Task { @MainActor in self?.progress = fraction }
        }
        task.resume()
    }
}

/// Sing settings (user, 2026-12-18): whether the
/// separation model is on the device, downloading /
/// deleting it, the separated-stem cache, and resetting
/// the vocal level. Deletions ask first.
@MainActor
private final class SingSettingsModel: ObservableObject {
    @Published var downloaded: [SingModel: Bool] = [:]
    @Published var modelSizes: [SingModel: Int64] = [:]
    @Published var modelSizeText = ""
    @Published var stemCount = 0
    @Published var stemSizeText = ""
    @Published var downloading = false
    @Published var downloadProgress = 0.0
    @Published var message: String?

    func refresh() {
        for model in SingModel.allCases {
            downloaded[model] = SingEngine.isModelDownloaded(model)
            modelSizes[model] = SingEngine.modelSizeBytes(model)
        }
        modelSizeText = Self.format(
            SingEngine.modelSizeBytes(SingController.shared.selectedModel))
        stemCount = SingEngine.stemCacheCount
        stemSizeText = Self.format(SingEngine.stemCacheSizeBytes)
    }

    func download() {
        guard !downloading else { return }
        downloading = true
        downloadProgress = 0
        message = nil
        Task {
            do {
                try await SingEngine.downloadModel(SingController.shared.selectedModel) { progress in
                    Task { @MainActor in self.downloadProgress = progress }
                }
                message = "モデルをダウンロードしました。"
            } catch {
                message = "モデルのダウンロードに失敗しました。通信環境を確認して、もう一度試してください。"
            }
            downloading = false
            refresh()
        }
    }

    func deleteModel() {
        SingController.shared.modelDeleted()
        SingEngine.deleteModel(SingController.shared.selectedModel)
        message = nil
        refresh()
    }

    func clearStems() {
        SingEngine.clearStemCache()
        message = nil
        refresh()
    }

    private static func format(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

private struct SingSettingsView: View {
    @StateObject private var model = SingSettingsModel()
    @ObservedObject private var sing = SingController.shared
    @State private var confirmDeleteModel = false
    @State private var confirmClearStems = false
    /// Re-reads the tap diagnostic once a second so
    /// "現在の状態" shows what playback is actually
    /// doing, not just the separation state.
    @State private var statusTick = 0

    var body: some View {
        Form {
            Section {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "flask.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("Singはベータ版です")
                                .font(.system(size: 16, weight: .semibold))
                            Text("beta")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.16), in: Capsule())
                        }
                        Text("開発中の機能のため、曲によってはボーカルが残ったり、音質が変わったり、簡易モードになったりすることがあります。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
            Section {
                HStack {
                    Text("動作モード")
                    Spacer()
                    Text(sing.modeTitle)
                        .foregroundStyle(.secondary)
                        .id(statusTick)
                }
                HStack {
                    Text("モデル")
                    Spacer()
                    Text(sing.selectedModel.title)
                        .foregroundStyle(.secondary)
                }
                if let progress = sing.modeProgress {
                    HStack {
                        ProgressView(value: progress)
                        Text("\(Int(progress * 100))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                Text(sing.modeDetail)
                    .id(statusTick)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("現在の状態")
            } footer: {
                Text("AI分離が実際に効いているか、簡易モード（真ん中のボーカル帯域を下げる方式）になっているかが分かります。分離やダウンロードの進み具合もここに出ます。")
            }
            Section {
                ForEach(SingModel.allCases) { candidate in
                    Button {
                        sing.selectedModel = candidate
                        model.refresh()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(candidate.title)
                                    .foregroundStyle(.primary)
                                Text(candidate.detail)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if model.downloaded[candidate] == true {
                                Text("ダウンロード済み（\(AppSettings.formattedCacheBytes(model.modelSizes[candidate] ?? 0))）")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            if sing.selectedModel == candidate {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
                HStack {
                    Text("選択中のモデル")
                    Spacer()
                    Text(model.downloaded[sing.selectedModel] == true ? "ダウンロード済み（\(model.modelSizeText)）" : "未ダウンロード")
                        .foregroundStyle(.secondary)
                }
                if model.downloading {
                    HStack {
                        ProgressView(value: model.downloadProgress)
                        Text("\(Int(model.downloadProgress * 100))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                } else if model.downloaded[sing.selectedModel] == true {
                    Button("モデルを削除", role: .destructive) {
                        confirmDeleteModel = true
                    }
                } else {
                    Button("選択中のモデルをダウンロード") {
                        model.download()
                    }
                }
                if let message = model.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("モデル")
            } footer: {
                Text("Singでボーカルを分離するモデルです。モデルごとにダウンロードと分離キャッシュが分かれています。最初にSingを使うときにも自動でダウンロードされます。")
            }
            Section {
                HStack {
                    Text("分離済みキャッシュ")
                    Spacer()
                    Text(model.stemCount == 0 ? "なし" : "\(model.stemCount)曲・\(model.stemSizeText)")
                        .foregroundStyle(.secondary)
                }
                Button("分離済みキャッシュを削除", role: .destructive) {
                    confirmClearStems = true
                }
                .disabled(model.stemCount == 0)
            } header: {
                Text("キャッシュ")
            } footer: {
                Text("分離したボーカルは曲ごとに保存され、次に同じ曲でSingを使うときは分離し直さずにすぐ効きます。上限は300MBで、超えると古いものから自動で消えます。")
            }
            Section {
                HStack {
                    Text("ボーカルの音量")
                    Spacer()
                    Text("\(Int(sing.vocalLevel * 100))%")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Button("ボーカルの音量をリセット") {
                    sing.resetVocalLevel()
                }
                .disabled(sing.vocalLevel >= 0.999)
            } header: {
                Text("ボーカル音量")
            } footer: {
                Text("リセットすると元の音量（100%）に戻ります。音量の調整は歌詞モードのSingボタンからできます。")
            }
        }
        .navigationTitle("Sing")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.refresh() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                statusTick += 1
            }
        }
        .confirmationDialog("モデルを削除しますか？",
                            isPresented: $confirmDeleteModel,
                            titleVisibility: .visible) {
            Button("削除", role: .destructive) { model.deleteModel() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("次にSingを使うときに、モデルをまたダウンロードします。")
        }
        .confirmationDialog("分離済みキャッシュを削除しますか？",
                            isPresented: $confirmClearStems,
                            titleVisibility: .visible) {
            Button("削除", role: .destructive) { model.clearStems() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("次に同じ曲でSingを使うときは、ボーカルを分離し直します。")
        }
    }
}

private struct EqualizerView: View {
    @AppStorage("eqBand0") private var band0: Double = 0
    @AppStorage("eqBand1") private var band1: Double = 0
    @AppStorage("eqBand2") private var band2: Double = 0
    @AppStorage("eqBand3") private var band3: Double = 0
    @AppStorage("eqBand4") private var band4: Double = 0
    @AppStorage("eqBand5") private var band5: Double = 0
    @AppStorage("eqBand6") private var band6: Double = 0
    @AppStorage("eqBand7") private var band7: Double = 0
    @AppStorage("eqBand8") private var band8: Double = 0
    @AppStorage("eqBand9") private var band9: Double = 0
    @AppStorage("bassBoost") private var bassBoost: Double = 0
    @AppStorage("eqPreamp") private var preamp: Double = 0
    @AppStorage("selectedEQPreset") private var selectedPreset = ""
    @AppStorage("eqStyle") private var eqStyle = "curve"
    @State private var customPresets: [CustomEQPreset] = CustomEQPreset.load()
    @State private var showSavePreset = false
    @State private var newPresetName = ""

    var body: some View {
        Form {
            Section {
                Picker("タイプ（beta）", selection: $eqStyle) {
                    Text("カーブ").tag("curve")
                    Text("フェーダー").tag("fader")
                }
                .pickerStyle(.segmented)
                if eqStyle == "curve" {
                    curveView
                    HStack {
                        ForEach(["64", "125", "500", "1k", "2k", "16k"], id: \.self) { label in
                            Text(label).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                        }
                    }
                } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 4) {
                        mixerColumn("32", value: $band0)
                        mixerColumn("64", value: $band1)
                        mixerColumn("125", value: $band2)
                        mixerColumn("250", value: $band3)
                        mixerColumn("500", value: $band4)
                        mixerColumn("1k", value: $band5)
                        mixerColumn("2k", value: $band6)
                        mixerColumn("4k", value: $band7)
                        mixerColumn("8k", value: $band8)
                        mixerColumn("16k", value: $band9)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                }
                VStack(spacing: 4) {
                    HStack {
                        Text("基準音量")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text("\(preamp, specifier: "%+.0f") dB")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $preamp, in: -12...12, step: 1)
                }
                .padding(.top, 8)
                VStack(spacing: 4) {
                    HStack {
                        Text("Bass Booster")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text("\(bassBoost, specifier: "%.0f") dB")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $bassBoost, in: 0...12, step: 2)
                        .onChange(of: bassBoost) { _, _ in
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                        .onAppear {
                            bassBoost = min(max((bassBoost / 2).rounded() * 2, 0), 12)
                        }
                    GeometryReader { geo in
                        let inset: CGFloat = 18
                        ForEach([0, 2, 4, 6, 8, 10, 12], id: \.self) { value in
                            Text("\(value)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .position(
                                    x: inset + (geo.size.width - inset * 2) * CGFloat(value) / 12,
                                    y: geo.size.height / 2
                                )
                        }
                    }
                    .frame(height: 16)
                }
                .padding(.top, 8)
            } footer: {
                Text("再生中の音にそのまま反映されます。")
            }
            Section {
                Button {
                    selectedPreset = "フラットに戻す"
                    band0 = 0; band1 = 0; band2 = 0; band3 = 0; band4 = 0; band5 = 0; band6 = 0; band7 = 0; band8 = 0; band9 = 0; bassBoost = 0
                } label: {
                    HStack {
                        Text("フラットに戻す").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "フラットに戻す" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "低音ブースト"
                    band0 = 6; band1 = 6; band2 = 5; band3 = 3; band4 = 0; band5 = 0; band6 = 0; band7 = 0; band8 = 0; band9 = 0; bassBoost = 6
                } label: {
                    HStack {
                        Text("低音ブースト").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "低音ブースト" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "高音ブースト"
                    band0 = 0; band1 = 0; band2 = 0; band3 = 0; band4 = 0; band5 = 0; band6 = 2; band7 = 4; band8 = 5; band9 = 6; bassBoost = 0
                } label: {
                    HStack {
                        Text("高音ブースト").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "高音ブースト" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ボーカル"
                    band0 = -2; band1 = -2; band2 = 0; band3 = 2; band4 = 4; band5 = 4; band6 = 3; band7 = 2; band8 = 0; band9 = 0; bassBoost = 0
                } label: {
                    HStack {
                        Text("ボーカル").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ボーカル" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ロック"
                    band0 = 5; band1 = 5; band2 = 3; band3 = 1; band4 = -2; band5 = 0; band6 = 2; band7 = 3; band8 = 4; band9 = 4; bassBoost = 4
                } label: {
                    HStack {
                        Text("ロック").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ロック" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ポップ"
                    band0 = 2; band1 = 2; band2 = 1; band3 = 1; band4 = 2; band5 = 2; band6 = 3; band7 = 3; band8 = 2; band9 = 2; bassBoost = 2
                } label: {
                    HStack {
                        Text("ポップ").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ポップ" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ジャズ"
                    band0 = 3; band1 = 3; band2 = 2; band3 = 1; band4 = 0; band5 = 0; band6 = 1; band7 = 2; band8 = 3; band9 = 3; bassBoost = 2
                } label: {
                    HStack {
                        Text("ジャズ").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ジャズ" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "クラシック"
                    band0 = 2; band1 = 2; band2 = 1; band3 = 0; band4 = 0; band5 = 0; band6 = 0; band7 = 1; band8 = 2; band9 = 2; bassBoost = 0
                } label: {
                    HStack {
                        Text("クラシック").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "クラシック" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ダンス"
                    band0 = 7; band1 = 7; band2 = 5; band3 = 2; band4 = 0; band5 = 0; band6 = 1; band7 = 3; band8 = 5; band9 = 5; bassBoost = 6
                } label: {
                    HStack {
                        Text("ダンス").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ダンス" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "ラウドネス"
                    band0 = 6; band1 = 6; band2 = 3; band3 = 0; band4 = -1; band5 = 0; band6 = 1; band7 = 3; band8 = 5; band9 = 6; bassBoost = 4
                } label: {
                    HStack {
                        Text("ラウドネス").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "ラウドネス" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "低音カット"
                    band0 = -10; band1 = -8; band2 = -5; band3 = -2; band4 = 0; band5 = 0; band6 = 0; band7 = 0; band8 = 0; band9 = 0; bassBoost = 0
                } label: {
                    HStack {
                        Text("低音カット").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "低音カット" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                Button {
                    selectedPreset = "高音カット"
                    band0 = 0; band1 = 0; band2 = 0; band3 = 0; band4 = 0; band5 = 0; band6 = -2; band7 = -4; band8 = -6; band9 = -10; bassBoost = 0
                } label: {
                    HStack {
                        Text("高音カット").foregroundStyle(.primary)
                        Spacer()
                        if selectedPreset == "高音カット" {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
            } header: {
                Text("プリセット")
            }
            Section {
                ForEach(customPresets) { preset in
                    Button {
                        apply(preset)
                        selectedPreset = "custom:" + preset.name
                    } label: {
                        HStack {
                            Text(preset.name)
                            Spacer()
                            if selectedPreset == "custom:" + preset.name {
                                Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    customPresets.remove(atOffsets: offsets)
                    CustomEQPreset.save(customPresets)
                }
                Button("現在の設定を保存") {
                    showSavePreset = true
                }
            } header: {
                Text("カスタムプリセット")
            }
        }
        .alert("プリセットを保存", isPresented: $showSavePreset) {
            TextField("名前", text: $newPresetName)
            Button("保存") {
                // Reload first: never overwrite presets
                // saved since this view's state was made.
                customPresets = CustomEQPreset.load()
                let name = newPresetName.trimmingCharacters(in: .whitespaces)
                customPresets.append(CustomEQPreset(
                    name: name.isEmpty ? "カスタム" : name,
                    bands: [band0, band1, band2, band3, band4, band5, band6, band7, band8, band9],
                    bassBoost: bassBoost, preamp: preamp))
                CustomEQPreset.save(customPresets)
                newPresetName = ""
            }
            Button("キャンセル", role: .cancel) {}
        }
        .navigationTitle("イコライザ")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { customPresets = CustomEQPreset.load() }
    }

    private var curveView: some View {
        GeometryReader { geo in
            let bindings: [Binding<Double>] = [$band1, $band2, $band4, $band5, $band6, $band9]
            let values = bindings.map { $0.wrappedValue }
            ZStack {
                Path { path in
                    for (i, v) in values.enumerated() {
                        let x = geo.size.width * CGFloat(i) / 5
                        let y = geo.size.height / 2 - CGFloat(v) / 12 * geo.size.height / 2
                        if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(Color.accentColor, lineWidth: 2)
                ForEach(0..<6, id: \.self) { i in
                    let x = geo.size.width * CGFloat(i) / 5
                    let y = geo.size.height / 2 - CGFloat(values[i]) / 12 * geo.size.height / 2
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 18, height: 18)
                        .position(x: x, y: y)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                guard geo.size.width > 0, geo.size.height > 0 else { return }
                let i = min(max(Int((drag.startLocation.x / geo.size.width * 5).rounded()), 0), 5)
                let gain = Double(1 - 2 * drag.location.y / geo.size.height) * 12
                bindings[i].wrappedValue = min(max(gain.rounded(), -12), 12)
                // Fill the intervening octave bands on the logarithmic frequency axis.
                band0 = band1
                band3 = (band2 + band4) / 2
                band7 = (2 * band6 + band9) / 3
                band8 = (band6 + 2 * band9) / 3
            })
        }
        .frame(height: 140)
    }

    private func apply(_ preset: CustomEQPreset) {
        let b = preset.bands + Array(repeating: 0.0, count: max(0, 10 - preset.bands.count))
        band0 = b[0]; band1 = b[1]; band2 = b[2]; band3 = b[3]; band4 = b[4]
        band5 = b[5]; band6 = b[6]; band7 = b[7]; band8 = b[8]; band9 = b[9]
        bassBoost = preset.bassBoost
        preamp = preset.preamp
    }

    private func mixerColumn(_ label: String, value: Binding<Double>) -> some View {
        VStack(spacing: 6) {
            Text("\(value.wrappedValue, specifier: "%+.0f")")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            MixerSlider(value: value)
                .frame(width: 44, height: 180)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MixerSlider: View {
    @Binding var value: Double
    @State private var dragging = false

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let fraction = (value + 12) / 24
            let y = height * (1 - fraction)
            ZStack {
                // DAW-style fader: slot, tick marks, cap.
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.55))
                    .frame(width: 5, height: height)
                ForEach(0...12, id: \.self) { i in
                    Rectangle()
                        .fill(Color.secondary.opacity(i == 6 ? 0.9 : 0.45))
                        .frame(width: i == 6 ? 18 : 12, height: 1)
                        .offset(y: height * CGFloat(i) / 12 - height / 2)
                }
                RoundedRectangle(cornerRadius: 3)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.92), Color(white: 0.72), Color(white: 0.88)],
                            startPoint: .top, endPoint: .bottom))
                    .overlay(
                        Rectangle()
                            .fill(Color.accentColor)
                            .frame(height: 2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color.black.opacity(0.35), lineWidth: 0.5)
                    )
                    .shadow(radius: 2, y: 1)
                    .frame(width: 30, height: 18)
                    .offset(y: y - height / 2)
                    .animation(dragging ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: value)
            }
            .frame(width: geo.size.width, height: height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        dragging = true
                        let f = 1 - min(max(drag.location.y / height, 0), 1)
                        value = (f * 24 - 12).rounded()
                    }
                    .onEnded { _ in dragging = false }
            )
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
struct YouTubeLoginView: View {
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

/// A generated backup file waiting for the share sheet.
private struct ExportFile: Identifiable {
    let url: URL
    var id: String { url.path }
}

/// UIKit share sheet, for sending the backup file
/// to Files / AirDrop / etc.
private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}


struct CustomEQPreset: Codable, Identifiable {
    var id = UUID()
    var name: String
    var bands: [Double]
    var bassBoost: Double
    var preamp: Double

    private enum CodingKeys: String, CodingKey {
        case id, name, bands, bassBoost, preamp
    }

    /// Tolerant decoding: presets saved by older
    /// builds may lack newer fields (bassBoost /
    /// preamp / id). The synthesized decoder failed
    /// the WHOLE array on one such preset, so every
    /// custom preset looked deleted after an update,
    /// and saving a new one then overwrote the old
    /// data for good.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "カスタム"
        bands = try c.decodeIfPresent([Double].self, forKey: .bands) ?? []
        bassBoost = try c.decodeIfPresent(Double.self, forKey: .bassBoost) ?? 0
        preamp = try c.decodeIfPresent(Double.self, forKey: .preamp) ?? 0
    }

    init(name: String, bands: [Double], bassBoost: Double, preamp: Double) {
        self.name = name
        self.bands = bands
        self.bassBoost = bassBoost
        self.preamp = preamp
    }

    /// Presets live in BOTH UserDefaults and a file
    /// in Application Support, written atomically on
    /// every save. Either copy alone is enough to
    /// recover; load merges both so neither an
    /// update nor a defaults reset can silently
    /// drop a preset the other copy still has.
    private static var fileURL: URL? {
        guard let dir = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask).first
        else { return nil }
        return dir.appendingPathComponent("LyricFlow/custom-eq-presets.json")
    }

    private static func decode(_ data: Data?) -> [CustomEQPreset] {
        guard let data,
              let presets = try? JSONDecoder().decode(
                [CustomEQPreset].self, from: data)
        else { return [] }
        return presets
    }

    static func load() -> [CustomEQPreset] {
        let fromDefaults = decode(
            UserDefaults.standard.data(forKey: "customEQPresets"))
        var fromFile: [CustomEQPreset] = []
        if let url = fileURL, let data = try? Data(contentsOf: url) {
            fromFile = decode(data)
        }
        var merged = fromFile
        for preset in fromDefaults
        where !merged.contains(where: {
            $0.id == preset.id
                || ($0.name == preset.name && $0.bands == preset.bands
                    && $0.bassBoost == preset.bassBoost
                    && $0.preamp == preset.preamp)
        }) {
            merged.append(preset)
        }
        // Heal whichever copy was missing/stale.
        if merged.count != fromFile.count
            || merged.count != fromDefaults.count {
            save(merged)
        }
        return merged
    }

    static func save(_ presets: [CustomEQPreset]) {
        guard let data = try? JSONEncoder().encode(presets) else { return }
        UserDefaults.standard.set(data, forKey: "customEQPresets")
        // Flush now: an update/reinstall right after
        // saving must not lose the preset to the
        // defaults daemon's lazy write.
        UserDefaults.standard.synchronize()
        if let url = fileURL {
            try? FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }
    }
}


private struct GlassCapsuleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(.ultraThinMaterial, in: Capsule())
        }
    }
}

/// One selectable app icon. `alternateName` is the asset
/// catalog appiconset name passed to setAlternateIconName
/// (nil restores the primary AppIcon, which carries the
/// light/dark appearances).
struct AppIconChoice: Identifiable {
    let alternateName: String?
    let previewName: String
    let label: String
    var id: String { previewName }

    static let all: [AppIconChoice] = [
        .init(alternateName: nil, previewName: "Default", label: "デフォルト"),
        .init(alternateName: "AppIcon-Pink", previewName: "Pink", label: "ピンク"),
        .init(alternateName: "AppIcon-Orange", previewName: "Orange", label: "オレンジ"),
        .init(alternateName: "AppIcon-Yellow", previewName: "Yellow", label: "イエロー"),
        .init(alternateName: "AppIcon-Emerald", previewName: "Emerald", label: "エメラルド"),
        .init(alternateName: "AppIcon-LightBlue", previewName: "LightBlue", label: "ライトブルー"),
        .init(alternateName: "AppIcon-Purple", previewName: "Purple", label: "パープル"),
        .init(alternateName: "AppIcon-PurpleDark", previewName: "PurpleDark", label: "パープルダーク"),
        .init(alternateName: "AppIcon-Blue", previewName: "Blue", label: "ブルー"),
        .init(alternateName: "AppIcon-Black", previewName: "Black", label: "ブラック"),
        .init(alternateName: "AppIcon-BrownWhite", previewName: "BrownWhite", label: "ブラウン×ホワイト"),
        .init(alternateName: "AppIcon-OrangeWhite", previewName: "OrangeWhite", label: "オレンジ×ホワイト"),
        .init(alternateName: "AppIcon-SkyBlueWhite", previewName: "SkyBlueWhite", label: "スカイブルー×ホワイト"),
        .init(alternateName: "AppIcon-PurpleLight", previewName: "PurpleLight", label: "パープルライト"),
    ]

    /// The Christmas icons, shown in their own
    /// limited-time section in the picker. The red
    /// one is also what the default icon becomes
    /// automatically on 24-25 December.
    static let seasonal: [AppIconChoice] = [
        .init(alternateName: "AppIcon-Christmas", previewName: "Christmas", label: "クリスマス"),
        .init(alternateName: "AppIcon-ChristmasDark", previewName: "ChristmasDark", label: "クリスマスダーク"),
    ]

    static var currentPreviewName: String {
        let current = UIApplication.shared.alternateIconName
        return (seasonal + all).first { $0.alternateName == current }?.previewName ?? "Default"
    }
}

struct AppIconPickerView: View {
    @State private var currentName: String? = UIApplication.shared.alternateIconName
    @State private var errorText: String?

    private let columns = [GridItem(.adaptive(minimum: 76), spacing: 16)]

    /// The limited-time section shows during the
    /// season, and afterwards only while one of its
    /// icons is still selected, so it can be seen
    /// and changed back.
    private var showsSeasonal: Bool {
        SeasonalGreeting.isChristmas
            || AppIconChoice.seasonal.contains { $0.alternateName == currentName }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if showsSeasonal {
                    iconSection(title: "期間限定",
                                choices: AppIconChoice.seasonal,
                                note: "12月24日・25日は、デフォルトのアイコンが自動でクリスマスアイコンに変わります。期間が終わるとデフォルトに戻ります。")
                }
                iconSection(title: "カスタム", choices: AppIconChoice.all, note: nil)
            }
            .padding(20)
            if let errorText {
                Text(errorText)
                    .font(.system(size: 13))
                    .foregroundStyle(.red)
                    .padding(.horizontal, 20)
            }
        }
        .navigationTitle("アプリアイコン")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func iconSection(title: String,
                             choices: [AppIconChoice],
                             note: String?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(choices) { choice in
                    Button {
                        select(choice)
                    } label: {
                        Image("IconPreview-\(choice.previewName)")
                            .resizable()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.accentColor, lineWidth: currentName == choice.alternateName ? 3 : 0)
                            )
                            .overlay(alignment: .bottomTrailing) {
                                if currentName == choice.alternateName {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color.accentColor)
                                        .background(Circle().fill(Color(.systemBackground)))
                                        .offset(x: 6, y: 6)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(choice.label)
                }
            }
            if let note {
                Text(note)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func select(_ choice: AppIconChoice) {
        guard currentName != choice.alternateName else { return }
        // A hand-picked icon is never overridden by
        // the Christmas auto-switch: picking one
        // clears the auto-applied mark, and picking
        // the default during the season opts out of
        // the auto-switch for this year.
        ChristmasIconAutoSwitch.noteManualSelection(choice.alternateName)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        UIApplication.shared.setAlternateIconName(choice.alternateName) { error in
            DispatchQueue.main.async {
                if let error {
                    errorText = "アイコンを変更できませんでした: \(error.localizedDescription)"
                } else {
                    errorText = nil
                    currentName = choice.alternateName
                }
            }
        }
    }
}

/// Settings for the account icon at the top right
/// of every tab: pick a photo, crop it in a circle,
/// or remove it to go back to the YouTube account
/// photo / grey default (the request, 2026-12-22).
struct AccountIconSettingsView: View {
    @ObservedObject private var customIcon = CustomAccountIconStore.shared
    @State private var showPicker = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var cropRequest: AccountIconCropRequest?
    @State private var confirmRemove = false

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    AccountIconView()
                        .scaleEffect(1.6)
                        .frame(width: 58, height: 58)
                    Text(customIcon.image == nil
                         ? "写真を設定すると、各タブの右上に表示されます。"
                         : "設定した写真が、各タブの右上に表示されています。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
                Button(customIcon.image == nil ? "写真を選ぶ" : "写真を変更する") {
                    showPicker = true
                }
                if customIcon.image != nil {
                    Button("カスタム画像を外す", role: .destructive) {
                        confirmRemove = true
                    }
                }
            } header: {
                Text("アカウントアイコン")
            } footer: {
                Text("写真を選ぶと、円形の範囲に合わせて位置と大きさを調整できます。設定した写真は端末内に保存され、YouTubeのアカウント写真より優先して表示されます。外すと元のアカウント写真に戻ります。")
            }
        }
        .navigationTitle("アカウントアイコン")
        .navigationBarTitleDisplayMode(.inline)
        // A plain button plus this modifier: a
        // PhotosPicker view inside a Form can stop
        // responding to taps.
        .photosPicker(isPresented: $showPicker,
                      selection: $pickerItem,
                      matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        cropRequest = AccountIconCropRequest(image: image)
                    }
                }
                await MainActor.run { pickerItem = nil }
            }
        }
        .sheet(item: $cropRequest) { request in
            AccountIconCropView(image: request.image) { cropped in
                customIcon.set(cropped)
            }
        }
        .confirmationDialog("カスタム画像を外しますか？",
                            isPresented: $confirmRemove,
                            titleVisibility: .visible) {
            Button("外す", role: .destructive) {
                customIcon.clear()
            }
            Button("キャンセル", role: .cancel) {}
        }
    }
}

private struct AccountIconCropRequest: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// Circular crop editor: drag to move the photo,
/// pinch (or the slider) to zoom. The area outside
/// the circle is dimmed so the kept range is clear.
/// Confirming renders a 512pt square of exactly
/// what the circle shows.
private struct AccountIconCropView: View {
    let image: UIImage
    var onDone: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero

    /// The diameter of the crop circle, in points.
    private let diameter: CGFloat = 300

    /// The size the photo is drawn at before zoom:
    /// the smallest size that covers the circle.
    private var baseSize: CGSize {
        let aspect = image.size.width / max(image.size.height, 1)
        if aspect >= 1 {
            return CGSize(width: diameter * aspect, height: diameter)
        }
        return CGSize(width: diameter, height: diameter / aspect)
    }

    private var drawnSize: CGSize {
        CGSize(width: baseSize.width * scale,
               height: baseSize.height * scale)
    }

    /// The offset clamped so the photo always covers
    /// the whole circle: no empty edge can show.
    private func clamped(_ value: CGSize) -> CGSize {
        let maxX = max(0, (drawnSize.width - diameter) / 2)
        let maxY = max(0, (drawnSize.height - diameter) / 2)
        return CGSize(width: min(max(value.width, -maxX), maxX),
                      height: min(max(value.height, -maxY), maxY))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("ドラッグで位置を動かし、ピンチで拡大・縮小できます。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: drawnSize.width, height: drawnSize.height)
                        .offset(clamped(offset))
                    // Dim everything outside the circle.
                    Path { path in
                        path.addRect(CGRect(x: -diameter, y: -diameter,
                                            width: diameter * 3,
                                            height: diameter * 3))
                        path.addEllipse(in: CGRect(x: 0, y: 0,
                                                   width: diameter,
                                                   height: diameter))
                    }
                    .fill(Color.black.opacity(0.55),
                          style: FillStyle(eoFill: true))
                    .frame(width: diameter, height: diameter)
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                        .frame(width: diameter, height: diameter)
                }
                .frame(width: diameter, height: diameter)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            offset = clamped(CGSize(
                                width: baseOffset.width + value.translation.width,
                                height: baseOffset.height + value.translation.height))
                        }
                        .onEnded { _ in
                            baseOffset = clamped(offset)
                            offset = baseOffset
                        }
                )
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = min(max(baseScale * value, 1), 5)
                            offset = clamped(offset)
                        }
                        .onEnded { _ in
                            baseScale = scale
                            baseOffset = clamped(offset)
                            offset = baseOffset
                        }
                )

                HStack(spacing: 12) {
                    Image(systemName: "minus.magnifyingglass")
                        .foregroundStyle(.secondary)
                    Slider(value: Binding(
                        get: { Double(scale) },
                        set: { newValue in
                            scale = CGFloat(newValue)
                            baseScale = scale
                            offset = clamped(offset)
                            baseOffset = offset
                        }), in: 1...5)
                    Image(systemName: "plus.magnifyingglass")
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 32)

                Spacer()
            }
            .padding(.top, 24)
            .navigationTitle("アイコンの位置を調整")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        onDone(renderCropped())
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    /// Renders exactly what the circle shows into a
    /// 512x512 square: the drawn photo scaled by
    /// 512/diameter, centred with the same offset.
    private func renderCropped() -> UIImage {
        let side: CGFloat = 512
        let factor = side / diameter
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side), format: format)
        let kept = clamped(offset)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            let rect = CGRect(
                x: side / 2 - drawnSize.width * factor / 2 + kept.width * factor,
                y: side / 2 - drawnSize.height * factor / 2 + kept.height * factor,
                width: drawnSize.width * factor,
                height: drawnSize.height * factor)
            image.draw(in: rect)
        }
    }
}
