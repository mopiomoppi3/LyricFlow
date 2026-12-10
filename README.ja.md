<div align="center">

# LyricFlow

### 単語単位の同期歌詞を備えた、iOS向けYouTube Musicクライアント

[English](README.md) · **日本語**

[![License](https://img.shields.io/badge/license-MIT-blue?style=for-the-badge&labelColor=0d1117)](LICENSE)
[![Platform](https://img.shields.io/badge/iOS-17%2B-lightgrey?style=for-the-badge&labelColor=0d1117)](#download)
[![Swift](https://img.shields.io/badge/Swift-SwiftUI-orange?style=for-the-badge&labelColor=0d1117)](#build-from-source)

[**ダウンロード**](#download) · [**機能**](#features) · [**スクリーンショット**](#screenshots) · [**ビルド**](#build-from-source) · [**免責事項**](#disclaimer) · [**ライセンス**](#license)

</div>

> [!IMPORTANT]
> LyricFlowはYouTube、Google、Appleのいずれとも提携・承認・関係を持ちません。利用は自己責任でお願いします。

---

<div align="center">

<h1><a id="screenshots"></a>スクリーンショット</h1>

| ホーム | 新着 | ライブラリ | 検索 |
| --- | --- | --- | --- |
| <img src="docs/screenshots/home.png" width="200"> | <img src="docs/screenshots/new-releases.png" width="200"> | <img src="docs/screenshots/library.png" width="200"> | <img src="docs/screenshots/search.png" width="200"> |

| 検索結果 | アーティスト | 歌詞 |
| --- | --- | --- |
| <img src="docs/screenshots/search-results.png" width="200"> | <img src="docs/screenshots/artist.png" width="200"> | <img src="docs/screenshots/lyrics.png" width="200"> |

</div>

---

<div align="center">

<h1><a id="features"></a>機能</h1>

<table>
  <tr>
    <td width="50%" valign="top">

#### 再生
- YouTube Musicの楽曲を**検索・閲覧・再生**できます。
- ロック画面とコントロールセンターからの操作に対応した**バックグラウンド再生**。
- **キュー、シャッフル、リピート**（全曲／1曲）と、似た曲を自動で追加する**自動再生**。
- 長さを調整できる**クロスフェード**。
- 楽曲のラウドネスに基づく**音量の自動調整**（Sound Check）。
- MVの音源が使われる曲では、同期歌詞がずれないよう**アルバム音源に差し替え**ます。

#### ライブラリと閲覧
- **Apple Music風UI** — ホーム、新着、ライブラリ、検索の4タブ、浮遊ミニプレイヤー、iOS 26ではLiquid Glassタブバー。
- 公式アー写、カスタムロゴ、説明文を表示する**アーティストページ**。
- ジャケットの色に合わせたテーマの**アルバムページ**。
- 端末内に保存される**プレイリスト、お気に入り、再生履歴**。
- 人気曲と公式プレイリストを表示する**ジャンルページ**。

    </td>
    <td width="50%" valign="top">

#### 歌詞
- 歌唱に合わせて行内を進む**単語／音節単位のカラオケハイライト**。
- **複数の提供元** — QQ Music、LyricsPlus、LRCLIB、YouTube Musicの順に取得し、失敗時は次へフォールバックします。
- 曲ごとに提供元とタイミング調整を保存できる**曲ごとの歌詞設定**。
- 長い間奏での**間奏ドット**、カスケードスクロール、周囲の行のぼかしと透明度による遠近表現。
- 取得できる場合は歌詞の最後に**作曲者クレジット**を表示します。
- 行をタップするとその時刻へシークし、手動スクロール中は自動追従を止めます。

#### カスタマイズ
- **アクセントカラー**と外観（システム／ライト／ダーク）。
- **歌詞の文字サイズと太さ**、提供元表示のオン／オフ、全体のタイミング調整。
- 出力先ボタン用の**AirPodsアイコンとデバイス名**の設定。
- 設定画面からの**YouTubeアカウントへのログイン**（任意）。
- 診断用のエラーログ閲覧機能。

    </td>
  </tr>
</table>

</div>

---

<div align="center">

<h1><a id="download"></a>ダウンロード</h1>

</div>

LyricFlowはGitHub Actionsでビルドされた**未署名IPA**として配布しています。App Store版はありません。

1. [Actions](https://github.com/mopiomoppi3/LyricFlow/actions)タブから、最新の成功した**Build unsigned IPA**の実行を開きます。
2. **LyricFlow-unsigned**の成果物をダウンロードし、展開してIPAを取り出します。
3. iloader、SideStore、AltStoreなどのサイドロードツールで、自分のApple IDを使って署名・インストールします。

対応環境：**iOS 17.0以降のiPhone**。

---

<div align="center">

<h1><a id="build-from-source"></a>ソースからビルド</h1>

</div>

リポジトリをクローンして`LyricFlow.xcodeproj`をXcodeで開くか、`main`ブランチへpushするとGitHub Actionsが未署名IPAをビルドします（手動実行も可能です）。バージョンは`project.pbxproj`の`MARKETING_VERSION`で管理しています。

リリース履歴は[CHANGELOG.md](CHANGELOG.md)を参照してください。

### 既知の制限

- 直接URLを持つストリームのみ対応しています。署名付きURLのみの楽曲は再生できません。
- 歌詞のデュエット／背景ボーカル行には未対応です。
- ホームと新着はYouTube Musicの応答形式に依存するため、形式が変更されると表示できなくなることがあります。
- オフライン再生（ダウンロード）には未対応です。

---

<div align="center">

<h1><a id="disclaimer"></a>免責事項</h1>

</div>

LyricFlowは独立した非公式のサードパーティ製音楽プレイヤーです。Google LLC、YouTube Music、Apple Inc.のいずれとも関係ありません。音楽ファイルをホスト・保存することはなく、公開APIまたはユーザー認証済みAPIから直接ストリーム再生します。本ソフトウェアは個人的・教育的な利用を目的としており、利用者は各自の国の著作権法とYouTube利用規約への準拠について責任を負います。

---

<div align="center">

<h1><a id="license"></a>ライセンス</h1>

このプロジェクトは**MIT License**のもとで公開しています。詳細は[LICENSE](LICENSE)を参照してください。

</div>
