# Changelog

## v17.25.7

- 間奏の3点ドットの最後の収縮を少し小さくした。膨らみの最大は1.6倍から1.45倍になり、縮む時も最後まで縮み切らず、通常の大きさより少し小さいところ（0.8倍）まで縮んで、そこからフェードアウトして消える形にした。通常の収縮（1.20倍）、中心ドットの位置を基準にした間隔の形、歌詞が出てくるタイミングは変えていない。あわせて、3点ドット全体の位置を4ptだけ左寄りにした。左右に分かれる歌詞行でもドットは今まで通り左側に出て、間隔と形はそのまま全体が少し左へ寄る。

- The interlude dots' final contraction is a little smaller. The swell now peaks at 1.45x instead of 1.6x, and the shrink no longer runs all the way down to nothing: the dots shrink to a little below their resting size (0.8x) and fade out from there. The regular pulse (1.20x), the spacing shape around the fixed middle dot, and the timing of the incoming lyric are unchanged. The whole three-dot row also sits 4pt further left; on left/right part-split lines the dots still appear on the left as before, with the same spacing and shape, just shifted slightly left.

## v17.25.6

- 歌詞の浮きのガタガタを直した。ゆっくりな区間の浮き量が区間の境目でいきなり切り替わっていたので、長く伸ばした最初の1文字だけ最大3.5ptまで浮いて隣が通常の1.3ptのまま、という段差が出ていた。今は浮き量が隣の文字へなめらかに広がり、段差なくつながる。タイミング側の文字数と歌詞本文の文字数がずれる曲では、後ろの方の文字が最後まで浮かなかったので、本文の文字数に合わせて浮く形にした。行が遅れて見えるようになった時も、歌い終わった部分だけが一段高く浮く形ではなく、浮きの斜面そのものが前にずれた形にした。行末の圧縮も緩やかにして、最後の文字の手前で段差が出ないようにした。
- ゆっくりな行では、発光している先端の文字がまだ浮き上がっていない形だったので、浮きの進みを発光に連動させた。ゆっくりな区間ほど浮き上がりが早く進み、浮き量も最大の3.5ptに近いところまで上がる。1文字だけの行・区間では、長さによらず発光しない形にした。浮き量1.3pt（ゆっくりな行は最大3.5pt）、改行、太さ、カスケード、ドットは変えていない。

- The lyric lift no longer sits jagged. The slow-stretch lift amount used to step at every segment boundary, so one held opening character could rise the full 3.5pt beside neighbours at the ordinary 1.3pt. The amount now spreads smoothly over the neighbouring glyphs. On tracks where the timed syllables count fewer characters than the line text carries, the trailing glyphs never lifted at all; the count is now mapped into the text's own units so every glyph takes part. A line that only becomes visible late now draws the lift slope shifted ahead instead of a raised block beside glyphs at rest, and the end-of-line compression eases more gradually so no step opens before the last glyph.
- On a slow line the glowing front glyphs had barely started rising, so the line read as glowing without the large lift. The climb now runs faster the slower the stretch, and the amount rises closer to the full 3.5pt, so the glow and the lift arrive together. A single character never glows, however long it is held. The 1.3pt lift (3.5pt at the slowest), wrapping, glyph weight, cascade and dots are unchanged.

## v17.25.5

- キューパネルの要素を純正の実寸に寄せて小さくした。キューと履歴の行はジャケ写64pt・曲名19pt・アーティスト15ptから、ジャケ写48pt・曲名15pt・アーティスト13ptにし、行の間隔も詰めた。シャッフルなどのピルは高さ50ptから38pt、アイコンは17ptから14ptにした。「再生を続ける」は20ptから15pt、その下の再生元・AutoPlayの行は15ptから13ptにした。ヘッダーの曲名群は歌詞モードと同じ大きさにそろえ、曲名17pt・アーティスト15ptから曲名15pt・アーティスト13ptにした（星21ptと三点リーダー18ptは元から同じ）。ヘッダーのジャケ写70pt、シークバー、再生コントロール、音量、下部ボタンは変えていない。
- 履歴を出す時、上のジャケ写群も同じように動く形にした。今まではヘッダーのジャケ写・曲名・星がスクロールの外にあり、位置を測って追いかけていたので、履歴の行と動きがずれていた。今は開くアニメーションが着地したらヘッダーそのものがスクロールの中身に入り、履歴・ヘッダー・キューが一つの列として一緒に動く。閉じる時はスクロールで動いた位置から戻る。
- キューパネルのスクロールは、開いた時の定位置（ヘッダーが上端、履歴が隠れた位置）と履歴の一番上で軽く引っかかる形にした。近くで止まろうとした時だけその位置に収まり、キューを下へ大きくスクロールする時や履歴を上へたどる時は邪魔をしない。

- The queue panel's pieces now sit at the stock app's measured sizes. Queue and history rows go from 64pt artwork, a 19pt title and a 15pt artist to 48pt artwork, a 15pt title and a 13pt artist, with tighter row spacing. The shuffle/repeat/AutoPlay/crossfade pills go from 50pt tall with a 17pt glyph to 38pt with a 14pt glyph. 再生を続ける goes from 20pt to 15pt and the source/AutoPlay line under it from 15pt to 13pt. The header title block now matches the lyrics-mode header, 15pt title and 13pt artist instead of 17pt and 15pt; the 21pt star and 18pt ellipsis already matched. The 70pt header artwork, the seek bar, the transport controls, the volume row and the bottom buttons are unchanged.
- Pulling the history out now moves every artwork in the panel together. The header artwork, title and star used to sit outside the scroll view and chase its position by measurement, so they drifted against the history rows. Once the opening morph lands, the header itself becomes part of the scroll content, and history, header and queue move as one column; closing travels back from wherever the panel had scrolled the header to.
- The panel scroll now catches gently at its resting places: the header at the top with the history hidden above it, as it opens, and the very top of the history. It only settles onto one when a scroll would come to rest nearby, and stays out of the way of a longer scroll down the queue or up through the history.

## v17.25.4

- 歌詞の動きの引っかかりを直した。スクロール移動は今まで、動き始めの速さが0からいきなりほぼ最速に跳ね上がる形だったので、行が変わるたびに各行が引っかかるように動き出していた。今は速さ0からなめらかに立ち上がり、着地の柔らかさはそのままにした。ハイライトも、フレーズの短い継ぎ目では前後の速さのまま進む形にしたつもりが、実際は継ぎ目の間だけ完全に止まって速さが一瞬で0に落ちていたので、今は継ぎ目を少しゆっくり進んで速さがなめらかにつながる形にした。0.35秒以上の本当の無音では今まで通り止まる。浮き量、改行、太さ、ドット、カスケードの遅れの形は変えていない。
- The lyric motion no longer catches. Scroll travel used to jump from rest to near its fastest speed in the first frame, so every row started with a jerk at each line change; it now eases in from rest with the same soft landing. The highlight likewise still stopped dead across a short phrase seam, its speed falling to zero in one frame, and now creeps through the seam a little slower so the speed joins up smoothly. A real silence of 0.35 seconds or more still brings it to a stop. The lift amount, line wrapping, glyph weight, dots and the cascade delay shape are unchanged.

## v17.25.3

- 開いているタブのアイコンだけを常にアクセントカラーにした。選択中のタブのアイコンにアクセントカラーの画像を使い、選択ピル、未選択タブのアイコン、選択中の文字、検索タブは変えていない。
- The open tab's icon is now always in the accent colour. The selected tab's glyph uses an accent-tinted image, while the selection pill, the unselected tab icons, the selected label and the search tab are unchanged.

## v17.25.2

- 残り時間が0になっても再生時間が増え続ける形を直した。今までは再生位置が表示上の曲の長さを過ぎると、長さそのものが再生位置に合わせて伸びていたので、残りは-0:00のまま左の時間が増えていた。今は曲の長さは再生位置では伸びず、表示する再生時間も曲の長さで止まる。再生とキューは変えていない。
- The elapsed time no longer keeps counting up while the remaining time reads zero. Playback running past the shown duration used to extend the duration itself to follow the playhead, so the remaining time stayed at -0:00 while the elapsed time grew. The duration no longer follows the playhead, and the shown elapsed time stops at the duration. Playback and the queue are unchanged.

## v17.25.1

- 短い歌詞の区間で発光しない形にした。今までは1文字あたりの秒数だけでゆっくりさを判定していたので、2文字を1秒もかけずに歌う区間でも計算上はゆっくりになり、先端が光っていた。今は発光に区間そのものの長さも必要で、1秒未満の区間では光らず、1.5秒以上続くゆっくりな区間で今まで通り光る。浮き、カスケード、改行、太さは変えていない。
- Short lyric stretches no longer glow. Slowness used to come from seconds per character alone, so a couple of characters sung inside a second counted as slow on paper and the front lit up. The glow now also needs the stretch itself to last: nothing under a second, and a slow stretch of a second and a half or more glows as before. The lift, cascade, line wrapping and glyph weight are unchanged.

## v17.25.0

- 歌詞ハイライトがフレーズの継ぎ目で引っかかる形を直した。今までは短い継ぎ目の両端でもハイライトの速さが0まで落ちる形だったので、フレーズの中では勢いよく進み、継ぎ目でほぼ止まり、また勢いよく進む動きになっていた。今は短い継ぎ目では前後のフレーズの速さのまま進み、止まるのは0.35秒以上の本当の無音の時だけにした。浮き、カスケード、改行、太さ、ドットは変えていない。
- The lyric highlight no longer catches at phrase seams. Its speed used to fall to zero at both ends of even a short seam between phrases, so the front surged through each phrase, stalled almost dead at the seam, then surged again. Across a short seam it now keeps the neighbouring phrase speed, and it only eases to a stop for a real silence of 0.35 seconds or more. The lift, cascade, line wrapping, glyph weight and dots are unchanged.

## v17.24.9

- 拡張アートワーク上端の鏡面帯を1.5pt増やした。最小の帯は30ptから31.5ptになり、余り高さがそれより大きい場合も帯は今までより1.5pt高くなる。ぼかし半径2.5ptと表示位置の形は変えていない。
- The mirrored band above the extended artwork is 1.5pt taller. Its minimum goes from 30pt to 31.5pt, and where the leftover height is larger the band is likewise 1.5pt taller than before. The 2.5pt blur radius and the placement shape are unchanged.

## v17.24.8

- Singのボーカル音量が1%から5%のとき、バーが空に見える形を直した。今までは数%の塗りが数ポイントしかなく、カプセルの丸い下端とマイクのアイコンに隠れて見えなかった。今は0より大きい音量では下端に必ず見える高さの塗りが出る。音量操作とレイアウトは変えていない。
- The Sing vocal level bar no longer looks empty at one to five percent. A few percent of fill was only a few points tall and disappeared into the capsule's round bottom clip and the mic glyph; any level above zero now keeps a visible nub of fill at the bottom. The level control and layout are unchanged.

## v17.24.7

- 歌詞長押しの選択画面から、歌詞カードを純正の共有シートで共有する形にした。今まではAirDrop・メッセージ・その他のタイルを押すとカードのプレビュー画面が開き、そこからもう一度共有シートを開いていた。今は「歌詞カードを共有」を押すと、選んだ行（最大12行）を今まで通りの背景とカードで画像にして、ジャケ写と曲名のプレビュー付きでシステムの共有シートが直接開く。曲を共有、問題を報告、行の選択は変えていない。
- Sharing the lyric card from the long-press selection screen now uses the stock share sheet. The AirDrop, Messages and Other tiles used to open a card preview screen, from which the share sheet opened in a second step. Tapping 歌詞カードを共有 now renders the chosen lines (up to twelve) over the same background and card as before and opens the system share sheet directly, with the jacket and title in its preview header. Sharing the song, reporting a problem and line selection are unchanged.

## v17.24.6

- 作成者名が出る曲を増やした。Apple Musicは日本とアメリカのカタログで複数の候補盤を調べ、作曲者・ソングライターに加えて作詞者だけのクレジットも拾う形にした。J-LyricとMusicBrainzは曲名とアーティスト名の表記ゆれ（feat.の位置、シングルやライブなどの尾、表示名と保存名の違い）でも探し、MusicBrainzは作曲に加えてwriter・作詞の関係も拾う。取得先に歌詞サイトUta-NetとGeniusを足し、歌詞プロバイダ側のクレジットも作詞・作曲の組み合わせや作詞だけの形まで読む。前に「クレジットなし」と覚えた曲も新しい経路で探し直す。表示位置とレイアウトは変えていない。どの取得先にもクレジットデータがない曲は、推測では出さない。
- Creator names now show on more songs. Apple Music candidates come from both the Japanese and US catalogues, several releases of a song are tried, and a lyricist-only credit counts when there is no composer or songwriter credit. J-Lyric and MusicBrainz now search title and artist spelling variants -- a featuring credit moving between title and artist, single or live tails, display name versus stored name -- and MusicBrainz also reads writer and lyricist relationships. Uta-Net and Genius join the credit sources, provider credit blocks are read in their combined and lyricist-only forms too, and songs previously remembered as having no credit are looked up again through the wider routes. The display position and layout are unchanged, and a song with no credit data at any source still shows nothing rather than a guess.

## v17.24.5

- アルバムページの拡張アートワークとモーションアートワークは、どちらも曲名の下あたりからグラデーションでぼかして溶ける形にした。今まではモーションが曲名のあたり、拡張アートワークがもっと下から溶け始めていた。表示位置と画質は変えていない。
- On the album page, both the extended artwork and the motion artwork now start their gradient dissolve below the album title, at the same place. The motion video used to start dissolving around the title and the extended still much lower. Artwork placement and quality are unchanged.

## v17.24.4

- 歌詞ハイライトが途中から始まる形を直した。今までは次の行へのスクロールが、行が始まる0.15秒前にフォーカスが移る時から始まっていたので、行が定位置に着く頃にはハイライトがすでに途中まで進んでいた。今は通常の行から次の通常の行へ移る時、スクロールの移動だけを歌い始めの0.5秒前から始め、行が定位置に着いてからハイライトが最初の文字から進む。フォーカスが移る時刻、見た目の切り替え、ハイライトの時刻、浮き、カスケードの形、改行、太さ、ドットは変えていない。間奏ドット、クレジット、重なっている行では今まで通りの動きになる。
- The lyric highlight no longer starts partway across the line. The scroll to the next line used to begin only when the focus flipped, 0.15 seconds before the line started, so by the time the line reached its slot the highlight front was already partway through it. Moving from one ordinary line to the next, the scroll travel now starts half a second before the singing, so the line is on its slot when the highlight sets off from the first character. The focus flip, appearance change and highlight timing are unchanged, as are the lift, the cascade shape, line wrapping, glyph weight and the dots; interlude dots, credits and overlapping lines keep their existing motion.

## v17.24.3

- アルバムへ移動で、ブルーアンビエンスのような先行シングル1曲だけのページが開く形を直した。保存されたアルバム名が曲名そのものだけ、または無い曲は、どの盤から来たか分からないものとして扱い、その曲を含む複数曲の盤（ブルーアンビエンスならUnity）を探して、ページにその曲が入っているのを確認できた場合だけそちらを開く。シングル版として保存された曲（「- Single」の付いた盤名）は今まで通りそのシングルが開き、複数曲の盤が直接見つかった場合もそのまま開く。収録盤が確認できないときは今まで通りシングルが開く。
- Go-to-album no longer lands on the one-track advance single for songs like ブルーアンビエンス. When the stored album name is only the song title itself, or there is none, the track's release is treated as unknown and the multi-track release containing the song (Unity, for ブルーアンビエンス) is looked up and opened only after its page is verified to hold the track. A track stored as a single version, with the edition tail on its release name, still opens that single, a directly matched multi-track release still opens as-is, and the single remains the fallback when no containing album verifies.

## v17.24.2

- アルバムページで再生ボタンが黒のとき（明るいページ）は、アルバム名、アーティスト名、ジャンル行も黒にした。暗いページでは今まで通り白。両脇ボタン、大きさ、影なしは変えていない。
- On light album pages, where the play button is black, the album title, artist name and genre line are now black too. Dark pages keep white text, and the flanking buttons, sizes and shadowless look are unchanged.

## v17.24.1

- お気に入りボタンの2回連続の振動の間隔を広げた。0.12秒から0.20秒にした。星の大きさ、メニュー、モーフは変えていない。
- The favourite button's double haptic tock now has a wider gap, from 0.12 seconds to 0.20 seconds. The star size, the menu and the morph are unchanged.

## v17.24.0

- 歌詞ハイライトで歌った文字が太くなる量をさらに下げた。日本語など非ラテン文字は+0.22から+0.18にした。英語などラテン文字の+0.02、浮き、カスケード、改行は変えていない。
- Sung lyric glyphs take a smaller extra weight step. Non-Latin glyphs go from +0.22 to +0.18; Latin glyphs stay at +0.02, and the lift, the cascade and line wrapping are unchanged.

## v17.23.9

- コンパクト化した直後に右端の検索丸ボタンが一瞬大きく膨らむ形をなくした。検索タブの役割をスクロール状態で切り替える形をやめ、最初から常に検索の役割で固定し、アイコンも標準のsystemImageのままにした。タブ構造が再構築されないので、通常時はバーに一体化し、コンパクト化した時だけ丸ボタンに分かれる動きはシステムが行う。他のタブ、ミニプレイヤー、コンパクト化は変えていない。
- The round search button no longer swells for a moment right after the bar minimizes. The search tab's role is no longer switched with the scroll state: it is fixed as the search role from the start, with the stock system image as its icon. The tab structure never rebuilds, so the system itself runs the motion of the button sitting inside the bar at rest and separating out only while minimized. The other tabs, the mini player and the minimizing behaviour are unchanged.

## v17.23.8

- 進みがゆっくりな歌詞では、文字の浮きを大きくし、ハイライトの先端が発光する形にした。歌う速さ（1文字あたりの秒数）からゆっくりさを判定し、通常の速さでは今まで通り浮き1.3ptで発光なし、ゆっくりなほど浮きが最大3.5ptまで大きくなり、先端の文字が一番強く光って数文字後ろで消える。浮いた文字はそのまま上がったまま。通常の行、カスケード、改行、太さは変えていない。
- Slow-moving lyric lines now lift further and glow at the highlight front. Slowness comes from the singing pace itself (seconds per character): at an ordinary pace the lift stays the plain 1.3pt with no glow, and the slower the stretch, the higher the glyphs rise, up to 3.5pt, with the glow strongest right at the front and fading a few characters behind it. Raised glyphs stay raised. Ordinary lines, the cascade, line wrapping and glyph weight are unchanged.

## v17.23.7

- 英語の歌詞の浮き方を日本語と同じにした。今までは英語は単語ごと、日本語は文字ごとに浮いていたが、英語も文字ごとに浮く形にした。浮き1.3pt、カスケード、改行、太さは変えていない。
- Latin lyric glyphs now lift the same way non-Latin glyphs do. English words used to rise as one piece while Japanese rose character by character; every character now rises on its own. The 1.3pt lift, the cascade, line wrapping and glyph weight are unchanged.

## v17.23.6

- 同期歌詞の編集で、各行を左・右にパート分けできる形にした。編集画面の各行に「自動／左／右」の切り替えがあり、左・右を選ぶとその行がその側に表示され、自動に戻すと取得したパート情報どおりに戻る。追加した行にも同じ切り替えがある。指定は曲ごとに保存され、バックアップにも含まれる。ドットの非表示、行の削除・修正、時刻の編集、行の追加、同時ハイライトは変えていない。
- The synced-lyrics editor can now assign each line to the left or right part. Every row gains an 自動／左／右 (automatic / left / right) switch: left or right pins the line to that side, and automatic hands it back to the fetched part data. Hand-added lines get the same switch. The choice is stored per track and travels with backups. Hiding dots, deleting and correcting lines, time editing, adding lines and simultaneous highlighting are unchanged.

## v17.23.5

- 間奏ドットの普通の収縮の膨らみを小さくした。今までは通常のパルスで最大1.35倍まで膨らんでいたのを、最大1.20倍にした。ドットの間隔の広がりも膨らみに合わせて小さくなり、真ん中のドットの位置は固定のまま。最後の大きな収縮の形と間隔、タイミング、ハイライト、浮きは変えていない。
- The regular interlude-dot pulse swells less. Its peak goes from 1.35x to 1.20x the resting size, with the gaps widening by the matching smaller amount and the middle dot's centre still fixed. The final big contraction's shape and spacing, the timing, the highlight and the glyph lift are unchanged.

## v17.23.4

- 設定「検索タブを分ける」の「コンパクト時のみ」が再び効く形にした。検索の役割は通常時もコンパクト時も分かれた丸いボタンになるため、コンパクト時のみでは、最小化したコンパクト表示の間だけ検索タブにその役割を与え、通常時はバー内の一つのタブに戻す。切り替えはアニメーションなしで行い、アイコンは標準のsystemImageのままなので、コンパクト化の瞬間に検索タブが一瞬膨らむ形にはならない。「常に分ける」「分けない」、他のタブ、ミニプレイヤーの見た目は変えていない。
- The "コンパクト時のみ" choice in the search-tab separation setting works again. The search role separates the tab into its own round button in both bar states, so compact-only now gives the tab that role only while the bar is minimized into the compact row, and keeps it an ordinary tab inside the expanded bar. The switch runs with animations disabled and the icon stays the stock system image, so the search tab does not swell for a moment as the bar minimizes. Always, never, the other tabs and the mini player's look are unchanged.

## v17.23.3

- ジャケ写がMVのサムネイルになっている場所をなくした。曲のジャケ写表示を共通化し、MVの静止画（i.ytimg.com）しか持っていない曲は、アルバムジャケ写が解決するまでプレースホルダーを出し、解決できなければそのままにする。対象は曲の行、ホームのカードとReplayカード、ピン留め、プレイリストのジャケ写とヘッダー、Replay、トップソング、ジャンルページ、キューの行で、プレイヤーとミニプレイヤーも解決が終わる前にMVサムネイルを出さない形にした。アルバムページの曲はページのジャケ写を引き継ぎ、アルバムジャケ写の解決はキャッシュして同じ曲への同時リクエストをまとめ、保存されたアルバム名やアーティスト名の表記ゆれでも見つかるよう候補を広げた。MV音源の差し替え、再生、レイアウトは変えていない。
- Track jackets are never MV thumbnails any more. Track artwork display is shared: a track whose only image is a video still (i.ytimg.com) shows the placeholder until its album artwork resolves, and keeps it if none is found. This covers song rows, the home cards and Replay card, pinned songs, playlist artwork and headers, Replay, top songs, the genre page and queue rows, and the player and mini player no longer show the MV still while resolution is still running. Album-page tracks inherit the page jacket, album artwork resolution is cached with concurrent requests for the same track shared, and its candidates widened so stored album and artist spellings still match. MV audio substitution, playback and layout are unchanged.

## v17.23.2

- ラジオタブの分類を、「気分・シーンのミックス」にまとめる形から、エネルギーミックス、ワークアウトミックス、チルミックスのように、ミックスごとの見出しで分ける形にした。Your Mixesが先頭にある形、発見・新着ミックス、ジャンルミックス、その他のミックス、公式ミックスのジャケ写は変えていない。あわせて、ミックスを押した時は曲が流れ始めるのではなく、そのミックスのプレイリスト画面が開く形にした。再生はプレイリスト画面の再生・シャッフルボタンや曲のタップから始まる。
- The radio tab now groups its mixes under each mix's own heading -- エネルギーミックス, ワークアウトミックス, チルミックス and so on -- instead of collecting them under one 気分・シーンのミックス heading. Your Mixes still leads, and the discovery, genre and other groups and the official artwork are unchanged. Tapping a mix also opens its playlist page instead of starting playback; playing starts from that page's play and shuffle buttons or a track tap.

## v17.23.1

- 単語同期（カラオケハイライト）がない曲では、歌った文字を太くしない形にした。今までは行全体が明るくなる時に太い描画も一緒に出ていたが、単語同期がない行は明るい層も通常の太さのままになる。単語同期がある曲の太さ（英語+0.02、日本語など+0.22）、浮き1.3pt、カスケード、改行は変えていない。
- Lines without syllable timing no longer take the heavier sung rendering. The whole line still lights up, but at the ordinary weight; with syllable timing the sung weight (Latin +0.02, the rest +0.22), the 1.3pt lift, the cascade and line wrapping are unchanged.

## v17.23.0

- 歌詞ハイライトで歌った文字が太くなる量を、日本語などは+0.30から+0.22に下げた。標準の太さからはheavyあたりまで届く増分で、英語の+0.02、浮き1.3pt、カスケード、改行は変えていない。
- The extra weight sung lyric glyphs take is lowered for non-Latin glyphs, from +0.30 to +0.22, reaching around heavy from the standard semibold. Latin glyphs stay at +0.02, and the 1.3pt lift, the cascade and line wrapping are unchanged.

## v17.22.9

- 歌詞のハイライト位置が飛ぶ形を直した。今まではフレーズの区切りごとにハイライトの進む速さが一瞬で変わっていたので、間奏の手前で急に止まったり、次のフレーズに勢いよく入ったりして、位置が飛んだように見えていた。区切りの時刻と文字数はそのままに、速さがなめらかにつながる曲線で進む形にしたので、止まる前は緩やかに減速し、動き出しも徐々に速くなる。あわせて、タイミングが重なって圧縮された区間を今までより広く広げて、数文字を一瞬で横切らない形にし、再生時計とのずれが大きくなった時に描画時刻が一気に跳ぶ形も、ずれを一定の範囲に収める形に変えた。浮き1.3pt、カスケード、改行、太さ、ドットは変えていない。
- The lyric highlight no longer jumps. Its speed used to change in a single frame at every phrase boundary -- halting dead before a gap, then bursting into the next phrase -- so the front's position read as leaping. It now travels on a monotone curve through the same anchor times and character counts, with continuous speed: it eases into a stop and accelerates out of one gradually. Compressed intervals from overlapping timings are also spread wider than before, so several characters are never crossed almost at once, and the drawn sweep time is clamped to a fixed offset from the raw clock instead of snapping back to it once drift passed a threshold. The 1.3pt lift, the cascade, line wrapping, glyph weight and the dots are unchanged.

## v17.22.8

- 歌詞を長押しした時の画面を、ジャケ写と「○行選択済み」「○ / 149 文字」が上に並び、右上に閉じるボタン、歌詞行が丸いカードで並んで選択した行だけ色が付く形にした。下にはAirDrop、メッセージ、その他の共有先と、「曲を共有」「問題を報告」の丸いボタンが並ぶ。共有先を選ぶと今まで通り歌詞カードの画面に進み、最大12行の選択とカードの背景は変えていない。
- Long-pressing a lyric line now opens a selection screen with the jacket, the selected line count and the character count out of 149 at the top, a close button at the top right, and every line as a rounded card with the chosen range filled in colour. AirDrop, Messages and Other sit along the bottom with round Share Song and Report a Problem actions under them. Choosing a destination still leads to the lyric card, and the twelve-line selection limit and the card background are unchanged.

## v17.22.7

- 歌詞ハイライトで歌った文字が太くなる量を、英語はさらに下げ、日本語などはさらに上げた。英語は+0.05から+0.02に、日本語などは+0.15から+0.30にした（太さの上限はblackまで）。英語はもともと一段太い太さで出ていて、太さの軸もなめらかに変わるので小さい増分で足りるが、日本語などの字形は太さが段階的にしか変わらないため、小さい増分ではほとんど同じ太さに見えていた。標準の太さからはheavyからblackの範囲まで届く増分にした。浮き1.3pt、カスケード、改行は変えていない。
- The extra weight sung lyric glyphs take is split further by script: Latin glyphs go from +0.05 to +0.02, and the rest from +0.15 to +0.30, capped at black. Latin already renders one weight step above the base on a continuously interpolated weight axis, so a small step is enough, while the fallback faces behind dense glyphs change in coarser steps and a small increment landed on nearly the same face. From the standard semibold the larger step now reaches the heavy-to-black range. The 1.3pt lift, the cascade and line wrapping are unchanged.

## v17.22.6

- タブバーがコンパクト化する瞬間に検索タブが一瞬大きく膨らむ形を直した。今まではスクロールで最小化した状態に合わせて検索タブの役割を付け外ししていたので、そのたびにタブの構造が作り直されて出現アニメーションが走っていた。役割は設定だけで決めて最初から固定する形にしたので、通常時はタブバーに一体化して並び、最小化した時だけ右端の丸ボタンに分かれる動きはシステムが行う。検索アイコンも画像化したものから標準のsystemImageに変えた。「分けない」設定はそのまま残し、他のタブ、ミニプレイヤー、コンパクト化は変えていない。
- The search tab no longer swells for a moment as the tab bar minimizes. Its search role used to be given and taken away with the minimized state, rebuilding the tab structure each time and replaying an appearance animation. The role is now fixed from the setting alone from the start, so the system itself keeps search inside the expanded bar and separates it into the round button only while minimized. The search icon is also the stock systemImage instead of a rendered image. The "never separate" setting remains, and the other tabs, the mini player and the minimize behavior are unchanged.

## v17.22.5

- プレイヤーのモーションアートワークが、曲名より少し上からぼけ始める形にした。今までは曲名の18pt上から溶け始めていたが、溶け方は枠の下端までの長い直線の変化なので、最初の方はほとんど見えず、画面では曲名を過ぎてから溶けているように見えていた。モーション映像の溶け始めを曲名の40pt上に上げたので、ぼけ始めが曲名の少し上に見える。拡張ジャケ写の溶け始め（曲名の18pt上）、アルバムページのぼかし、表示位置、画質は変えていない。
- Motion artwork in the player now starts blurring out a little above the title. Its dissolve used to start 18pt above the title, but the dissolve is a long linear ramp to the frame's bottom edge whose first stretch is barely visible, so on screen the video stayed sharp past the title and dissolved below it. The motion video's ramp now starts 40pt above the title, putting the visible start of the blur a little above it. The tall still's 18pt start, the album page's blur, the artwork's position and its quality are unchanged.

## v17.22.4

- モーションアートワークの画質を上げた。今までは複数画質のプレイリストをそのまま再生していたので、小さい画質から始まって短いループの間に大きい画質へ上がり切らず、画面いっぱいの表示がぼやけていた。プレイリストの中から一番大きい画質を選んで再生する形にした（平均12Mbps以下の候補がある時はその中で一番大きいもの）。取得に失敗した時は今まで通り元のプレイリストで再生する。表示位置、ぼかし、繰り返しは変えていない。
- Motion artwork plays at full quality now. The multivariant playlist used to be handed to the player as-is, so playback could start on a small rendition and a short loop could finish before adaptive selection climbed to a large one, leaving the full-bleed artwork soft. The largest rendition in the playlist is now chosen directly (the largest at or under 12 Mbps average when one is offered), falling back to the original playlist if that lookup fails. Position, blur and looping are unchanged.

## v17.22.3

- アルバムページのフッターから「Apple Digital Master」の表示を消した。リリース日、曲数と合計時間、レーベルの行と、その下の棚は変えていない。
- The album page footer no longer shows "Apple Digital Master". The release date, track count with total length, label line and the shelves below are unchanged.

## v17.22.2

- アルバムページの曲名、アーティスト名、ジャンルの行、再生ボタンの文字とアイコン、両脇ボタンのアイコンを小さくした。曲名は24ptから21pt、アーティスト名は19ptから16pt、ジャンルの行は13ptから12pt、再生のアイコンは16ptから14pt、文字は18ptから15pt、両脇のアイコンは19ptと20ptから16ptと17ptにした。両脇ボタンの高さは48ptから再生ボタンと同じ44ptに合わせた。色、影なし、配置は変えていない。
- The album page header and action row are smaller: title 24pt to 21pt, artist 19pt to 16pt, the genre line 13pt to 12pt, the play icon 16pt to 14pt with its label 18pt to 15pt, and the flanking icons 19pt and 20pt to 16pt and 17pt. The flanking buttons now stand 44pt tall, matching the play button, instead of 48pt. Colours, the shadowless form and the layout are unchanged.

## v17.22.1

- アルバムページの背景が白やホワイト寄りの明るい色の時は、再生ボタンを黒にした。今までは明るいページでも白いピルのままだった。暗いページでは今まで通り白いピルで、アイコンと「再生」の文字は中抜きのまま。スクロールで上部に張り付く縮小行の再生ボタンも同じ。両脇のボタン、大きさ、影なしは変えていない。
- The album page's play button is black when the page background is white or white-leaning. It stayed a white pill even on a light page; on a dark page it remains the white pill, with the icon and the 再生 label knocked out of the fill either way. The compact row that pins to the top on scroll matches. The flanking buttons, sizes and shadowless form are unchanged.

## v17.22.0

- 同じ曲名の違う曲が再生される形を直した。アルバム音源への差し替え候補は、アーティストが保存されていない曲では曲名だけで通っていたのを、アーティストの一致が取れない候補は採用しない形にした。アルバム名が同じことでの救済と、曲名の一部が一致する候補は、曲名が完全一致し長さも合う時だけにした。アルバムページから拾う候補も、アーティストの一致がどこにもない時は自分のアルバム名と長さの一致を必須にした。Premium限定曲の代わり音源は、曲名を含むだけの動画ではなく、曲名が完全一致するかアーティスト本人のチャンネルのものだけにした。カタログ曲の解決でも長さが大きく違う候補は外す。あわせて、以前の緩い判定で保存された差し替え先キャッシュを破棄する形にした。MV差し替えで確認済みアルバム音源だけを採用する形と、再生失敗からの回復は変えていない。
- A same-titled different song no longer plays in place of the wanted one. Album-audio substitution candidates used to pass on title alone when no artist was stored; a candidate whose artist cannot be agreed is no longer taken. The same-album-name rescue and partial-title candidates now also need the exact title and a matching length, and a track pulled from an album page with no artist agreement anywhere needs the track's own album name plus a matching length. A stand-in for a Premium-only track must now carry the exact title or come from the artist's own channel, not merely contain the song name, and catalog resolution drops candidates whose length is far off. Cached substitutions saved under the looser matching are discarded. Confirmed-album-audio-only MV substitution and playback-failure recovery are unchanged.

## v17.21.9

- プレイヤーの曲名スクロールが途中で引っかかる形を直した。今まではスクロールの途中で左端のぼかしを切り替えるために起きて状態を変えていて、表示幅が変わるたびにスクロールを最初からやり直していた。ぼかしの出入りもスクロール開始時にまとめて予約する形にし、幅が変わっても収まる／はみ出すの境目を越えた時だけ開始・停止する形にした。同じ行のまま親画面が再描画されても、流れているスクロールには触らない。曲名・アーティスト名の大きさ、プレイヤーの配置、ミニプレイヤーの同時開始と収まる行が止まる形は変えていない。
- The player title marquee no longer catches partway through its scroll. It used to wake mid-scroll to switch the left edge fade, and any viewport width change restarted the scroll from the beginning. The fade in and out are now scheduled when the scroll starts, a width change only starts or stops the loop when the line crosses between fitting and overflowing, and a parent re-render with the same line leaves the running scroll untouched. Title and artist sizes, the player layout, and the mini player's shared start with fitting lines standing still are unchanged.

## v17.21.8

- LRCLIBの単語同期（カラオケの進むハイライト）が読み込まれる形にした。単語ごとのタイミングはsyncedLyricsではなくlyricsfileに入っているのに、今まではsyncedLyricsだけを読んでいたので、hasWordSyncの曲でも行同期のままになっていた。lyricsfileの単語タイミングを読む形にし、単語同期の候補を行同期の候補より優先する。あわせて、feat.の表記ゆれ（曲名側の「(feat. asmi)」、アーティスト側の「feat. asmi」や「、asmi」）でも同じ曲として一致する形にした。他の提供元、左右振り分け、ハイライトの見た目は変えていない。
- LRCLIB word sync (the progressing karaoke highlight) loads now. Per-word timing lives in the lyricsfile field, not in syncedLyrics, and only syncedLyrics was being read, so even hasWordSync entries arrived line-timed. The lyricsfile word timings are parsed and a word-timed entry now outranks a line-timed entry of the same song. Featuring-credit spellings also match across their shapes ("(feat. asmi)" in the title, "feat. asmi" or "、asmi" in the artist). Other providers, the left/right part split and the highlight's look are unchanged.

## v17.21.7

- Singで、分離できているのに簡易モードになって声が残る形を直した。再生側の位置合わせは、短いバッファでの相関と残留エネルギーの条件が厳しくてロックしないことがあり、その間はずっと簡易モードのままだった。条件を実態に合わせて緩め、再探索の間隔も短くし、ボーカルを少しだけ下げた状態でも位置合わせと状態表示がAI分離として出る形にした。信頼度の低下も遅くしたので、合唱や伴奏の強い一瞬でAIから簡易モードへ落ちにくくなった。残る声については、簡易モードの横方向の帯域を10%から4%へ、AI分離後の掃除を歌唱中は横方向8%から4%へ、フレーズの間は真ん中15%・横方向30%から8%・15%へ下げ、歌唱判定も弱い声で効く形にした。Singボタン、バー、モデル選択、beta表示、プレイヤーの配置は変えていない。
- Sing no longer sits in simple mode with the vocal still audible after separation has finished. The playback-side alignment lock demanded a correlation and residual-energy drop that short tap buffers often could not meet, so it never locked and simple mode covered the whole song; the thresholds now match what short buffers can show, the search retries sooner, and alignment plus the mode display also work when the vocal is only partly lowered. Stem trust also decays more slowly, so a loud chorus or accompaniment passage no longer drops AI back to simple mode. For the remaining vocal, simple mode's side band goes from 10% to 4%, the post-subtraction cleanup from 8% to 4% on the side band while singing and from 15% / 30% to 8% / 15% between phrases, and the singing gate now reaches full strength on quieter vocals. The Sing button, bar, model choice, beta notice and player layout are unchanged.

## v17.21.6

- 歌詞の1行9文字制限を、日本語だけの行だけに適用する形にした。英語が入っている行は文字数で制限せず、画面幅に収まるところまで1行に入れてから折る。日本語だけの行の9文字制限、10文字以下を1行にする形、言葉の途中で切らない改行、浮き、カスケード、太さは変えていない。
- The nine-character lyric row cap now applies only to Japanese-only lines. A line containing English is no longer capped by character count and fills the available width before folding. The nine-character cap and ten-character single-row allowance on Japanese-only lines, word-whole breaks, glyph lift, cascade and sung-glyph weight are unchanged.

## v17.21.5

- 歌詞ハイライトで歌った文字が太くなる量を、英語と日本語で分けた。今まではどちらも同じ+0.10だったのを、英語は+0.05に下げ、日本語などは+0.15に上げた。英語はもともと一段太い太さで出ているので、ハイライトでさらに太くなる量は小さくて済み、日本語ははっきり太くなったのが分かる量にした。浮き1.3pt、カスケード、改行は変えていない。
- The extra weight sung lyric glyphs take is now split by script. It was +0.10 for everything; Latin glyphs now take +0.05 and the rest +0.15. Latin already renders one weight step above the base, so its highlight step can be the smaller one, while Japanese glyphs now bolden by an amount that reads clearly. The 1.3pt lift, the cascade and line wrapping are unchanged.

## v17.21.4

- 複数アーティストの表示を「ILLIT、HANA」のような「、」区切りから「ILLIT & HANA」のような「 & 」区切りにした。表示だけの変更で、保存されているアーティスト名、検索、マッチングは変えていない。feat.の名前をアーティスト名に出さない形もそのまま。
- Several artists now show joined with " & " ("ILLIT & HANA") instead of 、. Display only: the stored artist name, searching and matching are unchanged, and a featuring credit still stays out of the shown name.

## v17.21.3

- キュー画面で、履歴が上のジャケ写よりも上に隠れる形にした。パネル全体が1つのスクロールになり、開いた直後は再生中の曲のヘッダーから見えて、下に引くと「履歴」と過去の曲がジャケ写の上から出てくる。ジャケ写・曲名・星と三点リーダーはスクロールに付いて動く。キューの曲、ピル、「再生を続ける」、おすすめ、再生コントロールは変えていない。
- In the queue panel, the history now hides above the artwork. The whole panel scrolls as one column, opening at the playing track's header; pulling down brings the History heading and past tracks out from above the artwork, and the artwork, title and star/menu travel with the scroll. The queued tracks, pills, Continue Playing heading, recommendations and playback controls are unchanged.

## v17.21.2

- AutoPlayボタンを押した時のキュー画面を、∞ピルが白くアクティブになり、「再生を続ける」の下に「同じようなミュージックを AutoPlay 中」と出て、おすすめの曲がキューの続きとしてジャケ写・曲名・アーティスト・ドラッグハンドルの大きな行で並ぶ形にした。AutoPlay中はおすすめの曲だけの見出しは出さず、更新ボタンは見出しの行に置いた。AutoPlayを切ると今までの形（再生元のアルバム名とおすすめの曲の見出し）に戻る。キューの移動・削除・消去、おすすめの曲の再生・次に再生・キューに追加、再生コントロール、歌詞モード、プレイヤーの配置は変えていない。
- The queue panel with AutoPlay on now follows the stock form: the infinity pill lights up white, "同じようなミュージックを AutoPlay 中" sits under the Continue Playing heading, and the recommended tracks continue the queue as the same large artwork/title/artist rows with a drag handle, with no separate recommendations header and the refresh button moved into the heading row. Turning AutoPlay off brings back the source album line and the recommendations header. Moving, removing and clearing the queue, playing a recommendation or sending it to play next or the queue, the playback controls, lyrics mode and the player layout are unchanged.

## v17.21.1

- キューボタンを押した時の画面を、再生中の曲の下にシャッフル／リピート／自動再生／クロスフェードのピルが並び、「再生を続ける」と再生元のアルバム名の下にキューの曲がジャケ写・曲名・アーティスト・ドラッグハンドルで並ぶ形にした。ピルは横幅いっぱいに広がって高さも増し、キューの行はジャケ写64pt・曲名19ptになった。履歴、おすすめの曲、キューの移動・削除・消去、再生コントロール、歌詞モード、プレイヤーの配置は変えていない。
- The queue panel now follows the stock form: the four playback pills sit under the playing track, then a Continue Playing heading with the source album under it, and the queued tracks as larger rows with artwork, title, artist and a drag handle. The pills stretch across the row and stand taller, and queue rows use 64pt artwork with 19pt titles. History, recommendations, moving, removing and clearing the queue, the playback controls, lyrics mode and the player layout are unchanged.

## v17.21.0

- アルバムへローカルの曲を追加する画面で、ボタンの文字が見える色にした。暗いアルバムページの白い色がシートにも引き継がれて、「ファイルから追加」と「完了」が白地に白で見えなくなっていた。追加画面ではアクセントカラーで出す形にしたので、ファイルの取り込みも、既存のローカルの曲の付け外しもそのまま使える。アルバムページ、ローカルの曲一覧、再生は変えていない。
- The buttons on the add-local-tracks-to-album sheet are visible again. The dark album page's white tint carried into the sheet, so "ファイルから追加" and "完了" drew white on white. The sheet now uses the accent colour for its own controls, so importing files and attaching or detaching existing local tracks work as shown. The album page, the local-track list and playback are unchanged.

## v17.20.9

- ライブラリのピン留めグリッドの曲名を太く、小さくした。今までは15ptの通常の太さだったのを、13ptのsemiboldにした。ジャケ写、3列グリッド、最大9個、タップで再生、長押しで解除は変えていない。
- The titles in the library's pinned grid are bolder and smaller. They were 15pt at regular weight and are now 13pt semibold. The artwork, the three-column grid, the nine-pin limit, tap to play and long press to unpin are unchanged.

## v17.20.8

- 検索画面右上のアカウントアイコンを直した。下に別のLiquid Glassの円を足す形をやめ、アカウントアイコン自体にLiquid Glassの円を付け、その円をアイコンより2pt大きい38ptにした。アイコン自体の大きさは36ptのまま。検索欄、ジャンル、タブバー、ミニプレイヤー、他のタブのアカウントアイコンは変えていない。
- The account icon at the top right of the search screen is fixed. The separate Liquid Glass circle below it is gone; the account icon itself now sits in a Liquid Glass circle 2pt wider than the icon, 38pt around the unchanged 36pt icon. The search field, genres, tab bar, mini player and the account icons on the other tabs are unchanged.

## v17.20.7

- アルバムページで再生中の曲の曲名を太くするのをやめた。再生中の行も他の行と同じ太さで、番号の表示はそのまま。「ディスク2」のローカル曲の行も同じ。棚、フッター、再生ボタンは変えていない。
- The playing track's title on the album page is no longer semibold. Its row now matches every other row's weight, with the track number shown as before; the Disc 2 local-track rows match too. The shelves, footer and play button are unchanged.

## v17.20.6

- アルバムページの再生ボタンとその左右のボタン（シャッフルと追加／チェック）から影を外した。スクロールで上部に張り付く縮小行のボタンも同じく影なし。色、大きさ、位置、タイトル、アーティスト名、説明文は変えていない。
- The album page's play button and the buttons flanking it (shuffle and add/check) no longer cast a shadow. The compact row that pins to the top on scroll is shadowless too. Colours, sizes, positions, the title, artist name and description are unchanged.

## v17.20.5

- 開いているタブのピル（選択中のタブの背景）をアクセントカラーにした。iOS 26の標準タブバーでは選択インジケーターにアクセントカラーを付け、それより前の浮遊タブバーでは選択中のピルの塗りをアクセントカラーの薄い色にした。選択中のアイコンと文字の色、タブバーの形、未選択タブの色は変えていない。
- The open tab's pill, the background behind the selected tab, now takes the accent colour. On the iOS 26 system tab bar the selection indicator is tinted with the accent colour, and on the earlier floating tab bar the selected pill's fill is a pale wash of it. The selected icon and label colours, the tab bar's shape and the unselected tabs' colours are unchanged.

## v17.20.4

- アルバムページの両脇のボタン（シャッフルと追加／チェック）の色を変えた。今までは真ん中の再生ボタンと同じ白い円でアイコンが中抜きだったのを、ページの色が透けて見える半透明の薄い円に白いアイコンにした。スクロールで上部に張り付く縮小行の両脇も同じ色。大きさ48pt（縮小行は44pt）と位置、真ん中の再生ボタン（白で中抜き）、タイトル、アーティスト名、説明文は変えていない。
- The album page's flanking buttons (shuffle and add/check) changed colour. They were white circles with knocked-out glyphs like the play pill; they are now translucent pale circles with white glyphs, the page colour showing through the fill. The compact row that pins to the top on scroll matches. Their 48pt size (44pt in the pinned row) and position, the white knocked-out play pill, the title, artist name and description are unchanged.

## v17.20.3

- ラジオタブでも右上にアカウントアイコンが出る形にした。今まではホーム、新着、ライブラリ、検索にはタイトルと同じ行にアイコンがあったのに、ラジオだけタイトルだけだった。アイコンを押すと他のタブと同じく設定が開く。ラジオの中身、Your Mixes、カテゴリ、タブバー、ミニプレイヤーは変えていない。
- The radio tab now shows the account icon at the top right like every other tab. Home, New, Library and Search already had it on the title row; radio had the title alone. Tapping it opens Settings, same as the other tabs. The radio content, Your Mixes, the categories, the tab bar and the mini player are unchanged.

## v17.20.2

- アルバムページの説明文の文字を16ptから14ptに小さくした。「さらに表示」で開く形、タイトル、アーティスト名、サブ情報、再生ボタン、棚、フッターは変えていない。
- The album page's description text is smaller, 14pt instead of 16pt. The expand button, title, artist name, sub-info, play button, shelves and footer are unchanged.

## v17.20.1

- 既存のアルバムにもローカルの曲を追加できるようにした。アルバムページ右上のメニューの「ローカルの曲を追加」から、端末内の音声ファイルを取り込んでそのアルバムの曲として追加したり、すでに取り込んであるローカルの曲を選んで付けたりできる。追加した曲はアルバムの曲リストの末尾に「ディスク2」として並び、アルバムの再生・シャッフルにも含まれ、その曲をタップするとアルバム全体をキューにして再生する。曲数と合計時間にも含まれる。アーティスト名やジャケ写がない曲はアルバムのものを使う。行のメニューや追加画面でこのアルバムから外すこともできる。アルバムページの棚・フッター・再生ボタン、ローカルの曲一覧、再生、キューは変えていない。
- Local tracks can be added to an existing album now. From the album page's top-right menu, Add Local Tracks imports audio files straight onto that album, or attaches tracks already in the local list. Added tracks sit at the end of the album's track list under Disc 2, are included in the album's play and shuffle and in its track count and total length, and tapping one plays the whole album as its queue. A track with no artist or jacket of its own takes the album's. A track can be taken off the album again from its row menu or the add screen. The album page's shelves, footer and play button, the local tracks list, playback and the queue are unchanged.

## v17.20.0

- 検索画面の右上のアカウントアイコンの下に、Liquid Glassの円を追加した。円はアカウントアイコンと同じ36ptで、中のバーと再生のアイコンだけ20ptと2pt大きくした。検索欄、ジャンル、タブバー、ミニプレイヤーは変えていない。
- A Liquid Glass circle now sits under the account icon at the top right of the search screen. The circle is the same 36pt as the account icon, with the bar-and-play glyph inside it at 20pt, 2pt larger. The search field, genres, tab bar and mini player are unchanged.

## v17.19.9

- ローカルの曲を追加できるようにした。ライブラリ上部の新規プレイリストのピルにある追加ボタン（arrow.up.document）から端末内の音声ファイルを選ぶと、アプリ内にコピーして取り込み、ファイルのタグから曲名・アーティスト・アルバム・長さ・ジャケ写を読み取る。取り込んだ曲はライブラリの「ローカルの曲」に並び、タップでそのまま再生でき、キュー・お気に入り・ピン留め・プレイリスト・Sing・歌詞も通常の曲と同じように使える。ファイルアプリから音声ファイルをLyricFlowで開いても追加できる。再生できない形式のファイルは取り込まず、その旨を表示する。一覧でスワイプして消すと取り込んだファイルも一緒に消える。既存の再生、キュー、おすすめ、検索、歌詞は変えていない。
- Local tracks can be added now. The add button (arrow.up.document) in the new-playlist pill at the top of the library opens the file picker; picked audio files are copied into the app, with title, artist, album, length and jacket read from the file's own tags. Imported tracks sit under Local Tracks in the library and play like any other track, queue, favourites, pins, playlists, Sing and lyrics included. Opening an audio file with LyricFlow from the Files app adds it too. A file in a format that cannot play is not imported, and the app says so. Swiping a row away deletes the imported copy with it. Existing playback, the queue, recommendations, search and lyrics are unchanged.

## v17.19.8

- ピン留めした曲がライブラリページの最上部に、ジャケ写と曲名の3列グリッドで並ぶ形にした。最大9個までで、10個目をピン留めすると一番古いものが外れる。タップするとピン留めした曲の並びをキューにして再生し、長押しでピン留めを解除できる。今までは下の2列グリッドにお気に入りやプレイリストと混ざって、個数の上限もなかった。ライブラリの他の項目（プレイリスト、アーティスト、アルバム、曲等）とピン留めの保存形式は変えていない。
- Pinned songs now sit at the very top of the library page in a three-column grid of artwork over title, at most nine of them; pinning a tenth lets the oldest one go. Tapping one plays the pinned row as its queue, and a long press unpins it. They used to be mixed into the two-column grid below with the favourites and playlists, with no limit on how many there were. Every other library row and the way pins are stored are unchanged.

## v17.19.7

- 歌詞モードの三点リーダーメニューの上二つ（お気に入りと共有）を直した。今まではパレット表示で、小さいアイコンだけが離れて出て、文字もなかった。今はアイコンの下に「お気に入り」「共有」の文字が付いたタイルが横に並ぶ形。お気に入り済みの時は斜線付きの星ではなく、塗りつぶした星が出る。メニューの他の項目と順番、暗いメニュー、星21pt・太さmedium、三点リーダー18ptは変えていない。
- The top two items of the lyrics-mode ellipsis menu (favourite and share) are fixed. They used to render as a palette: two small symbols floating far apart with no labels, and a slashed star when the track was already a favourite. They now sit side by side as tiles with the symbol above its label, and a favourited track shows a filled star. Every other menu item and its order, the dark menu, the 21pt medium-weight star and the 18pt ellipsis are unchanged.

## v17.19.6

- プレイヤーのお気に入りボタン（星）を押した時の振動を2回連続にした。星の大きさ21pt・太さmedium、三点リーダー、歌詞モードへの移動、メニューは変えていない。
- Tapping the player's favourite star now gives two haptic tocks in quick succession instead of one. The star's 21pt size and medium weight, the ellipsis, the move into lyrics mode and the menu are unchanged.

## v17.19.5

- 歌詞カスケードの遅れの曲線を変えた。今までは反比例みたいな形で、下の行に行くほど行ごとの遅れの差が小さくなり、下の3行くらいがほぼ同時に動き出していた。今は下に行くほど差が大きくなる形で、フォーカスのすぐ下は約0.06秒、5行下と6行下の間は約0.08秒、9行下と10行下の間は約0.10秒の差が付く。遅れ自体は1行下で約0.06秒、5行下で約0.34秒、10行下で0.80秒。浮き1.3pt、通った文字の太さ、改行、ハイライト、スクロール量、歌詞モードに入った最初の着地でカスケードしない形は変えていない。
- The lyric cascade delay curve changed shape. It used to saturate, so the step between neighbouring rows shrank further down and the bottom few rows started almost together. The step now widens with distance: about 0.06s between the focus and the row below it, about 0.08s between the fifth and sixth rows down, and about 0.10s between the ninth and tenth. The delay itself is about 0.06s one row down, 0.34s five rows down and 0.80s ten rows down. The 1.3pt glyph lift, sung-glyph weight, line breaks, highlight, scroll distance and the no-cascade first landing into lyrics mode are unchanged.

## v17.19.4

- 10文字以内の歌詞は、1行に収まる場合は折り返さず1行で出す形にした。10文字を超える歌詞は今までどおり1行最大9文字で、単語や活用の途中で切れない改行位置を選ぶ。浮き1.3pt、通った文字の太さ、カスケード、ハイライト、左右振り分け、翻訳は変えていない。
- A lyric line of ten characters or fewer now stays on one row when it fits the width, instead of folding at the nine-character cap. Longer lines still fold at nine characters a row, at breaks that keep words and inflections whole. The 1.3pt glyph lift, sung-glyph weight, cascade, highlight, left/right part split and translation are unchanged.

## v17.19.3

- 歌詞の改行が単語や活用の途中で切れる問題を直した。1行最大9文字はそのままに、行全体で改行位置を評価する形に変え、単語・フレーズ・助詞の切れ目を優先し、「難しい」を「難し／い」、「笑い合えれば」を「笑い合えれ／ば」、「わからない」を「わ／からない」のように切る改行は、行のバランスより強く避ける。助詞と同じ仮名で始まる言葉（「わからない」「なんだかんだ」等）は助詞が次の行に残ったものとして扱わない。浮き1.3pt、通った文字の太さ、カスケード、ハイライト、左右振り分け、翻訳は変えていない。
- Lyric line breaks no longer cut through words or inflections. The nine-character cap is unchanged, but break positions are now scored across the whole line: word, phrase and particle boundaries win, and breaks such as 難し／い, 笑い合えれ／ば or わ／からない cost far more than any gain in row balance. A content word that merely begins with a kana that can also be a particle （わからない, なんだかんだ) is not treated as a stranded particle. The 1.3pt glyph lift, sung-glyph weight, cascade, highlight, left/right part split and translation are unchanged.

## v17.19.2

- 設定に「アップデート」の欄を追加した。開くと新しいバージョンが公開されているかを確認し、「アップデートを確認」で今すぐ確認し直せる。新しいバージョンがあるときはインストール方法を選べる。SideStoreでインストール／TrollStoreでインストールでは、それぞれのアプリが開いてそのIPAのインストールが始まる。IPAをダウンロードでは、アプリ内でそのままダウンロードして（進み具合も出る）、完了後に保存先や共有先を選べる。更新ポップアップのボタンも「インストール」になり、押すとこの設定画面が開いてインストール方法を選べる形にした。更新通知、スキップ、あとでの仕組みは変えていない。
- Settings gained an Update page. Opening it checks whether a newer version is published, and the check button runs the check again on the spot. When a newer version exists, the install method can be chosen there: installing with SideStore or with TrollStore opens that app on the release IPA, and downloading the IPA fetches it inside the app with progress shown, then offers the share sheet to save or send it on. The update popup's button is now Install, and tapping it opens this settings page with the install choices. Update notifications, skipping a version, and remind-later are unchanged.

## v17.19.1

- 歌詞の文字が浮く量を1.7ptから1.3ptにした。浮きの斜面、英語は1単語単位で上がる形、行末の圧縮、通った文字の太さ、カスケード、1行最大9文字の改行は変えていない。
- The lyric glyph lift is smaller, 1.3pt instead of 1.7pt. Its slope, Latin words rising as one word, the line-end compression, the sung glyphs' extra weight, the cascade and the nine-character line cap are unchanged.

## v17.19.0

- たまに再生失敗が復活して、クライアントを変えてアプリを再起動しないと直らない問題を直した。原因は、POトークン系クライアントが返したURLをそのまま採用していたことで、セッションが古くなるとURLが1MiBで打ち切られ、ダウンロードが途中で403になって再生失敗になっていた。再起動で直っていたのは、POセッションとvisitorが新規に取り直されるため。今はトークン系クライアントのURLもvisionOSと同じく1MiB先をプローブし、打ち切られるURLは採用せず次のクライアントを試す。全クライアントで取得できない時は、POセッションとvisitorを捨てて新規に取り直してからもう一度全クライアントを試すので、再起動なしで復旧する。ダウンロードが失敗した時も、今まではvisionOSの時だけ再解決していたのを、失敗したクライアントを避けて別クライアントで再解決する形にした。MV差し替え、キュー、おすすめ、検索、歌詞、背景は変えていない。
- Playback no longer strands itself in the failure state that only changing the client and relaunching used to clear. URLs from the PO-token clients were accepted as returned, so once the session behind them went stale the URL was capped at 1 MiB, the download died partway with a 403, and playback failed; relaunching helped only because it minted a fresh PO session and visitor id. Token-client URLs are now probed past the 1 MiB cap exactly like the visionOS stream, a capped URL is passed over for the next client, and when every client fails the PO session and visitor id are dropped and minted afresh before one more pass over all clients, so recovery happens without a restart. A failed download also re-resolves through a different client now, where before only a visionOS failure did. The MV substitution, queue, recommendations, search, lyrics and background are unchanged.

## v17.18.9

- 設定「データと情報」の容量表示を数字にした。0の項目が「Zero KB」ではなく「0 KB」と出る。容量の内訳、合計、削除の動作、設定画面の他の項目は変えていない。
- Storage sizes in Settings now always show digits. An empty item reads "0 KB" instead of "Zero KB". The breakdown, the total, clearing behaviour and every other settings row are unchanged.

## v17.18.8

- 年間リプレイは年末（12月）に今のカード形式で出し、それ以外の時期は月間リプレイをプレイリストにした。12月はホームのカードが「Replay'26」で、タップすると全画面の年間リプレイが開く。1月から11月はカードが「○月のリプレイ」になり、タップするとその月のトップソングのプレイリストが開く。プレイリストの一覧にも同じ月間リプレイが並ぶ。月間プレイリストは再生・シャッフルでき、曲はスワイプで消せない。リプレイ以外の画面、再生、キュー、おすすめ、検索は変えていない。
- The yearly Replay now appears in its card form at year end, and in every other month the monthly Replay is a playlist. In December the home card reads "Replay'26" and opens the full-screen yearly Replay; from January to November the card reads as that month's Replay and opens a playlist of the month's top songs, which also sits in the playlist list. The monthly playlist plays and shuffles like any other, and its tracks cannot be swiped away. Every other screen, playback, the queue, recommendations and search are unchanged.

## v17.18.7

- 拡張アートワーク／モーションアートワークのアルバムページのスクロール時の挙動を、アーティストページのヒーロー写真と同じにした。最初の72ptはページと一緒に上がり、そこで引っかかって止まり、その後260ptでぼかしが半径24まで強くなって消えていく。アルバムページだけぼかしが90pt遅れて始まり半径10までしか効かなかった形をやめ、ぼかしもフェードもアーティストページと同じ進行にした。引っ張った時の伸ばし、鏡面の帯、下端の位置、タイトル周りのぼかし、曲リスト、棚、フッターは変えていない。
- The extended and motion artwork on the album page now behaves on scroll exactly like the artist page's hero photo. It rises with the page for the first 72pt, catches and stays there, then over the next 260pt blurs to a radius of 24 and fades away. The album page's later, weaker blur -- starting 90pt after the catch and reaching only radius 10 -- is gone; blur and fade now run on the same progress as the hero. The pull-down stretch, the mirrored top strip, the artwork's bottom edge, the title-area dissolve, the track list, the shelves and the footer are unchanged.

## v17.18.6

- アーティストページのヒーロー写真下部のぼかしを弱くした。段階ぼかしの半径は2ptと7ptから1ptと3.5ptになり、下端へ向けて写真の輪郭が今までより残る。ぼかしの始まる位置、背景色、グラデーション、ロゴまわり、スクロール時の引っかかりとフェード、引っ張った時の伸ばしは変えていない。
- The blur along the bottom of the artist page hero photo is weaker. The staged blur radii go from 2pt and 7pt to 1pt and 3.5pt, so more of the photo's detail survives toward the bottom edge. Where the blur starts, the background colour, the gradient, the logo area, the scroll catch and fade, and the pull-down stretch are unchanged.

## v17.18.5

- 拡張アートワーク上端の鏡面部分のぼかしを弱くし、ぼかしの始まりがきっぱり見えない形にした。ぼかしの半径は4ptから2.5ptになり、鏡面バンドは下に鮮明な鏡面、上にぼかした鏡面を重ねて、ぼかした方は継ぎ目から18ptの間で段階的に消える。継ぎ目のところでは鮮明な鏡面と鮮明なジャケットがそのままつながり、ぼかしは上に行くほど少しずつ効いてくる。鏡面バンドの高さ（最低30pt）、画像の位置、下端、タイトル周りのぼかし開始位置、モーションアートワーク、生成背景、アルバムページのスクロール時の引っかかりとぼかしは変えていない。
- The blur on the extended artwork's mirrored top strip is weaker and no longer starts along a crisp line. Its radius goes from 4pt to 2.5pt, and the band is now drawn sharp underneath with the blurred copy over it, fading out over the last 18pt above the seam. At the seam the sharp reflection meets the sharp artwork directly, and the blur eases in as the strip rises. The band height (at least 30pt), the image position, its bottom edge, where the title-area dissolve starts, motion artwork, the generated background and the album page's scroll catch and blur are unchanged.

## v17.18.4

- キューボタン右上の再生モードバッジを小さくした。円は23ptから18pt、中のシャッフル／リピートのアイコンは11ptから8.5ptになり、両方オンの時のピルも同じ割合で細くなった。位置は変えていない。シャッフル／リピートの時だけ出て通常再生では出ず、キューの画面を開いている間も出ない。
- The playback-mode badge at the queue button's top-right corner is smaller. The disc goes from 23pt to 18pt and the shuffle/repeat glyph inside from 11pt to 8.5pt, with the both-on pill narrowing to match. Its position is unchanged. It shows for shuffle and/or repeat only, nothing in plain sequential playback, and it stays hidden while the queue screen is open.

## v17.18.3

- ハイライトが通った歌詞の文字が、浮くのと同時に少し太くなるのが見える形にした。通った文字の太さは今まで+0.04（半段階未満）で、変わっているように見えなかった。今は+0.10（semiboldからboldへの1段階分）太く描くので、浮き上がるのと一緒に少し太くなったのが分かる。浮き量1.7pt、浮きの斜面、英語は1単語単位で上がる形、カスケード、ハイライトの境界、1行最大9文字の改行は変えていない。
- Sung lyric glyphs now visibly grow a little bolder as they lift. The sung rendering was only +0.04 heavier, under half a weight step, which did not read as any change at all; it is now +0.10, the full semibold-to-bold step, so the stretch the highlight has passed clearly thickens a little while it rises. The 1.7pt lift, its slope, Latin words rising as one word, the cascade, the highlight boundary and the nine-character line cap are unchanged.

## v17.18.2

- featuring曲でも、featの人の名前をアーティスト名に出さない形にした。アーティスト名の表示（プレイヤー、ミニプレイヤー、曲リスト、アルバムページ、キュー、歌詞カード、ロック画面など）では「A feat. B」「A (featuring B)」のfeat以降を切ってメインのアーティストだけを出す。曲名側の（feat. ...）は今までどおり。保存しているアーティスト名と、検索・解決・照合・歌詞取得などの内部処理で使う名前は変えていない。
- A featuring credit no longer shows in the artist name. Artist slots -- the player, the mini player, track lists, the album page, the queue, lyric cards, the lock screen and the like -- cut everything from "feat." / "featuring" onward, so "A feat. B" and "A (featuring B)" show only the main artist. A "(feat. ...)" in the track title itself stays as before, and the stored artist name and the name used internally for searching, resolving, matching and fetching lyrics are unchanged.

## v17.18.1

- 歌詞は全部、1行最大9文字で折り返す形にした。今までは左右に分かれるパート分けの行だけが9文字上限で、通常の行は画面幅で折り返していた。今は全行に同じ上限が効き、折り返しの選び方は今までどおりフレーズ境界・助詞・孤立行などの規則で決まる。浮き、ハイライト、カスケード、スクロール、左右振り分け、翻訳行、間奏ドットは変えていない。
- Every lyric line now folds at nine characters a row. The nine-character cap used to apply only to part-split lines sitting left and right, while ordinary lines wrapped at the full width; it now applies to all lines, with the breaks still chosen by the same phrase-boundary, particle and orphan rules as before. The glyph lift, highlight, cascade, scrolling, part sides, translation rows and interlude dots are unchanged.

## v17.18.0

- 歌詞モードにした時のお気に入りボタン（星）と三点リーダーの移動する速さを、曲名・アーティスト名と同じにした。名目上はどちらも同じ0.26秒のバネだったが、三点リーダーの字形は通常モードのSwiftUIメニューと歌詞モードのUIKitボタンで差し替わっていて、その差し替えで移動アニメーションに乗らず先に着いてしまっていた。今は字形自体は常駐するSwiftUIの画像で、メニューは透明な受け側がタップだけを受け、曲名・アーティスト名と星・三点リーダーは同じ1つのバネ定数で移動する。星の大きさ21pt・太さmedium、三点リーダー18pt、配置、間隔の締まり方、ジャケ写のモーフ、Singのせり上がり、メニューの中身は変えていない。
- The favourite star and the ellipsis now travel into lyrics mode at the same speed as the title and artist name. Both nominally used the same 0.26s spring, but the ellipsis glyph swapped views between modes -- a SwiftUI menu label in the ordinary player and a UIKit button in the lyrics header -- and that swap left it out of the travel animation, so it landed ahead of everything else. The glyph is now one permanent SwiftUI image, invisible carriers take the tap and present the same menus, and the title/artist and the star/ellipsis cluster share a single spring constant. The star's 21pt size and medium weight, the 18pt ellipsis, the layout, the spacing tightening, the artwork morph, the Sing rise and the menu contents are unchanged.

## v17.17.9

- Singをオンにしてもボーカルが残って聞こえる問題を直した。AI分離の引き算は、校正した1チャンク分のゲインを曲全体に固定で使っていたため、ステムが校正時より静かに出る部分では引き不足になっていた。今は再生側でその場の音に合わせて引き算のゲインを調整する。引き算の後に残る成分を下げる処理も強くし、歌っている間は真ん中の帯域を2%、左右の帯域を8%まで下げ（今までは5%と20%で、ステレオのリバーブやハモリがはっきり残っていた）、フレーズの間も15%と30%まで下げる。歌っているかどうかの判定も敏感にして長く保持するので、静かな部分や音節の切れ目で残りが戻ってこない。簡易モードも左右の帯域を25%ではなく10%まで下げる。Singボタンの位置・形・せり上がり、翻訳ボタン、再生コントロール、歌詞、モデル選択・削除、AIと簡易の別、beta表示は変えていない。
- Sing no longer leaves the vocal clearly audible. The AI subtraction used one gain fitted to a single calibration chunk for the whole song, so wherever the stem came out quieter than that chunk it under-subtracted; the playback side now adapts the subtraction gain to the audio it is actually processing. The cleanup after subtraction is stronger too: while someone is singing the centre band goes to 2% and the side band to 8% at level 0 (was 5% and 20%, which left stereo reverb and panned harmony plainly audible), relaxing only to 15% and 30% between phrases. The singing gate is more sensitive and holds longer, so quiet passages and the gaps between syllables no longer let the residual pump back up. Simple mode likewise takes the side band to 10% instead of 25%. The Sing button's position, shape and rise, the translation button, the playback controls, the lyrics, model choice and deletion, the AI/simple distinction and the beta notice are unchanged.

## v17.17.8

- プレイヤーのお気に入りボタン（星）をもう一段階太くした。太さはregularからmediumになり、大きさ21pt、三点リーダー18pt、配置、歌詞モードへのモーフは今までどおり。左余白の小さい星や他の画面の星は変えていない。
- The player's favourite star is one weight heavier, medium instead of regular. Its 21pt size, the 18pt ellipsis, the layout and the morph into lyrics mode are as before, and the small left-margin stars and stars on other screens are unchanged.

## v17.17.7

- 歌詞カスケードの遅れ方を、反比例みたいな曲線にした。1行あたり一律に遅れる形ではなく、フォーカスに近い行ははっきり遅れ（1行下で約0.09秒、2行下で0.15秒）、下に行くほど遅れの増え方が小さくなって、10行下では約0.38秒で頭打ちに近づく。全体の時間は一番遅く動き終わる行に合わせてあるので、途中で切れる行はない。歌詞モードに入った最初の着地でカスケードしない形、浮き、ハイライト、スクロール量、改行、左右振り分け、翻訳、間奏ドットは変えていない。
- The lyric cascade delay now follows a saturating, inverse-proportion-like curve instead of a flat per-row stagger. Rows near the focus lag clearly -- about 0.09s one row down and 0.15s two rows down -- while each further row adds less delay than the one before, levelling off at about 0.38s ten rows down. The total duration matches the latest-finishing row, so no row is cut off mid-travel. The first landing into lyrics mode still does not cascade, and the glyph lift, highlight, scroll distance, line breaking, part sides, translation and interlude dots are unchanged.

## v17.17.6

- 歌詞カスケードをもう少し強くした。フォーカスより下の行が動き出す遅れは1行あたり0.04秒から0.05秒になり、10行下の行は0.40秒後ではなく0.50秒後に動き出す。全体の時間も行数に応じて伸ばしてあるので、最後の行まで途中で切れずに動ききる。歌詞モードに入った最初の着地でカスケードしない形、浮き、ハイライト、スクロール量、改行、左右振り分け、翻訳、間奏ドットは変えていない。
- The lyric cascade is a little stronger. Rows below the focus now start 0.05s later per row instead of 0.04s, so the tenth row down starts at 0.50s instead of 0.40s. The total duration grows with the row count to match, so the last row still finishes its full travel instead of being cut off. The first landing into lyrics mode still does not cascade, and the glyph lift, highlight, scroll distance, line breaking, part sides, translation and interlude dots are unchanged.

## v17.17.5

- Singボタンの後ろに灰色の四角が見えていたのを消した。ガラスは矩形のレイヤーに描かれていて、カプセル形で切り取るだけでは、その外側に付けていた影が矩形のレイヤーから落ちて四角く見えていた。ガラスを1枚のレイヤーにまとめてからカプセル形で切り取り、影は付けない形にした。Singボタンの位置、大きさ、せり上がり、展開、動作は変えていない。
- The grey square behind the Sing button is gone. The glass renders into a rectangular layer, and clipping it to the capsule was not enough: the shadow applied outside that clip was cast from the rectangular layer and showed as a square. The glass is now flattened into one layer, clipped to the capsule, and carries no shadow. The Sing button's position, size, rise, expansion and behaviour are unchanged.

## v17.17.4

- 歌詞の文字が浮く量を2.0ptから1.7ptにした。すでに浮いた文字の量も同じ1.7ptで、行末の圧縮、英語は1単語単位で上がる形、ハイライトを通った文字が少し太くなる形など、浮きの仕組み自体は変えていない。
- The lyric glyph lift is 1.7pt instead of 2.0pt. Glyphs already raised sit at the same 1.7pt, and the lift mechanism itself -- the line-end compression, Latin words rising as one word, and sung glyphs reading a touch bolder -- is unchanged.

## v17.17.3

- 拡張アートワーク上端の鏡面部分を少しぼかした。鏡面バンドだけに半径4ptのぼかしをかけ、継ぎ目から下のジャケット自体は今までどおり鮮明なまま。鏡面バンドの高さ（最低30pt）、画像の位置、下端、モーションアートワーク、生成背景、アルバムページのスクロール時の引っかかりとぼかし、タイトル周りのぼかし開始位置は変えていない。
- The mirrored strip at the top of the extended artwork is slightly blurred. Only the mirror band gets a 4pt-radius blur, and the jacket below the seam stays sharp as before. The band height (30pt minimum), image position, bottom edge, motion artwork, generated background, the album page's scroll catch and blur, and where the blur starts around the title are unchanged.

## v17.17.2

- キャッシュとSingモデルを消しても「書類とデータ」が数百MB残る問題を直した。ダウンロード済みの音源は一時フォルダに曲ごとに残り続け、上限設定も実際には効いておらず、一般のキャッシュ削除でも消えなかった。Singの分離キャッシュは最大300MB、選択中以外のモデルも残り、画像・通信キャッシュとは別に数えられていなかった。今は設定の「データと情報」に音源、画像・通信、Sing分離、Singモデル（全モデル）、その他一時データの内訳と合計が出て、キャッシュ削除でまとめて消える。再生中の曲の音源だけは次の曲まで残る。曲キャッシュ上限も実際に効き、古い音源から自動で消える。ライブラリ、お気に入り、再生履歴、設定、手動翻訳、カスタム歌詞、ログイン情報は消えない。
- Clearing the cache and deleting the Sing model no longer leaves hundreds of megabytes in Documents & Data. Downloaded songs accumulated per track in the temporary directory, the track-cache limit setting never actually applied, and the general cache clear did not touch them. Separated Sing stems can reach their own 300 MB cap, models other than the selected one stayed behind, and none of that was counted beside the artwork/communication cache. Settings > Data now shows the breakdown -- audio, artwork/communication, Sing stems, all Sing models and other temporary data -- with a total, and clearing the cache removes them together. Only the playing track's own audio file stays until the next track. The track-cache limit now applies for real, pruning the oldest downloaded songs. The library, favourites, history, settings, manual translations, custom lyrics and login information are not deleted.

## v17.17.1

- トップソング一覧の見た目を、一覧を出す前のアーティストページのトップソングと同じ形にした。ジャケット画像は48ptから44pt、曲名は17ptから14pt、その下はアルバム名と年（15pt）ではなくアーティスト名12ptになり、行の間隔・星の位置・三点リーダーの大きさもアーティストページ側に合わせ、行間の区切り線はなくなった。曲数、行タップ、星、三点リーダーの動作は変えていない。
- The top-songs list now looks like the top songs on the artist page before the list opens. The artwork goes from 48pt to 44pt and the title from 17pt to 14pt, the line underneath is the artist name at 12pt instead of the album name and year at 15pt, the row spacing, star position and ellipsis size match the artist page, and the divider between rows is gone. The number of songs, row taps, the star and the ellipsis menu behave as before.

## v17.17.0

- トップソング一覧を増やした。アーティストページの棚は5曲しか返らないため、一覧ページではその5曲を先頭に、カタログの人気順の曲を最大25曲追加で取得し、曲名とアーティスト名の完全一致で再生できる曲に解決して並べる。棚にある曲は重複させない。取得できるまでは棚の5曲だけが出て、取得できなかった場合はそのままになる。アーティストページ側の表示は変えていない。
- The top-songs list carries more songs. The artist page shelf returns only five, so the list page keeps those five first and adds up to twenty-five more from the catalog's popularity order for the artist, each resolved to a playable track by exact title-and-artist matching. Songs already on the shelf are not duplicated. Until the extra songs resolve, the shelf's five show alone, and if nothing resolves the list stays as it was. The artist page itself is unchanged.

## v17.16.9

- アルバムページ下部の「<アーティスト名>のその他の作品」の見出しをタップすると、一覧ページが開く形にした。白いページに同じタイトルで、作品が2列グリッドで並び、各カードはジャケット画像、タイトル（シングルは「- Single」付き）、年の順。カードをタップするとそのアルバムページへ進む。一覧に出るのは棚の取得で返った実データだけで、棚自体は今までどおり最初の20件を横スクロールで見せ、一覧では取得できた全件を新しい順に出す。他の棚と曲リストは変えていない。
- Tapping the "<artist>のその他の作品" heading at the bottom of the album page now opens a list page. It is a light page under the same title, with the releases in a two-column grid: artwork, then the title (a single keeps its "- Single" tail), then the year. Tapping a card opens that release's album page. The list shows only what the shelf fetch actually returned; the shelf itself still scrolls sideways through the first twenty, while the list shows everything fetched, newest first. The other shelves and the track list are unchanged.

## v17.16.8

- アルバムページ下部の棚の見出し文字を小さくした。「その他の作品」「おすすめコンテンツ」「他のおすすめ」の見出しは22ptから18ptにし、見出し横のシェブロンも15ptから12ptに合わせた。カードのジャケット画像・タイトル・年は変えていない。
- The shelf headings at the bottom of the album page are smaller. The other-works, recommended-content and other-recommendations headings go from 22pt to 18pt, and the chevron beside the heading from 15pt to 12pt to match. The cards' artwork, titles and years are unchanged.

## v17.16.7

- MVの音源が取得されてしまう経路を塞いだ。差し替え先の候補は、タイプが確認できないとジャケット画像があるというだけで採用され、そのままキャッシュされていたため、MV自体の行を掴んだ曲はその後もずっとMV音源で再生されていた。アルバムページの曲行もタイプを確認せずに採用していたため、MVしか収録されていないリリースではMVが差し替え先としてキャッシュされていた。今は差し替え先はアルバム音源と確認できたものだけを採用し、キャッシュされた差し替え先もタイプを確認して、MV音源なら破棄して解決し直す。古いキャッシュはキーごと捨てた。候補の探索も広げ、リリース名での検索、副題の有無で曲名が少し違う候補、タイプ確認の予算を増やし、候補は自分のアルバムとジャケット画像を優先して確認する。タイプ判定が失敗したときは別のクライアントでもう一度聞く。差し替え先の再生に失敗したときも、元のMV音源に戻らず、失敗した候補を除いて別のアルバム音源を解決し直す。先読みがMV音源を掴んでいた場合も破棄して差し替えを解決し直す。再生できない曲の代替音源も、動画検索の先頭ではなくアルバム音源と確認できたものを優先する。おすすめ、キュー、検索、歌詞、背景は変えていない。
- The paths that let the MV audio through are closed. A substitution candidate whose type could not be confirmed used to be taken on album art alone and then cached, so a track that grabbed the MV's own row kept playing the MV edit for good; an album page row was likewise taken unchecked, so a release whose only catalog entry is the MV cached the MV as its own substitute. A substitute is now only taken once confirmed as album audio, a cached substitute is type-checked and dropped and re-resolved when it turns out to be a video, and the old caches are discarded by key. The candidate search is wider too: release-name queries, titles differing by a short subtitle, a larger type-check budget, and candidates checked own-album and album-art first. A failed type lookup is retried under another client. When a substituted id fails to play, another album-audio id is resolved excluding the failed one instead of falling back to the track's own MV edit, and a prefetch holding the MV edit is dropped and re-resolved at switch time. The stand-in for an unplayable track also prefers confirmed album audio over the first video-search hit. Recommendations, the queue, search, lyrics and backgrounds are unchanged.

## v17.16.6

- アルバムページの曲行で、再生中の曲の番号の場所に出していた波形を消した。再生中の曲も他の行と同じく番号のままで、曲名が太字になる表示は今までどおり。曲リストの他の表示、星、三点リーダー、ヘッダーは変えていない。
- The waveform that replaced the track number on the playing track's row on the album page is gone. The playing track keeps its number like every other row, and its title stays semibold as before. The rest of the track list, the star, the ellipsis and the header are unchanged.

## v17.16.5

- 背景が白・明るめ・薄めで分かりにくい時以外は、タブバーの選択されていないタブのアイコンと、戻る・共有・三点リーダー等の上部ボタンを白にした。アルバムページは既存の明るいページ判定（ジャケット平均の明るさ）で切り替え、明るいページでは今までどおり黒いグリフになる。アーティストページはヒーロー写真の平均色で判定し、白背景の写真では黒、それ以外は白になる。システムの戻るシェブロンとタブバーの未選択アイコンにはツールバーのカラースキームで同じ切り替えを伝え、旧来の浮動タブバーも暗い背景では未選択アイコンが白になる。選択中タブの色、タブの配置、ボタンの形・大きさは変えていない。
- Unless the background is white, bright or pale enough that white would be hard to read, the tab bar's unselected icons and the top buttons -- back, share and ellipsis -- are now white. The album page switches on its existing light-page judgement from the jacket's average brightness, keeping black glyphs on a light page as before. The artist page judges by the hero photo's average colour: black on a white-background photo, white otherwise. The same switch reaches the system back chevron and the tab bar's unselected icons through the toolbar colour scheme, and the legacy floating tab bar's unselected icons are white on a dark background too. The selected tab's colour, the tab layout and the buttons' shapes and sizes are unchanged.

## v17.16.4

- アルバムページの再生ボタンを、基本的に白地で、再生アイコンと「再生」の文字が中抜きになる形にした。明るいアルバムでは黒いピルに白文字だったが、今は明るい・暗いどちらのページでも白いピルで、アイコンと文字の部分は白が抜けて後ろのページの色が見える。周りのシャッフルと追加／チェックの円も同じ白地・中抜きにし、スクロールで上に張り付く縮小版のボタン列も同じ形にした。タイトル、アーティスト名、ジャンル等のメタ行の文字も白に合わせ、明るいページでは淡いジャケットの上でも読めるよう柔らかい影を付けた。白い形が淡い背景に溶けないよう影を残し、明るいページでは薄い縁も付けた。大きさ（再生ピル156×44pt、円48pt）は変えていない。
- The album page's play button is now basically white, with the play icon and the 再生 text knocked out of it. On a light album it was a black pill with white text; now the pill is white on light and dark pages alike, and the icon and text are cut out of the white so the page colour behind shows through the glyphs. The shuffle and add/check circles beside it are the same white with knocked-out icons, and so is the compact button row that pins to the top on scroll. The title, artist name and genre meta line are white to match, with a soft shadow on light pages so the white letters stay readable over pale artwork. The white shapes keep their shadow, and on light pages a faint edge, so they do not melt into a pale background. Sizes are unchanged: the play pill stays 156x44pt and the circles 48pt.

## v17.16.3

- 歌詞モードの左上にジャケ写が出ないことがあったのを直した。プレイヤーは背景用にジャケ写を既にダウンロードしていたが、左上の小さいジャケ写は同じURLをAsyncImageで読み直していて、その読み込みが失敗すると音符のプレースホルダーのままになっていた。今はダウンロード済みのジャケ写をそのまま表示し、まだ届いていない間も、拡大したカバーURLが失敗したら曲自体のサムネイルに落ちる。ジャケ写の取得自体も、拡大・解決したカバーが失敗したら元のサムネイルで取り直す。曲が変わったときに前の曲のジャケ写URLが残ることもなくなった。ヘッダーの配置、曲名・アーティスト名の大きさ、星・三点リーダー、歌詞は変えていない。
- The cover art shows in the lyrics header again. The player had already downloaded the cover for its background, but the small header artwork loaded the same URL a second time through AsyncImage, and one failure there left it on the music-note placeholder. It now shows the downloaded cover directly, and while that is still arriving, a failed upgraded cover URL falls back to the track's own thumbnail. The artwork fetch itself also retries with the original thumbnail when the upgraded or resolved cover fails, and the previous track's artwork URL no longer lingers across a track change. The header layout, title and artist sizes, star, ellipsis and lyrics are unchanged.

## v17.16.2

- コーラスなどで歌詞が左右に分かれる行は、1行最大9文字で折り返す形にした。左右に分かれない通常の行は今までどおり画面幅で折り返す。パート分けの行でも、フレーズ・助詞・孤立行の既存の改行ルールを先に効かせ、9文字を超える行だけを単語の切れ目を優先して均等に分ける。表示、ハイライト、スクロール量、タップ判定は同じ折り返しを使う。浮き、ハイライトの境界、スクロール、翻訳、間奏ドットは変えていない。
- Lines split left and right between singers or chorus parts now fold at nine characters a row at most. Ordinary lines that do not split keep wrapping at the full width exactly as before. On a part-split line the existing phrase, particle and orphan wrapping rules still choose the breaks first, and only a row longer than nine characters is rebalanced further, preferring word boundaries. The display, highlight, scroll advances and tap detection all use the same folding. The float, the highlight boundary, scroll, translation and the interlude dots are unchanged.

## v17.16.1

- 歌詞モードのときに再生コントロールが消えなかったのを直した。歌詞モードはプレイヤーを閉じても残るため、歌詞モードのまま開き直すと、自動で消えるまでのカウントダウンが一度も始まらず、操作部が出たままになっていた。今はプレイヤーを開いたときにもカウントダウンを始める。歌詞の文字をタップして飛ばすときに一瞬出ないこと、余白をタップすると操作部が出ることは今までどおり。歌詞の浮き、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。
- The playback controls auto-hide again in lyrics mode. Lyrics mode persists across player opens, so opening the player straight back into it never started the auto-hide countdown and the controls simply stayed. The countdown now also starts when the player appears. A tap on lyric text still seeks without the controls flashing, and a tap in the empty space still brings them out. The lyric float, scroll, wrapping, left/right part sides, translation and interlude dots are unchanged.

## v17.16.0

- Singボタンの裏に見えていた謎の黒い四角を消した。iOS 26のガラスは矩形のレイヤーに描かれるため、カプセル形で切り取らないと、その矩形の背景と影が丸いボタンの裏に暗い四角として見えていた。ガラスを描いているカプセル形で切り取る形にした。Singボタンの位置、大きさ、せり上がり、展開、動作は変えていない。
- The mystery dark square behind the Sing button is gone. On iOS 26 the glass renders into a rectangular layer, so without a capsule clip that rectangle's backdrop and shadow showed as a dark square behind the round button. The glass is now clipped to the capsule it is drawn in. The Sing button's position, size, rise, expansion and behaviour are unchanged.

## v17.15.9

- アルバムへ移動で、同じ音源が入っている別のアルバムページに飛ばされることがあったのを直した（2026-12-25の指摘）。アルバム名を持っていない曲は、曲名と同じ名前のリリース（シングル等）のページにその曲自体が入っていても、収録アルバムの検索に進んでしまい、同じ音源を含む別のアルバムが開いていた。今は、その曲自体が入っている同名リリースは曲の属するリリースとしてそのまま開く。収録アルバムの検索は、自分のリリースがそうやって確認できなかった曲だけに残る。アルバムページの表示、曲リスト、歌詞、背景は変えていない。
- Go-to-album no longer lands on a different album that merely contains the same recording. A track carrying no album name went on to the containing-album lookup even when a same-named release (its single, say) held that very track on its page, so another album containing the recording opened instead. A same-named release holding the track itself now opens as the track's own release; the containing-album lookup remains only for tracks whose own release did not verify that way. The album page's display, track list, lyrics and background are unchanged.

## v17.15.8

- コード内のコメントから、指摘・依頼への言及を全部消した（165箇所）。技術的な内容は残し、言及の部分だけを外すか、言及しない形に書き換えた。コードの動作は変えていない。
- Removed every mention of reports and requests from the code comments (165 places). The technical content stays; only the attribution is gone or rewritten without it. No behaviour changes.

## v17.15.7

- 同じ曲名の違う音源が再生されることがあったのを直した（ユーザーの指摘。2026-12-25に「同じ曲名の違う音源が再生される」）。原因は曲の解決まわりに複数あった。おすすめの曲は、曲名が一致してアーティスト名が部分一致すれば最初の候補を取っていて（アーティスト名が空の候補は無条件に通っていた）、アルバムも見ていなかった。MVからアルバム音源への差し替えも、最初に見つかったアルバム音源を取っていたため、シングル・アルバム・ライブ盤・再録など同じ曲名の別録音が検索順で選ばれることがあった。間違った差し替え先はキャッシュされて二度と見直されなかった。今はアーティスト名の照合を厳しくし（空や短い部分一致は通らない）、候補はその曲のアルバム一致、曲名の完全一致、長さの近さで順位付けし、ライブ／リミックス／アコースティック／カラオケ等の別バージョンは候補から外す。ListenBrainzやLast.fmの曲は長さとアルバムをカタログで補ってから解決する。検索の掘り出しも、名前の違うアルバムの同名曲を拾わないようにした。古い差し替えキャッシュは捨てる。おすすめのエンジン自体、キュー、検索の絞り込み、歌詞、背景は変えていない。
- A different recording with the same title could play; that is fixed (the user's report, 2026-12-25: a different recording with the same song name plays). The causes were several, all in how songs resolve. A recommendation took the first title match whose artist string merely contained -- or was contained in -- the wanted artist (an empty candidate artist passed outright), and never looked at the album. The MV-to-album-audio substitution likewise took the first album version found, so among the single, the album, a live album and a re-recording, search order chose the recording. A wrong substitution was then cached and never rechecked. Artist agreement is strict now (empty and short substring matches fail), candidates rank by the song's own album, a whole-title match and the closest length, and live / remix / acoustic / karaoke variants are excluded. ListenBrainz and Last.fm songs get their length and album filled from the catalog before resolving. Search digging no longer surfaces a same-titled track from a differently named album. The old substitution caches are dropped. The recommendation engine itself, the queue, the search filters, lyrics and the background are unchanged.

## v17.15.6

- 背景の鼓動の動きをさらに小さくした（ユーザーの指摘。2026-12-25に「鼓動があまりにも動きが多すぎる」「大きい」）。v17.15.2で深さを0.16から0.08に半分にしていたが、それでも広がりが大きいとのことで、さらに半分の0.04にした。最大の広がりは約1.08倍から約1.04倍になる。背景の色、模様、モード、歌詞は変えていない。
- The background pulse movement is smaller again (the user's report, 2026-12-25: the pulse has far too much movement; it is big). v17.15.2 had halved its depth from 0.16 to 0.08; the expansion was still too big, so it is halved again to 0.04, taking the widest expansion from about 1.08x to about 1.04x. The background colours, pattern, modes and lyrics are unchanged.

## v17.15.5

- アルバムページのスクロール時のぼかしを弱く、始まるのを遅くした（ユーザーの指摘。2026-12-25に「ぼかし強すぎ、始まるの早い」）。v17.15.1で入れた引っかかりでは、72ptで引っかかった直後からぼかしが始まり、260ptで半径24まで強くなっていた。今は引っかかってから90pt（スクロール量で162pt）まではぼかさず、そこから260ptかけて半径10までだけぼかす。引っかかりの位置72pt、フェード、鏡面帯、下端、生成背景、曲リストは変えていない。
- The album page's scroll blur is weaker and starts later (the user's report, 2026-12-25: the blur is too strong and starts too early). The catch v17.15.1 added began blurring the moment the artwork pinned at 72pt and reached a radius of 24 over 260pt. Now nothing blurs for the first 90pt past the catch (162pt of scrolling), and from there the radius rises only to 10 over the next 260pt. The 72pt catch, the fade, the mirror band, the bottom edge, the generated background and the track list are unchanged.

## v17.15.4

- アルバムページの大きさを元に戻した（ユーザーの指摘。2026-12-25に「なんか色々でかい」、Brand Newのシングルの画像付き）。v17.14.7で本家に寄せて大きくした分がでかすぎたため、タイトル27→24pt、アーティスト名21→19pt、サブ情報14→13pt、シャッフル／追加の円58→48pt、再生ピル184×54→156×44ptに戻した。タイトル末尾、サブ情報の中身、説明文、Apple Digital Master、曲行の波形、背景、スクロール時の引っかかりは変えていない。
- The album page sizes are back to what they were (the user's report, 2026-12-25: everything is kind of big, with a screenshot of the Brand New single). The enlargements v17.14.7 made toward the reference page overshot, so the title goes 27 to 24pt, the artist name 21 to 19pt, the meta line 14 to 13pt, the shuffle / add circles 58 to 48pt, and the play pill 184x54 to 156x44pt. The title tail, the meta line's contents, the editorial paragraph, Apple Digital Master, the playing track's waveform, the background and the scroll catch are unchanged.

## v17.15.3

- 歌詞の最後の文字だけ浮くのが早かったのを直した（ユーザーの指摘。2026-12-25に「さいごの文字だけ浮くの早い」）。行末では浮きの傾斜を残りの文字数に合わせて圧縮していたため、最後の文字は0.75文字分の間に上がりきり、他より5倍以上速かった。今は圧縮の下限を2文字分にして、最後の2文字が同じ速さで上がる。行が終わった後も、歌う速さで1.25文字分だけ浮きが進むので、次の行にスクロールする前に上がりきる。浮きの大きさ2.0pt、英語の単語単位、日本語の文字単位、ハイライト、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。
- The last lyric glyph no longer floats up faster than the rest (the user's report, 2026-12-25: only the last glyph floats up fast). At the line's end the lift slope compressed to exactly the travel remaining, so the final glyph climbed inside 0.75 characters, over five times the others' speed. The compression now floors at two characters of travel, so the last two glyphs climb at the same speed as each other, and after the front completes the line the lift keeps advancing at singing speed for up to 1.25 characters' worth of time, so they still finish rising before the line scrolls away. The 2.0pt amount, the English word-by-word rise, the Japanese letter-by-letter rise, highlight, scroll, wrapping, left/right part sides, translation and the interlude dots are unchanged.

## v17.15.2

- 背景の鼓動をさらに弱くした（ユーザーの指摘。2026-12-25に「鼓動が強い」）。v17.13.2で深さを0.33から0.16に半分にしていたが、それでも強いとのことで、さらに半分の0.08にした。最大の広がりは約1.16倍から約1.08倍になる。背景の色、模様、モード、歌詞は変えていない。
- The background pulse is weaker again (the user's report, 2026-12-25: the pulse is too strong). v17.13.2 had already halved its depth from 0.33 to 0.16; that was still too strong, so it is halved again to 0.08, taking the widest expansion from about 1.16x to about 1.08x. The background colours, pattern, modes and lyrics are unchanged.

## v17.15.1

- 拡張アートワーク／モーションアートワークのアルバムページをスクロールしたとき、アーティストページみたいに引っかかる形にした（ユーザーの指示。2026-12-25に「拡張アートワーク、モーションアートワークのアルバムページをスクロールした時の処理はアーティストページみたいに引っかかる？やつにできる？」）。今まではアートワークが背景に固定されていて、ページだけがその上をスクロールしていた。今は最初の72ptはページと一緒に上がり、そこで引っかかって残り、曲リストがその上をスクロールする間にぼかしながら消えていく（アーティストページのヒーロー写真と同じ72pt・260pt・ぼかし24）。上へ引っ張ると上端を軸に伸びて、下端が内容についてくる。鏡面帯、ぼかしの開始位置、下端、生成背景、曲リストは変えていない。
- Scrolling an album page with extended or motion artwork now catches and pins the way the artist page does (the user's request, 2026-12-25: can the scroll handling on album pages with extended / motion artwork be the catching kind, like the artist page?). The artwork used to sit fixed in the background while only the page scrolled over it. Now it rises with the page for the first 72pt, catches there, and blurs and fades away over the next 260pt while the track list scrolls over it -- the artist hero photo's own 72pt / 260pt / blur 24. Pulling down past the top stretches it from its top edge, its foot following the content. The mirror band, the fade's starting place, the bottom edge, the generated background and the track list are unchanged.

## v17.15.0

- ハイライトが通った歌詞の文字だけ、ほんの少し太くなった（ユーザーの指示。2026-12-25に「ハイライト通った文字だけすこーーーしだけ太くできる？」）。明るい層の文字を、元のウェイトよりごくわずか（+0.04。セミボールドからボールドへの一段は+0.10）重いウェイトで描いた画像に替えた。通っていない文字は今のまま。浮き、ハイライトの境界、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。
- Only the lyric glyphs the highlight has passed are now a touch bolder (the user's request, 2026-12-25: can just the glyphs the highlight has passed be a tiny bit bolder?). The bright layer blits each glyph rendered at a weight a hair above its own (+0.04, where the semibold-to-bold step is +0.10); glyphs the front has not reached are unchanged. The float, the highlight boundary, scroll, wrapping, left/right part sides, translation and interlude dots are unchanged.

## v17.14.9

- 歌詞の文字の浮きを少し小さくした（ユーザーの指示。2026-12-25に「浮きをもう少し小さく」）。2.3ptから2.0ptにした。傾斜の形、英語の単語単位、日本語の文字単位、ハイライト、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。
- The lyric glyph float is a little smaller (the user's instruction, 2026-12-25: make the float a little smaller). It goes from 2.3pt to 2.0pt. The slope's shape, the English word-by-word rise, the Japanese letter-by-letter rise, highlight, scroll, wrapping, left/right part sides, translation and interlude dots are unchanged.

## v17.14.8

- ブルーアンビエンスでパート分けが出なくなっていたのを直した（ユーザーの指摘。2026-12-25に「パート分けなくなった？」「ブルーアンビエンス」）。パート情報の候補はアーティストと曲長（約3秒以内）で絞っていたが、再生中の曲がMV版だと長さがアルバム版と大きく違い（ブルーアンビエンスはPVが4分49秒、アルバム版が4分11秒）、正しい曲が長さで落ちて、同じくらいの長さの別の曲で照合の試行を使い切っていた。日本語タイトルだけではlrc.redのカタログ（ローマ字表記「Blue Ambience」）で見つからないことも確認した。今は曲名の「feat.」の相手（asmi）を先にアーティスト名と合わせて検索し、候補の曲名やアーティストにその名前があれば曲長が違っても候補に入れる。最終的には今までどおり歌詞の開始時刻と本文で照合できた場合だけ付けるので、別の曲のパートが付くことはない。歌詞の本文・タイミングの取得順、浮き、スクロール、改行、翻訳、間奏ドットは変えていない。
- The part split is back for ブルーアンビエンス (the user's report, 2026-12-25: has the part split gone? ブルーアンビエンス). Part-data candidates were gated on artist and duration within about three seconds, but a playing music video runs far longer than the album version -- ブルーアンビエンス's PV is 4:49 against the album's 4:11 -- so the right song was rejected on length while same-length songs by the same artist used up the TTML attempts. The Japanese title alone also finds nothing in the lrc.red catalogue, where it is romanised as Blue Ambience. The featured singer named in the title (asmi) is now searched together with the artist first, and a candidate carrying that name in its title or artist passes the gate whatever the durations say. Attachment still requires the lyric start times and text to match as before, so a wrong song's parts never land. The lyric text and timing provider order, the float, scroll, wrapping, translation and interlude dots are unchanged.

## v17.14.7

- アルバムページをApple Music本家に合わせた（ユーザーの指摘。2026-12-25に「なんか違うんだよなぁ」、ニュー・マイ・ノーマルのシングルでLyricFlowと本家の並べ比べ画像付き）。照合できたApple Musicのアルバムページから実データを出す。タイトルは「ニュー・マイ・ノーマル - Single」のように末尾まで付く。サブ情報は「2022・1曲」ではなく「ロック・2022年・Dolby Atmos・ハイレゾロスレス」の形で、ジャンルと音質バッジはそのアルバムに付いているものだけ出す。説明文は本家の編集文（「新たなスタイルで、次なる旅へ。…」）を出し、短いときは「さらに表示」を付けない。下部には付いているアルバムだけ「Apple Digital Master」が出る。再生中の曲の行は番号の場所に波形が出て曲名が太くなる。タイトル・アーティスト名・再生ボタンまわりも本家の大きさに寄せた。右のボタンは、ライブラリに入っていなければ＋、入っていればチェックのまま（本家も同じ状態表示）。照合できないアルバムでは今までの表示のままで、推測では出さない。背景は変えていない。
- The album page now matches the reference Apple Music page (the user's report, 2026-12-25: something is different -- side-by-side screenshots of the New My Normal single). Real data comes from the matched Apple Music album page: the title carries its tail (ニュー・マイ・ノーマル - Single); the meta line reads ロック・2022年・Dolby Atmos・ハイレゾロスレス instead of 2022・1曲, with only the genre and audio badges that album actually carries; the editorial paragraph shows, without a さらに表示 button when it is short; Apple Digital Master appears in the footer only on albums that carry it; the playing track shows a waveform where its number sat and its title turns semibold; and the title, artist name and play row take the reference's sizes. The right-hand button stays + when the album is not in the library and a check when it is, the same state display as the reference. Albums that cannot be matched keep the old display -- nothing is guessed. The background is unchanged.

## v17.14.6

- 拡張アートワークの上端が、Apple Musicみたいに鏡面で続く形になった（ユーザーの指示。2026-12-25に「上端は少し見づらいけどこんな感じで鏡面処理して」、Apple Musicの上端の画像付き）。今までは画像の上の余りだけを上下反転して埋めていたが、アルバムページではその余りが数ptしかなく、境目が画面の上端に来て模様がそこで切れて始まっていた。今は境目が上端から30pt下に来て、その上が画像の上端の帯を上下反転した鏡面になる。ぼかしの開始位置、下端、モーションアートワーク、生成背景は変えていない。
- The extended artwork's top edge now continues as a mirror image, the way Apple Music's does (the user's instruction, 2026-12-25, with a crop of Apple Music's top edge: the top edge is a little hard to see, but mirror it like this). The leftover height above the fitted image was already filled with its own top strip flipped vertically, but on the album page that leftover was only a few points, so the seam sat on the screen's top edge and the pattern simply started cut off there. The seam now sits 30pt below the top, with the flipped strip visible above it as the mirror band. The blur's starting place, the bottom edge, motion artwork and the generated background are unchanged.

## v17.14.5

- 英語の歌詞では、文字の浮きが1単語ずつ上がる形になった（ユーザーの指示。2026-12-25に「英語では1単語づつ上がるように」）。今まではラテン文字も1文字ずつ傾斜に沿って上がっていたため、単語の中で文字ごとに高さがずれていた。今は単語の全文字（単語の中のアポストロフィやハイフン、単語の終わりに付いた句読点を含む）が単語の先頭に合わせて同じ量だけ上がり、単語がまとまって浮く。浮きの大きさ2.3pt、ハイライト、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。日本語などラテン文字以外は今までどおり1文字ずつ上がる。
- In English lyrics the glyph float now rises one word at a time (the user's instruction, 2026-12-25: in English, make it rise word by word). Latin letters used to climb the slope one letter at a time, so letters inside a word sat at different heights. Now every letter of a word -- internal apostrophes and hyphens, and punctuation stuck to the word's end, included -- rises by the same amount, anchored to the word's first letter, so the word floats up as one piece. The 2.3pt amount, highlight, scroll, wrapping, left/right part sides, translation and interlude dots are unchanged. Japanese and other non-Latin glyphs still rise letter by letter as before.

## v17.14.4

- 歌詞タップまわりとSingボタンの3点を直した（ユーザーの指摘。2026-12-25に「飛ばす時一瞬再生コントロールが出る」「再生コントロール出したいのに飛ばされる」「Singボタンがおかしい」、Singボタンの円が左で切れた画像付き）。歌詞で飛ばすときの一瞬の表示は、全体タップ監視が先に操作部を起こし、シーク側が後から隠し直していたためで、監視側の起床を少し遅らせてシークが先に取り消す形にした。飛ばすのは歌詞の文字自体をタップしたときだけで、短い行の横や行の下の余白をタップすると飛ばずに再生コントロールが出る。今までは行全体がシーク範囲で、操作部を出すためにタップできる場所がなかった。Singボタンは、横のずらしが切り取り窓の内側にあったため円の左側が平らに切れていた。ずらしを窓の外へ移し、円全体が見える。歌詞の浮き、スクロール、改行、左右の振り分け、翻訳、間奏ドットは変えていない。
- Fixed three lyric-tap and Sing-button problems (the user's report, 2026-12-25: the playback controls flash for an instant when jumping by lyric tap; trying to bring the controls out jumps instead; the Sing button looks wrong, with a screenshot of its circle cut flat on the left). The flash was the whole-player tap watcher waking the controls first and the seek handler hiding them again afterwards; the watcher's wake is now delayed a beat and a lyric seek cancels it before anything shows. Only a tap on the lyric text itself seeks now -- a tap in the empty space beside a short line or below a line brings the playback controls out without jumping. The whole row used to be the seek target, leaving nowhere to tap for the controls. The Sing button's sideways offset sat inside its clipped rise window, cutting the circle flat on the left; the offset now sits outside the clip and the whole circle shows. The lyric float, scroll, wrapping, left/right part sides, translation and interlude dots are unchanged.

## v17.14.3

- おすすめのデフォルトエンジンをListenBrainzにした（ユーザーの指示。2026-12-25に「デフォはListenBrainzで元から埋め込められてるように」）。キー不要で最初から入っている。再生中の曲をMusicBrainzで照合し、ListenBrainzの類似曲（similar-recordings）を一致度順に使い、類似アーティスト（similar-artists）の人気曲で補う。類似曲だけだと日本の曲では数が少ないためである。Last.fmは、設定でAPIキーを入れた人だけが使える形のまま（キーがあればLast.fmが優先される）。どちらも返さないときはApple Musicカタログ方式、それも駄目なときだけYouTube Musicのautomixが緊急用に残る。
- The default recommendation engine is now ListenBrainz, embedded with no key (the user's instruction, 2026-12-25: the default should be ListenBrainz, built in from the start). The playing song is matched in MusicBrainz, ListenBrainz's similar recordings lead by score, and the most popular songs of its similar artists fill the list, because similar recordings alone are sparse for Japanese tracks. Last.fm remains for people who enter an API key in Settings, and takes priority when a key is present. When neither answers enough, the Apple Music catalog engine fills in, and only then YouTube Music's automix as the emergency fallback.

## v17.14.2

- おすすめのエンジンをLast.fmにした（ユーザーの決定。2026-12-25に「Last.fmで」）。設定→再生に「Last.fm APIキー（おすすめの曲）」の欄が付き、キーを入れるとおすすめの曲・自動再生・ステーション作成がLast.fmの類似曲で選ばれる。再生中の曲のtrack.getSimilarを一致度順に使い、足りないときはartist.getSimilarのアーティストの人気曲（artist.getTopTracks）で補う。選んだ曲は曲名とアーティスト名の完全一致で再生可能な曲に解決する。キーが無い場合と、Last.fmが何も返さない場合は、v17.14.1のApple Musicカタログ方式に落ち、それも駄目なときだけYouTube Musicのautomixが緊急用に残る。APIキーはLast.fmのサイトで無料で取得できる。
- Recommendations now run on Last.fm (the user's decision, 2026-12-25: Last.fmで). Settings → 再生 gains a Last.fm APIキー（おすすめの曲） field; with a key entered, おすすめの曲, autoplay and station creation are picked from Last.fm's similar tracks -- track.getSimilar for the playing song in match order, topped up with the top tracks of artist.getSimilar's artists (artist.getTopTracks) when the similar list runs short. Chosen songs resolve to playable tracks by exact title-and-artist match. Without a key, or when Last.fm answers nothing usable, it falls back to v17.14.1's Apple Music catalog engine, and only then to YouTube Music's automix as the emergency fallback. The API key is free from Last.fm's site.

## v17.14.1

- 次に再生・おすすめの曲・検索を作り直した（ユーザーの指示。2026-12-25に「次に再生、おすすめの曲、検索とかの機能を新しくしたい」「使い物にならない」「おすすめは違うエンジン使った方が良さそう」）。おすすめのエンジンを替えた。今まではYouTube Musicのautomix（relatedTracks）に任せて並び替えだけしていたが、今はApple Musicカタログ（キー不要のiTunes Search API）から、再生中のアーティストの人気曲と、履歴・お気に入りでよく聴くアーティストの人気曲を集め、こちらで採点して（同じアーティストを先に、よく聴くアーティスト順に、アーティストごとの上限付きで）並べ、各曲を曲名とアーティスト名の完全一致で再生可能な曲に解決する。automixはカタログが何も返さないときの緊急用にだけ残した。自動再生とステーション作成も同じエンジンを使う。キューの画面には「おすすめの曲」の欄が付き、タップでその曲を再生し（残りのキューはその後ろに残る）、＋でキューに追加、長押しで次に再生／キューに追加ができる。次に再生の行は長押しで上に移動／下に移動／キューから削除ができ、欄の消去でキューを空にできる。キューが空のときも欄は出て、自動再生がオンならおすすめが続くことが分かる。検索は、すべて／曲／アルバム／アーティスト／プレイリストの絞り込みチップが付き、プレイリストの結果も出るようになった。今まではアルバムが2件、アーティストが1件で打ち切られ、残りを見る方法がなく、プレイリストは一切出なかった。すべてでは種類ごとに欄が分かれて残りも全部見える。
- Rebuilt up-next, recommended songs and search (the user's request, 2026-12-25: make the up-next, recommended-songs and search features new; they are unusable; recommendations should use a different engine). The recommendation engine is replaced. It used to ask YouTube Music's automix (relatedTracks) and only re-order the answer; now candidates come from the Apple Music catalog through the keyless iTunes Search API -- the playing artist's most popular songs plus the most popular songs of the artists in the listener's history and favourites -- scored here (same artist first, then taste artists in play order, with a per-artist cap), and each chosen song is resolved to a playable track by exact title-and-artist match. The automix survives only as an emergency fallback when the catalog answers nothing. Autoplay and station creation draw from the same engine. The queue panel gains an おすすめの曲 section: tap to play it now with the rest of the queue kept after it, + to add it to the queue, long-press for play-next / add-to-queue. Up-next rows long-press to move up, move down or remove from the queue, and the section's 消去 clears the queue; the section shows even when the queue is empty, saying recommendations continue when autoplay is on. Search gains すべて / 曲 / アルバム / アーティスト / プレイリスト filter chips and playlist results; albums used to stop at two and artists at one with no way to see the rest, and playlists never appeared. Under すべて each kind continues under its own header in full.

## v17.14.0

- The lyric glyph float is drawn a different way, because the previous two fixes did not work (the user's report, 2026-12-25, again: the float is still jerky). v17.11.4 interpolated each glyph's offset and v17.12.8 free-ran the sweep clock, but neither touched the real cost: every TimelineView frame rebuilt and diffed dozens of one-character Text views in two layers, at up to 120Hz, on top of the animated background and the blurred neighbouring lines, so frames dropped irregularly and the 2.3pt travel showed every drop. Each glyph is now pre-rendered once per line into a small white image, and one Canvas per row blits those images for both the dim layer and the bright feather-masked layer; the sweep also ticks at 60Hz instead of 120Hz, which is still far finer than the float's travel. The 2.3pt amount, the stay-raised slope tied to the highlight, glyphs already passed sitting fully raised, the line-end compression so every glyph finishes floating, wrapping, scroll, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字の浮きを別の描き方にした。前の2つの直し方が効いていなかったためである（ユーザーの指摘。2026-12-25に再び「まだ浮きがカクカク」）。v17.11.4は文字ごとの位置を補間し、v17.12.8はスイープの時計を自由に進めたが、どちらも本当の重さに触れていなかった。毎フレーム、2層にわたる数十個の1文字Textビューが最大120Hzで作り直され差分更新され、動く背景とぼけた隣の行の上に重なっていたため、フレームが不規則に落ち、2.3ptの移動がその落ちを全部見せていた。今は各文字を行ごとに一度だけ小さい白い画像に描いておき、行ごとに1枚のCanvasが、淡い層と明るい羽根付きマスクの層の両方にその画像を貼る。スイープの刻みも120Hzから60Hzにした。浮きの移動に対してはそれでも十分細かい。2.3ptの量、ハイライトに結びついた上がったままの傾斜、既に通った文字が上がりきっていること、行末で全文字が浮ききる圧縮、改行、スクロール、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.13.9

- The current-colours hybrid background now actually carries the current background's colours (the user's side-by-side, 2026-12-25: are the current-colours hybrid and the current colours not different? -- the first screenshot the current background, pale grey-blue over pale pink, the second the current-colours hybrid, deep blue over deep red). The pool colours and base were already the current background's own, but they combined differently: the shader took a normalised weighted average of the pools over a single base colour, so wherever one pool's weight won its colour stood pure and deep. The current background instead lays translucent pools in order over its vertical base gradient, later pools washing over earlier ones with the base showing through everywhere, which is what keeps it pale. The current-colours variant now composites exactly that way -- the same pool colours in the same order at the current background's centre alpha, over the same three base-gradient stops (the lifted pastel stops outside lyrics mode, the dominant colour and its darkened stops in it) -- while the pattern stays the hybrid's unchanged: pool homes, orbits, sizes and falloff, blur passes, pinch mesh and wave. The hybrid, current, Lyricify, AMLL-style and auto backgrounds are unchanged.
- 現行色ハイブリッド背景が、実際に現行背景の色を持つようになった（ユーザーの並べ比べ。2026-12-25に「現行ハイブリッドと現行の色違くない？」。1枚目が現行で、淡い灰青から淡い桃色へ、2枚目が現行色ハイブリッドで、深い青から深い赤へ）。プールの色と土台は既に現行背景そのものだったが、組み合わせ方が違っていた。シェーダーが単色の土台の上でプールの正規化した加重平均を取っていたため、あるプールの重みが勝つ場所ではその色が純粋で深いまま立っていた。現行背景は代わりに、縦の土台グラデーションの上に半透明のプールを順に重ね、後のプールが前のプールを洗い、土台がどこでも透けて見える。それが淡さを保っている。現行色ハイブリッドは今はちょうどその組み合わせ方をする。同じプールの色を同じ順番で、現行背景の中心の透明度で、同じ3つの土台グラデーションの止まり（通常モードでは持ち上げた淡い止まり、歌詞モードでは支配色とその暗くした止まり）の上に重ねる。模様はハイブリッドのまま変わらない。プールの定位置、周回、大きさ、減衰、ぼかしのパス、ピンチメッシュとうねりは同じである。ハイブリッド、現行、Lyricify、AMLL風、自動の各背景は変えていない。

## v17.13.8

- Entering lyrics mode no longer shows the lyric lines arriving one after another from below (the user's report, 2026-12-25, with a video: stop the lines coming out in sequence from below when switching to lyrics mode). The scroller starts at the first item and then lands on the line the song is already on, and that landing ran the ordinary scroll cascade, whose per-line delay made the lines below the focus travel in sequence. The first landing after the scroller appears is now instant and unanimated, so the lyrics are simply there in place when the mode opens; ordinary line changes afterwards keep the cascade exactly as before, as do the float, wrapping, left/right part sides, translation and the interlude dots.
- 歌詞モードに入ったとき、歌詞の行が下から順に現れてくることがなくなった（ユーザーの指摘。2026-12-25に動画付きで「歌詞モードにした時のこの下から順に文字が出てくるの？やめて」）。スクローラーは最初の項目から始まって、曲が既にいる行へ着地するが、その着地で通常のスクロールカスケードが走り、行ごとの遅れによって焦点より下の行が順に移動してきていた。今はスクローラーが現れたあとの最初の着地が即時でアニメーションなしになり、モードを開いた時点で歌詞はその場に普通にある。その後の通常の行の切り替わりではカスケードは今までどおりで、浮き、改行、左右の振り分け、翻訳、間奏ドットも変えていない。

## v17.13.7

- The Sing button now rises out of the playback controls when switching to lyrics mode instead of appearing all at once (the user's request, 2026-12-25: when switching to lyrics mode, rather than the Sing button suddenly appearing, it should come out of where the playback controls and seek bar hide it). It used to be inserted and removed with the mode, so it popped in above the seek bar. It now sits in a clipped window whose bottom edge is the controls' top edge, where the seek bar is: hidden, it rests 54pt below its place, wholly below that edge and clipped away behind the controls, and switching to lyrics mode slides it up into its usual place on the same spring as the artwork and title morph. It sinks back behind the seek bar the same way when the controls auto-hide or lyrics mode ends, and rises again when the controls wake. Its place, size, capsule expansion and behaviour are unchanged, as are the translation button and every other control.
- 歌詞モードに切り替えるとき、Singボタンがいきなり現れるのではなく、再生コントロールの中からせり上がってくるようになった（ユーザーの指定。2026-12-25に「歌詞モードにしたときいきなりSingボタンが出るんじゃなくて再生コントロールとかシークバーで隠れてるとこから出てくるように」）。今まではモードと一緒に挿入・削除されていたため、シークバーの上にぱっと現れていた。今は、下端が操作部の上端（シークバーのある位置）にそろう、切り取られた窓の中に座っている。隠れているときは本来の位置より54pt下にいて、その端より完全に下で、操作部の後ろに切り取られて見えない。歌詞モードに切り替えると、ジャケ写や曲名のモーフと同じスプリングで、いつもの位置まで滑り上がる。操作部が自動で隠れるときや歌詞モードを終えるときは、同じようにシークバーの後ろへ沈み、操作部が起きると再びせり上がる。位置、大きさ、カプセルの伸び方、動作は変えていない。翻訳ボタンと他の操作部も変えていない。

## v17.13.6

- The favourite star and ellipsis now shrink and travel into the lyrics header with the artwork and title when switching to lyrics mode (the user's request, 2026-12-25: when switching to lyrics mode, the favourite button and such should also shrink and go to the lyrics mode position, like the artwork). They used to be two separate in-flow copies -- one in the big title block, one in the header -- so they popped between modes while everything around them morphed. They are a single overlay view now, the same trick as the artwork and title: its top and trailing offsets animate on the same spring between the title block's right end and the header's right end, and the cluster itself narrows as it travels, its internal spacing tightening in the header. The glyphs keep the sizes both modes share, the menu items are unchanged, and the history header takes the same travelling cluster.

- 歌詞モードへ切り替えるとき、お気に入りの星と三点リーダーも、ジャケ写や曲名と一緒に縮んで歌詞ヘッダーへ移動するようになった（ユーザーの指定。2026-12-25に「歌詞モードにする時ジャケ写と同じように歌詞郡のお気に入りボタンとかあるところも縮小してその歌詞モードの位置に行くようにして」）。今までは大きな曲名の塊の中とヘッダーの中にある別々の2つだったため、周りが形を変えながら移動する中で、そこだけ切り替わって現れていた。今はジャケ写や曲名と同じやり方で1つの重ね表示になり、上と右の位置が同じスプリングで、曲名の塊の右端からヘッダーの右端へ移動する。塊自体も移動しながら狭くなり、内側の間隔がヘッダーでは詰まる。字形は両モードで共通の大きさのままで、メニューの項目は変わらず、履歴ヘッダーも同じ移動する塊を受け取る。

## v17.13.5

- The player's ellipsis is no longer the one oversized glyph beside the star (the user's report, 2026-12-25: is only the player's ellipsis big?). The star and the ellipsis were both nominally 21pt, but the ellipsis symbol is wider than the star at the same point size, so it read larger. The ellipsis now renders at 18pt in both the ordinary player and the lyrics header, bringing its width in line with the 21pt star beside it; the star itself, the 30x40pt hit area, the spacing and the menu items are unchanged.
- プレイヤーの三点リーダーが、星の隣でひとつだけ大きい字形ではなくなった（ユーザーの指摘。2026-12-25に「プレイヤーの三点リーダーだけデカくない？」）。星も三点リーダーも名目上は21ptだったが、三点リーダーのシンボルは同じポイントサイズでも星より横に広いため、大きく見えていた。今は三点リーダーが通常のプレイヤーでも歌詞ヘッダーでも18ptで描かれ、横幅が隣の21ptの星とそろう。星自体、30x40ptの当たり判定、間隔、メニューの項目は変えていない。

## v17.13.4

- Switching into lyrics mode is quicker again (the user's report, 2026-12-25, after v17.12.3: the movement when switching to lyrics mode is still slow). The artwork and title morph spring's response goes from 0.32 to 0.26, keeping the same critically damped shape with no overshoot; the lyrics region, artwork, title and both toggle entry points all use the same faster spring, and the history panel keeps its own. The player layout, artwork and title positions, and controls are unchanged.
- 歌詞モードへの切り替えがさらに早くなった（ユーザーの指摘。2026-12-25にv17.12.3のあともう一度「歌詞モードにする時の動きがまだ遅い」）。ジャケ写と曲名のモーフのスプリングのresponseが0.32から0.26になり、行き過ぎのない同じ形のまま速くなった。歌詞の領域、ジャケ写、曲名、2つの切り替え入口はすべて同じ速いスプリングを使い、履歴パネルは今までのスプリングのままである。プレイヤーの配置、ジャケ写と曲名の位置、操作部は変えていない。

## v17.13.3

- The ellipsis in lyrics mode is the same size as in the ordinary player now (the user's report, 2026-12-25: only in lyrics mode does the ellipsis get bigger). Both were nominally 21pt, but the lyrics header's is a UIKit button whose symbol configuration carried only a point size, so the button context chose a larger symbol scale than the SwiftUI glyph in ordinary mode. The configuration now pins regular weight and medium scale alongside the 21pt point size -- what the SwiftUI glyph renders as -- and is also handed to the button as its preferred symbol configuration so the button cannot re-scale it. The star beside it, the menu items and the ordinary player's ellipsis are unchanged.
- 歌詞モードの三点リーダーが、通常のプレイヤーと同じ大きさになった（ユーザーの指摘。2026-12-25に「歌詞モードだけ三点リーダー大きくなる」）。どちらも名目上は21ptだったが、歌詞ヘッダーのものはUIKitのボタンで、そのシンボル設定にはポイントサイズしか入っていなかったため、ボタンの文脈が通常モードのSwiftUIの字形より大きいシンボルスケールを選んでいた。今は設定が21ptのポイントサイズに加えて通常の太さと中間のスケール（SwiftUIの字形が描かれる形）を固定し、ボタンが拡大し直せないよう、ボタンの優先シンボル設定としても渡している。隣の星、メニューの項目、通常のプレイヤーの三点リーダーは変えていない。

## v17.13.2

- The background pulse moves about half as much now (the user's report, 2026-12-25: the pulse movement is too big). The lyrics-mode background pulse (the 背景の鼓動 setting) scaled the backdrop by up to 1 + 0.33 at the loudest moments, the original Lyricify depth; the depth is 0.16 now, so the backdrop swells roughly half as far with the music. The colours, the pattern, the pulse setting itself and every background style are unchanged.
- 背景の鼓動の動きが約半分になった（ユーザーの指摘。2026-12-25に「鼓動の動きが大きすぎる」）。歌詞モードの背景の鼓動（「背景の鼓動」の設定）は、最も大きい瞬間に背景を最大で1+0.33倍まで拡大していた。これは本家Lyricifyの深さである。深さは0.16になり、背景が音に合わせて膨らむ量はおよそ半分になった。色、模様、鼓動の設定そのもの、すべての背景スタイルは変えていない。

## v17.13.1

- The lyric glyphs now finish floating up before their line scrolls away (the user's report, 2026-12-25: the lyrics scroll before they have finished floating up). The lift slope spread each glyph's climb over four characters of highlight travel, but the front stops at the line's last character, so the final glyphs had only a fraction of that runway and were still partway up when the focus moved on and the line scrolled. The slope now compresses over the last few glyphs to exactly the travel remaining in the line, so every glyph reaches the full 2.3pt as the highlight completes the line -- which the tail timing already lands just before the scroll -- while each climb still starts only once the front has entered the glyph, so nothing floats ahead of the highlight. The 2.3pt amount, staying raised, already-passed glyphs sitting fully raised, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字が、行がスクロールして去る前に浮ききるようになった（ユーザーの指摘。2026-12-25に「最後まで浮ききらずに歌詞がスクロールされる」）。浮きの傾斜は各文字の上昇をハイライト4文字分の移動に広げていたが、ハイライトの先端は行の最後の文字で止まるため、最後の文字たちにはその助走のほんの一部しかなく、焦点が移って行がスクロールする時点でまだ途中までしか上がっていなかった。今は傾斜が最後の数文字で、行に残っている移動ちょうどに詰まるため、ハイライトが行を終える時点で全ての文字が2.3ptまで上がりきる。行末のタイミングは既にスクロールの少し前に着地するようになっている。各文字の上昇が始まるのは今までどおり先端がその文字に入ってからで、ハイライトより先に浮くことはない。2.3ptの量、上がったままなこと、既に通った文字が上がりきった状態で座ること、スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.13.0

- Tapping a lyric line to jump to it no longer brings the playback controls out (the user's report, 2026-12-25: tapping a lyric to skip through the song makes the playback controls appear). The whole-player tap watcher that wakes the auto-hidden controls also saw the lyric line's own tap, so every seek tap woke them. A lyric seek now leaves the controls exactly as they were: hidden controls stay hidden, and controls already showing stay showing with the auto-hide countdown restarted. Taps anywhere else still wake the controls as before, and the lyric float, scroll positions, wrapping, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞行をタップしてその位置へ飛んでも、再生コントロールが出てこなくなった（ユーザーの指摘。2026-12-25に「歌詞タップして曲飛ばそうとすると再生コントロールが出てくる」）。自動で隠れた操作部を起こす、プレイヤー全体のタップ監視が、歌詞行自身のタップも見ていたため、位置移動のタップのたびに操作部が起きていた。今は歌詞タップでの位置移動では操作部はそのままである。隠れていれば隠れたまま、既に出ていれば出たままで、自動で隠れるまでの数え直しだけが始まる。他の場所のタップでは今までどおり操作部が起きる。歌詞の浮き、スクロール位置、改行、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.12.9

- The mini player's title and artist name start scrolling at the same moment now, and a line that has room no longer scrolls (the user's requests, 2026-12-25, with a screenshot: align the title and artist scroll start timing; the remaining "PLE" of "Mrs. GREEN APPLE" looked like it would fit, yet the line was treated as scrolling). Each line used to run its own marquee cycle, so the two starts drifted apart loop by loop; both lines now share one cycle -- the rest plus the longer line's scroll -- and the shorter line rests at its start until the shared cycle ends, so every loop begins together. The text viewport also uses the space that was sitting empty before the transport buttons: a redundant spacer was stealing width from it, and in the compact inline row the viewport now extends into the empty half of the play button's frame, still ending clear of the glyph, so "Mrs. GREEN APPLE" fits and stands still. The type sizes, line boxes, colours, artwork, transport buttons and the player header's marquee are unchanged.
- ミニプレイヤーの曲名とアーティスト名が同じタイミングでスクロールを始めるようになり、収まる行はスクロールしなくなった（ユーザーの指定。2026-12-25にスクリーンショット付きで「曲名とアーティスト名のスクロールの開始タイミングは合わせて」「残りのPLEぐらい入りそうなのに画像みたいにスクロール扱いになる」）。今までは行ごとに自分のマーキー周期で回っていたため、2行の開始はループのたびにずれていった。今は両方の行が1つの周期（休止と、長いほうの行のスクロール）を共有し、短いほうの行は共有周期が終わるまで先頭で休むため、どのループも一緒に始まる。文字の表示幅も、再生ボタンの手前に空いていた空間を使うようになった。余分なスペーサーが表示幅を奪っていたうえ、コンパクトなインライン行では、表示幅が再生ボタンの枠の空いた半分まで伸びる（文字の終わりは再生マーク自体には触れない）。そのため「Mrs. GREEN APPLE」は収まって止まったままになる。文字の大きさ、行の箱、色、ジャケ写、再生ボタン、プレイヤー上部のマーキーは変えていない。

## v17.12.8

- The lyric glyphs' float is smooth this time, by smoothing the clock it is sampled from instead of the offsets it lands on (the user's report, 2026-12-25, again after v17.11.4: the floating movement is jerky). v17.11.4 did not work: it interpolated each glyph's offset over a thirtieth of a second, but the lift values feeding those animations still arrived in the player clock's coarse steps -- the delivered playback time does not advance evenly, which the interlude dots had already established when their slow pulse juddered on the raw clock -- so the float still landed in steps, and restarting dozens of offset animations every frame made the landings uneven. Now the sweep time itself free-runs from a wall-clock anchor while playing, exactly like the dots' pulse time, re-anchoring on play/pause, line change, returning to the foreground, and whenever a seek or a long stall puts it more than 0.3s from the real position; its lead over the raw clock is capped so buffering cannot run it far ahead of the singing, and paused it reads the raw clock as before. The highlight and the lift read the same interpolated time, so they cannot drift apart, and the per-glyph offset animations are gone. The 2.3pt amount, the connected slope tied to the highlight, staying raised for the rest of the line, already-passed glyphs sitting fully raised, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字が浮く動きが、今度は着地する位置ではなく、値を取る時計自体を滑らかにすることで滑らかになった（ユーザーの指摘。2026-12-25にv17.11.4のあともう一度「文字の浮きがカクカクしてる」）。v17.11.4は効いていなかった。文字ごとの位置の変化を30分の1秒かけて補間したが、そのアニメーションに渡る浮く量自体が、再生クロックの粗い刻みで届いていた。再生位置の値は均等には進まない。これは間奏ドットの緩やかな脈動が素のクロックで震えたときに既に分かっていたことである。そのため浮きは刻みのまま着地し、毎フレーム何十もの位置アニメーションを掛け直すことで着地も不均等になっていた。今はスイープの時間自体が、再生中は壁時計のアンカーから自由に進む。ドットの脈動の時間と同じ形で、再生と一時停止、行の切り替わり、前面への復帰、そしてシークや長い停止で実際の位置から0.3秒以上離れたときにアンカーを取り直す。素のクロックに対する先行には上限があり、バッファリングで歌唱より大きく先へ進むことはない。一時停止中は今までどおり素のクロックを読む。ハイライトと浮きは同じ補間された時間を読むため、ずれることはなく、文字ごとの位置アニメーションはなくなった。2.3ptの量、ハイライトに結び付いた一続きの傾斜、行の残りの間上がったままなこと、既に通った文字が上がりきった状態で座ること、スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.12.7

- The mini player's artist name is no longer grey (the user's request, 2026-12-25: do not make the mini player's artist name grey). It now takes the same primary colour as the title above it; the sizes (title 12.5pt, artist 10pt), the tightened line boxes, the marquee scrolling, the artwork and the transport buttons are unchanged.
- ミニプレイヤーのアーティスト名が灰色ではなくなった（ユーザーの指定。2026-12-25に「ミニプレイヤーのアーティスト名は灰色にしないで」）。上の曲名と同じ主の色になった。文字の大きさ（曲名12.5pt、アーティスト名10pt）、詰めた行の箱、マーキー、ジャケ写、再生ボタンは変えていない。

## v17.12.6

- The =LOVE artist page no longer sits on a black background (the user's report, 2026-12-25, with a screenshot: the background image is wrong -- checking around, everywhere except =LOVE was normal). Since v17.11.8 the page tint comes from the bgColor in Apple Music's artist header data when one is present, and some headers carry a near-black placeholder there even over a bright photo; taking it at face value turned the whole page black, and the cached entry kept serving it. A near-black bgColor is now skipped, so the next artwork in the header -- or, failing that, the hero photo's average colour as before v17.11.8 -- supplies the tint, and the artist-info cache key moves to v8 so entries cached with the black colour are fetched again. Artists whose bgColor is a real colour keep exactly the background they had, and the hero photo, its staged blur, the logo and the top songs are unchanged.
- =LOVEのアーティストページが黒い背景に座らなくなった（ユーザーの指摘。2026-12-25にスクリーンショット付きで「背景画像がおかしい」「調べた感じイコラブ以外は普通だった」）。v17.11.8以降、ページの色味は、Apple MusicのアーティストヘッダーのデータにbgColorがある場合はそこから取っているが、明るい写真の上でも、ヘッダーによってはそこにほぼ黒の仮の色が入っている。それをそのまま取るとページ全体が黒くなり、キャッシュされた項目がそれを出し続けていた。今はほぼ黒のbgColorを飛ばすため、ヘッダーの次のアートワークか、それもなければv17.11.8以前と同じくヒーロー写真の平均色が色味を出す。アーティスト情報のキャッシュキーもv8に移るため、黒い色でキャッシュされた項目は取り直される。bgColorが本物の色であるアーティストは、今までどおりの背景のままである。ヒーロー写真、その段階ぼかし、ロゴ、トップソングは変えていない。

## v17.12.5

- The artist page's top songs now open as a full list page, in the reference's shape (the user's request, 2026-12-25, with a screenshot: let the top songs come out as a list like this). Tapping the トップソング heading on the artist page pushes a light page titled トップソング: each row carries the small favourite star in the left margin, the artwork, the title with the album name and year underneath (ライラック - Single・2024年 and the like), an ellipsis menu at the right edge with the same items as the artist page's rows, and a divider between rows. The album name comes from the track itself; the kind (- Single / - EP) and the year are read from the artist page's own releases matched by album name, and are left off rather than guessed when no release matches. Tapping a row plays it with the top songs as the queue. The artist page's own top-songs rows are unchanged.
- アーティストページのトップソングが、本家の形の一覧ページで開くようになった（ユーザーの指定。2026-12-25にスクリーンショット付きで「トップソングはこんな感じで一覧出せるように」）。アーティストページの「トップソング」の見出しを押すと、「トップソング」という題名の明るいページに移る。各行には左端の小さいお気に入りの星、ジャケ写、曲名とその下のアルバム名・年（「ライラック - Single・2024年」のような形）、右端の三点リーダー（項目はアーティストページの行と同じ）、行と行の間の区切り線が入る。アルバム名は曲自身が持つもので、種類（- Single／- EP）と年はアーティストページ自身のリリースからアルバム名で照合して読む。合うリリースがなければ、推測せずに付けない。行を押すとトップソングをキューにして再生する。アーティストページ自身のトップソングの行は変えていない。

## v17.12.4

- The mini player's title and artist name sit closer together now (the user's request, 2026-12-25: narrow the gap between the mini player's title and artist name). The type sizes stay as they are (title 12.5pt, artist 10pt) and the spacing between the lines was already zero, so their line boxes tighten instead, from 17pt and 14pt to 15pt and 12pt, bringing the two lines' centres 2pt closer. The marquee scrolling for long titles and artist names, the artwork, the transport buttons and the mini player's height are unchanged.
- ミニプレイヤーの曲名とアーティスト名の間隔が狭くなった（ユーザーの指定。2026-12-25に「ミニプレイヤーの曲名とアーティスト名の間隔狭めて」）。文字の大きさは今までどおり（曲名12.5pt、アーティスト名10pt）で、行の間の間隔も既になかったため、代わりに行の箱を詰めた。17ptと14ptから15ptと12ptになり、2行の中心同士が2pt近くなった。長い曲名とアーティスト名のマーキー、ジャケ写、再生ボタン、ミニプレイヤーの高さは変えていない。

## v17.12.3

- Switching into lyrics mode is a little quicker now (the user's request, 2026-12-25: make the animation for switching to lyrics mode a little faster). The artwork and title morph spring's response goes from 0.38 to 0.32, keeping the same critically damped shape with no overshoot; the lyrics region, artwork and title all use the same faster spring, and the history panel keeps its own. The player layout, artwork and title positions, and controls are unchanged.
- 歌詞モードへの切り替えが少し早くなった（ユーザーの指定。2026-12-25に「かしもーどにするときの歌詞モードにする時のアニメーションもう少し早く」）。ジャケ写と曲名のモーフのスプリングのresponseが0.38から0.32になり、行き過ぎのない同じ形のまま速くなった。歌詞の領域、ジャケ写、曲名はすべて同じ速いスプリングを使い、履歴パネルは今までのスプリングのままである。プレイヤーの配置、ジャケ写と曲名の位置、操作部は変えていない。

## v17.12.2

- The favourite and share buttons are back at the top of the lyrics-mode ellipsis menu (the user's report, 2026-12-25, with a screenshot: the favourite and such buttons above the ellipsis menu are gone -- the top of the menu was blank with only a chevron at the right edge). The palette menu carried only the displayAsPalette option; a palette shows in place only when it is also inline, so without displayInline it became an untitled submenu row and the two buttons hid behind it. The palette now carries both options, the way Apple Music's top row sits. Every other menu item -- pin, playlist, station, album and artist, credits, share lyrics, lyrics settings, report, and remove from library -- is unchanged.
- 歌詞モードの三点リーダーメニューの上部に、お気に入りと共有のボタンが戻った（ユーザーの指摘。2026-12-25にスクリーンショット付きで「三点リーダーの上のお気に入りとかのボタンが消えてる」。メニューの一番上が空で、右端に「>」だけ見えていた）。パレットのメニューにはdisplayAsPaletteの指定しかなかった。パレットはインライン指定もあって初めてその場に表示されるため、displayInlineがないと題名のないサブメニューの行になり、2つのボタンはその後ろに隠れていた。パレットは今、両方の指定を持ち、Apple Musicの上部の行と同じ座り方をする。他の項目（ピン留め、プレイリスト、ステーション、アルバムとアーティスト、クレジット、歌詞を共有、歌詞設定、問題を報告、ライブラリから削除）は変えていない。

## v17.12.1

- Everything below the artist logo on the artist page sits 4pt lower now (the user's request, 2026-12-25: lower the block below the artist logo by 4pt). The logo itself does not move: the logo-to-play gap grows from 12pt to 16pt and the block's hang below the hero grows by the same 4pt, so the two cancel for the logo while the play row lands 4pt lower, and the content below (latest release card, top songs and the carousels) carries the same extra 4pt in its top padding so it moves down together with the play row and the gap between button and card stays as it was. The hero photo, its blur and tint, the logo's size, and the top songs' rows are unchanged.
- アーティストページで、アーティストロゴから下の塊が4pt下に座るようになった（ユーザーの指定。2026-12-25に「アーティストロゴから下の塊を4ptさげて」）。ロゴ自体は動かない。ロゴから再生行までの間隔が12ptから16ptになり、ヒーローから下への垂れも同じ4ptだけ増えるため、ロゴについては2つが打ち消し合い、再生行だけが4pt下に着く。その下の中身（最新リリースのカード、トップソング、カルーセル）も上側の余白に同じ4ptを乗せているため、再生行と一緒に下がり、ボタンとカードの間の間隔は今までどおりである。ヒーロー写真、そのぼかしと色味、ロゴの大きさ、トップソングの行は変えていない。

## v17.12.0

- The favourite star in the artist page's top songs sits back in the left margin where it belongs (the user's report, 2026-12-25, with a screenshot: the top songs star's position has changed -- it was touching the artwork's left edge). The row content shifts 4pt left from the page's 20pt inset so the artwork sits at 16pt, but the overlay aligns to the padded row frame at the inset, not to the shifted artwork, so the star's -12 offset put it at about 8...16pt against the artwork instead of the intended about 4...12pt. The offset is -16 now, restoring the same spacing as the search and album pages: 4pt from the screen edge to the 8pt star and about 4pt from the star to the artwork. The title and artist sizes from v17.11.7, the artwork, the row spacing and the ellipsis menu are unchanged.
- アーティストページのトップソングのお気に入りの星が、左の余白の本来の位置に戻った（ユーザーの指摘。2026-12-25にスクリーンショット付きで「トップソングの星の位置変わってる」。星がジャケ写の左端に触れていた）。行の中身はページの20ptの余白から4pt左へずれて、ジャケ写は16ptの位置に座るが、重ね表示は、ずれたジャケ写ではなく、余白の位置にある行の枠にそろう。そのため星の-12のずらしでは、本来の約4...12ptではなく約8...16ptの位置に来て、ジャケ写に触れていた。ずらしは-16になり、検索やアルバムページと同じ間隔に戻った。画面端から8ptの星まで4pt、星からジャケ写まで約4ptである。v17.11.7の曲名とアーティスト名の大きさ、ジャケ写、行の間隔、三点リーダーのメニューは変えていない。

## v17.11.9

- The artist page hero photo's foot blur is weaker now (the user's report, 2026-12-25: the blur is too strong, after the staged blur arrived in v17.11.8). The two staged copies halve, from blur 4 and 14 to blur 2 and 7; where they start (68% and 74.5% of the 400pt header), the page tint closing over the last stretch, and the background colour taken from Apple Music's own bgColor are unchanged.
- アーティストページヒーロー写真の下端のぼかしが弱くなった（ユーザーの指摘。2026-12-25に、v17.11.8で段階ぼかしが入ったあと「ぼかし強すぎ」）。段階的に重なる2つのコピーは半分になり、ぼかし4と14から2と7になった。始まる位置（400ptヘッダーの68%と74.5%）、最後の部分で閉じるページの色味、Apple Music自身のbgColorから取る背景色は変えていない。

## v17.11.8

- The artist page background now takes Apple Music's own background colour for the artist when the artist page data carries one (the user's patch, sent 2026-12-25), read from the header artwork's bgColor in the page's embedded data and darkened only as far as the white labels need; artists without one keep the tint read from the hero photo's average as before. The hero photo's foot also blends in stages now: a lightly blurred copy from 68% of the 400pt header, a softer one from 74.5%, and the page tint closing over the last stretch from 86% to 98%, leaving a band of fully blurred photo visible above where the tint takes over. The pull-down stretch, the scroll pinning and fade, the name and play block, and the top songs are unchanged.
- アーティストページの背景が、アーティストページデータに色がある場合はApple Music自身の背景色を使うようになった（ユーザーが2026-12-25に送ったパッチ）。ページの埋め込みデータにあるヘッダーアートワークのbgColorから読み、白い文字が読める範囲までだけ暗くする。色がないアーティストは、今までどおりヒーロー写真の平均色から読んだ色味のままである。ヒーロー写真の下端の溶け方も段階的になった。400ptのヘッダーの68%から軽くぼけたコピー、74.5%からさらに柔らかいコピーが重なり、ページの色味は86%から98%の最後の部分で閉じるため、色味が引き継ぐ手前に、しっかりぼけた写真の帯が見える。下へ引っ張ったときの伸び、スクロール時の固定とフェード、名前と再生の塊、トップソングは変えていない。

## v17.11.7

- The title and artist name in the artist page's top songs are a little smaller and sit closer together, the same way as the mini player (the user's request, 2026-12-25: the artist page's top songs the same way too, after asking for the mini player's title and artist name a little smaller with a narrower gap). The title goes from 15pt to 14pt and the artist from 13pt to 12pt, and the 2pt spacing between the two lines is gone. The artwork, the row spacing, the favourite star and the ellipsis menu are unchanged.
- アーティストページのトップソングの曲名とアーティスト名が、ミニプレイヤーと同じように少し小さくなり、間隔も狭くなった（ユーザーの指定。2026-12-25にミニプレイヤーの曲名とアーティスト名をもう少し小さくして間隔も狭めるよう頼んだあと、「アーティストページのトップソングも同様に」）。曲名は15ptから14pt、アーティスト名は13ptから12ptになり、2行の間にあった2ptの間隔もなくなった。ジャケ写、行の間隔、お気に入りの星、三点リーダーのメニューは変えていない。

## v17.11.6

- The mini player's title and artist name are a little smaller and sit closer together (the user's request, 2026-12-25: make the mini player's artist name and title a little smaller, and narrow the gap the same way as in lyrics mode). The title goes from 13.5pt to 12.5pt and the artist from 11pt to 10pt, their line boxes shrink with them (19pt to 17pt and 16pt to 14pt), and the 1pt spacing between the boxes is gone, so the two lines sit at the artwork's height together. The marquee scrolling for long titles and artist names, the artwork, the transport buttons and the mini player's height are unchanged.
- ミニプレイヤーの曲名とアーティスト名が少し小さくなり、間隔も狭くなった（ユーザーの指定。2026-12-25に「ミニプレイヤーのアーティスト名と曲名をもう少し小さく、歌詞モードと同じく間隔も狭める」）。曲名は13.5ptから12.5pt、アーティスト名は11ptから10ptになり、行の箱も一緒に小さくなった（19ptから17pt、16ptから14pt）。箱の間にあった1ptの間隔もなくなり、2行はジャケ写の高さにそろって座る。長い曲名とアーティスト名のマーキー、ジャケ写、再生ボタン、ミニプレイヤーの高さは変えていない。

## v17.11.5

- The title and artist name sit closer together in the lyrics-mode header (the user's report, 2026-12-25: the gap between the artist name and the title in lyrics mode is wide). The 3pt spacing between the two line boxes is gone -- the boxes' own heights already carry the leading -- and the block's top padding grows by half of that so the two lines stay centred on the artwork. The type sizes (title 15pt, artist 13pt), the normal-mode title block and the history header are unchanged.
- 歌詞モード上部の曲名とアーティスト名の間隔が狭くなった（ユーザーの指摘。2026-12-25に「歌詞モードの時のアーティスト名と曲名の間隔が広い」）。2つの行の箱の間にあった3ptの間隔をなくした。箱自体の高さに既に行間が含まれているためである。塊の上側の余白はその半分だけ増え、2行はジャケ写に対して中央に座ったままになる。文字の大きさ（曲名15pt、アーティスト13pt）、通常モードの曲名の塊、履歴の上部は変えていない。

## v17.11.4

- The floating movement of the lyric glyphs is smooth now (the user's report, 2026-12-25: the floating movement is jerky). The lift amount is sampled at display rate from the same sung count the highlight follows, but each frame was also rebuilding every glyph's placement -- segmenting the row text for Latin runs and scanning the background-vocal ranges, twice over for the dim and bright layers -- and re-laying out dozens of one-character Text views, so frames dropped irregularly and the float jumped to catch up after each drop. Placement is now settled once per line outside the frame loop, the glyph Texts are equatable so SwiftUI skips re-laying them out while only their offsets move, and each offset change is interpolated over a thirtieth of a second so the presentation glides between samples and across a dropped frame. The 2.3pt amount, the connected slope tied to the highlight, staying raised for the rest of the line, already-passed glyphs sitting fully raised, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字が浮く動きが滑らかになった（ユーザーの指摘。2026-12-25に「浮く動作がカクカクしてる」）。浮く量はハイライトと同じ歌唱済み文字数から表示の速さで取られていたが、毎フレーム、文字の配置も作り直されていた。行の文字をラテン文字の並びに分け、背景ボーカルの範囲を走査する処理が、淡い層と明るい層の2回分走り、何十もの1文字Textも毎回レイアウトし直されていたため、フレームが不規則に落ち、浮きがそのたびに追いつくように跳んでいた。今は配置を行ごとに1回だけ、フレームの外で決め、文字のTextは変わらないものとして扱われて再レイアウトを飛ばし、動くのは位置だけになった。位置の変化も30分の1秒かけて補間されるため、表示はサンプルの間も、フレームが落ちたところも滑らかにつながる。2.3ptの量、ハイライトに結び付いた一続きの傾斜、行の残りの間上がったままなこと、既に通った文字が上がりきった状態で座ること、スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.11.3

- The lyric glyphs float up by 2.3pt now (the user's instruction, 2026-12-25: asked how many points they float -- 1.4pt -- then make it 2.3). Only the amount changes, from 1.4pt to 2.3pt; the connected slope tied to the highlight, staying raised for the rest of the line, already-passed glyphs sitting fully raised, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字が浮く量が2.3ptになった（ユーザーの指定。2026-12-25に「何pt浮くようにしてる？」と聞かれて1.4ptと答えたところ、「2.3にして」）。変わるのは量だけで、1.4ptから2.3ptになった。ハイライトに結び付いた一続きの傾斜、行の残りの間上がったままなこと、既に通った文字が上がりきった状態で座ること、スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.11.2

- The version number is three-part now (the user's request, 2026-12-25: 17.108's numbering looks odd -- make it like 17.10.8, and step bug fixes and small improvements finely like that). Up to v17.111 the number was two-part with a plain counter after the dot, so it had reached three digits there. Reading that counter split in two, v17.108 is 17.10.8 and v17.111 is 17.11.1, and this release continues from there as 17.11.2. From here bug fixes and small improvements step the third part, and every ten of those step the second (17.11.9 -> 17.12.0). The update check reads an old two-part version by splitting its counter the same way, so 17.11.2 counts as newer than 17.111 and 17.108, and later three-part versions keep comparing in order. Nothing else changes in this release.
- バージョン番号が3つ区切りになった（ユーザーの指定。2026-12-25に「17.108って刻み方おかしくない？」「17.10.8みたいな」「バグ修正とか細かい改善はこんな感じで細かく刻んで」）。v17.111までは2つ区切りで、点の後ろがただの通し番号だったため、そちらが3桁まで来ていた。その通し番号を2つに分けて読むと、v17.108は17.10.8、v17.111は17.11.1に当たり、この版はそこから続けて17.11.2になる。これからはバグ修正や細かい改善で3つ目を刻み、10刻みで2つ目が上がる（17.11.9 -> 17.12.0）。アップデート確認は、古い2つ区切りの版を同じ分け方で読むため、17.11.2は17.111や17.108より新しいものとして数えられ、その後の3つ区切りの版も順番どおりに比べられる。この版で変わるのはここだけである。

## v17.111

- Lyric glyphs the highlight has already passed sit fully raised now, even when scroll travel kept the line out of the focus slot while its first characters were sung (the user's report, 2026-12-25: when the scroll keeps the line from entering from the first character's highlight, just that stretch is not floating -- places the highlight has already passed should be raised). The lift slope from v17.103 only reaches the full 1.4pt four characters behind the front, so a line arriving late showed its opening stretch partway up the slope while the rest of the sung run sat raised. The sweep now remembers how much of the line the front had passed when the line became the focused one -- it pre-mounts before the line starts, so that moment, not the mount, is the one that counts -- and every glyph behind that point is fully raised from then on. Glyphs the front reaches afterwards climb the same connected slope as before, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- ハイライトが既に通った歌詞の文字が、上がりきった状態で座るようになった。スクロールの移動のせいで、最初の文字が歌われている間に行がフォーカスの位置に入れなかった場合でも同じである（ユーザーの指摘。2026-12-25に「スクロールのせいで最初の文字のハイライトから入れなかったりするとそこだけ文字が浮いてない」「ハイライトが既に通ったとこは浮くように」）。v17.103の持ち上がりの傾斜は、先端の4文字後ろでようやく1.4ptまで上がりきるため、遅れて入った行では、歌い終わった並びの残りが上がっているのに、始まりの部分だけ傾斜の途中にいた。今は、行がフォーカスになった時点で先端が行のどこまで通っていたかを覚えている。スイープは行が始まる前にあらかじめ載るので、数えるのは載った時点ではなくその時点である。その位置より後ろの文字は、それ以降ずっと上がりきった状態になる。先端がその後に届く文字は、今までどおり一続きの傾斜を上がる。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.110

- A new background style, 現行色ハイブリッド (current colours, hybrid pattern), joins the background choices for both lyrics mode and normal mode (the user's request, 2026-12-25: make one with the current colouring and the hybrid pattern). The colours are the current background's own: its palette pool colours, treated exactly as its pools treat them and in its pools' order, over its dominant-colour base (the lifted pastel base outside lyrics mode), with its scrim and darkening overlay over the top in lyrics mode. The pattern is the hybrid's unchanged: the same pool homes, orbits, sizes and falloff, the same blur passes, and the same pinch mesh and wave in both modes. The hybrid's own colour sampling from points on the artwork and its saturation treatment do not run in this style, and neither does the material pass's saturation cut or scrim, so the colours stay the current background's while the shapes move the hybrid's way. Pool colours crossfade with the artwork on a track change, a pool the palette has no colour for drops out the way the current background does not draw it, and with no palette yet the current background itself stays until one lands. Every existing style -- current, Lyricify modern and Classic, hybrid, AMLL-style and auto -- is unchanged.
- 新しい背景スタイル「現行色ハイブリッド」が、歌詞モードと通常モードの両方の背景の選択肢に加わった（ユーザーの指定。2026-12-25に「色味現行で模様ハイブリッドのやつ作ってみて」）。色は今の背景そのものである。そのパレットのプールの色を、プールと同じ扱い、同じ順番で使い、その下には今の背景の土台の色（通常モードでは持ち上げた淡い色、歌詞モードでは支配色）が座り、歌詞モードでは今の背景のスクリムと暗くする重ねもそのまま上に乗る。模様はハイブリッドのままである。プールの定位置、周回、大きさ、減衰も、ぼかしのパスも、両モードでのピンチメッシュとうねりも同じである。ハイブリッド自身の、ジャケット上の点から色を取る取り方と彩度の扱いはこのスタイルでは動かず、素材パスの彩度の切り下げやスクリムも動かない。そのため、形はハイブリッドの動き方をしながら、色は今の背景の色のままになる。プールの色は曲が変わるとジャケットと一緒にクロスフェードし、パレットに色がないプールは、今の背景がそのプールを描かないのと同じく抜け落ちる。パレットがまだ無い間は、色が届くまで今の背景自体がそのまま出る。今までのスタイル（今の背景、Lyricify現行とClassic、ハイブリッド、AMLL風、自動）はどれも変えていない。

## v17.109

- Go-to-album opens the track's own release now: from the single version of a song it opens that single, not a later album that also contains the song (the user's report, 2026-12-25: from the single version of Brand New, trying to jump to the album page lands on POPS, another album containing Brand New). Since v17.88 a track whose stored album name was a single was sent to the earliest multi-track collection containing it, which is exactly that jump. A stored album name now names the release the track came from, single or album alike, and a verified match on its page opens as-is; an exact full-title match ("Brand New - Single") is also checked ahead of same-base-name editions so the single is not crowded out. The containing-album lookup remains only for tracks carrying no album name at all, still adopted only when its page is verified to hold the track, and opening a single itself from search or the artist page is unchanged.
- アルバムへ移動が、その曲自身の盤を開くようになった。シングル版の曲からは、そのシングルが開き、同じ曲を含む後のアルバムには飛ばない（ユーザーの指摘。2026-12-25に「なんか例えばSingle版のBrandNewからアルバムページ飛ぼうとするとBrandNewが入ってる別のアルバムのPOPSのページに飛ぶ」）。v17.88以降、保存されたアルバム名がシングルだった曲は、その曲を含む最も古い複数曲の盤へ送られていた。それがまさにこの飛び方である。今は、保存されたアルバム名がその曲の出た盤を名指しするものとして扱われ、シングルでもアルバムでも、ページで確認できた一致がそのまま開く。完全なタイトルの一致（「Brand New - Single」）も、同じ基本名の別の盤より先に確認されるため、シングルが確認の範囲から押し出されることもない。収録盤の検索は、アルバム名をまったく持たない曲だけに残り、その場合もページにその曲が含まれているのを確認できた場合だけ採用される。検索やアーティストページからシングル自体を開く操作は変えていない。

## v17.108

- An album page with no motion or tall artwork sits on a single flat colour now, and a brighter one (the user's report, 2026-12-25, with the POPS album page: the colour is too dark -- make it a single colour). The page tint is the jacket average already pulled down to at most 0.46 brightness, and the background then deepened further into the deep tint under the generated pools, so a bright green jacket sat on a very dark green page. The flat colour lifts that tint back up (brightness x1.45, capped at 0.55) and eases its saturation to at most 0.82, staying dark enough for the white text; light pages keep their pastel tint as the single colour, with the dark text unchanged. Albums with motion or tall artwork keep the background they had: the flat colour fades out when that artwork is actually on screen, and it still dissolves into the generated pools as before. The square jacket, title, buttons, track list and footer are unchanged.

- モーションアートワークも拡張アートワークもないアルバムページが、単色の背景になった。明るさも上がった（ユーザーの指摘。2026-12-25、POPSのアルバムページ付きで「色くらすぎー」「単色で」）。ページの色味はジャケ写の平均色を明るさ最大0.46まで落としたもので、背景はさらに生成背景の下で深い色味へ沈んでいたため、明るい緑のジャケ写がとても暗い緑のページの上に座っていた。単色はその色味を持ち上げ（明るさ1.45倍、上限0.55）、彩度を最大0.82まで緩めたもので、白い文字が読める暗さは保っている。明るいページは今までの淡い色味がそのまま単色になり、暗い文字も変えていない。モーションや拡張アートワークがあるアルバムは今までの背景のままである。そのアートワークが実際に画面に出たときに単色が薄れて消え、アートワークは今までどおり生成背景へ溶けていく。四角いジャケ写、タイトル、ボタン、曲リスト、フッターは変えていない。

## v17.107

- In the player, motion artwork and extended artwork now start blurring out a little above the title, the way Apple Music's does (the user's instruction, 2026-12-25, with a Brand New player screenshot: the blur starts around the same place as the gradient, so for motion artwork and extended artwork start the blur a little above the title in this image). The motion video used to dissolve from 78% of its frame and the tall still only from 94% -- one well above the title, the other below it -- so both now take the title's own place in the frame and start dissolving 18pt above its top, and the title scrim dissolves on the same schedule instead of starting somewhere else. The album page keeps its own starts, the tall still there still shown to just above its bottom edge. The player's layout, the title's place and the buttons are unchanged.

- プレイヤーで、モーションアートワークと拡張アートワークが、Apple Musicと同じく曲名より少し上からぼけ始めるようになった（ユーザーの指定。2026-12-25、Brand Newのプレイヤーのスクリーンショット付きで「ぼかしがグラデと同じぐらいのとこで始まってるからモーションアートワークとか拡張アートワークではこの画像の曲名より少し上ら辺からぼかし始めて」）。今までモーション映像は枠の78%から、拡張ジャケ写は94%からでしか溶けていなかった。片方は曲名よりずっと上、もう片方は曲名より下である。今はどちらも枠の中での曲名自身の位置を取り、その上端の18pt上から溶け始める。曲名のスクリムも、別の場所で始まるのではなく、同じ予定で溶ける。アルバムページは今までの開始位置のままで、そちらの拡張ジャケ写は今までどおり下端のすぐ上まで表示される。プレイヤーの配置、曲名の位置、ボタンは変えていない。

## v17.106

- Tracks no longer stay on the MV audio in the cases that were still slipping through (the user's report, 2026-12-25: some tracks are still sourced from the MV). Several misses stacked up. The candidate ordering in the album-audio search ran backwards -- video-still rows first -- so MV and karaoke uploads could exhaust the type-check budget before the album row was reached. A failed type lookup passed on the thumbnail alone, but an MV track reached from search or an album row often carries album art, so it was never even looked up. And the song search does not index every album track as a song, so some counterparts (Brand New's album audio among them) never appeared as candidates at all. Now album-art rows come first with a larger check budget, a failed type lookup still searches and takes a confirmed album version, exact-title matching ignores featuring tails and an artist name riding on either end of the title, the artist check accepts any byline segment or the candidate sitting on the named album, and when the song search still misses, the matching row is pulled from the track's own album or single page, whose rows are album audio by construction. A song with no album version anywhere still plays its MV, as before.
- 取得元がMVのままになっていた曲が、まだ漏れていた経路でも差し替わるようになった（ユーザーの指摘。2026-12-25に「取得元がまだ一部でMVのまま」）。見落としが重なっていた。アルバム音源を探す候補の並び順が逆で、動画の静止画の行が先に来ていたため、MVやカラオケのアップロードが型確認の予算を使い切って、アルバムの行まで届かないことがあった。型の取得に失敗したときはサムネイルだけで通していたが、検索やアルバムの行から来たMVの曲はジャケ写を持っていることが多く、その場合は探しにすら行かなかった。曲検索はアルバムの全曲を曲として載せているわけではないので、Brand Newのアルバム音源のように候補に現れない相手もいた。今はジャケ写の行が先に来て確認の予算も増え、型の取得に失敗しても探しに行って確認できたアルバム版を取り、曲名の一致ではフィーチャリングの尾や曲名の前後に付いたアーティスト名を除き、アーティストの確認はバイラインのどの部分でも、候補が名指しのアルバムに載っていることでも通る。曲検索でまだ見つからなければ、その曲自身のアルバムやシングルのページから同じ曲の行を取る。ページの行は作りとしてアルバム音源である。どこにもアルバム版がない曲は、今までどおりMVで再生される。

## v17.105

- The list mark now carries the playback mode at its top-right corner, the way Apple Music's does (the user's request, with Apple Music's crop of the list mark and its badge: show the playback mode at the list mark's top right, like the image). A pale disc overlapping the corner holds the shuffle glyph while shuffling and the repeat glyph (repeat.1 for one song) while repeating, following the modes as they change from the history panel's pills; with shuffle and repeat both on, the disc stretches into a pill holding both glyphs. In plain sequential playback there is no badge. Autoplay is not badged, being on by default, so its badge would otherwise sit there permanently. The badge is an overlay, so the bottom row's layout, the list mark's form and its active disc are unchanged.
- リストマークの右上に、Apple Musicと同じく再生モードが出るようになった（ユーザーの指定。リストマークとそのバッジのApple Musicの切り抜き付きで「リストマークの右上に再生モードでるようにして」「画像みたいな感じで」）。角に重なる淡い丸の中に、シャッフル中はシャッフルのマーク、リピート中はリピートのマーク（1曲リピートではrepeat.1）が入り、履歴パネルのピルでモードが変われば表示もそれに追随する。シャッフルとリピートが両方オンのときは、丸が伸びて両方のマークが入るピルになる。通常の順番再生ではバッジは出ない。自動再生はデフォルトでオンのため、バッジを付けると常時出たままになるので付けていない。バッジは重ね表示なので、下の行の配置、リストマークの形とオンのときの丸は変えていない。

## v17.104

- The album page now continues under the footer the way Apple Music's does (the request, 2026-12-25, with a screenshot): a "<artist>のその他の作品" shelf, an "おすすめコンテンツ" shelf and a "他のおすすめ" shelf, each a horizontal row of square artwork cards with the title and a small line underneath (the year for a release, "- Single" riding on a single's title). Every shelf is real fetched data: the other works are the artist's own albums and singles from their artist page with the current album left out, newest first; the recommended content is the official playlists a featured-playlist search for the artist returns; the other recommendations are the current new releases. Tapping a card opens that album or playlist page, and the other-works heading opens the artist page. A shelf whose fetch fails or comes back empty is not shown at all rather than filled with substitutes. The header, track list and footer are unchanged.
- アルバムページがフッターの下もApple Musicの形で続くようになった（2026-12-25の依頼、スクリーンショット付き）。「<アーティスト名>のその他の作品」「おすすめコンテンツ」「他のおすすめ」の各棚が、正方形のジャケ写カードにタイトルと小さい下行（作品は年、シングルはタイトルに「- Single」）を付けた横スクロールで並ぶ。各棚は実データで、その他の作品はアーティストページから取ったそのアーティスト自身のアルバムとシングル（今のアルバムは除く、新しい順）、おすすめコンテンツはアーティスト名の公式プレイリスト検索で返る公式プレイリスト、他のおすすめは現在の新着リリース。カードをタップするとそのアルバム／プレイリストのページが開き、その他の作品の見出しはアーティストページを開く。取得に失敗した棚や空で返った棚は、代用品で埋めず表示自体をしない。上部・曲リスト・フッターは変えていない。

## v17.103

- The rising lyric glyphs no longer float up ahead of the highlight, and they no longer read as floating one character at a time (the user's report, 2026-12-25: they float before the highlight -- and each character feels like it floats separately). Since v17.97 each glyph's lifted state flipped half a character before the sweep front reached it and then ran its own 0.45s ease-out, so a glyph was already climbing while still dim, and neighbouring glyphs climbed on separate clocks. The lift is now one continuous slope tied to the same sung count the highlight mask follows: a glyph does not move at all until the front is a quarter character into it, then climbs along a smoothstep spread over the next four characters of front travel to the full 1.4pt, so several glyphs are always mid-climb together, neighbours differ by only a fraction of the travel, and the sung stretch reads as one connected raised run with a gentle slope at the front, at any singing speed. The glyphs still stay raised for the rest of the line, both layers still move together so no dim ghost sits underneath, the offset-transform shape that fixed the jerk in v17.97 is kept (no per-frame Text re-layout), and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 持ち上がる歌詞の文字が、ハイライトより先に浮かなくなり、1文字ずつ別々に浮いている感じもなくなった（ユーザーの指摘。2026-12-25に「ハイライトよりも先に浮いてる」「1文字1文字別々に浮いてる感がある」）。v17.97以降、文字の持ち上がり状態はスイープの先端が届く半文字前に切り替わり、その後は文字ごとに0.45秒のease-outで上がっていた。そのため、まだ淡い文字がすでに上がり始めていて、隣り合う文字も別々の時計で上がっていた。今は持ち上がりが、ハイライトのマスクが追うのと同じ歌唱済み文字数に結び付いた一続きの傾斜になった。文字は先端がその文字に4分の1文字分入るまでまったく動かず、そこから先端が4文字分進む間にsmoothstepで1.4ptまで上がる。常に複数の文字が一緒に上がっている途中になり、隣同士の差は移動量のほんの一部だけになる。歌い終わった部分は、先端に緩やかな傾斜を持つ一続きの上がった並びとして読める。歌う速さによらない。文字が行の残りの間上がったままなのは今までどおりで、両方の層が一緒に動くので淡い残像も下に座らない。v17.97でカクカクを直したoffset変形の形もそのままである（毎フレームのText再レイアウトはない）。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.102

- Pulling down on the artist page stretches the artist photo now, the way Apple Music's does (the user's instruction, with a screen recording of the original artist page being pulled down). The photo's top stays pinned to the top edge and the photo scales up in proportion to the overscroll, so its foot stays with the content moving down and no tint gap opens above it; letting go settles it back with the scroll. The name and play block still move down with the page, and the scroll-up pin, blur and fade, the photo's resting size and place, and every spacing below are unchanged.
- アーティストページで下に引っ張ると、アーティスト写真が伸びるようになった。Apple Musicの形である（ユーザーの指定。本家のアーティストページを下に引っ張る画面録画付きで「アーティストページで下に引っ張った時の挙動こんな感じで」）。写真の上端は画面の上端に固定されたままで、写真は引っ張った量に比例して拡大する。下端は下へ動く内容と一緒にいて、上に色味の隙間が開くこともない。離すとスクロールと一緒に元の形へ収まる。名前と再生ボタンの塊は今までどおりページと一緒に下へ動き、上へスクロールしたときの固定・ぼかし・フェード、写真の通常の大きさと位置、下の間隔は変えていない。

## v17.101

- The blur at the foot of the artist photo can be seen now (the user's report: the blur at the artist photo's bottom edge loses to the gradient and is invisible). The tint gradient started at 70% of the photo's height at 95% opacity, so it covered the two blurred copies of the photo almost as soon as their masks let them in, and the lower stretch read as plain tint. The blurred copies now start higher -- the 12pt blur from 40% and the 30pt blur from 52% -- and the tint only closes over the last stretch from 86%, so the photo is seen to blur out before the page tint takes it, and the very bottom still lands on the full tint. The photo's size and place, the name and logo spacing, and the scroll pin, blur and fade are unchanged.
- アーティスト写真の下端のぼかしが見えるようになった（ユーザーの指摘:「アーティストの下はしのぼかしがグラデに負けてぼかしが見えない」）。色味のグラデーションは写真の高さの70%から不透明度95%で始まっていたため、ぼかした2枚の複製がマスクで現れ始めるそばからそれを覆ってしまい、下の部分はただの色味にしか見えなかった。今はぼかした複製がもっと上から始まり（12ptのぼかしは40%から、30ptのぼかしは52%から）、色味は86%からの最後の部分でだけ閉じる。写真がぼけて消えていくのが見えてからページの色味が引き取り、一番下は今までどおり色味そのものに着地する。写真の大きさと位置、名前とロゴの間隔、スクロールでの固定・ぼかし・フェードは変えていない。

## v17.100

- The lyrics header's ellipsis menu is dark now, letting the background show through instead of coming up as a white blur, and its items follow Apple Music's menu (the user's instruction, with Apple Music's menu over the purple lyrics background: the menu colour is whitish, so do not put a white blur on it -- and mimic every item that can be mimicked). The SwiftUI Menu took the window's light appearance, so the header menu is a UIKit button pinned to the dark interface style, whose menu material is the dark translucent one Apple Music shows. The items are Apple Music's: favourite (取り消し when favourited) and share as the top palette, 曲をピン留め (pinned songs sit at the top of the library grid and play as their own queue; the pin is saved and carried in backups), プレイリストに追加, ステーションを作成 (the queue becomes this song plus its automix, and autoplay keeps the station going), アルバムへ移動 and アーティストへ移動 with the album and artist names as subtitles, クレジットを表示 (title, artist, album, the composer the lyrics credits carry, and the lyrics provider -- nothing invented), 歌詞を共有 (opens the lyric-card selection popup on the line being sung), 問題を報告 (opens a prefilled GitHub issue for the song; nothing is sent until it is submitted there), and ライブラリから削除 under it when the song is favourited or pinned. この曲の歌詞設定 stays. Download is the one Apple Music item not mimicked: there is no offline library to download into, playback files being only a temp cache, so no dead row is shown for it. The regular player's menu, the star, and the ellipsis glyph keep their form.
- 歌詞モード上部の三点リーダーメニューが暗くなり、白いブラーではなく背景が透けて見えるようになった。項目もApple Musicのメニューに合わせた（ユーザーの指定。紫の歌詞背景の上にApple Musicのメニューが出ている画像付きで「ここの三点リーダーを押した時のメニューの色が白っぽいから白のブラー書けないようにして」「真似できる項目は全部真似」）。SwiftUIのMenuはウィンドウの明るい外観を拾っていたため、上部のメニューは暗い外観に固定したUIKitのボタンにした。そのメニューの素材は、Apple Musicが出している暗い半透明のものである。項目はApple Musicのとおりで、お気に入り（お気に入り済みのときは「取り消し」）と共有が上部のパレットにあり、曲をピン留め（ピン留めした曲はライブラリのグリッドの最上部に座り、タップするとピン留めの並びがキューになって再生される。ピンは保存され、バックアップにも入る）、プレイリストに追加、ステーションを作成（キューがこの曲とそのオートミックスになり、自動再生がステーションを続ける）、アルバムへ移動とアーティストへ移動（アルバム名とアーティスト名が副題に付く）、クレジットを表示（曲名、アーティスト、アルバム、歌詞のクレジットが持っている作成者、歌詞の提供元。無いものは作らない）、歌詞を共有（歌っている行で歌詞カードの選択ポップアップが開く）、問題を報告（その曲について記入済みのGitHub Issueが開く。そこで送信するまで何も送られない）、そしてお気に入りかピン留めのときはその下にライブラリから削除が付く。この曲の歌詞設定はそのまま残した。Apple Musicの項目で真似していないのはダウンロードだけで、ダウンロード先のオフラインライブラリがなく、再生ファイルは一時キャッシュに過ぎないため、機能のない行は置いていない。通常モードのメニュー、星、三点リーダーの形は今までどおりである。

## v17.99

- The lyrics header's title and artist take Apple Music's sizes now (the user's instruction, with an Apple Music lyrics-header crop: make the title and artist size feel like this). Measured on the crop at 3x, the title's cap height is 32px (10.7pt) against the 72pt artwork and the artist's is 27px (9pt), which is a 15pt semibold title over a 13pt artist; the lyrics header was 17pt over 15pt. The line heights and the block's top offset follow so the two lines stay centred on the artwork, as they are in the crop. The star and the ellipsis keep their 21pt form, and the regular player's title block and the history header are unchanged.
- 歌詞モード上部の曲名とアーティスト名が、Apple Musicの大きさになった（ユーザーの指定。Apple Musicの歌詞モード上部の切り抜き付きで「歌詞モードの時の上の曲名とアーティスト名のサイズ感はこれで」）。切り抜きを3倍表示で実測すると、72ptのジャケ写に対して曲名の大文字の高さは32px（10.7pt）、アーティスト名は27px（9pt）で、曲名15ptセミボールド、アーティスト名13ptに当たる。歌詞モード上部は今まで曲名17pt、アーティスト名15ptだった。行の高さと塊の上端位置もそれに合わせて、2行が切り抜きと同じくジャケ写に対して中央に来るようにした。星と三点リーダーは21ptの形のままで、通常モードの曲名の塊と履歴の上部は変えていない。

## v17.98

- The lyric glyphs float up by less now (the user's report on v17.97: the floating width is too big). The rise shrinks from 2.6pt to 1.4pt, in line with public implementations of Apple Music's rising glyphs, which travel about 1.1-1.5pt at a 30pt lyric size. The glyphs still stay raised for the rest of the line, the rise is still the smooth animated offset from v17.97, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 歌詞の文字が浮く幅が小さくなった（ユーザーの指摘。v17.97について「浮く幅が大きすぎ」）。持ち上がり量を2.6ptから1.4ptへ小さくした。Apple Musicの持ち上がる文字の公開実装では、歌詞の大きさ30ptで1.1〜1.5pt程度の移動量である。その範囲に合わせた。文字が行の残りの間上がったままなのは今までどおりで、上がる動きもv17.97の滑らかなアニメーション付きoffsetのままである。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.97

- The rising lyric glyphs float smoothly now (the user's report on v17.96: the floating movement is still jerky). Removing the quantisation in v17.96 was not the whole cause. The lift was a baselineOffset recomputed from the clock on every TimelineView frame, in both the dim and bright layers, and a changing baselineOffset invalidates the whole concatenated Text's layout each frame -- so dropped frames showed directly in the small 2.6pt travel, and the lift's speed also followed the sweep anchors' phrase speeds, changing abruptly at every phrase boundary. The glyphs now sit at their fixed measured positions with stable identities, their Texts never change, and the rise is an offset transform animated by SwiftUI -- ease-out over 0.45s and hold, interpolated at display rate -- triggered once when the front reaches each glyph. Nothing re-lays-out per frame; the only per-frame change left is the highlight mask, whose timeline now runs at up to 120Hz like the interlude dots. The glyphs still stay raised for the rest of the line, both layers still move together so no dim ghost sits underneath, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 持ち上がる歌詞の文字が、滑らかに浮くようになった（ユーザーの指摘。v17.96について「浮く動きがカクカクしてる」）。v17.96で丸めを外しただけでは原因の全部ではなかった。持ち上げは、淡い層と明るい層の両方で、毎フレーム時計から計算し直すbaselineOffsetだった。baselineOffsetが変わると、連結したText全体のレイアウトが毎フレーム無効になり、フレーム落ちが2.6ptという小さな移動の中にそのまま見えていた。持ち上がる速さもスイープのアンカーのフレーズごとの速さに追随していたため、フレーズの境目ごとに急に変わっていた。今は文字が測った固定位置に安定した識別子で置かれ、Text自体は変わらず、浮く動きはSwiftUIがアニメーションするoffsetの変形である。0.45秒のease-outで上がってそのまま保持し、表示レートで補間される。きっかけは先端がその文字に届いたときの1回だけである。毎フレーム再レイアウトされるものはなくなり、毎フレーム変わるのはハイライトのマスクだけになった。そのタイムラインは間奏ドットと同じく最大120Hzで動く。文字が行の残りの間上がったままなのは今までどおりで、両方の層が一緒に動くので淡い残像も下に座らない。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.96

- The rising lyric glyphs stay raised now instead of settling back, and the rise itself is smooth (the user's instructions, 2026-12-25: the lyric characters rise and then return to where they were -- don't let them return -- and the movement is jerky). Only the rising half of the seven-character sin^2 wave is kept: a glyph starts rising half a character before the front reaches it, reaches the full 2.6pt three characters behind the front, and stays there for the rest of the line, the way Apple Music's do, so the sung stretch sits raised as one level run and only the glyphs around the front are still climbing. When the line ends the raised sweep layer crossfades to the plain rows as it always has, so the glyphs settle with the highlight's fade rather than dropping in one frame. The jerk came from quantising the lift to 0.05pt steps: in a slow passage the value only changed every other frame or so, so the rise moved in visible ticks. The lift is continuous now. The sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 持ち上がる歌詞の文字が、元の場所に戻らず、上がったままになるようになった。上がる動き自体も滑らかになった（ユーザーの指定。2026-12-25に「歌詞の文字上がっても元の場所にもどる」「戻らないで」「あと動きがカクカクしてる」）。7文字幅のsin^2の波のうち、上がる側の半分だけを残した。文字は先端が届く半文字前から上がり始め、先端の3文字後ろで2.6ptまで上がりきり、その行の残りの間ずっとその高さにいる。Apple Musicの形である。歌い終わった部分は上がったまま一続きの平らな並びになり、まだ上がっているのは先端まわりの文字だけになる。行が終わるときは、上がったスイープの層が今までどおり通常の行へクロスフェードするので、文字は1フレームで落ちるのではなく、ハイライトのフェードと一緒に収まる。カクカクしていた原因は、持ち上がり量を0.05pt単位に丸めていたことである。遅い部分では値が2フレームに1回ほどしか変わらず、上がる動きが目に見える刻みになっていた。今は連続値である。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.95

- The rising lyric glyphs bend smoothly now instead of stepping like a staircase (the user's report on the v17.94 screen recording: "??" -- the highlighted line's bright characters sat doubled and jagged against their dim base). Two causes. The lift wave was three characters wide and 3.5pt tall, so neighbouring glyphs differed by up to about 3.7pt of baseline and the line read as steps. And the bounds-growth compensation offset the row by the largest lift among whole glyphs, which dips between characters, so the whole row bobbed once per character. The wave is now seven characters wide and 2.6pt tall (largest neighbour step about 1.2pt, peaking three characters behind the front), the compensation is the wave's continuous peak -- constant at the full amplitude while the peak is inside the row -- and both layers take their ideal height so the fixed row frame cannot shrink the grown bounds. Both layers still carry the same lift, so no dim ghost sits under a raised glyph, and the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 持ち上がる歌詞の文字が、階段状に段差になるのではなく、滑らかに曲がるようになった（ユーザーの指摘。v17.94の画面録画について「？？」。ハイライト中の行で明るい文字と淡い土台がずれて重なり、文字が二重・ガタガタに見えた）。原因は2つある。持ち上げの波が3文字幅で3.5ptの高さだったため、隣り合う文字のベースラインが最大で約3.7pt違い、行が階段のように見えたこと。そして境界の広がりへの補償が、文字単位で見た最大の持ち上がり量だけ行をずらしていたため、その最大値が文字と文字の間で落ち込み、行全体が1文字ごとに上下していたこと。今は波を7文字幅・2.6ptにし（隣同士の最大の段差は約1.2pt、頂点は先端の3文字後ろ）、補償は波の連続的な頂点にした。頂点が行の中にある間は最大値で一定である。両方の層は理想の高さを取るので、固定した行の枠が広がった境界を縮めることもない。両方の層に同じ持ち上げが付く形はそのままで、上がった文字の下に淡い残像は座らない。スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.94

- The rising lyric glyphs rise for real this time, and the row no longer bobs (the user's report on v17.93: they are sinking, and the behaviour is odd). The sign guessing stops here: Apple's baselineOffset documentation says a negative offset lowers the text with the bounds growing downward, and a positive offset raises it with the bounds growing upward to contain the raised text. That bounds growth was the actual bug all along. The lyric row is top-aligned, so the grown bounds were pinned to the row top and the whole bright line sat the peak lift lower -- the peak glyph only climbed back to the normal baseline, every other glyph sank below it, and the line bobbed as the peak changed, whichever sign was shipped. Now both layers of the row (the dim base and the bright sung text, so no dim ghost is left sitting under a raised glyph) are offset up by exactly the row's current peak lift, cancelling the bounds growth, and the row height is fixed at the plain line height so the grown bounds cannot push the rows below around. The baseline stays where the plain rows have it and the peak glyph is genuinely 3.5pt above it. The sin^2 wave around the front, the sweep, wrapping, scroll positions, left/right part sides, translation and the interlude dots are unchanged.
- 持ち上がる歌詞の文字が、今度は本当に上がるようになり、行の上下動もなくなった（ユーザーの指摘。v17.93について「下がってるし挙動おかしい」）。符号の推測はここで終わりにする。AppleのbaselineOffsetのドキュメントによれば、負のオフセットは文字を下げて境界が下へ広がり、正のオフセットは文字を上げて、上がった文字を収めるために境界が上へ広がる。その境界の広がりこそが、ずっと本当の不具合だった。歌詞の行は上端揃えのため、広がった境界の上端が行の上端に固定され、明るい行全体が持ち上がりの最大値の分だけ下に座っていた。頂点の文字は通常のベースラインまで戻るのが精一杯で、他の文字はその下へ沈み、頂点が変わるたびに行が上下していた。どちらの符号を出しても同じである。今は行の両方の層（淡い土台と明るい歌唱済みの文字。上がった文字の下に淡い残像が座らないようにするため）を、その行の現在の最大の持ち上がり量だけ正確に上へずらして境界の広がりを打ち消し、行の高さは通常の行高に固定して、広がった境界が下の行を押し動かせないようにした。ベースラインは通常の行と同じ場所にあり、頂点の文字は本当にその3.5pt上にある。先端まわりのsin^2の波、スイープ、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットは変えていない。

## v17.93

- The rising lyric glyphs actually rise now, and by more (the user's reports on the v17.92 screen recording: they are not rising, are they? -- they are sinking). Frame-checking that recording showed the bright glyphs sitting below their dim base as the front passed, so the negative baselineOffset v17.92 shipped was the sinking side after all; the lift is positive now. The travel also grows from 2pt to 3.5pt, since at 2pt the rise did not read. The sin^2 wave around the front and the bright-layer-only application are unchanged.
- 持ち上がる歌詞の文字が、今度は本当に上がるようになり、量も増えた（ユーザーの指摘。v17.92の画面録画について「あがってなくない？」「下がってるじゃん」）。その録画をフレームで確認すると、先端が通った明るい文字が淡い土台より下に座っていた。つまりv17.92で出した負のbaselineOffsetが、結局下がる側だった。持ち上げは正の側にした。移動量も2ptから3.5ptへ増やした。2ptでは上がっているように見えなかったためである。先端まわりのsin^2の波と、明るい層だけに付ける形は変えていない。

## v17.92

- The rising lyric glyphs rise in the right direction now (the user's report: when the highlight passes, the characters sink instead). The 2pt lift added in v17.90 rode baselineOffset with the wrong sign, so each glyph dipped as the front reached it instead of lifting. The sign is reversed; the 2pt travel, the sin^2 wave around the front and the bright-layer-only application are unchanged.
- 持ち上がる歌詞の文字が、正しい向きに上がるようになった（ユーザーの指摘: ハイライト通ると逆に文字下がってる）。v17.90で入れた2ptの持ち上げは、baselineOffsetの符号が逆だったため、先端が届いた文字が上がるのではなく下がっていた。符号を反転した。移動量2pt、先端まわりのsin^2の波、明るい層だけに付ける形は変えていない。

## v17.91

- Build fix only: the track menu's go-to-album button added in v17.88 was missing the colon after its label, so the build stopped at SongRow.swift with "Consecutive statements on a line must be separated by ';'". The colon is in; no behaviour changes.
- ビルド修正のみである。v17.88で入れた曲メニューの「アルバムへ移動」ボタンは、labelの後のコロンが抜けていたため、SongRow.swiftで「Consecutive statements on a line must be separated by ';'」となってビルドが止まっていた。コロンを入れた。動作の変更はない。

## v17.90

- The lyric line's characters rise as the highlight passes them now, the way Apple Music's do (the user's instruction, after checking first this time: I want to add the rising characters like Apple Music, but it failed before -- the lyric line's characters -- it failed before, didn't it -- don't start from the premise that it will break -- do the groundwork properly first, please). The groundwork is in the code's own history: the earlier rising glyphs travelled 2pt, and they failed two ways -- one Text view per character churned every frame, dropped frames irregularly and showed each drop as stutter in that small travel, and the Canvas rewrite meant to smooth them stopped the highlight advancing across the line at all, so both were reverted and the row-mask sweep came back. This time neither failed shape is used. The row-mask sweep, its front, the dim base text and every measured row height are exactly as they were; the lift is only a baselineOffset on the bright layer's single concatenated Text, moving glyphs inside their own line box, so wrapping, scroll positions, left/right part sides, translation and the interlude dots cannot be displaced by it. A glyph starts rising half a character before the front reaches it, peaks 2pt up one character after the front passes its start, and settles back two and a half characters behind the front, entering and leaving with zero slope, so the lift travels with the highlight as a small wave instead of the sung half of the line sitting raised over its dim base. Lines without syllable timing keep their plain whole-line highlight with no wave, since there is no travelling front to ride.
- 歌詞行の文字が、ハイライトの通過に合わせて持ち上がるようになった。Apple Musicの動きである（ユーザーの指定。今回は先に下調べをしてから、という条件付きで「AppleMusicみたいに文字が上がるヤツいれたいんだけど前失敗したからなー」「歌詞行の文字が！」「前失敗したじゃん」「崩れたらって言う前提がおかしいの」「ちゃんと下調べしてからおねがい」）。下調べの材料はコード自身の履歴に残っていた。前の持ち上がる文字は移動量が2ptで、失敗は2通りあった。1文字ごとにTextビューを置く形は毎フレーム作り直しになってフレーム落ちが不規則に起き、その小さな移動の中で落ちがそのままカクつきとして見えたこと。それを滑らかにするためのCanvas描き直しは、ハイライト自体が歌詞行を進まなくなったこと。どちらも戻され、行マスク方式のスイープが復活した経緯である。今回はそのどちらの形も使っていない。行マスクのスイープ、その先端、淡い土台の文字、測った行の高さはすべて今までどおりで、持ち上げは明るい層の1つの連結Textに対するbaselineOffsetだけである。文字は自分の行の箱の中で動くので、改行、スクロール位置、左右の振り分け、翻訳、間奏ドットがこれでずれることはない。文字は先端が届く半文字前から上がり始め、先端がその文字の頭を過ぎて1文字進んだところで2ptまで上がり、先端の2文字半後ろで元の位置に戻る。入りも出も傾きゼロで、歌い終わった半分が淡い土台の上に持ち上がったまま座るのではなく、持ち上げが小さな波としてハイライトと一緒に進む。音節タイミングのない行は、今までどおり行全体のハイライトのままで、波は付かない。乗るべき進む先端がないためである。

## v17.89

- Extended artwork is mirror-padded at the top now, the way Apple Music does it (the user's note, with a New My Normal album-page crop: probably only the top edge is mirror-padded a little -- that is the original's doing). The tall still is width-bound, so fitted exactly it is a little shorter than its frame; until now it was pinned to the top and the leftover height sat below it. That leftover now goes above the image as a band of its own top strip flipped vertically, so the pattern continues up to the top edge of the screen with the seam at the image's top edge against its own reflection, and the bottom edge still lands exactly on the frame's bottom, shown to its end as in v17.88. The square jacket's place and size, the title and the buttons are unchanged, and the motion video is untouched.
- 拡張アートワークの上端に、本家と同じ鏡面のかさ増しが付いた（ユーザーの指摘。ニュー・マイ・ノーマルのアルバムページ上端の切り抜き付きで「多分上端だけ少し鏡面？処理してかさ増ししてる？」「本家がね」）。縦長の拡張ジャケ写は幅で決まるため、正確に収めると枠より少し短くなる。今までは上端に固定し、余った高さは下に残っていた。その余りを今は画像の上へ回し、画像上端の帯を上下反転して足すので、模様は継ぎ目なく画面の上端まで続き、継ぎ目は画像の上端とその反転との境目になる。下端は今までどおり枠の下端にちょうど着き、v17.88のとおり最後まで表示される。四角いジャケ写の位置と大きさ、タイトル、ボタンは変えず、モーション動画にも触れていない。

## v17.88

- Extended artwork is shown to its bottom edge now, with the top edge uncut, on both the album page and in the player (the user's report, with a Mrs. GREEN APPLE album-page screenshot: it is not shown to its bottom edge, and is the top not cut a little?). The tall still was dissolving well above its bottom: on the album page it sat inside the generated background's mask and under the tint overlay, and in the player the whole artwork-and-scrim stack shared one mask, so the extended jacket faded out a third of the way up instead of reaching its bottom edge; its fitting also left the top looking slightly cut. The tall still now stays fully visible until just above its own bottom edge and only then dissolves, its fitted size is computed exactly and pinned to the top centre so neither edge is cropped or shifted, and the motion video keeps its earlier dissolve. Below the bottom edge still no jacket is used, and the square jacket's place and size, the title and the buttons are unchanged.
- Go-to-album no longer opens a completely different album (the user's report: pressing go-to-album takes me to a completely different album). The containing-album lookup adopted the fullest collection the catalogue named for the song, which puts later best-of and compilation albums first -- In the Morning, for example, could resolve to a later best album instead of the 2017 album that first contained it. Only the earliest multi-track collection is adopted now, and only after its page is fetched and shown to actually hold this track -- the same video, or the same title at nearly the same length -- under the same artist; the track's own album is verified the same way before it opens, and a tied or unverified choice keeps the single. Opening a single is better than opening a different album.
- Track menus carry a go-to-album item now (the user's instruction, with a search-results menu screenshot: put an item that jumps to the album page in places like this too). The search results menu, the artist page's top-songs menu and the album page's track menu all gain アルバムへ移動 between add-to-queue and favourite, resolving through the same verified lookup as the player, so it never opens a different album, and pushing the album page in the current tab.
- The tab bar's shape no longer collapses for a moment when it minimizes or expands (the user's report, with a screenshot: the shape changes and for a moment it looks like this -- home round, search a big rounded square, the mini player in between). The search role switch was dispatched to the next run loop, so one frame rendered with the bar already minimized but the search role not yet given. The switch is synchronous now, still with animations disabled, so the intermediate shape is never drawn. Compact keeps the separate round search button and the expanded bar keeps search inside it, as before.
- 拡張アートワークが、下端まで表示され、上端も切れなくなった。アルバムページとプレイヤーの両方である（ユーザーの指摘。Mrs. GREEN APPLEのアルバムページのスクリーンショット付きで「した端まで表示されてないのと上端少し切られてない？」）。縦長の拡張ジャケ写は、下端よりずっと上で溶けて消えていた。アルバムページでは生成背景のマスクの中にいてtintの覆いの下にあり、プレイヤーではジャケ写と覆い全体で1つのマスクを共有していたため、拡張ジャケ写は下端に届かず、3分の1ほど上で薄くなって消えていた。収め方も、上端が少し切れて見える形だった。今は縦長の静止画は自分の下端のすぐ上まで完全に見えたままにし、そこから溶けていく。収まる大きさは正確に計算して上端中央に固定するので、上下どちらの端も切り取られたりずれたりしない。モーション動画は今までどおり早めに溶けていく。下端から下では今までどおりジャケ写を使わず、四角いジャケ写の位置と大きさ、タイトル、ボタンは変えていない。
- アルバムへ移動で、全然違うアルバムが開かなくなった（ユーザーの指摘: 「アルバムへ移動を押しても全然違うアルバムに移される」）。収録アルバムの解決では、カタログがその曲について挙げた盤のうち最も曲数の多いものを採用していたため、後年のベスト盤やコンピレーションが先に来ていた。たとえばIn the Morningは、最初に収録した2017年のアルバムではなく、後年のベスト盤へ解決され得た。今は最も早い複数曲の盤だけを採用し、それも、そのページを取得して、この曲自体が入っていること（同じ動画か、同じタイトルで長さがほぼ同じこと）と、同じアーティストであることを確かめてから開く。曲自体のアルバムも同じように確かめてから開き、同点や未確認の場合はシングルのままにする。違うアルバムを開くより、シングルを表示する方がよい。
- 曲のメニューに、アルバムへ移動の項目が付いた（ユーザーの指定。検索結果の曲メニューのスクリーンショット付きで「こういう所にもアルバムページに飛べる項目置いて」）。検索結果のメニュー、アーティストページのトップソングのメニュー、アルバムページの曲メニューのすべてに、キューに追加とお気に入りの間へ「アルバムへ移動」が入り、プレイヤーと同じ確認済みの解決を通るので、違うアルバムは開かず、今のタブの中でアルバムページへ進む。
- タブバーの形が、縮小と拡大の切り替えで一瞬崩れなくなった（ユーザーの指摘。スクリーンショット付きで「形が変わって一瞬こうなる」。ホームが丸、検索が大きな角丸四角になり、ミニプレイヤーが真ん中にある形である）。検索タブの役割の切り替えを次のランループへ回していたため、バーはすでに縮小しているのに検索の役割がまだ与えられていないフレームが1枚描かれていた。今は切り替えを同周期で行い、アニメーション無効はそのままなので、中間の形は描かれない。コンパクト時は検索タブが分離した丸いボタンのまま、通常時はバーの中にあるままである。

## v17.87

- Tracks with extended artwork show it in the player now, the same way motion artwork shows (the user's instruction: tracks with extended artwork, show the extended artwork in the player just like motion artwork). Until now the album's tall still artwork -- Apple Music's extended jacket -- only appeared on the album page, and the player showed motion artwork or nothing. The player now accepts the tall still through the same fetch: full-bleed from the top edge over the generated background, dissolving into it behind the title, with the square jacket card fading out when it arrives, exactly as with the motion video. Motion stays first choice, albums with neither keep the generated background alone, and the matching stays strict -- the album itself and the artist must match, so another album's extended jacket is never adopted -- with the same cache as before. The player layout, lyrics mode and background styles are unchanged.
- 拡張アートワークがある曲は、プレイヤーでもモーションアートワークと同じように表示されるようになった（ユーザーの指定: 拡張アートワークがある曲はプレイヤーでもモーションアートワークと同じように拡張アートワーク表示させて）。今までアルバムの縦長の拡張ジャケ写はアルバムページにだけ出ていて、プレイヤーではモーションアートワークか、何もないかだった。今はプレイヤーも同じ取得で縦長の静止画を受け付け、生成背景の上に画面の上端から全画面で出し、タイトルの後ろで背景へ溶けていく。出てきたときは四角いジャケ写のカードが薄くなって消える形も、モーション動画のときとまったく同じである。モーションが最優先なのは今までどおりで、どちらもない盤は生成背景だけのままである。照合も厳しいまま、アルバム自体とアーティストが合わなければ別の盤の拡張ジャケ写は付けず、キャッシュも今までと同じである。プレイヤーの配置、歌詞モード、背景のスタイルは変えていない。

## v17.86

- The album page background is no longer an extended jacket (the user's report, with a breakfast screenshot -- what is this background -- and the follow-up: no extended background). Albums without tall artwork or motion artwork mirrored the jacket around itself, which on a photographic jacket became a blurred mass of photo: pale at the top, where the white title barely read, then stepping abruptly to the dark plain tint below. The mirrored extension is abolished; those albums now show the generated colour pools alone over a base matched to the page's text -- dark under white text, pastel under dark text -- with a scrim that deepens downward, and the fade at the bottom edge starts earlier and hands over to the tint in stages, so there is no step. Below the bottom edge still no jacket is used. Tall-artwork and motion albums show that artwork over the pools exactly as before, and the jacket's place and size, the title, the buttons, the footer and the track list layout are unchanged.
- アルバムページの背景が、ジャケ写の拡張でなくなった（ユーザーの指摘。breakfastのページのスクリーンショット付きで「なんですかこの背景笑」、続けて「拡張背景は要らないってば」）。縦長の拡張ジャケ写もモーションもない盤では、ジャケ写を鏡面に敷き詰めて拡張していたため、写真のジャケ写ではぼけた写真の塊になっていた。上部は白っぽく、白いタイトルがほとんど読めず、下部では急に暗い単色へ段差になっていた。鏡面拡張は廃止し、そういう盤は生成背景の色のプールだけを、ページの文字に合わせた土台の上に出す。白い文字の下では暗く、暗い文字の下では淡い色にし、下へ行くほど濃くなる覆いをかけた。下端のフェードも早めに始めて段階的にtintへ渡すので、段差はない。下端から下では今までどおりジャケ写を使わない。縦長ジャケ写とモーションの盤は、そのジャケ写がプールの上に出る形のままで、ジャケ写の位置と大きさ、タイトル、ボタン、フッター、曲リストの配置は変えていない。

## v17.85

- The Christmas snow is gone (the user's instruction: abolish the snow). The falling-snow decoration added for 24-25 December in v17.72-v17.74, and its own "クリスマスの雪を表示" switch in Settings, are removed. The seasonal greeting card and the limited-time Christmas icon stay as they are.
- クリスマスの雪を廃止した（ユーザーの指定: 雪廃止）。v17.72からv17.74で入れた、12月24日・25日に降る雪の飾りと、設定の「クリスマスの雪を表示」のスイッチを外した。季節の挨拶カードと期間限定のクリスマスアイコンは今までどおりである。

## v17.84

- The lyric lines below the focus start moving within a narrower window now (the user's report: the spread of times at which the lyric lines start moving is too wide). In the scroll cascade, each row below the focus waited 0.065s longer than the row above it before starting its travel, so with ten rows below, the last row only started 0.65s after the focus line. The per-row start delay is 0.04s now, so the last of ten rows starts 0.40s after the focus, and the cascade's total duration shrank to match (0.66s plus 0.016s per row below, instead of 0.048s), so there is no dead tail after the last row lands. The focus line's own travel, the highlight sweep, left/right part sides, translation, line wrapping and the interlude dots -- including the final large contraction's shape and spacing, the fixed centre dot, and the dots' disappearance and lyric-arrival timing -- are unchanged.
- フォーカスの下の歌詞行が、動き始める時間の幅が狭くなった（ユーザーの指摘: 歌詞の行が動き始める時間の幅が大きすぎる）。スクロールのカスケードでは、フォーカスの下の行は上の行より0.065秒ずつ遅れて動き始めていたため、下に10行あると最後の行はフォーカスの行から0.65秒遅れてようやく動き始めていた。今は1行あたりの開始の遅れを0.04秒にしたので、10行下の最後の行でもフォーカスから0.40秒で動き始める。カスケード全体の長さもそれに合わせて短くした（0.66秒に下の行1つあたり0.016秒。今までは0.048秒だった）ので、最後の行が着いたあとに何も起きない間は残らない。フォーカスの行自体の移動、ハイライトのスイープ、左右の振り分け、翻訳、改行、間奏ドットは変えていない。最後の大きな収縮の形と間隔、中央ドットの固定、ドットの消失と歌詞到着のタイミングも今までどおりである。

## v17.83

- The lyric card sits on the lyrics-mode background now, and the card itself is translucent (the user's instruction: make the lyric card's background the same as lyrics mode, and make the card translucent). The card sheet no longer blows the jacket up and blurs it behind the card; it shows the same generated background lyrics mode shows, following the lyrics-mode background style, brightness and saturation settings. The card's fill is lighter -- a thin material with a faint dark wash and a hairline edge -- so the background shows through it while the white lyrics stay readable. The shared picture is drawn the same way, one frozen frame of that background with the translucent card centred on it, still at 1080x1350. The selection popup and the lyrics display itself are unchanged.
- 歌詞カードの背景が、歌詞モードと同じ背景になり、カード自体も半透明になった（ユーザーの指定: 歌詞カードの背景は歌詞モードと同じ背景で、カードは半透明）。カード画面では、ジャケ写を拡大してぼかしたものを背景にするのをやめ、歌詞モードで出ている生成背景そのものを、歌詞モードの背景スタイル、明るさ、彩度の設定に追従して出すようにした。カードの塗りは薄くして、薄いマテリアルに淡い暗い色と細い縁を付けた形にしたので、背景が透けて見えながら、白い歌詞は読めるままである。共有する画像も同じ形で描かれ、その背景の一瞬を止めた絵の中央に半透明のカードが乗る。大きさは今までどおり1080x1350である。選択ポップアップと歌詞表示自体は変えていない。

## v17.82

- Lyric-card selection happens in a popup now (the user's instruction: long-press the lyrics so a popup appears, choose the lyrics there, and the chosen lyrics are highlighted). Long-pressing a line opens a popup listing the song's lines, scrolled to the pressed line, which starts out chosen and highlighted; tapping another line moves the far end of the range (up to twelve lines) and every chosen line stays highlighted in the popup, with the count at the top. Cancel, or tapping outside, closes the popup and hands the follow scroll back; creating the card closes the popup and opens the same card sheet as before, shareable or saveable as a picture. Highlight, left/right part sides, translation, interlude dots, line wrapping and tap-to-seek are unchanged.
- 歌詞カードの選択が、ポップアップの中でできるようになった（ユーザーの指定: 歌詞を長押ししたらポップアップが出てそこで歌詞選択したら選択した歌詞がハイライトされるようにして）。行を長押しすると、その曲の歌詞が並んだポップアップが、押した行の位置までスクロールした状態で開く。押した行は最初から選ばれてハイライトされている。別の行をタップすると範囲の反対側の端が移り（最大12行）、選んだ行はポップアップの中でハイライトされたままになる。選んだ行数は上に表示される。キャンセルするか外側をタップするとポップアップが閉じて追従スクロールに戻り、カードを作成するとポップアップが閉じて、今までと同じカード画面が開く。画像として共有・保存もできる。ハイライト、左右の振り分け、翻訳、間奏ドット、改行、タップでのシークは変えていない。

## v17.81

- Sing actually removes the voice now (the user's report: the voice does not disappear in Sing). The AI path's residual mop-up was weaker than the simple mode's own removal -- after subtracting the separated stem it only took the centre vocal band to 35% and the side band to 60% at level 0, where the simple mode takes them to 0% and 25% -- so the better the AI separation engaged, the more voice came back; an offline model of a lightweight stem puts that at only about -10 dB of vocal residual, plainly audible. The mop-up is now gated by the separated stem's own envelope: while the stem says someone is singing it works at simple-mode strength or beyond (centre to 5%, side to 20% at level 0, about -24 dB residual in the same model), and between phrases it relaxes toward the old factors so the accompaniment's centre does not stay thinned through intros and breaks. Bass below the lowpass is preserved, level 1 is untouched, and Sing's button, Liquid Glass bar, colours, model choices, simple/AI distinction, beta labelling and status display are unchanged.
- Singで声が実際に消えるようになった（ユーザーの報告: Singの声が消えない）。AI側の残り消しが、簡易モード自体の消し方より弱かった。分離したステムを引いたあと、レベル0でも中央のボーカル帯域を35%まで、横の帯域を60%までしか下げておらず、簡易モードはそれぞれ0%と25%まで下げるため、AI分離が効くほど声が戻ってきていた。軽量ステムのオフラインモデルでは、声の残りは約-10dBで、はっきり聞こえる水準である。今は残り消しを分離ステム自体の音量で制御し、ステムが歌唱中だと示す間は簡易モード並み以上に強く効かせ（レベル0で中央5%、横20%まで。同じモデルで残り約-24dB）、フレーズの間では前の係数へ緩めて、イントロや間奏で伴奏の中央が痩せたままにならないようにした。ローパスより下の低音は保たれ、レベル1では何も変わらない。Singのボタン、Liquid Glassバー、色、モデル選択、簡易／AIの別、beta表示、状態表示は変えていない。

## v17.80

- The play/pause icon now follows playback the system stops behind the app's back (the user's report: even when playback is stopped on the system side, the player side stays on the playing icon). isPlaying was only reconciled inside the periodic time observer, which stops firing the moment time stops advancing, so an interruption, another app taking audio, or headphones being unplugged paused the player without the icon ever hearing about it. The player's own timeControlStatus is observed now, with the audio-session interruption and route-change notifications as a backstop, and the corrected rate is pushed to Now Playing as well. Ordinary play/pause, the queue and the download playback are unchanged.
- システム側で再生が止められたときも、再生・一時停止のアイコンが実際の状態に合うようになった（ユーザーの報告: システム側で再生止められてもプレイヤー側は再生中のアイコンのまま）。isPlayingの照合は定期的な時間オブザーバーの中だけで行われていたが、これは時間が進まなくなった瞬間に発火しなくなるため、割り込みや、他のアプリが音声を取ること、イヤホンの切断でプレイヤーが止まっても、アイコンには伝わらなかった。今はプレイヤー自身のtimeControlStatusを監視し、オーディオセッションの割り込み通知とルート変更通知も補助にしている。直った再生速度はNow Playingにも送られる。通常の再生・一時停止、キュー、ダウンロード再生の仕組みは変えていない。

## v17.79

- A limited-time Christmas icon (the user's instruction, with the icon files attached: for Christmas only, make the default icon this one, so people on the default icon get it automatically; put the two limited-time icons in a limited-time section on the icon settings screen; and remove the names under the custom icons). On 24-25 December, anyone using the default icon is switched to the red Christmas icon automatically on launch (and when returning to the app), and switched back to the default when the season ends; iOS shows its own confirmation alert for each change, so it cannot be silent, but it happens once each way. Anyone who picked a custom icon is left alone, an icon picked by hand is never overridden (a hand-picked Christmas icon stays after the season), and picking the default during the season opts out for that year. The icon settings screen has a 期間限定 section with the two Christmas icons, red and dark, above the custom icons, and the names under the icons are gone. The existing icons' shapes and designs are unchanged.
- 期間限定のクリスマスアイコンが入った（ユーザーの指定。アイコンのファイル付きで「クリスマスだけデフォルトアイコンをこれにして！デフォルトにしてる人は勝手にこれに変わるようにして設定のアイコン画面では期間限定のとこに二つの期間限定アイコン置いてカスタムアイコンのアイコンの下の名前削除して」）。12月24日・25日は、デフォルトのアイコンを使っている人は、起動時（とアプリに戻ったとき）に自動で赤いクリスマスアイコンへ切り替わり、期間が終わるとデフォルトへ戻る。アイコンの変更ではiOSの確認アラートが毎回出るため無言ではできないが、切り替えは行きと帰りで一度ずつだけである。カスタムアイコンを選んでいる人は変えず、手で選んだアイコンは上書きされない（手で選んだクリスマスアイコンは期間が終わってもそのまま残る）。期間中にデフォルトを手で選ぶと、その年は自動切り替えの対象から外れる。設定のアイコン画面には「期間限定」の区分があり、カスタムアイコンの上に赤とダークの二つのクリスマスアイコンが並ぶ。アイコンの下の名前表示はなくなった。既存のアイコンの形とデザインは変えていない。

## v17.78

- Scrolling an artist page no longer pops back to the previous page (the user's report: scrolling the artist page returns me to the previous page). The search tab was declared as two conditional tabs -- with the separate search role while the tab bar was minimized in the compact row, and as an ordinary tab in the expanded bar -- so every scroll that minimized or expanded the bar swapped the declaration and rebuilt the search tab's navigation stack, throwing away the page on it. It is one tab declaration now whose role value changes in place, so the stack and the artist page on it survive the minimize / expand switch. The compact row's shape (home circle, mini player, search circle), the expanded bar's shape, the artist page layout, logo spacing and motion banner are unchanged.
- アーティストページをスクロールしても、前のページに戻されなくなった（ユーザーの報告: アーティストページをスクロールすると前のページに戻されるバグ）。検索タブは、タブバーがコンパクト行に最小化している間は分離した検索役割のタブ、通常のバーでは普通のタブ、という2つの条件分岐のタブとして宣言されていたため、スクロールでバーが最小化・展開するたびに宣言が入れ替わり、検索タブのナビゲーションスタックが作り直されて、その上に開いていたページが捨てられていた。今は1つのタブ宣言で、役割の値だけがその場で変わる形にしたので、スタックも、その上のアーティストページも、最小化と展開の切り替えを生き延びる。コンパクト行の形（ホーム丸、ミニプレイヤー、検索丸）と通常のバーの形、アーティストページの配置、ロゴの間隔、モーションバナーは変えていない。

## v17.77

- The album page's tall artwork no longer looks pushed up (the user's report, with a Unity screenshot: is it not pushed up? -- the embedded jacket sat against the top of the screen, its bottom edge cut hard, and a band of generated background showed between it and the title). The tall still was nudged up 36pt so the embedded jacket would clear the title; at its natural place it clears the title anyway, so the nudge is gone and the jacket sits where the artwork designs it. The album page's fade over the tall still and motion video also starts a little earlier, so the jacket's bottom edge dissolves into the generated background before the title instead of ending on a hard cut. Below the bottom edge still no jacket is used, as before, and the jacket's size, the title, the black top buttons, the footer and the track list layout are unchanged; the player screen is unchanged.
- アルバムページの縦長拡張ジャケ写が、上に押し上げられた見た目でなくなった（ユーザーの指摘。Unityのページのスクリーンショット付きで「なんか上に押し上げられてない？」。埋め込みのジャケ写が画面の上端に寄り、下端が硬く切れて、タイトルとの間に生成背景の帯が入っていた）。縦長の静止画は、埋め込みのジャケ写がタイトルに被らないよう36pt上へずらしてあったが、そのままの位置でもタイトルには被らないため、ずらしを外して、ジャケ写が本来の位置に収まるようにした。アルバムページで縦長の静止画とモーション動画にかかるフェードも少し早めに始まるようにしたので、ジャケ写の下端は硬く切れず、タイトルの手前で生成背景へ溶けていく。下端から下では今までどおりジャケ写を使わず、ジャケ写の大きさ、タイトル、黒い上部ボタン、フッター、曲リストの配置は変えていない。再生画面も今までどおりである。

## v17.76

- Lyric cards, the Apple Music way (the user's instruction, with a screenshot of an Apple Music card: long-press the lyrics, choose lines, and make a card like this). Long-pressing a line in lyrics mode starts a selection anchored on that line, with a haptic tick; tapping another line moves the far end of the range (up to twelve lines), the chosen lines are washed in a pale highlight, and the follow scroll stays held while picking so the lines do not travel away. A bar at the bottom shows how many lines are chosen, with cancel and create-card buttons; ordinary taps still seek, and cancelling hands the follow back. The card is the sample's shape: the jacket blown up and blurred behind a rounded card, the chosen lines in bold white at the top, and under a divider the jacket thumbnail, the title, the artist and LyricFlow where the service name sits (no Apple Music logo). It can be shared or saved as a picture through the share sheet, rendered at 1080x1350 with the same blurred jacket and card. Highlight, left/right part sides, translation, interlude dots and line wrapping are unchanged.
- 歌詞カードが、Apple Musicと同じ形で作れるようになった（ユーザーの指定。Apple Musicのカードのスクリーンショット付きで「AppleMusicと同じで歌詞長押しで歌詞選択してこんな感じの歌詞カード作れるようにして」）。歌詞モードで行を長押しすると、その行を起点に選択が始まり、触覚の反応もある。別の行をタップすると範囲の反対側の端が移り（最大12行）、選んだ行は淡く光って示される。選んでいる間は追従スクロールが止まるので、行が逃げていかない。下のバーには選んだ行数と、キャンセルとカードを作成のボタンが出る。通常のタップは今までどおりシークし、キャンセルすると追従に戻る。カードは見本の形で、ジャケ写を拡大してぼかした背景の中央に角丸のカードがあり、上部に選んだ歌詞が白い太字で並び、区切り線の下にジャケ写のサムネイル、曲名、アーティスト名、そしてサービス名の位置にLyricFlowが入る（Apple Musicのロゴは使わない）。共有シートから画像として共有・保存でき、1080x1350で、ぼけたジャケ写とカードはプレビューと同じ形で描かれる。ハイライト、左右の振り分け、翻訳、間奏ドット、改行は変えていない。

## v17.75

- The album page no longer uses the jacket below its bottom edge (the user's instruction, with a screenshot of the Brand New page: do not use the jacket at the bottom edge -- the tall artwork ran full-screen and blurred red and blue jacket pattern was left behind the track list, footer, mini player and tab bar). Every jacket-derived layer -- the generated and mirrored background, the tall still artwork and the motion video -- is now masked to the top of the page, fading out between 52% and 62% of the screen height, the motion frame's bottom edge, and below that only the plain tint gradient remains. The jacket's place and size, the title, the black top buttons, the footer and the track list layout are unchanged, as are motion pages hiding the still jacket and the player screen.
- アルバムページの下端から下では、ジャケ写を使わなくなった（ユーザーの指定。Brand Newのページのスクリーンショット付きで「下はしはジャケ写使わないで」。縦長の拡張ジャケ写が全画面に出て、曲リスト、フッター、ミニプレイヤー、タブバーの後ろにぼけた赤と青のジャケ写模様が残っていた）。ジャケ写由来の層は全部、生成背景と鏡面拡張、縦長の静止画、モーション動画まで、ページの上部だけにマスクされ、画面の高さの52%から62%の間で薄くなって消える。62%はモーションの枠の下端である。それより下は、模様のないtintのグラデーションだけが残る。ジャケ写の位置と大きさ、タイトル、黒い上部ボタン、フッター、曲リストの配置は変えていない。モーション盤で静止画を隠す形と再生画面も今までどおりである。
## v17.74

- The Christmas snow now falls only briefly at launch instead of all the time (the user's instruction: not falling forever, just a little at first), and never over the player (the user's follow-up: do not let it fall on the player). It falls at full strength for eight seconds after launch, fades out over the next two, and then stops; opening the full player hides it at once, and the clock keeps running, so closing the player after those ten seconds does not bring it back. It also has its own switch now, "クリスマスの雪を表示" in Settings next to the seasonal greeting toggle, on by default, so the snow can be turned off without losing the greeting (the user's follow-up: make it possible to turn off in settings). It still appears only on 24-25 December, follows the seasonal greeting setting as well, takes no touches, and pauses while the app is inactive; the flakes' depth and soft edges, the greeting card, player layout and icons are unchanged.
- クリスマスの雪が、ずっと降り続けるのではなく起動直後に少しだけ降るようになった（ユーザーの指定: 雪はずっと降るんじゃなくて最初少しで）。プレイヤーの上にも降らなくなった（ユーザーの追加指定: プレイヤーには降らせないで）。起動後8秒間はそのまま降り、次の2秒で薄くなって止まる。フルプレイヤーを開くとすぐ消え、時間は進み続けるので、10秒過ぎてからプレイヤーを閉じても戻ってこない。雪専用の設定も付いた。設定の季節の挨拶の隣にある「クリスマスの雪を表示」で、デフォルトはオン。挨拶を消さずに雪だけオフにできる（ユーザーの追加指定: 設定でオフできるように）。12月24日・25日だけ出て、季節の挨拶の設定にも連動し、操作は受け取らず、アプリが非アクティブの間は止まる点は今までどおり。雪片の奥行きと柔らかい縁、挨拶カード、プレイヤーの配置、アイコンは変えていない。

## v17.73

- The Christmas decoration is snow alone now. The garland with its coloured ornaments and stars is gone (the user, seeing it: it looked like flat shapes stuck on -- snow only), and the snow itself is better: seventy flakes at different depths, far ones small, faint and slow, near ones larger with a soft dissolving edge and a slightly faster, wider drift, each drawn as a radial gradient instead of a flat disc so no hard circle edge shows. It still appears only on 24-25 December, follows the seasonal greeting setting, takes no touches, and pauses while the app is inactive. The greeting card, player layout and icons are unchanged.
- クリスマスの飾り付けが雪だけになった。色とりどりのオーナメントと星のガーランドは外した（ユーザーの評価: なんかコードで図形はつけた感が…／雪だけで！）。雪自体の質も上げて、奥行きの違う雪片70粒が降る。遠くのものは小さく淡くゆっくり、近くのものは大きく縁が溶けるようにぼけて、少し速く広く漂う。各粒は平たい円ではなく放射状のグラデーションで描くので、硬い円の縁は出ない。12月24日・25日だけ出て、季節の挨拶の設定に連動し、操作は受け取らず、アプリが非アクティブの間は止まる点は今までどおり。挨拶カード、プレイヤーの配置、アイコンは変えていない。

## v17.72

- Christmas decorations on Christmas Eve and Christmas Day: a garland with coloured ornaments and stars along the top of the screen and gentle falling snow over the whole app, drawn with shapes only (no emoji), non-interactive so nothing underneath is blocked. The snow pauses while the app is inactive, and the decorations follow the existing seasonal greeting setting, so turning that off in Settings hides them too; outside 24-25 December nothing is shown. The greeting card, player layout and icons are unchanged.
- クリスマスイブとクリスマスの飾り付け。画面上部に色とりどりのオーナメントと星のガーランド、アプリ全体に静かに降る雪を、図形だけで描く（絵文字は使わない）。操作は受け取らないので下の画面はそのまま触れる。雪はアプリが非アクティブの間止まり、飾りは既存の季節の挨拶の設定に連動するので、設定でオフにすると一緒に消える。12月24日・25日以外は何も出ない。挨拶カード、プレイヤーの配置、アイコンは変えていない。

## v17.71

- No code changes. The v17.70 build stayed queued, so this release only bumps the version and re-pushes to run the build again; everything in it is v17.70's content.
- コードの変更はない。v17.70のビルドがQueuedのまま止まっていたため、版を上げてpushし直し、ビルドをもう一度走らせるだけの版で、中身はv17.70のままである。

## v17.70

- The search tab now separates only in compact mode by default: an ordinary tab inside the expanded bar, and the separate round button in the minimized compact row (the user's instruction: make not separated in the normal state and separated in compact mode the default). The two old toggles -- separate the search tab, and do not separate it in the normal state -- are one choice now, "コンパクト時のみ" (compact only, the default), "常に分ける" (always) or "分けない" (never), stored under a fresh key, so an install where separating had been switched off, and the compact row therefore never separated either, migrates to the default shape instead of staying that way. Choosing always or never afterwards is kept as before. The compact row's shape (home circle, mini player, search circle) and the expanded bar's shape are unchanged.
- Switching between the normal and compact shapes no longer makes the search tab swell larger for a moment (the user's follow-up: there is a bug where the search tab gets big for an instant). The role is given and taken as the mini-player accessory reports the minimized inline placement, and that state change was animated, so the tab grew past its round-button size before settling. The switch now runs with animations disabled, so the tab simply is its new shape; the minimize and expand motion of the bar itself is the system's and is unchanged.

- 検索タブが、デフォルトでコンパクト時のみ分かれるようになった。通常時はバー内の一つのタブで、最小化したコンパクト表示では分かれた丸いボタンになる（ユーザーの指定: 通常時では検索タブ分かれてなくて、コンパクトモードの時は検索タブ分かれてるのをデフォルトにして）。前の2つのトグル（検索タブを分ける／通常時は検索タブを分けない）は1つの選択になり、「コンパクト時のみ」（デフォルト）、「常に分ける」、「分けない」から選ぶ。新しいキーで保存するため、分ける設定がオフになっていてコンパクト時も分かれなかった端末も、そのままではなくデフォルトの形へ移行する。その後に常に分ける／分けないを選んだ場合は、今までどおりその選択が保たれる。コンパクト表示の形（ホームの丸・ミニプレイヤー・検索の丸）と通常時の形は変えていない。
- 通常時とコンパクト時の切り替えで、検索タブが一瞬大きくならなくなった（ユーザーの追加指摘: なんか検索タブが一瞬大きくなるバグがあるからさ）。ミニプレイヤーが最小化した配置を報告するタイミングで検索の役割を付け外ししており、その状態変更にアニメーションが付いていたため、丸いボタンの大きさに収まる前にタブが膨らんでいた。今は切り替えをアニメーションなしで行うので、タブはそのまま新しい形になる。バー自体の最小化・展開の動きはシステムのもので、変えていない。

## v17.69

- Sing, volume and EQ fixes from a patch the user sent (made on the Codex side), adopted after checking it against the current code. In Sing, a frame the stem does not cover no longer replays the previous block's scratch samples: the last AI correction is held and faded out with the blend instead, and the AI lowpass state is re-seeded from the fallback so the next covered frame does not jump. Sound Check's loudness target is 2 dB higher, still capped at unity gain, so levelled tracks sit a little louder. The EQ's automatic headroom is smaller (half the largest boost plus the band-overlap term, instead of 0.7x plus at least 3 dB), so boosted settings keep more of their level. The curve EQ's frequency labels now name the bands they actually move (64, 125, 500, 1k, 2k, 16k), dragging keeps the band grabbed at the start instead of switching bands mid-drag, and the bands between the six curve points are filled in by interpolation on the log-frequency axis. Sing's button, colours, model choices, beta labelling and status display, the volume bar, and both EQ styles are otherwise unchanged.
- ユーザーが送ってくれたパッチ（Codex側で作成）の、Sing・音量・EQの修正を、現在のコードと照合した上で取り込んだ。Singでは、ステムがカバーしていないフレームで前ブロックのスクラッチサンプルを再生しなくなった。最後のAI補正を保持してブレンドと一緒にフェードアウトさせ、AI側のローパス状態もフォールバック側から引き継ぐので、次にカバーされたフレームで跳ねない。サウンドチェックのラウドネス目標は2dB高くなり、上限は今までどおり等倍なので、音量を揃えた曲が少し大きくなる。EQの自動ヘッドルームは小さくなり（最大ブーストの0.7倍＋最低3dBではなく、最大ブーストの半分＋帯域の重なり分）、ブーストした設定の音量がより保たれる。カーブEQの周波数ラベルは、実際に動かす帯域の名前（64、125、500、1k、2k、16k）になり、ドラッグ中は掴んだ帯域のまま途中で切り替わらず、6つのカーブ点の間の帯域は対数周波数軸の補間で埋まる。Singのボタン、色、モデル選択、beta表示、状態表示、音量バー、2種類のEQは他に変えていない。

## v17.68

- Album pages now show Apple Music's own extended jacket when the album has one (the user found the real asset, a 1200x1600 tall image of the New My Normal single with its liquid pattern extending past the jacket, and sent a patch adding it). Earlier research had concluded no tall still asset existed; it does, as the header lockup's tallArtwork in the album page's embedded JSON, verified against the live pages: that single carries a Features tallArtwork at 2048x2732, Super Shy a video-preview one, and albums without one carry null. The patch's extraction is adopted with its safeguards -- only the album header is read, never a related release further down, and the image must come from an mzstatic host and actually be tall -- on top of the existing strict album-and-artist matching, so another album's extended jacket is never adopted. Motion artwork still comes first; the tall still fills in only when there is no motion video, standing in for the square jacket the way the motion does, nudged up so its embedded jacket clears the title, and it is cached like the motion URL. The patch's other changes are not adopted: the mirrored jacket extension stays as the fallback for albums with neither motion nor tall artwork instead of being replaced by a plain scaled jacket, and the square jacket keeps its 258pt frame, corner radius and spacing instead of growing. The player screen is unchanged; the fetch is shared so it can be reused there later.
- アルバムページが、盤に用意されている場合はApple Music自体の拡張ジャケ写を表示するようになった（ユーザーが実物のアセットを見つけた。ニュー・マイ・ノーマルの、液体模様がジャケ写の外へ広がる1200x1600の縦長画像で、それを追加するパッチも送ってくれた）。以前の調査では縦長の静止画アセットは無いと結論していたが、実際にはアルバムページの埋め込みJSONにあるヘッダーのtallArtworkとして存在し、実ページで確認した。そのシングルには2048x2732のFeaturesのtallArtworkがあり、Super Shyには動画プレビュー由来のものがあり、無い盤ではnullになっている。パッチの抽出は、その安全策ごと採用した。読むのはアルバムのヘッダーだけで、下にある関連盤は決して読まず、画像はmzstaticのホストから来て実際に縦長でなければならない。既存の厳しいアルバムとアーティストの照合の上でのことなので、別の盤の拡張ジャケ写が付くことはない。モーションアートワークが今までどおり優先で、縦長の静止画はモーション動画が無い場合だけを埋め、モーションと同じように静止画ジャケ写の代わりになる。埋め込まれたジャケ写がタイトルに被らないよう少し上へずらし、モーションのURLと同じようにキャッシュする。パッチの他の変更は採用していない。鏡面でジャケ写を拡張する背景は、モーションも縦長アートワークも無い盤のフォールバックとして残し、ただ拡大したジャケ写には置き換えていない。静止画ジャケ写も大きくせず、258ptの枠、角の丸み、間隔を保っている。再生画面は変えておらず、取得の仕組みは後でそちらでも再利用できる形にしてある。

## v17.67

- Chorus lines no longer sit in the centre: in a song with part data every line is now left or right (the user's instruction: remove the centre placement for the lyric chorus, left or right). The first singer still sits left and the second right; a third or later singer takes the next side in turn (left, right, left, ...) instead of the centre, and a group or other part -- the chorus -- sits opposite the singer before it, a run of lines from the same group part staying on that one side instead of flipping line by line. A chorus before anyone has sung sits opposite the first singer who follows. Wrapped rows, the current line's growth anchor and the translation row all follow the line's side, the sweep still travels left to right in reading order, and the Mac lyrics panel uses the same sides. A song without part data is unchanged, as are the faint translation highlight, background-vocal sizing, overlapping lines, the interlude dots and scroll following.
- コーラスの行が真ん中に配置されなくなった。パート情報がある曲では、すべての行が左か右になる（ユーザーの指定: 歌詞のコーラスで真ん中に配置するのはなくして左か右で）。最初の歌い手は今までどおり左、2人目は右で、3人目以降は真ん中ではなく次の側を順に取る（左、右、左、…）。グループやその他のパート、つまりコーラスは、直前の歌い手の反対側に寄り、同じグループパートの連続した行は行ごとに反転せずその側に留まる。誰も歌う前のコーラスは、その後に来る最初の歌い手の反対側に寄る。折り返した行、現在の行が大きくなる基準側、翻訳行はすべて行の側に揃い、スイープは読み順どおり左から右へ進み、Macの歌詞パネルも同じ側を使う。パート情報が無い曲は今までどおりで、翻訳の淡いハイライト、バックボーカルの大きさ、被り行、間奏ドット、スクロール追従も変えていない。

## v17.66

- The album page now extends the jacket itself over the whole screen instead of only changing the background colour (the user's reports on v17.64, with the New My Normal single page: it is not full-screen at all; the pattern is not being extended; you are only changing the background -- the page was a flat dark green and the bright liquid pattern showed only as a frame around the jacket). The previous form scaled one blurred copy of the jacket up 1.7x, which pushed its border pattern off-screen and left the jacket's flat centre colour covering the page. Now the artwork is tiled mirrored around a central copy the size of the page's jacket frame, so its own pattern continues past the jacket's edges, seam-continuous, over the full screen the way Apple Music's album page spreads it, with only a light blur and a slight darkening so the real jacket, the title and the black top buttons stay readable; no separately generated pool pattern is laid over it any more, and the tint dissolve now starts lower so the pattern stays clear over the top half and beyond. The jacket's place and size, the footer, motion pages hiding the still jacket, and the player screen's background are unchanged.
- アルバムページが、背景色を変えるだけではなく、ジャケ写自体を画面全体へ拡張するようになった（v17.64へのユーザーの報告。ニュー・マイ・ノーマルのシングルページで「全然全画面表示じゃないじゃん」「拡張できてなくない？」「はいけい変えてるだけじゃん」。ページは濃緑の単色で、明るい液体模様はジャケ写の周りの枠としてしか見えていなかった）。前の形はジャケットをぼかしたコピーを1.7倍に拡大していたため、縁の模様が画面外へ押し出され、ジャケット中央の平たい色がページを覆っていた。今はジャケ写を、ページのジャケ写枠と同じ大きさの中央のコピーの周りに鏡面で敷き詰めるので、ジャケ写自体の模様が枠の外へ継ぎ目なく続いて、Apple Musicのアルバムページのように全画面へ広がる。ぼかしは軽く、少し暗くするだけなので、本物のジャケ写、タイトル、黒い上部ボタンは読みやすいままである。別に生成したプール模様を重ねることもやめ、色へ溶ける位置も下げたので、模様は上半分を越えてはっきり見える。ジャケ写の位置と大きさ、下部表示、モーション盤で静止画を隠す形、再生画面の背景は変えていない。

## v17.65

- Playback no longer dies at the first megabyte (the user's device log of 2026-12-24: on nearly every track the download answered 403 at offset 1048576, shrinking the range did not help, and after two retries playback failed outright, while the night before the same tracks downloaded fine). The visionOS client, tried first because it used to serve direct URLs with no PO token and no range cap, now gets the same 1 MiB cap tokenless googlevideo URLs have always had: the first four 256 KB ranges arrive and everything past exactly 1 MiB is refused, whatever the range size. A visionOS stream is now probed with a 2-byte range just past the cap before it is handed out, and a capped one falls through to the existing PO-token clients (ANDROID first, as before) instead of stranding the track; it is kept only as a last resort if every token client fails too. If a download still hits the cap, it fails at once instead of shrinking ranges in vain, and playback re-resolves once skipping visionOS so a PO-token client mints the URL, rather than handing the capped URL to AVPlayer or retrying the same way three times. Prefetch goes through the same probe, so next tracks are cached whole again. Error wording stays polite Japanese, and playback, queue, Sing and EQ are otherwise unchanged.
- 再生が最初の1MBで止まらなくなった（2026-12-24のユーザーの実機ログ: ほぼ全曲でダウンロードがoffset 1048576で403になり、範囲を縮めても効かず、再試行2回の後に再生自体が失敗していた。前の夜は同じ曲が問題なくダウンロードできていた）。POトークンなし・範囲上限なしで直接URLを返していたため最初に試していたvisionOSクライアントに、トークンなしのgooglevideo URLに昔からあった1MiBの上限が付くようになった。最初の256KB範囲4つは届き、ちょうど1MiBを超えた分は範囲の大きさによらず拒否される。今はvisionOSのストリームを渡す前に上限のすぐ先へ2バイトの範囲で確認し、上限に当たる場合は曲を止めずに既存のPOトークン経路（今までどおりANDROIDが先）へ進む。上限付きのストリームは、トークン経路が全部失敗したときの最後の手段としてだけ残す。ダウンロードがそれでも上限に当たった場合は、範囲を無駄に縮めずすぐ失敗し、上限付きURLをAVPlayerに渡したり同じ方式で3回繰り返したりせず、visionOSを飛ばして一度だけ再解決してPOトークン経路のURLで取り直す。先読みも同じ確認を通るので、次の曲も全体がキャッシュされる。エラー表示は敬語の日本語のままで、再生・キュー・Sing・EQは他に変えていない。

## v17.64

- The mini player's title and artist name are a little smaller (the user's follow-up: make the mini player's title and artist name a bit smaller). The title goes from 15pt to 13.5pt and the artist from 12pt to 11pt, keeping their relative sizes; the mini player's height and layout, and the marquee's direction and speed, are unchanged.
- ミニプレイヤーの曲名とアーティスト名が、少し小さくなった（ユーザーの追加指定: ミニプレイヤーは曲名とアーティスト名もう少し小さくして）。曲名は15ptから13.5ptへ、アーティスト名は12ptから11ptへし、相対的な大きさの関係は保っている。ミニプレイヤーの高さやレイアウト、マーキーの向き・速度は変えていない。

## v17.63

- Opening an album from a track now lands on the album that contains it, not the pre-release single it was first issued as (the user's report, with a screenshot of Hey! Say! JUMP's TRUE opening as a one-track single wearing the Juliet jacket: in Apple Music it is the album, but LyricFlow has the advance-release version pinned -- TRUE was a 2026-11-01 advance single and the album Juliet followed on 2026-11-10). A track's stored album name is usually that single's name, or empty so the track title stands in, and the plain title search then matched the single exactly and stayed there. When the direct match already is a multi-track album under its own name it opens as before; otherwise the containing collection is looked up in the iTunes catalogue by exact song and agreeing artist (verified live for TRUE: collection Juliet, 12 tracks), and only adopted after its YouTube Music page is fetched and shown to actually contain this track among several, under the same artist, so another edition is never substituted on a guess. A song that only exists as a single keeps opening as that single, and opening a single itself -- from search results or the artist page's singles carousel -- is unchanged, as are playback, queue and prefetch.
- 曲からアルバムを開くと、先行配信シングル版ではなく収録アルバム版が開くようになった（ユーザーの報告。Hey! Say! JUMPのTRUEがJulietのジャケ写で1曲のシングル扱いで開くスクリーンショットと「AppleMusicではアルバムなんだけどLyricFlowは先行配信版がピン留めされてる」。TRUEは2026年11月1日の先行配信シングルで、アルバムJulietは11月10日に続いた）。曲に保存されたアルバム名はたいていそのシングルの名前で、空の場合は曲名が代わりに入るため、素のタイトル検索ではシングルに完全一致してそこに固定されていた。今は、直接の一致が既に自分の名前を持つ複数曲のアルバムなら今までどおりそれを開き、そうでない場合はiTunesカタログで曲名の完全一致とアーティストの一致から収録盤を調べ（TRUEでは収録盤Juliet、12曲と実レスポンスで確認済み）、そのYouTube Musicページを取得して、同じアーティストの複数曲の中にこの曲が実際に含まれているのを確認できた場合だけ採用する。推測で別の盤に寄せることはない。シングルしか存在しない曲は今までどおりシングルで開き、検索結果やアーティストページのシングル一覧からシングル自体を開く操作も変わらない。再生・キュー・先読みにも触れていない。

## v17.62

- Motion artwork can no longer adopt another album's jacket (the user's report, with a screenshot of Blue Ambience (feat. asmi) wearing the "lulu." jacket full-bleed: the wrong jacket is being used). The candidate scoring let an artist match alone reach the adoption threshold, so when the album search for a feat. single returned the artist's newest single first -- verified against the live iTunes search, which answers that query with "lulu. - Single" at the top -- its page, and its motion video, were taken as this track's. An album search now needs the album itself to match and a song search needs the song itself, with the artist agreeing in both; edition tails (Single, EP, Expanded Edition) are stripped before comparing so the same album in another edition still matches, a feat. credit present on one side only still counts, and an empty album no longer turns the album search into an artist-only search that returns the artist's newest albums. Anything unmatched or ambiguous simply gets no motion artwork, never another album's, and the motion cache is bumped so a wrong video cached under the old matching is not reused.
- A substituted album-audio id that fails no longer strands the track (the same screenshot: "Playback failed: unknown error (NSURLErrorDomain -1)" and nothing playing). The stream retries kept re-resolving the same cached substitution, so a dead or unplayable substitute failed every attempt the same way. Now, when the substituted id cannot resolve or the player cannot play it, the cached substitution is dropped and the track's own video is tried once instead; the substitution is not re-resolved for that track afterwards. The raw English error with its domain, code and stream diagnostic is no longer shown on screen either: playback errors read as polite Japanese (再生に失敗しました。もう一度お試しください。), with the technical detail kept in the in-app log. Playback, queue, prefetch, the player layout and the icons are otherwise unchanged, and the marquee direction is untouched (the user corrected that report: it was not reversed after all).
- モーションアートワークが、別の盤のジャケ写を拾わなくなった（ユーザーの報告。ブルーアンビエンス (feat. asmi)に「lulu.」のジャケ写がフルブリードで使われていたスクリーンショットと「違うジャケ写がつかわれてる」）。候補の採点ではアーティスト一致だけで採用の基準に届いていたため、feat.シングルのアルバム検索でアーティストの最新シングルが先頭に返ると（実物のiTunes検索で、その問い合わせに「lulu. - Single」が先頭に返るのを確認済み）、そのページとモーション動画がこの曲のものとして採用されていた。今はアルバム検索ではアルバム自体が合う必要があり、曲検索では曲自体が合う必要があって、どちらもアーティストの一致が要る。Single、EP、Expanded Editionのような盤の接尾辞は比べる前に外すので、別の盤形の同じアルバムは今までどおり合い、片側にだけあるfeat.表記も合うものとして扱う。アルバム名が空のときにアルバム検索がアーティストだけの検索になって最新盤を返すこともなくなった。合わない場合や曖昧な場合は、別の盤のものではなく、モーションアートワーク自体が出ない。モーションのキャッシュも更新したので、古い照合でキャッシュされた間違った動画が再利用されることはない。
- 差し替えたアルバム音源のIDが失敗しても、曲が再生できないままにならなくなった（同じスクリーンショット: 「Playback failed: unknown error (NSURLErrorDomain -1)」と出て再生できていなかった）。ストリームの再試行がキャッシュされた同じ差し替えを解決し直し続けていたため、死んだ差し替え先や再生できない差し替え先は、毎回同じように失敗していた。今は、差し替え先が解決できない場合やプレイヤーが再生できない場合に、キャッシュされた差し替えを捨てて、その曲自体の動画を一度試す。その曲については差し替えを解決し直さない。ドメインやコード、ストリーム診断を含む英語の生エラーも画面に出さなくなった。再生のエラーは敬語の日本語（再生に失敗しました。もう一度お試しください。）で表示され、技術的な詳細はアプリ内ログに残る。再生・キュー・先読み、プレイヤーのレイアウト、アイコンは他に変えておらず、マーキーの向きにも触れていない（ユーザーがその報告を訂正した: 逆じゃなかった）。

## v17.61

- The album page footer's release date reads as a full date now, "2022年3月18日" instead of "22 3 18" (the user's follow-up: not YY MM DD, can it be like YYYY年M月DD日). Albums where only the year is known keep the year alone, exactly as before, and the track count, total length and label lines are unchanged.
- アルバムページ下部のリリース日が、「22 3 18」ではなく「2022年3月18日」と全部出るようになった（ユーザーの追加指定: YY MM DDじゃなくて YYYY年M月DD日って感じにできる？）。年だけ取れる盤は今までどおり年のみで、曲数、合計の長さ、レーベルの行は変えていない。

## v17.60

- The album page's generated background actually shows now (the user's report on v17.59, with a screenshot of the New My Normal single page: it does not look like a generated background -- the page was a flat dark-green tint). That jacket is almost all one dark green, and the palette extraction keeps only near-identical greens for it: the bright liquid border is a small share of the artwork and its hue sits too close to the dominant green to survive the separation rule, so every pool matched the base gradient, the player's softened lightening washed what little contrast there was out, and the tint overlay covered the rest. On the album page only, the jacket itself now spreads blurred wide under the pools so its accent colours reach the page, the pools take turns brighter and darker than the jacket colour with a slight hue swing so the pattern reads even from a one-colour jacket, the base sits darker, the blur is tighter, and the tint dissolve starts lower; the pattern shows whatever normal-mode background style is selected, so a variant rendering flat cannot leave the page plain. The top reads as generated from the jacket and dissolves into the tint lower down, keeping the track list's readability, the black top buttons and the text colours. The player screen's background is untouched.
- On album pages where motion artwork is running, the still jacket no longer overlaps it (the user's follow-up, with a screenshot of NewJeans 'Super Shy': on album pages with motion artwork the ordinary jacket overlaps it). The motion itself is the jacket now, full-bleed behind the header the way Apple Music's album page shows it, and the still jacket fades out once the video is actually on screen. Its 258pt frame stays in place, so the title and everything below keep their positions and nothing jumps when the video arrives; while the motion is still fetching, or when the album has none, the still jacket shows over the generated background exactly as before. The title, layout and spacing below are unchanged, and the player screen's motion artwork is untouched.
- アルバムページの生成背景が、実際に見えるようになった（v17.59へのユーザーの報告。ニュー・マイ・ノーマルのシングルページのスクリーンショットと「生成背景になってなくない？」。ページは濃緑の単色のままだった）。あのジャケットはほぼ一色の濃緑で、パレット抽出ではほぼ同じ緑しか残らない。明るい液体模様の枠はジャケット全体の小さい割合で、色相も支配的な緑に近すぎて分離の規則を生き残れないため、プールが全部ベースのグラデーションと同じ色になり、再生画面の柔らかい明るさ上げがわずかなコントラストまで洗い流し、残りは色のオーバーレイが覆っていた。今はアルバムページだけ、ジャケット自体が大きくぼかされてプールの下に広がり、アクセントの色がページに届く。プールはジャケットの色より明るいものと暗いものが交互に来て色相も少し振れるので、一色のジャケットでも模様が読める。ベースは暗めにし、ぼかしは締め、色へ溶ける位置は下げた。通常モードの背景スタイルが何を選んでいても模様は出るので、平たく描画されるスタイルでもページが無地になることはない。上部はジャケットから生成されたように見え、下へ行くほど色に溶けて、曲リストの読みやすさ、黒い上部ボタン、文字色は保たれる。再生画面の背景には触れていない。
- モーションアートワークが流れているアルバムページでは、静止画ジャケ写が重ならなくなった（ユーザーの追加指定。NewJeans 'Super Shy'のスクリーンショットと「モーションのジャケ写があるアルバムページはなんか普通のジャケ写が重なってる」）。今はモーション自体がジャケ写で、Apple Musicのアルバムページのようにヘッダーの後ろへフルブリードで広がり、動画が実際に画面に出た時点で静止画ジャケ写がフェードアウトする。258ptの枠はそのまま残るので、タイトル以下は位置が変わらず、動画が届いたときにレイアウトが跳ねることもない。モーションを取得している間や、モーションが無い盤では、今までどおり静止画ジャケ写が生成背景の上に出る。タイトル以下のレイアウトと間隔は変えておらず、再生画面のモーションアートワークにも触れていない。

## v17.59

- The small print under the album page's track list now reads as the release date, the track count with the total length, and the record label (the user's request, with a screenshot of the New My Normal single page where it read a bare "2022 / 1曲": make that spot the release YY M D, the track count and total length, and the record company and label). YouTube Music's album browse carries only the year, so the date and label come from the iTunes Search API album entry matched to the page -- the same keyless catalogue the motion artwork and artist info already use -- whose releaseDate and copyright line name them (for that single: 22 3 18, "An EMI Records release; \u2117 2022 UNIVERSAL MUSIC LLC", verified against the live response). The match is strict so another edition's details never land: artist, track count and release year must all agree, a title match only breaks ties (Japanese titles are often romanised there), and an unresolved tie leaves the year alone with no label line rather than guessing. The total length is the page's own track durations, falling back to the matched listing's when the page's tracks carry none, as that single's did. The header's year-and-count line, the layout, spacing and text colours are unchanged; the footer simply grows by the label line.
- アルバムページの曲リスト下の小さな表示が、リリース日、曲数と合計の長さ、レコード会社・レーベルの形になった（ユーザーの指定。ニュー・マイ・ノーマルのシングルページで「2022 / 1曲」とだけ出ていたスクリーンショットと、下の今2022 1曲ってなってるとこはリリースのYY MM D、曲数、曲の合計の長さ、レコード会社、レーベルって感じにできる？）。YouTube Musicのアルバム取得では年までしか取れないため、日付とレーベルはページに照合したiTunes Search APIのアルバム項目から取る。モーションアートワークやアーティスト情報で既に使っている、鍵の要らないカタログで、releaseDateとcopyrightの行にそれらが入っている（そのシングルでは22 3 18、「An EMI Records release; \u2117 2022 UNIVERSAL MUSIC LLC」で、実レスポンスで確認済み）。別の盤の情報が付かないよう照合は厳しくし、アーティスト、曲数、リリース年のすべてが合う必要があり、タイトル一致は同点のときだけ使う（日本語タイトルはそちらではローマ字表記のことが多い）。決着がつかない場合は推測せず、年のみでレーベルの行は出さない。合計の長さはページ自体の曲の長さから計算し、ページの曲に長さが無い場合（そのシングルがそうだった）は照合した項目の収録曲一覧から補う。ヘッダーの年と曲数の行、レイアウト、間隔、文字色は変えておらず、下部がレーベルの行の分だけ伸びる。

## v17.58

- The search tab can stay inside the tab bar in the normal state while keeping the compact shape (the user's request, with a screenshot of the compact row -- home circle, mini player, search circle: compact is this type, but in the normal state can the search tab be un-separated too). A new setting, "通常時は検索タブを分けない" (on by default, shown while "検索タブを分ける" is on), gives the search tab its separate search role only while the bottom accessory reports the minimized inline placement; in the expanded bar it is an ordinary tab inside the bar. The compact row's look is unchanged, and turning the setting off restores the always-separate search button. Playback and tab switching are otherwise untouched.
- The mini player's artist name scrolls like the title when it does not fit (the user's follow-up: if the artist name does not fit, make it the same as the title -- it was truncating as "Mrs. GREE..." in the compact row). It uses the title's own marquee, at the artist's caption size and secondary colour, and stands still exactly as before when it fits.
- 通常状態では検索タブをタブバーの中に収め、コンパクト時の形はそのままにできるようになった（ユーザーの指定とコンパクト表示のスクリーンショット: ホーム丸・ミニプレイヤー・検索丸。コンパクトの時はこのタイプだけど通常状態は検索タブ分かれてないようにもできる？）。新しい設定「通常時は検索タブを分けない」（初期値はオンで、「検索タブを分ける」がオンのときに表示）により、検索タブに分離の役割を与えるのは下部アクセサリが最小化したインライン配置を報告している間だけになり、広がったタブバーでは通常のタブとしてバー内に収まる。コンパクト時の見た目は変えておらず、設定をオフにすれば今までどおり常に分かれた検索ボタンに戻る。再生とタブ遷移の既存動作は他に触れていない。
- ミニプレイヤーのアーティスト名が、入り切らないときに曲名と同じ感じで流れるようになった（ユーザーの追加指定: アーティスト名も入り切らなかったら曲名と同じ感じにして。コンパクト表示で「Mrs. GREE...」と省略されていた）。曲名自体のマーキーを使い、アーティスト名のキャプションサイズとセカンダリ色で表示し、入り切る場合は今までどおり静止する。

## v17.57

- Duet and chorus lines now split left and right like Apple Music (the user's request: the one where the lyrics split left and right; lrc.red has quite a lot of them). The part information -- who sings which line -- comes from lrc.red's TTML (ttm:agent and x-bg background spans), fetched in parallel after the lyrics are already on screen so the display never waits on it; the lyric text and timing stay with the current provider order exactly as before, and only the part data is attached line by line, matched on start time and text together. A candidate song must agree on artist and duration (about three seconds), Japanese titles being romanised in that catalogue, and the attachment is rejected unless a solid share of the lines matched and the result actually separates parts, so a wrong song's parts never land and a single-singer song is unchanged. The first singer sits left, the second right, group and other parts centre; wrapped rows align to the same side, the current line grows from that side, the sweep still travels left to right in reading order, and the translation follows its line's side with its faint highlight unchanged. Background-vocal spans ride smaller and thinner inside the line, and a whole background line sits smaller and fainter without changing its row height. The Mac lyrics panel splits the same way. Where the part data is shown, lrc.red is credited with a link, per its API terms; rate limiting is respected with a quiet fallback. The final dots contraction, the centre dot, when the dots vanish and the lyric arrives, overlapping lines lighting together with the scroll held, and row heights and scroll following are all unchanged.
- デュエットやコーラスの行が、Apple Musicのように左右に分かれるようになった（ユーザーの指定: 歌詞が左右にわかれるやつ、lrc.redには結構あるっぽい）。誰がどの行を歌うかのパート情報はlrc.redのTTML（ttm:agentとx-bgのバックボーカル部分）から取り、歌詞が表示された後に並行して取得するので、表示がそれを待つことはない。歌詞の本文とタイミングは今までの取得順のままで、パート情報だけを開始時刻と本文の両方で照合して行ごとに後付けする。候補の曲はアーティストと曲長（約3秒以内）が合う必要があり、日本語タイトルはそのカタログではローマ字表記なのでタイトル一致は必須にせず、行の十分な割合が照合できて実際にパートが分かれる場合だけ付けるため、別の曲のパートが付くことはなく、単独で歌う曲は今までどおりである。最初の歌い手は左、2人目は右、グループとその他のパートは中央で、折り返した行も同じ側に揃い、現在の行はその側を基準に大きくなり、スイープは読み順どおり左から右へ進み、翻訳も行と同じ側に寄って淡いハイライトはそのままである。バックボーカルの部分は行の中で小さく細く乗り、行全体がバックボーカルの場合は行の高さを変えずに小さく薄くなる。Macの歌詞パネルも同じように分かれる。パート情報が表示される場所では、APIの利用条件どおりlrc.redへのリンク付きクレジットを出し、レート制限は静かなフォールバックで尊重する。最後の大きなドット収縮、中央ドット、ドットが消えるタイミングと歌詞が来るタイミング、被り行の同時ハイライトとスクロールホールド、行の高さとスクロール追従は変えていない。

## v17.56

- Albums that have motion artwork now play it on the album page too, full-bleed over the generated background behind the header and dissolving into it (the user's follow-up to v17.55: on the album page too, please). It is the player's existing fetch -- album + artist first, the tall variant preferred, validated and cached, muted and looping so it never touches the music or the scrolling -- aimed at the album the page is showing, starting once the page data has the album's real title and artist. Albums without motion artwork keep v17.55's generated background alone. The square jacket's place and size, the black top buttons, the layout and the spacing are unchanged, and the player screen's motion artwork is untouched.
- モーションアートワークがある盤は、アルバムページでもその動画が流れるようになった。生成背景の上に、ヘッダーの後ろへフルブリードで重なり、下へ行くほど溶けていく（v17.55へのユーザーの追加指定: アルバムページにもおねがい！）。取得は再生画面の既存の仕組みそのままで、アルバム＋アーティストを先に探し、縦長版を優先し、検証してキャッシュし、無音ループなので再生中の音声やスクロールを邪魔しない。対象はそのページで開いている盤そのもので、ページのデータから本当のアルバム名とアーティスト名が分かった時点で取得が始まる。モーションが無い盤はv17.55の生成背景だけのままである。正方形ジャケットの位置と大きさ、黒い上部ボタン、レイアウト、間隔は変えておらず、再生画面のモーションアートワークにも触れていない。

## v17.55

- The album page background is generated from the jacket now, full-bleed behind the header and dissolving into the page tint lower down (the user's request, with a screenshot of Apple Music's New My Normal single page: even without motion there are albums that spread over the whole screen like this). That spread is not a taller piece of artwork to fetch -- no such still exists -- Apple Music generates it from the square jacket's colours, so LyricFlow generates it too: the player's own generated background (the drifting colour pools, or whichever normal-mode background style is selected in Settings, with the normal-mode brightness) runs behind the album page, and a tint gradient fades it out towards the bottom so the track list keeps the readability the old tint gradient gave it. The background stays fixed while the page scrolls, the square jacket keeps its place and size, the black top buttons and the text colours are unchanged, and the animation pauses while the app is not active. The player screen's background and motion-artwork fetching are untouched.
- アルバムページの背景が、ジャケットから生成されるようになった。ヘッダーの後ろにフルブリードで広がり、下へ行くほどページの色へ溶けていく（ユーザーの指定。Apple Musicのニュー・マイ・ノーマル - Singleのページのスクリーンショットと「モーションはないけどこんな感じで全画面？だけにはなるやつもあるからさ」）。あの広がりは取得できる縦長のジャケットではなく、そういう静止画の素材は存在しない。Apple Musicが正方形ジャケットの色から生成している表示なので、LyricFlowも生成で再現する。再生画面の生成背景（ゆっくり漂う色のプール、または設定で選んでいる通常モードの背景スタイルと通常モードの明るさ）がアルバムページの後ろで動き、下の方では色のグラデーションで消えていくので、曲リストの読みやすさは今までの色グラデーションのまま保たれる。背景はスクロールしても固定で、正方形ジャケットの位置と大きさ、黒い上部ボタン、文字色は変えていない。アプリがアクティブでない間はアニメーションが止まる。再生画面の背景とモーションアートワークの取得には触れていない。

## v17.54

- The lyric highlight should no longer leap to a different position mid-line (the user's report: during the highlight, its position suddenly jumps). The sweep front interpolates between phrase-segment anchors, but syllable durations routinely run past the next syllable's start, so a segment's end anchor could sit after the next segment's start anchor; with anchor times going backwards, the front interpolated inside the earlier segment until its end passed and then fell into the later segment already partway through it, jumping forward several characters in one frame. Anchors are now capped at the next anchor's time and any zero-length sung interval is spread over a minimum span, so the front is continuous; ordinary monotonic timing is untouched. Three neighbouring jump paths are closed too: a sweep view remounting long into a line (scene-phase swap, re-wrap) no longer resets the front to zero and races it back, AI line breaks arriving mid-song and width changes now re-anchor the focus like a translation row change instead of displacing the highlighted line until the next line snapped it back, and a forward focus move of three or four lines with no dots or credits between (an overlap releasing, a bunched clock tick) travels on the cascade instead of teleporting. The final dots contraction's shape, spacing and timing, the centre dot's fixed position, when the dots vanish and the lyric arrives, the translation's faint highlight, and overlapping lines lighting together with the scroll held are all unchanged.
- 歌詞のハイライトが、行の途中でいきなり別の位置へ飛ばなくなったはず（ユーザーの報告: 歌詞のハイライト中にいきなりハイライトの位置が飛ぶバグ）。スイープの先端はフレーズ区間のアンカーの間を補間しているが、音節の長さは次の音節の開始を過ぎることがよくあり、区間の終わりのアンカーが次の区間の始まりのアンカーより後ろに来ることがあった。アンカーの時刻が逆行していると、先端は前の区間の中を補間し続け、その終わりを過ぎた瞬間に次の区間の途中へ落ちて、1フレームで数文字分前に飛んでいた。今はアンカーを次のアンカーの時刻で頭打ちにし、長さゼロの歌唱区間は最小の幅に広げるので、先端は連続になる。通常の単調なタイミングには触れていない。近くの飛び方も3つ塞いだ。行の途中まで進んでからスイープのビューが再マウントされたとき（シーンの状態切替や改行の再計算）に先端がゼロへ戻って駆け戻ることがなくなり、曲の途中でAIの改行が届いたときや幅が変わったときは、翻訳行の変化と同じくフォーカスを再アンカーするので、ハイライト中の行がずれたまま次の行で跳ね戻ることがなくなり、間にドットやクレジットのない3〜4行先への前進（被りの解除や時計の刻みの固まり）は瞬間移動ではなくカスケードで移動する。最後の大きなドット収縮の形・間隔・タイミング、中央ドットの位置固定、ドットが消えるタイミングと歌詞が来るタイミング、翻訳の淡いハイライト、被り行の同時ハイライトとスクロールホールドは変えていない。

## v17.53

- The active lyrics icon's pale quote marks are back inside the transparent bubble (the user's screenshot of v17.52: a pale disc with a bubble-shaped hole and no quotes visible). v17.51 erased the bubble shape out of the disc in destinationOut with only the bubble layers opaque, expecting the clear quote layer to leave the disc standing where the quotes are -- but the bubble layer is the whole bubble shape, quote area included, and a clear layer protects nothing, so the disc under the quotes was erased too and the quotes vanished. The same quote.bubble.fill symbol is now drawn once more on top with only its quote layer opaque, in the disc's pale colour, so the pale quotes float inside the bubble shape the background shows through. The SF Symbol is used as-is with no hand-drawn shape, and the disc (34pt), glyph (20pt), button frame (44pt), off state and instant swap are unchanged.
- 歌詞アイコンのオン状態で、背景透過の吹き出しの中に薄い引用符が戻った（ユーザーのv17.52のスクリーンショット: 薄い円に吹き出し形の穴が開いて、引用符が見えなかった）。v17.51では吹き出しのレイヤーだけを不透明にしてdestinationOutで吹き出しの形を円から消し、透明な引用符レイヤーのところには円が残ると考えていたが、吹き出しのレイヤーは引用符の部分も含めた吹き出し全体の形で、透明なレイヤーは何も守らないため、引用符の下の円まで一緒に消えて引用符が見えなくなっていた。今は同じquote.bubble.fillをもう一度上に重ね、引用符のレイヤーだけを円と同じ薄い色で描くので、背景が見える吹き出し形の中に薄い引用符が浮かんで見える。SF Symbolsをそのまま使い、手描きの図形は使っていない。円（34pt）、グリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。

## v17.52

- Tracks sourced from a music video should play the album audio in more cases now (the user's report: some tracks are fetched from the MV). The substitution only ran when the track's type was exactly OMV, so MVs typed UGC or OFFICIAL_SOURCE_MUSIC, tracks whose type lookup failed, and greyed-out tracks (which skipped the substitution entirely and could land on an MV upload) all kept the MV edit. Now anything that is not confirmed album audio (ATV) goes through the substitution -- a video-still thumbnail stands in when the type lookup fails -- and greyed-out tracks try the album version before the ordinary-upload fallback. The matching itself also missed real counterparts: MV titles carrying an "(Official Music Video)" style suffix never equalled the album title, and only the first three exact matches were type-checked, so a few MVs or karaoke uploads ahead of the album version exhausted the budget. Titles are compared with video suffixes stripped, album-art rows are checked first, up to eight exact matches are type-checked across a title+artist and a title-only search, and an exact match carrying album art is taken even when its type lookup fails. A miss now logs its reason in the in-app log instead of passing silently. Playback, queue and prefetch behaviour are otherwise unchanged; both paths already resolve through the same substitution.
- MVから取得されていた曲が、より多くの場合にアルバム音源で再生されるようになった（ユーザーの報告: 一部の曲だけMVから取得されてる）。今までは曲のタイプがちょうどOMVのときだけ差し替えが走っていたため、UGCやOFFICIAL_SOURCE_MUSICと判定されるMV、タイプ取得に失敗した曲、グレーアウトした曲（差し替え自体を飛ばしてMVのアップロードに当たることがあった）はMV編集の音源のままだった。今はアルバム音源（ATV）と確認できたもの以外はすべて差し替えを通り、タイプ取得に失敗したときは動画サムネイルかどうかで判定し、グレーアウトした曲も通常アップロードへのフォールバックの前にアルバム版を試す。照合自体も本物の相手を取り逃がしていた。MVのタイトルに付く「(Official Music Video)」のような接尾辞があるとアルバムのタイトルと一致せず、完全一致した候補も先頭3件までしかタイプ確認していなかったため、アルバム版より前にMVやカラオケが数件あると予算を使い切っていた。今は動画の接尾辞を外してタイトルを比べ、ジャケット画像の行を先に確認し、タイトル＋アーティストとタイトルだけの検索で完全一致を最大8件までタイプ確認し、ジャケット画像を持つ完全一致はタイプ取得に失敗しても採用する。見つからなかった場合は理由がアプリ内ログに残る。再生・キュー・先読みの挙動は他に変えておらず、どちらも今まで通り同じ差し替えを通る。

## v17.51

- The active lyrics icon keeps the v17.48 look -- pale disc, pale quote marks -- but the part that was black is transparent now (the user's correction: keep that state as it is and just make the black part see-through to the background). v17.49's outline bubble with black quotes was not it. The quote.bubble.fill symbol is drawn as-is in destinationOut with only its bubble layers opaque, erasing exactly the bubble shape out of the disc, so the background shows through where the black bubble was; the quote layer paints nothing, so the disc remains where the quotes are and they stay pale. No hand-drawn shape is involved, and the disc (34pt), glyph (20pt), button frame (44pt), off state and instant swap are unchanged.
- 歌詞アイコンのオン状態が、v17.48の見た目（薄い円、薄い引用符）のまま、黒くなっていたところだけ背景透過になった（ユーザーの訂正: この状態のままで黒くなってるところを背景透過にしてくれればいいだけ）。v17.49の輪郭＋黒い引用符は違った。今はquote.bubble.fillをそのまま、吹き出しのレイヤーだけ不透明にしてdestinationOutで描くことで、吹き出しの形だけを円から消し、黒い吹き出しがあったところから背景が見える。引用符のレイヤーは何も描かないので、引用符のところには円が残って薄い色のまま見える。手描きの図形は使っておらず、円（34pt）、グリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。

## v17.50

- The interlude dots no longer stop partway through their normal pulse (the user's report: the dots sometimes stop in the middle). The Core Animation pulse begins in the past by the elapsed part of the current cycle so it starts at the right phase, but its repeat count only covered the time remaining until the finale, so the animation ended that elapsed part early and the dots froze at whatever size they had reached until the finale took over. The repeat count now includes the elapsed part of the cycle, so the pulse runs exactly to the finale boundary. The finale's shape, spacing and timing, the middle dot's fixed centre, when the dots vanish and when the lyric arrives are all unchanged.
- 間奏ドットが通常の収縮の途中で止まらなくなった（ユーザーの報告: なんか途中3点ドットが止まることがある）。Core Animationの収縮は、正しい位相から始めるために現在の周期の経過分だけ開始時刻を過去にずらしていたが、繰り返し回数が最後の大きな収縮までの残り時間分しかなかったため、その経過分だけ早くアニメーションが終わり、ドットがその大きさのまま止まっていた。繰り返し回数に周期の経過分も含めるようにしたので、収縮は最後の大きな収縮の境界までちょうど続く。最後の大きな収縮の形・間隔・タイミング、真ん中のドットの位置固定、ドットが消えるタイミング、歌詞が来るタイミングは変えていない。

## v17.49

- The active lyrics icon's bubble is hollow now (the user's correction with a screenshot of the v17.48 icon: the inside is filled black). v17.48 knocked the quote marks out of a solid black bubble, leaving pale quotes on black; what was wanted is the bubble itself hollow -- outline only, the pale disc showing inside it -- with the quote marks black. The active state now draws the plain quote.bubble symbol as-is in black over the pale disc, so nothing is painted inside the bubble and the symbol's own quotes read black. No hand-drawn shape is involved, and the disc (34pt), glyph (20pt), button frame (44pt), off state and instant swap are unchanged.
- 歌詞アイコンのオン状態で、吹き出し自体が中抜きになった（ユーザーの訂正とv17.48のアイコンのスクリーンショット: 中黒で塗りつぶされてるじゃん）。v17.48では真っ黒な吹き出しから引用符を抜いて、黒地に薄い引用符になっていたが、求められていたのは吹き出し自体の中抜き（輪郭だけで、中は薄い円の色）で、引用符は黒、という形だった。今は薄い円の上に通常のquote.bubbleをそのまま黒で描くので、吹き出しの中には何も塗られず、シンボル自体の引用符が黒く見える。手描きの図形は使っておらず、円（34pt）、グリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。

## v17.48

- The active lyrics icon's quote marks are hollow now (the user's screenshot of the button enlarged: a pale disc, a solid black bubble, no quotes visible). v17.38's palette gave the quote layer clear and the bubble layers black, but a clear layer only paints nothing -- the black bubble underneath still fills the quote shapes, so the bubble came out solid. The same quote.bubble.fill symbol is now drawn again on top with only its quote layer opaque, in destinationOut, erasing exactly the symbol's own quote marks out of the black bubble inside its compositing group, so the pale disc shows through the holes the way Apple Music's active icon reads. The SF Symbol is used as-is with no hand-drawn shape, and the disc (34pt), bubble glyph (20pt), button frame (44pt), off state and instant swap are unchanged.
- 歌詞アイコンのオン状態の引用符が中抜きになった（ユーザーのスクリーンショット: ボタンの拡大で、薄い円の中に真っ黒な吹き出しだけが見え、引用符が見えなかった）。v17.38のパレットでは引用符のレイヤーを透明、吹き出しのレイヤーを黒にしていたが、透明なレイヤーは何も描かないだけで、下の黒い吹き出しが引用符の形の中まで塗っていたため、吹き出しが真っ黒になっていた。今は同じquote.bubble.fillをもう一度上に重ね、引用符のレイヤーだけを不透明にしてdestinationOutで描くことで、黒い吹き出しの中からシンボル自体の引用符の形だけを消し、薄い円の色が中抜き部分から見えるようになった。Apple Musicのオン状態と同じ見た目で、SF Symbolsをそのまま使い、手描きの図形は使っていない。円（34pt）、吹き出しのグリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。

## v17.47

- The album page's top buttons are one colour now (the user's report with a screenshot of the POPS album page: why are the top buttons' colours not unified). The system back chevron sits on pale glass and renders black, while the share and ellipsis icons were forced to the page's white text colour, so the cluster read black on the left and white on the right. Share, ellipsis and the done button are black now, matching the back chevron and the artist page's top cluster, which was already black on the same glass. The buttons' background, size, placement and behaviour are unchanged, and the page's text colours are untouched.
- アルバムページの上部ボタンの色が揃った（ユーザーの報告と「POPS」アルバムページのスクリーンショット: なんで上のボタンの色統一できてないの）。システムの戻るボタンは薄いガラスの上に乗って黒く表示されるのに、共有と三点リーダーのアイコンだけページの白い文字色に固定されていたため、左が黒・右が白になっていた。共有・三点リーダー・完了ボタンは黒になり、戻るボタンと、同じガラスの上で既に黒だったアーティストページの上部ボタン群に揃った。ボタンの背景・大きさ・配置・動作は変えておらず、ページの文字色もそのままである。

## v17.46

- The left-margin favourite star is the album page's small star on every screen now (the user's reports: on the search screen alone the favourite mark is clearly too big, unify it with the other screens; the artist page's is too big as well; make it exactly the album page's). Search and the artist page's top songs had been raised to the playlist page's 17pt in v17.40, while the album page kept its small 8pt marker; search, top songs and album now all draw that 8pt star, about 4pt from the screen edge and about 4pt from the artwork or track number. The album page itself is unchanged, the playlist page's right-edge star button is a different thing and keeps its size, and everything else about the rows is unchanged.
- 左余白のお気に入りの星が、全画面でアルバムページの小さい星と同じになった（ユーザーの報告: 検索画面だけ明らかにお気に入りマークデカすぎ、他の画面と統一してってば、アーティストページもデカすぎ、アルバムページと同じにしてってば）。検索とアーティストページのトップソングはv17.40でプレイリストページの17ptに上げられ、アルバムページだけ小さい8ptのマーカーのままだった。今は検索・トップソング・アルバムの3画面ともその8ptの星で、画面端から約4pt、ジャケットや曲番号まで約4ptになる。アルバムページ自体は変えておらず、プレイリストページ右端の星ボタンは別物なので大きさはそのままで、行の他の部分も変えていない。

## v17.45

- The search tab's segmented control says LyricFlow now, not Apple Music (the user's request, with a screenshot of the Apple Music / ライブラリ segments: make this LyricFlow, not Apple Music). Only the segment label changed; the switching behaviour, layout and size are exactly as before, and every other Apple Music mention in the app (credits, explanations) is untouched. The search results' favourite star is back to the small 10pt marker too (the user's report: on the search screen alone the favourite mark is clearly too big). v17.40 had raised it to the playlist page's 17pt along with the artist page's top songs; the top songs and the playlist page keep that size, and the search row's leading padding is back to 2pt so the star keeps about 4pt from the screen edge and about 4pt to the artwork.
- 検索タブのセグメント表示が「Apple Music」ではなく「LyricFlow」になった（ユーザーの指定。「Apple Music／ライブラリ」のセグメントのスクリーンショットと「これAppleMusicじゃなくてLyricFlowにして」）。変わったのはセグメントのラベルだけで、切り替えの動作・レイアウト・大きさは今まで通り。アプリ内の他の「Apple Music」表記（クレジットや説明文）は触っていない。検索結果のお気に入りの星も、小さい10ptのマーカーに戻った（ユーザーの報告: 検索画面だけ明らかにお気に入りマークデカすぎ）。v17.40でアーティストページのトップソングと一緒にプレイリストページの17ptに揃えていたが、トップソングとプレイリストページはその大きさのままで、検索行の左パディングは2ptに戻り、星は画面端から約4pt、ジャケットまで約4ptを保つ。

## v17.44

- The radio tab's personal mixes are sorted into groups now (the user's request: workout mixes and the like are mixed into Your Mixes, so classify them). Before, the mixed-for-you cards were grouped one section per mix family, and a shelf-shaped response was renamed Your Mixes wholesale, workout mixes included. Now every personal mix card is classified by its title, Japanese and English spellings alike: Your Mixes proper (マイ ミックス, My Mix, スーパーミックス, Supermix) first with the big cards, then 発見・新着ミックス (ディスカバー, 新着, New Release and the like), 気分・シーンのミックス (ワークアウト, エネルギー, チル, フォーカス, パーティー, ドライブ, リラックス and other mood/scene words), ジャンルミックス (J-Pop, ジャズ, ロック and other genres), and その他のミックス last for anything the title rules miss, so no mix disappears. Empty groups are hidden, server order is kept inside each group, Liked Music still stays out, and the cards' artwork, size and tap behaviour are unchanged, as is the signed-out search fallback below them.
- ラジオタブの個人ミックスが種類ごとに分類されるようになった（ユーザーの指定: Your Mixesにワークアウトミックスとかも入ってるから分類分けして）。今までは、あなた向けミックスのカードがミックスの種類ごとに1セクションずつに分かれたり、棚形式のレスポンスではワークアウトミックスまで含めて全部Your Mixesにされていた。今は個人ミックスのカードをすべてタイトルで分類する。日本語・英語どちらの表記でも拾い、順番はYour Mixes（マイ ミックス、My Mix、スーパーミックス、Supermix）が大きなカードで先頭、次に発見・新着ミックス（ディスカバー、新着、New Releaseなど）、気分・シーンのミックス（ワークアウト、エネルギー、チル、フォーカス、パーティー、ドライブ、リラックスなどの気分・シーンの言葉）、ジャンルミックス（J-Pop、ジャズ、ロックなどのジャンル）、最後にその他のミックスで、タイトルの判定に漏れたものも消えずにここへ入る。空の分類は表示されず、分類の中ではサーバーの順番のままである。お気に入り曲は今まで通り含まれず、カードのジャケット・大きさ・タップの挙動は変えていない。ログインしていないときの検索フォールバックもそのままである。

## v17.43

- The account icon at the top right of every tab can be set to your own photo now (the user's request, with the search tab's orange circle in the screenshot: let me set the top-right icon myself, with cropping and moving). Settings > Appearance gains an Account Icon row showing the current icon; choosing a photo opens a circular crop editor where you drag to move the photo and pinch (or use the slider) to zoom, with everything outside the circle dimmed so the kept range is clear, and the photo can never be dragged so far that an empty edge shows inside the circle. Confirming saves a 512-pixel square in Application Support, so it survives relaunches and updates, and while it is set it wins over the YouTube account photo and the grey default on every tab. Removing the custom image returns to the account photo. The photo also rides along in the data backup export and is restored on import; older backups without one import as before and leave the current photo untouched. The icon's size, position and tap behaviour (opening Settings) are unchanged, as is everything around it.
- 各タブの右上にあるアカウントアイコンを、自分の写真に設定できるようになった（ユーザーの指定。検索タブのオレンジ色の丸のスクリーンショットと「右上のアイコン自分で設定できるようにできない？トリミングとか位置移動とかできるようにしてね」）。設定＞見た目に、現在のアイコンを表示する「アカウントアイコン」の行が加わった。写真を選ぶと円形のトリミング画面が開き、ドラッグで位置を動かし、ピンチ（またはスライダー）で拡大・縮小できる。円の外側は暗くなって残る範囲が分かり、円の中に空きが見える位置までは動かせない。完了すると512ピクセルの正方形画像がApplication Supportに保存され、再起動やアップデート後も残る。設定されている間は、全タブでYouTubeのアカウント写真や灰色のデフォルトより優先して表示される。カスタム画像を外すと元のアカウント写真に戻る。写真はデータの書き出し（バックアップ）にも含まれ、読み込みで復元される。写真の無い古いバックアップは今まで通り読み込め、現在の写真には触れない。アイコンの大きさ・位置・タップで設定が開く挙動は変えておらず、周りもそのままである。

## v17.42

- Sing should actually lower the lead vocal now (the user's report with a 34-second screen recording: Sing on, vocal still plainly there). The recording was analysed sample by sample and the separation pipeline was replayed offline with the original ONNX models on the recording's pre-Sing audio: the two-stage stem itself is aligned (best lag exactly 0), its optimal subtraction gain is about 1.07, and subtracting it leaves about 65% of the mix energy -- a lightweight stem correlates only about 0.6 with the mix, so the lead's centre energy survived at a clearly audible level, and the tap's alignment search window (+-50 ms) was barely wider than AAC priming alone (~48 ms), so the true playback offset could sit outside it and lock onto a pitch-period alias. The AI result now also gets a centre-vocal-band mop-up scaled by how far the level is lowered (mid band to 35%, side band to 60% at level 0, untouched at level 1, bass preserved), the alignment search covers +-200 ms and only locks on a strong correlation with at least a 10% energy drop, the subtraction gain clamp matches calibration (up to 1.3 instead of 1.05), calibration's lag search is narrowed to +-256 samples so a pitch alias cannot be baked into the cache (stem9; stem8 caches are discarded), KARA_2's vocal-stem input is peak-normalised per its host contract, and Settings' Sing state now shows the tap's alignment offset and stem trust alongside the stem level so a claim of AI can be checked against the numbers. The Sing button shape, beta notice, model picker (six models, deletable) and the no-Dolby-logo rule are unchanged.
- Singで実際にリードボーカルが下がるようになった（ユーザーの報告と34秒の画録音声: Singオンでもボーカルがはっきり残っていた）。録音をサンプル単位で解析し、分離の処理を元のONNXモデルで録音のSing前音声に対してオフラインで再現した。二段分離のステム自体は位置が合っており（最適ラグはちょうど0）、引き算の最適ゲインは約1.07で、引いた後の残りはミックスエネルギーの約65%だった。軽量ステムはミックスとの相関が約0.6しかないため、リードの真ん中のエネルギーがはっきり聞こえる大きさで残っていた。さらにタップの位置合わせ探索範囲（±50ms）はAACのプライミング（約48ms）よりわずかに広いだけだったため、本当の再生位置のずれが範囲外に出て、ピッチ周期の別名にロックする可能性があった。今はAI引き算の結果にも、レベルの下げ具合に応じた真ん中のボーカル帯域の掃除が掛かる（レベル0で真ん中帯域35%、左右差帯域60%、レベル1では無変更、低音は保持）。位置合わせ探索は±200msに広がり、強い相関と10%以上のエネルギー低下がある場合だけロックする。引き算ゲインの上限は校正と揃えて1.3になり（今までは1.05）、校正のラグ探索は±256サンプルに狭めてピッチ周期の別名がキャッシュに焼き付かないようにした（stem9、stem8キャッシュは破棄）。KARA_2へのボーカルステム入力はホスト契約どおりピーク正規化する。設定のSing状態にはステム音量に加えてタップの位置合わせ量とステム信頼度も出るので、AI表示が実態と合っているか数値で確かめられる。Singボタンの形、ベータ表示、モデル選択（6種・削除可能）、Dolbyロゴなしは変えていない。

## v17.41

- Sing's harmony-keeping model (KARA_2) actually removes the lead vocal now (the user's report, with a screen recording: Settings said AI separation was applying with stem level 0.334, yet the vocal stayed and sounded chorused). KARA_2 does not take the full mix: it takes an isolated vocal stem and predicts the backing vocals, and the lead is vocal - 1.065 * backing. LyricFlow was feeding it the full mix and treating its output as the accompaniment, so the stem it subtracted was louder than the mix itself and layering a shifted vocal over the original -- separation was not reaching the speakers as removal, and no second playback path was leaking the original vocal (the motion-artwork player is muted; there is one AVPlayer). KARA_2 now runs in two stages: the lightweight 9482 model isolates the vocals first, then KARA_2 splits lead from backing, and only the lead is subtracted. Cached stems from the old wiring are discarded (stem8), and the audio tap now distrusts any stem louder than the mix it came from, falling back to the simple centre-channel mode instead of claiming AI while chorusing. The Sing button shape, beta notice, model picker and the other five models are unchanged.
- Singのハモリ残しモデル（KARA_2）で、実際にリードボーカルが消えるようになった（ユーザーの報告と画録: 設定ではAI分離で動作中・ステム音量0.334と表示されるのに、ボーカルが残ってコーラスっぽく聞こえていた）。KARA_2はフルミックスを入れるモデルではなく、分離済みのボーカルステムを入れてハモリを予測するモデルで、リードはボーカル - 1.065 × ハモリで得られる。今まではフルミックスを直接入れて出力を伴奏として扱っていたため、引くステムがミックス自体より大きくなり、ずれたボーカルが元の音に重なっていた。分離結果が再生側で消えずに漏れている別経路は無く（モーションアートワークのプレイヤーはミュートで、AVPlayerは1つだけ）、原因はこの入力の取り違えだった。今は二段分離になり、まず軽量の9482でボーカルを分離し、次にKARA_2でリードとハモリを分けて、リードだけを引く。旧方式で作られたステムキャッシュは破棄され（stem8）、オーディオタップもミックスより大きいステムを信頼せず、AI表示のままコーラス化する代わりに簡易モードへ落ちる。Singボタンの形、ベータ表示、モデル選択、他の5モデルは変えていない。

## v17.40

- The favourite marks beside the artist page's top songs and the search results are the playlist page's size now (the user's request: the top songs' and search results' favourite marks at the playlist page's size). They were small 10pt stars in the left margin; the playlist page's right-edge star button has no explicit font and draws at the body size, so both marks are 17pt now, with the row content taking leading padding instead of an offset so the star keeps about 4pt from the screen edge and about 4pt to the artwork without pushing the ellipsis off the edge. The album page's marker and the playlist page itself are unchanged. Your Mixes should actually load on the radio tab now too (the user's screenshot: signed in, yet the tab showed the search fallback). The mixed_for_you browse was sent with the browseId alone, which answers HTTP 401 even signed in -- the page needs the params the web client's Mixed for you shelf carries -- and the signed-in response is one untitled grid of cards, not the titled carousels the parser looked for, so it parsed to nothing. The request now carries those params and the auth Origin header, the grid is grouped by card title with Your Mixes first and each category mix family after it (Liked Music stays out), mix cards that navigate by watch-playlist get their VL browse spelling, and a failed or empty personal-mixes load logs its reason in the in-app log instead of vanishing into the fallback. The radio tab's look and the sign-in prompt are unchanged.

- アーティストページのトップソングと検索結果の横のお気に入りマークが、プレイリストページと同じ大きさになった（ユーザーの指定: トップソングと検索結果の横のお気に入りマークはプレイリストページと同じ大きさで）。今までは左余白の小さい10ptの星だったが、プレイリストページの右端の星ボタンはフォント指定が無く本文サイズで描かれるため、両方のマークとも17ptになった。行の内容はオフセットではなく左パディングで寄せる形にしたので、星は画面端から約4pt、ジャケットまで約4ptを保ち、三点リーダーが画面外へ押し出されることもない。アルバムページのマーカーとプレイリストページ自体は変えていない。ラジオタブでYour Mixesが実際に読み込まれるようにもなった（ユーザーのスクリーンショット: ログイン済みなのに検索フォールバックになっていた）。mixed_for_youのbrowseはbrowseIdだけで送っていたが、それではログイン済みでもHTTP 401になる。ページにはWebクライアントのMixed for you棚が持つparamsが必要で、ログイン済みのレスポンスはタイトル付きカルーセルではなくタイトル無しの単一グリッドのため、パース結果が空になっていた。今はそのparamsと認証用のOriginヘッダーを付け、グリッドをカードのタイトルでグループ化してYour Mixesを先頭に、各カテゴリミックスをその後に置く（お気に入り曲は含めない）。watch-playlistで遷移するミックスカードにはVL表記のbrowseIdを与え、個人ミックスの取得失敗や空の場合は理由がアプリ内ログに残る。ラジオタブの見た目とログイン案内は変えていない。

## v17.39

- The background pickers gain 自動 (auto) (the user's request: covers with many colours -- strong contrast -- keep the current background, everything else uses hybrid; and this one is for publishing). On a colourful cover every style but the current background looked wrong to the user, while quieter covers suit the hybrid's scattered colours, so auto measures the cover itself -- vivid-pixel share and mean saturation over a 32x32 downsample, with hue spread as a second signal -- and picks per track: ANTENNA measures about 0.75 vivid and 0.50 mean saturation and stays on the current background, breakfast measures about 0.06 and 0.11 and uses hybrid, and the thresholds (0.35 vivid share, or 0.28 mean saturation across at least four hue bands) sit between them. The measurement runs once per track and the switch rides the existing crossfade; the manual styles, both defaults, the brightness/saturation settings, the lyrics-mode pulse on hybrid and the no-artwork fallback are unchanged.
- 背景ピッカーに「自動」が加わった（ユーザーの指定: 色多いの（コントラスト強い？）のは今の背景でそれ以外はハイブリッドにしてみて、公開で）。カラフルなジャケットでは今の背景以外は全部ひどく見え、色の少ないジャケットにはハイブリッドの散らした色が合うため、自動はジャケット自体を測る。32x32に縮小した画像で鮮やかな画素の割合と平均彩度を測り、色相の広がりを第2の信号として、曲ごとに選ぶ。ANTENNAは鮮やかな画素が約0.75、平均彩度が約0.50で今の背景になり、breakfastは約0.06と約0.11でハイブリッドになる。閾値（鮮やかな画素の割合0.35、または平均彩度0.28かつ色相が4帯以上）はその間に置いた。測定は曲ごとに1回で、切り替えは既存のクロスフェードに乗る。歌詞モードのヘッダーの星と三点リーダーも通常モードと同じ大きさになった（ユーザーの報告: 歌詞モードにすると星と三点リーダーが小さくなる）。両グリフともヘッダーでは17pt、通常モードでは21ptで間隔も狭かったため、今は両モードで同じ描画になり、円も無いままである。手動の各スタイル、両モードのデフォルト、明るさ・彩度設定、ハイブリッド時の歌詞モードの鼓動、ジャケットが無い場合のフォールバックは変えていない。

## v17.38

- The active lyrics icon's palette layers are swapped back the right way round (the user's report, with a screenshot of the pale disc carrying only the black quote marks: …？？？？？). v17.34 assumed the first palette style coloured the bubble and the later styles the quotes, but on the device it came out inverted -- the bubble transparent, the quotes black. The styles now give the quote layer clear and the bubble layers black 0.88, so the disc shows through the symbol's own quote marks inside the black bubble, the Apple Music active state. The SF Symbol itself is still drawn as-is, and the disc (34pt), bubble glyph (20pt), button frame (44pt), off state and instant swap are unchanged. The folding no longer changes when the highlight arrives either (the user's report: ハイライトくると改行変わる, breakfast folding to three rows before the highlight and two while lit). The plain layer's rows now take the same one-row treatment as the sweep layer (lineLimit 1, minimum scale 0.9); before, SwiftUI re-wrapped a row that only just fits inside the plain layer while the sweep drew it on one row, so the break positions moved as the line lit up. Highlight size, blur, opacity and the scroll advance calculation are unchanged. Development build: not published as a release.
- 歌詞アイコンのオン状態のパレットレイヤーを、正しい向きに入れ替えた（ユーザーの報告。薄い円の中に黒い引用符だけが見えるスクリーンショットと「…？？？？？」）。v17.34では最初のパレット指定が吹き出し、後の指定が引用符に効く前提だったが、実機では逆に出た。吹き出しが透明で引用符が黒だった。今は引用符のレイヤーが透明、吹き出しのレイヤーが黒0.88になるので、黒い吹き出しの中でシンボル自体の引用符から円の色が透けて見え、Apple Musicのオン状態になる。SF Symbols自体はそのまま描いており、円（34pt）、吹き出しのグリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。ハイライトが来ても改行が変わらなくなった（ユーザーの報告: ハイライトくると改行変わる。breakfastの行がハイライト前は3行、光っている間は2行になっていた）。素のレイヤーの行にもスイープ側と同じ1行扱い（lineLimit 1、最小スケール0.9）を付けた。今までは、ぎりぎり収まる行を素のレイヤーの中でSwiftUIが折り返し直す一方、スイープは1行で描いていたため、行が光ると改行位置が動いていた。ハイライトの大きさ・ぼかし・濃さとスクロール位置の計算は変えていない。開発用ビルドのためリリース公開はしていない。

## v17.37

- The AMLL-style background is rebuilt following AMLL's own processing flow, as LyricFlow's own implementation (the user's choice after asking whether AMLL's WebGL fragment shader could be rewritten in Metal: AMLL is AGPL-3.0 and LyricFlow is MIT, so no AMLL code or preset tables are copied -- the flow and the idea of the parameters are followed, the code is written here). The earlier versions only borrowed the colour-treatment order and applied it to the 160px artwork under a Gaussian blur and a travelling sine-wave mesh, which is why the pattern, shape and colours all ran wild on ANTENNA and breakfast went grey. Now the flow matches AMLL's mesh-gradient renderer end to end: the cover is shrunk to a 32x32 canvas first so its colours average before anything else, colour-treated on that small canvas (contrast 0.4, saturation 3.0 with Rec. 601 luma, contrast 1.7, brightness 0.75, clamped to bytes), box-blurred there (radius 2, four passes), and drawn straight through a static warped mesh -- LyricFlow's own fixed swells with pinned edges, stretched past the screen by the aspect scale -- while the texture itself slowly rotates underneath it (one turn in about half a minute, mirrored at the edges), finished with the vignette and dither. The rotation layers, Gaussian blur passes, material saturation cut and scrim no longer touch this style. The lyrics-mode pulse still zooms the sampling window with the same image-scale formula, the cover crossfade keeps its 0.5s timing with a sine ease, and the brightness/saturation settings, drag pause and no-artwork / no-Metal fallback are unchanged, as are the other four styles. Development build: not published as a release.
- AMLL風背景を、AMLL自体の処理の流れに沿ってLyricFlow独自の実装として作り直した（ユーザーの選択。AMLLのWebGLフラグメントシェーダーをMetalに書き換えられないかという質問の後、AMLLはAGPL-3.0でLyricFlowはMITのため、AMLLのコードやプリセット表はコピーせず、処理の流れとパラメータの考え方に沿ってコードはこちらで書く形にした）。今までの版は色処理の順番だけを借りて160pxのジャケットに掛け、ガウスぼかしと進行するサイン波メッシュの下に置いていたため、ANTENNAでは模様も形も色も暴れ、breakfastは灰色っぽくなっていた。今は流れがAMLLのメッシュグラデーション描画と端から端まで合っている。ジャケットをまず32x32のキャンバスまで縮小して色を平均化し、その小さいキャンバスの上で色処理し（コントラスト0.4、Rec. 601の重みでの彩度3.0、コントラスト1.7、明るさ0.75、バイト範囲に丸める）、そこでボックスぼかしし（半径2、4回）、静的にゆがんだメッシュ（端を固定したLyricFlow独自の大きなうねりで、アスペクト倍率で画面の外まで伸ばす）を通してそのまま描き、その下でテクスチャ自体がゆっくり回転する（約30秒で1回転、端では鏡像で繰り返す）。仕上げはビネットとディザ。このスタイルには回転レイヤーもガウスぼかしも材質処理の彩度低下もスクリムももう触れない。歌詞モードの鼓動は同じ倍率の式でサンプリング窓をズームし、ジャケットのクロスフェードは0.5秒のままサインのイージングになり、明るさ・彩度設定、ドラッグ中の一時停止、ジャケットが無い／Metalが使えない場合のフォールバックは変えていない。他の4種もそのまま。開発用ビルドのためリリース公開はしていない。

## v17.36

- The AMLL-style background calms down (the user's report: AMLL is terrible, completely different -- the pattern, shape and colours all run wild, with their ANTENNA screenshot showing a bright rainbow split into saturated bands, and breakfast, a cover with few colours, going grey). Comparing against AMLL itself showed what was missing: AMLL shrinks the artwork to a 32x32 canvas before treating it and box-blurs that small canvas (radius 2, four passes, about 9% of the width), so its colours arrive already averaged and melted, and its mesh is a static control-point warp with only the texture drifting over it. This version treated the 160px artwork at AMLL's saturation 3.0 / brightness 0.75 with a narrower blur (about 6% of a phone's width), no scrim, a sampling window zoomed to the cover's central stripe, and a sine warp displacing vertices by up to 0.16 of the half-screen per axis on top of the drift. Now the AMLL-style blur matches AMLL's effective radius (sigma 40), the treatment sits at saturation 2.4 / brightness 0.70, the material pass adds a light 0.15 scrim before the vignette, the sampling zoom and drift shrink, and the mesh warp drops to a third of its amplitude with longer waves at about half the speed. A cover with few colours keeps its saturation ratio under the scrim instead of crushing to grey. The other four styles, the brightness/saturation settings, the pulse and the fallback are unchanged. Development build: not published as a release.
- AMLL風背景が落ち着いた（ユーザーの報告: AMLL酷すぎる全然違う、模様も形も色も暴れすぎててやばい。ANTENNAのスクリーンショットでは明るい虹色が彩度の高い層に分かれて見え、色の少ないジャケットのbreakfastは灰色っぽくなっていた）。AMLL自体と比べると、足りなかったものが見えた。AMLLはジャケットを32x32のキャンバスまで縮小してから色処理し、その小さいキャンバスをボックスぼかしする（半径2、4回、幅の約9%）ため、色は既に平均化されて溶けた状態で届く。メッシュも静的な制御点変形で、その上をテクスチャが漂うだけだ。こちらは160pxのジャケットにAMLLの彩度3.0／明るさ0.75をそのまま掛け、ぼかしは細く（スマホの幅の約6%）、スクリムは無く、サンプリング窓はジャケット中央の帯にズームし、サイン波の変形は漂いの上に頂点を半画面の0.16まで動かしていた。今はAMLL風のぼかしがAMLLの実効半径に合うようになり（σ40）、色処理は彩度2.4／明るさ0.70に落ち、材質処理ではビネットの前に0.15の軽いスクリムが入り、サンプリングのズームと漂いは小さくなり、メッシュ変形は振幅が3分の1、波は長く、速さは約半分になった。色の少ないジャケットでも、スクリムの下で彩度の比率が保たれ、灰色に潰れない。他の4種の見た目、明るさ・彩度設定、鼓動、フォールバックは変えていない。開発用ビルドのためリリース公開はしていない。

## v17.35

- The favourite star and ellipsis in the lyrics-mode header no longer sit on pale discs (the user's request: remove the circles around the favourite button and the like in lyrics mode, the same as in ordinary mode). The header cluster drew both glyphs on white 0.15 circles while the ordinary-mode title row has always shown the bare star and dots; the circles are gone, and the glyphs keep their shape, 17pt size, 32pt frames and positions, with the frame kept as the tap area, so nothing moves and the buttons stay just as easy to hit. The bottom lyrics button, Sing and translation buttons and their circles are untouched, as is the rest of the layout. The ordinary interlude-dot contractions are smooth now too (the user's report: the three dots do not move smoothly -- every contraction but the last). The pre-finale pulse was still redrawn by SwiftUI on every timeline frame, so each frame's scale and offset waited on the main thread alongside the blurred lyric rows and the Metal background, and the slow contraction advanced in uneven steps that the fast finale masked. The pulse now runs as Core Animation on the compositor: three shape layers follow the same cosine wave (rest 1.0, peak 1.35, gaps breathing, middle dot's centre fixed) and the same one-by-one whitening, phase-locked to the playback position and rebuilt only on a seek, a play-state change or a new dots window. The final contraction's shape, spacing and timing, the middle dot's fixed position, the moment the dots vanish and the lyric's arrival timing are all exactly as before; at the finale boundary the pulse is at rest, so the hand-over draws identical geometry. Development build: not published as a release.
- 歌詞モードのヘッダーにあるお気に入りの星と三点リーダーから、薄い円の背景が外れた（ユーザーの指定: 通常モードと同じように歌詞モードのお気に入りボタンとかの周りの円は外して）。ヘッダー側では両方のグリフが白0.15の円の上に描かれていたが、通常モードのタイトル行では星も三点も素のままだったため、円を外した。グリフの形、17ptの大きさ、32ptの枠、位置はそのままで、枠がタップ範囲として残るため、何も動かず押しやすさも変わらない。下部の歌詞ボタン、Sing、翻訳ボタンの円や、その他のレイアウトは触っていない。通常の間奏ドットの収縮も滑らかになった（ユーザーの報告: 3点ドットがスムーズに動かない、最後の収縮以外全ての収縮）。フィナーレ前のパルスは今までSwiftUIがタイムラインの毎フレーム描き直していたため、各フレームの拡大率と位置が、ぼかした歌詞行やMetal背景と同じメインスレッド待ちになり、ゆっくりした収縮が不均一な刻みで進んでいた。速いフィナーレではその刻みが隠れていた。今はパルスがコンポジタ上のCore Animationで動く。3つのシェイプレイヤーが同じコサイン波（静止時1.0、ピーク1.35、間隔が呼吸し、真ん中のドットの中心は固定）と、同じ1つずつの白化をたどり、再生位置に位相を合わせて、シーク・再生状態の変化・新しいドット区間のときだけ作り直される。最後の収縮の形・間隔・タイミング、真ん中のドットの固定位置、ドットが消えるタイミング、歌詞の到着タイミングは全て今まで通りで、フィナーレの境界ではパルスが静止状態にあるため、受け渡しの描画も同一になる。開発用ビルドのためリリース公開はしていない。

## v17.34

- The active lyrics icon uses the SF Symbol itself again, with its quotes hollow (the user's report: why does it look like this, with a screenshot showing one small comma and one oval blob inside the black bubble, then: just use the SF Symbol as-is). The quotes had been erased with the quote.opening glyph, whose two marks are not the same shape at that size, so the cut-out came out lopsided. The bubble is now quote.bubble.fill in palette rendering mode: the bubble layer takes black 0.88 and the quote layer takes clear, so the pale disc shows through the symbol's own quote marks, symmetric as drawn. Monochrome was what filled the quotes in with the bubble's black in the first place, so it is no longer used here. The disc (34pt), bubble glyph (20pt), button frame (44pt), off state and instant swap are unchanged. The mystery translation gap is gone too (the user's report, ANTENNA): a Japanese song skips automatic translation entirely, yet its English lines still reserved an empty translation row under themselves, because they pass the needs-translation check on their own. A line now reserves that row only when a translation will actually show under it -- a hand-written one, or an automatic one on a song automatic translation runs for -- and a translation that arrives identical to its line, which is never drawn, drops its reserved row with the focus re-anchored. Lines that will show a translation still reserve one row before it arrives, so its arrival shifts nothing, and the scroll advance still equals the drawn row height exactly. The ANTENNA wrap ドキド / キしていれるんでしょ / う？ is fixed too (the user's report: which kind of break is this). It was the fallback wrapping, not Gemini -- Gemini's prompt and validation already forbid splitting ドキドキ and any row under five characters. The fallback's word balancer gave up on lines ending in punctuation, because NLTokenizer skips ？ and its tokens no longer joined back into the line, so the orphan repair had no balanced split to fall back to. Tokens now carry their punctuation and spaces with them and always tile the line, the balancer heavily penalises breaks that strand a one-or-two-character row, AI break sets that are badly unbalanced or start a row with a particle are refused at the point of use as well,. The user confirmed the line wrapped naturally once Gemini's breaks loaded, so Gemini's prompt, validation and cache are untouched. The English-phrase rule and the ライラック example are unchanged. Development build: not published as a release.
- 歌詞アイコンのオン状態が、SF Symbolsそのままの形で引用符が中抜きになるようになった（ユーザーの報告: なんでこんなことなってるの？　スクリーンショットでは黒い吹き出しの中で左が小さいコンマ、右が楕円の塊になっていた。続いて、SF Symbolsそのまま使えばいいだけじゃないの？　という指定）。引用符はquote.openingのグリフで切り抜いていたが、そのグリフの2つの印はその大きさでは同じ形ではないため、切り抜きが左右非対称になっていた。吹き出しはquote.bubble.fillをパレットレンダリングモードで描く形にした。吹き出しのレイヤーは黒0.88、引用符のレイヤーは透明になるので、薄い円の色がシンボル自体の引用符から透けて見え、描かれた通りの左右対称になる。そもそも引用符を吹き出しと同じ黒で潰していたのはモノクローム指定だったため、ここでは使わなくなった。円（34pt）、吹き出しのグリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。謎の翻訳用の隙間も無くなった（ユーザーの報告、ANTENNA）。日本語の曲では自動翻訳自体が丸ごとスキップされるのに、英語の行だけが翻訳要否の判定を通るため、その下に空の翻訳行が予約されていた。今は実際に翻訳が表示される行だけがその行を予約する。手書きの和訳がある行か、自動翻訳が走る曲で自動翻訳が表示される行だけだ。行と同一の翻訳が届いた場合は表示されないため、予約した行を落としてフォーカスを再固定する。翻訳が表示される行は届く前から1行分を予約したままなので、到着でずれることはなく、スクロールの進み幅と描画される行の高さの一致もそのまま保たれる。ANTENNAの「ドキド／キしていれるんでしょ／う？」という改行も直った（ユーザーの報告: この改行はどっちだ…？）。これはGeminiではなくフォールバック折り返し由来だった。Geminiのプロンプトと検証は、ドキドキの分割も5文字未満の行も既に禁じている。フォールバック側の単語バランサーは、句読点で終わる行で諦めていた。NLTokenizerが「？」を飛ばすため、トークンをつないでも元の行に戻らず、孤児行の修復が使うバランスの良い分割が得られなかった。今はトークンが句読点と空白を一緒に持ち、常に行全体を覆う。バランサーは1〜2文字の行を残す改行に大きなペナルティを付け、極端に不均衡なAI改行や助詞で始まる行を作るAI改行は、使用箇所でも拒否する。Geminiの改行が読み込まれた後は自然に折り返されたことをユーザーが確認したため、Gemini側のプロンプト・検証・キャッシュは変えていない。英語フレーズを切らない規則とライラックの例は変えていない。開発用ビルドのためリリース公開はしていない。

## v17.33

- A fifth background style, AMLL風 (AMLL-style), joins 今の背景 / Lyricify現行 / Lyricify Classic / ハイブリッド in both background pickers (the user's request, after finding AMLL -- Apple Music-like Lyrics by SteveXMH -- and calling its background the closest to Apple Music's). Instead of rotating artwork layers or scattered colour pools, the artwork itself is warped by a slowly drifting mesh, the way AMLL's MeshGradientRenderer does it. The colour treatment follows AMLL's order and parameters: contrast 0.4, saturation 3.0 with Rec. 601 luma weights, contrast 1.7, brightness 0.75, then blur, finished with a vignette (0.6 at the corners rising to 1.0 near the centre) and dither against banding. This is LyricFlow's own implementation inspired by AMLL: no AMLL code or control-point preset tables are copied (AMLL is AGPL-3.0), and the mesh motion is an original pair of travelling sine waves per axis with the edges pinned so the mesh always covers the screen, over a slow drift and barely-there rotation of the sampling window. The lyrics-mode pulse toggle works on it too (the sampling window zooms with the same image-scale formula as the other variants), and the brightness/saturation settings, drag pause, artwork crossfade and the no-artwork / no-Metal fallback to the current background all apply as they do to the other Metal backgrounds. The existing four styles and both defaults are unchanged, and Settings' background credit now notes the AMLL inspiration alongside the Lyricify Backgrounds attribution. Development build: not published as a release.
- 5つ目の背景スタイル「AMLL風」が、背景ピッカー（歌詞モード／通常）の両方に加わった（ユーザーの指定。SteveXMH氏のAMLL――Apple Music-like Lyrics――を見つけて、その背景が一番本家に似ているという感想から）。回転するジャケットレイヤーでも散らした色プールでもなく、AMLLのMeshGradientRendererと同じく、ジャケット自体をゆっくり漂うメッシュでゆがませる。色処理はAMLLの順番と数値に沿う。コントラスト0.4、Rec. 601の重みでの彩度3.0、コントラスト1.7、明るさ0.75、その後にぼかし、仕上げにビネット（隅で0.6倍、中央近くで1.0倍）とバンディング防止のディザを入れる。これはAMLLに着想を得たLyricFlow独自の実装で、AMLLのコードや制御点プリセット表はコピーしていない（AMLLはAGPL-3.0）。メッシュの動きは各軸2つの進行波による独自のサイン場で、端は固定して常に画面を覆い、その下でサンプリング窓がゆっくり漂ってわずかに回転する。歌詞モードの鼓動トグルも効く（他の背景と同じ倍率の式でサンプリング窓がズームする）。明るさ・彩度設定、ドラッグ中の一時停止、ジャケットのクロスフェード、ジャケットが無い／Metalが使えない場合に今の背景へ落ちるフォールバックは、他のMetal背景と同じ扱い。既存の4種の見た目と両モードのデフォルトは変えておらず、設定の背景クレジットにはLyricify Backgroundsの表記と並べてAMLLへの着想も記した。開発用ビルドのためリリース公開はしていない。

## v17.32

- The hybrid background's colours are no longer washed out, and the active lyrics icon's quotes are small marks again (the user's report: the colours are too pale and the lyrics button looks wrong, with their ANTENNA screenshot showing a colourful cover over a near-uniform pale brown and the icon's knocked-out quotes as two round blobs filling most of the bubble). The hybrid was thinning its own colours at every step: seven sampled pool colours averaged over a strong artwork-average base, every pool's falloff reaching everywhere so all colours mixed at every point, the modern variant's full blur radius on top of an already smooth pool field, and the modern material's second saturation cut with its 0.4 black scrim, which is tuned for the rotating artwork layers. Now the pool and base colours are saturated before they mix (the way the current background saturates its palette colours), the average base weighs far less, each pool's falloff is squared so its colour stays purer near its home, the hybrid blurs at half the modern radius, and its material pass keeps more saturation under a lighter scrim. The mesh wave pattern, pool homes/sizes/orbits and colour placement are unchanged, the existing three styles look exactly as before, and the brightness/saturation settings still apply on top. The icon's eraser glyph drops from 10pt semibold to 7.5pt medium so the knocked-out quotes read as the small tailed marks in the user's Apple Music reference instead of blobs, and the bubble darkens from black 0.75 to 0.88 so it reads clearly black over the pale disc; the disc (34pt), bubble glyph (20pt), button frame (44pt), off state and instant swap are unchanged. Development build: not published as a release.
- ハイブリッド背景の色が薄くならなくなり、歌詞アイコンの引用符が小さい印に戻った（ユーザーの報告: 色薄すぎ、歌詞ボタンおかしい。ANTENNAのスクリーンショットではカラフルなジャケットなのに背景が薄い茶色一色に近く、アイコンの中抜き引用符が吹き出しの大半を占める丸い塊2つになっていた）。ハイブリッドはあらゆる段階で自分の色を薄めていた。7つのプール色が強い平均色の下地の上で平均され、各プールの減衰が全面に届いて全ての色が全ての点で混ざり、既に滑らかなプールの色場の上に現行版のぼかし半径がそのまま乗り、回転レイヤー向けに調整された材質処理の2度目の彩度低下と0.4の黒スクリムが重なっていた。今はプール色と下地の色を混ぜる前に彩度を上げ（今の背景がパレット色にしているのと同じ）、平均色の下地の重みを大きく下げ、各プールの減衰を2乗して定位置の近くで色が純粋に保たれるようにし、ハイブリッドのぼかしを現行版の半分の半径にし、材質処理では彩度をより残してスクリムを軽くした。メッシュのうねりの模様、プールの定位置・大きさ・軌道、色の配置は変えておらず、既存の3種の見た目は今まで通りで、明るさ・彩度設定もそのまま上に効く。アイコンの切り抜きグリフは10pt semiboldから7.5pt mediumに下げ、中抜きの引用符が塊ではなく、ユーザーのApple Music参考画像のような尻尾のある小さい印に見えるようにした。吹き出しも黒0.75から0.88に濃くし、薄い円の上でまたはっきり黒く見えるようにした。円（34pt）、吹き出しのグリフ（20pt）、ボタン枠（44pt）、オフ状態、即時切替は変えていない。開発用ビルドのためリリース公開はしていない。

## v17.31

- The lyrics no longer scroll while lines overlap (the user's request). Since v17.22 an earlier line that keeps singing past the next line's start stayed fully lit alongside it, but the scroll focus still travelled to the later line the moment it began. Now the focus stays on the earliest overlapping line for the whole overlap: the later line lights up in place below the focus slot, both lines highlight and sweep together exactly as before, and the ordinary cascade -- same travel curve and duration as a normal line change -- only runs on the tick the earlier line's sung end passes and the overlap clears, so the release does not jerk. A chain of overlaps (one line overlapping the next, which overlaps the one after) steps one line at a time as each overlap clears. Opening the player or seeking into an overlap lands on the earlier line, settling back after a manual scroll during an overlap returns to the held line, and the Mac lyrics panel holds its scroll the same way. Lines below the pair keep the blur and dimming they would have had if the focus had travelled, the dots' vanishing timing and final contraction are untouched, and songs without overlaps scroll exactly as before. Development build: not published as a release.
- 歌詞が被っている間はスクロールされなくなった（ユーザーの指定）。v17.22以降、先の行が次の行の開始を過ぎても歌い続ける場合は両方がフルハイライトのままだったが、スクロールのフォーカスは後の行が始まった瞬間にそちらへ移動していた。今は被っている間ずっとフォーカスが一番先の被っている行に留まり、後の行はフォーカスの下でその場で光り、両方のハイライトとスイープは今まで通り同時に進む。通常のカスケード（通常の行切り替えと同じ曲線・速さ）は、先の行の歌い終わりが過ぎて被りが解けた瞬間にだけ走るので、再開でガクッとならない。被りが連なる場合（ある行が次の行と被り、その行がさらに次の行と被る）は、被りが解けるたびに1行ずつ進む。被っている最中にプレイヤーを開いたりシークしたりした場合は先の行に着き、手動スクロールの後の戻りも保持中の行に戻る。Macの歌詞パネルも同じようにスクロールを止める。被っている2行より下の行のぼかしと暗さは、フォーカスが移動していた場合と同じまま。3点ドットの消えるタイミングと最後の収縮は変えておらず、被りのない曲のスクロールは今まで通り。開発用ビルドのためリリース公開はしていない。

## v17.30

- A fourth background style, ハイブリッド (hybrid), joins 今の背景 / Lyricify現行 / Lyricify Classic in both background pickers (the user's request, from their marked screenshot: the Lyricify warp pattern -- including the one sharp diagonal wave -- is good and its colours are picked well, but the colours stack into strata and their placement is hopeless, while the current background's colour shapes are better and the Lyricify colour picking is better when a cover has few colours). The hybrid keeps the Lyricify pinch-mesh warp in both lyrics and ordinary mode, so the wave pattern stays, and replaces the rotating artwork layers -- the part that lays the colours down in bands -- with colour pools scattered like the current background's: the same seven pool homes, sizes, angles, orbits, drift/breath/turn periods, blended by elliptical falloff over an artwork-average base. Each pool's colour is sampled from a point spread evenly over the artwork (four taps averaged around it), so a colour's share of the background follows its area on the cover: a colour that covers little of the artwork is never picked large, and a cover with few colours stays natural, the way the blurred artwork itself picks colours. The existing blur, material treatment (saturation, scrim, dither), artwork crossfade, brightness/saturation settings, drag pause and the no-artwork / no-Metal fallback to the current background all apply exactly as they do to the Lyricify backgrounds, and the lyrics-mode pulse toggle works on the hybrid too (the pool field zooms with the same image-scale formula). The existing three styles and both defaults are unchanged. The mesh, blur and material remain the Lyricify Backgrounds port (Apache License 2.0, attribution in the source file and in Settings); the pool colour field is LyricFlow's own. Development build: not published as a release.
- 4つ目の背景スタイル「ハイブリッド」が、背景ピッカー（歌詞モード／通常）の両方に加わった（ユーザーの指定。マークしたスクリーンショットから、Lyricifyのうねる模様――1箇所だけ斜めにくっきりしたうねりを含む――は良く、色の拾い方も良いが、色が層になって並び方が絶望的で、色の形は今の背景の方が良く、色が少ないジャケットではLyricifyの色の取得方法の方が良い、という感想から）。ハイブリッドはLyricifyのピンチメッシュ変形を歌詞モード・通常モードの両方で残してうねりの模様を保ち、色を帯状に敷く回転レイヤーを、今の背景のように散らした色プールに置き換える。プールは今の背景と同じ7つの定位置・大きさ・角度・軌道・漂い／呼吸／回転の周期を持ち、楕円の減衰で混ざり合い、下地はジャケットの平均色になる。各プールの色はジャケット全体に均等に散らした点から拾う（周囲4点の平均）ため、背景での色の割合はジャケット上の面積に沿う。少ししかない色を大きく拾うことはなく、色数が少ないジャケットでも、ぼかしたジャケット自体が色を拾うのと同じように自然になる。既存のぼかし、材質処理（彩度・スクリム・ディザ）、ジャケットのクロスフェード、明るさ・彩度設定、ドラッグ中の一時停止、ジャケットが無い／Metalが使えない場合に今の背景へ落ちるフォールバックは、Lyricify背景と同じ扱いでそのまま効く。歌詞モードの鼓動トグルもハイブリッドで効く（プールの色場が同じ倍率の式で脈打つ）。既存の3種の見た目と両モードのデフォルトは変えていない。メッシュ・ぼかし・材質はLyricify Backgroundsの移植のまま（Apache License 2.0、表記はソースファイルと設定内）で、プールの色場はLyricFlow独自のもの。開発用ビルドのためリリース公開はしていない。

## v17.29

- The active lyrics icon's quotes are now knocked out of the black bubble for real (the user's report: the quotes were not hollow). v17.23 assumed quote.bubble.fill already rendered its quotes as transparent cut-outs and left the drawing as a dark glyph over the pale disc, but on the user's device the quote marks inside the black bubble did not read as hollow. The bubble is now drawn as its own compositing group over the unchanged 34pt disc, and a quote.opening glyph in destinationOut blend mode erases the quote marks from that black layer only, so the disc colour shows through the quotes regardless of the background behind the player. The glyph stays 20pt semibold, the button frame stays 44pt, the off state's outline glyph is unchanged, and the icon still swaps the instant it is tapped (the v17.23 transaction clearing is untouched), so the apparent size and response do not change between states. No other UI is touched. Development build: not published as a release.
- 歌詞アイコンのオン状態で、黒い吹き出しの中の引用符が本当に中抜きになるようになった（ユーザーの報告: 引用符が中抜きになっていなかった）。v17.23ではquote.bubble.fillが引用符を透明な切り抜きとして描く前提で、薄い円の上に暗いグリフを置く描き方のままにしていたが、実機では黒い吹き出しの中の引用符が中抜きに見えていなかった。吹き出しを34ptの円の上で独立した合成グループとして描き、quote.openingのグリフをdestinationOutで重ねて黒いレイヤーから引用符の形だけを切り抜くようにしたので、プレイヤーの背景色によらず円の色が引用符から透けて見える。グリフは20pt semibold、ボタン枠は44ptのままで、オフ状態の輪郭グリフも変えていない。押した瞬間に切り替わる即時切替（v17.23のtransaction無効化）もそのままなので、オン/オフで見かけの大きさも反応も変わらない。他のUIは触っていない。開発用ビルドのためリリース公開はしていない。

## v17.28

- A seasonal greeting card now appears when the app is opened on Christmas Eve, Christmas Day, and the first three days of the new year (the user's request). By the device's local calendar: 24 December shows メリークリスマス with 素敵なクリスマスイブをお過ごしください。, 25 December the same title with 素敵なクリスマスをお過ごしください。, and 1-3 January shows あけましておめでとうございます with 今年もLyricFlowをよろしくお願いします。 The card slides in at the top of the screen with a tree or sunrise icon, leaves on a tap or after five seconds, and is recorded per day so it shows at most once a day -- relaunching, or coming back from the background later the same day, stays quiet, while an app left in the background overnight still gets the next day's card on return. It waits behind the update alert instead of stacking on top of it (the launch check runs first, and the card follows once the alert is dismissed), and it does not appear over the backup import dialogs either. Settings gains a 季節の挨拶を表示 toggle in データと情報 (on by default, searchable by 季節/挨拶/クリスマス/年明け) for anyone who would rather not see it. The seasonal playlists and everything else are untouched. Development build: not published as a release.
- クリスマスイブ、クリスマス、年明けの3日間にアプリを開くと、季節の挨拶カードが出るようになった（ユーザーの指定）。日付判定は端末のローカル日付で、12月24日は「メリークリスマス／素敵なクリスマスイブをお過ごしください。」、12月25日は「メリークリスマス／素敵なクリスマスをお過ごしください。」、1月1日〜3日は「あけましておめでとうございます／今年もLyricFlowをよろしくお願いします。」と表示される。カードは画面上部からツリーまたは日の出のアイコン付きで滑り込み、タップするか5秒経つと消える。表示した日付を保存するため1日に1回までしか出ず、同じ日に開き直したりバックグラウンドから戻ったりしても繰り返し出ない一方、夜を越えてバックグラウンドに置いたまま翌日に戻った場合はその日のカードが出る。アップデート通知のアラートとは競合せず、起動時の確認が先に走り、アラートを閉じた後にカードが出る。バックアップ読み込みのダイアログの上にも出ない。設定の「データと情報」に「季節の挨拶を表示」トグルを追加した（デフォルトはオン。季節・挨拶・クリスマス・年明けで検索できる）ので、不要な場合はオフにできる。季節プレイリスト等の既存機能は触っていない。開発用ビルドのためリリース公開はしていない。

## v17.27

- The Radio tab now explains itself while signed out (the user's request). Opening the tab without a YouTube sign-in shows a dialog -- once per launch, with a 今後表示しない option that silences it for good -- saying that signing in brings Your Mixes （マイ ミックス） and the category mixes such as エネルギー ミックス to the tab, while the official-playlist mixes keep working signed out. ログインする opens the existing YouTube login sheet (the same one Settings uses; it is no longer private to SettingsView), and signing in reloads the tab so Your Mixes replace the fallback mixes without a manual refresh. Signed-in devices never see the dialog, and the tab's fetching and layout are otherwise unchanged. Development build: not published as a release.
- ラジオタブが未ログイン時に説明ダイアログを出すようになった（ユーザーの指定）。YouTubeにログインしていない状態でタブを開くと、ログインするとYour Mixes（マイ ミックス）やエネルギー ミックスなどのカテゴリミックスが表示されるようになること、ログインしなくても公式プレイリストのミックスはそのまま聴けることを伝えるダイアログが出る。表示はアプリ起動ごとに1回までで、「今後表示しない」を選ぶと以降は出なくなる。「ログインする」からは設定と同じ既存のYouTubeログイン画面が開き（設定画面専用だったログイン画面を共有できるようにした）、ログインが完了するとタブが読み直されて、手動で更新しなくてもYour Mixesに切り替わる。ログイン済みの端末ではダイアログは出ず、タブの取得とレイアウトはその他そのまま。開発用ビルドのためリリース公開はしていない。

## v17.26

- The Radio tab now reads the official app's own personal-mixes page, with Your Mixes on top (the user's report: the tab was sparse and Your Mix belonged at the top, with their YouTube Music screenshot showing Your Mixes -- マイ ミックス 1, 2… -- over エネルギー ミックス and the other category mixes). Measured 2026-12-21: the tab's old source, featured-playlist search, returns no マイ ミックス at all for "マイ ミックス" (six chart/editorial playlists), capped each category at 10, and had only five categories, which is why it read sparse. The personal mixes live on the FEmusic_mixed_for_you browse page; unauthenticated it returns HTTP 401, and post() applies the signed-in account's auth, so a signed-in device gets the same sections, generated artwork and artist bylines as the official tab, Your Mixes first with the existing big cards. Nothing is substituted when the account gets no personal mixes back: the tab falls through to the featured-playlist search, now with the per-category cap raised from 10 to 20 (the search itself returns up to 20 for ワークアウト/チル/ドライブ) and three more categories (気分が上がる, リラックス, パーティー) alongside the existing five, still official YouTube Music playlists only. The loading title position and the rest of the tab's layout are unchanged. Development build: not published as a release.
- ラジオタブが本家YouTube Musicの個人ミックスページを読むようになり、Your Mixesが一番上に来るようになった（ユーザーの報告: タブが少なく、Your Mixは上に置くべきで、本家のスクリーンショットではYour Mixesのマイ ミックス 1、2…の下にエネルギー ミックス等のカテゴリミックスが続いていた）。2026-12-21の実測では、従来の取得元である公式プレイリスト検索は「マイ ミックス」でマイ ミックス自体を1件も返さず（チャート／編集プレイリスト6件のみ）、カテゴリごとの上限も10件、カテゴリも5つだけだったため少なく見えていた。個人ミックスはFEmusic_mixed_for_youのbrowseページにあり、未認証ではHTTP 401が返る。post()はサインイン済みアカウントの認証を付けるため、サインイン済みの実機では本家と同じセクション・生成ジャケ写・アーティスト説明文が、Your Mixesを先頭に既存の大きいカードで表示される。アカウントに個人ミックスが返らない場合は代用品で埋めず、従来の公式プレイリスト検索に落ちる。そちらもカテゴリごとの上限を10件から20件に上げ（検索自体がワークアウト／チル／ドライブで最大20件返す）、カテゴリに気分が上がる・リラックス・パーティーを足して8つにし、公式YouTube Musicプレイリストのみという条件はそのまま。読み込み中のタイトル位置などタブのレイアウトは変えていない。開発用ビルドのためリリース公開はしていない。

## v17.25

- Every track row's ellipsis menu now offers 次に再生 and キューに追加 (the user's request: the artist page's top-songs menu only had favourite and share). The search results menu gained them in v16.99; the two remaining track-row menus -- the artist page's top songs and the album page's track list -- now carry the same items in the same order (次に再生, キューに追加, favourite, share), wired to the same PlayerController playNextAfterCurrent / addToQueue, so queue semantics are identical everywhere: play-next inserts after the current track (moving it if already queued), add-to-queue appends (moving to the end if already queued). Rows without an ellipsis menu (library and playlist SongRows keep their right-edge star button) and the player's own menu are unchanged. Development build: not published as a release.
- 曲行の三点メニュー全部に「次に再生」と「キューに追加」が入った（ユーザーの指定。アーティストページのトップソングのメニューがお気に入りと共有だけだった）。検索結果のメニューにはv16.99で入っていたため、残っていたアーティストページのトップソングとアルバムページの曲リストの2箇所に、同じ項目を同じ順（次に再生、キューに追加、お気に入り、共有）で追加した。動作はPlayerControllerのplayNextAfterCurrent / addToQueueそのままで、キューの意味論はどこでも同じ（次に再生は現在の曲の直後に挿入し、既にキューにあれば移動。キューに追加は末尾へ追加し、既にあれば末尾へ移動）。三点メニューが無い行（ライブラリやプレイリストのSongRowは右端の星ボタンのまま）とプレイヤー自身のメニューは変えていない。開発用ビルドのためリリース公開はしていない。

## v17.24

- The favourite star's spacing is tightened to 4pt on both sides on every page that marks favourites with the small star in the left margin (the user's request, measured from the album page where the star's left edge sat about 4pt from the screen edge). Album page: the 8pt star in its 10pt marker frame at -13 already spans about 4...12pt on the 16pt-inset page, so the track number is now leading-aligned in its unchanged 16pt frame and starts at 16pt, 4pt from the star's right edge, instead of trailing-aligned with a wide digit-count-dependent gap before one-digit numbers; titles do not move. Artist page top songs: the page is inset 20pt, so the row content shifts 2pt left (artwork at 18pt) and the roughly 10pt-wide 10pt star sits at -16, left edge at 4pt and right edge at about 14pt, 4pt from the artwork. Search results: the list is inset 16pt, so the row content shifts 2pt right (artwork at 18pt) and the star sits at -12, the same 4pt / 4pt spacing. The star's size is unchanged everywhere, rows without a star shift with the rest so alignment within each list is kept, and the player's favourite button and other stars are untouched. Development build: not published as a release.
- お気に入りの星の左右の隙間を、左余白の小さい星で表示する全ページで4ptに詰めた（ユーザーの指定。アルバムページで星の左端が画面端から約4ptだった計測から）。アルバムページは16pt余白の中で、10ptのマーカー枠に入った8ptの星が-13の位置で約4〜12ptに収まっているため、曲番号を幅16ptの枠の中で左寄せにして16ptから始まるようにし、星の右端から4ptの位置に揃えた。今までは右寄せで、1桁の番号の前に桁数次第の広い隙間が空いていた。タイトルの位置は変わらない。アーティストページのトップソングは20pt余白のため行の中身を2pt左へずらし（アートワークは18pt）、幅約10ptの10pt星を-16に置いて左端4pt・右端約14ptとし、アートワークまで4ptにした。検索結果は16pt余白のため行の中身を2pt右へずらし（アートワークは18pt）、星を-12に置いて同じ4pt／4ptに揃えた。星の大きさはどこも変えておらず、星が無い行も一緒にずれるのでリスト内の揃いは保たれる。プレイヤーのお気に入りボタン等の星は触っていない。開発用ビルドのためリリース公開はしていない。

## v17.23

- The lyrics icon now changes the instant it is tapped. The toggle runs inside the 0.38s lyrics-mode spring, and the icon's on/off conditional swap inside that animated transaction crossfaded on the spring, so the pale disc faded in slowly and the tap felt laggy (the user's report). The button label now clears the animation for itself only, so the icon swaps immediately while the title row, artwork morph and lyrics fade keep their spring exactly as before. The active icon's form is confirmed against the user's Apple Music reference image: a pale disc (white 0.55, 34pt) with the filled bubble dark on top (black 0.75, 20pt semibold) and the quotes knocked out of the bubble so the disc colour shows through them -- quote.bubble.fill already renders its quotes as transparent cut-outs, verified on the user's device screenshot where the quotes match the disc exactly, so the drawing itself is unchanged, as are the disc/glyph/button sizes and the off state's outline glyph. Background, dots, volume bar, translation/Sing buttons and the editor are untouched. Development build: not published as a release.
- 歌詞アイコンが、押した瞬間に切り替わるようになった。切替は0.38秒の歌詞モードspringの中で行われ、アイコンのオン/オフの条件分岐もそのアニメーション付きトランザクションの中でクロスフェードしていたため、薄い円がゆっくりフェードインしてタップがラグく感じられていた（ユーザーの報告）。ボタンラベル側だけアニメーションを消し、アイコンは即座に切り替わり、タイトル行、アートワークのモーフ、歌詞のフェードは今まで通りのspringのままにした。オン状態の形はユーザーのApple Music参考画像で確認済みで、薄い円（白0.55、34pt）の上に塗りつぶしの吹き出しを暗く（黒0.75、20pt semibold）置き、引用符は吹き出しから中抜きになって円の色が透けて見える形。quote.bubble.fillは引用符を透明な切り抜きとして描くため（ユーザーの実機スクリーンショットでも引用符が円と完全に同じ色になっていることを確認）、描き方自体は変えていない。円・グリフ・ボタンの大きさと、オフ状態の輪郭グリフもそのまま。背景、3点ドット、音量バー、翻訳/Singボタン、編集画面は触っていない。開発用ビルドのためリリース公開はしていない。

## v17.22

- The custom synced-lyrics editor can add lines now, overlapping lines highlight together, and the editor is less cramped. A slim + button sits between every pair of rows in 同期歌詞を編集 -- and before the first row and after the last, so the intro and outro can take a line too -- and inserts a hand-added line there, starting midway between its neighbours' starts and ending where the next line starts (at the head, halfway to the first line; at the tail, where the last line ends, running three seconds), with the text box focused ready to type. Added lines edit like provider lines (text, start/end steppers, dots suppression where dots would generate) and delete outright with この追加行を削除する. They are stored in the same custom-lyrics.json record shape under their own stable key with an added flag and the row they were inserted after; that anchor only fixes their place in the editor, while the lyrics take them in by start time, so a provider change cannot lose them, and older records and backups decode unchanged (optional fields only, and the backup carries added lines with the rest). An added line with no text yet stays in the editor but out of the lyrics until words are typed, so it never highlights a blank row. In the lyrics it is renumbered with the rest, so scrolling, dots generation and translation (automatic by position, hand-written by line text as before) treat it as an ordinary line. Overlapping lines -- where a line's measured sung end (syllable timing or a hand-set end) runs past the next line's start -- now highlight together for as long as both are singing: the earlier line keeps its full highlight and its sweep runs to its real end alongside the next line's, instead of being cut off where the next line begins, and drops out when its end passes, leaving the remaining line lit alone. The scroll focus stays on the later line, as before, and the Mac lyrics panel lights both lines the same way. To make overlaps reachable by hand, an end time may now step past the next line's start (it used to clamp there); starts still clamp against inversion. The editor's cramped rows are fixed too: the step buttons lost their 秒 suffix (the row title carries the unit), are fixed-width on one line instead of wrapping into circles, and the rows gained vertical padding and wider internal spacing, with the + rows kept to one short hairlined row so the list does not crowd again. The dots' timing, shape and spacing, the background, volume bar, translation/Sing buttons and the title-row animation are untouched. Development build: not published as a release.
- 同期歌詞のカスタム編集で行を追加できるようになり、時間が被る行は同時にハイライトされ、編集画面の窮屈さも解消した。「同期歌詞を編集」の各行の間に細い「＋」ボタンが付き、先頭の前と末尾の後にも置いたのでイントロやアウトロにも行を足せる。押すとその位置に手動追加の行が入り、開始時刻は前後の行の中間、終了時刻は次の行の開始時刻が初期値になる（先頭では最初の行までの半分、末尾では最後の行の終了時刻から3秒間）。文字欄にフォーカスが当たった状態で開くので、そのまま入力できる。追加した行も通常の行と同じように文字・開始/終了時刻・ドット非表示（ドットが生成される場所のみ）を編集でき、「この追加行を削除する」でそのまま削除できる。保存は同じcustom-lyrics.jsonのレコード形式で、追加行専用の安定したキーと追加フラグ、挿入位置のアンカーを持つ。アンカーは編集画面での並びを固定するだけに使い、歌詞表示では開始時刻順に差し込まれるため、取得元が変わっても行は失われない。任意フィールドの追加だけなので旧データと旧バックアップもそのまま読め、バックアップには追加行も含まれる。文字がまだ無い追加行は編集画面には残るが歌詞には出ないため、空行がハイライトされることはない。歌詞の中では他の行と一緒に振り直されるので、スクロール、ドット生成、翻訳（自動は位置キー、手動和訳は今まで通り行文字キー）は通常の行として扱う。時間が被る行（音節タイミングや手で設定した終了時刻が次の行の開始より後ろにある行）は、両方が歌われている間は同時にハイライトされるようになった。先の行はハイライトを保ったままスイープも実際の終了まで進み、次の行の開始で打ち切られなくなり、終了時刻を過ぎたら外れて残った行だけが光る。スクロールの固定位置は今まで通り後の行で、Macの歌詞パネルも同じく両方を光らせる。手でも重なりを作れるよう、終了時刻は次の行の開始より後ろまで動かせるようにした（今まではそこで止まっていた）。開始時刻の逆転防止クランプはそのまま。編集画面の窮屈さも直し、時刻ボタンの「秒」を落として（単位は行タイトル側で分かる）固定幅の1行表示にし、2行に折り返して円形に膨らむ形を無くした。各行の上下余白と行内の間隔も広げ、「＋」の行は細い区切り線付きの1行に抑えたので、リストが再び窮屈にはならない。ドットのタイミング・形・間隔、背景、音量バー、翻訳/Singボタン、タイトル行のアニメーションは触っていない。開発用ビルドのためリリース公開はしていない。

## v17.21

- The lyric after the interlude dots no longer arrives late. An ordinary line change starts moving 0.15s before the line and travels 0.66s, settling about 0.51s after the line starts; leaving the dots was held to the line's exact start with no anticipation, and the dots slot then took the full 0.84s scroll curve to close, so the line only settled about 0.88s after it started singing -- a third of a second behind an ordinary change, rising through an already-empty slot. The dots themselves are gone 0.08s before the line (the finale's timing is untouched, as are the final contraction's shape and spacing and the middle dot's fixed centre), so only the invisible slot's collapse is retimed: the flip off the dots now happens as the finale finishes vanishing, 0.08s before the line, and the forward collapse runs 0.58s on the same curve shape, landing the line about 0.50s after its start with the instant scroll swap at about 0.54s, in step with an ordinary change. Backward exits, entering the dots, ordinary line changes, and the drag fallback collapse keep their original timing. Development build: not published as a release.
- 間奏3点ドットの後の歌詞が遅れて来なくなった。通常の行切り替えは行の0.15秒前から動き始めて0.66秒で移動し、歌い始めの約0.51秒後に定位置に着く。一方ドットを出るときは行の開始時刻ちょうどまで待たされ（先回りなし）、その後ドットのスロットが0.84秒のスクロール曲線で閉じるため、歌詞が定位置に着くのは歌い始めの約0.88秒後で、通常の切り替えより約3分の1秒遅れ、既に空になったスロットの中を上がってくる形になっていた。ドット自体は行の0.08秒前に消え終わっている（フィナーレのタイミング、最後の大きな収縮の形・間隔、真ん中のドットの位置固定はすべてそのまま）ため、見えないスロットの収縮だけを組み直した。ドットからの切り替えはフィナーレが消え終わる行の0.08秒前に行い、前向きの収縮は同じ曲線の形で0.58秒にし、歌詞は歌い始めの約0.50秒後に定位置へ着き、最終の即時スクロール置換は約0.54秒後で、通常の切り替えと足並みが揃う。後ろ向きの退出、ドットへの入り、通常の行切り替え、ドラッグ時のフォールバック収縮は元のタイミングのまま。開発用ビルドのためリリース公開はしていない。

## v17.20

- The Lyricify backgrounds are calmer on a phone. Once the shader actually drew in v17.19, the blur scaled against the original's full 1200pt tuning width read far too vivid (the user's Yes! Tokyo screenshot: hard-edged blue, orange and cyan pools -- background patches of that screenshot vary by a standard deviation of about 21-35/255, where Apple Music's drift is much softer). The width reference is now 600pt, so a 393pt phone gets about two thirds of the desktop blur radius instead of a third -- twice the blur -- while windows 600pt or wider keep the original radius, and the material parameters (saturation, scrim, clamp) stay at the original's values. A Python re-implementation of the passes (rotation layers, blur, material; the pinch mesh and the brightness/saturation settings are not modelled, so the numbers are relative) gives a colour standard deviation in modern lyrics mode of 16.3/15.5/13.0 (RGB, /255) for the Yes! Tokyo cover and 15.8/12.3/13.0 for Doodle at the 1200pt reference, dropping to 13.2/12.4/10.2 and 10.5/8.0/7.9 at 600pt -- well clear of the under-2 flat fallback, so the colour regions survive without shouting. Classic lyrics mode drops from 23.7/21.9/22.0 and 32.5/27.3/40.6 to 16.8/16.7/16.6 and 22.2/18.1/29.1, and ordinary mode softens the same way. The pool background, settings, brightness handling, drag pause, fallback, title row and lyrics icon are unchanged. Development build: not published as a release.
- Lyricify背景がスマホで落ち着いた見た目になった。v17.19でシェーダーが実際に描画されるようになったら、元の調整幅1200pt基準のぼかしでは鮮やかすぎた（ユーザーのYes! 東京のスクリーンショットでは青・オレンジ・水色の色塊がはっきり分かれ、背景部分の色のばらつきは標準偏差で約21〜35/255あり、Apple Musicの落ち着いたうねりよりずっと強かった）。幅の基準を600ptにし、横393ptのスマホではデスクトップ半径の約3分の1ではなく約3分の2（ぼかし約2倍）になるようにした。横600pt以上のウィンドウでは元の半径のままで、彩度・スクリム・クランプ等の材質パラメータは元の値のまま。パスをPython再実装したシミュレーション（回転レイヤー→ぼかし→材質。ピンチメッシュと明るさ・彩度設定は含めないため数値は相対値）では、現行版・歌詞モードの色の標準偏差（RGB、/255換算）が1200pt基準でYes! 東京16.3/15.5/13.0、Doodle15.8/12.3/13.0だったのが、600pt基準で13.2/12.4/10.2と10.5/8.0/7.9に下がる。一色のフォールバック（2未満）からは十分離れているので、色のうねりは残ったまま主張だけが弱くなる。Classic・歌詞モードも23.7/21.9/22.0と32.5/27.3/40.6から16.8/16.7/16.6と22.2/18.1/29.1に下がり、通常モードも同じように柔らかくなる。今の背景、設定、明るさの効き方、ドラッグ中の一時停止、フォールバック、タイトル行、歌詞アイコンはそのまま。開発用ビルドのためリリース公開はしていない。

## v17.19

- The Lyricify backgrounds actually draw now. On device they were still one flat brown tone in v17.18 (the user's Doodle screenshot): measuring that screenshot, the background's right edge varies by a standard deviation under 2/255 and darkens smoothly top to bottom, which is the fallback gradient, not the Metal material -- the shader was failing to compile and the view stayed transparent. The pinch vertex function declared a variable named `vertex`, a reserved word in Metal Shading Language; it is renamed, and the material pass's `sample` variable is renamed too for safety. The blur radius reference also moves from 800pt to the 1200pt width the original was tuned on, so a 393pt phone gets about a third of the desktop radius instead of half. A Python re-implementation of the passes on the Doodle cover gives a colour standard deviation of about 21/18/18 (RGB, /255) at the old reference and about 25/21/21 at the new one in modern lyrics mode, against under 2 for the fallback gradient in the screenshot; classic and ordinary mode spread wider still, and windows 1200pt or wider keep the original radius. The pool background, settings, brightness handling, drag pause, fallback and the lyrics icon are unchanged. Development build: not published as a release.
- Lyricify背景が実際に描画されるようになった。v17.18でも実機では一色の茶色のままだった（ユーザーのDoodleのスクリーンショット）。そのスクリーンショットを測ると、背景右端の色のばらつきは標準偏差2/255未満で、上から下へ滑らかに暗くなる形になっており、Metalの色処理ではなくフォールバックのグラデーションが出ていた。シェーダーのコンパイルが失敗してビューが透明のままになっていた。ピンチ頂点関数でMetal Shading Languageの予約語である `vertex` を変数名に使っていたため改名し、材質パスの `sample` 変数も念のため改名した。ぼかし半径の基準も800ptから、元の調整幅である1200ptに変え、横393ptのスマホではデスクトップ半径の約半分ではなく約3分の1になる。DoodleのジャケットでパスをPython再実装したシミュレーションでは、現行版・歌詞モードの色の標準偏差（RGB、/255換算）が旧基準で約21/18/18、新基準で約25/21/21になり、スクリーンショットのフォールバックは2未満だった。Classicと通常モードはさらに広くばらつき、横1200pt以上のウィンドウでは元の半径のまま。今の背景、設定、明るさの効き方、ドラッグ中の一時停止、フォールバック、歌詞アイコンはそのまま。開発用ビルドのためリリース公開はしていない。

## v17.18

- The lyrics-mode switch and the lyrics icon follow the user's Apple Music screen recording (SE proportions). Measured from the recording: the artwork's left edge stays pinned while it shrinks from the big square to the header square in about 0.4s with no overshoot (still full size at 1.5s, mostly shrunk by 1.7s, settled by 1.9-2.0s), the title/artist travel with it and dip in opacity midway, the star and ellipsis fade in at the header's right end, and the lyrics fade in over the same span. The morph springs are now response 0.38 / damping 1.0 for the lyrics toggle (was 0.48/0.86 with a visible bounce, region 0.32/0.9), the lyrics container fades via an opacity transition, and the history panel keeps its own spring. Final layouts in both modes are unchanged. The active lyrics icon is Apple Music's form again: a pale disc (white 0.55, 34pt) with the filled bubble-and-quotes glyph dark on top (black 0.75, 20pt semibold), replacing the v17.07 cut-out trial; the off state is the same outline glyph as before, so the apparent size does not change between states. Background, dots, volume bar and the translation/Sing buttons are untouched. Development build: not published as a release.
- 歌詞モードの切り替えと歌詞アイコンを、ユーザーのApple Music画録（SE比率）に寄せた。画録から測った挙動は、アートワークの左端が固定されたまま大きい正方形からヘッダーの小さい正方形へ約0.4秒で跳ね返りなく縮み（1.5秒ではまだ大きいまま、1.7秒でほぼ縮み、1.9〜2.0秒で定位置）、タイトルとアーティストが一体で移動して途中で薄くなり、星と三点リーダーがヘッダー右端でフェードインし、歌詞も同じ間にフェードインする形。モーフのspringを歌詞切替ではresponse 0.38・damping 1.0にし（従来は0.48/0.86で跳ね返りがあり、領域は0.32/0.9）、歌詞コンテナは不透明度トランジションでフェードする。履歴パネルは従来のspringのまま。両モードの最終レイアウトは変えていない。歌詞アイコンのオン状態はApple Musicの形に戻し、薄い円（白0.55、34pt）の上に塗りつぶしの吹き出し＋引用符グリフを暗く（黒0.75、20pt semibold）置いた。v17.07の切り抜き試行の置き換えで、オフ状態は従来の輪郭グリフのままなので、オン/オフで見かけの大きさは変わらない。背景、3点ドット、音量バー、翻訳/Singボタンは触っていない。開発用ビルドのためリリース公開はしていない。

## v17.17

- The Lyricify backgrounds keep their colour regions on a phone instead of mixing into one flat tone (the user's norn screenshot: a rainbow cover over a near-uniform brown). The original blur sigma is an absolute logical-pixel radius tuned on a desktop window, and its formula yields an effective sigma of 4x the nominal value in output pixels whatever the window size -- about 170px in lyrics mode. On a 393pt-wide phone that covers three times the fraction of the width it does on the desktop preview, so the rotating layers' colours averaged out. The radius now scales by logical width against an 800pt reference (about half on a phone, unchanged on wide windows), which a Python re-implementation of the passes confirmed roughly doubles the colour spread for the norn cover. Two classic-variant differences from the original renderer are also fixed: it uses its own view scale (mirrored x, y = aspect) instead of the modern aspect-fill scale, and its pinch mesh always samples the central 0.8 of the backdrop instead of 1.0 in portrait. The Metal view's content scale is pinned to the screen scale so the drawable really is bounds x scale, and a shader compile failure now lands in the in-app log instead of silently falling back to the pool gradient. The pool background, settings, brightness handling, drag pause and fallback are unchanged. Development build: not published as a release.
- Lyricify背景が、スマホでも色のうねりを残すようになった（ユーザーのnornのスクリーンショットでは、虹色のジャケットなのに背景がほぼ一色の茶色になっていた）。元のぼかしシグマはデスクトップのウィンドウで調整された絶対的な論理ピクセル半径で、その計算式ではウィンドウの大きさによらず実効シグマが名目値の4倍（歌詞モードで約170px）になる。横幅393ptのスマホではデスクトップのプレビューより画面幅に対する割合が3倍になり、回転レイヤーの色が平均化して消えていた。半径を論理幅と800ptの基準との比でスケールするようにし、スマホでは約半分、広いウィンドウでは元の値のままにした。パスのPython再実装でも、nornのジャケットで色のばらつきがおよそ2倍になることを確認した。あわせてClassic版で元のレンダラーと違っていた2点も直した。Classic専用のviewScale（x反転、y=アスペクト比）を使うようにし、ピンチメッシュは縦向きでも中央0.8をサンプルするようにした。Metalビューのコンテンツスケールは画面スケールに固定し、シェーダーのコンパイル失敗はプール背景への無言のフォールバックではなくアプリ内ログに残るようにした。今の背景、設定、明るさの効き方、ドラッグ中の一時停止、フォールバックはそのまま。開発用ビルドのためリリース公開はしていない。

## v17.16

- Removed "Geminiで対応付け" from the paste-all translation sheet (added in v17.04): the alignment it produced changed the hand-made correspondence in ways that were tedious to undo. The button, its preview reflection, the multi-line takes it fed, and GeminiTranslationAligner in LyricsClient.swift are gone, along with the footer text about sending lyrics and the paste to Gemini. Pasting still deals lines in order with the same preview, the hand "前の行とまとめる" adjustment, applying, and the editor's shift operations are unchanged. The Gemini line-break suggestions (GeminiLineBreakClient) and translation itself are untouched, so the Gemini API key setting stays for the line breaks. Development build: not published as a release.
- 手動和訳のまとめて貼り付けにあった「Geminiで対応付け」（v17.04で追加）を削除した。対応付けの結果が手で合わせた対応を変えてしまい、直すのが大変だったため。ボタン、そのプレビュー反映、複数行を取り込む仕組み、LyricsClient.swiftのGeminiTranslationAligner、歌詞と貼り付けた和訳をGeminiへ送信する旨のフッター文言を外した。貼り付けは今まで通り行の順番に割り当てられ、プレビュー、手動の「前の行とまとめる」調整、適用、編集画面のずらし操作はそのまま。Geminiの改行位置提案（GeminiLineBreakClient）と翻訳自体は対象外で、Gemini APIキーの設定も改行AI用に残る。開発用ビルドのためリリース公開はしていない。

## v17.15

- The custom synced-lyrics editor now adjusts start and end times too. Each line in 同期歌詞を編集 gained 開始時刻 and 終了時刻 rows stepping by 0.1s or 1s, shown as minutes:seconds.tenths and marked in the accent colour while they differ from the original; stepping back to the original time removes the override. The end a line starts from mirrors the scroller's derivation (the sung end with syllable timing, else the next line's start, else the track length). Overrides are stored as optional startTime/endTime in the same custom-lyrics.json record, keyed by the line's ORIGINAL start time and text, so moving a line never orphans its edit and v17.13 records and backups decode unchanged. A moved start drives the highlight switch, scrolling and the dots judgement; a set end ends the sweep there and counts as the sung end for the silence that generates interlude dots, with or without syllable timing. Syllable timing follows the line: a pure start move shifts every syllable by the same amount, an end override stretches or squeezes them proportionally between the new start and end. Application clamps against inversion -- starts stay at or after zero and after the previous surviving line's start where an override is involved, ends stay at least 0.1s after their start and no later than the next line's start -- so the flow cannot break. Deletion, text correction and dots suppression behave as before, the all-edits reset covers the times, and the dots' shape, spacing and final contraction are unchanged. Also fixes the v17.14 build failure: the three reanchorFocus calls sat outside the ScrollViewReader, where `proxy` does not exist; they now hang off the scroll view inside it, and the re-anchoring itself is unchanged. Development build: not published as a release.
- 同期歌詞のカスタム編集で、開始時刻と終了時刻も調整できるようになった。「同期歌詞を編集」の各行に開始時刻と終了時刻の行が付き、0.1秒・1秒単位で動かせる。時刻は分:秒.小数1桁で表示され、元の時刻と違う間はアクセント色で示される。元の時刻に戻すと上書きは取り消される。終了時刻の初期値はスクロール側の導出と同じで、音節タイミングがある場合は歌い終わり、無い場合は次の行の開始、最後の行は曲の長さになる。上書きは同じcustom-lyrics.jsonのレコードに任意項目startTime/endTimeとして保存され、行キーは元の開始時刻＋元の文字のままなので、時刻を動かしても編集が迷子にならず、v17.13形式の保存データとバックアップもそのまま読める。開始時刻の変更はハイライト切替・スクロール・ドット生成判定に効き、終了時刻の変更はスイープをそこで終わらせ、音節タイミングの有無にかかわらずドット生成の無音判定では歌い終わりとして数えられる。音節タイミングは行に追従し、開始だけを動かした場合は全音節が同じだけずれ、終了時刻を指定した場合は新しい開始から終了の間に比例して伸縮する。適用時には逆転を防ぐクランプがかかり、開始は0以上で、上書きが関係する場合は前の行の開始より後ろに、終了は開始の0.1秒以上後で次の行の開始までに収まるため、表示が壊れることはない。行の削除・文字修正・ドット非表示は今まで通りで、全編集リセットには時刻変更も含まれ、ドットの形・間隔・最後の大きな収縮もそのまま。あわせてv17.14のビルド失敗も直した。再アンカーの呼び出し3件がScrollViewReaderの外にあってproxyが存在しないスコープだったため、内側のスクロールビューに付け直した（再アンカー自体の仕組みはそのまま）。開発用ビルドのためリリース公開はしていない。

## v17.14

- With translation on, the highlighted line no longer overshoots its fixed slot and snaps back. The scroll advance for a line counted the 2pt gap between the lyric and its translation row twice -- once on its own and once folded into the translation height -- so every line carrying a translation row travelled 2pt too far in the cascade, landed 2pt above the slot, and jerked back down when the finishing scroll landed. The advance now matches the drawn row exactly (wrapped lyric rows + 2pt gap + reserved translation height + bottom spacing). Toggling translation, changing its size, or editing a hand-written translation also re-anchors the scroll on the focus line once the new heights are laid out, instead of leaving it displaced by the growth of every line above until the next line change corrected it; a dots or credits focus anchors on the line before it, as the scroll already rests there. The reserved translation height itself now never falls below the translation font's line height (at large translation scales the old formula did, and the text outgrew its frame), and hand-written translations are measured with the actual font instead of estimated character widths, which over-counted rows for Japanese text. The automatic translation still reserves its row before it arrives, so its arrival changes no height. Translation colours, the faint highlight and its timing, the dots, and the lyrics layout are unchanged. Development build: not published as a release.
- 翻訳オンのとき、ハイライト行が固定位置より上へ行き過ぎて戻るガクつきを直した。スクロールの移動量計算で、歌詞と翻訳行の間の2ptの隙間を、単独と翻訳高さへの折り込みで二重に数えていたため、翻訳行のある行はすべてカスケードで2pt行き過ぎ、固定位置の2pt上に着地して、最後のスクロール確定で下へ跳ね戻っていた。移動量は描画される行の高さ（折り返した歌詞行＋2ptの隙間＋予約した翻訳高さ＋下の余白）と正確に一致させた。また、翻訳のオンオフ、翻訳サイズの変更、手動和訳の編集では、新しい高さがレイアウトされた後にスクロールをフォーカス行へ再アンカーするようにし、上の行すべての伸縮分だけ位置がずれたまま次の行切り替えで補正される形を無くした。ドットやクレジットにフォーカスがある場合は、スクロールが実際に留まっている前の行にアンカーする。予約する翻訳高さ自体も、翻訳フォントの行高を下回らないようにした（翻訳サイズが大きいと従来の計算式では下回り、文字が枠からはみ出していた）。手動和訳の高さは文字幅の概算ではなく実際のフォントで測るようにし、日本語で多めに数えていた行数を正確にした。自動翻訳は到着前に行を予約する今までの形のままなので、到着で高さは変わらない。翻訳の色、薄いハイライトとそのタイミング、ドット、歌詞レイアウトはそのまま。開発用ビルドのためリリース公開はしていない。

## v17.13

- Synced lyrics can now be corrected by hand, per track. この曲の歌詞設定 gained a 同期歌詞 section leading to 同期歌詞を編集, which lists the lines currently on screen with their start times: each line's text can be rewritten in place, a line can be marked deleted (and un-marked), and where interlude dots would actually be generated -- a 5s-or-more intro, 5s of silence past the sung end with syllable timing, or an 8s start-to-start gap without -- a toggle suppresses the dots before that line, leaving the previous line up until the next line takes over. Edits save at once to Documents/custom-lyrics.json, keyed by videoId and then by the line's start time plus its original text, so repeated chorus lines are corrected one occurrence at a time and an edit whose line no longer matches (provider or lyrics changed) simply stops applying. A corrected line loses its syllable timing and AI breaks, which were measured against the original text; clearing the text box or typing the original back removes the correction. The editor resets all of a track's edits behind a confirmation, plain or unloaded lyrics say they cannot be edited, and the edits ride along in backups as an optional field older backups still import without. The dots' shape, spacing and final contraction, scrolling, highlighting, translation and the player layout are unchanged; hand-written translations stay keyed by line text as before, so correcting a line's text moves it to a new translation key. Development build: not published as a release.
- 同期歌詞を曲ごとに手で直せるようになった。この曲の歌詞設定に「同期歌詞」セクションが付き、「同期歌詞を編集」から、現在表示中の歌詞行が開始時刻付きで並ぶ。各行の文字はその場で書き換えられ、行を削除指定（取り消しも可能）にでき、実際に間奏ドットが生成される場所（5秒以上のイントロ、音節タイミングがある場合は歌い終わりから5秒以上の無音、無い場合は開始時刻同士で8秒以上の間隔）では、その行の前のドットを表示しないトグルも出る。ドットを消した区間では前の行がそのまま残り、次の行が来たところで切り替わる。編集は即時にDocuments/custom-lyrics.jsonへ保存され、videoIdと「開始時刻＋元の文字」で行を特定するため、サビ等の繰り返し行は出現箇所ごとに別々に直せる。取得元や歌詞が変わって行が一致しなくなった編集は、適用されなくなるだけで表示は壊れない。文字を修正した行は、元の文字に対して測られた音節タイミングとAI改行を無効化する。文字を空にするか元の歌詞に戻すと修正は取り消される。編集画面には確認ダイアログ付きで曲の編集をすべてリセットするボタンがあり、同期歌詞でない曲や未読み込みの場合は編集できない旨が表示される。編集内容はバックアップにも任意フィールドで含まれ、古いバックアップもそのまま読み込める。ドットの形・間隔・最後の大きな収縮、スクロール、ハイライト、翻訳、プレイヤーのレイアウトはそのまま。手動和訳は今まで通り行文字キーなので、文字を修正した行は新しい和訳キーに移る。開発用ビルドのためリリース公開はしていない。

## v17.12

- The next track is now prefetched while the current one plays. Playback used to resolve the stream and download the whole song only after the previous track ended, which left minutes of silence between songs on a slow or throttled connection. Once a track is installed and playing, the queue successor (or the repeat-all wrap to the head of the queue) is resolved and downloaded in the background through the same path as a normal start, Premium substitution included, and the switch installs the cached file directly with its resolved length and loudness. Changing the successor — play next, add to queue, shuffle, repeat mode — reschedules the prefetch and cancels the stale one; skipping to a track whose prefetch is still running waits for that download instead of fetching the same file twice. A failed prefetch is silent and the switch falls back to resolving then, as before. The download itself is unchanged (sequential 256 KB ranges, halving on 403), the prefetch never starts before the current track is playing, and the playing track's HLS-retry state is passed per call now instead of through shared state, so the prefetch cannot disturb it. Repeat-one restarts the same item and the automix pick is unknown until the queue runs out, so neither prefetches. Development build: not published as a release.
- 現在の曲の再生中に、次の曲を先読みするようになった。今までは前の曲が終わってからストリーム解決と曲全体のダウンロードが始まっていたため、回線が遅い・スロットリングされていると曲と曲の間に数分の無音ができていた。曲が再生開始したら、キューの次の曲（リピート全曲では先頭への巻き戻し先）を、Premium代替を含め通常の再生開始と同じ経路でバックグラウンドで解決・ダウンロードし、切り替わりでは解決済みの曲長・ラウドネスと一緒にキャッシュファイルから即再生する。次に再生／キューに追加／シャッフル／リピート切替で次の曲が変わったら先読みを組み直し、古い先読みはキャンセルする。先読み中の曲へ飛んだ場合は、同じファイルを二重に落とさずそのダウンロードの完了を待つ。先読みが失敗しても表示は出さず、切り替わりで今まで通り解決する。ダウンロード方式自体（256KB逐次、403で半分に縮小）は変えず、先読みは現在の曲が再生開始するまで始めない。HLSリトライ状態は共有変数ではなく呼び出しごとに渡すようになったため、先読みが再生中の曲のリトライ状態を汚染することもない。リピート1曲は同じアイテムの再開、自動再生の選曲はキューが尽きるまで分からないため、どちらも先読み対象外。開発用ビルドのためリリース公開はしていない。

## v17.11

- Build fix only: the mesh subdivision arithmetic in LyricifyBackgroundView.swift was split into type-annotated intermediate values, because the compiler could not type-check the chained SIMD expressions with nested subscripts and numeric literals in reasonable time (Actions build #689). The computed mesh is identical; no background look, parameter, or setting changed. Development build: not published as a release.
- ビルド修正のみ。LyricifyBackgroundView.swiftのメッシュ細分化の計算式が、多次元配列の添字アクセスと数値リテラルを含むSIMD演算の連鎖でコンパイラの型推論が終わらずビルドが失敗していた（Actions #689）ため、型注釈付きの中間変数に分解した。計算結果は同一で、背景の見た目・パラメータ・設定は変わっていない。開発用ビルドのためリリース公開はしていない。

## v17.10

- Both Lyricify backgrounds are now ported and selectable per mode. Settings → 見た目 gained 背景（歌詞モード）and 背景（通常）, each choosing between 今の背景, Lyricify現行 (Apple Music Inspired - iOS), and Lyricify Classic (iOS Classic), saved independently and both defaulting to 今の背景, so the look is unchanged until chosen. This replaces v17.09, which had put the modern background outside lyrics mode unconditionally. In lyrics mode the Lyricify backgrounds draw through the original pinch mesh (preset grids and Catmull-Clark subdivision ported from AppleMusicIosMesh.cs, random preset slot per renderer, subdivision 2 modern / 3 classic, warp period 5s); outside lyrics mode they are the rotating layers under the wide blur, as in the original. Classic keeps its own parameters: clockwise rotation, 1.8x layers, blur sigma 40, pre-blur saturation 1.3, and the classic lyrics material. A new Lyricify背景の鼓動（歌詞モード）toggle (default off) makes the lyrics-mode Lyricify background pulse with the audio level using the original image-scale formula (1 + 0.33 * power^2 through the same smootherstep); it does nothing for 今の背景 or outside lyrics mode. The pool background's darkening overlays do not stack on the Lyricify material, which has its own scrim; the per-mode brightness and saturation settings still apply. No artwork or no Metal falls back to the current background. Development build: not published as a release.
- Lyricifyの背景2種類が両方移植され、モードごとに選べるようになった。設定→見た目に背景（歌詞モード）と背景（通常）が付き、それぞれ今の背景／Lyricify現行（Apple Music Inspired - iOS）／Lyricify Classic（iOS Classic）から選べて、独立して保存され、デフォルトは両方とも今の背景なので、選ぶまで見た目は変わらない。歌詞モードでない時に現行背景を無条件で出していたv17.09の置き換え。歌詞モードでは元のピンチメッシュを通して描画し（プリセット格子とCatmull-Clark細分化をAppleMusicIosMesh.csから移植、プリセットはランダム選択、細分化は現行2／Classic 3、変形周期5秒）、歌詞モードでない時は元通り回転レイヤー＋広いぼかし。Classicは時計回り回転、1.8倍レイヤー、ぼかしシグマ40、ぼかし前の彩度1.3、Classicの歌詞用色処理など元のパラメータのまま。新しいLyricify背景の鼓動（歌詞モード）トグル（デフォルトオフ）をオンにすると、歌詞モードのLyricify背景が元の画像スケール式（1 + 0.33 * power^2、同じsmootherstep）で音量レベルに合わせて脈打つ。今の背景や通常モードでは効かない。プール背景の暗転オーバーレイは、自身のスクリムを持つLyricify背景には重ねない。モード別の明るさと彩度の設定はそのまま効く。ジャケットが無い場合やMetalが使えない場合は今の背景にフォールバックする。開発用ビルドのためリリース公開はしていない。

## v17.09

- The background outside lyrics mode is now a port of Lyricify Backgrounds' "Apple Music Inspired - iOS" ordinary mode (WXRIW/Lyricify-Backgrounds, Apache License 2.0; credited in Settings under データと情報 and in the source header). Three artwork layers rotate at different periods (120s/90s/70s, the third inheriting the first's rotation) over an aspect-fill copy, under the original's wide separable Gaussian blur (sigma 80, sigma-42.5 kernel, downsampled float surfaces) and its saturation/scrim material treatment with dithering, all with the original default parameters. The HLSL shader was translated to Metal and runs in an MTKView at 30fps; artwork crossfades over 0.5s on track change, and time stops while the player is dragged closed, like the pool background. Lyrics mode keeps the existing pool background exactly as before (the original's pinch mesh belongs to its lyrics mode, so it was not ported), and the bass pulse is not included because in the original it only feeds the lyrics-mode image scale. With no artwork, or if Metal is unavailable, the previous gradient background shows instead. The 背景の明るさ（通常）and 背景の彩度 settings still apply on top.
- 歌詞モードでない時の背景が、Lyricify Backgroundsの「Apple Music Inspired - iOS」通常モードの移植になった（WXRIW/Lyricify-Backgrounds、Apache License 2.0。設定のデータと情報とソース先頭に帰属を明記）。ジャケットの3レイヤーがそれぞれ違う周期（120秒/90秒/70秒、3つ目は1つ目の回転を継承）で回転し、その下にアスペクトフィルしたコピーを敷き、元の広い分離型ガウスぼかし（シグマ80、シグマ42.5カーネル、縮小した浮動小数点サーフェス）と彩度・スクリムの色処理＋ディザを、元の既定パラメータのままかける。HLSLシェーダーはMetalに翻訳してMTKViewで30fps描画し、曲が変わるとジャケットが0.5秒でクロスフェードし、プレイヤーをドラッグで閉じる間はプール背景と同じく時間の進行が止まる。歌詞モードは今までのプール背景のままで一切変えていない（元のピンチメッシュは向こうの歌詞モード専用なので移植していない）。低音パルスも、元では歌詞モード側の画像スケールにだけ効くため入れていない。ジャケットが無い場合やMetalが使えない場合は、今までのグラデーション背景が出る。背景の明るさ（通常）と背景の彩度の設定はそのまま上に効く。

## v17.08

- The unused "Last.fm トークン" and "ListenBrainz トークン" fields are gone from Settings (詳細設定), along with the "アカウントと連携" section that held only those two. They were only text fields: nothing in the app ever read either token, so entering one did nothing. The scrobbling search keyword for the 詳細設定 row went with them; no other setting moved.
- 設定（詳細設定）から、未使用だった「Last.fm トークン」と「ListenBrainz トークン」の入力欄を消し、その2つだけが入っていた「アカウントと連携」セクション自体も無くした。どちらも入力欄があるだけで、アプリのどこからもトークンは読まれておらず、入れても何も起きなかった。詳細設定行の検索キーワードにあった「スクロブリング」も合わせて外し、他の設定項目は動いていない。

## v17.07

- The lyrics button's active state lost the outline ring around its cut-out glyph, as a trial. The pale disc (34pt, white 0.5), the glyph (quote.bubble.fill, 20pt semibold, cut out with destinationOut), the 44pt button frame, and the off state's outline glyph are all unchanged; only the two outline layers that were erased from the disc and drawn back at the disc's opacity are gone, so the disc now carries just the glyph-shaped hole. Without the ring the glyph may read slightly smaller than the off state, which keeps its outline.
- 歌詞ボタンのオン状態で、切り抜かれたグリフの周りにあった輪郭の枠を試しに消した。薄い円（34pt、白0.5）、グリフ（quote.bubble.fill、20pt semibold、destinationOutで切り抜き）、44ptのボタン枠、オフ状態の輪郭グリフはすべてそのままで、円から消して円と同じ濃さで描き戻していた輪郭の2レイヤーだけを無くした。円にはグリフの形の穴だけが残る。枠が無い分、輪郭のあるオフ状態よりグリフが少し小さく見える可能性がある。

## v17.06

- The lyrics provider credit ("Lyrics: ...") is now off by default. The "歌詞の提供元を表示" setting starts off on a fresh install or when it was never touched; anyone who explicitly turned it on keeps it on, because the stored value wins over the new default. The toggle, its wording and place in Settings, and the credit's look are unchanged, and backups behave as before: an unset value is omitted from the backup file and importing one never turns the credit on by itself.
- 歌詞の提供元表示（「Lyrics: ...」）がデフォルトでオフになった。「歌詞の提供元を表示」設定は、新規インストールや一度も触っていない場合にオフから始まる。明示的にオンにした場合は保存された値が新しいデフォルトより優先されるため、そのままオンが維持される。設定トグルの文言と置き場所、提供元表示の見た目はそのまま。バックアップの扱いも今まで通りで、未設定の値はバックアップファイルに含まれず、読み込んでも勝手にオンになることはない。

## v17.05

- Swiping the full player closed no longer stutters. The drag recogniser's minimum distance dropped from 12 to 5 points and the gesture's first translation is subtracted, so the player starts moving from 0 instead of jumping by the recognition distance on the first frame. Releasing past the threshold no longer eases out over a fixed 0.3s to a fixed 900 points: the overlay springs down by the measured player height with an interpolating spring seeded with the finger's release velocity, so a flick keeps its momentum and a slow drag settles gently, and the overlay is only removed — in the same animation-disabled transaction that resets the offset — once it is fully below the screen, instead of after a fixed delay that could cut the motion or flash the player back. Short drags spring back carrying the release velocity too. Tapping the grab handle now runs exactly the same close animation as the swipe, instead of vanishing instantly. While dragging or closing, the background colour pools stop drifting and breathing and the lyrics' follow/blur/scale animations pause (the current line still tracks the clock, and colours and blur amounts do not change), so the offset animation is not competing for the frame budget. The overlay presentation, opening animation, layout and look are unchanged; it is still the custom ZStack overlay, not a sheet or full-screen cover.
- フルプレイヤーをスワイプで閉じるときのガクガクを直した。ドラッグ判定の最小距離を12から5に小さくし、ジェスチャ開始瞬間の移動量を差し引くようにしたので、掴んだ直後に判定分だけ跳ばず、0から滑らかに動き始める。しきい値を超えて離したときも、固定の0.3秒easeOutで固定値900まで落とすのをやめ、実測したプレイヤーの高さまで、指を離した瞬間の速度を引き継ぐspringで落とすようにした。フリックは勢いのまま、ゆっくりしたドラッグは穏やかに画面外へ消える。オーバーレイを外すのは画面の下に完全に出てからで、offsetのリセットと同じアニメーション無効トランザクションで行うため、途中で切れたり一瞬戻って見えたりしない。短いドラッグで戻る場合も離した速度を引き継ぐ。グラブハンドルのタップでも、即座に消えるのではなくスワイプとまったく同じ閉じるアニメーションを通るようになった。ドラッグ中と閉じるアニメーション中は、背景の色のプールの漂いと呼吸、歌詞の追従・ぼかし・拡大のアニメーションを一時停止する（現在行の判定は止まらず、色やぼかしの量も変わらない）ので、offsetのアニメーションと描画が競合しない。オーバーレイ方式、開くアニメーション、レイアウト、見た目はそのままで、sheetやfullScreenCoverには変更していない。

## v17.04

- The paste-all translation screen gained "Geminiで対応付け": with a Gemini API key set (the same key and model as the line-break AI), the lyric lines and the pasted translation are sent to Gemini, which aligns them by chunks of meaning across the whole song instead of line by line -- official translations are poetic, word order and content spill across neighbouring lines, and a lyric line whose meaning is folded into the previous translation line is grouped with the line before it rather than shifting everything after it. Groups of several lyric lines against several translation lines are welcome; nothing is forced one-to-one. The answer is only accepted if its groups cover both lists completely, in order, exactly once each; a rejected answer, a spent quota, a bad key, or a network failure leaves the preview untouched and says why in the sheet. A successful alignment only fills the preview -- a group of several lyric lines becomes merged blanks after its first line, a group of several translation lines joins them with a newline under its lyric line -- and the hand adjustment and the apply button work exactly as before. The sheet notes that the lyrics and translation are sent to Gemini and that, because an official translation may not correspond line by line, the result is a guide to adjust in the preview.
- Already-applied translations can be shifted in the editor, for the misalignment the paste leaves behind when a lyric line has no translation line of its own. Each line's new "和訳をずらす" menu offers inserting a blank there and moving every later translation one line down, or closing a blank up and pulling every later translation one line up. Both ask first, spelling out the operation, naming any translation that would fall off the end and be deleted, and warning when repeated lines are involved: repeated lines share one translation, so the first occurrence's result is what every occurrence shows. Entries for lines not on screen are kept.
- まとめて貼り付けの画面に「Geminiで対応付け」が付いた。Gemini APIキー（改行AIと同じキーとモデル）が設定されていると、歌詞と貼り付けた和訳がGeminiへ送信され、行ごとではなく曲全体の意味のまとまりごとに対応付けされる。公式対訳は詩的な訳で、語順や内容が前後の行にまたがったり入れ替わったりし、意味が前の訳行に含まれていて独立した訳行が無い歌詞行は、以降をずらすのではなく前の行とグループ化される。歌詞複数行×和訳複数行のグループもそのまま扱い、無理に1対1には割らない。回答は、グループが歌詞と和訳の両方を順番通りに飛ばし・重複なく全てちょうど1回ずつカバーする場合だけ採用され、検証を通らない回答、利用上限、キーの誤り、通信の失敗ではプレビューは変更されず、理由がシート内に表示される。対応付けが成功しても反映されるのはプレビューまでで、歌詞複数行のグループは先頭行以外が空白指定になり、和訳複数行のグループは改行でつないでその歌詞行の和訳になる。手動調整と「適用する」は今まで通り。シート内には、歌詞と和訳がGeminiへ送信されることと、公式対訳は原詞と行の対応が一致しない場合があるため結果は目安としてプレビューで調整してほしいことが明記されている。
- 適用済みの手動和訳を編集ページでずらせるようになった。独立した訳行が無い歌詞行のせいで貼り付けが1行ずれた場合の直し用。各行の「和訳をずらす」メニューから、そこに空白を入れて以降の和訳を1行ずつ後ろへずらす操作と、空白を詰めて以降の和訳を1行ずつ繰り上げる操作ができる。どちらも実行前に確認が出て、操作の内容、入る行がなくなり削除される和訳、繰り返し行が関係する場合の注意（繰り返し行は和訳を共有するため、最初の出現箇所の結果がすべての出現箇所に表示される）が明示される。画面にない行の手動和訳はそのまま保持される。

## v17.03

- Hand-written translations can now merge two lyric lines into one translation, for songs whose official translation joins lines the lyrics split. In the translation editor each line gained a "この行は和訳を表示しない" toggle: a line marked that way shows no translation at all, automatic included, and takes no translation row, while an empty box still means the automatic translation shows — the mark is stored as an explicit blank entry, distinct from no entry, and it is shared by repeated lines and included in backups like any other hand-written translation. Turning the toggle back off restores the text that was there (within the same visit) or brings the automatic translation back. The paste-all preview can adjust the alignment the same way: "前の行とまとめる" on a line gives it no pasted line, shifts every later assignment up, and saves it as a blank on apply, with the line counts (lyrics / pasted / merged) following the adjustment and a second tap undoing it; lines neither assigned nor merged keep what they have, as before. Also, the faint highlight on the current line's translation now brightens and dims on exactly the lyric line's timing — the translation text carries the same 0.3s easeInOut animation on the same trigger as the lyric line, where before it snapped while the lyric eased. The translation's colour, opacity, size and placement are unchanged, and it stays faint with no sweep.
- 手動和訳で、歌詞では分かれている2行を1つの和訳にまとめられるようになった。公式和訳で1行にまとめられている曲向け。和訳編集ページの各行に「この行は和訳を表示しない」トグルが付き、オンにした行は自動翻訳も含めて和訳が一切表示されず、翻訳の行の高さも取らない。空欄のままなら今まで通り自動翻訳が表示される。この指定は「エントリなし」とは区別される明示的な空白として保存され、繰り返し行では共有され、他の手動和訳と同じくバックアップにも含まれる。トグルを戻すと、同じ訪問中なら元の入力が復元され、そうでなければ自動翻訳に戻る。まとめて貼り付けのプレビューでも同じ調整ができる。「前の行とまとめる」を押した行には和訳が割り当てられず、以降の割り当てが繰り上がり、適用時に空白として保存される。行数表示（歌詞／貼り付け／まとめた行数）は調整に追従し、もう一度押せば戻る。割り当てられてもまとめられてもいない行は今まで通り今のまま。また、現在行の翻訳につく薄いハイライトが、通常歌詞とまったく同じタイミングで明るくなり、消えるようになった。翻訳テキストにも歌詞行と同じ0.3秒のeaseInOutアニメーションを同じトリガーで付けた（今までは歌詞が滑らかに変わる横で翻訳だけ切り替わっていた）。翻訳の色・濃さ・サイズ・配置はそのままで、薄いまま、スイープも付けていない。

## v17.02

- The volume bar's white fill no longer moves or vanishes when the finger lifts at very low volume. The fill's minimum width was tied to the bar's current thickness, so the round nub shrank from 14 to 7 points wide as the bar thinned on release; it is now fixed at 14 points either way. And because the system volume moves in 1/16 steps, a drag ending under half a step rounded to silence, so the fill that showed while dragging disappeared on release and looked exactly like zero volume. Any drag position off the left edge now means at least one step (1/16), with the fill showing that effective value, so releasing changes nothing; only the left edge itself is zero. Finger tracking, the thickening while dragging, hardware-button animation, and the bar's look are unchanged.
- 音量をとても小さくしたとき、指を離した瞬間に音量バーの白い部分が動いたり消えたりしなくなった。白い塗りの最小幅がバーの現在の太さに連動していたため、離してバーが細くなると丸い部分が幅14から7へ縮んでいた。これを太さによらず14に固定した。また、システム音量は1/16刻みのため、半刻み未満の位置で離すと音量0に丸められ、ドラッグ中は見えていた白い部分が離した瞬間に消えて、音量なしと見分けがつかなかった。これからは左端でない限り最低でも1刻み（1/16）になり、表示もその実効値に合わせるので、離しても表示は変わらない。左端まで振り切れば今まで通り0になる。指への追従、ドラッグ中に太くなる挙動、ハードウェアボタンでのアニメーション、バーの見た目はそのまま。

## v17.01

- LyricFlow now sends a notification when an update is published. The release check that used to run only at launch now also runs when the app returns to the foreground (throttled to once per half hour, and the same version is not alerted twice in one session) and periodically in the background via a BGAppRefreshTask, so a release published while the app is not in use still surfaces as a local notification naming the version; tapping it opens the release page. The background run time is decided by iOS, so the notification can lag behind the release — the launch and foreground checks are the prompt path. Each version notifies at most once, skipped versions never notify, and while the app is in the foreground the existing update alert is shown instead of stacking a notification on top of it. A new "アップデート通知" toggle in Settings (Data & Info, next to the version) turns the notification off; it is on by default, and notification permission is requested on first launch or when the toggle is turned on. The update alert itself is unchanged.
- アップデートが公開されたら通知が届くようになった。今まで起動時だけだった新版確認が、アプリへの復帰時（30分に1回まで、同じ版のアラートは1セッションに1回だけ）と、BGAppRefreshTaskによるバックグラウンドでの定期確認でも行われるようになり、アプリを使っていない間に公開された版も、版名入りのローカル通知で分かる。通知をタップするとリリースページが開く。バックグラウンドの実行時刻はiOSが決めるため、通知が公開から遅れることがある（起動時・復帰時の確認が早い経路）。同じ版の通知は1回だけで、スキップした版は通知されず、アプリがフォアグラウンドのときは通知を重ねず今まで通りのアップデートアラートが出る。設定の「データと情報」（バージョン表示の近く）に「アップデート通知」トグルを追加し、オフにすると通知は出ない。既定はオンで、通知の許可は初回起動時かトグルをオンにしたときに求められる。アップデートアラート自体はそのまま。

## v17.00

- Translations can now be written by hand. The per-track lyrics settings (the ellipsis menu's lyrics settings for this song) gained a translation section leading to an editor that shows every lyric line with a text box directly under it; typing saves at once, clearing a box removes that line's hand-written translation and brings the automatic one back, and the automatic translation sits in the box as a placeholder for reference when one has been fetched. A hand-written translation wins over the automatic one and shows even on lines the automatic translation skips (such as English-only lines), reserving as many rows as its text needs; plain (unsynced) lyrics show hand-written translations too. Lines are keyed by their text, so a repeated chorus line shares one translation. The editor also has a paste-all screen: paste a whole translation and it is dealt onto the lyric lines in order, blank lines ignored, with a preview of which translation lands on which line before anything is applied — extra pasted lines are dropped, lines past the end of the paste keep what they have, only assigned lines are overwritten, a repeated line keeps its first assignment, and cancelling changes nothing. All hand-written translations for a song can be deleted from the editor (with confirmation), they are stored per song in Documents, and they are included in data backups (older backups without them still import). The translation button, player layout, and the per-track provider/timing reset are unchanged.
- 和訳を手動で入れられるようになった。三点メニューの「この曲の歌詞設定」に和訳セクションが付き、歌詞の各行の下にテキストボックスがある編集ページを開ける。入力するとその場で保存され、空欄に戻すとその行の手動和訳が消えて自動翻訳に戻る。自動翻訳が取得済みの行は、参考としてプレースホルダに表示される。手動和訳は自動翻訳より優先して表示され、英語だけの行のように自動翻訳が対象外の行でも表示される（必要な行数分の高さを確保する）。同期していないplain歌詞でも手動和訳は表示される。行は歌詞テキストで管理されるため、サビなどの繰り返し行は同じ和訳を共有する。編集ページには「まとめて貼り付け」もあり、和訳を一気に貼ると空行を無視して歌詞の行の順番に振り分けられる。適用前に、どの行にどの和訳が入るかのプレビューが出る。貼り付けが多い分は入らず、足りない行は今のままで、割り当てられた行だけが上書きされ、繰り返し行は最初の割り当てを共有し、キャンセルすれば何も変わらない。この曲の手動和訳は編集ページからまとめて削除でき（確認付き）、曲ごとにDocumentsへ保存され、データのバックアップにも含まれる（手動和訳のない古いバックアップも読み込める）。翻訳ボタン、プレイヤーの配置、取得元／タイミングのリセットはそのまま。

## v16.99

- Search result song rows now match the artist and album pages: a favourited song shows the small filled star overlaid in the row's left margin instead of a star button at the right edge, and the right edge carries an ellipsis menu with Play Next, Add to Queue, Add to Favourites / Remove from Favourites, and Share Song. Play Next puts the song right after the current one (moving it there if it is already queued, and starting it if nothing is playing); Add to Queue puts it at the end of the queue (again moving rather than duplicating). Both keep the pre-shuffle order in step, so turning shuffle off does not lose the placement. Song rows on every other screen keep the star button, and album/artist rows in search are unchanged.
- 検索結果の曲行がアーティストページやアルバムページと同じ形になった。お気に入りの曲は右端の星ボタンではなく、行の左マージンに小さい塗り星が表示され、右端には三点リーダーのメニューが付いた。メニューからは「次に再生」「キューに追加」「お気に入りに追加／お気に入りから削除」「曲を共有」ができる。「次に再生」は今の曲の直後に差し込み（既にキューにある曲は重複させず移動し、何も再生していないときはその曲の再生を始める）、「キューに追加」はキューの末尾に入れる（こちらも重複させず移動）。どちらもシャッフル前の順序にも反映されるので、シャッフルを切っても位置が失われない。他の画面の曲行は今まで通り星ボタンで、検索結果のアルバム行・アーティスト行もそのまま。

## v16.98

- The lyric after the interlude dots no longer jerks midway as it comes in. The dots slot used to start collapsing on its own when the finale ended (0.08s before the next line), and then the scroller's exit collapse restarted the same curve from the top when the line took the focus, so the incoming lyric rose, jerked, and rose again. The slot now stays open until the scroller drives the one collapse at the line's start (with a fallback collapse if the follow flip is held while dragging), and the finishing scroll swap lands as the collapse ends instead of after a still pause. The finale contraction's shape, spacing and timing, and the middle dot's fixed position, are unchanged.
- Line breaks no longer strand a short English word on its own row (されど / by / my side 不安 喝采 連帯 in ライラック). The space-break rule now never folds inside an English phrase, so by my side stays whole and the fold lands before or after the phrase; the orphan-row repair also checks middle rows, not just the first and last, and now runs on space-broken rows too. The Gemini line-break prompt and its validation now balance rows by visual width (Latin letters count as half a Japanese character) and keep short English phrases whole, instead of rejecting the natural break for its raw character count and dropping the line to the rule wrapping; the break cache was bumped so cached songs are asked once more under the new rules. Rows still may not start with a particle.
- 間奏3点ドットのあとに歌詞が出てくるとき、途中でガクッとならなくなった。今までは最後の収縮が終わる時点（次の歌詞の0.08秒前）にドットのスロットが自前で潰れ始め、歌詞が来たときにスクローラー側のcollapseが同じカーブを最初からやり直していたため、入ってくる歌詞が上がって、ガクッとなって、また上がっていた。これからはスロットを開いたままにして、歌詞の開始でスクローラーが一度だけcollapseを駆動する（ドラッグ中でフォローが止まっている場合のフォールバックcollapse付き）。最後のスクロール差し替えも、止まった間を置かずcollapseの終わりに合わせた。最後の大きな収縮の形・間隔・タイミングと、真ん中のドットの位置固定はそのまま。
- 短い英単語だけが1行に孤立する改行がなくなった（ライラックの「されど / by / my side 不安 喝采 連帯」）。スペース割りルールは英語のまとまりの中では折らなくなり、by my side は丸ごと1行に残って、折り返しはその前後に入る。孤立行の修理も最初と最後の行だけでなく真ん中の行を見るようになり、スペースで割った行にも通るようになった。Geminiの改行プロンプトと検証も、行のバランスを文字数ではなく見た目の幅で見るようになり（英字は日本語1文字の半分として数える）、短い英語のまとまりを割らない指示を入れた。自然な区切りが文字数の比率で却下されて通常ルールに落ちることがなくなる。改行キャッシュの版も上げたので、キャッシュ済みの曲も新しいルールで一度聞き直す。助詞で始まる行を作らないルールはそのまま。

## v16.97

- The lyrics button's outline no longer stands out as a bright frame inside the pale active disc. The ring is now drawn back at the disc's own opacity (white 0.5, after erasing it from the disc), so it composites to exactly the disc's colour: the glyph keeps the same outer size on and off, but there is no visible frame. Size, position and the other buttons are unchanged.
- 歌詞モードの歌詞ボタンで、外枠が薄い円の中で明るい枠として浮いて見えないようにした。外枠を円から切り抜いたうえで、円そのものと同じ不透明度（白0.5）で描き戻すので、円とまったく同じ色に重なる。オン／オフでアイコンの外側の大きさは同じままで、枠だけが見えなくなる。大きさ・位置・他のボタンはそのまま。
- The connected device's name under the route button now sits centred in the bottom row's padding band, so the spacing above and below the name is equal. The row layout itself does not move.
- 出力先ボタンの下のデバイス名を、下の行の余白の真ん中に置いて、名前の上下の間隔を同じにした。行の配置自体は動かない。

## v16.96

- Artist page scrolling now treats the hero photo the way the user asked: for the first stretch of the scroll the photo moves with the page, then it pins in place while the content keeps scrolling over it, gradually blurring and fading away. The name/logo, play row and everything below scroll as before; only the photo (including artist motion artwork) is pinned, blurred and faded.
- アーティストページのスクロールで、アー写の動きを依頼通りにした。最初の少しの間はアー写もページと一緒に動き、途中からアー写の位置は固定されて、コンテンツだけがその上をスクロールしながら、アー写は段々ぼかされて消えていく。名前／ロゴ・再生ボタンとそれより下は今まで通りスクロールし、固定・ぼかし・フェードがかかるのはアー写（アーティスト用モーションアートワーク含む）だけ。

## v16.95

- Artist pages now play Apple Music's artist motion artwork in the hero when the artist has one. The artist page already fetched the logo, photo and biography from Apple Music but never read the embedded videoArtwork (motionArtistSquare1x1 / Fullscreen16x9 / Wide16x9), so artists such as FRUITS ZIPPER — whose Apple Music page carries all three — showed a still photo. The square variant is preferred, the existing blur/tint dissolve stays on top, and the motion artwork setting (off) is honoured. Artists without motion artwork are unchanged.
- アーティストページのヒーローで、Apple Musicのアーティスト用モーションアートワークを再生するようにした。今まではロゴ・写真・バイオグラフィーだけ取得していて、埋め込まれたvideoArtwork（motionArtistSquare1x1／Fullscreen16x9／Wide16x9）を読んでいなかったため、FRUITS ZIPPERのようにApple Music側に動画があるアーティストでも静止画になっていた。正方形版を優先し、既存のぼかし＋グラデーションの溶け込みはそのまま上に重ね、モーションアートワーク設定（オフ）も尊重する。動画のないアーティストは今まで通り。

## v16.94

- Opening LyricFlow from SideStore no longer shows the "couldn't read this file" data alert. SideStore's Open button launches the app through the sidestore-<bundle-id>:// scheme it embeds when resigning, and the app treated every incoming URL as a backup file to import; only file URLs are treated as backup imports now, and scheme URLs are ignored.
- Credit lines no longer show up as lyrics. Providers write credits in shapes the matcher missed (English "Produced by X" with no colon, combined "作詞・作曲：X", bracketed "【作詞】X", Korean 작사/작곡/편곡, space-separated "作詞 X"), and Musixmatch/PetitLyrics/LRCLIB/YouTube lyrics kept credits that were not in the first few lines. The matcher now covers those shapes, credit lines are dropped wherever they appear for every provider, and the composer's name is still kept for the end-of-lyrics credits line.
- The lyrics button's outline now has the same opacity on and off: the outline's ring is erased from the pale active disc before the white outline is drawn back, so it composites over the background exactly as it does in the off state instead of picking up the disc's white. The lyrics and list buttons are also one weight bolder (medium to semibold, on and off); size, position and the route button are unchanged.
- SideStoreからLyricFlowを開いたときに「このファイルは読み込めませんでした」のデータ警告が出ないようにした。SideStoreのOpenは再署名時に埋め込まれる sidestore-<bundle-id>:// スキームでアプリを起動するが、今までは来たURLを全部バックアップファイルとして読み込もうとしていた。これからはファイルURLだけをバックアップ読み込みとして扱い、スキームURLは無視する。
- クレジット行が歌詞として表示されないようにした。プロバイダのクレジット表記には今までの判定で漏れる形（コロンのない英語の「Produced by X」、合体した「作詞・作曲：X」、括弧付きの「【作詞】X」、韓国語の작사/작곡/편곡、空白区切りの「作詞 X」）があり、Musixmatch／プチリリ／LRCLIB／YouTubeの歌詞では冒頭数行以外にあるクレジットが残っていた。判定をそれらの形まで広げ、どのプロバイダでもクレジット行は場所を問わず落とすようにした。作曲者名は歌詞末尾のクレジット行用に今まで通り拾う。
- 歌詞ボタンの外枠の不透明度をオン／オフで同じにした。オン時は外枠の輪を薄い円から切り抜いてから白い外枠を描き戻すので、円の白を拾って濃く見えず、オフ時と同じく背景の上にそのまま重なる。あわせて歌詞ボタンとリストボタンを一段太くした（mediumからsemibold、オン／オフ両方）。大きさ・位置と真ん中の出力先ボタンはそのまま。

## v16.93

- Sing is now labelled as a beta feature. The Sing row in Settings carries a flask icon and a "beta" badge, and the Sing settings page opens with the same beta notice. The first time Sing is turned on, a popup explains that it is a beta feature (vocals may remain, sound quality may change, simple mode may be used, and the first use downloads a model and takes time to separate) before Sing starts; cancelling does not start Sing and the notice is shown again next time, while accepting shows it only once.
- Singをベータ機能として表示するようにした。設定のSingの行にフラスコのアイコンと「beta」のバッジを付け、Singの設定ページの先頭にも同じベータ表示を出した。初めてSingをオンにするときは、Singが始まる前にベータ機能であること（ボーカルが残ることや音質が変わること、簡易モードになることがあること、初回はモデルのダウンロードと分離に時間がかかること）を説明するポップアップを出す。キャンセルするとSingは始まらず次回も説明が出て、「Singを使う」を押すと次回からは出ない。

## v16.92

- The lyrics button's bubble outline no longer disappears in lyrics mode. The active state cut the filled glyph out of the pale disc, which erased the outline the off state has and made the icon look a different size on/off; the same outline glyph (same 20pt, same colour as the off state) is now drawn back over the cut-out. Disc, position and the other buttons are unchanged.
- 歌詞モードでも歌詞ボタンの吹き出しの外枠が消えないようにした。オン時は塗りのグリフを円から切り抜いていたため、オフ時にある外枠が消えてアイコンの大きさが違って見えていた。オフ時と同じ輪郭グリフ（同じ20pt・同じ色）を切り抜きの上に描き戻した。円・位置・他のボタンはそのまま。

## v16.91

- Reverted the bottom three player buttons' 3pt enlargement from v16.89 at the user's request: lyrics/list/AirPlay back to 20pt, the lyrics active glyph back to 20pt (still exactly the off size), the list active glyph back to 16pt, active discs back to 34pt, AirPods back to 24pt, headphones back to 22pt, Bluetooth glyph back to 26x20. The weaker star glow and the more saturated background from v16.89 stay.
- ユーザーの依頼で、v16.89の下の3ボタンの3pt拡大を戻した。歌詞・リスト・AirPlayは20pt、歌詞のオン時グリフは20pt（オフと同じ大きさのまま）、リストのオン時グリフは16pt、オン時の円は34pt、AirPodsは24pt、ヘッドフォンは22pt、Bluetoothグリフは26x20に戻した。v16.89の星の発光を弱めたのと背景の彩度はそのまま。

## v16.90

- The lyrics button in lyrics mode is no longer bigger than outside it: the active filled glyph is now exactly the same 23pt as the off-state outline glyph (it was 26pt, optically compensated, which the user found too big). The disc, position and other buttons are unchanged.
- 歌詞モードの歌詞ボタンが、歌詞モードでないときより大きくならないようにした。オン時の塗りグリフをオフ時の輪郭グリフと同じ23ptちょうどにした（今までは見た目補正で26ptだったが、大きすぎるとのこと）。円・位置・他のボタンはそのまま。

## v16.89

- Weakened the favourite star's glow (white shadow 0.45/5pt + 0.25/10pt to 0.22/3pt + 0.12/6pt) and made only the bottom three player buttons 3pt larger (lyrics/list/AirPlay 20 to 23pt, lyrics active glyph 23 to 26pt, list active glyph 16 to 19pt, active discs 34 to 37pt, AirPods 24 to 27pt, headphones 22 to 25pt, Bluetooth glyph 26x20 to 29x23). The non-lyrics background is also more saturated and less grey like Apple Music's (saturation boosted before the white lift, which was washing the colour out); lyrics mode is unchanged.
- お気に入りの星の発光を弱めた（白い影 0.45/5pt＋0.25/10pt から 0.22/3pt＋0.12/6pt）。下の3ボタンだけ3pt大きくした（歌詞・リスト・AirPlay 20から23pt、歌詞のオン時グリフ 23から26pt、リストのオン時グリフ 16から19pt、オン時の円 34から37pt、AirPods 24から27pt、ヘッドフォン 22から25pt、Bluetoothグリフ 26x20から29x23）。歌詞モードでないときの背景も、Apple Musicみたいに彩度を上げて灰色っぽさを減らした（白寄りに持ち上げる前に彩度を上げ、白で色が洗い流されないようにした）。歌詞モードはそのまま。

## v16.88

- Reverted all of v16.78's button/seek changes: bottom three buttons back to pre-v16.78 size and weight (lyrics/list/AirPlay 20pt medium, AirPods 24pt, headphones 22pt, Bluetooth glyph 26x20, active discs 34pt, list active glyph 16pt, opacity 0.8; the lyrics active glyph stays 23pt so its filled bubble matches the 20pt outline glyph's visible size on/off), previous/next back to 28pt medium, play/pause back to 52, and the seek/volume bars back to 7pt resting / 14pt held with the 0.95 white fill. The brighter background (v16.78/v16.79) and the star glow (v16.80) stay.
- v16.78のボタン／シークバーの変更を全部戻した。下の3ボタンはv16.78前の大きさと太さに（歌詞・リスト・AirPlay 20pt medium、AirPods 24pt、ヘッドフォン 22pt、Bluetoothグリフ 26x20、オン時の円 34pt、リストのオン時グリフ 16pt、不透明度0.8。歌詞のオン時グリフだけ、塗りの吹き出しが20ptの輪郭グリフとオン／オフで同じ見た目になるよう23ptのまま）。前／次は28pt medium、再生／一時停止は52、シークバーと音量バーは通常7pt／長押し14ptで白の塗り0.95に戻した。明るい背景（v16.78／v16.79）と星の発光（v16.80）はそのまま。

## v16.87

- Updated every GitHub reference from the old username to the new one (`nununununununununununununu`): the in-app update check, the Sing model download URL, the SideStore / AltStore source (`altstore.json`, including developer name, icon, website and download URLs), and the README (which now also links the Releases download and the SideStore source). No behaviour change.
- GitHubの旧ユーザー名への参照を全部新しい名前（`nununununununununununununu`）に更新した。アプリ内のアップデート確認、Singモデルのダウンロード先、SideStore／AltStoreソース（`altstore.json`の開発者名・アイコン・ウェブサイト・ダウンロードURL）、README（ReleasesからのダウンロードとSideStoreソースの案内も追加）。動作の変更はない。

## v16.86

- Sing no longer layers a delayed vocal over the original or sounds hollow/weird. The tap subtracted the separated stem at a guessed offset before its alignment search had locked, so an unverified stem was layered over the mix; now the simple mode covers playback until alignment locks, and the lock itself requires proof that subtracting at that shift actually reduces energy (a bare correlation peak on periodic music can be a pitch-period alias). The correlation score is normalised by the covered frames' own energy and measured over a longer segment, the subtraction gain is capped near 1 (calibration fits up to 1.5 over-subtracted accompaniment leakage), and the stem slew limiter — a nonlinear distortion that left residue on every loud/high vocal sample — is removed.
- Singでボーカルが重なって聞こえたり、音が変になったりする問題を修正。今までは位置合わせが確定する前から推測の位置で分離ステムを引いていたため、ずれたボーカルが元の音に重なっていた。これからは位置合わせが確定するまで簡易モードで再生し、確定の条件も「その位置で引くと実際にエネルギーが減ること」の証明を必須にした（周期的な音楽では相関の山がピッチ周期の別名になることがある）。相関の計算はカバー済みフレーム自身のエネルギーで正規化し、より長い区間で測るようにした。引き算のゲインは1付近で上限を付け（校正の1.5倍までは伴奏の漏れまで引きすぎていた）、ステムのスルーリミッタ（大きな／高いボーカルサンプルごとに残響を残す非線形歪み）は外した。

## v16.85

- Lyrics button icon is now the same visible size on and off, without enlarging the button overall: the filled glyph renders optically smaller than the 24pt outline glyph, so only the glyph inside the disc is set to 28pt. The 40pt disc, 44pt button frame, position and other buttons are unchanged.
- 歌詞ボタンのアイコンを、ボタン全体は大きくせずにオン／オフで同じ見た目の大きさにした。塗りのグリフは24ptの輪郭グリフより小さく見えるため、円の中のグリフだけ28ptに調整。40ptの円、44ptのボタン枠、位置、他のボタンはそのまま。

## v16.84

- Reverted the v16.83 lyrics-icon glyph enlargement at the user's request: the active glyph is back to 24pt semibold, with the 40pt disc unchanged.
- ユーザーの依頼でv16.83の歌詞アイコン拡大を取り消し、オン時のグリフを24pt semiboldに戻した。40ptの円はそのまま。

## v16.83

- The lyrics icon itself no longer looks smaller in lyrics mode: the filled glyph renders optically smaller than the outline glyph at the same 24pt (about 17pt wide vs 23pt in the device screenshot), so the active glyph is now 31pt to match the off state visually. The 40pt disc, position and other buttons are unchanged.
- 歌詞モードで歌詞アイコン自体が小さく見えるのを修正。塗りのグリフは同じ24ptでも輪郭のグリフより小さく描かれる（実機スクリーンショットで幅約17pt対23pt）ため、オン時のグリフを31ptにしてオフ時と見た目の大きさを合わせた。40ptの円・位置・他のボタンはそのまま。

## v16.82

- The lyrics button no longer shrinks in lyrics mode: its active glyph was 19pt inside a 34pt disc while the off state is 24pt, so turning lyrics on visibly made it smaller. The active glyph is now the same 24pt semibold as the off state, with the disc grown to 40pt to keep a rim around it. Position and the other bottom buttons are unchanged.
- 歌詞モードにすると歌詞ボタンが小さくなるのを修正。オン時は34ptの円の中に19ptのグリフで、オフ時の24ptより目に見えて小さくなっていた。オン時のグリフもオフ時と同じ24pt semiboldにし、円は縁が残るよう40ptに大きくした。位置と他の下のボタンはそのまま。

## v16.81

- EQ custom presets no longer vanish after an update, and EQ changes apply immediately. Presets saved by older builds could lack newer fields, which made the whole preset list fail to decode (and saving a new preset then overwrote the old ones); decoding is now tolerant per-field, presets are stored in both UserDefaults (flushed on save) and an atomically-written Application Support file, and load merges/heals both copies. The audio tap re-read EQ settings only every 256 buffers (seconds of delay); a defaults-change observer now refreshes a shared snapshot and the tap applies it on the next buffer.
- イコライザのカスタムプリセットがアップデートで消える問題と、EQの反映が遅い問題を修正。古い版で保存したプリセットには新しい項目が無く、プリセット一覧全体の読み込みに失敗していた（その状態で新しいプリセットを保存すると古いものが上書きで消えていた）。項目ごとに欠けても読めるようにし、保存先はUserDefaults（保存時に即時書き込み）とApplication Support内のファイル（アトミック書き込み）の両方にして、読み込み時に両方を統合・修復するようにした。EQ設定は今まで256バッファごとにしか読み直しておらず数秒遅れていたが、設定変更の通知で即座に共有スナップショットを更新し、次のバッファから反映されるようにした。

## v16.80

- The favourite star in the player now glows very slightly like Apple Music's, via a soft white shadow; size, position and the lyrics-header star are unchanged.
- プレイヤーのお気に入りの星が、Apple Musicみたいにほんの少し発光するようにした（柔らかい白い影）。大きさ・位置と、歌詞ヘッダーの星はそのまま。

## v16.79

- Brighter player background like Apple Music: outside lyrics mode the background gradient now lifts the cover colour toward a bright pastel when the cover is already light (the lilac side-by-side), with the black wash/overlay nearly removed; dark covers get only a small lift so they stay dark, and lyrics mode is unchanged.
- プレイヤーの背景をApple Musicみたいに明るくした。歌詞モードでないとき、ジャケ写が明るい場合は背景色を明るいパステル寄りに持ち上げ（ライラックの並べ比べ）、黒の被せはほぼ無くした。暗いジャケ写は少しだけ持ち上げて暗いままにし、歌詞モードはそのまま。

## v16.78

- Player matched closer to Apple Music from the side-by-side: the bottom three buttons (lyrics, route/AirPlay, list) are larger and semibold (24pt, active glyph 19pt; AirPods/headphones/Bluetooth route glyphs scaled to match), previous/next grew from 28pt medium to 34pt semibold and play/pause from 52 to 56, the seek and volume bars rest thinner (7 to 4.5pt, 12pt while held) with a softer white fill, and the non-lyrics background is brighter (lighter gradient stops, much weaker black wash/overlay) so the artwork shadow and artist name no longer sink into a dark background. Lyrics-mode background darkness is unchanged.
- 本家との並べ比べに合わせてプレイヤーを寄せた。下の3ボタン（歌詞・出力先／AirPlay・リスト）を大きく太くし（24pt semibold、オン時のグリフ19pt、AirPods／ヘッドフォン／Bluetoothの出力先グリフも合わせて拡大）、前／次は28pt mediumから34pt semibold、再生／一時停止は52から56に。シークバーと音量バーは通常時を細くし（7から4.5pt、長押し時は12pt）、白の塗りも柔らかくした。歌詞モードでないときの背景は明るくして（グラデーションを明るく、黒の被せを大幅に弱めた）、ジャケ写の影とアーティスト名が暗い背景に沈まないようにした。歌詞モードの背景の暗さはそのまま。

## v16.77

- Fixed lyric lines folding at every space even when the whole line fits on one row (Yes! 東京 showed ようこそ / ここは / yes 東京 in three rows and おのおの / のスタイルで with the particle stranded at a row start), which also made the Gemini line breaks look ignored. A line that fits now stays one row, space-break rows go through the particle repair, and Gemini is now asked about lines of 11+ characters instead of 14+ (11-13 character lines already wrap at the default size and were never sent; the break cache is v3 so cached songs are asked once more). The title/artist marquee edge fade now scales with its viewport instead of a fixed 30pt at both ends, which ate over a third of the lyrics header's narrow title slot and made a long artist name look clipped into the star/menu.
- 歌詞が1行に収まるのに空白のたびに折り返していたのを修正（Yes! 東京で「ようこそ / ここは / yes 東京」と3行になったり、「おのおの / のスタイルで」と助詞が行頭に残ったりしていた）。Geminiの改行が効いていないように見えたのもこれが原因。収まる行は1行のままにし、空白で折り返した行にも助詞の修復を通すようにした。Geminiに聞く対象も14文字以上から11文字以上に広げた（11〜13文字の行は標準サイズでも折り返すのに今まで送られていなかった。キャッシュはv3にして、保存済みの曲も一度だけ聞き直す）。曲名／アーティスト名のマーキーの端フェードは固定30ptではなく表示幅に比例させた。歌詞ヘッダーの狭い欄では両端で3分の1以上が消えて、長いアーティスト名が星やメニューに重なって切れているように見えていた。

## v16.76

- Update check and SideStore/AltStore source: on launch the app checks the latest GitHub Release and shows a popup when a newer version is available (open the release page, remind later, or skip that version). Added `altstore.json`, a SideStore/AltStore source, so the app can be installed and updated from SideStore; the release workflow keeps the source version, date, size and notes in sync automatically.
- アップデート確認とSideStore／AltStoreソースを追加。起動時にGitHub Releasesの最新版を確認し、新しいバージョンがあるときはポップアップを表示します（リリースページを開く／あとで／このバージョンをスキップ）。`altstore.json` を追加したので、SideStoreからインストールとアップデートができます。リリース用ワークフローがソースのバージョン・日付・サイズ・変更内容を自動で同期します。

## v16.75

- Mac lyrics side panel: the lyrics button in the Mac bottom playback bar now slides in a monochrome lyrics panel at the right edge (Apple Music style) instead of opening the full player. White background in light mode, matching dark background in dark mode, primary text with dimmed non-current lines, synced highlighting with auto-scroll, tap a line to seek, plain lyrics supported, close button in the panel header. iPhone/iPad unchanged.
- Macの歌詞サイドパネル。下の再生バーの歌詞ボタンを押すと、全画面プレイヤーが開くのではなく、Apple Musicみたいに右端にモノクロの歌詞パネルが出るようにした。ライトモードでは白背景、ダークモードでは合わせた暗い背景で、現在の行だけ濃く他は薄く表示し、自動スクロールする。行をタップするとその位置へシークでき、同期していない歌詞にも対応。閉じるボタンはパネル上部。iPhone／iPadは変えていない。

## v16.74

- Mac UI scale and playback controls: the Mac sidebar layout now has a full-width playback bar (larger artwork/title, previous/play/next, seek bar with elapsed/remaining time, shuffle, repeat, volume, and the standalone mini-player button) instead of the small iPhone mini player with only pause/next at the far right; it stays visible with controls disabled when nothing is loaded. The sidebar is wider with larger text/icons, and the detail page uses a larger Dynamic Type size so text is not tiny in a wide Mac window. iPhone/iPad layout is unchanged.
- MacのUIの大きさと再生コントロールを修正。Macのサイドバー表示では、小さくて一時停止／次だけが右端にあるiPhone用ミニプレイヤーの代わりに、幅いっぱいの再生バー（大きめのジャケ写／曲名、前／再生／次、経過／残り時間付きシークバー、シャッフル、リピート、音量、独立ミニプレイヤーのボタン）を表示するようにした。曲が読み込まれていないときもバーは表示され、コントロールは無効になる。サイドバーは幅と文字／アイコンを大きくし、本文はDynamic Typeを1段大きくして、広いMacウィンドウで文字が小さくならないようにした。iPhone／iPadの見た目は変えていない。

## v16.73

- Fixed the favourite star and ellipsis being untappable in lyrics mode: the header artwork's hit area spanned the whole region width (its `contentShape` and tap/drag gestures sat after the full-width frame that positions it), so as an overlay above the lyrics header it swallowed taps meant for the star and the menu. Hit testing is now scoped to the artwork square itself; tapping the small artwork still returns to the regular player, and layout is unchanged.
- 歌詞モードでお気に入りの星と三点リーダーが押せなかったのを修正。ヘッダーのジャケ写の当たり判定が領域の全幅に広がっていて（位置決め用の全幅フレームの後に`contentShape`とタップ／ドラッグがあった）、歌詞ヘッダーの上に重なって星とメニューへのタップを奪っていた。当たり判定はジャケ写の四角だけに絞った。小さいジャケ写をタップして通常プレイヤーに戻る動作とレイアウトはそのまま。

## v16.72

- Fixed the Mac Catalyst build failing on the standalone mini player: SwiftUI's auxiliary `Window` scene is unavailable in the iOS SDK even for Catalyst targets. The mini player is now a plain second `UIWindow` in the current scene (each UIWindow is its own window on Mac Catalyst), kept alive and re-focused on repeat taps. No `Window` scene remains, so iOS and Catalyst both build.
- 独立ミニプレイヤーでMac Catalystビルドが失敗していたのを修正。SwiftUIの補助`Window`シーンはCatalyst向けでもiOS SDKでは使えないため、ミニプレイヤーは現在のシーン内の通常の2つ目の`UIWindow`にした（Mac CatalystではUIWindowごとに別ウィンドウになる）。ウィンドウは保持して再タップ時は前面に出し、`Window`シーンは残っていないのでiOSもCatalystもビルドできる。

## v16.71

- macOS 26-style floating rounded UI on macOS 15 too: system Liquid Glass is not available there, so the Mac sidebar layout now draws the sidebar, the detail page and the mini player as separate rounded panels (26pt continuous corners) inset from the window edges, with material, a hairline border and shadow as the glass fallback. The standalone mini player window gets the same floating rounded panel and rounder artwork. The window's own corners remain the system's, and iPhone/iPad layout is unchanged.
- macOS 15でもmacOS 26風の浮いた角丸UIに。システムのLiquid Glassは使えないため、Macのサイドバー表示ではサイドバー・本文・ミニプレイヤーをウィンドウ端から離した独立した角丸パネル（26ptの連続角丸）にし、マテリアル＋細い縁＋影でガラスの代替にした。独立ミニプレイヤーのウィンドウも同じ浮いた角丸パネルにし、ジャケ写の角も丸くした。ウィンドウ自体の角はシステムのままで、iPhone／iPadの見た目は変えていない。

## v16.70

- Fixed the iOS build failing on the standalone mini player: the auxiliary `Window` scene does not exist on iOS, so it is now compiled in only for Mac Catalyst (`#if targetEnvironment(macCatalyst)` in LyricFlowApp). The mini-player window buttons likewise only appear in the Catalyst build, instead of showing on iPad / Designed for iPad on Mac where there is no such window to open.
- 独立ミニプレイヤーでiOSビルドが失敗していたのを修正。補助的な`Window`シーンはiOSに存在しないため、Mac Catalystのときだけコンパイルするようにした（LyricFlowAppの`#if targetEnvironment(macCatalyst)`）。ミニプレイヤーを開くボタンもCatalyst版でのみ表示し、開く先のウィンドウがないiPad／Designed for iPad（Mac）では出さないようにした。

## v16.69

- Mac build is explicitly universal: Mac Catalyst architectures are pinned to arm64 + x86_64, so Intel Macs are supported as well as Apple Silicon. (The v16.67 Mac zip was already a fat arm64+x86_64 binary; this pins it so a future settings change cannot silently drop Intel.)
- Macビルドを明示的にユニバーサル化。Mac Catalystのアーキテクチャをarm64＋x86_64に固定し、Apple SiliconだけでなくIntel Macでも動くようにした（v16.67のMac版も既にarm64＋x86_64のfatバイナリだったが、今後の設定変更でIntelが silently 落ちないよう固定）。

## v16.68

- Standalone mini player window, like Apple Music on Mac: on Mac it opens from the sidebar (ミニプレイヤー) or the mini player's window button, and on iPad from the mini player's window button. It is a separate small window with large artwork, title/artist, seek bar with remaining time, previous/play/next, and volume, sharing the same playback.
- Apple MusicのMac版のような独立したミニプレイヤーを追加。Macではサイドバーの「ミニプレイヤー」かミニプレイヤーのウィンドウボタンから、iPadではミニプレイヤーのウィンドウボタンから別ウィンドウで開く。大きいジャケ写、曲名／アーティスト、残り時間付きシークバー、前／再生／次、音量を備え、再生は本体と共通。

## v16.67

- The Dolby Atmos label under the seek bar is hidden while Sing is on (vocal level below 100%), and returns when Sing is turned off. The "Sing" label stays centred while the Dolby label is hidden.
- Singがオンの間（ボーカル音量が100%未満）は、シークバー下のDolby Atmosロゴを表示しないようにした。Singをオフにすると戻る。Dolbyロゴが消えている間も「Sing」表示は中央のまま。

## v16.66

- Sing never actually switched to AI: separation finished but the status stayed on simple mode and the vocal stayed. Two root causes. (1) The tap trust check demanded >3% total-energy reduction on every tiny buffer and decayed fast, so any instrumental/quiet passage collapsed trust in 3 buffers and AI never returned; it now only judges buffers where the stem is loud, any real residual drop counts, and trust moves over seconds. (2) Stem alignment: calibration aligned the stem to the decoded file, but the playback timeline differs (AAC priming/edit-list trim, decode resampler delay), so reading at tap time could be tens of ms off and subtraction cancelled nothing; the tap now cross-correlates stem against its own audio over +-50 ms and locks the offset, re-searching if it stops cancelling. Calibration publish threshold lowered to corr 0.15 (residual-energy proof already required). Status no longer flickers AI during separation: tap mode requires audible subtraction (coverage, blend, lowered level, non-silent stem), mode changes are debounced, and while separating the title stays "AI分離中" (with whether the playhead is AI). Mac Catalyst build fix: UnsafeMutableAudioBufferListPointer is not in scope there, the buffer list is now walked manually.
- Singが一生AIにならなかった問題（分離は終わっているのに簡易モード表示のままでボーカルも残る）を根本から修正。原因は2つ。(1) タップの信頼度チェックが小さいバッファごとに総エネルギー3%超の減少を要求し速く減衰していたため、伴奏だけ・ボーカルの小さい所で3バッファで信頼度が崩れてAIに戻らなかった。ステムが実際に大きい（ボーカルがある）バッファだけを判定し、少しでも残差が減れば良しとし、信頼度は秒単位で動くようにした。(2) ステムの位置合わせ。校正はデコードしたファイルに合わせていたが、再生側の時間軸はAACのプライミング／編集リストの切り取りやデコードのリサンプラ遅延で数十msずれ得るため、タップ時刻で読むと引き算が打ち消せなかった。タップが自分の音声とステムを±50msで相関を取り、合うオフセットを固定する（合わなくなったら探し直す）。校正の公開条件は相関0.15に緩めた（残差エネルギーの減少証明は従来どおり必須）。分離中に表示がAIとチラつく問題も修正。タップのモード判定は実際に聞こえる引き算（カバー率・ブレンド・下げた音量・無音でないステム）を必須にし、モード変更はデバウンスし、分離中はタイトルを「AI分離中」のままにした（再生位置がAIかどうかは併記）。Mac Catalystビルド修正として、使えないUnsafeMutableAudioBufferListPointerをやめてバッファリストを手で辿るようにした。

## v16.65

- Fixed the Mac Catalyst build failing on Float16 being unavailable in SingEngine (pack/unpack signatures): the MLMultiArray fp16 storage is now handled as raw UInt16 bit patterns with manual float conversion, so Sing separation works the same on iOS and Mac Catalyst.
- Mac CatalystビルドがSingEngineのFloat16使用不可（pack/unpackの引数）で失敗していたのを修正。MLMultiArrayのfp16領域をUInt16のビットパターンとして手動変換で扱うようにし、Sing分離はiOSでもMac Catalystでも同じに動く。

## v16.64

- Mac Catalyst build still failed on TranslationSession availability: macOS 15 availability does not cover the macCatalyst platform, where TranslationSession requires Mac Catalyst 26. Translation availability is now iOS 18 / macCatalyst 26, so Catalyst builds (translation simply unavailable on older Mac Catalyst) and iOS 18+ translation is unchanged.
- Mac CatalystビルドがまだTranslationSession可用性で失敗していた。macOS 15の可用性はmacCatalystプラットフォームには効かず、CatalystではTranslationSessionにMac Catalyst 26が必要。翻訳の可用性をiOS 18／macCatalyst 26にし、Catalystでビルドできるようにした（古いMac Catalystでは翻訳が使えないだけ）。iOS 18以降の翻訳はそのまま。

## v16.63

- Fixed the Mac Catalyst build failing on TranslationSession availability in LyricsView (lines 70 and 2571): translation availability now also requires macOS 15, matching the Translation framework, so the macOS app builds while iOS 18+ translation is unchanged.
- Mac CatalystビルドがLyricsViewのTranslationSession可用性（70行目・2571行目）で失敗していたのを修正。翻訳の可用性にmacOS 15も追加し、Translationフレームワークに合わせた。iOS 18以降の翻訳はそのまま。

## v16.62

- Mac support. The target now enables Mac Catalyst and Designed for iPad on Mac (Apple Silicon), keeping the same bundle identifier, so the app can run on a Mac as well as iPhone/iPad. In a wide landscape Mac window the bottom tab bar becomes a left sidebar (ホーム / 新着 / ラジオ / ライブラリ / 検索) with the selected page on the right and the mini player along the bottom; narrowing the window or rotating back returns to the tab bar. iPhone and iPad layout is unchanged.
- Mac対応。Mac CatalystとDesigned for iPad（Apple Silicon Mac）を有効にし、bundle IDは同じままMacでも動くようにした。Macの横長の広いウィンドウでは下のタブバーの代わりに左サイドバー（ホーム／新着／ラジオ／ライブラリ／検索）を出し、右に選択中のページ、下にミニプレイヤーを置く。ウィンドウを狭くするとタブバーに戻る。iPhone／iPadの見た目は変えていない。

## v16.61

- Sing still left the main vocal layered over the original with crackle/reverb colouring (2026-12-19 screen recording, クリスマスソング: mid far above side and the vocal band dominant with Sing on). Three causes fixed. (1) Separation priority was set only at install/seek and install passed the previous track's position, so chunks separated around a stale spot while the playhead sat in uncovered audio; priority now follows the playhead and the chunk containing the playhead separates first. (2) The tap subtracted the published stem blindly: a stem read at the wrong position or a near-silent stem left the vocal fully audible while the status claimed AI. The tap now measures each buffer — subtracting a real vocal stem reduces buffer energy, a misaligned one raises it — and when it does not reduce, trust decays and the audible simple mode covers instead. (3) Crackle: the realtime tap blocked on the stem lock held by the utility-priority writer (priority inversion while separation runs); it now try-locks and crossfades to simple mode on contention, chunk writes use smaller slices, and the stem is slew-limited so chunk-seam steps cannot click. Old stem caches (stem6 and earlier) are dropped.
- Singをオンにしてもメインボーカルが原音に重なったまま残り、プツプツ／残響っぽくなる問題（2026-12-19の画面録画、クリスマスソング。Singオンでも中域がサイドよりずっと大きくボーカル帯域が支配的だった）を直した。原因は3つ。(1) 分離の優先位置が曲の設置時とシーク時しか更新されず、しかも設置時には前の曲の再生位置を渡していたため、再生位置が未分離のまま別の場所を分離していた。優先位置は再生位置に追従し、再生位置を含むチャンクを最初に分離する。(2) 再生タップは公開されたステムを無条件に引いていたため、位置のずれたステムやほぼ無音のステムではボーカルがそのまま聞こえるのにAI動作中と表示されていた。タップがバッファごとに実測し、本物のボーカルステムを引けばエネルギーが減り、ずれたステムを引けば増えることを使って、減らないときは信頼度を下げて聞こえる簡易モードに切り替える。(3) プツプツ音。リアルタイムのタップが低優先度の書き込み側のロックで止まっていた（分離中に起きる優先度逆転）ため、ロックが取れないときは止まらず簡易モードへクロスフェードし、チャンク書き込みのスライスを小さくし、ステムの急な段差を制限して継ぎ目がクリックにならないようにした。古いステムキャッシュ（stem6以前）は破棄する。

## v16.60

- Sing switch-on crackle and the reverb-like vocal-only stem layered over the original, fixed at the sources. The chunk-overlap blend crossfaded two chunk estimates across the whole 65536-sample overlap (1.5 s), summing phase-differing estimates into a smeared stem subtraction could not cancel; the seam is now an ~8192-sample crossfade at the overlap centre, and old stem caches (stem5 and earlier, with gains up to 4x) are dropped. Calibration lag search is ±1024 (the stem is derived from the same decode and STFT/iSTFT is sample-aligned, so a wide search only found pitch-period misalignments that layer a delayed vocal), gain is clamped to 0.5...1.5 instead of 0.25...4 (an over-fitted gain subtracted an inverted vocal over the original), publishing requires correlation ≥ 0.25 and a real residual-energy drop, and the search itself is ~16x cheaper (it ran ~0.5 GMAC right at switch-on). The tap now smooths the vocal level per sample (~30 ms; raw 16 ms UI steps were zipper crackle), crossfades AI/simple per sample (~15 ms; the hard switch at the separation frontier and stem publish clicked), attenuates the side vocal band in simple mode too (leaving it untouched kept the vocal's stereo reverb at full level over the removed dry vocal), reads the stem into reusable scratch buffers instead of allocating three arrays per audio buffer inside the lock, records diagnostics at most every 16 buffers, and the EQ state is flat instead of copy-on-write nested arrays per sample. Chunk writing yields periodically so it cannot starve the audio thread of the stem lock, STFT packing materialises the chunk context once instead of an Int-modulo reflection per frame sample (~1M divisions per channel per chunk), and the vocal-level save is debounced instead of a UserDefaults write per animation step. Artwork that failed once stayed a grey placeholder forever (plain AsyncImage never retries); player/mini-player/row artwork now retries with backoff. The error-log sheet and "コピーしました" toast were attached to the settings root, covered by the pushed log page and competing with the root's other sheets, so they often never showed; both now live on the log page itself.
- Singをオンにしたときのバリバリ音と、原音の上にボーカルだけのステムが残響っぽく重なる問題を根本から直した。チャンクの重なり部分を65536サンプル（1.5秒）全体でクロスフェードしていたため、位相の違う2つの推定が長く足し合わさってステムがぼやけ、引き算で打ち消せなくなっていた。継ぎ目は重なりの中央で約8192サンプルのクロスフェードにし、古いステムキャッシュ（stem5以前、gain最大4倍）は破棄する。校正のlag探索は±1024にした（ステムは同じデコードから作られSTFT/iSTFTはサンプル単位で合っているので、広い探索はピッチ周期ぶんずれた位置合わせを見つけて遅れたボーカルを重ねるだけだった）。gainは0.25〜4から0.5〜1.5に制限した（大きすぎるgainは逆相のボーカルを原音に重ねていた）。公開には相関0.25以上と残差エネルギーの実質的な減少を必須にし、探索自体の計算量も約16分の1にした（オン直後に約0.5 GMAC走っていた）。再生タップはボーカル音量をサンプル単位で滑らかにし（約30ms。16msごとのUIステップそのままはジッパーノイズだった）、AI／簡易モードの切り替えもサンプル単位でクロスフェードし（約15ms。分離境界とステム公開時の硬い切り替えがクリック音になっていた）、簡易モードではサイドのボーカル帯域も下げるようにした（そのままだと乾いたボーカルだけ消えてステレオのリバーブがフル音量で残っていた）。ステム読み取りはロック内でバッファごとに3つ配列を確保するのをやめて再利用バッファにし、診断記録は最大16バッファに1回にし、EQ状態はサンプルごとにコピーされる入れ子配列から平坦な配列にした。チャンク書き込みは定期的に譲って音声スレッドをステムのロックで待たせないようにし、STFTのパックはフレームのサンプルごとに剰余の反射計算をする（1チャンク1chあたり約100万回の割り算）のをやめて文脈を一度だけ作るようにし、ボーカル音量の保存はアニメーションのステップごとのUserDefaults書き込みからデバウンスに変えた。一度失敗したジャケ写が灰色のまま二度と読み込まれなかった問題（素のAsyncImageは再試行しない）も直し、プレイヤー／ミニプレイヤー／曲行のジャケ写は間隔を空けて再試行する。エラーログのシートと「コピーしました」トーストは設定トップに付いていて、pushされたログ画面に隠れ、トップの他のシートとも競合して出ないことが多かったため、どちらもログ画面自体に移した。

## v16.59

- External review of the Sing pipeline applied. Model output semantics were verified against UVR model data: Inst_HQ_4's primary stem is the instrumental (compensation 1.019, previously missing) and KARA_2's output is everything except the lead vocal (instrumental + harmony, compensation 1.065), so mix - compensate * output is the right derivation for both; the other models output the vocal directly. Every AVPlayerItem install is now a new Sing generation that drops the stem/gain/diagnostics even when the videoId is unchanged (download-fallback reinstall, repeat, stream retry), the old item's audioMix is detached before the new item is installed, each tap gets its own state box carrying its item generation, and the tap only subtracts a stem+gain snapshot published atomically for its own generation — a stale tap or stem can no longer process the new item's audio or overwrite its status. The stem is no longer published before calibration; stem+gain publish atomically once calibration (correlation + residual-energy check) passes. Pre-calibration held chunks are capped at 2 (extra chunks are deferred and re-separated after calibration instead of held beside the mix and stem), KARA_2 separation is capped at 8-minute tracks, and calibration failure drops held chunks immediately. The tap's stem read now waits briefly for the writer's 1024-sample slice instead of try-locking, so lock contention no longer flips whole buffers between AI subtraction and the simple mode.
- ボーカル除去処理の外部レビューを反映した。モデル出力の意味をUVRのモデルデータで確認した。Inst_HQ_4の主出力は伴奏（補正1.019、今まで抜けていた）、KARA_2の出力はリードボーカル以外全部（伴奏＋ハモリ、補正1.065）で、どちらも原曲−補正×出力が正しい導出だった。他のモデルはボーカル自体を出力する。AVPlayerItemを入れるたびに新しいSing世代として、videoIdが同じでも（ダウンロード代替への入れ直し、リピート、ストリーム再試行）ステム／gain／診断を破棄するようにし、新しいアイテムを入れる前に旧アイテムのaudioMixを外し、タップごとに世代を持つ専用の状態ボックスを作り、タップは自分の世代用にアトミックに公開されたステム＋gainだけを引くようにした。古いタップ／ステムが新しい曲の音を処理したり状態表示を上書きしたりしなくなった。ステムは校正前に公開せず、校正（相関＋残差エネルギーの確認）が通ってからステム＋gainをまとめて公開する。校正前に保留するチャンクは最大2つに制限し（余分は保留せず校正後に分離し直す）、KARA_2の分離は8分までの曲に制限し、校正失敗時は保留分を即破棄する。タップのステム読み取りはtryロックをやめて書き込みの1024サンプルスライスを短く待つようにし、ロック競合でバッファごとにAI引き算と簡易モードが切り替わらなくなった。

## v16.58

- Artist page logo gap fixed for real, and the block below the logo moved down substantially more. The v16.50 change added the 22 pt downward move into the logo-to-play spacing, so the gap under the artist logo actually widened from 18 pt to 34 pt instead of shrinking. The spacing is now 12 pt (two thirds of the old 18, as requested), and the whole block — logo, play row, pinned card and everything below — sits 52 pt lower than the original (the requested 22 plus a further 30): the play row hangs 70 pt below the hero and the pinned card still sits ~21 pt below the play button.
- アーティストページのロゴ下の間隔を本当に直し、ロゴより下の塊をさらに大きく下げた。v16.50では22pt下げる分をロゴと再生ボタンの間隔に足してしまったため、間隔は18ptから34ptへ逆に広がっていた。間隔は12pt（元の18ptの3分の2、指定どおり）にし、塊全体（ロゴ・再生ボタン・ピン留めカード・その下全部）を元の位置から52pt下（指定の22pt＋さらに30pt）にした。再生ボタンはヒーロー下70pt、ピン留めカードは再生ボタン下約21ptのまま。

## v16.57

- Separation also ran on the main actor (the work task inherited it), so decode, STFT, synchronous CoreML prediction and calibration blocked the main thread per chunk — opening lyrics or tapping Sing on froze/killed the app. Separation now runs detached at utility priority with a thread-safe attempt token, per-chunk autoreleasepool, and shared-stem publish/clear guarded so a late attempt cannot clobber a newer working stem. The main vocal could also stay layered after separation: a calibration lag pinned at the ±4096 search boundary is now rejected as no alignment, gain is refined over the whole chunk instead of one loud segment (which under-subtracted elsewhere), subtraction must measurably reduce energy or it fails into simple mode, and lag/gain/correlation/residual ratio are logged. The audio tap retains its state box with a balancing finalize, resets DSP state per item, and EQ/spatial/level only process the frames actually provided in both planar and interleaved layouts.
- 分離がメインアクターで動いていた（作業タスクが引き継いでいた）ため、デコード・STFT・同期CoreML推論・校正がチャンクごとにメインスレッドを止め、歌詞を開く／Singをオンにすると固まる／落ちる形だった。分離はutility優先度のデタッチドタスクで動かし、スレッドセーフな試行トークン、チャンクごとのautoreleasepool、共有ステムの公開／消去は自分のステムのときだけにして、遅れて終わった試行が新しい動作中のステムを潰さないようにした。分離後もメインボーカルが重なって残る問題も対策した。校正のlagが±4096の探索端に張り付いたら位置合わせ失敗として棄却し、gainは一番大きい区間ではなくチャンク全体で求め直す（他所で引き算不足になっていた）、引き算で実際にエネルギーが減らなければ簡易モードに落とし、lag／gain／相関／残差比をログに出す。再生タップは状態ボックスを保持してfinalizeで解放し、曲ごとにDSP状態をリセットし、EQ／空間／レベルは平面・インターリーブ両形式で実際に渡されたフレームだけを処理する。
- Magic still crashed, Sing on crashed immediately (KARA_2 calibration-fail simple mode, battery 8%), and the status could claim failure/simple mode while the model was actually working. Root causes found in the log (corr 0.0, lag -4096, gain 0.25 repeated; stem cache 44100 vs 11602880 discarded; Voc_FT load failure): the Sing decode signalled end-of-stream to the converter after the first chunk, so every song decoded to exactly one second — calibration correlated a reflected 1-second loop against silence, the 1-second stem was cached and discarded next play, and separation never got past the first second. Decode now streams the whole file and rejects truncated results; old stem caches are invalidated (stem5). A corrupt compiled model (Voc_FT) failed every load forever — it is now deleted and re-downloaded, the model loads before decoding so a failure holds no mix, and low-power mode keeps inference off the GPU. Failure retry storms are stopped (drag/animation/seek steps after a failure no longer each restart decode+load+calibration; explicit on/model/track changes still retry), loud-but-uncorrelated stems fail fast instead of burning 13 chunks beside the lyrics render, and non-finite separation output fails into simple mode. Status is truthful now: work shows as separating/downloading immediately instead of leaving the previous failure text up while queued/decoding, stale attempts cannot overwrite a newer attempt, and if the tap recently subtracted the stem the display says AI is working, never failure. Memory: stem coverage is a bitset (~10 MB saved on Magic), stem-cache loading streams and validates length before allocating instead of reading ~46 MB beside the stem, and cache saving no longer holds the tap lock for the whole file write. The audio tap caches its EQ chain instead of reading UserDefaults and rebuilding arrays on every realtime buffer. Lyrics crash paths: Gemini line-break offsets are range-checked before slicing (an out-of-range offset from the model or its disk cache trapped right after lyrics opened, every time for that song), duplicate line indices no longer trap, an empty synced-lyrics flow no longer crashes on open, translation results publish once instead of re-rendering the whole list per line, and a no-op background state write at audio-level rate was removed.
- Magicがまだ落ち、Singオンで即落ちし（KARA_2校正失敗で簡易モード、電池8%）、モデルが実際に動いているのに失敗／簡易モードと表示されることがあった問題を修正。ログ（corr 0.0・lag -4096・gain 0.25の繰り返し、ステムキャッシュ44100対11602880で破棄、Voc_FT読み込み失敗）から根本原因が分かった。Singのデコードが最初のチャンクでコンバータに終了を通知していたため、どの曲もちょうど1秒しかデコードできていなかった。校正は1秒の反射ループと無音を相関させ、1秒ステムがキャッシュされて次回破棄され、分離は最初の1秒から先へ進めなかった。デコードは曲全体をストリームし、途中で切れた結果は棄却する。古いステムキャッシュは無効化した（stem5）。壊れたコンパイル済みモデル（Voc_FT）は毎回読み込みに失敗し続けたため、削除して再取得するようにし、モデルはデコード前に読み込む（失敗時に曲全体を保持しない）、低電力モードではGPUを使わない。失敗後の再試行の嵐を止めた（失敗後のドラッグ／アニメーション／シークの各ステップがデコード＋読み込み＋校正を再開しない。明示的なオン／モデル／曲の変更では即再試行する）。音量があるのに相関しないステムは13チャンク待たず早めに簡易モードへ落とし、非有限の分離結果も簡易モードにする。表示も正直にした。作業開始時点で分離中／ダウンロード中と出し、順番待ち／デコード中に前の失敗文を残さない。古い試行が新しい試行の表示を上書きしない。タップが実際にステムを引いていれば失敗ではなくAI動作中と出す。メモリ面では、ステムのカバー情報をビットセットにしてMagicで約10MB削減し、ステムキャッシュは長さを先に検証してから細切れに読み込む（約46MBをステムの横に丸ごと読まない）、キャッシュ保存でタップのロックをファイル全体の書き込み中保持しない。再生タップはEQをキャッシュし、リアルタイムバッファごとにUserDefaults読みと配列再構築をしない。歌詞のクラッシュ経路も修正。Gemini改行位置は切る前に範囲確認する（モデルやそのディスクキャッシュの範囲外位置が、歌詞を開いた直後にその曲だけ毎回落としていた）、行indexの重複で落ちない、同期歌詞が空でも開いたときに落ちない、翻訳結果は行ごとに全体を再描画せず一度だけ反映し、音量レートで背景を無効化していた無意味な状態書き込みを消した。

## v16.56

- Checked whether Sing's AI separation and the simple mode could stack on the same audio. In v16.55 they never applied to the same buffer (a buffer was either AI-subtracted or simple-mode), but the switch was whole-buffer with a 90% coverage threshold: an "AI" buffer could leave up to 10% of its frames untreated, a buffer below the threshold discarded its covered frames, and buffers at the separation frontier flipped between modes. The stem read now returns an exact per-frame coverage mask and the tap applies exactly one treatment per frame — AI subtraction on covered frames, simple mode only on uncovered frames — so no sample gets both and none gets neither. The simple mode's lowpass state now tracks the original signal on every frame (state only) so it does not restart stale after AI frames, and Settings > Sing shows "AI分離＋簡易モード" for a boundary buffer instead of claiming pure AI.
- SingのAI分離と簡易モードが同じ音に重なっていないか調べた。v16.55では同じバッファに両方がかかることはなかった（バッファ単位でどちらか一方）が、切り替えがバッファ全体＋カバー率90%のしきい値だったため、「AI」のバッファでも最大10%のフレームが未処理のまま残ったり、しきい値未満のバッファでは分離済みの部分まで捨てたり、分離の境界でバッファごとにモードが切り替わったりしていた。ステム読み取りがフレーム単位の正確なカバーマスクを返すようにし、タップは1フレームにつきどちらか一方だけを適用する（分離済みはAI引き算、未分離の所だけ簡易モード）ので、同じ所に両方が重なることも、どちらも効かない所もなくなった。簡易モードのローパス状態は全フレームで元の信号を追従する（状態のみ）ため、AIの後に簡易モードへ戻っても古い状態から始まらない。設定＞Singでは境界のバッファを「AI分離＋簡易モード」と表示し、純粋なAIとは言わない。

## v16.55

- Sing said "AI分離で動作中" while the vocals did not move, and switching models did not help. The status only reflected separation finishing, never whether playback was actually subtracting. The tap read the stem sample-by-sample, each read try-locking: while a chunk write held the lock most samples read as silence, yet the buffer still counted as AI-subtracted and suppressed the simple-mode fallback. The tap now bulk-reads each buffer under one lock and falls back (audibly) when the span is unwritten or the lock is busy, only processes the frames the tap actually provided, and records what it really did (AI / simple mode / not running, stem level, position). Settings > Sing now claims "AI分離で動作中" only when the tap recently subtracted the stem, shows the simple mode when that is what is audible, and refreshes once a second. Calibration with near-zero correlation no longer publishes or caches a stem that cancels nothing — it fails into the simple mode instead — and old stem caches are invalidated again. KARA_2 was also being fed the wrong STFT (it was trained at n_fft 5120 keeping the first 2048 bins, with bins 0-2 zeroed and 1.065 compensation; it got 4096), so that model could never have worked.
- Singが「AI分離で動作中」と出ているのにボーカルが下がらず、モデルを変えても直らなかった問題を修正。表示は分離が終わったことだけを見ていて、再生側で実際に引けているかを確認していなかった。再生タップはステムを1サンプルずつ読み、そのたびにロックを試していたため、チャンク書き込み中は大半が無音として読まれるのに「AIで引いた」扱いになって簡易モードも効かなかった。タップはバッファ単位でまとめて読み、未分離の場所やロックが取れないときは聞こえる簡易モードにし、実際に何をしたか（AI／簡易モード／未動作、ステム音量、再生位置）を記録するようにした。設定＞Singは、タップが実際にステムを引いたときだけ「AI分離で動作中」と出し、簡易モードが効いているときはそう表示し、1秒ごとに更新する。相関がほぼ取れない校正では、何も打ち消さないステムを公開・キャッシュせず簡易モードに落とす。古いステムキャッシュも無効化した。あわせてKARA_2に間違ったSTFTを渡していた（学習時はn_fft 5120で最初の2048ビン、ビン0-2はゼロ、補正1.065。4096を渡していた）ため、このモデルは今まで効きようがなかった。

## v16.54

- Magic (Mrs. GREEN APPLE) crashed at high probability. Its length (4:23), artwork and lyrics are ordinary and the ANTENNA album page carries no motion artwork, so the likely killer is separation memory inside LiveContainer's shared budget: the decoded mix was held as Float stereo (~90 MB for this song) beside the ~45 MB stem, held pre-calibration chunks were Float too, saving the stem cache built another ~45 MB Data, and a cancelled separation (track/model switch, or retrying the same song) kept its buffers alive while the next attempt allocated its own, doubling the peak. The mix and held chunks are now Int16 (half the memory), the stem cache streams to disk in slices, and only one separation runs at a time — a new attempt waits for the cancelled one to actually exit. Also hardened the same song-specific crash class elsewhere: lyrics rows are addressed by position instead of the stored line index (a stale index pointed past the array), motion-artwork candidate scoring no longer empty-string-matches another album's page for a generic title like Magic and requires an artist-level match, the iSTFT zeroes the truncated band in the FFT path too (Kim_Vocal_2), AppLog writes are serialised, and Sing start is logged so a future crash leaves a breadcrumb.
- Mrs. GREEN APPLE「Magic」が高確率で落ちる問題への対策。曲長（4:23）もジャケ写も歌詞も普通で、ANTENNAのアルバムページにモーションアートワークもないため、主因はLiveContainerの共有メモリ上限での分離メモリとみた。デコードした曲全体をFloatステレオで持つとこの曲で約90MB、ステム約45MBと合わせて大きく、校正前に保留するチャンクもFloat、ステムキャッシュ保存ではさらに約45MBのDataを作っていた。さらにキャンセルされた分離（曲／モデル切替、同じ曲の再試行）はバッファを持ったまま次の分離が始まってピークが倍になっていた。曲全体と保留チャンクをInt16にしてメモリを半分にし、ステムキャッシュは細切れにファイルへ流して書き、分離は同時に1つだけにして次の分離は前の分離が実際に終わるまで待つようにした。あわせて同じ「その曲だけ落ちる」系を固めた。歌詞の行は保存されたindexではなく位置で引く（古いindexが配列の外を指していた）、モーション候補の採点で空文字が何にでも一致してMagicのような一般的な曲名で別アルバムのページを掴まないようにしアーティスト一致を必須にした、iSTFTの切り捨て帯域ゼロ化をFFT経路にも入れた（Kim_Vocal_2）、AppLogの書き込みを直列化し、Sing開始をログに残して次に落ちても手がかりが残るようにした。

## v16.53

- Crash hardening for tracks that could kill the app. Short songs (under about one separation chunk) could hang Sing forever: the STFT reflection padding bounced the sample index back and forth without converging when the index was more than about twice the song length, so separation spun until the watchdog killed the app; it now reflects with a modulo period. Long tracks decoded the whole song to Float stereo plus stem buffers with no limit, risking a memory (jetsam) kill; separation now falls back to the simple mode past 12 minutes, decode reserves its buffers up front and is iteration-bounded against corrupt files, stem-cache saving streams to a temp file instead of building the cache in memory twice, and oversized/corrupt stem caches are rejected before allocating. The audio tap no longer traps on non-finite or huge time-range positions (Int conversion) and passes non-Float32 streams through untouched instead of reinterpreting them. A separation model whose output shape does not match the selected model now fails into the simple mode instead of being read out of bounds, model-package unzip validates entry sizes, and motion-artwork page fetches are size-capped and no longer publish a video after the track has changed.
- 一部の曲でアプリが落ちる問題への対策。短い曲（分離チャンク1つ分未満）ではSingが永遠に止まることがあった。STFTの反射パディングが、曲の長さの約2倍を超える位置でサンプル位置を行き来し続けて収束せず、分離が回り続けてウォッチドッグに落とされていた。剰余で反射する形に直した。長い曲では曲全体をFloatステレオに展開してステムも持つためメモリ不足で落とされる恐れがあった。12分を超える曲は簡易モードにし、デコードはバッファを先に確保して壊れたファイルでも無限ループしないよう回数を制限し、ステムキャッシュの保存はメモリ上に2重に作らず一時ファイルへ流して書き、大きすぎる／壊れたキャッシュは確保前に捨てるようにした。再生タップは、有限でない／巨大な再生位置で落ちず（Int変換）、Float32でない音声は読み替えずそのまま通す。選択モデルと出力形状が合わない分離モデルは、範囲外を読まず簡易モードに落ちる。モデルzipの展開は各ファイルのサイズを検証し、モーションアートワークのページ取得はサイズ上限を設け、曲が変わった後に前の曲の動画を出さないようにした。

## v16.52

- Sing reliability: separation sometimes did nothing. The lag/gain calibration was locked from the first separated chunk even when that chunk was an instrumental intro with almost no vocal to correlate against, leaving the whole song (and its cached stem) misaligned so subtraction never cancelled and the fallback never applied. Calibration now requires a real correlation with the mix; chunks separated before that are held (the simple mode covers the playhead meanwhile) and written once calibrated, and old stem caches are invalidated. Cached stems are also validated against the playing file's length and rejected if silent, cache/audio writes are atomic, and a leftover partial audio file is re-downloaded. Status updates from the engine are applied in order, a seek retries a failed separation, model download/compile is serialised per model so Settings and separation cannot delete each other's package, chunk writes no longer starve the audio tap, and the audio tap (EQ + Sing) is retried until the item's audio track loads instead of being silently absent for the song.
- Singがたまに効かない問題を修正。ずれ・音量の校正を、ボーカルのほぼないイントロのチャンクで固定してしまうことがあり、その曲全体（キャッシュ含む）がずれたままになって引き算が効かず、簡易モードにも入らなかった。校正は元の曲と実際に相関が取れたときだけ確定し、それまでに分離した分は保留して（その間は簡易モード）校正後に書き込む。古いステムキャッシュは無効化した。キャッシュは再生中ファイルの長さと照合し、無音なら破棄する。キャッシュと音声ファイルの書き込みはアトミックにし、途中までしかない音声ファイルは落とし直す。エンジンからの状態通知は順序どおり適用し、シークで失敗した分離を再試行する。モデルのダウンロード・コンパイルはモデルごとに直列化して設定画面と競合しないようにし、チャンク書き込みで再生タップを止めないようにした。EQとSingの再生タップは、曲の音声トラックが読めるまで再試行する（今までは失敗するとその曲の間ずっと無効だった）。
- The Sing icon no longer washes out around a third level: it is now two-tone, dark where the white level fill covers it and white above the fill, masked to exactly the fill height, instead of one colour switched at 45% (the fill reaches the icon's top at about 36%, so the white icon sat on the white fill).
- Singアイコンが音量3分の1あたりで白飛びする問題を修正。塗りがアイコンを覆っている部分は暗く、その上は白い二色表示にし、塗りの高さちょうどで切り替わるようにした。今までは45%で色を切り替えていたため、塗りがアイコンの上端に届く約36%付近で白いアイコンが白い塗りに重なっていた。
- One tap on the Sing button now turns Sing on by itself: the bar stretches out and the vocal level animates down to zero, then the bar stays up for a few seconds so it can still be dragged to taste before collapsing. Tapping the button again (or the mic zone at the bottom of the expanded bar) animates the vocals back to full and collapses. Dragging the bar still adjusts the level manually and cancels the animation.
- Singボタンを1回押すだけでオンになるようにした。バーが伸びてボーカル音量が自動で0まで下がり、その後数秒バーが出たままなので好みにドラッグ調整もできる。もう一度ボタン（または伸びたバーの下のマイク部分）を押すとボーカルが元に戻って丸に戻る。バーをドラッグすれば今まで通り手動調整でき、そのとき自動アニメーションは止まる。

## v16.51

- Settings > Sing now shows the current state at the top: whether the AI separation is actually applying ("AI分離で動作中"), still separating or downloading the model (with a progress bar and percentage; separated parts use the AI, the rest uses the simple mode meanwhile), or running in the simple centre-channel mode, plus the selected model. It updates live while the page is open.
- 設定＞Singの一番上に「現在の状態」を追加した。AI分離が実際に効いているのか（「AI分離で動作中」）、分離中・モデルダウンロード中なのか（進捗バーと％付き。分離済みの所はAI、まだの所は簡易モード）、簡易モード（真ん中のボーカル帯域を下げる方式）になっているのかと、選択中のモデルが分かる。ページを開いている間、状態はその場で更新される。

## v16.50

- Motion artwork now plays full-bleed like Apple Music instead of inside the square artwork card: edge to edge from the top of the screen, fading into the background behind the title, with a bottom scrim so the title stays readable. The title, seek bar and controls do not move — the video height is derived from the existing layout, and the square card simply fades out when a video arrives (and back in when a track has none, in lyrics/history mode, or in landscape, where nothing changed). The tall variant (motionDetailTall) is preferred over the square one when the album page offers it, and the cache key was bumped so square URLs cached earlier are not reused.
- モーションアートワークを、四角いジャケ写カードの中ではなくApple Musicのように画面上部いっぱいに表示するようにした。画面の上端から左右いっぱいに広がり、曲名の後ろで背景へ溶けていく。下側には曲名が読めるよう暗いグラデーションを重ねた。曲名・シークバー・コントロールの位置は動かない（動画の高さは今の配置から計算し、動画が来たら四角いカードが消え、ない曲・歌詞／履歴モード・横向きでは今まで通りカードに戻る）。アルバムページに縦長版（motionDetailTall）があればそちらを優先し、キャッシュキーを変えて前に保存した四角いURLは使わない。

- Motion artwork lookup fixed. It searched by song title + artist and took the first iTunes hit, which is often a single/compilation edition with no motion artwork; it now searches album + artist first and scores candidates by album/artist/title match. The album page is fetched with a desktop user agent (the iPhone UA could be served a shell without the embedded data), escaped URLs in the embedded JSON (\/, \u002F) are unescaped before matching — the old regex could not match them at all — and the m3u8 following motionDetailSquare is preferred over the first one on the page. The playlist is validated (#EXTM3U, HTTP 200) before it is cached or played, the cache key was bumped so old unvalidated URLs are dropped, the US storefront page is tried if the JP page has none, and playback failures are now logged (motion: playback failed …) with detailed motion: diagnostics (search/page/playlist HTTP status, whether motionDetailSquare was present). Note motion artwork only exists for some albums on Apple Music, and it only shows on the big artwork (not in lyrics mode).
- モーションアートワークの取得を修正。今までは曲名＋アーティストで検索して最初の結果を取っていたため、モーションのないシングル／コンピ盤を掴むことが多かった。アルバム名＋アーティストで先に検索し、候補をアルバム／アーティスト／曲名の一致で採点して選ぶようにした。アルバムページはデスクトップのUser-Agentで取得する（iPhoneのUAだと埋め込みデータのない殻が返ることがある）。埋め込みJSON内のエスケープされたURL（\/、\u002F）は展開してから探す（今までの正規表現では一切一致しなかった）。ページ内の最初のm3u8ではなく、motionDetailSquareの後にあるものを優先する。プレイリストはキャッシュ・再生前に検証し（#EXTM3U、HTTP 200）、キャッシュキーを変えて古い未検証URLは捨てる。JPページになければUSストアフロントも試す。再生失敗もログに出るようにし（motion: playback failed …）、検索／ページ／プレイリストのHTTPステータスやmotionDetailSquareの有無などmotion:の診断ログを増やした。なおモーションアートワークはApple Music側で一部のアルバムにしかなく、表示は大きいジャケ写のときだけ（歌詞モードでは出ない）。

- Artist page spacing: the gap between the play button and the pinned latest-release card is now two thirds of before (about 32 pt to about 21 pt), and the whole block below the artist logo (play row, pinned card and everything under it) sits 22 pt lower, with the logo itself staying where it was.
- アーティストページの間隔を調整した。再生ボタンとピン留めの最新リリースカードの間は今までの3分の2（約32ptから約21pt）になり、アーティストロゴより下の塊（再生ボタン列、ピン留めカード、その下全部）は22pt下へ移動した。ロゴ自体の位置はそのまま。

- Sing model picker now lists every model: lightweight 9703 (about 15 MB, fastest) and 9482 (about 15 MB, fast), standard Kim_Vocal_2 (about 34 MB, balanced), Voc_FT (about 32 MB, cleaner removal), accompaniment-focused Inst_HQ_4 (about 30 MB, the backing track stays fuller), and harmony-keeping KARA_2 (about 25 MB, lead only). Each downloads separately and keeps its own stem cache. 9703, Kim_Vocal_2, Inst_HQ_4 and KARA_2 have no public CoreML build, so CI converts their UVR ONNX files to fp16 CoreML and hosts them as release assets. Models whose dim_f is below n_fft/2 (Kim_Vocal_2, Inst_HQ_4) now zero the truncated band correctly in the iSTFT instead of mirroring stale bins.
- Singのモデル選択に全モデルを追加。軽量9703（約15MB・最速）と9482（約15MB・速い）、標準Kim_Vocal_2（約34MB・バランス）、Voc_FT（約32MB・きれいに消える）、伴奏重視Inst_HQ_4（約30MB・伴奏が痩せにくい）、ハモリ残しKARA_2（約25MB・リードだけ）の6つから選べる。ダウンロードも分離キャッシュもモデルごとに分かれている。9703、Kim_Vocal_2、Inst_HQ_4、KARA_2は公開CoreML版がないので、CIでUVRのONNXをfp16 CoreMLに変換してリリースに置く。dim_fがn_fft/2より小さいモデル（Kim_Vocal_2、Inst_HQ_4）で、切り捨てた帯域をiSTFTで正しくゼロにするようにした。

## v16.49

- Sing model picker in Settings > Sing: standard 9482 (about 15 MB, fast, removes all vocals), Voc_FT (about 32 MB, cleaner removal of all vocals, n_fft 6144 via vDSP's general DFT), and KARA_2 (about 25 MB, removes only the lead vocal and keeps harmony/chorus, like an official karaoke track). Each model downloads separately, shows its own downloaded state, and keeps its own separated-stem cache, so switching models re-separates with the new model. KARA_2 has no public CoreML build, so CI converts the UVR ONNX to fp16 CoreML and hosts it as a GitHub release asset the app downloads on first use.
- 設定＞Singにモデル選択を追加。標準9482（約15MB・速い・ボーカル全部消し）、Voc_FT（約32MB・きれいに全部消し、n_fft 6144をvDSPの汎用DFTで処理）、KARA_2（約25MB・リードだけ消してハモリ・コーラスを残す、公式カラオケ風）の3つから選べる。ダウンロードも分離キャッシュもモデルごとに分かれていて、切り替えると新しいモデルで分離し直す。KARA_2は公開CoreML版がないので、CIでUVRのONNXをfp16 CoreMLに変換してGitHubリリースに置き、アプリが初回にダウンロードする。

## v16.48

- Removed the inner outline that appeared inside the Sing capsule on long press. It was the Liquid Glass interactive press highlight; the glass is now plain `.regular`, so the capsule looks the same at rest and while held. Nothing else about the capsule changed.
- Singのバーを長押ししたときに内側に見えていた線を消した。Liquid Glassの押下ハイライトが原因で、ガラスを通常の `.regular` にしたので、触っていないときも長押し中も見た目は同じ。バーの他の部分はそのまま。

## v16.47

- Sing vocals now actually disappear when the slider is lowered. Several faults stacked up: a failed model download left an empty stem published, so the tap subtracted silence and never reached the fallback; the separated stem was not aligned to the mix (AAC priming / resampler latency shifts it by up to a few thousand samples, and a shifted subtraction does not cancel); and the model output was read as packed row-major regardless of its strides. The stem is now published only after the model loads, the first separated chunk is cross-correlated against the mix to calibrate sample lag and subtraction gain (logged as Sing 校正), input/output use the arrays' real strides, a silent separation result is rejected instead of cached, model downloads are size-checked, and wherever no ML stem covers the playhead yet (still separating, failed, or HLS) the centre-channel fallback applies so lowering the slider is always audible. The tap also handles interleaved stereo buffers. Stem cache format bumped so old stems are ignored.
- Singでスライダーを下げてもボーカルが消えなかった問題を修正。原因が重なっていた: モデルのダウンロードに失敗すると空のステムが残り、無音を引くだけで簡易モードに入れなかった。分離したステムと元の曲の位置がずれていて（AACのプライミングやリサンプラの遅延で最大数千サンプル）、ずれたまま引いても打ち消し合わなかった。モデルの出力も、実際のメモリ配置（strides）を見ずに詰まった並びとして読んでいた。ステムはモデルが読み込めてから出すようにし、最初の分離チャンクを元の曲と相互相関してサンプル単位のずれと引き算のゲインを自動校正する（ログに「Sing 校正」と出る）。入出力は配列の実際のstridesで読み書きし、無音の分離結果はキャッシュせず捨て、モデルのダウンロードはサイズも確認する。MLステムがまだ届いていない場所（分離中・失敗・HLS）では簡易モードが効くので、下げれば必ず変化が聞こえる。タップはインターリーブ形式のステレオにも対応。ステムキャッシュの形式も変えて古いステムは使わない。
- The expanded Sing capsule is shorter (128 pt to 88 pt) and collapses back to the round button by itself about 3 seconds after the last touch, even while Sing stays on, like the system volume HUD. Dragging resets the timer.
- 伸びたSingのバー（カプセル）を短くした（128ptから88pt）。オンのままでも、最後に触ってから約3秒で自動的に丸いボタンに戻る（音量表示と同じ感じ）。ドラッグ中はタイマーが延びる。

## v16.46

- Album page track list: the left gap was too wide because the favourite-star / popular-track marker had its own column pushing every track number and title right. The marker now overlays the left margin, so numbers start on the page's 16 pt edge and titles sit 14 pt further left; the row separators follow the title edge. The right side (duration, ellipsis) and everything else on the page are unchanged.
- アルバムページの曲リストの左の隙間を詰めた。お気に入りの星／人気曲の印の列が番号と曲名を右へ押し出していたので、印は左余白に重ねて出す形にした。番号はページの16ptの端から始まり、曲名は14pt左へ寄る。行の区切り線も曲名の端に合わせた。右側（再生時間と…）とページの他はそのまま。

## v16.45

- Settings now has a Sing page (searchable as Sing/ボーカル/モデル): it shows whether the separation model is downloaded and its size, with buttons to download it ahead of time or delete it (with confirmation), the separated-stem cache size and song count with a clear button (with confirmation), and the current vocal level with a reset back to 100%.
- 設定にSingのページを追加した（「Sing」「ボーカル」「モデル」で検索できる）。分離モデルがダウンロード済みかどうかと容量が分かり、先にダウンロードしたり、確認のうえ削除したりできる。分離済みキャッシュの容量と曲数、その削除（確認あり）、今のボーカル音量と100%へのリセットもここからできる。

- The Sing control now works like Apple Music Sing: it only appears in lyrics mode, and tapping the mic button stretches the button itself upward into a vertical Liquid Glass capsule (real glass on iOS 26, ultra-thin material below) whose white fill rising from the bottom is the vocal level, with the mic glyph at the bottom of the capsule and a "Sing" label between the seek times. Dragging anywhere on the capsule sets the level; tapping the mic zone at the bottom collapses it without changing the level. Separation status shows in a small glass pill to the left of the capsule. Leaving lyrics mode collapses and hides it.
- Singの操作をApple Music Singと同じ形にした。歌詞モードのときだけ出て、マイクボタンを押すとボタン自体が上に伸びて縦のLiquid Glassカプセル（iOS 26では本物のガラス、それ以下は薄いマテリアル）になり、下から上がる白い塗りがボーカルの音量を表す。マイクの絵はカプセルの下に残り、シークバーの時刻の間に「Sing」と出る。カプセルのどこをドラッグしても音量が変わり、下のマイク部分をタップすると音量を変えずに丸に戻る。分離の進み具合はカプセルの左に小さいガラスのピルで出る。歌詞モードを出ると閉じて消える。
- The Sing button's on/off colours now match the translation button exactly: on (vocal level below full) is a dark icon on the brighter circle, off is a white icon on the fainter circle. Opening the slider alone no longer brightens the circle while Sing is still off.
- Singボタンのオン／オフの色を翻訳ボタンとまったく同じにした。オン（ボーカルが最大より下）は明るい丸に暗いアイコン、オフは薄い丸に白いアイコン。スライダーを開いただけでは、オフのまま丸が明るくならなくなった。

## v16.44

- Removed the large seasonal playlist section from the Search tab. The Home seasonal section and the single seasonal card in Search's genre grid stay as they were.
- 検索タブの大きい季節プレイリストのセクションを消した。ホームの季節セクションと、検索のジャンルグリッドにある季節カード1枚はそのまま。

## v16.43

- Fixed the v16.42 build failure in SingEngine: `MLModel.compileModel(at:)` is asynchronous in the current SDK, so the model-compile call now uses `await` (it already runs inside the async model loader).
- v16.42のビルド失敗を修正。現在のSDKでは `MLModel.compileModel(at:)` が非同期のため、モデルをコンパイルする呼び出しに `await` を付けた（もともと非同期のモデル読み込みの中で呼んでいる）。

## v16.42

- Fixed a corrupted project file from v16.41 (a full SingEngine build-file definition had been inserted inside the Resources phase's file list, which made Xcode fail to parse the project); Resources now lists only Assets.xcassets again, and SingEngine stays in Sources.
- v16.41で壊れていたプロジェクトファイルを修正（SingEngineのビルドファイル定義文がResourcesフェーズのファイル一覧の中に紛れ込み、Xcodeがプロジェクトを読めなくなっていた）。ResourcesはAssets.xcassetsだけに戻し、SingEngineはSourcesのまま。
- The Sing button now uses the user-supplied mic-and-stars artwork (the Apple Music Sing glyph is a private symbol, so it ships as the SingIcon template asset) instead of the plain mic symbol.
- Singボタンのアイコンを、ユーザー提供のマイク＋星の絵に差し替えた（Apple Music Singのグリフはプライベートシンボルのため、SingIconテンプレート画像として同梱）。今までの普通のマイク記号ではなくなる。
- Lyrics/history header alignment: the small artwork and title group sat ~6.5 pt left of the lyrics/seek left edge on tall phones because the header followed the big artwork's corner inset; it now sits on that same edge (12 pt inside the region). Position only — artwork and title sizes unchanged, short screens unchanged.
- 歌詞／履歴ヘッダーの左端を揃えた。大きいジャケ写の角の位置を引き継いでいたため、小さいジャケ写と曲名の群が歌詞・シークバーの左端より約6.5pt左にずれていたのを、同じ左端（領域の内側12pt）に合わせた。位置だけの変更で、ジャケ写と曲名の大きさはそのまま。短い画面もそのまま。

## v16.41

- Sing (Apple Music Sing-style vocal control) by ML stem separation: a mic button above the player controls opens a vocal slider. Lowering it separates the vocal stem on device with UVR MDX-Net 9482 (CoreML fp16; the ~15 MB model downloads on first use and is compiled locally, not bundled), rolling from the playhead so the effect starts near the current position while the rest of the song catches up, and the audio tap subtracts the stem scaled by the slider before the EQ chain. Finished stems are cached per song with a 300 MB LRU cap. HLS/remote-only tracks without a local file fall back to centre-channel vocal-band attenuation. Separation status (model download / separating %) shows under the slider.
- Sing（Apple Music Sing風のボーカル調整）をML分離で追加。プレイヤーのコントロール上のマイクボタンでボーカルスライダーが開く。下げると端末上でUVR MDX-Net 9482（CoreML fp16、約15MBのモデルは初回だけダウンロードして端末でコンパイル、IPAには同梱しない）がボーカルを分離し、再生位置の近くから順に処理するので今の場所から効き始めて残りが追いつく。分離したボーカルはスライダーの分だけEQの前段で引かれる。分離済みステムは曲ごとにキャッシュし、300MB上限で古いものから消す。ローカルファイルのないHLS等の曲は、センターのボーカル帯域を下げる簡易モードになる。モデルのダウンロードや分離の進み具合はスライダーの下に出る。

## v16.40

- One seasonal card now also sits in Search's genre grid, first among the genre cards, in the same shape (season colour, name top left, the top seasonal playlist's cover tilted at the bottom right) — クリスマス now, turning with the season. Tapping it opens a page with every official seasonal playlist as grid cards. The Home and Search seasonal sections from v16.39 are unchanged.
- 検索のジャンルグリッドにも、季節のカードを1枚だけ先頭に置いた。ジャンルカードと同じ形（季節の色、左上に名前、右下に季節プレイリストのジャケ写を傾けて配置）で、今はクリスマス、季節が変わればその季節になる。タップすると公式の季節プレイリスト全部がグリッドで並ぶページが開く。v16.39のホームと検索の季節セクションはそのまま。

## v16.39

- Seasonal official playlists as cards on Home and Search (not Radio): a section named for the current season — クリスマス now (mid-November to Christmas Day), then 冬, 春 (卒業ソングス / 桜ソングス / 春ソングス), 夏 and 秋 — with a horizontal row of official YouTube Music playlist cards that open the playlist page. The featured-playlist search mixes in unrelated official playlists, so only titles carrying a seasonal word are kept (chart playlists, festival lineups and anime seasons excluded), and several queries are merged per season. Verified against the live search: 12 Christmas cards now, and every other season returns its official playlists too. The section renders nothing until playlists arrive, so neither tab gains a blank gap if the fetch fails.
- 季節の公式プレイリストをホームと検索にカードで追加（ラジオではない）。今の季節の名前のセクション（今はクリスマス、11月中旬〜12月25日。以後は冬、春（卒業ソングス／桜ソングス／春ソングス）、夏、秋）に、公式プレイリストのカードを横並びで出し、タップでプレイリストページが開く。公式プレイリスト検索には無関係な公式リストも混ざるため、タイトルに季節の言葉を含むものだけを残し（チャート、フェスのラインナップ、アニメのクールは除外）、季節ごとに複数の検索を統合している。実APIで確認済みで、今はクリスマスのカードが12枚出て、他の季節も公式プレイリストが返る。取得できるまでは何も出さないので、失敗しても空白の隙間はできない。

## v16.38

- Player artwork on short 9:16 screens (iPhone SE class) now reaches the same both edges as the title and seek bar (32 pt margins) instead of sitting much narrower. The space comes from tighter gaps around the title and controls on those screens only: smaller top padding above the artwork, and reduced spacing between the seek bar, transport, volume and bottom rows. Notch / Dynamic Island devices keep the exact previous layout.
- 短い9:16画面（iPhone SEなど）で、プレイヤーのジャケ写が曲名やシークバーと同じ両端（左右32ptの余白）まで届く大きさになった。その分、短い画面だけジャケ写の上の余白と、曲名・シークバー・再生コントロール・音量・下段ボタンの間の隙間を狭めた。ノッチ／Dynamic Islandの端末は従来のレイアウトのまま。

## v16.37

- New default app icon (light and dark), supplied by the user: red gradient with a white pause/play mark in light mode, black with a red mark in dark mode. The alternate icons are unchanged. The settings icon picker preview for the default icon follows the new artwork.
- 標準のアプリアイコンを新しくした（ライト／ダーク両方、ユーザー提供）。ライトは赤グラデーションに白のポーズ／再生マーク、ダークは黒地に赤いマーク。代替アイコンはそのまま。設定のアプリアイコン選択のプレビューも新しい絵に合わせた。

## v16.36

- Player layout on short 9:16 screens (iPhone SE class, 667pt tall) no longer breaks: the artwork scales by height as well as width and sits a little lower, the lyrics/history header uses its own small inset instead of the big artwork's corner inset (which squeezed the title/artist marquee beside the small artwork and pushed the star/menu far from the edge), and the Lyrics provider credit gets its own reserved row clear of the lyric lines. Notch / Dynamic Island devices keep the exact previous layout.
- 短い9:16画面（iPhone SEなど、高さ667pt）でプレイヤーが崩れるのを修正。ジャケ写は幅だけでなく高さでも縮小して少し下げ、歌詞／履歴ヘッダーは大きいジャケ写の角の余白を引き継がず小さい余白を使うようにした（アーティスト名が小さいジャケ写の横で狭く切れ、星とメニューが端から離れていた）。Lyricsの提供元クレジットも歌詞行と重ならない専用の行にした。ノッチ／Dynamic Islandの端末は従来のレイアウトのまま。

## v16.35

- Replay intro page: removed the "LyricFlow Replay" pill above the Replay'26 headline, as it duplicated the header. The headline, subtitle and artwork collage move up by the pill's height (plus its spacing), leaving no blank where the pill was; the closing line stays anchored at the bottom.
- リプレイ最初のページで、見出し「Replay'26」の上の「LyricFlow Replay」のピルを外した。ヘッダーと重複していたため。見出し・説明文・ジャケ写コラージュはピルの高さ（とその間隔）分だけ上に詰まり、ピルのあった場所に空白は残らない。下の文章は下端に固定のまま。

## v16.34

- Replay header text is a little larger: Replay'26 (top left) and LyricFlow (top right) went from caption size to 14pt bold.
- リプレイのヘッダー文字を少し大きくした。左上の「Replay'26」と右上の「LyricFlow」をcaptionサイズから14ptの太字に変更。
- Replay intro poster background restored: cream paper with the red circle, black ring and red bars is back, as the user preferred it over the plain cream. This time the shapes are confined to text-free bands — the ring only arcs through the top-left corner, the red circle only fills the top-right corner above the headline, and the red bars sit on the right in the empty gap between the artwork collage and the closing line — so no part of the pattern crosses any text at full-screen or share-card size.
- リプレイ最初のページのポスター風背景を復活。クリーム地に赤い円・黒い輪・赤いバーのデザインが無地よりいいとのことで戻した。今度は装飾を文字のない場所だけに置き、黒い輪は左上隅、赤い円は見出しより上の右上隅、赤いバーはジャケ写コラージュと下の文章の間の右側の空きに配置。全画面でも共有カードでも模様が文字を横切らない。
- Replay BGM could fail to start at all: the page timer and BGM switch checked the environment scenePhase from a captured view copy, where that value is frozen at capture time, so a switch that began while the phase read inactive waited forever and the BGM never played (and the main player had already been paused for the story). The phase is now mirrored into @State, which the async loops read live; the same-song page change also plays explicitly instead of only fading, so a missed resume cannot leave it silent.
- リプレイのBGMが始まらないことがあったのを修正。ページタイマーとBGM切り替えが、コピーされたViewに固定されたscenePhaseを見ていたため、inactiveの状態で始まった切り替えが待ち続けてBGMが鳴らなかった（メイン再生は止めた後だった）。scenePhaseを@Stateに写して非同期処理が現在の値を読むようにし、同じ曲のページ切り替えでも音量フェードだけでなく再生も明示するようにした。

## v16.33

- Replay listening-type headline now breaks before タイプ (推し集中／リピート職人／いろいろ開拓 on the first line, タイプ on the second), instead of wrapping mid-word as タ／イプ.
- リプレイの聴き方ページの見出しを「タイプ」の前で改行するようにした（推し集中／リピート職人／いろいろ開拓が1行目、タイプが2行目）。タ／イプと単語の途中で切れていたのを修正。

## v16.32

- Radio tab no longer sits blank white under its title. YouTube Music's official mixes no longer carry ミックス in their titles (EDM ワークアウト, ジャズ フォーカス, J-Pop ドライブ), and エネルギーミックス as a featured-playlist search returns nothing at all, so filtering results to titles containing both the category and ミックス dropped every playlist. Categories now search the plain category word and keep the official YouTube Music playlists that come back (chart playlists excluded); Your Mixes still only appears when personal mixes actually come back. Verified against the live search: every category now returns 8–10 official playlists.
- The tab also shows its state now: a loading row while the sections fetch (in parallel instead of six sequential searches), and if nothing loads, the reason plus a もう一度読み込む retry button (pull to refresh works too) instead of an empty white screen. A failed request is no longer indistinguishable from an empty result.
- ラジオタブがタイトルだけの真っ白になっていたのを修正。公式ミックスの名前から「ミックス」が消えていて（EDM ワークアウト、ジャズ フォーカス、J-Pop ドライブなど）、「エネルギーミックス」の公式プレイリスト検索は結果ゼロだったため、カテゴリ名と「ミックス」の両方を含むタイトルだけに絞る処理で全部落ちていた。カテゴリ名だけで検索して、返ってきた公式プレイリストをそのまま出すようにした（チャートのプレイリストは除外）。Your Mixesは個人ミックスが実際に返ってきたときだけ表示。実APIで確認済みで、全カテゴリ8〜10件返る。
- 状態表示も追加。読み込み中は表示を出し（6件の逐次検索を並行取得に変更）、何も読み込めなかったときは理由と「もう一度読み込む」ボタンを出す（引っ張って更新も可）。取得失敗と結果ゼロが区別できない作りも直した。

## v16.31

- Replay story layout pinned for real: background, page content and controls now each report exactly the screen size. Oversized background shapes (the total page's ring, the top artist's full-bleed jacket) were still widening the layout past the screen despite the outer frame, so page text slid left (the top-artist page worst) and the close/share buttons and progress bars landed in a different place on every page. All pages now share one identical controls position, and the share card gets the same exact-frame treatment.
- The story is edge to edge: the white bands at the top and bottom are gone (the layout now ignores the safe area, with the controls padded clear of the island and home indicator).
- Replay intro page: the background pattern is removed entirely — plain cream paper. The red circle, black ring and red bars kept crossing the text wherever they were moved (the ring through こんな感じでした, a bar through 準備はいいですか) and made it hard to read; the artwork collage carries the colour.
- リプレイのレイアウトを本当に固定した。背景・ページ本文・ボタン類がそれぞれ画面サイズちょうどを報告するようにした。合計時間ページの輪やトップアーティストの全画面ジャケ写など大きな背景図形が、外側の枠があってもレイアウト幅を画面より広げていて、本文が左にずれ（トップアーティストが一番ひどかった）、閉じる／共有ボタンやプログレスバーの位置がページごとに変わっていた。全ページでボタン類の位置が同じになり、共有カードも同じ固定にした。
- 上下の白い空白を無くして画面いっぱいに表示するようにした（セーフエリアを無視し、ボタン類は島とホームインジケータに被らない余白にした）。
- リプレイ最初のページの背景の模様を全部外して、クリーム色の無地にした。赤い円・黒い輪・赤いバーはどこへ移しても文字に重なって（輪が「こんな感じでした」、バーが「準備はいいですか」を横切っていた）読みづらかったため。色はジャケ写コラージュが担う。

## v16.30

- Home tab icon now uses the official glyph, supplied as the HomeIcon template image (the symbol itself is private, so it cannot be referenced by name). It is trimmed of any transparent margin and drawn at the same 23pt glyph height as the other tab icons, in both the native and legacy tab bars; the previous hand-drawn vector house remains only as a fallback if the asset is missing.
- ホームタブのアイコンを公式の形にした。シンボル自体はプライベートで名前では参照できないため、HomeIconのテンプレート画像として組み込んでいる。透明な余白は切り取り、他のタブアイコンと同じ23ptの高さで描く（ネイティブ／レガシー両方のタブバー）。以前の手描きベクターの家は、アセットが無い場合のフォールバックとしてだけ残した。

## v16.29

- Interlude dots finale timing: the last contraction now completes and the dots are fully gone a beat before the next lyric arrives. It used to run 0.15s late, so the lyric came in while the dots were still shrinking. The finale's spacing and movement shape are unchanged — only its timing shifted earlier. The normal (pre-finale) pulse contraction is also slower, on a roughly six-second cycle instead of ~4.2 seconds.
- 間奏の3点ドット、最後の収縮が歌詞の前に終わって完全に消えるようにした。前は0.15秒遅れて動いていて、ドットがまだ縮んでいる途中で歌詞が来ていた。最後の収縮の間隔と動きの形はそのまま、タイミングだけ前倒し。最後以外の通常の収縮も、約4.2秒周期から約6秒周期にゆっくりにした。

## v16.28

- Replay intro page: the closing line no longer has the background's black ring and red bars striking through it. The decorations keep the same cream/black/red poster design but moved out of the bottom text band: the ring peeks out from behind the artwork collage on the left and the red bars sit in the gap between the collage and the text on the right. Positions are height fractions, so they stay clear of the text, tap caption and share button at both full-screen and share-card sizes.
- リプレイの最初のページで、下の文章に背景の黒い輪と赤いバーが重なって文字を横切っていたのを修正。クリーム地・黒・赤のポスター風デザインはそのまま、装飾を下部の文字の帯から外した。黒い輪はジャケ写コラージュの左から覗く位置に、赤いバーはコラージュと文章の間の右側に移動。位置は画面の高さに対する割合で決めるので、全画面でも共有カードでも文字・タップ案内・共有ボタンに重ならない。

## v16.27

- Replay pages 2 and 4 (total time, top artist) no longer overflow the right edge: the story layout was never pinned to the screen size, so oversized background shapes (the total page's 420pt ring, the top artist's full-bleed jacket) widened the whole layout past the screen, cutting off the artist name, subtitle and the close/share buttons. The story is now fixed to the GeometryReader size and clipped, so text scales/wraps within the screen width. The close button moved above the progress bars (top right), with the Replay'26 / LyricFlow header below the bars. Page 3 (listening days) background changed from the teal gradient with a blurred mint blob to a flat cobalt poster with a cream ring and yellow stripes, and its dot accent is yellow to match.
- リプレイの2ページ目（合計時間）と4ページ目（トップアーティスト）が右にはみ出すのを根本修正。ストーリーのレイアウトが画面サイズに固定されておらず、背景の大きな図形（合計時間ページの420ptの輪、トップアーティストの全画面ジャケ写）が全体の幅を画面より広げて、アーティスト名・説明文・閉じる／共有ボタンが右で切れていた。画面サイズに固定してクリップし、文字が画面幅の中で縮小・折り返しするようにした。閉じるボタンはプログレスバーの上（右上）に移動し、Replay'26／LyricFlowのヘッダーはバーの下にした。3ページ目（聴いた日）の背景は、緑のグラデーション＋ぼかしたミント色の円をやめ、コバルトブルーのフラットな地にクリーム色の輪と黄色のストライプに変更し、ドットのアクセントも黄色に合わせた。

## v16.26

- PetitLyrics line-sync lyrics no longer vanish when the timings carry one extra trailing empty line (an end marker after the last sung line): 一生片想い / ガラクタ has 35 timings for 34 text lines, and the strict count check discarded the whole result, showing "No lyrics" even though PetitLyrics has the song. Only that trailing difference is reconciled now, and if timings ever cannot be zipped onto the words, the words are shown unsynced instead of nothing.
- プチリリの行同期歌詞が、時刻に末尾の空行分（最後の行のあとの終了マーカー）が1つ多いだけで全部消えてしまうのを修正。一生片想い／ガラクタは本文34行に対して時刻が35個あり、行数の厳密一致チェックで結果ごと捨てられて「No lyrics」になっていた。末尾の差だけを吸収するようにし、時刻を本文に合わせられない場合も、歌詞なしではなく同期なしで本文を表示する。

## v16.25

- Replay header split: the story header now reads Replay'26 at the top left and LyricFlow at the top right (next to the close button), instead of "LyricFlow Replay 2026" on the left alone. The two-digit year follows the current year.
- リプレイのヘッダーを分けた。左上に「Replay'26」、右上（閉じるボタンの横）に「LyricFlow」と出し、左だけの「LyricFlow Replay 2026」をやめた。2桁の年は現在の年に追随する。

## v16.24

- Replay best-5 rows: song titles and artists no longer truncate early (カリス…, Supermar…) despite empty space beside them. The title column was sizing to the play-count bar's fixed width and the spacer was winning the remaining width; the column now takes the full remaining width with layout priority, and the play count is fixed-size so it never wraps (12回).
- リプレイのベスト5で、横に空きがあるのに曲名やアーティスト名が途中で「…」になるのを修正。曲名の列が再生回数バーの固定幅に合わせて縮み、残りの幅をスペーサーが取っていた。列が残りの幅を全部使うようにし、回数表示は固定サイズにして折り返さないようにした。

## v16.23

- Translation button colours swapped: the on/off colours were reversed compared with the lyrics button (off showed the pale disc with a dark glyph, like the lyrics button's active state). On is now the dark glyph on the paler disc and off is the white glyph on the fainter disc, matching the lyrics button's direction.
- 翻訳ボタンの色の替え方が歌詞ボタンと逆だったのを修正。オフのときに薄い円＋濃いアイコンで、歌詞ボタンのオン状態みたいに見えていた。オンで濃いアイコン＋薄い円、オフで白いアイコン＋淡い円にして、歌詞ボタンと同じ向きにした。

## v16.22

- Song duration no longer shows half the real length (Yes! 東京, 3:40, showed -1:49): when the track's list metadata was missing, the AVPlayerItem length was halved on the assumption of a doubled HE-AAC report. The player response's own length for the video actually playing (videoDetails.lengthSeconds, falling back to the format's approxDurationMs) is now carried through and wins, the item length is taken as-is only as a last resort (a near-double of a known length is still ignored as the doubled report), and playback running past the shown duration extends it.
- 曲の長さが実際の半分になるバグを修正（Yes! 東京は3:40なのに-1:49と表示されていた）。曲一覧のメタデータがないとき、再生アイテムの長さを「倍に報告されているはず」と半分にしていたのが原因。実際に再生している動画の長さをプレイヤーレスポンスから取得して優先し、アイテムの長さは最後の手段としてそのまま使う（既知の長さのほぼ倍のときだけ倍報告として無視）。再生が表示の長さを超えたら表示も延びる。
- Interlude dots: the pre-finale contraction is drawn with render transforms in a fixed slot instead of re-running HStack layout every frame, whose whole-point steps made the slow shrink judder; the timeline also only runs while a dots window is live. The finale contraction's spacing and movement are untouched, and both paths draw identical geometry at the hand-over.
- 間奏の3点ドット、最後の大きな収縮より前の収縮がカクカクするのを修正。毎フレームレイアウトを計算し直す形をやめ、固定枠の中で変形だけで描くようにした。最後の収縮の間隔と動きはそのまま。
- Player artwork centred: the artwork view now spans the region width so its inset is measured from the region's real leading edge instead of depending on the widest sibling in the top-leading stack, which left it shifted left of centre; the small lyrics-header artwork keeps the same corner.
- プレイヤーのジャケ写が左に寄っていたのを中央に直した。歌詞モードの小さいジャケ写の位置はそのまま。

## v16.21

- Replay intro page recoloured: the purple/blue gradient (the palette every AI mockup reaches for) is gone, replaced with a flat cream-paper, black-ink and red-accent poster look; layout, collage and copy unchanged. Each story page now stays for 8.5 seconds instead of 5.5. Chrome and the share-card footer switch to black on the light page.
- リプレイの各ページの表示時間を5.5秒から8.5秒に延ばした。
- リプレイの最初のページの色を変更。AIが使いがちな紫〜青のグラデーションをやめ、クリーム色の紙地に黒文字と赤のアクセントというフラットなポスター風にした。レイアウト、コラージュ、文言はそのまま。明るいページに合わせて操作ボタンと共有カードのフッターも黒にした。
- Replay now pauses when the app leaves the foreground: background audio kept the app alive, so the story kept auto-advancing and the BGM kept playing after closing the app. The page timer only counts active time and the BGM pauses, both resuming from where they stopped on return.
- アプリを閉じてもリプレイが勝手に進まないようにした。バックグラウンド再生でアプリが生き続けていて、ページの自動進行とBGMが止まらなかったため、画面を離れている間はタイマーとBGMを一時停止し、戻ったら続きから再開する。

## v16.20

- Replay overflow and smoothness fix: the top-artist page's full-bleed artwork was expanding the layout past the screen width, cutting off the artist name, subtitle and the close/share buttons; the background is now framed and clipped, controls get 22pt side padding, and every story page's titles, subtitles, chips and rows scale or wrap to fit. Animations are smoother: stats are frozen when the story opens instead of re-aggregating the play log on every render, the progress timer only re-renders the bars, heavy background blurs are reduced, and page changes crossfade.
- リプレイのはみ出しとカクつきを修正。トップアーティストページの全画面ジャケ写がレイアウトを画面幅より広げていて、アーティスト名・説明文・閉じる／共有ボタンが右で切れていた。背景を枠内に収めてクリップし、操作ボタンに左右22ptの余白を付け、全ページの見出し・説明・チップ・行が幅に収まるよう縮小・折り返しするようにした。アニメーションも滑らかにし、統計は開いた時点で固定して毎描画の再集計をやめ、プログレスのタイマーはバーだけを再描画し、重い背景ぼかしを弱め、ページ切替はクロスフェードにした。

## v16.19

- Replay copy is now polite です/ます throughout the story, share sheet and home card (the casual だよ tone was the wrong direction). The story page list is frozen when it opens so the progress-bar segment count always matches the navigable pages (two segments in the empty state: intro and empty).
- リプレイの文言をストーリー・共有シート・ホームカードまで全部、敬語（です・ます）に直した（だよ口調は逆だった）。ストーリーのページ一覧は開いた時点で固定し、プログレスバーの本数が実際に進めるページ数と常に一致するようにした（記録がない場合はイントロと空ページの2本）。

## v16.18

- Build fix: the app-icon preview in Settings applied `.resizable()` after `.id()`, which erased the Image type; modifiers reordered.
- ビルド修正。設定のアプリアイコンプレビューで `.id()` の後に `.resizable()` を付けていてImage型が消えていたため、順序を直した。

## v16.17

- Custom app icons: Settings > Appearance > App Icon now offers 13 colour variants (Pink, Orange, Yellow, Emerald, Light Blue, Purple, Purple Dark, Blue, Black, Brown/Orange/Sky Blue on white, Purple Light) with previews, applied via alternate app icons. The default icon was also redrawn (light and dark).
- カスタムアイコン追加。設定＞見た目＞アプリアイコンから13色（ピンク、オレンジ、イエロー、エメラルド、ライトブルー、パープル、パープルダーク、ブルー、ブラック、ブラウン／オレンジ／スカイブルー×ホワイト、パープルライト）をプレビュー付きで選んで変更できる。デフォルトのアイコンも作り替えた（ライト／ダーク）。

## v16.16

- Gemini AI line breaks fixed: the AI rows are now final and are never re-wrapped by the built-in rules (that overlap stranded a one-character row, splitting キラキラ). Suggested breaks are validated before use — every row must be 5-12 characters, rows must be balanced, repeated katakana words must stay whole, and each AI row must already fit the lyric width — otherwise the whole suggestion is discarded and the built-in wrapping decides. The prompt now states these constraints with good/bad examples, and the break cache was versioned so previously cached bad breaks are discarded.
- Geminiの改行AIを修正。AIの行は最終形として扱い、通常の改行ルールで再び折り返さないようにした（この重なりで「キラキラ」が割れて1文字だけの行ができていた）。提案された改行は使う前に検証し、各行が5〜12文字でバランスが取れ、繰り返しのカタカナ語が割れず、各行が歌詞の幅に収まる場合だけ採用する。そうでなければ提案全体を捨てて通常ルールで決める。プロンプトにも制約と良い例・悪い例を明記し、改行キャッシュのバージョンを上げて以前の悪いキャッシュを破棄した。

## v16.15

- Replay redesigned: nine pages, each with its own layout and colours (intro collage, yellow total-minutes page, listening-days calendar with streak, full-bleed top artist, white best-5 chart, album shelf, listening-type page, peak-hour chart with most-played day, receipt-style summary), casual copy throughout, per-page BGM, progress and share kept.
- リプレイを再デザイン。9ページそれぞれ違うレイアウトと色にした（イントロのコラージュ、黄色の合計時間ページ、聴いた日のカレンダーと連続記録、全画面のトップアーティスト、白地のベスト5、アルバム棚、聴き方タイプ、ピーク時間帯のグラフといちばん聴いた日、レシート風まとめ）。文言はだよ口調にし、ページごとのBGM・プログレス・共有はそのまま。

## v16.14

- Home Replay card: "Replay'26" now stays on one line and the listening-time subtitle is shown in full instead of truncating.
- ホームのReplayカードで「Replay'26」が改行されず、聴いた時間のサブタイトルも省略されずに全部表示されるようにした。
- Replay story BGM now changes per page: the top artist's most-played song on their page, a run up the ranking (#5 to #1) on the top-songs page, a song from the top album, and the top song elsewhere, crossfading on the separate player.
- リプレイのBGMがページごとに変わるようにした。トップアーティストのページではそのアーティストの一番聴いた曲、トップソングのページでは5位から1位へ順に、トップアルバムのページではそのアルバムの曲、それ以外では1位の曲を、別プレイヤーでクロスフェードしながら再生する。

## v16.13

- New app icon (light and dark variants; dark follows the iOS 18 dark icon appearance).
- アプリアイコンを新しくした（ライト／ダークの2種。ダークはiOS 18のダークアイコン表示に対応）。

## v16.12

- Repeat-one rebuilt: the end is now also detected from the playback clock near the track's end (some streams never post the end notification and just sit paused), and restarting seeks the same player item back to zero instead of resolving and downloading the track again.
- リピート（1曲）を再構築。曲の終わり付近を再生クロックでも検知するようにし（終了通知が来ず末尾で止まるストリームがあるため）、再開は曲を取り直さず同じアイテムを先頭へシークする形にした。

## v16.11

- Replay share sheet: the popup is now a compact height instead of full-screen, and the card preview shows on the first open (the sheet now presents only after the image has rendered).
- リプレイの共有ポップアップを全画面ではなくコンパクトな高さにし、カードのプレビューが初回から表示されるようにした（画像の描画が終わってからシートを表示する）。

## v16.10

- Replay story BGM: the year's top song plays quietly on a separate player (main queue and play log untouched; main playback pauses and resumes). Fixed progress bars still animating after skipping a page. Story text is now in a polite tone, and rounded font is kept only for the big minutes number.
- リプレイのストーリーにBGMを追加。今年一番聴いた曲を別のプレイヤーで小さく再生する（メインのキューと再生記録には影響なし。再生中だった曲は一時停止して閉じると再開）。ページを飛ばしたあと前のプログレスバーが動き続ける問題を修正。ストーリーの文言を丁寧な言い方にし、丸みのあるフォントは大きな分数の数字だけにした。

## v16.9

- LyricFlow Replay: a large Replay card in the home pickup section opens a full-screen yearly story (intro, total listening time, top artist, top songs, top albums, summary) with progress bars, tap/swipe navigation, plenty of haptics, and a share button that renders the current page as a card image to save or share. Lyrics background: highly saturated artwork colours of any hue are soft-capped and lyrics mode sits slightly darker, without desaturating less saturated colours. When the highlight moves to the composer credits, the last lyric line's highlight clears (size and sharpness unchanged). The interlude dots' finale contraction starts slightly later so there is no gap before the next lyric (spacing and movement unchanged). Optional Gemini Flash-Lite AI line breaks for long Japanese lyric lines (API key and model name in Settings, one request per song, cached on disk, built-in rules when unavailable). Lyrics stay loaded when the player is closed and reopened. Search genre cards take their background colour from the genre playlist's artwork, cached until the artwork changes.
- LyricFlow Replay：ホームのピックアップにある大きなReplayカードから、年間リプレイの全画面ストーリー（イントロ、合計時間、トップアーティスト、トップソング、トップアルバム、まとめ）を開けるようにした。プログレスバー、タップ／スワイプ移動、多めの触覚フィードバック、現在のページをカード画像にして保存・共有できる共有ボタン付き。歌詞背景は、色相を問わず彩度の高い色を抑えて歌詞モードを少し暗くし、彩度の低い色はそのままにした。作成者クレジットにハイライトが移ったら、最後の歌詞行のハイライトだけ消える（大きさと鮮明さはそのまま）。間奏ドットの最後の収縮の開始を少し遅らせ、次の歌詞までの空白をなくした（間隔と動きはそのまま）。長い日本語歌詞の改行位置をGemini Flash-Liteに決めさせる任意機能（APIキーとモデル名は設定、曲ごとに1回だけ取得してキャッシュ、使えない場合は通常ルール）。プレイヤーを閉じて開き直しても歌詞は読み込み直しにならない。検索のジャンルカードの背景色はジャンルのプレイリストのジャケット色に合わせ、ジャケットが変わるまでキャッシュする。

## v16.8

- Japanese lyric lines now break at a space when four or more characters follow it. Smoother interlude-dot contraction before the finale (finale unchanged).
- 日本語の歌詞で、空白のあとに4文字以上あるときはその空白で改行するようにした。最後の収縮以外の3点ドットの収縮を滑らかにした（最後の収縮はそのまま）。

## v16.7

- PetitLyrics synced lyrics implemented (line-sync, word-sync when served); smaller top-song title and artist text on the artist page.
- プチリリの同期歌詞を実装（行同期、文字同期が返る曲は文字同期）。アーティストページのトップソングの曲名とアーティスト名を小さくした。

## v16.6

- Require an artist match for LRCLIB lyrics when the artist name is non-ASCII, so a same-title song with the same duration is not adopted.
- アーティスト名が非ASCIIのときはLRCLIB歌詞にアーティスト一致を必須にし、同名・同尺の別曲を拾わないようにした。

## v16.5

- Block credit lines in lyrics.
- クレジット行を除外。

## v16.4

- Radio Your Mixes layout, filtered mixes, lyric wrap, dot spacing.
- ラジオ並び、改行、ドット間隔。

## v16.3

- Repeat-one restarts; palette adapts to artwork.
- リピート、ジャケ写に応じた色抽出。

## v16.2

- Previous track; small artwork colours dropped.
- 前の曲、面積の小さい色を除外。

## v16.1

- English lyrics translation; radio title aligned.
- 英語歌詞の翻訳、ラジオタイトル位置。

## v16.0

- Finale dot spacing restored; no orphan first lyric row.
- 最後の収縮の間隔を戻し、歌詞1行目の孤立を防止。

## v15.9

- Remove small radio navigation title.
- 小さいラジオの文字を削除。

## v15.8

- Radio uses official YouTube Music playlists; background darkened.
- ラジオを公式プレイリストに、背景を少し暗く。

## v15.7

- No forced lyric line breaks at pauses.
- 歌詞の強制改行を廃止。

## v15.6

- Custom EQ presets show accent-colour checkmark.
- カスタムプリセットにアクセントカラーのチェック。

## v15.5

- Background saturation slider; lyrics mode persists across player reopen.
- 背景の彩度スライダー、歌詞モード保持。

## v15.4

- EQ curve points drag directly like Spotify; wider dot spacing when swollen; history hidden until scroll; repeat-one reloads track.
- EQカーブを直接ドラッグ、ドット間隔拡大、履歴はスクロールまで非表示、リピート1曲修正。

## v15.3

- Wired, USB and AirPlay outputs use headphones icon.
- 有線・USB・AirPlayはheadphonesアイコン。

## v15.2

- Library icon, motion label, EQ curve, SelfCover lyrics, search favorites, dots clip, background brightness.
- ライブラリアイコン、モーション表記、EQカーブ、SelfCover歌詞、検索お気に入り、ドット見切れ、背景明るさ。

## v15.1

- Transport gaps, lyrics guard, album navigation, artist page alignment.
- 再生コントロール上下幅、歌詞マッチ、アルバム遷移、アーティストページ位置。

## v15.0

- Artwork matching stricter.
- ジャケ写マッチ厳格化。

## v14.9

- Radio redesign, player spacing.
- ラジオ作り直し、プレイヤー隙間。

## v14.8

- Cascade delay, dots finale width and smoothness.
- 歌詞の遅れ、ドット最後の広がりと滑らかさ。

## v14.7

- Bluetooth icon smaller.
- Bluetoothアイコン小さく。

## v14.6

- Bluetooth icon from original transparent PNG.
- Bluetoothアイコン原画差し替え。

## v14.5

- Bluetooth speaker icon from supplied image.
- Bluetoothスピーカーアイコン。

## v14.4

- Radio icon clipping, dots hold and smoothness.
- ラジオ端切れ、ドットのタメと滑らかさ。

## v14.3

- Album and playlist toolbar colours unified.
- アルバム・プレイリストのボタン色統一。

## v14.2

- Dots centre anchored, tab icon fit.
- ドット中心固定、タブアイコン調整。

## v14.1

- Highlight focus drift fix.
- ハイライト固定ずれ修正。

## v14.0

- English-only lines untranslated, mixed lines keep English.
- 英語のみ行は翻訳なし、混在行は英語そのまま。

## v13.9

- Translation button state colour, dots centre fixed.
- 翻訳ボタン色変化、ドット中心固定。

## v13.8

- Artist pinned card overlap fix, menu colour.
- ピン留め重なり修正、…ボタン色統一。

## v13.7

- Translation gap no longer shifts highlight position.
- 翻訳オンでもハイライト位置が変わらないよう修正。

## v13.6

- Dolby mark opacity.
- Dolbyロゴ不透明度を合わせた。

## v13.5

- Dots centre restored.
- ドット中心を戻した。

## v13.4

- Dots less protruding.
- ドットを右へ。

## v13.3

- Line-only lyrics full highlight.
- 行同期は最初から全ハイライト。

## v13.2

- Tab setting moved to appearance.
- タブ設定を見た目へ移動。

## v13.1

- Repeat-one restart fix.
- 1曲リピート修正。

## v13.0

- Motion search by title.
- モーション検索を曲名に。

## v12.9

- No translation gap when off.
- 翻訳オフで隙間なし。

## v12.8

- Clearer motion toggle labels.
- 設定文言を明確化。

## v12.7

- Tab icons height aligned to home.
- タブアイコンの高さをホームに合わせた。

## v12.6

- Radio/library icons larger.
- ラジオ・ライブラリアイコン拡大。

## v12.5

- Artist nav black.
- ナビを黒に統一。

## v12.4

- Hide artist nav title, white tint.
- アーティスト名非表示、色統一。

## v12.3

- Artist logo block lower.
- ロゴ以下を下げた。

## v12.2

- Provider picker options.
- 取得元にMusixmatch・プチリリ追加。

## v12.1

- Marquee fade out early.
- マーキーぼかしを早めに消す。

## v12.0

- PetitLyrics provider attempt.
- プチリリ取得を追加。

## v11.9

- Musixmatch lyrics provider.
- Musixmatchから歌詞取得。

## v11.8

- Artist hero taller.
- アーティストヒーローを拡大。

## v11.7

- Settings pushed, no done button.
- 設定はプッシュ遷移、完了ボタン削除。

## v11.6

- Duration never overwritten by item.
- 再生時間の上書き禁止。

## v11.5

- Motion artwork logging and extraction.
- モーション取得を強化。

## v11.4

- Settings expanded.
- 設定項目を大幅追加。

## v11.3

- Settings as pushed page.
- 設定を戻るボタン付きページに。

## v11.2

- Lyrics transition faster.
- 歌詞遷移を速く。

## v11.1

- Radio artwork.
- ラジオにジャケ写。

## v11.0

- Radio mixes redesigned.
- ラジオを再デザイン。

## v10.9

- Tab icons larger.
- タブアイコンを大きく。

## v10.8

- Fix release card overflow.
- 新着カードのはみ出し修正。

## v10.7

- Motion artwork in player.
- 動くアートワークを追加。

## v10.6

- Tab icons aligned to home icon size.
- タブアイコンをホーム基準で整列。

## v10.5

- Marquee left fade only while scrolling.
- スクロール中だけ左端をぼかす。

## v10.4

- Tab icons same size and alignment.
- タブアイコンの大きさと位置を統一。

## v10.3

- Revert icon.
- アイコンを戻した。

## v10.2

- New releases icon alignment.
- 新着アイコンを揃えた。

## v10.1

- Radio tab renamed in Japanese.
- ラジオタブの名前を日本語に。

## v10.0

- Duration from metadata, itag 140 preferred.
- 再生時間はメタデータ優先、itag 140優先。

## v9.9

- EQ Q 1.4, dynamic headroom, envelope limiter.
- EQのQ値・ヘッドルーム・リミッター改善。

## v9.8

- Settings as full-screen page.
- 設定を全画面ページに。

## v9.7

- Artist logo lower.
- アーティストロゴを下に。

## v9.6

- Background colours drift slowly again, more colours.
- 背景色はゆっくり移動、色数を増加。

## v9.5

- Radio tab with mixes in the centre.
- 真ん中にRadioタブ（ミックス）を追加。

## v9.4

- Settings grouped card layout with search.
- 設定をカード型レイアウト＋検索に。

## v9.3

- Translation settings build fix.
- 翻訳設定のビルド修正。

## v9.2

- Settings build fix.
- 設定のビルド修正。

## v9.1

- Search tab setting build fix.
- 検索タブ設定のビルド修正。

## v9.0

- Separate search tab can be turned off in settings.
- 検索タブを分けるか設定で選べます。

## v8.9

- Rebuild after runner failure.
- 再ビルド。

## v8.8

- Hi-res (high-frequency enhancement) toggle.
- ハイレゾ（高域補完）を追加。

## v8.7

- Spatial audio (stereo widening) toggle in EQ settings.
- 空間オーディオ（ステレオ拡張）を追加。

## v8.6

- Swipe up in lyrics mode hides controls.
- 歌詞モードで上にスワイプするとコントロールを隠します。

## v8.5

- Liquid Glass copied toast.
- コピー完了をLiquid Glassカードに。

## v8.4

- Translation size and opacity settings.
- 翻訳のサイズと濃さの設定。

## v8.3

- Duration and stale translation fixes.
- 長さと翻訳の混入を修正。

## v8.2

- Bluetooth route icon fixed.
- Bluetoothアイコンを修正。

## v8.1

- Checkmark on the selected EQ preset.
- 選択中のプリセットにチェックマーク。

## v8.0

- EQ boosts are audible again.
- イコライザの効きを戻しました。

## v7.9

- Artist logo and play button over the photo.
- ロゴと再生ボタンをアー写の上に。

## v7.8

- Artist photo bottom edge dissolves earlier.
- アー写の下端を早めに溶かします。

## v7.7

- No overlay at the top of artist pages.
- アーティストページ上部の被せを消しました。

## v7.6

- Previous/next button size fixed.
- 前へ・次への大きさを修正。

## v7.5

- Translation row height reserved; focus stays put.
- 翻訳で固定位置がずれないよう修正。

## v7.4

- Translation button toggles directly; translation retriggers.
- 翻訳ボタンで直接切り替え。

## v7.3

- Translation button position adjusted.
- 翻訳ボタンの位置を調整。

## v7.2

- Translate symbol for the translation button.
- 翻訳アイコンを変更。

## v7.1

- Translation menu as a popover.
- 翻訳メニューをポップオーバーにしました。

## v7.0

- Translation button visible again.
- 翻訳ボタンが表示されるよう修正。

## v6.9

- Plain previous/next buttons, no animation.
- 前へ・次へを通常のボタンに戻しました。

## v6.8

- EQ distortion fix with extra headroom.
- イコライザの音割れを修正。

## v6.7

- Background colours follow artwork area share.
- 背景色をジャケットの面積比に寄せました。

## v6.6

- Smaller background pulse.
- 背景の鼓動を小さくしました。

## v6.5

- Build fix.
- ビルド修正。

## v6.4

- Build fix.
- ビルド修正。

## v6.3

- Translation build fix.
- 翻訳のビルド修正。

## v6.2

- Translation button above the seek bar for foreign lyrics.
- 外国語歌詞のときシークバー上に翻訳ボタン。

## v6.1

- Tap lyrics button in lyrics mode for translation menu.
- 歌詞モードで歌詞ボタンをタップすると翻訳メニュー。

## v6.0

- Translation from the lyrics button long-press menu.
- 歌詞ボタン長押しで翻訳を表示。

## v5.9

- Translation toggle button in the player.
- プレイヤーに翻訳ボタン。

## v5.8

- Translation build fix.
- 翻訳のビルド修正。

## v5.7

- Optional lyric translation under each line.
- 歌詞の下に翻訳を表示できるようにしました。

## v5.6

- Lyrics button greyed out when a song has no lyrics.
- 歌詞がない曲では歌詞ボタンをグレーアウトします。

## v5.5

- Gradual blur at the bottom of artist photos.
- アーティスト写真の下部を少しずつぼかします。

## v5.4

- Artist photo tint only at the very bottom.
- アーティスト写真の色被せを下端だけにしました。

## v5.3

- Lyrics fill the screen when controls hide, without shifting.
- コントロール非表示時に歌詞が下まで広がります。

## v5.2

- Interlude dots centred on the middle dot.
- 間奏ドットの中心を真ん中のドットにしました。

## v5.1

- Gentler colour migration per kick.
- 鼓動ごとの色の移動を小さくしました。

## v5.0

- Rounder latest-release card.
- 最新リリースカードの角丸を強めました。

## v4.9

- Artist photo blur without the elliptical mask.
- 楕円マスクをやめました。

## v4.8

- Artist photo blur matches Apple Music web's elliptical mask.
- アーティスト写真のぼかしをApple Music Webと同じ楕円マスクにしました。

## v4.7

- Artist photo bottom blends with blur only.
- アーティスト写真の下部はぼかしのみで馴染ませます。

## v4.6

- Smaller, lighter info and favourite icons on artist pages.
- アーティストページのアイコンを小さく細くしました。

## v4.5

- Slightly smaller artist logo.
- アーティストロゴを少し小さくしました。

## v4.4

- Artist photo reaches the top edge with no blur or gradient.
- アーティスト写真を一番上まで表示し、上部のぼかしとグラデーションを削除しました。

## v4.3

- No layout shift when controls hide.
- コントロール表示切替でUIが上下しないようにしました。

## v4.2

- Track duration no longer doubled.
- 曲の長さが2倍になる問題を修正しました。

## v4.1

- Non-lyrics background is the plain dominant-colour gradient again.
- 通常時の背景を単色グラデーションに戻しました。

## v4.0

- Non-lyrics background back to the earlier look.
- 歌詞モード以外の背景を以前の見た目に戻しました。

## v3.9

- Brighter background.
- 背景を明るくしました。

## v3.8

- Interlude dots anchored on their peak centre.
- 間奏ドットの中心を最大時の中心に固定しました。

## v3.7

- Background colours migrate with each kick.
- 鼓動のたびに背景の色が少しずつ移動します。

## v3.6

- Smaller background pulse.
- 背景の鼓動を小さくしました。

## v3.5

- EQ headroom and soft limiter, preamp, custom presets, album artwork on cards and rows.
- 音割れ防止、基準音量、カスタムプリセット、ジャケット表示を改善しました。

## v3.4

- Faders glide when presets change.
- プリセット変更時にフェーダーが滑らかに動きます。

## v3.3

- DAW-style EQ faders.
- イコライザをDAW風フェーダーにしました。

## v3.2

- 10-band equalizer.
- イコライザを10バンドにしました。

## v3.1

- Credits line format.
- クレジット表記を整えました。

## v3.0

- Strip English credit lines from lyrics headers.
- 英語のクレジット行を歌詞から除きました。

## v2.9

- Background pulse now follows kick onsets.
- 背景の反応をキックの立ち上がりに合わせました。

## v2.8

- Medium lyrics and queue icons.
- 歌詞・キューのアイコンをMediumにしました。

## v2.7

- Library menu: playlists, artists, albums, songs.
- ライブラリのメニューをプレイリスト・アーティスト・アルバム・曲にしました。

## v2.6

- Taller library menu rows.
- ライブラリのメニュー行を広くしました。

## v2.5

- Lyrics and queue icons back to regular weight.
- 歌詞・キューのアイコンを通常の太さに戻しました。

## v2.4

- Show a "copied" toast sliding up from the bottom when copying the error log.
- Fetch audio in smaller ranges (256 KB, halving on 403) since googlevideo refuses 1 MB ranges.
- エラーログをコピーしたとき、下から「コピーしました」が出るようにしました。
- 音声ダウンロードの範囲を小さくしました（256KB、403ならさらに半分）。

## v2.3

- Evenly spaced the Bass Booster numbers under the slider.
- Bass Boosterの数字の間隔を均等にしました。

## v2.2

- Bass Booster now steps by 2 dB (0/2/4/6/8/10/12), and EQ presets set it too.
- Bass Boosterを2dB刻み（0/2/4/6/8/10/12）にし、EQプリセットでも設定されるようにしました。

## v2.1

- Fix audio download 403 with ranged fetching.
- 音声ダウンロードの403を修正しました。

## v2.0

- Bold lyrics and queue icons.
- 歌詞・キューのアイコンをBoldにしました。

## v1.99

- Bolder lyrics and queue icons.
- 歌詞・キューのアイコンを太くしました。

## v1.98

- Previous/next triple-arrow animation.
- 前へ・次への3つ矢印アニメーションを追加しました。

## v1.97

- Previous/next buttons bounce when tapped.
- 前へ・次へボタンが跳ねるようになりました。

## v1.96

- Bluetooth speaker icon in the player.
- Bluetooth接続時にスピーカーマークが出るようになりました。

## v1.95

- Wired headphones icon in the player.
- 有線接続時にヘッドフォンマークが出るようになりました。

## v1.94

- Bass Booster slider with snap steps and haptics.
- Bass Boosterスライダーを追加しました。

## v1.93

- Settings list restyled after Spotify.
- 設定リストをSpotify風にしました。

## v1.92

- More equalizer presets.
- イコライザのプリセットを増やしました。

## v1.91

- Background now reacts to the kick: direct streams are preferred so the audio tap works.
- Mixer-style vertical equalizer sliders.
- 背景がキックに反応するようになりました。イコライザをミキサー型にしました。

## v1.90

- Removed the audio quality label from the player.
- プレイヤーの音質表示を消しました。

## v1.89

- Settings pages build fix.
- 設定ページのビルドエラーを直しました。

## v1.88

- Settings pages build fix.
- 設定ページのビルドエラーを直しました。

## v1.87

- Settings pages build fix.
- 設定ページのビルドエラーを直しました。

## v1.86

- Settings pages build fix.
- 設定ページのビルドエラーを直しました。

## v1.85

- Settings pages build fix.
- 設定ページのビルドエラーを直しました。

## v1.84

- Settings pages split for the compiler.
- 設定ページを分割しました。

## v1.83

- Build fix for settings pages.
- 設定ページのビルドエラーを直しました。

## v1.82

- Lyrics fill the screen again when controls auto-hide.
- コントロールが消えたときに歌詞が下まで表示されるようになりました。

## v1.81

- Settings is now a list with pages, plus a 5-band equalizer; audio quality shown in the player.
- 設定をリスト型のページ分けにし、5バンドのイコライザを追加。プレイヤーに音質を表示します。

## v1.80

- Separate audio quality settings for Wi-Fi and cellular.
- 音質の設定をWi-Fiとモバイル通信で分けました。

## v1.79

- Dolby mark frame matches its actual aspect.
- Dolbyのロゴの枠を実際の比率に合わせました。

## v1.78

- Dolby Atmos label back to original size.
- Dolby Atmosの表示を元の大きさに戻しました。

## v1.77

- Lyrics and artwork no longer shift when controls auto-hide.
- 再生コントロールが消えるときに歌詞とジャケットが下がる問題を直しました。

## v1.76

- Dolby Atmos label 1.25x larger.
- Dolby Atmosの表示を1.25倍大きくしました。

## v1.75

- Bass pulse much stronger in lyrics mode.
- 歌詞モードの低音の反応を強くしました。

## v1.74

- Dolby mark height matches the D cap height.
- Dolbyのロゴの高さをDの上端と下端に合わせました。

## v1.73

- Dolby mark aligned with the wordmark.
- Dolbyのロゴの位置と大きさを文字に合わせました。

## v1.72

- Outside lyrics mode the background is the plain v1.18 gradient again.
- 歌詞モード以外の背景をv1.18のグラデーションに戻しました。

## v1.71

- Bass pulse only in lyrics mode, stronger there; no pulse outside lyrics mode.
- 低音の反応は歌詞モードの時だけにしました。

## v1.70

- Stronger bass pulse outside lyrics mode; lyrics-mode background unchanged.
- 歌詞モード以外の背景だけ低音の反応を強くしました。歌詞モードの背景はそのままです。

## v1.69

- Dolby mark sized to match the wordmark.
- Dolbyのロゴの大きさを文字に合わせました。

## v1.68

- Pale washed-out colours no longer become background pools.
- 白っぽい色が背景に出ないようになりました。

## v1.67

- Mini player artist name no longer truncates early.
- ミニプレイヤーのアーティスト名が途中で切れる問題を直しました。

## v1.66

- iPad landscape: the highlighted lyric sits level with the artwork centre.
- Dolby mark replaced with the cropped logo image.
- iPad横向きでは、ハイライト位置がジャケットの真ん中あたりになりました。
- Dolbyのロゴを切り取った画像に差し替えました。

## v1.65

- Device name centred between the route glyph and the bottom edge.
- デバイス名をマークと下端の真ん中にしました。

## v1.64

- Favourite toggle from the system Now Playing controls (lock screen / Dynamic Island where shown).
- システムの再生コントロールからお気に入りできるようになりました。

## v1.63

- Narrower gap between Dolby and Atmos; Atmos at medium weight.
- DolbyとAtmosの間隔を狭め、Atmosの太さを中間にしました。

## v1.62

- Fixed the Dolby double-D mark, which was drawn facing the wrong way.
- Dolbyのロゴマークの向きを直しました。

## v1.61

- Dolby in semibold, Atmos in regular, matching the wordmark weights.
- Dolbyを太め、Atmosを細めにしてロゴの太さに合わせました。

## v1.60

- The Dolby Atmos label matches Apple Music: plain logo and text, no pill background.
- Dolby AtmosラベルをApple Musicと同じ、背景なしのロゴと文字だけにしました。

## v1.59

- The Dolby Atmos label now carries the double-D mark.
- Dolby Atmosラベルにロゴマークを付けました。

## v1.58

- A Dolby Atmos label appears under the seek bar while AirPods are the output.
- AirPods接続中はシークバーの下にDolby Atmosのラベルを表示するようになりました。

## v1.57

- Audio quality option in Settings: high, standard, or low (data saving). Applies from the next track.
- 設定に音質オプション（高音質／標準／低音質）を追加しました。次の曲から反映されます。

## v1.56

- iPad landscape: artwork and controls on the left, lyrics on the right, like Apple Music.
- iPad横向きでは、左にジャケットと操作、右に歌詞を表示するようになりました。

## v1.55

- Fixed the backup file picker refusing to open the exported file.
- バックアップのファイル選択で、書き出したファイルを開けない問題を直しました。

## v1.54

- Restored the removal of a lone composer-name or credit line at the start of the lyrics, lost in the v1.51 rollback.
- v1.51の巻き戻しで消えていた、歌詞先頭の作曲者名・クレジット行の除去を戻しました。
- iPad support: the app now runs full-screen on iPad, in portrait and landscape.
- iPadに対応しました。iPadで全画面表示になり、縦向き・横向きの両方で使えます。

## v1.53

- If HLS playback keeps failing, playback falls back to a direct audio stream.
- HLS再生が失敗し続ける場合、直接の音声ストリームに切り替えるようになりました。

## v1.52

- When playback fails because a stream URL went stale, a fresh stream is fetched and playback retries automatically.
- ストリームURLが古くなって再生に失敗したとき、新しいストリームを取得して自動で再試行するようになりました。

## v1.51

- Restored the v1.31 background and lyrics behaviour, keeping only the fix for near-monochrome artwork forcing extra colours.
- v1.31の背景と歌詞の挙動に戻し、ほぼ単色のジャケットで色を無理に増やさない修正だけを残しました。

## v1.50

- Background colours are muted and calmer, closer to Apple Music.
- 背景の色を落ち着いたトーンにし、Apple Musicに近づけました。

## v1.49

- Smoother lyrics motion: the background animation runs at a lower frame rate so it no longer fights the lyrics.
- 歌詞の動きを滑らかにしました。背景アニメーションのフレームレートを下げ、歌詞と競合しないようにしています。

## v1.48

- Lyrics mode is back to the generated colour background, with the improved colour extraction.
- 歌詞モードは生成色の背景に戻り、色抽出の改善が反映されています。

## v1.47

- Balanced the two backgrounds: brighter outside lyrics mode, calmer inside it.
- 2つの背景の明るさを調整しました。歌詞モードでないときは明るく、歌詞モードでは落ち着いた明るさに。

## v1.46

- A leading lyric line that is just the composer's name is removed.
- 歌詞の先頭にある作曲者名だけの行を取り除くようになりました。

## v1.45

- Lyrics mode now uses the blurred artwork as its background, swelling gently with the bass.
- 歌詞モードの背景をぼかしジャケットにし、低音に合わせて小さく膨らむようになりました。

## v1.44

- Outside lyrics mode, the background is back to the plain dominant-colour gradient from before the blurred artwork.
- 歌詞モードでないときの背景を、ぼかしジャケットになる前の色グラデーションに戻しました。

## v1.43

- Background colours are now extracted from a blurred copy of the artwork, like the non-lyrics background.
- 背景の色を、歌詞モードでないときのぼかしと同じように、ぼかしたジャケットから抽出するようになりました。

## v1.42

- Vivid accent colours in the artwork are picked for the background even when they cover a small area.
- ジャケットの鮮やかな差し色は、面積が小さくても背景の色に選ばれるようになりました。

## v1.41

- Washed-out colours are excluded from the background more strongly.
- くすんだ色の背景からの除外をさらに強くしました。

## v1.40

- The player background is brighter overall.
- プレイヤー背景を全体的に明るくしました。

## v1.39

- Pale, washed-out colours no longer become background pools when the artwork has real colours.
- ジャケットにしっかりした色があるとき、淡くくすんだ色は背景に使わないようになりました。

## v1.38

- Shades of one hue are treated as a single background colour even when their brightness differs a lot.
- 明るさが大きく違っても、同じ色合いの濃淡は背景の1色として扱うようになりました。

## v1.37

- Fixed the player layout breaking sideways after the background change.
- 背景変更でプレイヤーのレイアウトが横に崩れる問題を直しました。

## v1.36

- Artwork with few colours no longer has extra colours forced out of it; shades of one hue stay one colour.
- 色の少ないジャケットから無理に色を増やさないようになりました。同じ色合いの濃淡は1色として扱います。

## v1.35

- The background now moves with the player when it is dragged closed, instead of separating from the content.
- プレイヤーを閉じるとき、背景が中身と分離せず一緒に動くようになりました。

## v1.34

- Near-white no longer becomes a background colour.
- 白に近い色は背景の色に使わないようになりました。

## v1.33

- More colours are taken from the artwork (up to eight), and each colour's pool size matches how much of that colour the artwork contains.
- ジャケットから取る色を最大8色に増やし、各色の大きさがジャケット内のその色の量に合うようになりました。

## v1.32

- Outside lyrics mode the background is the plain blurred artwork again; the wandering colours are for lyrics mode. The bass pulse is stronger. Code comments were tidied up.
- 歌詞モードでないときの背景はジャケットのぼかしに戻し、動き回る色は歌詞モード用にしました。低音の脈打ちを強くし、コード内のコメントも整理しました。

## v1.31

- The background colours drift a little more slowly.
- 背景の色の動きを少しだけゆっくりにしました。

## v1.30

- The background pulse now reacts mainly to low frequencies, like the kick drum and bass.
- 背景の脈打ちが、バスドラや低音に主に反応するようになりました。

## v1.29

- Outside lyrics mode, the player background is blurred further.
- 歌詞モードでないときは、プレイヤー背景をさらにぼかすようになりました。

## v1.28

- Same morphing background as v1.27, with the code split up so it compiles (v1.27 failed to build).
- v1.27と同じ変形背景で、ビルドが通るようにコードを分割しました（v1.27はビルド失敗）。

## v1.27

- Background colour pools now morph continuously instead of keeping a fixed ellipse shape.
- 背景の色の塊が、固定の楕円ではなく形を変え続けるようになりました。

## v1.26

- Background pools no longer show ellipse-shaped edges, and vivid artwork colours (like neon) come through stronger instead of washing out.
- 背景の色の塊に楕円の輪郭が出なくなり、ネオンのような鮮やかな色が薄まらずに出るようになりました。

## v1.25

- Rebuilt the generated background: each colour now wanders freely on its own slow path with soft gradient boundaries, instead of fixed shapes rotating as layers (which also showed hard diagonal edges).
- 生成背景を作り直しました。各色が決まった形を持たず、柔らかいグラデーションの境界で自由に動き回ります。斜めの境目も出なくなります。

## v1.24

- The generated background is closer to the real app: mostly muted dark tones, with smaller elongated vivid streaks instead of big bright round pools.
- 生成背景を本家に寄せました。全体は落ち着いた暗めの色調で、鮮やかな色は小さめの細長い流れになります。

## v1.23

- Fixed hard diagonal edges appearing in the generated background while its colour layers rotate.
- 生成背景の回転で斜めの境目が見えてしまう問題を直しました。

## v1.22

- The generated background's colours now wander slowly like marble and pulse slightly with the music.
- 生成背景の色がゆっくり動き回り、音に合わせて小さく脈打つようになりました。

## v1.21

- The generated player background now drifts slowly like marble, the way the real app's does.
- 生成背景が、本家のようにゆっくりマーブル状に動くようになりました。

## v1.20

- The player background now generates soft pools from the artwork's colour palette, rearranged Apple Music-style, instead of simply blurring the cover.
- プレイヤーの背景が、ジャケットの色を取り出して配置し直すApple Music風の生成背景になりました。

## v1.19

- The player background is now the album artwork itself, blown up and heavily blurred Apple Music-style, instead of a flat dominant-colour gradient.
- プレイヤーの背景が、単色グラデーションから、ジャケットを大きくぼかしたApple Music風の背景になりました。

## v1.18

- Premium-only tracks now fall back to a matching upload even when signed in with a non-Premium account, and when the track was saved before it was flagged unavailable.
- Premium限定の曲は、Premiumでないアカウントでログイン中でも、また以前に保存された曲でも、別音源への差し替えで再生できるようになりました。

## v1.17

- Premium-only (greyed-out) tracks now play from a matching ordinary YouTube upload of the same recording when signed out, instead of failing.
- Premium限定で再生できない曲は、未ログイン時は同じ音源の通常のYouTube動画から再生するようになりました。

## v1.16

- Search now digs into album tracklists for songs YouTube Music search never surfaces, and album pages show the full tracklist including greyed-out (Premium-only) tracks, dimmed.
- 検索で出てこない曲をアルバムの中身から掘り出して表示するようになりました。アルバムページではPremium限定などで再生できない曲も、薄く表示した上で全曲表示します。

## v1.15

- The volume bar now glides smoothly when the volume is changed with the hardware buttons instead of jumping in steps.
- 音量ボタンで音量を変えたとき、音量バーが段々に飛ばず滑らかに動くようになりました。

## v1.14

- The composer credits now lose their blur as soon as the last lyric line arrives, and their size no longer changes when the highlight reaches them.
- 作成の文字は最後の歌詞が来た時点でぼかしが外れるようになり、ハイライトが来ても大きさが変わらなくなりました。

## v1.13

- When the highlight moves to the composer credits, the last lyric line now only loses its highlight instead of shrinking and blurring.
- 作成者にハイライトが移るとき、最後の歌詞は小さくなってぼかされるのではなく、ハイライトだけが消えるようになりました。

## v1.12

- Equalised the player's title block spacing: the gap to the artwork and the gap to the seek bar are now the same.
- プレイヤーの曲名群とジャケットの間隔、シークバーとの間隔を同じ幅にしました。

## v1.11

- The artist photo is now shown at its own aspect ratio with nothing cropped off the top or bottom, like Apple Music.
- アーティスト写真を、Apple Musicと同じく上下を切り取らず本来の比率で表示するようにしました。

## v1.10

- Fixed a different artist photo flashing briefly when opening an artist page for the first time.
- 初めて開くアーティストページで、一瞬だけ違うアーティスト写真が表示される問題を直しました。

## v1.9

- Long titles now loop around instead of scrolling back: the text repeats with a gap and wraps seamlessly. The edge fade is a fixed 30 pt at both edges throughout the scroll.
- 長い曲名などのスクロールが、逆走せずに一周して戻るループになりました。端のぼかしはスクロール中ずっと両端30ptで固定です。

## v1.8

- Lowered the player's control block (seek bar and below) by 11 pt so the device name under the output button ends 3 pt above the bottom edge.
- プレイヤーの操作ブロック（シークバー以下）を11pt下げ、出力ボタン下のデバイス名の下端が画面下から3ptになるようにしました。

## v1.7

- Tightened the spacing above and below the release year on the album page, so the buttons and track list sit higher.
- アルバムページのリリース年の上下の余白を狭め、ボタンと曲一覧が上に来るようにしました。

## v1.6

- The bundle identifier changed from com.moppi.lyricflow to com.lyricflow.app, so this installs as a separate app with fresh data. Use the data export in v1.5.2 or later to move your library, settings and YouTube sign-in over.
- A backup file shared to LyricFlow from Files or another app can now be imported directly, without opening Settings.
- Bundle IDをcom.moppi.lyricflowからcom.lyricflow.appに変更しました。別アプリとしてインストールされ、データは初期状態になります。v1.5.2以降のデータ書き出しで、ライブラリ・設定・YouTubeログインを引き継いでください。
- バックアップファイルをファイルアプリなどからLyricFlowに共有すると、設定を開かなくてもそのまま読み込めるようになりました。

## v1.5.2

- Rebuild of v1.5 (the v1.5.1 build also never started due to a GitHub runner shortage). No changes.
- v1.5の再ビルドです（v1.5.1もGitHub側のランナー不足でビルドが始まりませんでした）。変更はありません。

## v1.5.1

- Rebuild of v1.5 (the first build never started due to a GitHub runner shortage). No changes.
- v1.5の再ビルドです（初回はGitHub側のランナー不足でビルドが始まりませんでした）。変更はありません。

## v1.5

- Added data export and import in Settings (Data & Info): library, search history, settings, per-track lyrics settings and the YouTube session move as one JSON file. The file contains login credentials, so keep it private.
- 設定の「データと情報」にデータの書き出し／読み込みを追加しました。ライブラリ、検索履歴、設定、曲ごとの歌詞設定、YouTubeログインを1つのJSONファイルで移行できます。ログイン情報が含まれるため、ファイルは他人に渡さないでください。

## v1.4

- Fixed lyrics from a different song with the same title being used: QQ Music and LRCLIB results now require the artist to match (or an exact title with a near-identical duration), and synced lyrics running well past the track's end are rejected.
- 同じ曲名の別の曲の歌詞が使われる不具合を修正しました。QQ MusicとLRCLIBの結果はアーティストが一致すること（または曲名が完全一致で長さもほぼ同じこと）を必須にし、曲の終わりを大きく超える同期歌詞は棄却します。

## v1.3

- When loading or playback fails while signed out, the error now notes that signing in to YouTube may fix it, with a shortcut to Settings.
- 未ログイン状態で読み込みや再生に失敗したとき、エラー表示に「YouTubeにログインすると解消する場合があります」と設定への導線を添えるようにしました。

## v1.2

- Added monthly and yearly Replay to the Library tab: total listening time, play counts, and your top songs, artists and albums. Listening is recorded on-device from this version onward; a song counts as one play after 30 seconds heard.
- ライブラリタブに月間・年間リプレイを追加しました。合計時間、再生回数、トップソング／アーティスト／アルバムを表示します。再生の記録はこのバージョンから始まり、30秒以上聴いた曲を1回として数えます。

## v1.1

- Settings now shows the current cache size next to "Clear Cache".
- The account icon at the top right of each tab now refreshes the signed-in account's photo on every launch, instead of only right after sign-in.
- 設定の「キャッシュを削除」の横に、現在のキャッシュ容量を表示するようにしました。
- 各タブ右上のアカウントアイコンが、ログイン直後だけでなく起動のたびにアカウント写真を取得し直すようにしました。

## v1.0

- Initial public release.
- 初回公開リリース。
