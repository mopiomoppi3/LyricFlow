import SwiftUI
import UIKit
import AVFoundation
import AVKit
import MediaPlayer

struct PlayerView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @State private var lyricsState: LyricsLoadState = .loading
    @State private var artistRef: ArtistRef?
    @State private var albumRef: ReleaseItem?
    @State private var showHistory: Bool = false
    @State private var showLyrics: Bool = false
    /// The drag-to-dismiss offset, owned by the overlay
    /// shell (see FullPlayerOverlay in ContentView): this
    /// view only WRITES it from the drag gesture and never
    /// reads it in its body, so drag writes no longer
    /// re-render the player.
    @Binding var dragOffset: CGFloat
    @State private var controlsHidden: Bool = false
    @State private var controlsHideTask: Task<Void, Never>? = nil
    @State private var isScrubbing: Bool = false
    @State private var isVolumeScrubbing: Bool = false
    /// The bars grow to twice their resting thickness
    /// once a touch has been held on them for half a
    /// second (the user's request); a quick scrub keeps
    /// them thin.
    @State private var seekBarThick: Bool = false
    @State private var volumeBarThick: Bool = false
    @State private var seekPressTask: Task<Void, Never>?
    @State private var volumePressTask: Task<Void, Never>?
    @State private var volumeDragFraction: Double? = nil
    @State private var scrubValue: Double = 0
    @State private var outputName: String = "iPhone"
    @AppStorage(AppSettings.airPodsNameKey) private var airPodsCustomName: String = ""
    @AppStorage(AppSettings.soundCheckKey) private var soundCheckEnabled: Bool = false
    @State private var outputIsBluetooth: Bool = false
    @StateObject private var routePickerStore = RoutePickerStore()

    /// The device's real safe-area insets, read from the
    /// window. The GeometryProxy's insets proved unstable
    /// in the overlay presentation: they described the
    /// safe rect AND the insets at once (which collapsed
    /// the layout in v0.87, artwork 297pt and everything
    /// shoved down), and they could shift mid-drag, which
    /// is what a slow drag exposed. The overlay now ignores
    /// the safe area (a truly full-bleed, constant
    /// geometry) and the layout math uses these stable
    /// window insets instead.
    private var windowInsets: UIEdgeInsets {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first?.safeAreaInsets ?? .zero
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundGradient
                VStack(spacing: 0) {
                    grabHandle
                        .opacity(controlsHidden ? 0 : 1)
                        .allowsHitTesting(!controlsHidden)
                    if let track = player.currentTrack {
                        ZStack(alignment: .topLeading) {
                            Group {
                            if showHistory {
                                historyPanel(artworkInset: artworkCornerInset(geo: geo))
                            } else if showLyrics {
                                VStack(alignment: .leading, spacing: 0) {
                                    lyricsHeader(track: track)
                                        .padding(.horizontal, artworkCornerInset(geo: geo))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .gesture(dismissDrag)
                                    LyricsView(
                                        track: track,
                                        state: lyricsState,
                                        player: player,
                                        transparentBackground: true
                                    ) { time in
                                        player.seek(to: time)
                                    }
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                            } else {
                                let layout = artworkLayout(geo: geo)
                                VStack(spacing: 0) {
                                    Spacer().frame(height: 8)
                                    // A clear placeholder: the
                                    // artwork itself is the
                                    // region's overlay (see
                                    // morphArtwork), one view
                                    // whose top-left corner
                                    // never moves.
                                    Color.clear
                                        .frame(width: layout.size, height: layout.size)
                                    Spacer().frame(height: layout.gapTop)
                                    titleBlock(track: track)
                                    Spacer().frame(height: layout.gapBottom)
                                }
                                .gesture(dismissDrag)
                            }
                            }
                            morphArtwork(track: track, bigSize: artworkLayout(geo: geo).size, inset: artworkCornerInset(geo: geo))
                            morphTitle(track: track, bigTop: 8 + artworkLayout(geo: geo).size + artworkLayout(geo: geo).gapTop, inset: artworkCornerInset(geo: geo), regionWidth: geo.size.width - 40)
                        }
                        .frame(height: max(geo.size.height - windowInsets.top - windowInsets.bottom - (controlsHidden ? 29 : 303), 0))
                        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: showLyrics)
                        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: showHistory)
                        if let error = player.errorMessage {
                            errorBanner(error)
                        }
                        // The four control sections in one
                        // block: when the lyrics-view
                        // auto-hide fires, the block's height
                        // collapses to 0 and the lyrics
                        // region above grows into the freed
                        // space — in the real app the lyrics
                        // fill the whole screen once the
                        // controls are gone; here they
                        // stopped at the old region boundary
                        // and left an empty band (the user's
                        // report). 274 = 303 - 29 (the grab
                        // row keeps its height).
                        VStack(spacing: 0) {
                            progressSection
                            transportRow
                            volumeRow
                            bottomRow
                        }
                        .frame(height: controlsHidden ? 0 : 274, alignment: .top)
                        .clipped()
                        .opacity(controlsHidden ? 0 : 1)
                        .allowsHitTesting(!controlsHidden)
                    } else {
                        Spacer()
                        Text("Nothing is loaded")
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, windowInsets.top)
                .padding(.bottom, windowInsets.bottom)
                .frame(width: geo.size.width, height: geo.size.height)
                .animation(.easeInOut(duration: 0.35), value: controlsHidden)
            }
        }
        .task(id: player.currentTrack?.videoId) {
            await loadLyrics()
        }
        .onAppear { refreshOutputName() }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { _ in
            refreshOutputName()
        }
        .onChange(of: soundCheckEnabled) { _, _ in
            player.applyPlaybackVolume()
        }
        .onChange(of: showLyrics) { _, isLyrics in
            if isLyrics {
                scheduleControlsHide()
            } else {
                controlsHideTask?.cancel()
                controlsHidden = false
            }
        }
        .onChange(of: showHistory) { _, isHistory in
            if isHistory {
                controlsHideTask?.cancel()
                if controlsHidden {
                    withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = false }
                }
            } else {
                scheduleControlsHide()
            }
        }
        // Any tap anywhere (buttons included — this runs
        // alongside them) wakes the controls and restarts
        // the auto-hide countdown.
        .simultaneousGesture(
            TapGesture().onEnded { pokeControls() }
        )
        .onChange(of: player.currentTrack?.videoId) { _, _ in
            refreshOutputName()
        }
        .sheet(item: $artistRef) { ref in
            NavigationStack {
                ArtistPageView(ref: ref, showsDoneButton: true)
            }
        }
        .sheet(item: $albumRef) { item in
            NavigationStack {
                AlbumPageView(item: item)
            }
        }
    }

    // MARK: - Background (dominant-color gradient, Apple Music style)

    private var backgroundGradient: some View {
        let base = player.dominantColor.vibrantized()
        return LinearGradient(
            colors: [
                Color(base.darkened(by: 0.08)),
                Color(base),
                Color(base.darkened(by: 0.45))
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: player.dominantColor)
    }

    /// Artwork size plus the gaps around the title block. The
    /// title block (48pt tall at the current font sizes) is centred
    /// between the artwork's bottom edge and the seek bar's centre:
    /// gapTop + 24 (half the block) == gapBottom + 12 (progress top
    /// padding) + 10 (bar centre in its hit area).
    private func artworkLayout(geo: GeometryProxy) -> (size: CGFloat, gapTop: CGFloat, gapBottom: CGFloat) {
        // The player is an overlay again (v0.86), so this
        // GeometryReader is full-bleed: it reports the whole
        // screen height PLUS the safe-area insets, and the
        // content height is the height minus the insets —
        // the math the layout was tuned with. (Under the
        // v0.74-v0.85 full-screen cover the reader already
        // reported the safe rect, so the same subtraction
        // double-counted and collapsed the layout; that is
        // why v0.80 removed it while the cover lasted.)
        let contentHeight = geo.size.height - windowInsets.top - windowInsets.bottom
        let regionHeight = max(contentHeight - 303, 0)
        let size = max(min(geo.size.width * 0.84, contentHeight - 303 - 8 - 58), 0)
        let total = max(regionHeight - 8 - size - 48, 0)
        let gapBottom = max((total - 22) / 2, 0)
        return (size, total - gapBottom, gapBottom)
    }

    // MARK: - Grab handle and drag to dismiss

    /// The top row: the grab handle normally; while the history
    /// panel is open it carries the panel's 履歴 / 消去 bar
    /// instead, like the stock app. The row's height is fixed so
    /// the layout below never shifts.
    private var grabHandle: some View {
        ZStack {
            if showHistory {
                HStack {
                    Text("履歴")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Button("消去") {
                        library.clearHistory()
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
            } else {
                Capsule()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 36, height: 5)
            }
        }
        .frame(height: 29)
        .contentShape(Rectangle())
        .onTapGesture {
            if !showHistory { dismissPlayer() }
        }
        .gesture(dismissDrag)
    }

    /// Lyrics-view auto-hide, the real app's behaviour: a
    /// few seconds after the lyrics open — or after the
    /// last touch — the playback controls fade away so the
    /// lyrics own the screen; any tap brings them back and
    /// restarts the countdown. Lyrics mode only, and never
    /// over the history panel (its 履歴/消去 live in the
    /// grab row). Positions never move; it is opacity only.
    private func pokeControls() {
        if controlsHidden {
            withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = false }
        }
        scheduleControlsHide()
    }

    private func scheduleControlsHide() {
        controlsHideTask?.cancel()
        guard showLyrics, !showHistory else { return }
        controlsHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled, showLyrics, !showHistory else { return }
            withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = true }
        }
    }

    private func dismissPlayer() {
        player.isFullPlayerPresented = false
    }

    /// Drag down to dismiss, restored after the user missed
    /// it (v0.79 removed it while fixing the open motion).
    /// It hangs only on places no other gesture competes
    /// for — the grab handle row, the artwork block, the
    /// lyrics/history header — so it can never be cancelled
    /// mid-drag and leave the player stuck halfway (the
    /// v0.74 bug, whose gesture covered the whole player and
    /// fought the seek/volume/scroll gestures). Past the
    /// threshold (or a flick) the player slides the rest of
    /// the way out and the cover closes without animation;
    /// short drags spring firmly back.
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                dragOffset = max(value.translation.height, 0)
            }
            .onEnded { value in
                if value.translation.height > 110 || value.predictedEndTranslation.height > 240 {
                    // Ease OUT, never ease-in: an ease-in
                    // starts at zero velocity, so the player
                    // visibly catches/hesitates at the
                    // release point before accelerating away
                    // (the user's screen recording). Ease-out
                    // continues the flick's momentum.
                    withAnimation(.easeOut(duration: 0.3)) {
                        dragOffset = 900
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.31) {
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            dismissPlayer()
                        }
                        dragOffset = 0
                    }
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        dragOffset = 0
                    }
                }
            }
    }

    // MARK: - Artwork mode

    @ViewBuilder
    /// THE artwork — one single view for both modes (the
    /// user's drawing: こうなって欲しい). It sits with its
    /// top-left corner at the big artwork's top-left corner
    /// and only its SIZE animates between the big square
    /// and the 70pt header square, so the corner is pinned
    /// by construction. The earlier matched-geometry morph
    /// never delivered this on device — the small artwork
    /// landed offset and the shrink did not read as
    /// corner-pinned (the user's repeated report) — so the
    /// morph is done by hand here instead.
    private func morphArtwork(track: Track, bigSize: CGFloat, inset: CGFloat) -> some View {
        let small = showLyrics || showHistory
        let side = small ? 70 : bigSize
        return Group {
            if let url = player.artworkURL(for: track) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        artworkPlaceholder
                    }
                }
            } else {
                artworkPlaceholder
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: small ? 10 : 12))
        .shadow(color: .black.opacity(small ? 0 : 0.35), radius: small ? 0 : 20, x: 0, y: small ? 0 : 10)
        .scaleEffect(small ? 1.0 : (player.isPlaying ? 1.0 : 0.84))
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: player.isPlaying)
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: small)
        .padding(.leading, inset)
        .padding(.top, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            // Tapping the small artwork returns to the
            // regular player (it used to be the header
            // artwork's button).
            if small {
                showHistory = false
                showLyrics = false
            }
        }
        .gesture(dismissDrag)
    }

    /// The title / artist as a single overlay view, the
    /// same trick as the artwork (the user's request:
    /// ジャケ写と同様に移動する). One view whose leading
    /// and top offsets and type sizes animate on the
    /// artwork morph's spring between the big title
    /// block under the artwork and the slot beside the
    /// small artwork in the lyrics/history header, so
    /// the text travels instead of popping. The star
    /// and the menu stay in their in-flow spots in both
    /// modes (only the words move).
    private func morphTitle(track: Track, bigTop: CGFloat, inset: CGFloat, regionWidth: CGFloat) -> some View {
        let small = showLyrics || showHistory
        return VStack(alignment: .leading, spacing: small ? 2 : 3) {
            HStack(spacing: 8) {
                Button {
                    openAlbum()
                } label: {
                    MarqueeText(
                        text: track.title,
                        uiFont: .systemFont(ofSize: small ? 17 : 19, weight: small ? .semibold : .bold),
                        color: .white,
                        height: small ? 22 : 24
                    )
                }
                .buttonStyle(.plain)
                if player.isLoading {
                    LoadingDotsView()
                }
            }
            Button {
                openArtist()
            } label: {
                MarqueeText(
                    text: track.artist,
                    uiFont: .systemFont(ofSize: small ? 15 : 17, weight: .regular),
                    color: .white.opacity(0.55),
                    height: small ? 20 : 22
                )
            }
            .buttonStyle(.plain)
        }
        .frame(width: max(regionWidth - (small ? inset + 82 : 12) - 96, 80), alignment: .leading)
        .padding(.leading, small ? inset + 82 : 12)
        .padding(.top, small ? 21 : bigTop)
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: small)
    }

    private var artworkPlaceholder: some View {
        ZStack {
            Color.white.opacity(0.12)
            Image(systemName: "music.note")
                .font(.system(size: 64))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private func titleBlock(track: Track) -> some View {
        HStack(alignment: .center, spacing: 14) {
            // The title / artist words themselves are
            // the region's morphTitle overlay now (they
            // travel to the lyrics header); this row
            // keeps the block's height and carries only
            // the star and the menu.
            Color.clear
                .frame(height: 49)
            Spacer()
            Button {
                favoriteTock()
                library.toggleFavorite(track)
            } label: {
                Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                    .font(.system(size: 21))
                    .foregroundStyle(.white)
            }
            playerMenu(track: track, inHeader: false)
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Artist / album navigation and the ellipsis menu

    private func openArtist() {
        guard let track = player.currentTrack, !track.artist.isEmpty else { return }
        Task {
            if let ref = try? await InnertubeClient.shared.searchArtist(query: track.artist) {
                artistRef = ref
            }
        }
    }

    private func openAlbum() {
        guard let track = player.currentTrack else { return }
        let albumName = track.album.isEmpty ? track.title : track.album
        Task {
            if let item = try? await InnertubeClient.shared.searchAlbum(title: albumName, artist: track.artist) {
                albumRef = item
            }
        }
    }

    /// The favourite button's haptic: a single firm "tock" —
    /// a rigid impact at full intensity instead of the softer
    /// medium bump used before.
    private func favoriteTock() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
    }

    /// The Now Playing ellipsis menu, mirroring the stock app:
    /// favourite, artist page, album page, show lyrics, share.
    private func playerMenu(track: Track, inHeader: Bool) -> some View {
        Menu {
            Button {
                favoriteTock()
                library.toggleFavorite(track)
            } label: {
                Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加",
                      systemImage: library.isFavorite(track) ? "star.fill" : "star")
            }
            Button {
                openArtist()
            } label: {
                Label("アーティストを表示", systemImage: "music.mic")
            }
            Button {
                openAlbum()
            } label: {
                Label("アルバムを表示", systemImage: "square.stack")
            }
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showHistory = false
                    showLyrics = true
                }
            } label: {
                Label("歌詞を表示", systemImage: "quote.bubble")
            }
            if let url = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                ShareLink(item: url) {
                    Label("曲を共有", systemImage: "square.and.arrow.up")
                }
            }
        } label: {
            if inHeader {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white.opacity(0.15)))
            } else {
                Image(systemName: "ellipsis")
                    .font(.system(size: 21))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - Lyrics mode header

    private func lyricsHeader(track: Track) -> some View {
        HStack(spacing: 12) {
            // A clear spacer where the artwork used to sit
            // inside the header: the artwork is now the
            // region's single overlay view (morphArtwork),
            // pinned to the big artwork's corner.
            Color.clear
                .frame(width: 70, height: 70)
            // The title / artist are the region's
            // morphTitle overlay (they travel here from
            // the big title block); the header keeps the
            // star and the menu.
            Spacer()
            Button {
                favoriteTock()
                library.toggleFavorite(track)
            } label: {
                Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white.opacity(0.15)))
            }
            playerMenu(track: track, inHeader: true)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Error banner

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(.white)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.top, 14)
    }

    // MARK: - Progress bar

    private var displayTime: Double {
        isScrubbing ? scrubValue : player.currentTime
    }

    private var progressFraction: Double {
        guard player.duration > 0 else { return 0 }
        return min(max(displayTime / player.duration, 0), 1)
    }

    private var progressSection: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let barHeight: CGFloat = seekBarThick ? 14 : 7
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    // The fill is a plain rectangle clipped by
                    // the track's capsule shape: the playhead
                    // edge stays flat instead of rounding into
                    // a cap (the user's request), while the
                    // start still follows the rounded track end.
                    // Held for half a second or more, the
                    // bar grows to twice its resting
                    // thickness (the user's request).
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: geo.size.width * progressFraction, height: barHeight)
                }
                .frame(height: barHeight)
                .clipShape(Capsule())
                .animation(.easeInOut(duration: 0.25), value: seekBarThick)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isScrubbing {
                                seekPressTask?.cancel()
                                seekPressTask = Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(500))
                                    if isScrubbing { seekBarThick = true }
                                }
                            }
                            isScrubbing = true
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            scrubValue = fraction * max(player.duration, 0)
                        }
                        .onEnded { value in
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            let target = fraction * max(player.duration, 0)
                            player.seek(to: target)
                            scrubValue = target
                            seekPressTask?.cancel()
                            seekPressTask = nil
                            seekBarThick = false
                            isScrubbing = false
                        }
                )
            }
            .frame(height: 20)
            HStack {
                Text(Track.formatTime(displayTime))
                Spacer()
                Text("-" + Track.formatTime(max(player.duration - displayTime, 0)))
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.top, 12)
        .padding(.horizontal, 12)
    }

    // MARK: - Transport

    private var transportRow: some View {
        HStack {
            Spacer()
            Button {
                player.playPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
            }
            Spacer()
            PlayPauseMorphButton(isPlaying: player.isPlaying, color: .white, glyphWidth: 35, glyphHeight: 40, hitSize: 76) {
                player.togglePlayPause()
            }
            Spacer()
            Button {
                player.playNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
                    .opacity(player.hasNext ? 1 : 0.3)
                    .frame(width: 64, height: 64)
            }
            .disabled(!player.hasNext)
            Spacer()
        }
        .padding(.top, 20)
        .padding(.bottom, 4)
    }

    // MARK: - Volume

    private var volumeRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.6))
            // A custom bar (same look as the seek bar) instead
            // of the system volume slider, so it can grow
            // thicker while dragged, like the seek bar. It
            // drives the real system volume through the hidden
            // MPVolumeView below; hardware-button changes flow
            // back in through the controller's KVO.
            GeometryReader { geo in
                let barHeight: CGFloat = volumeBarThick ? 14 : 7
                // While dragging, the fill follows the finger's
                // fraction directly: the system volume moves
                // in 1/16 steps, so filling from outputVolume
                // alone made the bar jump in steps (the user's
                // "only the volume bar doesn't move smoothly").
                let shownVolume = volumeDragFraction ?? player.outputVolume
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: geo.size.width * CGFloat(shownVolume), height: barHeight)
                }
                .frame(height: barHeight)
                .clipShape(Capsule())
                .animation(.easeInOut(duration: 0.25), value: volumeBarThick)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isVolumeScrubbing {
                                volumePressTask?.cancel()
                                volumePressTask = Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(500))
                                    if isVolumeScrubbing { volumeBarThick = true }
                                }
                            }
                            isVolumeScrubbing = true
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            volumeDragFraction = Double(fraction)
                            player.setOutputVolume(Double(fraction))
                        }
                        .onEnded { _ in
                            pokeControls()
                            volumePressTask?.cancel()
                            volumePressTask = nil
                            volumeBarThick = false
                            isVolumeScrubbing = false
                            // Hand the fill back to the (stepped)
                            // system value a beat later, once the
                            // final KVO echo has landed, so the
                            // bar does not snap at release.
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                volumeDragFraction = nil
                            }
                        }
                )
            }
            .frame(height: 24)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.top, 36)
        .padding(.horizontal, 12)
        .background {
            // Kept in the hierarchy (invisible, untouchable) so
            // a real MPVolumeView slider exists in the window
            // for setOutputVolume to drive.
            VolumeView()
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Bottom row (lyrics toggle / output / queue)

    private var bottomRow: some View {
        HStack {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showHistory = false
                    showLyrics.toggle()
                }
            } label: {
                Group {
                    if showLyrics {
                        // The real app's active state: a pale
                        // translucent disc with the glyph CUT
                        // OUT of it — the glyph is a hole the
                        // player's background shows through,
                        // not a black glyph painted on top
                        // (the user's close-up: the black part
                        // is本来切り抜かれている). The glyph
                        // is drawn with destinationOut, which
                        // erases its shape from the disc
                        // inside the compositing group.
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.5))
                                .frame(width: 34, height: 34)
                            Image(systemName: "quote.bubble.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(Color.black)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    } else {
                        Image(systemName: "quote.bubble")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }
                .frame(width: 44, height: 44)
            }
            Spacer()
            // The route button: while AirPods are the output
            // it shows the AirPods glyph (the user's request);
            // otherwise the usual AirPlay glyph. v0.81 put a
            // nearly transparent AVRoutePickerView on top of
            // the glyph as the tap target and it never
            // responded on device — so this is now a plain
            // SwiftUI Button that fires the hidden picker's
            // own button programmatically (the standard
            // workaround), which always presents the real
            // output menu.
            Button {
                routePickerStore.present()
            } label: {
                if isAirPodsOutput {
                    // The user's own AirPods image (they asked
                    // for that exact glyph; the SF Symbol read
                    // as "somehow different"). The black
                    // background is keyed into the alpha
                    // channel and it draws as a white template.
                    Image(uiImage: AirPodsGlyph.image)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 32, height: 32)
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 44, height: 44)
                } else {
                    Image(systemName: "airplayaudio")
                        .font(.system(size: 20))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 44, height: 44)
                }
            }
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showHistory.toggle()
                }
            } label: {
                Group {
                    if showHistory {
                        // Same disc as the lyrics button's
                        // active state (the user's request:
                        // same size, same colour) — a pale
                        // translucent 34pt disc with the
                        // glyph cut out of it. (It used to be
                        // a solid white disc filling the
                        // whole 44pt frame.)
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.5))
                                .frame(width: 34, height: 34)
                            Image(systemName: "list.bullet")
                                .font(.system(size: 16))
                                .foregroundStyle(Color.black)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    } else {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }
                .frame(width: 44, height: 44)
            }
        }
        .background {
            // The real route picker, kept in the hierarchy
            // (invisible, untouchable) so the centre button
            // can fire it via the store.
            RoutePickerView(store: routePickerStore)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
        }
        .padding(.top, 8)
        .padding(.bottom, 20)
        .padding(.horizontal, 48)
    }

    // MARK: - History panel (the list button, Apple Music style)

    /// Shown in the artwork region when the list button is on:
    /// a History header with a Clear button and the play history
    /// as artwork rows, with the up-next queue below it. The
    /// controls under the region never move.
    /// The history panel, modelled on the stock app's: the
    /// current track's mini header (same as the lyrics header)
    /// stays pinned at the top with a frosted backdrop while the
    /// history rows scroll underneath it. The 履歴 / 消去 bar
    /// lives in the grab-handle row (see grabHandle).
    /// The big artwork's top-left corner inside the
    /// region: it is horizontally centred and sits 8pt
    /// below the region's top. The lyrics/history header
    /// artwork is inset to that same corner, so the
    /// matched-geometry shrink keeps the corner exactly
    /// where it was and the image simply gets smaller in
    /// place — the real app's behaviour, and the user's
    /// explicit request.
    private func artworkCornerInset(geo: GeometryProxy) -> CGFloat {
        max((geo.size.width - 40 - artworkLayout(geo: geo).size) / 2, 0)
    }

    private func historyPanel(artworkInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            // The pinned header is IN FLOW at the top (not
            // an overlay), so it needs no background at all:
            // it sits on the player's gradient exactly like
            // the lyrics-mode header. The grey
            // ultraThinMaterial band it used to carry is
            // gone (the user's report: なぞの背景の灰色
            // やめて), and the rows scroll in the area
            // below the header instead of underneath it.
            if let track = player.currentTrack {
                lyricsHeader(track: track)
                    .padding(.horizontal, artworkInset)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // The four playback pills from the stock app's
            // panel (the user's screenshots): shuffle,
            // repeat, autoplay, crossfade — all wired to
            // the real modes in PlayerController. Below
            // them the panel shows the history normally,
            // and the up-next tracks (in effective play
            // order, so a shuffled order during shuffle).
            HStack(spacing: 8) {
                playbackPill(systemImage: "shuffle", active: player.shuffleEnabled) {
                    player.toggleShuffle()
                }
                playbackPill(systemImage: player.repeatMode == .one ? "repeat.1" : "repeat", active: player.repeatMode != .off) {
                    player.cycleRepeat()
                }
                playbackPill(systemImage: "infinity", active: player.autoplayEnabled) {
                    player.autoplayEnabled.toggle()
                }
                playbackPill(systemImage: "arrow.2.squarepath", active: player.crossfadeEnabled) {
                    player.crossfadeEnabled.toggle()
                }
            }
            .padding(.horizontal, artworkInset)
            .padding(.top, 10)
            .padding(.bottom, 6)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 2) {
                    if library.history.isEmpty {
                        Text("履歴はありません")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.55))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 12)
                    }
                    ForEach(library.history) { track in
                        panelRow(track) {
                            player.select(track, library: library, queue: library.history)
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showHistory = false
                            }
                        }
                    }
                    if !upcomingTracks.isEmpty {
                        Text("次に再生")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 18)
                            .padding(.bottom, 4)
                        ForEach(upcomingTracks) { track in
                            panelRow(track) {
                                player.select(track, library: library, queue: player.queue)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showHistory = false
                                }
                            }
                        }
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
        }
    }

    private var upcomingTracks: [Track] {
        guard let current = player.currentTrack,
              let idx = player.queue.firstIndex(where: { $0.videoId == current.videoId }) else {
            return []
        }
        return Array(player.queue.dropFirst(idx + 1))
    }

    /// One of the history panel's playback pills: a
    /// translucent capsule with a centred glyph; active
    /// pills are near-white with a dark glyph, like the
    /// stock app.
    private func playbackPill(systemImage: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(active ? Color.black : Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(Capsule().fill(active ? Color.white.opacity(0.9) : Color.white.opacity(0.14)))
        }
        .buttonStyle(.plain)
    }

    private func panelRow(_ track: Track, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Group {
                    if let url = player.artworkURL(for: track) {
                        AsyncImage(url: url) { phase in
                            if let image = phase.image {
                                image.resizable().scaledToFill()
                            } else {
                                Color.white.opacity(0.12)
                            }
                        }
                    } else {
                        Color.white.opacity(0.12)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                    Text(track.artist)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func refreshOutputName() {
        let output = AVAudioSession.sharedInstance().currentRoute.outputs.first
        outputName = output?.portName ?? "iPhone"
        // AirPods detection by PORT TYPE, not just the name:
        // v0.81 matched the port name against "AirPods" and
        // the icon never changed on device (a renamed unit,
        // or a name in another form, slips past). A Bluetooth
        // audio output on this phone is the user's AirPods;
        // the model still comes from the name when it has one.
        if let portType = output?.portType {
            outputIsBluetooth = portType == .bluetoothA2DP
                || portType == .bluetoothHFP
                || portType == .bluetoothLE
        } else {
            outputIsBluetooth = false
        }
    }

    private var isAirPodsOutput: Bool {
        // Bluetooth AND a name match (the user's correction:
        // Bluetooth alone would flip the icon for any
        // Bluetooth speaker). The name is either the stock
        // "AirPods" name, or the custom name registered in
        // Settings — the user's own unit is renamed (to
        // "だいふくさん"), which no built-in rule could
        // ever match, so they register it themselves.
        guard outputIsBluetooth else { return false }
        if outputName.range(of: "airpod", options: .caseInsensitive) != nil { return true }
        let custom = airPodsCustomName.trimmingCharacters(in: .whitespaces)
        return !custom.isEmpty && outputName.contains(custom)
    }

    private func loadLyrics() async {
        guard let track = player.currentTrack else { return }
        lyricsState = .loading
        do {
            let result = try await LyricsClient.shared.fetchLyrics(for: track)
            if player.currentTrack?.videoId == track.videoId {
                lyricsState = .loaded(result)
            }
        } catch {
            if player.currentTrack?.videoId == track.videoId {
                lyricsState = .failed("LRCLIB had no synced lyrics for this song, and the YouTube Music fallback failed: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Dominant color helpers

extension UIColor {
    // Blend toward white by amount (0...1).
    func lightened(by amount: CGFloat) -> UIColor {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getRed(&r, green: &g, blue: &b, alpha: &a) else { return self }
        let t = min(max(amount, 0), 1)
        return UIColor(
            red: r + (1 - r) * t,
            green: g + (1 - g) * t,
            blue: b + (1 - b) * t,
            alpha: a
        )
    }

    // Lift a color toward the vivid treatment the real
    // app gives its player background: more saturation,
    // more brightness. The plain average color read a
    // bit dark and grey next to it in the user's
    // side-by-side.
    func vibrantized() -> UIColor {
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        return UIColor(hue: h, saturation: min(s * 1.25, 1.0), brightness: min(b * 1.3, 0.95), alpha: a)
    }

    // Scale brightness down by amount (0...1).
    func darkened(by amount: CGFloat) -> UIColor {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getRed(&r, green: &g, blue: &b, alpha: &a) else { return self }
        let factor = max(1 - min(max(amount, 0), 1), 0)
        return UIColor(red: r * factor, green: g * factor, blue: b * factor, alpha: a)
    }
}

/// Play/pause glyph that MORPHS between the two shapes, matched to
/// the real player's animation: the triangle splits down the middle,
/// the left half flattens into the left bar FIRST while the tip
/// collapses into the right bar, with a slight overshoot and a small
/// scale pulse as it settles. No cross-fade anywhere.
struct PlayPauseMorph: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let p = min(max(progress, -0.08), 1.08)
        // Both pieces share ONE interpolation. They used to run
        // on different clocks (the left racing ahead, the tip
        // lingering on a smoothstep), which left a long-lived
        // intermediate that read as a finished bar with a
        // triangular beak stuck on it — the blob in the user's
        // screen recording. Moving together, the triangle
        // simply splits open into the two bars.
        let t = min(max(p, 0), 1)
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        // Left piece: left half of the triangle <-> left bar.
        let left: [CGPoint] = [
            CGPoint(x: rect.minX + mix(0, 0.07 * w), y: rect.minY),
            CGPoint(x: rect.minX + mix(0.5 * w, 0.40 * w), y: rect.minY + mix(0.25 * h, 0)),
            CGPoint(x: rect.minX + mix(0.5 * w, 0.40 * w), y: rect.minY + mix(0.75 * h, h)),
            CGPoint(x: rect.minX + mix(0, 0.07 * w), y: rect.maxY)
        ]
        // Right piece: the triangle's tip half <-> right bar.
        // Its seam-side points reach a hair PAST the centre
        // line, so the two pieces always overlap slightly
        // instead of tiling edge to edge: tiled exactly, the
        // closing seam left the union a sliver wider than the
        // finished triangle and the last of the gap snapped
        // shut in the animation's tail — the white "pyu"
        // pop the user caught on a screen recording after
        // the morph. Overlapping, the union never shows the
        // background and never exceeds the final silhouette.
        let seamOverlap: CGFloat = 0.035 * w * (1 - t)
        // The seam-side points sit ON the triangle's slanted
        // edges: shifting x by the overlap while keeping the
        // unshifted seam's y stepped the slant where the two
        // pieces join, and the finished play triangle came out
        // kinked (the user's close-up: "the stopped shape
        // looks wrong"). On the slant line the overlap only
        // adds interior coverage, and the union at the play
        // position is the exact rounded triangle.
        let seamX = 0.5 * w - seamOverlap
        let seamY = h * seamX / (2 * w)
        let right: [CGPoint] = [
            CGPoint(x: rect.minX + mix(seamX, 0.60 * w), y: rect.minY + mix(seamY, 0)),
            CGPoint(x: rect.minX + mix(w, 0.93 * w), y: rect.minY + mix(0.5 * h, 0)),
            CGPoint(x: rect.minX + mix(w, 0.93 * w), y: rect.minY + mix(0.5 * h, h)),
            CGPoint(x: rect.minX + mix(seamX, 0.60 * w), y: rect.minY + mix(h - seamY, h))
        ]
        // Corner radii: the outer corners are always fully rounded;
        // the corners along the seam between the two pieces round
        // only as the morph progresses, so at the play position the
        // pieces meet flush and form one clean rounded triangle.
        let r = h * 0.16
        let pc = min(max(p, 0), 1)
        var path = Path()
        addRoundedPiece(left, radii: [r, r * pc, r * pc, r], to: &path)
        addRoundedPiece(right, radii: [r * pc, r, r, r * pc], to: &path)
        return path
    }

    /// Adds a polygon with per-corner rounded radii, each clamped
    /// to the adjoining edges so degenerate mid-morph shapes (the
    /// collapsed tip) stay valid.
    private func addRoundedPiece(_ pts: [CGPoint], radii: [CGFloat], to path: inout Path) {
        let n = pts.count
        guard n >= 3 else { return }
        var starts: [CGPoint] = []
        var ends: [CGPoint] = []
        for i in 0..<n {
            let prev = pts[(i + n - 1) % n]
            let curr = pts[i]
            let next = pts[(i + 1) % n]
            let dIn = max(hypot(curr.x - prev.x, curr.y - prev.y), 0.001)
            let dOut = max(hypot(next.x - curr.x, next.y - curr.y), 0.001)
            // A degenerate (zero-length) edge -- the collapsed tip at
            // the play position -- must not force the corner sharp:
            // clamp by the real edge instead.
            let limit = min(dIn, dOut) < 0.5 ? max(dIn, dOut) / 2 : min(dIn, dOut) / 2
            let r = min(radii[i], limit)
            starts.append(CGPoint(x: curr.x - (curr.x - prev.x) / dIn * r, y: curr.y - (curr.y - prev.y) / dIn * r))
            ends.append(CGPoint(x: curr.x + (next.x - curr.x) / dOut * r, y: curr.y + (next.y - curr.y) / dOut * r))
        }
        path.move(to: ends[n - 1])
        for i in 0..<n {
            path.addLine(to: starts[i])
            path.addQuadCurve(to: ends[i], control: pts[i])
        }
        path.closeSubpath()
    }
}

struct PlayPauseMorphButton: View {
    var isPlaying: Bool
    var color: Color
    var glyphWidth: CGFloat
    var glyphHeight: CGFloat
    var hitSize: CGFloat
    var action: () -> Void

    @State private var pressScale: CGFloat = 1

    var body: some View {
        Button {
            // Press feel: a quick dip as the finger lands, then
            // a smooth, non-bouncy recovery while the glyph
            // morphs. Both motions used to be under-damped
            // springs; the glyph overshot and oscillated for
            // over a second, wobbling through its mid-morph
            // shapes again and again (the user's recording).
            withAnimation(.easeOut(duration: 0.09)) { pressScale = 0.86 }
            withAnimation(.easeOut(duration: 0.18).delay(0.09)) { pressScale = 1 }
            action()
        } label: {
            PlayPauseMorph(progress: isPlaying ? 1 : 0)
                .fill(color)
                .frame(width: glyphWidth, height: glyphHeight)
                .frame(width: hitSize, height: hitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(pressScale)
        .animation(.timingCurve(0.32, 0.72, 0.28, 1.0, duration: 0.3), value: isPlaying)
    }
}

/// Three bouncing dots, shown while a track loads (the indicator the
/// real player uses next to the title). Fixed size so the title never
/// shifts when it appears or disappears.
struct LoadingDotsView: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
                    .scaleEffect(animating ? 1.0 : 0.55)
                    .opacity(animating ? 1.0 : 0.45)
                    .animation(
                        .easeInOut(duration: 0.45)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.15),
                        value: animating
                    )
            }
        }
        .frame(width: 34, height: 12)
        .onAppear { animating = true }
    }
}

// MARK: - UIKit wrappers

struct VolumeView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsRouteButton = false
        style(view)
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {
        style(uiView)
    }

    private func style(_ view: MPVolumeView) {
        if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
            slider.minimumTrackTintColor = .white
            slider.maximumTrackTintColor = UIColor.white.withAlphaComponent(0.25)
            slider.setThumbImage(UIImage(), for: .normal)
        }
    }
}

