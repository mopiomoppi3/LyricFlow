import SwiftUI

struct SettingsView: View {
    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @AppStorage(AppSettings.soundCheckKey) private var soundCheck: Bool = false
    @AppStorage(AppSettings.providerKey) private var lyricsProvider: String = "auto"
    @AppStorage(AppSettings.airPodsNameKey) private var airPodsName: String = ""
    @Environment(\.dismiss) private var dismiss
    @State private var showLog = false
    @State private var logText = ""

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
                        Text("標準").tag("regular")
                        Text("ミディアム").tag("medium")
                        Text("セミボールド").tag("semibold")
                    }
                    Picker("歌詞の提供元", selection: $lyricsProvider) {
                        Text("自動").tag("auto")
                        Text("QQ Music").tag("qq")
                        Text("LyricsPlus").tag("lyricsplus")
                        Text("LRCLIB").tag("lrclib")
                        Text("YouTube Music").tag("ytmusic")
                    }
                    Toggle("歌詞の提供元を表示", isOn: $showProvider)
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
                } header: {
                    Text("再生")
                } footer: {
                    Text("曲ごとの音量のばらつきを揃えます（Apple Musicのサウンドチェックと同じ考え方）。YouTube側のラウドネスデータを使い、音量の大きい曲を少し下げて揃えます。AirPods の名前は、Bluetooth 設定に表示される名前をそのまま入力してください。その名前の機器に接続中は、プレイヤーの出力ボタンが AirPods マークになります（名前を変更している場合用）。")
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
