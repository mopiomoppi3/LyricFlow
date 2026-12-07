import SwiftUI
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
    @State private var dragOffset: CGFloat = 0
    @State private var isScrubbing: Bool = false
    @State private var isVolumeScrubbing: Bool = false
    @State private var scrubValue: Double = 0
    @State private var outputName: String = "iPhone"
    @State private var outputIsBluetooth: Bool = false
    @StateObject private var routePickerStore = RoutePickerStore()
    @Namespace private var artworkNamespace

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundGradient
                VStack(spacing: 0) {
                    grabHandle
                    if let track = player.currentTrack {
                        Group {
                            if showHistory {
                                historyPanel
                            } else if showLyrics {
                                VStack(spacing: 0) {
                                    lyricsHeader(track: track)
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
                                    artworkView(track: track, size: layout.size)
                                    Spacer().frame(height: layout.gapTop)
                                    titleBlock(track: track)
                                    Spacer().frame(height: layout.gapBottom)
                                }
                                .gesture(dismissDrag)
                            }
                        }
                        .frame(height: max(geo.size.height - 303, 0))
                        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: showLyrics)
                        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: showHistory)
                        if let error = player.errorMessage {
                            errorBanner(error)
                        }
                        progressSection
                        transportRow
                        volumeRow
                        bottomRow
                    } else {
                        Spacer()
                        Text("Nothing is loaded")
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                    }
                }
                .padding(.horizontal, 20)
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .offset(y: dragOffset)
        }
        .task(id: player.currentTrack?.videoId) {
            await loadLyrics()
        }
        .onAppear { refreshOutputName() }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { _ in
            refreshOutputName()
        }
        .onChange(of: player.currentTrack?.videoId) { _, _ in
            refreshOutputName()
        }
        .sheet(item: $artistRef) { ref in
            ArtistPageView(ref: ref)
        }
        .sheet(item: $albumRef) { item in
            NavigationStack {
                AlbumPageView(item: item)
            }
        }
    }

    // MARK: - Background (dominant-color gradient, Apple Music style)

    private var backgroundGradient: some View {
        let base = player.dominantColor
        return LinearGradient(
            colors: [
                Color(base.darkened(by: 0.08)),
                Color(base),
                Color(base.darkened(by: 0.62))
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
        // Under the full-screen cover this GeometryReader
        // already reports the SAFE RECT (759pt on the user's
        // phone): its height has the insets removed and the
        // insets are still reported on top of that. The
        // overlay-era fix subtracted/padded them a second
        // time, which compressed the whole player by ~93pt
        // and shrank the artwork to the height limit — the
        // collapsed layout in the user's screenshot. Use the
        // reported height as the content height, untouched.
        let contentHeight = geo.size.height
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
                    withAnimation(.easeIn(duration: 0.22)) {
                        dragOffset = 900
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.23) {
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
    private func artworkView(track: Track, size: CGFloat) -> some View {
        Group {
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
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.35), radius: 20, x: 0, y: 10)
        .scaleEffect(player.isPlaying ? 1.0 : 0.84)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: player.isPlaying)
        .matchedGeometryEffect(id: "playerArtwork", in: artworkNamespace)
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
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Button {
                        openAlbum()
                    } label: {
                        Text(track.title)
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                    if player.isLoading {
                        LoadingDotsView()
                    }
                }
                Button {
                    openArtist()
                } label: {
                    Text(track.artist)
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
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
            Button {
                // Tapping the header artwork returns to the
                // regular player, out of the lyrics (and out of
                // the history panel, which shares this header).
                showHistory = false
                showLyrics = false
            } label: {
                Group {
                    if let url = player.artworkURL(for: track) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                            default:
                                Color.white.opacity(0.12)
                            }
                        }
                    } else {
                        Color.white.opacity(0.12)
                    }
                }
                .frame(width: 70, height: 70)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .matchedGeometryEffect(id: "playerArtwork", in: artworkNamespace)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Button {
                        openAlbum()
                    } label: {
                        Text(track.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                    if player.isLoading {
                        LoadingDotsView()
                    }
                }
                Button {
                    openArtist()
                } label: {
                    Text(track.artist)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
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
        .padding(.horizontal, 12)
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
                let barHeight: CGFloat = isScrubbing ? 11 : 6
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    // The fill is a plain rectangle clipped by
                    // the track's capsule shape: the playhead
                    // edge stays flat instead of rounding into
                    // a cap (the user's request), while the
                    // start still follows the rounded track end.
                    // While scrubbing the bar grows thicker so
                    // it is easier to grab (also requested).
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: geo.size.width * progressFraction, height: barHeight)
                }
                .frame(height: barHeight)
                .clipShape(Capsule())
                .animation(.easeOut(duration: 0.15), value: isScrubbing)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isScrubbing = true
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            scrubValue = fraction * max(player.duration, 0)
                        }
                        .onEnded { value in
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            let target = fraction * max(player.duration, 0)
                            player.seek(to: target)
                            scrubValue = target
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
                let barHeight: CGFloat = isVolumeScrubbing ? 11 : 6
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: geo.size.width * CGFloat(player.outputVolume), height: barHeight)
                }
                .frame(height: barHeight)
                .clipShape(Capsule())
                .animation(.easeOut(duration: 0.15), value: isVolumeScrubbing)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isVolumeScrubbing = true
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            player.setOutputVolume(Double(fraction))
                        }
                        .onEnded { _ in
                            isVolumeScrubbing = false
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
                Image(systemName: "quote.bubble")
                    .font(.system(size: 20))
                    .foregroundStyle(showLyrics ? Color.white : Color.white.opacity(0.45))
                    .frame(width: 44, height: 44)
                    .background {
                        if showLyrics {
                            Circle().fill(Color.white.opacity(0.25))
                        }
                    }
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
                Image(systemName: routeIconName)
                    .font(.system(size: isAirPodsOutput ? 25 : 20))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showHistory.toggle()
                }
            } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 20))
                    .foregroundStyle(showHistory ? Color.black : Color.white.opacity(0.8))
                    .frame(width: 44, height: 44)
                    .background {
                        if showHistory {
                            Circle().fill(Color.white)
                        }
                    }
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
    private var historyPanel: some View {
        ZStack(alignment: .top) {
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
                .padding(.top, 94)
                .padding(.bottom, 12)
            }
            if let track = player.currentTrack {
                lyricsHeader(track: track)
                    .background(.ultraThinMaterial)
                    .zIndex(1)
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
        // BOTH conditions (the user's correction): Bluetooth
        // alone would flip the icon for any Bluetooth speaker
        // or headphone, so the output must also carry the
        // AirPods name. A unit renamed to something without
        // "AirPods" in it will not match — that case needs
        // the name registered explicitly.
        outputIsBluetooth && outputName.contains("AirPods")
    }

    /// The bottom-row route glyph: the AirPods model in use
    /// when AirPods are connected (their port name carries
    /// the model), the plain AirPlay glyph otherwise.
    private var routeIconName: String {
        guard isAirPodsOutput else { return "airplayaudio" }
        if outputName.contains("Max") { return "airpodsmax" }
        if outputName.contains("Pro") { return "airpodspro" }
        return "airpods"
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
        let right: [CGPoint] = [
            CGPoint(x: rect.minX + mix(0.5 * w, 0.60 * w), y: rect.minY + mix(0.25 * h, 0)),
            CGPoint(x: rect.minX + mix(w, 0.93 * w), y: rect.minY + mix(0.5 * h, 0)),
            CGPoint(x: rect.minX + mix(w, 0.93 * w), y: rect.minY + mix(0.5 * h, h)),
            CGPoint(x: rect.minX + mix(0.5 * w, 0.60 * w), y: rect.minY + mix(0.75 * h, h))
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