/// The user's AirPods glyph — the image they sent, embedded
/// as base64 because the push pipeline carries text only.
/// The source is white buds on black; in the stored PNG the
/// luminance is baked into the alpha channel, so drawn as a
/// template image it reproduces the same white glyph, grey
/// speaker-mesh shading included, on any background.
enum AirPodsGlyph {
    static let image: UIImage = {
        let base64 = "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"
        if let data = Data(base64Encoded: base64), let decoded = UIImage(data: data) {
            return decoded
        }
        return UIImage()
    }()
}

/// Holds the (hidden) route picker so the visible custom
/// button can present the system output menu by firing the
/// picker's own button — the standard workaround for
/// restyling the route button.
final class RoutePickerStore: ObservableObject {
    weak var pickerView: AVRoutePickerView?

    func present() {
        guard let picker = pickerView else { return }
        for subview in picker.subviews where subview is UIButton {
            (subview as? UIButton)?.sendActions(for: .touchUpInside)
        }
    }
}

struct RoutePickerView: UIViewRepresentable {
    var store: RoutePickerStore?

    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = .white
        view.backgroundColor = .clear
        store?.pickerView = view
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        store?.pickerView = uiView
    }
}

struct MiniPlayerView: View {
    @EnvironmentObject private var player: PlayerController

