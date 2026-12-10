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

#### ホーム
- YouTube Musicの**おすすめフィード** — おすすめの曲、アルバム、プレイリストを表示します。
- 曲をタップで再生、アルバムやプレイリストをタップで詳細ページを開きます。
- アカウントボタンから設定を開けます。

#### 新着
- YouTube Musicから取得した**最新のアルバムとシングル**の一覧。
- タップでアルバムページを開いて再生できます。

#### ライブラリ
- 端末内に保存される**お気に入り、最近再生した曲、保存したアルバム**。
- **自分のプレイリスト** — 作成、並び替え、曲の追加と削除。お気に入りプレイリストも用意しています。
- 保存したアルバムとシングルのグリッド表示。
- **月間・年間リプレイ** — 端末内の再生記録から、合計時間とトップソング／アーティスト／アルバムを表示します。

#### 検索
- **曲、アルバム、アーティスト**をまとめて検索し、最も合う結果を先頭に表示します。
- **ジャンルカテゴリ**（J-Pop、アニメ、K-Pop、ランキングなど）から、人気曲と公式プレイリストのジャンルページへ進めます。
- 最近検索された項目と、お気に入り・履歴を検索するライブラリ検索。

    </td>
    <td width="50%" valign="top">

#### 再生画面
- **キュー、シャッフル、リピート**（全曲／1曲）、次に再生と履歴のパネル。
- 似た曲を自動で追加する**自動再生**と、長さを調整できる**クロスフェード**。
- 楽曲のラウドネスに基づく**音量の自動調整**（Sound Check）。
- MVの音源が使われる曲では、同期歌詞がずれないよう**アルバム音源に差し替え**ます。
- アーティスト／アルバムページへの移動、プレイリストへの追加、曲の共有。
- ロック画面とコントロールセンターからの操作に対応したバックグラウンド再生。

#### 歌詞
- 歌唱に合わせて行内を進む**単語／音節単位のカラオケハイライト**。
- **複数の提供元** — QQ Music、LyricsPlus、LRCLIB、YouTube Musicの順に取得し、失敗時は次へフォールバックします。
- 曲ごとに提供元とタイミング調整を保存できる**曲ごとの歌詞設定**。
- 長い間奏での**間奏ドット**、カスケードスクロール、周囲の行のぼかしと透明度による遠近表現。
- 取得できる場合は歌詞の最後に**作曲者クレジット**を表示します。
- 行をタップするとその時刻へシークし、手動スクロール中は自動追従を止めます。

#### 設定
- **アクセントカラー**と外観（システム／ライト／ダーク）。
- **歌詞の文字サイズと太さ**、提供元の選択と表示切替、タイミング調整、間奏ドットの表示切替。
- 再生オプション：音量の自動調整、クロスフェードの長さ、AirPodsアイコンとデバイス名。
- **YouTubeアカウントへのログイン**（任意）、キャッシュと履歴の削除、エラーログ閲覧。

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
