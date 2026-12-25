# LyricFlow

LyricFlowは、YouTube Musicからストリーム再生しながら、歌唱に合わせて
音節単位でハイライトされる同期歌詞を表示するiOS向け音楽プレイヤーです。
画面構成はAppleのミュージックアプリに寄せていて、4つのタブ、浮遊する
ミニプレイヤー、そして歌詞が画面いっぱいに広がる再生画面を持ちます。

[English](README.md) · **日本語**

![License: MIT](https://img.shields.io/badge/license-MIT-blue)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-lightgrey)
![SwiftUI](https://img.shields.io/badge/SwiftUI-orange)

> LyricFlowは非公式の個人プロジェクトです。YouTube、Google、Appleの
> いずれとも関係ありません。

## 機能

### ホーム

YouTube Musicのおすすめフィードです。おすすめの曲、アルバム、
プレイリストが並び、曲をタップすると再生、アルバムやプレイリストは
詳細ページが開きます。右上のアカウントボタンから設定を開けます。

<img src="docs/screenshots/home.png" width="320">

### 新着

YouTube Musicから取得した、最近リリースされたアルバムとシングルの
一覧です。タップするとアルバムページが開きます。

<img src="docs/screenshots/new-releases.png" width="320">

### ライブラリ

端末内に保存されるものが集まっています。お気に入りの曲、最近再生した
曲、保存したアルバムとシングル、自分で作るプレイリスト。月間・年間
リプレイもあり、合計の再生時間と、よく聴いた曲・アーティスト・
アルバムの順位を表示します。

<img src="docs/screenshots/library.png" width="320">

### 検索

曲、アルバム、アーティストをまとめて検索し、最も合う結果を先頭に
表示します。下にはJ-Pop、アニメ、K-Pop、ランキングなどのジャンル
カテゴリがあり、それぞれ人気曲と公式プレイリストのページへ進めます。
最近検索された項目も残り、切り替えるとお気に入りと履歴の中だけを
検索できます。

| カテゴリ | 検索結果 |
| --- | --- |
| <img src="docs/screenshots/search.png" width="300"> | <img src="docs/screenshots/search-results.png" width="300"> |

### アーティストページ

アーティストを開くと、写真とロゴ、トップソング、アルバムとシングル、
そしてApple Musicにあれば紹介文が表示されます。背景色はアートワーク
から取り、再生ボタンとお気に入りボタンはロゴの色に合わせます。

<img src="docs/screenshots/artist.png" width="320">

### 再生画面

キュー、シャッフル、リピート、次に再生する曲の一覧、そして上から
引き下げて開く履歴パネルがあります。キューが尽きると似た曲を自動で
追加して再生を続け、曲の切り替わりにはクロスフェードがかかります。
曲ごとの音量差はYouTube側のラウドネスデータで揃えます。MVの音源が
使われる曲では、同期歌詞がずれないようアルバム音源に差し替えて
再生します。再生画面からはアーティスト／アルバムページへの移動、
プレイリストへの追加、曲の共有ができます。バックグラウンド再生と
ロック画面からの操作にも対応しています。

### 歌詞

ハイライトが歌唱に合わせて行の中を進みます。提供元が単語単位の
タイミングを持っていれば、それに追随します。歌詞はQQ Music、
LyricsPlus、LRCLIB、YouTube Musicの順に取得を試み、提供元と
タイミング調整は曲ごとに設定できます。長い間奏では3つのドットが
表示され、現在の行の前後はぼかしで遠ざかります。取得できる場合は
最後の行のあとに作曲者名が出ます。行をタップするとその時刻へ
シークします。

<img src="docs/screenshots/lyrics.png" width="320">

### 設定

アクセントカラー、ライト／ダークの外観、歌詞の文字サイズと太さ、
提供元の選択、音量の自動調整とクロスフェード、AirPodsのアイコン
などを変更できます。YouTubeへのログイン（任意）もここにあり、
キャッシュと履歴の削除、移行用のデータ書き出し／読み込み、診断用の
エラーログ閲覧もできます。

## インストール

App Store版はありません。未署名IPAは
[GitHub Releases](https://github.com/nununununununununununununu/LyricFlow/releases/latest)
からダウンロードできます（GitHubアカウントは不要です）。

**[LyricFlow.ipaをダウンロード](https://github.com/nununununununununununununu/LyricFlow/releases/latest/download/LyricFlow.ipa)**

iloader、SideStore、AltStoreなどのサイドロードツールで、自分の
Apple IDを使って署名・インストールしてください。

### SideStore / AltStore ソース

SideStoreやAltStoreに次のソースを追加すると、アプリ内から
LyricFlowのインストールとアップデートができます。

```
https://raw.githubusercontent.com/nununununununununununununu/LyricFlow/main/altstore.json
```

対応環境はiOS 17.0以降のiPhoneです。

リリース間の開発ビルドは、GitHub Actionsの
[Actions](https://github.com/nununununununununununununu/LyricFlow/actions)タブに
**LyricFlow-unsigned**の成果物として生成されます（成果物の
ダウンロードにはGitHubへのログインが必要です）。

## ビルド

`LyricFlow.xcodeproj`をXcodeで開いてビルドするか、`main`へpushして
GitHub Actionsに未署名IPAを作らせることができます。バージョン番号は
`project.pbxproj`の`MARKETING_VERSION`で管理しています。リリース
ノートは[CHANGELOG.md](CHANGELOG.md)にあります。バージョンは
v17.11.2から3つ区切りです（v17.111は17.11.1、v17.108は17.10.8と
読む形）。バグ修正や細かい改善は3つ目を刻み、10刻みで2つ目が
上がります（17.11.9 -> 17.12.0）。

## 既知の制限

- 署名付きURLでしか取得できないストリームは再生できません。
- デュエットや背景ボーカルの歌詞行は特別な表示をしません。
- ホームと新着はYouTube Musicの応答形式に依存するため、形式が
  変わると表示できなくなることがあります。
- オフライン再生（ダウンロード）には対応していません。

## 免責事項

LyricFlowは音楽ファイルをホスト・保存しません。公開APIまたは
ユーザー認証済みAPIから直接ストリーム再生します。個人的・教育的な
利用を目的としており、利用者は各自の国の著作権法とYouTube利用規約
の範囲で使う責任を負います。

## ライセンス

MIT Licenseです。詳細は[LICENSE](LICENSE)を参照してください。