    var body: some View {
        if let track = player.currentTrack {
            HStack(spacing: 12) {
                artwork(track)
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemBackground))
            .contentShape(Rectangle())
            .onTapGesture {
                player.isFullPlayerPresented = true
            }
        }
    }

    @ViewBuilder
    private func artwork(_ track: Track) -> some View {
        if let url = player.artworkURL(for: track) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Color(.tertiarySystemBackground)
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(.tertiarySystemBackground))
                .frame(width: 40, height: 40)
        }
    }
}


/// A single-line label that scrolls left when the text is
/// wider than the space it gets — the real app's behaviour
/// for long song titles. It rests, scrolls to the end at a
/// steady pace, rests, then eases back and repeats. The
/// text width is measured with UIKit so no layout feedback
/// loop is involved.
struct MarqueeText: View {
    var text: String
    var uiFont: UIFont
    var color: Color
    var height: CGFloat
    @State private var containerWidth: CGFloat = 0
    @State private var offsetX: CGFloat = 0
    @State private var loopTask: Task<Void, Never>?

    private var textWidth: CGFloat {
        (text as NSString).size(withAttributes: [.font: uiFont]).width
    }

    var body: some View {
        Text(text)
            .font(Font(uiFont))
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .offset(x: offsetX)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height)
            .background {
                GeometryReader { geo in
                    Color.clear
                        .onAppear { containerWidth = geo.size.width }
                        .onChange(of: geo.size.width) { _, width in
                            containerWidth = width
                        }
                }
            }
            .clipped()
            .onAppear { runLoop() }
            .onDisappear { loopTask?.cancel() }
            .onChange(of: text) { _, _ in runLoop() }
            .onChange(of: containerWidth) { _, _ in runLoop() }
    }

    private func runLoop() {
        loopTask?.cancel()
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { offsetX = 0 }
        let overflow = textWidth - containerWidth
        guard overflow > 4, containerWidth > 0 else { return }
        let scrollDuration = Double(overflow) / 36.0
        loopTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: scrollDuration)) {
                    offsetX = -overflow
                }
                try? await Task.sleep(nanoseconds: UInt64((scrollDuration + 1.2) * 1_000_000_000))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.5)) {
                    offsetX = 0
                }
                try? await Task.sleep(nanoseconds: 600_000_000)
            }
        }
    }
}
