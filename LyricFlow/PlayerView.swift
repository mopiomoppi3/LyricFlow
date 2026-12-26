import SwiftUI
import UIKit
import AVFoundation
import AVKit
import MediaPlayer


extension PlayerView {
    static let bluetoothSpeakerImage: UIImage = {
        let data = Data(base64Encoded: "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") ?? Data()
        return (UIImage(data: data) ?? UIImage()).withRenderingMode(.alwaysTemplate)
    }()
}

private struct PanelHeaderTopKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct PanelHeaderContentKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// The queue panel catches gently at its resting places:
/// the current track's header at the top (the position
/// the panel opens at, history hidden above it) and the
/// very top of the history. A scroll whose resting place
/// would land near one of those settles exactly on it;
/// a scroll headed further into the queue, or further
/// up through a long history, passes through untouched.
private struct PanelSnapBehavior: ScrollTargetBehavior {
    var headerOffset: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let proposed = target.rect.minY
        var resting: [CGFloat] = [0]
        if headerOffset > 80 {
            resting.append(headerOffset)
        }
        guard let nearest = resting.min(by: {
            abs($0 - proposed) < abs($1 - proposed)
        }), abs(nearest - proposed) <= 44 else { return }
        target.rect.origin.y = nearest
    }
}

struct PlayerView: View {
    /// One spring for the title-block morph: the title /
    /// artist and the star + ellipsis cluster travel on
    /// exactly this, so neither can drift to a different
    /// speed from the other.
    static let lyricsMorphSpring = Animation.spring(response: 0.26, dampingFraction: 1.0)
    static let historyMorphSpring = Animation.spring(response: 0.48, dampingFraction: 0.86)

    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var router: AppRouter
    @Environment(\.openURL) private var openURL
    @State private var lyricsState: LyricsLoadState = .loading
    @State private var showHistory: Bool = false
    /// Where the queue panel's header sits inside its
    /// scroll view: 0 when the panel opens, positive
    /// while the history is pulled down from above the
    /// header, negative once the queue is scrolled up.
    /// The morph overlays follow it so the artwork,
    /// title and star/menu scroll with the panel.
    @State private var panelHeaderTop: CGFloat = 0
    @State private var panelHeaderTracking: Bool = false
    /// Once the opening morph has settled, the header
    /// artwork, title and star/menu live inside the
    /// panel's scroll content itself, so pulling the
    /// history down moves every artwork in the panel
    /// together as one column. The morph overlays hand
    /// over to that in-scroll header and hide.
    @State private var panelHeaderSettled: Bool = false
    @State private var panelSettleTask: Task<Void, Never>? = nil
    /// The header's position inside the scroll content,
    /// which is the scroll offset the panel rests at
    /// when it opens.
    @State private var panelHeaderContentY: CGFloat = 0
    /// The queue panel's おすすめの曲, from the catalog
    /// recommendation engine, and the track they were
    /// fetched for (a track change refetches).
    @State private var recommendedTracks: [Track] = []
    @State private var recommendedForId: String?
    @State private var recommendedLoading: Bool = false
    @AppStorage("showLyrics") private var showLyrics: Bool = false
    @State private var showLyricsSettings = false
    @State private var showShareSheet = false
    @State private var showCredits = false
    @State private var shareLyricsRequest = 0
    @State private var showCreatePlaylistAlert = false
    @State private var newPlaylistName = ""
    @ObservedObject private var lyricsPrefs = LyricsPrefsStore.shared
    /// The drag-to-dismiss offset, owned by the overlay
    /// shell (see FullPlayerOverlay in ContentView): this
    /// view only WRITES it from the drag gesture and never
    /// reads it in its body, so drag writes no longer
    /// re-render the player.
    @Binding var dragOffset: CGFloat
    /// Drag-to-dismiss bookkeeping. The gesture's first
    /// translation (the minimumDistance it took to
    /// recognise) is subtracted so the offset starts at
    /// 0 instead of jumping by that amount on the first
    /// frame. While dragging or closing, the heavy
    /// background/lyrics animations pause (see
    /// animationsPaused) so the offset tracks the finger
    /// without frame drops.
    @State private var dismissDragStart: CGFloat? = nil
    @State private var isDismissDragging: Bool = false
    @State private var isClosingPlayer: Bool = false
    @State private var playerHeight: CGFloat = 0
    @State private var closeFinishTask: Task<Void, Never>? = nil

    private var animationsPaused: Bool {
        isDismissDragging || isClosingPlayer
    }
    @State private var controlsHidden: Bool = false
    /// Whether motion artwork is actually playing, so
    /// the square card can fade out and the video can
    /// own the top of the screen full-bleed (the Apple
    /// Music form) instead of sitting inside the card.
    @State private var motionActive: Bool = false
    @State private var controlsHideTask: Task<Void, Never>? = nil
    /// A tap that would wake the hidden controls waits
    /// a beat first: the same tap may be a lyric-line
    /// seek, whose handler cancels this wake before
    /// anything shows. Waking first and putting the
    /// controls back afterwards flashed them for an
    /// instant on every seek.
    @State private var controlsWakeTask: Task<Void, Never>? = nil
    /// A tap on a lyric line seeks and nothing else: it
    /// must not wake the auto-hidden playback controls.
    /// The whole-player tap watcher below runs alongside
    /// the line's own tap, in either order, so a lyric
    /// seek cancels the watcher's pending wake before
    /// anything shows, so the controls never flash.
    @State private var suppressControlsPokeUntil: Date = .distantPast
    @State private var controlsWokeFromHiddenAt: Date = .distantPast
    @State private var isVolumeScrubbing: Bool = false
    /// The bars grow to twice their resting thickness
    /// once a touch has been held on them for half a
    /// second; a quick scrub keeps
    /// them thin.
    @State private var volumeBarThick: Bool = false
    @State private var volumePressTask: Task<Void, Never>?
    @State private var volumeDragFraction: Double? = nil
    @State private var outputName: String = "iPhone"
    @AppStorage(AppSettings.airPodsNameKey) private var airPodsCustomName: String = ""
    @AppStorage(AppSettings.routeNameVisibleKey) private var routeNameVisible: Bool = true
    @AppStorage(AppSettings.airpodsIconKey) private var airpodsIconChoice: String = "pro1"
    @AppStorage(AppSettings.soundCheckKey) private var soundCheckEnabled: Bool = true
    @State private var outputIsBluetooth: Bool = false
    @State private var outputIsExternal = false
    @State private var outputIsWired = false
    @State private var prevBounce = 0
    @State private var nextBounce = 0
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
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                if geo.size.width <= geo.size.height, !showLyrics, !showHistory,
                   let track = player.currentTrack {
                    fullBleedMotion(track: track, geo: geo)
                }
                if geo.size.width > geo.size.height, let track = player.currentTrack {
                    landscapeLayout(track: track, geo: geo)
                } else {
                VStack(spacing: 0) {
                    // The grab handle stays visible even
                    // while the lyrics controls are hidden
                    grabHandle
                    if let track = player.currentTrack {
                        ZStack(alignment: .topLeading) {
                            Group {
                            if showHistory {
                                historyPanel(artworkInset: headerInset(geo: geo))
                            } else if showLyrics {
                                VStack(alignment: .leading, spacing: 0) {
                                    lyricsHeader(track: track)
                                        .padding(.horizontal, headerInset(geo: geo))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .gesture(dismissDrag)
                                    LyricsView(
                                        track: track,
                                        state: lyricsState,
                                        player: player,
                                        transparentBackground: true,
                                        compact: isShortScreen(geo: geo),
                                        animationsPaused: animationsPaused,
                                        shareLyricsRequest: shareLyricsRequest
                                    ) { time in
                                        seekFromLyricTap(to: time)
                                    }
                                    .frame(height: lyricsHeight(geo: geo))
                                    .frame(maxWidth: .infinity)
                                }
                                // Lyrics fade in while the
                                // artwork shrinks (Apple Music
                                // recording: faint at 1.8s,
                                // solid by 1.9s).
                                .transition(.opacity)
                            } else {
                                let layout = artworkLayout(geo: geo)
                                VStack(alignment: .center, spacing: 0) {
                                    Spacer().frame(height: artworkTopPad(geo: geo))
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
                                .frame(maxWidth: .infinity)
                                .gesture(dismissDrag)
                            }
                            }
                            morphArtwork(track: track, bigSize: artworkLayout(geo: geo).size, inset: artworkCornerInset(geo: geo), headerInset: headerInset(geo: geo), topPad: artworkTopPad(geo: geo))
                                .offset(y: panelHeaderSettled ? 0 : panelHeaderTop)
                                .opacity(showHistory && panelHeaderSettled ? 0 : 1)
                                .allowsHitTesting(!(showHistory && panelHeaderSettled))
                            morphTitle(track: track, bigTop: artworkTopPad(geo: geo) + artworkLayout(geo: geo).size + artworkLayout(geo: geo).gapTop, inset: headerInset(geo: geo), regionWidth: geo.size.width - 40)
                                .offset(y: panelHeaderSettled ? 0 : panelHeaderTop)
                                .opacity(showHistory && panelHeaderSettled ? 0 : 1)
                                .allowsHitTesting(!(showHistory && panelHeaderSettled))
                            morphMenuCluster(track: track, bigTop: artworkTopPad(geo: geo) + artworkLayout(geo: geo).size + artworkLayout(geo: geo).gapTop, headerInset: headerInset(geo: geo))
                                .offset(y: panelHeaderSettled ? 0 : panelHeaderTop)
                                .opacity(showHistory && panelHeaderSettled ? 0 : 1)
                                .allowsHitTesting(!(showHistory && panelHeaderSettled))
                        }
                        .frame(height: max(geo.size.height - windowInsets.top - windowInsets.bottom - (isShortScreen(geo: geo) ? 251 : 331), 0), alignment: .top)
                        // While the queue panel is open its
                        // header scrolls with the content, so
                        // the overlays are clipped to the
                        // region; outside the panel the clip
                        // rect is expanded past everything.
                        .clipShape(Rectangle().inset(by: showHistory ? 0 : -1000))
                        .animation(.spring(response: 0.26, dampingFraction: 1.0), value: showLyrics)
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
                        // and left an empty band. 302 = 331 - 29 (the grab
                        // row keeps its height). The block
                        // grew from 274 to 302 in v2.49: the
                        // circled control area read cramped
                        //so
                        // the rows inside got more air and
                        // the region above gave up the
                        // height (the artwork stays 330).
                        VStack(spacing: 0) {
                            // The whole control block's
                            // vertical offset: raised 5 pt
                            // in v2.23, lowered 6 pt in
                            // v2.50, lowered 6 more in
                            // v2.66, and lowered 11 more
                            // in v1.8 so the device name
                            // under the route button ends
                            // 3 pt above the container's
                            // bottom edge (the adjustments).
                            progressSection.offset(y: isShortScreen(geo: geo) ? 0 : 10)
                            transportRow.offset(y: isShortScreen(geo: geo) ? 6 : 14)
                            volumeRow.offset(y: isShortScreen(geo: geo) ? 8 : 18)
                            bottomRow.offset(y: isShortScreen(geo: geo) ? 8 : 18)
                        }
                        // Extra height while a route name
                        // shows: the name is an overlay
                        // hanging below the bottom row,
                        // and this container's clip cut it
                        // off entirely — the extra height
                        // opens the space it lives in
                        // without moving any content (the
                        // frame is top-aligned). 22/17
                        // since v16.97, when the name moved
                        // down to centre it in the row's
                        // bottom padding.
                        .frame(height: (isShortScreen(geo: geo) ? 222 : 302) + (shownRouteName == nil ? 0 : (isShortScreen(geo: geo) ? 17 : 22)), alignment: .top)
                        .clipped()
                        .overlay(alignment: .topTrailing) {
                            // The Sing button rises out of
                            // the controls instead of
                            // appearing all at once (when switching to lyrics
                            // mode it should come out of
                            // where the playback controls
                            // and seek bar hide it). The
                            // clipped 174pt window ends
                            // exactly at the controls'
                            // top edge, where the seek bar
                            // sits; hidden, the button is
                            // offset 54pt below its place,
                            // wholly
                            // below that edge and clipped
                            // away, and switching to
                            // lyrics mode slides it up
                            // into place on the same
                            // spring as the artwork morph.
                            // It sinks back the same way
                            // when the controls auto-hide
                            // or lyrics mode ends.
                            // The sideways offset sits
                            // AFTER the clip: inside it,
                            // the 12pt shift pushed the
                            // button's left edge outside
                            // the clipped window and cut
                            // the circle flat on that
                            // side.
                            singControl
                                .offset(y: showLyrics && !controlsHidden ? -6 : 48)
                                .frame(height: 174, alignment: .bottomTrailing)
                                .clipped()
                                .offset(x: -12, y: -174)
                                .allowsHitTesting(showLyrics && !controlsHidden)
                                .accessibilityHidden(!(showLyrics && !controlsHidden))
                                .animation(.spring(response: 0.26, dampingFraction: 1.0), value: showLyrics)
                                .animation(.easeInOut(duration: 0.35), value: controlsHidden)
                        }
                        .overlay(alignment: .topLeading) {
                            if showLyrics && isForeignLyrics && !controlsHidden {
                                Button {
                                    showTranslation.toggle()
                                } label: {
                                    Image(systemName: "translate")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(showTranslation ? Color.black.opacity(0.7) : Color.white)
                                        .frame(width: 40, height: 40)
                                        .background(showTranslation ? Color.white.opacity(0.55) : Color.white.opacity(0.35), in: Circle())
                                }
                                .offset(x: 12, y: -46)
                            }
                        }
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
                .simultaneousGesture(
                    DragGesture(minimumDistance: 40)
                        .onEnded { value in
                            if showLyrics && value.translation.height < -60 {
                                controlsWakeTask?.cancel()
                                withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = true }
                            }
                        }
                )
                }
            }
            .onAppear { playerHeight = geo.size.height }
            .onChange(of: geo.size.height) { _, height in
                playerHeight = height
            }
        }
        .task(id: "\(player.currentTrack?.videoId ?? "")#\(lyricsPrefs.provider(for: player.currentTrack?.videoId ?? "") ?? "")") {
            await loadLyrics()
        }
        .alert("Singはベータ版です", isPresented: $showSingBetaNotice) {
            Button("Singを使う") {
                singBetaNoticeShown = true
                toggleSing()
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("Singは開発中のベータ機能です。曲によってはボーカルが残ったり、音質が変わったり、簡易モードになったりすることがあります。最初に使うときはモデルのダウンロードとボーカルの分離に少し時間がかかります。")
        }
        .alert("新規プレイリスト", isPresented: $showCreatePlaylistAlert) {
            TextField("プレイリスト名", text: $newPlaylistName)
            Button("作成") {
                if let track = player.currentTrack {
                    let name = newPlaylistName.trimmingCharacters(in: .whitespaces)
                    let playlist = library.createPlaylist(name: name.isEmpty ? "プレイリスト" : name)
                    library.addToPlaylist(track, playlistId: playlist.id)
                }
                newPlaylistName = ""
            }
            Button("キャンセル", role: .cancel) { newPlaylistName = "" }
        }
        .sheet(isPresented: $showShareSheet) {
            if let track = player.currentTrack {
                // An imported track shares its file;
                // a streamed track shares its page.
                if let fileURL = track.localFileURL {
                    ShareSheet(items: [fileURL])
                } else if let url = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                    ShareSheet(items: [url])
                }
            }
        }
        .sheet(isPresented: $showLyricsSettings) {
            if let track = player.currentTrack {
                TrackLyricsSettingsView(track: track, currentProviderLabel: currentLyricsProviderLabel, lyricsState: lyricsState)
            }
        }
        .sheet(isPresented: $showCredits) {
            if let track = player.currentTrack {
                TrackCreditsView(track: track,
                                 composer: currentLyricsComposer,
                                 provider: currentLyricsProviderLabel)
            }
        }
        .onAppear {
            refreshOutputName()
            // Lyrics mode persists across player opens
            // (AppStorage), so opening straight into it
            // never fires the showLyrics change below
            // and the auto-hide countdown never started:
            // the controls simply stayed. Start it here
            // too; scheduleControlsHide itself checks
            // that lyrics mode is actually on.
            scheduleControlsHide()
        }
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
                singCollapseTask?.cancel()
                singLevelTask?.cancel()
                showSingSlider = false
            }
        }
        .onChange(of: showHistory) { _, isHistory in
            panelSettleTask?.cancel()
            if isHistory {
                panelHeaderTop = 0
                panelHeaderTracking = false
                panelHeaderSettled = false
                controlsHideTask?.cancel()
                if controlsHidden {
                    withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = false }
                }
                // Hand the header over to the copy inside
                // the scroll content once the morph has
                // landed, so the whole panel then moves
                // as one column.
                panelSettleTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 620_000_000)
                    guard !Task.isCancelled, showHistory else { return }
                    panelHeaderSettled = true
                }
            } else {
                // The overlays take the header back at
                // wherever the panel had scrolled it to,
                // then travel home with the morph.
                panelHeaderSettled = false
                panelHeaderTracking = false
                withAnimation(Self.historyMorphSpring) {
                    panelHeaderTop = 0
                }
                scheduleControlsHide()
            }
        }
        // Any tap anywhere (buttons included — this runs
        // alongside them) wakes the controls and restarts
        // the auto-hide countdown, except a tap on a
        // lyric line, which only seeks (see
        // seekFromLyricTap).
        .simultaneousGesture(
            TapGesture().onEnded { pokeControls() }
        )
        .onChange(of: player.currentTrack?.videoId) { _, _ in
            refreshOutputName()
            motionActive = false
        }
    }

    // MARK: - Background (generated palette pools, Apple Music style)

    private var backgroundGradient: some View {
        PlayerBackgroundView(
            clock: player.clock,
            palette: player.backgroundPalette,
            dominantColor: player.dominantColor,
            fallbackImage: player.backgroundImage,
            trackId: player.currentTrack?.videoId ?? "",
            softened: !showLyrics,
            animationsPaused: animationsPaused
        )
    }

    /// Motion artwork the Apple Music way: not a square
    /// card, but full-bleed from the top edge of the
    /// screen, edge to edge, fading into the background
    /// behind the title. Albums without motion but
    /// with tall still artwork show that extended
    /// jacket the same way (tracks with extended artwork show
    /// it in the player just like motion artwork);
    /// motion stays first choice. The height is derived from the
    /// existing layout (grab row + artwork + gaps +
    /// title block), so the title, seek bar and controls
    /// stay exactly where they are whether or not a
    /// track has motion artwork; only the square card
    /// fades out when the video arrives. The bottom
    /// scrim keeps the title readable over bright video,
    /// and the mask dissolves the video into the
    /// generated background instead of ending on a hard
    /// edge.
    private func fullBleedMotion(track: Track, geo: GeometryProxy) -> some View {
        let layout = artworkLayout(geo: geo)
        let height = windowInsets.top + 29 + artworkTopPad(geo: geo)
            + layout.size + layout.gapTop + 49 + layout.gapBottom + 24
        // The artwork's dissolve (its blur into the
        // background) starts a little above the title.
        // Both the motion video and the tall still take
        // the title's own place in the frame as their
        // anchor. The dissolve is a long linear ramp
        // down to the frame's bottom edge, so its first
        // stretch is barely visible: starting the ramp
        // only 18pt above the title reads on screen as
        // the artwork staying sharp past the title and
        // dissolving below it. The motion video
        // therefore starts its ramp 40pt above the
        // title's top, which puts the visible start of
        // the blur a little above the title; the tall
        // still keeps the 18pt start.
        let titleTop = height - 24 - 49 - layout.gapBottom
        let fadeStart = min(max((titleTop - 18) / max(height, 1), 0), 1)
        let motionFadeStart = min(max((titleTop - 40) / max(height, 1), 0), 1)
        return ZStack {
            MotionArtworkView(
                title: track.title,
                artist: track.displayArtist,
                album: track.album,
                allowsTallStill: true,
                motionFadeStart: motionFadeStart,
                tallFadeStart: fadeStart
            ) { active in
                motionActive = active
            }
            .frame(width: geo.size.width, height: height)
            if motionActive {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.52),
                        .init(color: .black.opacity(0.45), location: 0.88),
                        .init(color: .black.opacity(0.45), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                // The scrim dissolves on the same
                // schedule as the artwork's own fade
                // in MotionArtworkView, a little
                // above the title, so the gradient
                // and the blur do not start in two
                // different places.
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: fadeStart),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .frame(width: geo.size.width, height: height)
        .clipped()
        .opacity(motionActive ? 1 : 0)
        .animation(.easeInOut(duration: 0.45), value: motionActive)
        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        .allowsHitTesting(false)
    }

    /// Artwork size plus the gaps around the title block. The
    /// visual gap from the artwork's bottom edge to the title
    /// block equals the gap from the block to the seek bar:
    /// gapTop == gapBottom + 18 (the control block's offset,
    /// v1.8) + 12 (progress top padding) + 6.5 (bar top in
    /// its hit area). Lowering the control block in v1.8
    /// without touching this left the lower gap wider.
    private func landscapeLayout(track: Track, geo: GeometryProxy) -> some View {
        let leftWidth = geo.size.width * 0.42
        let artSide = min(leftWidth - 40, geo.size.height * 0.52)
        return HStack(spacing: 0) {
            VStack(spacing: 0) {
                grabHandle
                Group {
                    if let url = player.artworkURL(for: track) {
                        ArtworkImage(url: url) {
                                artworkPlaceholder
                        }
                    } else {
                        artworkPlaceholder
                    }
                }
                .frame(width: artSide, height: artSide)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.35), radius: 20, x: 0, y: 10)
                .scaleEffect(player.isPlaying ? 1.0 : 0.92)
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: player.isPlaying)
                .padding(.top, 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(track.shownArtist)
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    progressSection
                    transportRow
                    volumeRow
                    bottomRow
                }
                .padding(.horizontal, 20)
            }
            .frame(width: leftWidth)
            if showHistory {
                historyPanel(artworkInset: 20, headerInScroll: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LyricsView(
                    track: track,
                    state: lyricsState,
                    player: player,
                    transparentBackground: true,
                    focusTopFraction: max((37 + artSide / 2 - 29) / max(geo.size.height - 29, 1), 0),
                    animationsPaused: animationsPaused,
                    shareLyricsRequest: shareLyricsRequest
                ) { time in
                    seekFromLyricTap(to: time)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 29)
            }
        }
        .padding(.top, windowInsets.top)
        .padding(.bottom, windowInsets.bottom)
        .frame(width: geo.size.width, height: geo.size.height)
        .onAppear { showLyrics = true }
    }

    /// Short 9:16 screens (iPhone SE / 8 class, 667pt
    /// tall): the only screens whose player layout
    /// differs. Notch / Dynamic Island devices
    /// (812pt and up) keep the exact tuned layout.
    private func isShortScreen(geo: GeometryProxy) -> Bool {
        geo.size.height <= 720
    }

    /// Same short-screen test for the control rows,
    /// which have no GeometryProxy of their own.
    private var isShortScreenHeight: Bool {
        max(UIScreen.main.bounds.width, UIScreen.main.bounds.height) <= 720
    }

    /// Top padding above the big artwork. Short screens
    /// use the same 8pt as tall ones: with the artwork
    /// reaching the title/seek edges, that puts its top
    /// where the reference layout has it.
    private func artworkTopPad(geo: GeometryProxy) -> CGFloat {
        8
    }

    /// The lyrics/history header inset. On short screens
    /// the big artwork is much narrower than the region,
    /// so its corner inset is large; carrying that inset
    /// into the header squeezed the title/artist into a
    /// narrow marquee beside the small artwork and pushed
    /// the star/menu far from the edge. The header uses
    /// its own small inset there instead. On tall screens
    /// the header group sits at 12pt inside the region —
    /// the same left edge as the lyrics and the seek bar
    /// (both 12pt inside the region's 20pt page margin).
    /// It used to follow the big artwork's corner inset
    /// (~5.5pt on a 393pt phone), which left the small
    /// artwork and title ~6.5pt left of that edge. Position only: the artwork and
    /// title keep their sizes.
    private func headerInset(geo: GeometryProxy) -> CGFloat {
        isShortScreen(geo: geo) ? 2 : 12
    }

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
        let regionHeight = max(contentHeight - 331, 0)
        // Short screens scale the artwork by height as
        // well as width, so it stops crowding the title
        // and controls; taller screens keep the width
        // rule exactly as tuned.
        // Short screens: the artwork reaches the same
        // both edges as the title and seek bar (32 pt
        // margins), and the gaps around the title and
        // controls shrink to make room for it.
        if isShortScreen(geo: geo) {
            return (max(min(geo.size.width - 64, contentHeight - 251 - 85), 0), 20, 8)
        }
        let size = max(min(geo.size.width * 0.87, contentHeight - 331 - 8 - 58), 0)
        let total = max(regionHeight - artworkTopPad(geo: geo) - size - 48, 0)
        let gapBottom = max((total - 36.5) / 2, 0)
        return (size, total - gapBottom, gapBottom)
    }

    // MARK: - Grab handle and drag to dismiss

    /// The top row: always the plain grab capsule, like the
    /// stock app (its 履歴 / 消去 lives in the history section
    /// inside the panel's scroll content). The row's height is
    /// fixed so the layout below never shifts.
    private var grabHandle: some View {
        ZStack {
            Capsule()
                .fill(Color.white.opacity(0.35))
                .frame(width: 54, height: 5)
        }
        .frame(height: 29)
        .contentShape(Rectangle())
        .onTapGesture {
            if !showHistory { closePlayerAnimated() }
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
    /// The one exception is a tap on a lyric line: that
    /// tap seeks, and the controls stay as they were.
    private func pokeControls() {
        let now = Date()
        guard now >= suppressControlsPokeUntil else { return }
        guard controlsHidden else {
            scheduleControlsHide()
            return
        }
        // Do not wake yet. This watcher also sees a
        // lyric-line tap, and waking here then hiding
        // again in the seek handler flashed the
        // controls for an instant. The wake waits a beat; a lyric
        // seek cancels it, and only a tap that is not
        // on lyric text -- the empty space beside or
        // below a line -- brings the controls out.
        controlsWakeTask?.cancel()
        controlsWakeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled, controlsHidden,
                  Date() >= suppressControlsPokeUntil else { return }
            controlsWokeFromHiddenAt = Date()
            withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = false }
            scheduleControlsHide()
        }
    }

    /// Seeking by tapping a lyric line. The whole-player
    /// tap watcher also sees that tap and would wake the
    /// auto-hidden controls (tapping a lyric to jump brings the
    /// playback controls out). Whichever gesture ends
    /// first, the controls end up as they were before
    /// the tap: the watcher's wake is delayed and
    /// this cancels it. Controls that were
    /// already showing stay showing, with the auto-hide
    /// countdown restarted as for any other tap.
    private func seekFromLyricTap(to time: Double) {
        let now = Date()
        suppressControlsPokeUntil = now.addingTimeInterval(0.25)
        // Cancel the pending wake before it can show
        // anything; if a wake from this same tap has
        // somehow already landed, undo it without
        // animation so there is no visible flash.
        controlsWakeTask?.cancel()
        controlsWakeTask = nil
        if now.timeIntervalSince(controlsWokeFromHiddenAt) < 0.25 {
            controlsWokeFromHiddenAt = .distantPast
            controlsHideTask?.cancel()
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) { controlsHidden = true }
        } else if !controlsHidden {
            scheduleControlsHide()
        }
        player.seek(to: time)
    }

    private func scheduleControlsHide() {
        controlsHideTask?.cancel()
        guard showLyrics, !showHistory else { return }
        controlsHideTask = Task { @MainActor in
            // 8s: the 4s auto-hide in lyrics mode was
            // too fast.
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard !Task.isCancelled, showLyrics, !showHistory else { return }
            withAnimation(.easeInOut(duration: 0.35)) { controlsHidden = true }
        }
    }

    private func dismissPlayer() {
        player.isFullPlayerPresented = false
    }

    /// Drag down to dismiss, restored after it went missing (v0.79 removed it while fixing the open motion).
    /// It hangs only on places no other gesture competes
    /// for — the grab handle row, the artwork block, the
    /// lyrics/history header — so it can never be cancelled
    /// mid-drag and leave the player stuck halfway (the
    /// v0.74 bug, whose gesture covered the whole player and
    /// fought the seek/volume/scroll gestures). Past the
    /// threshold (or a flick) the player springs the rest
    /// of the way out with the finger's own velocity; short
    /// drags spring back the same way. The grab handle's
    /// tap runs the identical close (closePlayerAnimated).
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                guard !isClosingPlayer else { return }
                // The first translation already includes the
                // 5pt it took to recognise the gesture;
                // subtracting it makes the offset start at 0
                // and grow smoothly instead of jumping.
                if dismissDragStart == nil {
                    dismissDragStart = value.translation.height
                    isDismissDragging = true
                }
                dragOffset = max(value.translation.height - (dismissDragStart ?? 0), 0)
            }
            .onEnded { value in
                let start = dismissDragStart ?? 0
                dismissDragStart = nil
                isDismissDragging = false
                guard !isClosingPlayer else { return }
                let travelled = max(value.translation.height - start, 0)
                // Release velocity from the predicted end:
                // predictedEndTranslation is where the drag
                // would coast to, so the gap over the
                // system's prediction window approximates
                // the finger's speed in points per second.
                let velocity = (value.predictedEndTranslation.height
                                - value.translation.height) / 0.35
                if travelled > 110 || value.predictedEndTranslation.height - start > 240 {
                    closePlayerAnimated(initialVelocity: velocity)
                } else {
                    // Spring back, carrying the release
                    // velocity so an upward flick does not
                    // hesitate before returning.
                    let distance = max(dragOffset, 1)
                    withAnimation(.interpolatingSpring(
                        stiffness: 260, damping: 30,
                        initialVelocity: -velocity / distance)) {
                        dragOffset = 0
                    }
                }
            }
    }

    /// The one close path, shared by the swipe and the
    /// grab handle's tap: spring the overlay down by the
    /// measured player height (not a fixed guess), seeded
    /// with the release velocity, then remove the overlay
    /// with animations disabled once it is fully below
    /// the screen, so the tab interface behind is never
    /// composited against a half-removed player.
    private func closePlayerAnimated(initialVelocity: CGFloat = 0) {
        guard !isClosingPlayer else { return }
        isClosingPlayer = true
        isDismissDragging = false
        dismissDragStart = nil
        let target = playerHeight > 0
            ? playerHeight
            : max(UIScreen.main.bounds.width, UIScreen.main.bounds.height)
        let remaining = max(target - dragOffset, 1)
        // interpolatingSpring's initialVelocity is in
        // units of the animated value's total travel per
        // second, so normalise the finger speed by the
        // distance left to cover.
        let normalised = min(max(initialVelocity / remaining, 0), 12)
        // A critically-damped-ish spring: fast enough to
        // feel like the flick continues, no bounce back
        // into view at the end.
        let animation = Animation.interpolatingSpring(
            stiffness: 170, damping: 27,
            initialVelocity: normalised)
        withAnimation(animation) {
            dragOffset = target
        }
        // Wait for the spring to settle rather than a
        // fixed delay: the duration scales with how far
        // is left and how hard it was flicked. The
        // overlay is only removed once it is below the
        // screen, and the offset reset happens in the
        // same animation-disabled transaction, so it can
        // never flash back into place.
        let settle = min(max(0.42 - Double(normalised) * 0.02, 0.22), 0.5)
        closeFinishTask?.cancel()
        closeFinishTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(settle))
            guard !Task.isCancelled else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                dismissPlayer()
                dragOffset = 0
            }
            isClosingPlayer = false
        }
    }

    // MARK: - Artwork mode

    /// The current track's cover, from the copy already
    /// downloaded for the background and Now Playing
    /// where there is one: showing it directly keeps the
    /// header off the placeholder when a second load of
    /// the same URL through AsyncImage fails.
    @ViewBuilder
    private func currentArtworkImage(track: Track) -> some View {
        if track.videoId == player.currentTrack?.videoId,
           let image = player.artworkImage {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else if let url = player.artworkURL(for: track) {
            ArtworkImage(url: url) {
                    artworkPlaceholder
            }
        } else {
            artworkPlaceholder
        }
    }

    /// THE artwork — one single view for both modes. It sits with its
    /// top-left corner at the big artwork's top-left corner
    /// and only its SIZE animates between the big square
    /// and the 70pt header square, so the corner is pinned
    /// by construction. The earlier matched-geometry morph
    /// never delivered this on device — the small artwork
    /// landed offset and the shrink did not read as
    /// corner-pinned — so the
    /// morph is done by hand here instead.
    @ViewBuilder
    private func morphArtwork(track: Track, bigSize: CGFloat, inset: CGFloat, headerInset: CGFloat, topPad: CGFloat) -> some View {
        let small = showLyrics || showHistory
        let side = small ? 70 : bigSize
        return currentArtworkImage(track: track)
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: small ? 10 : 12))
        // With motion artwork playing full-bleed behind
        // everything, the square card itself goes away;
        // its placeholder keeps the layout (and the
        // dismiss-drag area) exactly as tuned.
        .opacity(small || !motionActive ? 1 : 0)
        .animation(.easeInOut(duration: 0.45), value: motionActive)
        .shadow(color: .black.opacity(small || motionActive ? 0 : 0.35), radius: small || motionActive ? 0 : 20, x: 0, y: small || motionActive ? 0 : 10)
        .scaleEffect(small ? 1.0 : (player.isPlaying ? 1.0 : 0.84))
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: player.isPlaying)
        // Lyrics toggle follows the Apple Music recording
        // (2026-12-21): the artwork's left edge stays pinned
        // while it shrinks to the header square in about
        // 0.26s with no overshoot, the title travelling with
        // it. History keeps its own spring.
        .animation(.spring(response: 0.26, dampingFraction: 1.0), value: showLyrics)
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: showHistory)
        // Hit testing is scoped to the artwork square
        // itself, BEFORE the padding / full-width frame
        // below: contentShape + tap + drag used to sit
        // after that frame, so the whole region width
        // was the artwork's hit area and, as an overlay
        // above the lyrics header, it swallowed taps
        // meant for the star and the ellipsis.
        .contentShape(RoundedRectangle(cornerRadius: small ? 10 : 12))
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
        .padding(.leading, small ? headerInset : inset)
        .padding(.top, small ? 8 : topPad)
        // Span the whole region width so the leading
        // inset is measured from the region's real
        // leading edge: as a shrink-wrapped child of
        // the top-leading ZStack, the artwork's
        // position depended on the widest sibling,
        // and it sat shifted left of centre (the
        // report). With the container spanning the
        // region, inset = (regionWidth - bigSize) / 2
        // centres the big artwork exactly, and the
        // small header artwork keeps that same
        // corner.
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The title / artist as a single overlay view, the
    /// same trick as the artwork (ジャケ写と同様に移動する). One view whose leading
    /// and top offsets and type sizes animate on the
    /// artwork morph's spring between the big title
    /// block under the artwork and the slot beside the
    /// small artwork in the lyrics/history header, so
    /// the text travels instead of popping. The star
    /// and the menu travel the same way in their own
    /// overlay (morphMenuCluster), so the whole title
    /// block shrinks into the header together.
    private func morphTitle(track: Track, bigTop: CGFloat, inset: CGFloat, regionWidth: CGFloat) -> some View {
        let small = showLyrics || showHistory
        // The exact width the title/artist may occupy,
        // computed here and handed to the marquee: the
        // marquee used to measure its own container, but
        // inside this overlay the measurement came back
        // as the text's full ideal width, so it never
        // scrolled and long titles punched straight
        // through the star / menu.
        let titleWidth = max(regionWidth - (small ? inset + 82 : 12) - 96, 80)
        // The buttons hug their words: at the full
        // available width, the empty stretch beside a
        // short title was still part of the button, so
        // tapping the background in the lyrics header
        // opened the album page.
        // The small header's type sizes follow the
        // reference Apple Music crop (2026-12-25):
        // measured at 3x, the title's cap height is
        // 32px (10.7pt, a 15pt font) against the 72pt
        // artwork, and the artist's is 27px (9pt, a
        // 13pt font). The lyrics header and the queue
        // panel header share those sizes; the big title
        // block keeps its own.
        let titleFont = UIFont.systemFont(ofSize: small ? 15 : 19, weight: small ? .semibold : .bold)
        let artistFont = UIFont.systemFont(ofSize: small ? 13 : 17, weight: .regular)
        let titleHeight: CGFloat = small ? 20 : 24
        let artistHeight: CGFloat = small ? 18 : 22
        let titleTextWidth = ceil((track.title as NSString).size(withAttributes: [.font: titleFont]).width) + 1
        let artistTextWidth = ceil((track.shownArtist as NSString).size(withAttributes: [.font: artistFont]).width) + 1
        // The small header's two lines sit close
        // together: no spacing between the line boxes,
        // whose own heights already carry the leading.
        // The top padding below keeps the block centred
        // on the artwork.
        return VStack(alignment: .leading, spacing: small ? 0 : 3) {
            HStack(spacing: 8) {
                Button {
                    openAlbum()
                } label: {
                    MarqueeText(
                        text: track.title,
                        uiFont: titleFont,
                        color: .white,
                        height: titleHeight,
                        width: min(titleTextWidth, titleWidth - (player.isLoading ? 34 : 0))
                    )
                    .equatable()
                }
                .buttonStyle(.plain)
                if player.isLoading {
                    LoadingDotsView()
                }
            }
            // Not straight to the artist page: the
            // name carries a pop-up menu in the Apple
            // Music form (2026-12-09) —
            // "アルバムへ移動" with the album name under
            // it, then "アーティストへ移動" with the
            // artist name under it. SwiftUI menus
            // cannot show subtitles, so the tap target
            // is a UIKit menu button laid over the
            // name (see ArtistNameMenuButton).
            ZStack {
                MarqueeText(
                    text: track.shownArtist,
                    uiFont: artistFont,
                    color: .white.opacity(0.55),
                    height: artistHeight,
                    width: min(artistTextWidth, titleWidth)
                )
                .equatable()
                ArtistNameMenuButton(
                    albumTitle: track.displayAlbum.isEmpty ? track.title : track.displayAlbum,
                    artistName: track.shownArtist,
                    onAlbum: openAlbum,
                    onArtist: openArtist
                )
                .frame(width: min(artistTextWidth, titleWidth), height: artistHeight)
            }
            .frame(width: min(artistTextWidth, titleWidth), alignment: .leading)
        }
        .frame(width: titleWidth, alignment: .leading)
        .padding(.leading, small ? inset + 82 : 12)
        .padding(.top, small ? 24 : bigTop)
        // Lyrics toggle follows the Apple Music recording
        // (2026-12-21): the artwork's left edge stays pinned
        // while it shrinks to the header square in about
        // 0.26s with no overshoot, the title travelling with
        // it. History keeps its own spring.
        .animation(Self.lyricsMorphSpring, value: showLyrics)
        .animation(Self.historyMorphSpring, value: showHistory)
    }

    /// The star + ellipsis as a single overlay view,
    /// the same trick as the artwork and the title
    /// (when switching
    /// to lyrics mode, the favourite button and such
    /// should also shrink and travel to the lyrics
    /// mode position, like the artwork). One view
    /// whose top and trailing offsets animate on the
    /// artwork morph's spring between the big title
    /// block's right end and the lyrics/history
    /// header's right end, instead of the two in-flow
    /// copies popping between modes. The cluster
    /// itself also narrows as it travels (its internal
    /// spacing tightens in the header), while the
    /// glyphs keep the sizes both modes share.
    private func morphMenuCluster(track: Track, bigTop: CGFloat, headerInset: CGFloat) -> some View {
        let small = showLyrics || showHistory
        return menuCluster(track: track, inHeader: small)
            .frame(height: small ? 86 : 49)
            .padding(.trailing, small ? headerInset : 12)
            .padding(.top, small ? 0 : bigTop)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .animation(Self.lyricsMorphSpring, value: showLyrics)
            .animation(Self.historyMorphSpring, value: showHistory)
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
            // The title / artist words and the star /
            // menu are the region's morph overlays now
            // (they travel to the lyrics header); this
            // row only keeps the block's height.
            Color.clear
                .frame(height: 49)
            Spacer()
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Artist / album navigation and the ellipsis menu

    private func openArtist() {
        guard let track = player.currentTrack, !track.artist.isEmpty else { return }
        Task {
            if let ref = try? await InnertubeClient.shared.searchArtist(query: track.artist) {
                // A real page in the selected tab's
                // stack, not a cover inside the player
                // route it, then close the player so
                // the page is what is on screen.
                router.openArtist(ref)
                player.isFullPlayerPresented = false
            }
        }
    }

    private func openAlbum() {
        guard let track = player.currentTrack else { return }
        Task {
            // The containing album, not the
            // pre-release single the track's stored
            // album name usually points at.
            if let item = await InnertubeClient.shared.albumPageItem(for: track) {
                router.openAlbum(item)
                player.isFullPlayerPresented = false
            }
        }
    }

    /// The favourite button's haptic: two firm "tocks",
    /// each a rigid impact at full intensity.
    private func favoriteTock() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        generator.impactOccurred(intensity: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
            generator.impactOccurred(intensity: 1.0)
        }
    }

    /// Whether the loaded lyrics can be shared as
    /// a lyric card (synced lines with text).
    private var canShareLyrics: Bool {
        guard case .loaded(let result) = lyricsState,
              let lines = result.syncedLines else { return false }
        return lines.contains {
            !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private var currentLyricsComposer: String? {
        guard case .loaded(let result) = lyricsState else { return nil }
        return result.composer
    }

    /// 問題を報告: opens a prefilled GitHub issue
    /// for this song (nothing is sent until the
    /// user submits it there).
    private func reportProblem(track: Track) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        var components = URLComponents()
        components.scheme = "https"
        components.host = "github.com"
        components.path = "/nununununununununununununu/LyricFlow/issues/new"
        components.queryItems = [
            URLQueryItem(name: "title", value: "問題の報告: \(track.title)"),
            URLQueryItem(name: "body", value: """
            曲名: \(track.title)
            アーティスト: \(track.displayArtist)
            アルバム: \(track.displayAlbum)
            videoId: \(track.videoId)
            LyricFlow: v\(version)

            問題の内容:
            """)
        ]
        if let url = components.url {
            openURL(url)
        }
    }

    /// The star + ellipsis cluster for the title block
    /// and the lyrics header.
    private func menuCluster(track: Track, inHeader: Bool) -> some View {
        PlayerMenuCluster(
            track: track,
            isFavorite: library.isFavorite(track),
            isPinned: library.isPinned(track),
            canShareLyrics: canShareLyrics,
            inHeader: inHeader,
            onFavorite: {
                favoriteTock()
                library.toggleFavorite(track)
            },
            onArtist: { openArtist() },
            onAlbum: { openAlbum() },
            onLyrics: {
                withAnimation(.spring(response: 0.26, dampingFraction: 1.0)) {
                    showHistory = false
                    showLyrics = true
                }
            },
            onLyricsSettings: { showLyricsSettings = true },
            playlists: library.userPlaylists,
            onAddToPlaylist: { playlist in
                library.addToPlaylist(track, playlistId: playlist.id)
            },
            onShare: { showShareSheet = true },
            onCreatePlaylist: { showCreatePlaylistAlert = true },
            onPin: { library.togglePinned(track) },
            onStation: { player.createStation(track, library: library) },
            onCredits: { showCredits = true },
            onShareLyrics: {
                showHistory = false
                showLyrics = true
                shareLyricsRequest += 1
            },
            onReport: { reportProblem(track: track) },
            onRemoveFromLibrary: { library.removeFromLibrary(track) }
        )
        .equatable()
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
            // The title / artist and the star / menu
            // are the region's morph overlays (they
            // travel here from the big title block);
            // the header only keeps their space.
            Spacer()
        }
        .padding(.vertical, 8)
    }

    // MARK: - Error banner

    private func errorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.white)
            LoginHintView(onDark: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.top, 14)
    }

    // MARK: - Progress bar

    /// The seek bar lives in its own leaf view that
    /// observes the playback clock directly, so the
    /// twenty-times-a-second time ticks re-render only
    /// the bar — never the rest of the player, whose
    /// menus must stay tappable during playback.
    private struct DolbyMark: View {
        private static let image: UIImage? = {
            guard let data = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAEsAAAA0CAYAAADCOsX+AAAC1klEQVR4nM2bTYhNYRjHf3dWEztpUkj5jpnFJSU7srBR5GMhKSXKRhYsrJUiNrPQJAuZSZHFyMbKRtGUMT4SU/JRCDFZUBa8Fq8jXXXOc855nvd5f3Xv5rzv//zv79z7drvnvZ0QQqAeL4DLwDDwpeZcbzYCR4DNwOwa86aALqE9p0MIZPzohhAmWr7GhyEE+hSu1jEgAPcVsjTZR+w1CaxrmdX390mJNcRyNxQzm7D8T49L2sGasgq2EsuuNsiu4hrw3CrcQlbBE2DEML+XAOy0PIGlLICDwLTxOYaIosyxlgWwDPhglD0EPDLK/o8UsgAGgFfKmQtJKArSyQJYRFyAtXijmCUipSyIC/ABhZwka1QvqWUBXGg5f0ylRQM8ZAE8bjhvFrBHs0gdvGQNAksbzEu6oPfiJQvqv7vmA0ssikjxlNUPLK4x/p5VESmesgDGa4xdYNZCiLesQeG4c6YthHjLAtguGHPUvIWAHGSd9C4gJQdZqyqO70rSQkAOsqrY7V2gIBdZQyXH1idrUUEusso+iu5fGQpykbXSu4CEXGTN9S4gIRdZufQoJZeSX70LSMhF1jPvAhJykVX2c81MshYV5CLrQcmxO8laVJCLrDKuehcoyEHW64rjo0laCMhB1lnvAlJykDUsGHPRvIUAb1nvhOMOmbYQ4i1rh3DcT+CbZREJ3rLq3LHZZNZCiKesui9+AvhuUUSKl6yPwO0G85rcxVbDS9a8hvPeA3c1i9TBQ9YZ2m0Z2qBVpC6pZb0Ejivk9Ctk1Ca1rDp7G8r4AWxRyhKTUlZHOe8Wcc99MlLJ0hZVcJOEm9usZU1hJ6rgCrDC+ByArazDQNcw/1+miRflk+VJLGRNEoufN8iuYgDDv6Roypoh3j1eq5jZhOvEi3VKO1hD1jjxis4B3irkaXGCKG0v8Lll1i9oLmuUuGuvA2zDeK1oyRjxjncH2A88bRr0GzGPV0yS/eDRAAAAAElFTkSuQmCC") else { return nil }
            return UIImage(data: data)
        }()

        var body: some View {
            if let image = Self.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            }
        }
    }

    private var progressSection: some View {
        ZStack(alignment: .bottom) {
            ProgressSection(clock: player.clock, duration: player.duration, topPadding: isShortScreenHeight ? 0 : 12) { target in
                player.seek(to: target)
            }
            HStack(spacing: 6) {
            if isAirPodsOutput && !sing.isEnabled {
                HStack(alignment: .center, spacing: 3) {
                    DolbyMark()
                        .frame(width: 12.4, height: 8.5)
                        .opacity(0.6)
                    Text("Dolby").font(.system(size: 12, weight: .semibold))
                        + Text("\u{2009}Atmos").font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.6))
            }
            }
            .offset(y: 1)
            .allowsHitTesting(false)
            if showSingSlider {
                Text("Sing")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
                    .offset(x: isAirPodsOutput && !sing.isEnabled ? 54 : 0, y: 1)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showSingSlider)
        .animation(.easeInOut(duration: 0.25), value: sing.isEnabled)
    }

    // MARK: - Transport

    private var transportRow: some View {
        HStack {
            Spacer()
            Button {
                player.playPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Color.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            Spacer()
            PlayPauseMorphButton(isPlaying: player.isPlaying, color: .white, glyphSize: 52, hitSize: 64) {
                player.togglePlayPause()
            }
            Spacer()
            Button {
                player.playNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Color.white)
                    .opacity(player.canPlayNext ? 1 : 0.3)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .disabled(!player.canPlayNext)
            Spacer()
        }
        .padding(.top, isShortScreenHeight ? 12 : 26)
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
                // alone made the bar jump in steps (the "only the volume bar doesn't move smoothly").
                let shownVolume = volumeDragFraction ?? player.outputVolume
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        // A hair of volume still shows a
                        // full round nub: at a few points
                        // wide the capsule clip ate the
                        // whole fill and the bar looked
                        // empty. The minimum width
                        // is fixed at the thick bar's
                        // height, not the current one:
                        // tied to barHeight, the nub
                        // shrank from 14 to 7 points wide
                        // when the finger lifted and the
                        // bar thinned, so the white part
                        // visibly moved.
                        .frame(width: shownVolume > 0
                               ? max(geo.size.width * CGFloat(shownVolume), 14)
                               : 0, height: barHeight)
                }
                .frame(height: barHeight)
                .clipShape(Capsule())
                .animation(.easeInOut(duration: 0.25), value: volumeBarThick)
                // Hardware-button volume changes arrive
                // in 1/16 steps; glide the fill to the
                // new value instead of snapping to it
                //. While
                // dragging, the fill follows the finger
                // directly with no animation lag. This
                // also smooths the hand-back to the
                // stepped system value after a drag.
                .animation(volumeDragFraction == nil
                           ? .easeInOut(duration: 0.3) : nil,
                           value: shownVolume)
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
                            // The system volume moves in
                            // 1/16 steps, so a finger
                            // position under half a step
                            // rounded to silence: the
                            // fill showed while dragging
                            // and vanished on release,
                            // looking exactly like zero
                            // volume. Any position
                            // off the left edge therefore
                            // means at least one step,
                            // and the fill shows that
                            // effective value, so release
                            // changes nothing. Only the
                            // left edge itself is zero.
                            let effective = fraction > 0
                                ? max(Double(fraction), 1.0 / 16.0)
                                : 0
                            volumeDragFraction = effective
                            player.setOutputVolume(effective)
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
        .padding(.top, isShortScreenHeight ? 18 : 48)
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

    @AppStorage("showTranslation") private var showTranslation: Bool = false
    @State private var showLyricsMenu = false
    @ObservedObject private var sing = SingController.shared
    /// Sing is a beta feature: the first time the user
    /// turns it on, a notice explains that before Sing
    /// starts. Shown once; cancelling leaves it unseen
    /// so the next tap explains again.
    @AppStorage("singBetaNoticeShown") private var singBetaNoticeShown: Bool = false
    @State private var showSingBetaNotice = false
    @State private var showSingSlider = false
    @State private var singDragStartLevel: Double? = nil
    @State private var singCollapseTask: Task<Void, Never>? = nil
    @State private var singLevelTask: Task<Void, Never>? = nil

    /// The expanded Sing capsule collapses back to the
    /// round button a few seconds after the last touch,
    /// even while Sing stays on — like the system volume HUD.
    private func scheduleSingCollapse() {
        singCollapseTask?.cancel()
        singCollapseTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled, showSingSlider else { return }
            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                showSingSlider = false
            }
        }
    }

    /// Step the vocal level itself (not just the fill)
    /// so the vocals fade down/up with the bar instead
    /// of jumping. Dragging the capsule cancels this
    /// and takes over manually.
    private func animateSingLevel(to target: Double, collapseAfter: Bool = false) {
        singLevelTask?.cancel()
        let start = sing.vocalLevel
        singLevelTask = Task { @MainActor in
            let steps = 36
            for step in 1...steps {
                try? await Task.sleep(nanoseconds: 16_000_000)
                guard !Task.isCancelled else { return }
                let t = Double(step) / Double(steps)
                let eased = t * t * (3 - 2 * t)
                sing.vocalLevel = start + (target - start) * eased
            }
            sing.vocalLevel = target
            if collapseAfter {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                    showSingSlider = false
                }
            }
        }
    }

    /// One tap on the Sing button turns Sing on: the
    /// bar stretches out and the vocal level animates
    /// down by itself (no manual lowering needed),
    /// then the bar stays up a few seconds so it can
    /// still be dragged to taste. Tapping again while
    /// on restores the vocals and collapses.
    private func toggleSing() {
        // Beta notice before Sing first starts (turning
        // it off never needs the notice).
        if !sing.isEnabled && !singBetaNoticeShown {
            showSingBetaNotice = true
            return
        }
        singCollapseTask?.cancel()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            showSingSlider = true
        }
        if sing.isEnabled {
            animateSingLevel(to: 1, collapseAfter: true)
        } else {
            animateSingLevel(to: 0)
            scheduleSingCollapse()
        }
    }

    /// Apple Music Sing-style control: the round mic
    /// button itself stretches upward into a vertical
    /// Liquid Glass capsule.
    /// The white fill rising from the bottom is the
    /// vocal level, the mic glyph stays at the bottom
    /// of the capsule, and dragging anywhere on the
    /// capsule sets the level. Tapping the button
    /// toggles Sing (see toggleSing); a tap on the
    /// mic zone at the bottom of the expanded capsule
    /// turns it back off. The capsule's bottom edge
    /// never moves: the 168 pt frame is bottom-aligned
    /// and the overlay offset puts that edge where the
    /// old round button's bottom was.
    private func singIconImage(color: Color) -> some View {
        Image("SingIcon")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 23, height: 23)
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
    }

    private var singControl: some View {
        let capsuleHeight: CGFloat = showSingSlider ? 88 : 40
        // A few percent of level is only a few points of
        // fill, and the capsule's round bottom clip plus
        // the mic glyph ate it whole, so the bar looked
        // empty. Any level above zero keeps a visible
        // nub at the bottom; the dark half of the icon
        // is masked to the same height.
        let fillHeight: CGFloat = sing.vocalLevel > 0
            ? max(capsuleHeight * CGFloat(sing.vocalLevel), 12)
            : 0
        return HStack(alignment: .bottom, spacing: 8) {
            if showSingSlider, let statusText = sing.statusText {
                Text(statusText)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 130, alignment: .trailing)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .modifier(SingGlassModifier())
                    .transition(.opacity)
            }
            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(Color.white.opacity(showSingSlider ? 0.16 : (sing.isEnabled ? 0.55 : 0.35)))
                if showSingSlider {
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(height: fillHeight)
                }
                // Two-tone icon: white over the glass,
                // dark where the white level fill covers
                // it, masked to exactly the fill height.
                // A single colour switched at 45% left
                // the white icon on the white fill around
                // a third level (the fill reaches the
                // icon's top at about 36%), so it washed
                // out completely there.
                ZStack {
                    singIconImage(color: .white)
                    if showSingSlider {
                        singIconImage(color: .black.opacity(0.75))
                            .mask(alignment: .bottom) {
                                Rectangle()
                                    .frame(width: 40,
                                           height: min(40, fillHeight))
                            }
                    } else if sing.isEnabled {
                        singIconImage(color: .black.opacity(0.7))
                    }
                }
                .frame(width: 40, height: 40)
            }
            .frame(width: 40, height: capsuleHeight)
            .clipShape(Capsule())
            .modifier(SingGlassModifier())
            .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.5))
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard showSingSlider else { return }
                        singLevelTask?.cancel()
                        if singDragStartLevel == nil {
                            singDragStartLevel = sing.vocalLevel
                        }
                        let fraction = 1 - (value.location.y / capsuleHeight)
                        sing.vocalLevel = Double(min(max(fraction, 0), 1))
                        scheduleSingCollapse()
                    }
                    .onEnded { value in
                        let moved = hypot(value.translation.width, value.translation.height)
                        if !showSingSlider {
                            toggleSing()
                        } else if moved < 6 && value.startLocation.y > capsuleHeight - 44 {
                            // Tap on the mic zone: undo the
                            // level this touch set, then
                            // turn Sing off (or just
                            // collapse if it was already
                            // back at full vocals).
                            if let startLevel = singDragStartLevel {
                                sing.vocalLevel = startLevel
                            }
                            singCollapseTask?.cancel()
                            if sing.isEnabled {
                                animateSingLevel(to: 1, collapseAfter: true)
                            } else {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                    showSingSlider = false
                                }
                            }
                        } else {
                            scheduleSingCollapse()
                        }
                        singDragStartLevel = nil
                    }
            )
            .accessibilityLabel("Sing")
            .accessibilityValue("\(Int(sing.vocalLevel * 100))%")
        }
        .frame(height: 168, alignment: .bottom)
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: showSingSlider)
    }

    private func lyricsHeight(geo: GeometryProxy) -> CGFloat {
        let region = max(geo.size.height - windowInsets.top - windowInsets.bottom - 331, 0)
        return region - 86 + (controlsHidden ? 302 : 0)
    }

    private var isForeignLyrics: Bool {
        guard case .loaded(let result) = lyricsState,
              let lines = result.syncedLines else { return false }
        let text = lines.prefix(20).map(\.text).joined()
        let kana = text.unicodeScalars.filter {
            (0x3040...0x30FF).contains($0.value)
        }.count
        return kana < max(text.count / 10, 1)
    }

    private var hasLyrics: Bool {
        if case .failed = lyricsState { return false }
        return true
    }

    /// The glyphs for the list mark's playback-mode
    /// badge: shuffle while shuffling, repeat (or
    /// repeat.1 for one song) while repeating, both
    /// when both are on, and nothing in plain
    /// sequential playback.
    private var playbackModeBadgeSymbols: [String] {
        var symbols: [String] = []
        if player.shuffleEnabled { symbols.append("shuffle") }
        if player.repeatMode != .off {
            symbols.append(player.repeatMode == .one ? "repeat.1" : "repeat")
        }
        return symbols
    }

    private var bottomRow: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 1.0)) {
                    showHistory = false
                    showLyrics.toggle()
                }
            } label: {
                Group {
                    if showLyrics {
                        // Active state: keep
                        // the v17.48 look -- pale disc,
                        // pale quote marks -- but the
                        // part that was black (the
                        // bubble) is transparent, so
                        // the background shows through
                        // the bubble shape, disc
                        // included. Drawing the symbol
                        // as-is in destinationOut with
                        // only its bubble layers opaque
                        // erases exactly the bubble
                        // shape out of the disc inside
                        // the compositing group. That
                        // alone also erases the disc
                        // under the quotes -- the
                        // bubble layer is the whole
                        // bubble shape, quote area
                        // included, and the clear
                        // quote layer protects
                        // nothing -- so the quotes
                        // vanished with it. The
                        // same symbol is therefore
                        // drawn once more on top with
                        // only its quote layer opaque,
                        // in the disc's pale colour,
                        // so the pale quotes float
                        // inside the transparent
                        // bubble shape. Disc 34 and
                        // glyph 20pt, exactly the off
                        // state's size, so the icon
                        // does not change apparent
                        // size.
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.55))
                                .frame(width: 34, height: 34)
                            Image(systemName: "quote.bubble.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(
                                    Color.clear,
                                    Color.black,
                                    Color.black
                                )
                                .blendMode(.destinationOut)
                            Image(systemName: "quote.bubble.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(
                                    Color.white.opacity(0.55),
                                    Color.clear,
                                    Color.clear
                                )
                        }
                        .compositingGroup()
                    } else {
                        Image(systemName: "quote.bubble")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }
                .frame(width: 44, height: 44)
                .opacity(hasLyrics ? 1 : 0.3)
                // The icon itself swaps the instant it
                // is tapped (it felt laggy). The
                // toggle runs inside the 0.26s lyrics
                // spring, and a conditional swap
                // inside an animated transaction
                // crossfades on that spring, so the
                // disc faded in slowly instead of
                // appearing at once. Clearing the
                // animation for this label only makes
                // the icon change immediately while
                // the title row and lyrics keep their
                // spring exactly as before.
                .transaction { $0.animation = nil }
            }
            .disabled(!hasLyrics)
            Spacer()
            // The route button: while AirPods are the output
            // it shows the AirPods glyph;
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
                    // The SF Symbol for the first-generation AirPods Pro (their
                    // pick, 2026-12-09; it replaces the
                    // embedded image of their own AirPods
                    // used until v1.97).
                    Image(systemName: resolvedAirpodsSymbol)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 44, height: 44)
                } else if outputIsWired {
                    Image(systemName: "headphones")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 44, height: 44)
                } else if outputIsBluetooth {
                    Image(uiImage: Self.bluetoothSpeakerImage)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 26, height: 20)
                        .frame(width: 44, height: 44)
                } else {
                    Image(systemName: "airplayaudio")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 44, height: 44)
                }
            }
            .overlay(alignment: .bottom) {
                // The connected device's name under
                // the route button, only while the
                // output is external; an overlay so
                // the frozen row layout never moves.
                // Centred in the row's bottom padding
                // band (20pt, 10pt on short screens)
                // so the spacing above and below the
                // name is equal: the ~12pt-tall text
                // hangs 16pt (11pt short) below the
                // button frame, leaving the same gap
                // on both sides of it.
                if let shownRouteName {
                    Text(shownRouteName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                        .frame(width: 130)
                        .offset(y: isShortScreenHeight ? 11 : 16)
                        .allowsHitTesting(false)
                }
            }
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    if !showHistory { showLyrics = false }
                    showHistory.toggle()
                }
            } label: {
                Group {
                    if showHistory {
                        // Same disc as the lyrics button's
                        // active state (same size, same colour) — a pale
                        // translucent 34pt disc with the
                        // glyph cut out of it. (It used to be
                        // a solid white disc filling the
                        // whole 44pt frame.)
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.5))
                                .frame(width: 34, height: 34)
                            Image(systemName: "list.bullet")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.black)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    } else {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }
                .frame(width: 44, height: 44)
                .overlay(alignment: .topTrailing) {
                    // The playback-mode badge on the list
                    // mark's top-right corner (show
                    // the playback mode at the list mark's
                    // top right, like the image). A pale
                    // disc overlapping the corner carries
                    // the shuffle and/or repeat glyph while
                    // those modes are on, and follows them
                    // as they change; with both on, the
                    // disc stretches into a pill holding
                    // both. Autoplay is not badged: it is
                    // on by default, so its badge would sit
                    // there permanently. An overlay, so the
                    // frozen row layout never moves.
                    if !showHistory, !playbackModeBadgeSymbols.isEmpty {
                        HStack(spacing: 1) {
                            ForEach(playbackModeBadgeSymbols, id: \.self) { symbol in
                                Image(systemName: symbol)
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(Color.white)
                            }
                        }
                        .padding(.horizontal, playbackModeBadgeSymbols.count > 1 ? 4 : 0)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Color.white.opacity(0.35), in: Capsule())
                        .offset(x: 6, y: -6)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: playbackModeBadgeSymbols)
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
        .padding(.top, isShortScreenHeight ? 8 : 18)
        .padding(.bottom, isShortScreenHeight ? 10 : 20)
        .padding(.horizontal, 48)
    }

    // MARK: - History panel (the list button, Apple Music style)

    /// Shown in the artwork region when the list button is on:
    /// a History header with a Clear button and the play history
    /// as artwork rows, with the up-next queue below it. The
    /// controls under the region never move.
    /// The history panel, modelled on the stock app's:
    /// one scrolling column with the history above the
    /// current track's header and the queue below it.
    /// The big artwork's top-left corner inside the
    /// region: it is horizontally centred and sits 8pt
    /// below the region's top. The lyrics/history header
    /// artwork is inset to that same corner, so the
    /// matched-geometry shrink keeps the corner exactly
    /// where it was and the image simply gets smaller in
    /// place — the real app's behaviour, and the explicit request.
    private func artworkCornerInset(geo: GeometryProxy) -> CGFloat {
        max((geo.size.width - 40 - artworkLayout(geo: geo).size) / 2, 0)
    }

    private func historyPanel(artworkInset: CGFloat, headerInScroll: Bool = false) -> some View {
        // The whole panel scrolls as one column, like
        // the stock app: the history sits above the
        // current track's header, hidden when the panel
        // opens at the header, and pulling down brings
        // it out from above the artwork. While the
        // opening morph travels, a spacer keeps the
        // overlays' space; once it lands, the header
        // itself sits in this column and scrolls with
        // the history and the queue as one piece.
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 2) {
                        HStack {
                            Text("履歴")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button("消去") {
                                library.clearHistory()
                            }
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.85))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 6)
                        .padding(.bottom, 4)
                        if library.history.isEmpty {
                            Text("履歴はありません")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)
                        }
                        ForEach(Array(library.history.reversed())) { track in
                            panelRow(track) {
                                player.select(track, library: library, queue: library.history)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showHistory = false
                                }
                            }
                        }
                        if let track = player.currentTrack {
                            Group {
                                if headerInScroll || panelHeaderSettled {
                                    panelHeaderRow(track: track)
                                } else {
                                    lyricsHeader(track: track)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                GeometryReader { headerGeo in
                                    Color.clear
                                        .preference(
                                            key: PanelHeaderTopKey.self,
                                            value: headerGeo.frame(in: .named("historyPanel")).minY
                                        )
                                        .preference(
                                            key: PanelHeaderContentKey.self,
                                            value: headerGeo.frame(in: .named("historyPanelContent")).minY
                                        )
                                }
                            )
                            .id("panelHeader")
                        }
                        HStack(spacing: 12) {
                            playbackPill(systemImage: "shuffle", active: player.shuffleEnabled) {
                                player.toggleShuffle()
                            }
                            playbackPill(systemImage: player.repeatMode == .one ? "repeat.1" : "repeat", active: player.repeatMode != .off) {
                                player.cycleRepeat()
                            }
                            playbackPill(systemImage: "infinity", active: player.autoplayEnabled) {
                                player.autoplayEnabled.toggle()
                                if player.autoplayEnabled {
                                    loadRecommendations()
                                }
                            }
                            playbackPill(systemImage: "arrow.2.squarepath", active: player.crossfadeEnabled) {
                                player.crossfadeEnabled.toggle()
                            }
                        }
                        .padding(.top, 6)
                        .padding(.bottom, 4)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("再生を続ける")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.white)
                                Spacer()
                                if player.autoplayEnabled {
                                    Button {
                                        loadRecommendations(force: true)
                                    } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(.white.opacity(0.85))
                                    }
                                    .buttonStyle(.plain)
                                }
                                if !upcomingTracks.isEmpty {
                                    Button("消去") {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            player.clearUpcoming()
                                        }
                                    }
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.85))
                                }
                            }
                            if player.autoplayEnabled {
                                Text("同じようなミュージックを AutoPlay 中")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .lineLimit(1)
                            } else if let album = player.currentTrack?.displayAlbum, !album.isEmpty {
                                Text("再生元: \(album)")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                        .id("panelUpNext")
                        if upcomingTracks.isEmpty && !player.autoplayEnabled {
                            Text("キューは空です")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)
                        }
                        ForEach(upcomingTracks) { track in
                            panelRow(track, queueStyle: true) {
                                player.select(track, library: library, queue: player.queue)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showHistory = false
                                }
                            }
                            .contextMenu {
                                Button {
                                    player.moveUpcoming(track, earlier: true)
                                } label: {
                                    Label("上に移動", systemImage: "arrow.up")
                                }
                                Button {
                                    player.moveUpcoming(track, earlier: false)
                                } label: {
                                    Label("下に移動", systemImage: "arrow.down")
                                }
                                Button(role: .destructive) {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        player.removeFromQueue(track)
                                    }
                                } label: {
                                    Label("キューから削除", systemImage: "trash")
                                }
                            }
                        }
                        // With AutoPlay on, the recommended
                        // tracks continue the queue directly
                        // under the heading, in the same
                        // large rows, with no section header
                        // of their own.
                        if !player.autoplayEnabled {
                            HStack {
                                Text("おすすめの曲")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Button {
                                    loadRecommendations(force: true)
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.85))
                                }
                                .buttonStyle(.plain)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 18)
                            .padding(.bottom, 4)
                        }
                        if recommendedLoading && recommendedTracks.isEmpty {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .tint(.white)
                                Text("おすすめを読み込んでいます")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                        } else if recommendedTracks.isEmpty {
                            HStack(spacing: 12) {
                                Text("おすすめを取得できませんでした")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.55))
                                Button("再読み込み") {
                                    loadRecommendations(force: true)
                                }
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.85))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                        }
                        ForEach(recommendedTracks) { track in
                            panelRow(track,
                                     queueStyle: player.autoplayEnabled,
                                     trailingSymbol: player.autoplayEnabled ? nil : "plus") {
                                player.playRecommended(track, library: library)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showHistory = false
                                }
                            } trailingAction: {
                                player.addToQueue(track, library: library)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    recommendedTracks.removeAll { $0.videoId == track.videoId }
                                }
                            }
                            .contextMenu {
                                Button {
                                    player.playNextAfterCurrent(track, library: library)
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        recommendedTracks.removeAll { $0.videoId == track.videoId }
                                    }
                                } label: {
                                    Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                                }
                                Button {
                                    player.addToQueue(track, library: library)
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        recommendedTracks.removeAll { $0.videoId == track.videoId }
                                    }
                                } label: {
                                    Label("キューに追加", systemImage: "text.append")
                                }
                            }
                        }
                    }
                    .coordinateSpace(name: "historyPanelContent")
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                    .frame(minHeight: 900, alignment: .top)
                    .padding(.horizontal, artworkInset)
                }
                .coordinateSpace(name: "historyPanel")
                .scrollTargetBehavior(PanelSnapBehavior(headerOffset: panelHeaderContentY + 4))
                .onPreferenceChange(PanelHeaderTopKey.self) { top in
                    if panelHeaderTracking {
                        panelHeaderTop = top
                    }
                }
                .onPreferenceChange(PanelHeaderContentKey.self) { contentY in
                    if abs(contentY - panelHeaderContentY) > 0.5 {
                        panelHeaderContentY = contentY
                    }
                }
                .onAppear {
                    proxy.scrollTo("panelHeader", anchor: .top)
                    DispatchQueue.main.async {
                        panelHeaderTracking = true
                    }
                    loadRecommendations()
                }
                .onChange(of: player.currentTrack?.videoId) { _, _ in
                    loadRecommendations()
                }
        }
    }

    /// The current track's header as part of the panel's
    /// scroll column: the same artwork, title, artist and
    /// star/menu the morph overlays carry, at the same
    /// sizes and in the same 86pt slot, so the hand-over
    /// between the two is invisible and the header then
    /// scrolls with the rest of the panel.
    private func panelHeaderRow(track: Track) -> some View {
        GeometryReader { geo in
            let titleFont = UIFont.systemFont(ofSize: 15, weight: .semibold)
            let artistFont = UIFont.systemFont(ofSize: 13, weight: .regular)
            let titleWidth = max(geo.size.width - 166, 80)
            let titleTextWidth = ceil((track.title as NSString).size(withAttributes: [.font: titleFont]).width) + 1
            let artistTextWidth = ceil((track.shownArtist as NSString).size(withAttributes: [.font: artistFont]).width) + 1
            HStack(spacing: 12) {
                currentArtworkImage(track: track)
                    .frame(width: 70, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .contentShape(RoundedRectangle(cornerRadius: 10))
                    .onTapGesture {
                        showHistory = false
                        showLyrics = false
                    }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Button {
                            openAlbum()
                        } label: {
                            MarqueeText(
                                text: track.title,
                                uiFont: titleFont,
                                color: .white,
                                height: 20,
                                width: min(titleTextWidth, titleWidth - (player.isLoading ? 34 : 0))
                            )
                            .equatable()
                        }
                        .buttonStyle(.plain)
                        if player.isLoading {
                            LoadingDotsView()
                        }
                    }
                    ZStack {
                        MarqueeText(
                            text: track.shownArtist,
                            uiFont: artistFont,
                            color: .white.opacity(0.55),
                            height: 18,
                            width: min(artistTextWidth, titleWidth)
                        )
                        .equatable()
                        ArtistNameMenuButton(
                            albumTitle: track.displayAlbum.isEmpty ? track.title : track.displayAlbum,
                            artistName: track.shownArtist,
                            onAlbum: openAlbum,
                            onArtist: openArtist
                        )
                        .frame(width: min(artistTextWidth, titleWidth), height: 18)
                    }
                    .frame(width: min(artistTextWidth, titleWidth), alignment: .leading)
                }
                .frame(width: titleWidth, alignment: .leading)
                Spacer(minLength: 0)
                menuCluster(track: track, inHeader: true)
            }
            .frame(width: geo.size.width, height: 86)
        }
        .frame(height: 86)
    }

    private var upcomingTracks: [Track] {
        guard let current = player.currentTrack,
              let idx = player.queue.firstIndex(where: { $0.videoId == current.videoId }) else {
            return []
        }
        return Array(player.queue.dropFirst(idx + 1))
    }

    /// Fetches the panel's おすすめの曲 from the
    /// catalog recommendation engine, once per track
    /// (the 更新 button forces a refetch). Tracks that
    /// have since been queued drop out of the list.
    private func loadRecommendations(force: Bool = false) {
        guard let current = player.currentTrack else { return }
        if !force, recommendedForId == current.videoId, !recommendedTracks.isEmpty {
            let queued = Set(player.queue.map { $0.videoId })
            recommendedTracks.removeAll { queued.contains($0.videoId) }
            return
        }
        if recommendedLoading, recommendedForId == current.videoId { return }
        recommendedForId = current.videoId
        recommendedLoading = true
        Task {
            let tracks = await player.recommendations()
            guard recommendedForId == current.videoId else { return }
            recommendedTracks = tracks
            recommendedLoading = false
        }
    }

    /// One of the history panel's playback pills: a
    /// translucent capsule with a centred glyph; active
    /// pills are near-white with a dark glyph, like the
    /// stock app.
    private func playbackPill(systemImage: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(active ? Color.black : Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(Capsule().fill(active ? Color.white.opacity(0.92) : Color.white.opacity(0.16)))
        }
        .buttonStyle(.plain)
    }

    private func panelRow(_ track: Track,
                          queueStyle: Bool = false,
                          trailingSymbol: String? = nil,
                          action: @escaping () -> Void,
                          trailingAction: (() -> Void)? = nil) -> some View {
        HStack(spacing: 4) {
        Button(action: action) {
            HStack(spacing: 12) {
                TrackArtworkImage(track: track) {
                    Color.white.opacity(0.12)
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(1)
                    Text(track.shownArtist)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(queueStyle ? 0.55 : 0.5))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        if queueStyle {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.35))
                .frame(width: 32, height: 32)
                .allowsHitTesting(false)
        }
        if let trailingSymbol, let trailingAction {
            Button(action: trailingAction) {
                Image(systemName: trailingSymbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        }
    }

    // MARK: - Helpers

    private func refreshOutputName() {
        let output = AVAudioSession.sharedInstance().currentRoute.outputs.first
        outputName = output?.portName ?? "iPhone"
        // AirPods detection by PORT TYPE, not just the name:
        // v0.81 matched the port name against "AirPods" and
        // the icon never changed on device (a renamed unit,
        // or a name in another form, slips past). A Bluetooth
        // audio output on this phone is AirPods;
        // the model still comes from the name when it has one.
        if let portType = output?.portType {
            outputIsBluetooth = portType == .bluetoothA2DP
                || portType == .bluetoothHFP
                || portType == .bluetoothLE
            outputIsExternal = portType != .builtInSpeaker && portType != .builtInReceiver
            outputIsWired = portType == .headphones || portType == .usbAudio || portType == .airPlay
        } else {
            outputIsBluetooth = false
            outputIsExternal = false
            outputIsWired = false
        }
    }

    /// The name shown under the route button: the
    /// connected device's name while the output is
    /// external (AirPods, an AirPlay speaker, wired
    /// headphones...), and nothing at all while the
    /// iPhone itself is playing.
    private var externalRouteName: String? {
        outputIsExternal && !outputName.isEmpty ? outputName : nil
    }

    /// The device name actually shown: the Settings
    /// toggle (added 2026-12-10) can hide it. The
    /// controls container's extra height follows
    /// this, not the raw route name, so hiding the
    /// name also closes the gap it lived in.
    private var shownRouteName: String? {
        routeNameVisible ? externalRouteName : nil
    }

    /// The AirPods glyph for the route button, from
    /// the Settings icon choice (added 2026-12-10).
    /// Falls back through plainer symbols when the
    /// chosen generation's symbol is not in the
    /// system catalogue, so the button never renders
    /// empty.
    private var resolvedAirpodsSymbol: String {
        let wanted = AppSettings.airpodsSymbol(for: airpodsIconChoice)
        if UIImage(systemName: wanted) != nil { return wanted }
        if UIImage(systemName: "airpods.pro") != nil { return "airpods.pro" }
        return "airpods"
    }

    private var isAirPodsOutput: Bool {
        // Bluetooth AND a name match (Bluetooth alone would flip the icon for any
        // Bluetooth speaker). The name is either the stock
        // "AirPods" name, or the custom name registered in
        // Settings — a renamed unit (to
        // "だいふくさん"), which no built-in rule could
        // ever match, so they register it themselves.
        guard outputIsBluetooth else { return false }
        if outputName.range(of: "airpod", options: .caseInsensitive) != nil { return true }
        let custom = airPodsCustomName.trimmingCharacters(in: .whitespaces)
        return !custom.isEmpty && outputName.contains(custom)
    }

    private var currentLyricsProviderLabel: String? {
        if case .loaded(let result) = lyricsState { return result.provider }
        return nil
    }

    private func loadLyrics() async {
        guard let track = player.currentTrack else { return }
        // Already loaded earlier (the player was
        // closed and reopened): show it as-is, no
        // reload and no loading state.
        if let cached = LyricsClient.shared.cachedLyrics(for: track) {
            lyricsState = .loaded(cached)
            let withParts = await applyPartInfo(to: cached, track: track)
            await applyAIBreaks(to: withParts, track: track)
            return
        }
        lyricsState = .loading
        do {
            let result = try await LyricsClient.shared.fetchLyrics(for: track)
            if player.currentTrack?.videoId == track.videoId {
                lyricsState = .loaded(result)
            }
            // Part data (who sings which line) is
            // fetched in parallel with the display,
            // never before it: the lyrics show as
            // soon as they load, and the left/right
            // split lands when lrc.red answers.
            let withParts = await applyPartInfo(to: result, track: track)
            await applyAIBreaks(to: withParts, track: track)
        } catch {
            if player.currentTrack?.videoId == track.videoId {
                lyricsState = .failed("LRCLIB had no synced lyrics for this song, and the YouTube Music fallback failed: \(error.localizedDescription)")
            }
        }
    }

    /// Attaches lrc.red part data after the lyrics
    /// are already on screen (see
    /// LyricsClient.applyLrcRedParts). Returns the
    /// result to continue with -- the merged one
    /// when part data matched, the input otherwise
    /// -- and keeps the cache and the screen on
    /// the merged copy.
    private func applyPartInfo(to result: LyricsResult, track: Track) async -> LyricsResult {
        guard let merged = await LyricsClient.shared.applyLrcRedParts(to: result, track: track)
        else { return result }
        LyricsClient.shared.storeInCache(merged, for: track)
        if player.currentTrack?.videoId == track.videoId {
            lyricsState = .loaded(merged)
        }
        return merged
    }

    /// Fills in AI line-break positions after the
    /// lyrics are already on screen (Gemini, when a
    /// key is set in Settings; cached per song, so
    /// this is usually instant or a no-op). The
    /// updated result goes back into the lyrics
    /// cache so a reopened player keeps the breaks.
    private func applyAIBreaks(to result: LyricsResult, track: Track) async {
        guard let lines = result.syncedLines,
              !lines.contains(where: { !$0.aiBreaks.isEmpty }) else { return }
        let breaks = await GeminiLineBreakClient.shared.breaks(track: track, lines: lines)
        guard !breaks.isEmpty else { return }
        var updated = result
        updated.syncedLines = lines.map { line in
            var line = line
            if let offsets = breaks[line.index] { line.aiBreaks = offsets }
            return line
        }
        LyricsClient.shared.storeInCache(updated, for: track)
        if player.currentTrack?.videoId == track.videoId {
            lyricsState = .loaded(updated)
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
    // bit dark and grey next to it in .
    /// For background pools: a touch more saturation,
    /// slightly darker — the reference pools are
    /// vivid but never bright.
    func backgroundPoolColor() -> UIColor {
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        let lifted = b < 0.5 ? min(b * 1.55, 0.75) : min(b * 1.08, 0.96)
        // Highly saturated colours of any hue blow
        // out in the lyrics background (the Doodle
        // report; not just reds and purples): soft-cap
        // just those instead of desaturating everything
        // toward monochrome. Less saturated colours
        // keep the vivid treatment.
        if s > 0.55 {
            return UIColor(hue: h, saturation: min(s * 1.05, 0.72),
                           brightness: min(lifted, 0.62), alpha: a)
        }
        return UIColor(hue: h, saturation: min(s * 1.3, 1.0),
                       brightness: lifted, alpha: a)
    }

    /// For the album page's generated background: the
    /// pools take turns sitting brighter and darker
    /// than the jacket colour, with a slight hue
    /// swing, so the pattern reads even when the
    /// jacket is one flat colour. The New My Normal
    /// single is almost all one dark green, and its
    /// palette extraction keeps only near-identical
    /// greens (the bright liquid border is a small
    /// share and its hue is too close to the dominant
    /// green to survive the separation rule), so the
    /// pools matched the base gradient and the page
    /// read as a flat tint -- the report,
    /// 2026-12-24: it does not look like a generated
    /// background. The player pools keep
    /// backgroundPoolColor untouched.
    func pageBackgroundPoolColor(variant: Int, light: Bool = false) -> UIColor {
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        let hueSwings: [CGFloat] = [-0.03, 0.02, 0.05, -0.05, 0.08, -0.08, 0.0]
        let brightnessScales: [CGFloat] = [1.5, 0.72, 1.85, 0.55, 1.25, 0.85, 1.65]
        let i = abs(variant) % hueSwings.count
        var hue = h + hueSwings[i]
        if hue < 0 { hue += 1 }
        if hue > 1 { hue -= 1 }
        if light {
            // A light page carries dark text, so its
            // pools stay pastel: bright enough for
            // black type, saturated enough to read as
            // the jacket's colours.
            return UIColor(
                hue: hue,
                saturation: min(s * 1.1 + 0.06, 0.55),
                brightness: min(max(b * brightnessScales[i], 0.68), 0.92),
                alpha: a
            )
        }
        return UIColor(
            hue: hue,
            saturation: min(s * 1.25 + 0.08, 0.95),
            brightness: min(max(b * brightnessScales[i], 0.16), 0.82),
            alpha: a
        )
    }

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

/// The play/pause button. SF Symbols with the standard
/// replace transition — the same clean animation the stock
/// app uses. The old hand-built path morph self-intersected
/// at the seam mid-animation and spat out a small flipped
/// triangle at the right edge, so it was retired.

private struct SkipGlyph: View {
    let forward: Bool
    let trigger: Int
    @State private var phase: Double = 0

    var body: some View {
        ZStack {
            triangle(offset: -7, opacity: 1)
            triangle(offset: 7, opacity: 1)
            triangle(offset: forward ? -21 : 21, opacity: phase)
        }
        .rotationEffect(.degrees(forward ? 0 : 180))
        .onChange(of: trigger) { _, _ in
            phase = 0
            withAnimation(.easeOut(duration: 0.18)) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.easeIn(duration: 0.2)) { phase = 0 }
            }
        }
    }

    private func triangle(offset: Double, opacity: Double) -> some View {
        Image(systemName: "play.fill")
            .font(.system(size: 22, weight: .bold))
            .foregroundStyle(.white)
            .opacity(opacity)
            .offset(x: offset + (forward ? phase * 7 : -phase * 7) * (abs(offset) > 10 ? 1 : 0.4))
    }
}

struct PlayPauseMorphButton: View {
    var isPlaying: Bool
    var color: Color
    var glyphSize: CGFloat
    var hitSize: CGFloat
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: glyphSize))
                .contentTransition(.symbolEffect(.replace.byLayer))
                .foregroundStyle(color)
                .frame(width: hitSize, height: hitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                    Text(track.shownArtist)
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
            ArtworkImage(url: url) {
                    Color(.tertiarySystemBackground)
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
/// for long song titles. It rests, then scrolls one full
/// loop (the text is duplicated with a gap, so the second
/// copy takes the first copy's place and the wrap is
/// invisible) instead of scrolling back. The text width is measured with
/// UIKit so no layout feedback loop is involved.
struct MarqueeText: View, Equatable {
    var text: String
    var uiFont: UIFont
    var color: Color
    var height: CGFloat
    /// The viewport width, handed down by the caller —
    /// the text is clipped and scrolled within exactly
    /// this width.
    var width: CGFloat
    /// A shared cycle length (rest plus scroll) for
    /// lines that must start scrolling together, as
    /// the mini player's title and artist do: the
    /// shorter line rests at the start after its own
    /// loop until the shared cycle ends, so every
    /// loop of both lines begins at the same moment.
    /// Nil keeps the line's own cycle.
    var cycleDuration: Double? = nil
    @State private var offsetX: CGFloat = 0
    /// How far the left edge fade has come in, 0 at
    /// rest and 1 while scrolling. Animated on a
    /// schedule set when the scroll starts, so no
    /// state changes partway through the scroll.
    @State private var fadeAmount: Double = 0
    @State private var wasOverflowing = false
    @State private var loopTask: Task<Void, Never>?

    /// Compared on the inputs alone, so a parent
    /// re-render with the same line leaves the
    /// running scroll animation untouched instead
    /// of re-evaluating the label under it.
    static func == (lhs: MarqueeText, rhs: MarqueeText) -> Bool {
        lhs.text == rhs.text
            && lhs.uiFont.fontName == rhs.uiFont.fontName
            && lhs.uiFont.pointSize == rhs.uiFont.pointSize
            && lhs.color == rhs.color
            && lhs.height == rhs.height
            && lhs.width == rhs.width
            && lhs.cycleDuration == rhs.cycleDuration
    }

    private var textWidth: CGFloat {
        (text as NSString).size(withAttributes: [.font: uiFont]).width
    }

    private var overflow: CGFloat { textWidth - width }

    /// The gap between the two copies in the loop.
    private var loopGap: CGFloat { 40 }

    private var label: some View {
        Text(text)
            .font(Font(uiFont))
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    var body: some View {
        Group {
            if overflow > 4 {
                HStack(spacing: loopGap) {
                    label
                    label
                }
            } else {
                label
            }
        }
        .offset(x: offsetX)
        .frame(width: width, height: height, alignment: .leading)
        .clipped()
        .mask(edgeFadeMask)
        .onAppear { runLoop() }
        .onDisappear { loopTask?.cancel() }
        .onChange(of: text) { _, _ in runLoop() }
        .onChange(of: textWidth) { _, _ in runLoop() }
        .onChange(of: width) { _, _ in
            // A width change alone does not restart
            // a running scroll: the distance travelled
            // is the text width plus the gap, which
            // the viewport width does not change, so
            // restarting only snapped the line back
            // to the start partway through. The loop
            // starts or stops only when the line
            // crosses between fitting and overflowing.
            if overflow > 4, !wasOverflowing {
                runLoop()
            } else if overflow <= 4, wasOverflowing {
                runLoop()
            }
        }
        .onChange(of: cycleDuration) { _, _ in runLoop() }
    }

    /// The edge fade: a fixed 30pt zone at both edges
    /// whenever the text overflows, constant through
    /// the whole loop. It used to scale with the
    /// scroll position (each edge fading in/out over
    /// the first/last 30pt of travel), which read as
    /// the fade limit not being fixed. When the text fits, the
    /// mask is solid throughout. The ramp drops
    /// faster in its outer half, which makes the fade
    /// unmissable on bold glyphs (v2.52).
    private var edgeFadeMask: some View {
        // Scaled to the viewport: a fixed 30pt at both
        // ends ate over a third of the lyrics header's
        // ~163pt title slot, so a long artist name
        // looked clipped into the star/menu even
        // though the marquee viewport ends before them
        // (Yes! 東京, 2026-12-20). Wide viewports keep
        // the full 30pt fade.
        let fade: CGFloat = min(30, max(10, width * 0.07))
        let zone = (overflow > 4 && width > 0) ? min(fade / width, 0.5) : 0
        let leftZone = zone * CGFloat(fadeAmount)
        return LinearGradient(
            stops: [
                .init(color: .black.opacity(1 - fadeAmount), location: 0),
                .init(color: .black.opacity(1 - 0.45 * fadeAmount), location: leftZone * 0.5),
                .init(color: .black, location: leftZone),
                .init(color: .black, location: 1 - zone),
                .init(color: .black.opacity(0.55), location: 1 - zone * 0.5),
                .init(color: .clear, location: 1)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private func runLoop() {
        loopTask?.cancel()
        wasOverflowing = overflow > 4 && width > 0
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            offsetX = 0
            fadeAmount = 0
        }
        guard wasOverflowing else { return }
        // 30pt/s (24pt/s x 1.25). One loop travels the full text
        // width plus the gap between copies, then
        // wraps: at that offset the second copy sits
        // exactly where the first started, so snapping
        // back to zero is invisible and the scroll
        // never reverses.
        let distance = textWidth + loopGap
        let scrollDuration = Double(distance) / 30.0
        // With a shared cycle, the time left over
        // after this line's own rest and scroll is
        // spent resting at the start, so the next
        // loop begins together with the line it is
        // paired with.
        let cycleWait = max(0, (cycleDuration ?? 0) - 1.6 - scrollDuration)
        let fadeLead = min(1.0, scrollDuration * 0.2)
        loopTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                if Task.isCancelled { break }
                // The whole scroll is scheduled here,
                // at its start: the left fade comes in,
                // the line travels at a constant speed
                // with no easing into or out of the
                // scroll, and the fade goes back out
                // over the last stretch on a delayed
                // animation. Nothing wakes or changes
                // state partway through, which is where
                // the line used to catch.
                withAnimation(.easeInOut(duration: 0.3)) { fadeAmount = 1 }
                withAnimation(.linear(duration: scrollDuration)) {
                    offsetX = -distance
                }
                withAnimation(.easeInOut(duration: fadeLead).delay(max(0, scrollDuration - fadeLead))) {
                    fadeAmount = 0
                }
                // A beat past the end before wrapping:
                // at the full distance the second copy
                // sits exactly where the first started,
                // so holding that frame is invisible,
                // while wrapping a frame early is not.
                try? await Task.sleep(nanoseconds: UInt64((scrollDuration + 0.05) * 1_000_000_000))
                if Task.isCancelled { break }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    offsetX = 0
                    fadeAmount = 0
                }
                if cycleWait > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(max(0, cycleWait - 0.05) * 1_000_000_000))
                    if Task.isCancelled { break }
                }
            }
        }
    }
}


/// The player's star + ellipsis menu cluster, extracted
/// as an Equatable view. The player body re-renders with
/// the playback clock (the progress observer fires about
/// twenty times a second), and a SwiftUI Menu whose
/// anchor keeps re-rendering stops taking taps while it
/// is open — 再生中だとメニューが
/// 押せない. Compared only on (track, favourite, header
/// mode), the cluster's body — and its Menu — is left
/// alone by the clock, so the menu stays tappable
/// during playback.
/// A transparent UIKit menu button laid over the
/// artist name in the player title block. UIKit is
/// used because the reference menu (Apple Music's
/// "Go to Album / Go to Artist") shows a subtitle
/// under each item — the album name and the artist
/// name — which SwiftUI menus cannot render. The
/// icons are the SF Symbols matching the reference:
/// rectangle.stack for the album, music.mic for the
/// artist.
/// The system share sheet for the player menu's
/// share quick action (a plain Button in the menu's
/// control group, so the sheet is presented from
/// the player instead of a ShareLink).
private struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private struct ArtistNameMenuButton: UIViewRepresentable {
    var albumTitle: String
    var artistName: String
    var onAlbum: () -> Void
    var onArtist: () -> Void

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .system)
        button.backgroundColor = .clear
        button.showsMenuAsPrimaryAction = true
        return button
    }

    func updateUIView(_ button: UIButton, context: Context) {
        let album = UIAction(
            title: "アルバムへ移動",
            subtitle: albumTitle,
            image: UIImage(systemName: "rectangle.stack")
        ) { _ in onAlbum() }
        let artist = UIAction(
            title: "アーティストへ移動",
            subtitle: artistName,
            image: UIImage(systemName: "music.mic")
        ) { _ in onArtist() }
        button.menu = UIMenu(children: [album, artist])
    }
}


/// The lyrics header's ellipsis menu, as a UIKit
/// button whose interface style is pinned dark.
/// The SwiftUI Menu it replaces took the window's
/// (light) appearance, so over the lyrics
/// background it came up as a white blur; Apple
/// Music's menu lets the purple behind it show
/// through a dark translucent material, which is
/// what a dark-styled UIMenu does. The items
/// follow Apple Music's menu (mimic every item that can be
/// mimicked) -- favourite/share as the top
/// row of tiles, pin, playlist, station, album and
/// artist with their names as subtitles,
/// credits, share lyrics, report, and remove
/// from library. Download is the one item left
/// out: there is no offline library to download
/// into (playback files are only a temp cache).
private struct DarkPlayerMenuButton: UIViewRepresentable {
    var showsGlyph: Bool = true
    var track: Track
    var isFavorite: Bool
    var isPinned: Bool
    var canShareLyrics: Bool
    var playlists: [UserPlaylist]
    var onFavorite: () -> Void
    var onShare: () -> Void
    var onPin: () -> Void
    var onCreatePlaylist: () -> Void
    var onAddToPlaylist: (UserPlaylist) -> Void
    var onStation: () -> Void
    var onAlbum: () -> Void
    var onArtist: () -> Void
    var onCredits: () -> Void
    var onShareLyrics: () -> Void
    var onLyricsSettings: () -> Void
    var onReport: () -> Void
    var onRemoveFromLibrary: () -> Void

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .system)
        button.overrideUserInterfaceStyle = .dark
        button.showsMenuAsPrimaryAction = true
        button.accessibilityLabel = "その他の操作"
        var config = UIButton.Configuration.plain()
        // Pin the weight and scale as well as the point
        // size: with only a point size, the button
        // context chose a larger symbol scale, so the
        // lyrics header's ellipsis came up bigger than
        // the ordinary player's SwiftUI one at the same
        // point size. Medium
        // scale at regular weight is what the SwiftUI
        // glyph renders as.
        let symbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: 18, weight: .regular, scale: .medium)
        if showsGlyph {
            config.image = UIImage(
                systemName: "ellipsis",
                withConfiguration: symbolConfiguration)
            config.preferredSymbolConfigurationForImage = symbolConfiguration
        }
        config.baseForegroundColor = showsGlyph ? .white : .clear
        config.contentInsets = .zero
        button.configuration = config
        return button
    }

    func updateUIView(_ button: UIButton, context: Context) {
        button.overrideUserInterfaceStyle = .dark
        let favorite = UIAction(
            title: "お気に入り",
            image: UIImage(systemName: isFavorite ? "star.fill" : "star")
        ) { _ in onFavorite() }
        let share = UIAction(
            title: "共有",
            image: UIImage(systemName: "square.and.arrow.up")
        ) { _ in onShare() }
        // The top row is a medium-element inline
        // section: the two actions sit side by side
        // as tiles, each with its symbol above its
        // label. displayAsPalette is for picking
        // from a collection (colours and the like);
        // with only two actions it left two small
        // symbols floating far apart with no labels.
        let palette = UIMenu(title: "",
                             options: .displayInline,
                             children: [favorite, share])
        palette.preferredElementSize = .medium

        let pin = UIAction(
            title: isPinned ? "ピン留めを解除" : "曲をピン留め",
            image: UIImage(systemName: isPinned ? "pin.slash" : "pin")
        ) { _ in onPin() }
        var playlistChildren: [UIMenuElement] = [
            UIAction(title: "新規プレイリストを作成",
                     image: UIImage(systemName: "plus")) { _ in onCreatePlaylist() }
        ]
        if !playlists.isEmpty {
            playlistChildren.append(UIMenu(title: "", options: .displayInline,
                                           children: playlists.map { playlist in
                UIAction(title: playlist.name) { _ in onAddToPlaylist(playlist) }
            }))
        }
        let playlistMenu = UIMenu(
            title: "プレイリストに追加",
            image: UIImage(systemName: "text.badge.plus"),
            children: playlistChildren)

        let station = UIAction(
            title: "ステーションを作成",
            image: UIImage(systemName: "dot.radiowaves.left.and.right")
        ) { _ in onStation() }

        let albumSubtitle = track.displayAlbum.isEmpty ? nil : track.displayAlbum
        let album = UIAction(
            title: "アルバムへ移動",
            subtitle: albumSubtitle,
            image: UIImage(systemName: "rectangle.stack")
        ) { _ in onAlbum() }
        let artistSubtitle = track.shownArtist.isEmpty ? nil : track.shownArtist
        let artist = UIAction(
            title: "アーティストへ移動",
            subtitle: artistSubtitle,
            image: UIImage(systemName: "music.mic")
        ) { _ in onArtist() }
        let credits = UIAction(
            title: "クレジットを表示",
            image: UIImage(systemName: "info.circle")
        ) { _ in onCredits() }
        var songChildren: [UIMenuElement] = [album, artist, credits]
        if canShareLyrics {
            songChildren.append(UIAction(
                title: "歌詞を共有",
                image: UIImage(systemName: "quote.bubble")
            ) { _ in onShareLyrics() })
        }
        songChildren.append(UIAction(
            title: "この曲の歌詞設定",
            image: UIImage(systemName: "slider.horizontal.3")
        ) { _ in onLyricsSettings() })

        let report = UIAction(
            title: "問題を報告",
            image: UIImage(systemName: "exclamationmark.bubble")
        ) { _ in onReport() }

        var sections: [UIMenuElement] = [
            palette,
            UIMenu(title: "", options: .displayInline,
                   children: [pin, playlistMenu]),
            UIMenu(title: "", options: .displayInline,
                   children: [station]),
            UIMenu(title: "", options: .displayInline,
                   children: songChildren),
            UIMenu(title: "", options: .displayInline,
                   children: [report])
        ]
        if isFavorite || isPinned {
            let remove = UIAction(
                title: "ライブラリから削除",
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { _ in onRemoveFromLibrary() }
            sections.append(UIMenu(title: "", options: .displayInline,
                                   children: [remove]))
        }
        button.menu = UIMenu(children: sections)
    }
}

/// クレジットを表示: what is actually known
/// about the song -- title, artist, album, the
/// composer the lyrics credits carry, and the
/// lyrics provider. Nothing is invented: a
/// composer that was not found simply has no
/// row.
private struct TrackCreditsView: View {
    var track: Track
    var composer: String?
    var provider: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                row("曲名", track.title)
                if !track.shownArtist.isEmpty {
                    row("アーティスト", track.shownArtist)
                }
                if !track.displayAlbum.isEmpty {
                    row("アルバム", track.displayAlbum)
                }
                if let composer, !composer.isEmpty {
                    row("作成", composer)
                }
                if let provider, !provider.isEmpty {
                    row("歌詞提供", provider)
                }
            }
            .navigationTitle("クレジット")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct PlayerMenuCluster: View, Equatable {
    var track: Track
    var isFavorite: Bool
    var isPinned: Bool
    var canShareLyrics: Bool
    var inHeader: Bool
    var onFavorite: () -> Void
    var onArtist: () -> Void
    var onAlbum: () -> Void
    var onLyrics: () -> Void
    var onLyricsSettings: () -> Void
    var playlists: [UserPlaylist]
    var onAddToPlaylist: (UserPlaylist) -> Void
    var onShare: () -> Void
    var onCreatePlaylist: () -> Void
    var onPin: () -> Void
    var onStation: () -> Void
    var onCredits: () -> Void
    var onShareLyrics: () -> Void
    var onReport: () -> Void
    var onRemoveFromLibrary: () -> Void

    static func == (lhs: PlayerMenuCluster, rhs: PlayerMenuCluster) -> Bool {
        lhs.track.videoId == rhs.track.videoId
            && lhs.isFavorite == rhs.isFavorite
            && lhs.isPinned == rhs.isPinned
            && lhs.canShareLyrics == rhs.canShareLyrics
            && lhs.inHeader == rhs.inHeader
            && lhs.playlists.map(\.id) == rhs.playlists.map(\.id)
    }

    var body: some View {
        // The cluster narrows in the header, so it
        // shrinks as it travels there with the title
        // block; the glyphs themselves keep their size.
        HStack(spacing: inHeader ? 8 : 14) {
            Button(action: onFavorite) {
                // Same size in the lyrics header as in
                // ordinary mode (they shrank in lyrics mode), and no
                // disc behind either glyph.
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(.white)
                    // Apple Music's star glows very slightly;
                    // a soft white shadow reproduces that
                    // without a visible halo.
                    .shadow(color: .white.opacity(0.22), radius: 3)
                    .shadow(color: .white.opacity(0.12), radius: 6)
            }
            // The ellipsis glyph itself is one permanent
            // SwiftUI image, so it travels with the star
            // and the title on the morph spring. Swapping
            // the glyph's view between modes (a SwiftUI
            // Menu label one way, a UIKit button the
            // other) left it out of that animation: the
            // UIKit button landed at its header place at
            // once while everything else glided. The menu
            // carriers below are invisible and only take
            // the tap, in the same 30x40 hit area.
            ZStack {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 40)
                if inHeader {
                    DarkPlayerMenuButton(
                        showsGlyph: false,
                        track: track,
                        isFavorite: isFavorite,
                        isPinned: isPinned,
                        canShareLyrics: canShareLyrics,
                        playlists: playlists,
                        onFavorite: onFavorite,
                        onShare: onShare,
                        onPin: onPin,
                        onCreatePlaylist: onCreatePlaylist,
                        onAddToPlaylist: onAddToPlaylist,
                        onStation: onStation,
                        onAlbum: onAlbum,
                        onArtist: onArtist,
                        onCredits: onCredits,
                        onShareLyrics: onShareLyrics,
                        onLyricsSettings: onLyricsSettings,
                        onReport: onReport,
                        onRemoveFromLibrary: onRemoveFromLibrary
                    )
                    .frame(width: 30, height: 40)
                } else {
                    Menu {
                        ControlGroup {
                            Button(action: onFavorite) {
                                Label(isFavorite ? "お気に入りから削除" : "お気に入りに追加",
                                      systemImage: isFavorite ? "star.fill" : "star")
                            }
                            Button(action: onShare) {
                                Label("曲を共有", systemImage: "square.and.arrow.up")
                            }
                        }
                        Button(action: onArtist) {
                            Label("アーティストを表示", systemImage: "music.mic")
                        }
                        Button(action: onAlbum) {
                            Label("アルバムを表示", systemImage: "rectangle.stack")
                        }
                        Menu {
                            Button(action: onCreatePlaylist) {
                                Label("新規プレイリストを作成", systemImage: "plus")
                            }
                            if !playlists.isEmpty {
                                Divider()
                            }
                            ForEach(playlists) { playlist in
                                Button(playlist.name) { onAddToPlaylist(playlist) }
                            }
                        } label: {
                            Label("プレイリストに追加", systemImage: "text.badge.plus")
                        }
                        Divider()
                        Button(action: onLyrics) {
                            Label("歌詞を表示", systemImage: "quote.bubble")
                        }
                        Button(action: onLyricsSettings) {
                            Label("この曲の歌詞設定", systemImage: "slider.horizontal.3")
                        }
                    } label: {
                        Color.clear
                            .frame(width: 30, height: 40)
                            .contentShape(Rectangle())
                    }
                }
            }
            .frame(width: 30, height: 40)
        }
    }
}


/// The player's seek bar and time labels. It observes
/// the playback clock directly, so it is the ONLY part
/// of the player that re-renders with the time ticks;
/// everything around it (menus included) stays calm
/// during playback.
/// Liquid Glass for the Sing capsule: real glass on
/// iOS 26, ultra-thin material below it. Not
/// `.interactive()`: that adds a press highlight ring
/// inside the capsule on long press. The glass
/// renders into a rectangular layer. Clipping to
/// the capsule alone did not remove the grey square
/// behind the round button: a shadow applied
/// outside this modifier was cast from that
/// rectangular layer, past the clip. Flatten the
/// glass into one layer and clip that to the
/// capsule, and keep shadows off the result.
private struct SingGlassModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
                .compositingGroup()
                .clipShape(Capsule())
        } else {
            content.background(.ultraThinMaterial, in: Capsule())
        }
    }
}

private struct ProgressSection: View {
    @ObservedObject var clock: PlaybackClock
    var duration: Double
    var topPadding: CGFloat = 12
    var onSeek: (Double) -> Void

    @State private var isScrubbing: Bool = false
    @State private var seekBarThick: Bool = false
    @State private var seekPressTask: Task<Void, Never>?
    @State private var scrubValue: Double = 0

    private var displayTime: Double {
        let raw = isScrubbing ? scrubValue : clock.currentTime
        guard duration > 0 else { return max(raw, 0) }
        return min(max(raw, 0), duration)
    }

    private var progressFraction: Double {
        guard duration > 0 else { return 0 }
        return min(max(displayTime / duration, 0), 1)
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let barHeight: CGFloat = seekBarThick ? 14 : 7
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: barHeight)
                    // The fill is a plain rectangle clipped
                    // by the track's capsule shape: the
                    // playhead edge stays flat. Held for half a second or
                    // more, the bar grows to twice its
                    // resting thickness (also requested).
                    Rectangle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: progressFraction > 0
                               ? max(geo.size.width * progressFraction, barHeight)
                               : 0, height: barHeight)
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
                            scrubValue = fraction * max(duration, 0)
                        }
                        .onEnded { value in
                            let fraction = min(max(value.location.x / geo.size.width, 0), 1)
                            let target = fraction * max(duration, 0)
                            onSeek(target)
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
                Text("-" + Track.formatTime(max(duration - displayTime, 0)))
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.top, topPadding)
        .padding(.horizontal, 12)
    }
}


/// Per-track lyrics settings: pick the provider for this song only
/// and/or give it its own timing offset. Saved in
/// LyricsPrefsStore; unset values fall back to the
/// global Settings.
struct TrackLyricsSettingsView: View {
    var track: Track
    var currentProviderLabel: String?
    /// The lyrics currently on screen, handed over so
    /// the hand-written translation editor edits the
    /// exact lines being displayed instead of fetching
    /// again and risking different lines.
    var lyricsState: LyricsLoadState = .loading

    @ObservedObject private var prefs = LyricsPrefsStore.shared
    @ObservedObject private var manualTranslations = ManualTranslationStore.shared
    @ObservedObject private var customLyrics = CustomLyricsStore.shared
    @AppStorage(AppSettings.offsetKey) private var globalOffset: Double = 0
    @Environment(\.dismiss) private var dismiss

    private var providerBinding: Binding<String?> {
        Binding(
            get: { prefs.provider(for: track.videoId) },
            set: { prefs.setProvider($0, for: track.videoId) }
        )
    }

    private var offsetBinding: Binding<Double> {
        Binding(
            get: { prefs.offset(for: track.videoId) ?? globalOffset },
            set: { prefs.setOffset($0, for: track.videoId) }
        )
    }

    /// The lines the translation editor works on:
    /// every non-empty lyric line currently loaded,
    /// synced or plain. Interlude dots are not lyric
    /// lines, so they never appear here. The index is
    /// the synced line's own index, used to look up
    /// its automatic translation as a reference.
    private var editableLines: [(index: Int?, text: String)] {
        guard case .loaded(let result) = lyricsState else { return [] }
        if let synced = result.syncedLines {
            return synced
                .filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .map { (index: Optional($0.index), text: $0.text) }
        }
        if let plain = result.plainLines {
            return plain
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .map { (index: nil, text: $0) }
        }
        return []
    }

    /// The synced lines currently loaded, handed to
    /// the custom-lyrics editor as they stand so it
    /// edits the exact lines on screen. Nil when
    /// the lyrics are plain, still loading or failed
    /// to load -- there is no timing to correct.
    private var syncedLines: [LyricLine]? {
        guard case .loaded(let result) = lyricsState else { return nil }
        return result.syncedLines
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.headline)
                            .lineLimit(1)
                        Text(track.shownArtist)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Section("取得元") {
                    Picker("取得元", selection: providerBinding) {
                        Text("自動（既定）").tag(String?.none)
                        Text("QQ Music").tag(Optional("qq"))
                        Text("LyricsPlus").tag(Optional("lyricsplus"))
                        Text("Musixmatch").tag(Optional("musixmatch"))
                        Text("プチリリ").tag(Optional("petitlyrics"))
                        Text("LRCLIB").tag(Optional("lrclib"))
                        Text("YouTube Music").tag(Optional("ytmusic"))
                    }
                    if let currentProviderLabel {
                        LabeledContent("読み込まれた取得元", value: currentProviderLabel)
                    }
                }
                Section("タイミング調整") {
                    if prefs.offset(for: track.videoId) != nil {
                        HStack {
                            Text("ずれ")
                            Spacer()
                            Text(String(format: "%+.2f秒", prefs.offset(for: track.videoId) ?? 0))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: offsetBinding, in: -2...2, step: 0.05)
                        HStack {
                            Button("-0.1秒") { nudge(-0.1) }
                            Spacer()
                            Button("+0.1秒") { nudge(0.1) }
                        }
                        Button("全体設定に戻す") {
                            prefs.setOffset(nil, for: track.videoId)
                        }
                    } else {
                        LabeledContent("ずれ", value: "全体設定（" + String(format: "%+.2f秒", globalOffset) + "）")
                        Button("この曲だけ調整する") {
                            prefs.setOffset(globalOffset, for: track.videoId)
                        }
                    }
                }
                Section {
                    if editableLines.isEmpty {
                        Text("歌詞が読み込まれていないため、和訳を編集できません。")
                            .foregroundStyle(.secondary)
                    } else {
                        NavigationLink {
                            ManualTranslationEditorView(track: track, lines: editableLines)
                        } label: {
                            Text("和訳を手動で編集")
                        }
                        if manualTranslations.count(videoId: track.videoId) > 0 {
                            LabeledContent("手動和訳", value: "\(manualTranslations.count(videoId: track.videoId))行")
                        }
                    }
                } header: {
                    Text("和訳")
                } footer: {
                    Text("手動で入れた和訳は、自動翻訳より優先して表示されます。")
                }
                Section {
                    if let syncedLines, !syncedLines.isEmpty {
                        NavigationLink {
                            CustomLyricsEditorView(track: track, lines: syncedLines)
                        } label: {
                            Text("同期歌詞を編集")
                        }
                        if customLyrics.count(videoId: track.videoId) > 0 {
                            LabeledContent("カスタム編集", value: "\(customLyrics.count(videoId: track.videoId))行")
                        }
                    } else {
                        Text("同期歌詞が読み込まれていないため、編集できません。")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("同期歌詞")
                } footer: {
                    Text("行の削除、文字の修正、間奏ドットの非表示をこの曲だけに保存できます。")
                }
                if prefs.provider(for: track.videoId) != nil || prefs.offset(for: track.videoId) != nil {
                    Section {
                        Button("この曲の設定をリセット", role: .destructive) {
                            prefs.clear(for: track.videoId)
                        }
                    }
                }
            }
            .navigationTitle("歌詞設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
    }

    private func nudge(_ delta: Double) {
        let current = prefs.offset(for: track.videoId) ?? globalOffset
        prefs.setOffset(min(2, max(-2, current + delta)), for: track.videoId)
    }
}

/// Custom synced-lyrics editor: every synced line with its start
/// time, a text box holding the line as displayed,
/// start/end time steppers, a delete toggle, and --
/// only where interlude dots would actually be
/// generated -- a toggle to suppress the dots
/// before that line. A slim + button sits between
/// every pair of rows (and before the first and
/// after the last) and inserts a hand-added line
/// there, starting midway between its neighbours;
/// added lines edit the same way and delete
/// outright. Edits save at once. Provider lines
/// are keyed by time and original text, so
/// repeated lines are corrected one occurrence at
/// a time; added lines carry their own stable key
/// plus the row they were inserted after, which
/// only fixes their place in this editor -- the
/// lyrics themselves take them in by start time.
/// Clearing a provider line's text box (or typing
/// the original back) removes the correction.
/// Times step by 0.1s or 1s; stepping a provider
/// line back to its original time removes the
/// override. An end time may run past the next
/// line's start, making the two lines overlap and
/// highlight together.
struct CustomLyricsEditorView: View {
    var track: Track
    var lines: [LyricLine]

    @ObservedObject private var store = CustomLyricsStore.shared
    /// The text as typed, keyed by line key (an
    /// added line's storage key for added rows).
    /// Kept locally so clearing a box does not snap
    /// the original text back mid-edit; the store
    /// only ever holds a real correction.
    @State private var drafts: [String: String]
    @State private var confirmResetAll = false
    @FocusState private var focusedKey: String?

    init(track: Track, lines: [LyricLine]) {
        self.track = track
        self.lines = lines
        var initial: [String: String] = [:]
        for line in lines {
            let key = CustomLyricsStore.lineKey(line)
            initial[key] = CustomLyricsStore.shared
                .edit(videoId: track.videoId, line: line)?.text ?? line.text
        }
        for added in CustomLyricsStore.shared.addedLines(videoId: track.videoId) {
            initial[added.key] = added.edit.text ?? ""
        }
        _drafts = State(initialValue: initial)
    }

    /// One editor row: a provider line (with its
    /// offset in the provider list) or a hand-added
    /// line (with its storage key and edit).
    private enum EditorItem: Identifiable {
        case provider(offset: Int, line: LyricLine)
        case added(key: String, edit: CustomLyricEdit)

        var id: String {
            switch self {
            case .provider(_, let line):
                return "provider:" + CustomLyricsStore.lineKey(line)
            case .added(let key, _):
                return "added:" + key
            }
        }

        /// The key a line inserted after this row
        /// anchors to.
        var anchorKey: String {
            switch self {
            case .provider(_, let line):
                return CustomLyricsStore.lineKey(line)
            case .added(let key, _):
                return key
            }
        }
    }

    /// Rows in editor order: provider lines in
    /// their own order, each hand-added line right
    /// after the row it was inserted after
    /// (recursively, so lines added after added
    /// lines stay put), head insertions first.
    /// An added line whose anchor no longer exists
    /// (the provider's lyrics changed) is appended
    /// at the end rather than lost; it still shows
    /// in the lyrics by its start time.
    private var editorItems: [EditorItem] {
        let added = store.addedLines(videoId: track.videoId)
        var children: [String: [(key: String, edit: CustomLyricEdit)]] = [:]
        for pair in added {
            children[pair.edit.insertAfter ?? "", default: []].append(pair)
        }
        var result: [EditorItem] = []
        var placed: Set<String> = []
        func emitAdded(after anchor: String) {
            for pair in children[anchor] ?? [] where !placed.contains(pair.key) {
                placed.insert(pair.key)
                result.append(.added(key: pair.key, edit: pair.edit))
                emitAdded(after: pair.key)
            }
        }
        emitAdded(after: "")
        for (offset, line) in lines.enumerated() {
            result.append(.provider(offset: offset, line: line))
            emitAdded(after: CustomLyricsStore.lineKey(line))
        }
        for pair in added where !placed.contains(pair.key) {
            placed.insert(pair.key)
            result.append(.added(key: pair.key, edit: pair.edit))
            emitAdded(after: pair.key)
        }
        return result
    }

    /// Rows before which dots would be generated in
    /// the currently edited flow -- the rows that
    /// get the hide-dots toggle, as provider
    /// offsets and added-line keys. Worked out from
    /// the applied lines (deletions, corrections
    /// and added lines included, suppression itself
    /// ignored), so hiding dots never hides the
    /// toggle that undoes it.
    private var dotsToggleRows: (offsets: Set<Int>, addedKeys: Set<String>) {
        let applied = store.applied(lines: lines, videoId: track.videoId)
        let positions = CustomLyricsStore.dotsWouldGenerateBefore(applied.lines)
        var offsets: Set<Int> = []
        var addedKeys: Set<String> = []
        for position in positions {
            guard applied.lines.indices.contains(position) else { continue }
            if let key = applied.addedKeys[position] {
                addedKeys.insert(key)
            } else if applied.sourceOffsets.indices.contains(position) {
                offsets.insert(applied.sourceOffsets[position])
            }
        }
        return (offsets, addedKeys)
    }

    var body: some View {
        let items = editorItems
        let dotsRows = dotsToggleRows
        return Form {
            Section {
                insertButton(at: 0, in: items)
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    row(item, showsDotsToggle: showsDotsToggle(item, in: dotsRows))
                    insertButton(at: index + 1, in: items)
                }
            } header: {
                Text(track.title)
            } footer: {
                Text("編集は自動で保存され、この曲の同期歌詞にだけ適用されます。行と行の間の「＋」で新しい行を追加できます。追加した行は、文字を入力すると歌詞に表示されます。文字を空にするか元の歌詞に戻すと、修正は取り消されます。開始時刻と終了時刻は0.1秒・1秒単位で調整でき、元の時刻に戻すと上書きは取り消されます。終了時刻を次の行の開始時刻より後ろにすると、その間は2つの行が同時にハイライトされます。順番が逆転する開始時刻は、表示が壊れないよう自動で収まる範囲に調整されます。同じ歌詞行の繰り返しは、出現箇所ごとに別々に編集できます。取得元や歌詞が変わって行が一致しなくなった編集は、適用されなくなるだけで、表示が壊れることはありません。追加した行は、取得元が変わっても開始時刻の位置に表示されます。パート分けでは各行を左・右に分けられ、「自動」に戻すと取得したパート情報どおりの表示に戻ります。")
            }
            if store.count(videoId: track.videoId) > 0 {
                Section {
                    Button("この曲のカスタム編集をすべてリセット", role: .destructive) {
                        confirmResetAll = true
                    }
                }
            }
        }
        .navigationTitle("同期歌詞を編集")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完了") { focusedKey = nil }
            }
        }
        .confirmationDialog("この曲のカスタム編集をすべてリセットしますか？",
                            isPresented: $confirmResetAll,
                            titleVisibility: .visible) {
            Button("リセットする", role: .destructive) {
                store.clear(videoId: track.videoId)
                drafts = Dictionary(lines.map {
                    (CustomLyricsStore.lineKey($0), $0.text)
                }, uniquingKeysWith: { first, _ in first })
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("追加した行、削除した行、修正した文字、間奏ドットの非表示指定、開始時刻と終了時刻の変更、パート分けがすべて元に戻ります。")
        }
    }

    private func showsDotsToggle(
        _ item: EditorItem,
        in dotsRows: (offsets: Set<Int>, addedKeys: Set<String>)
    ) -> Bool {
        switch item {
        case .provider(let offset, _):
            return dotsRows.offsets.contains(offset)
        case .added(let key, _):
            return dotsRows.addedKeys.contains(key)
        }
    }

    /// The slim + row between two editor rows (also
    /// before the first and after the last, so a
    /// line can be added to the intro or the
    /// outro). Kept to one short row with hairlines
    /// either side so the list does not grow
    /// cramped again.
    @ViewBuilder
    private func insertButton(at index: Int, in items: [EditorItem]) -> some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 0.5)
            Button {
                insertLine(at: index, in: items)
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
            .accessibilityLabel("ここに行を追加する")
            Rectangle()
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 0.5)
        }
        .padding(.vertical, 1)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 2, leading: 20, bottom: 2, trailing: 20))
    }

    /// Inserts an added line at a position in the
    /// editor order: midway between the neighbours'
    /// starts, ending where the next line starts.
    /// At the head it starts halfway to the first
    /// line; at the tail it starts where the last
    /// line ends and runs three seconds.
    private func insertLine(at index: Int, in items: [EditorItem]) {
        let previous = index > 0 ? items[index - 1] : nil
        let next = index < items.count ? items[index] : nil
        let start: Double
        let end: Double
        switch (previous, next) {
        case let (previous?, next?):
            let previousStart = effectiveStart(of: previous)
            let nextStart = effectiveStart(of: next)
            start = (previousStart + nextStart) / 2
            end = max(start + 0.1, nextStart)
        case let (nil, next?):
            let nextStart = effectiveStart(of: next)
            start = nextStart > 0.2 ? nextStart / 2 : 0
            end = max(start + 0.1, nextStart)
        case let (previous?, nil):
            start = effectiveEnd(of: previous)
            end = start + 3
        case (nil, nil):
            start = 0
            end = 3
        }
        let roundedStart = (start * 10).rounded() / 10
        let roundedEnd = max(roundedStart + 0.1, (end * 10).rounded() / 10)
        let key = store.addLine(videoId: track.videoId,
                                insertAfter: previous?.anchorKey ?? "",
                                startTime: roundedStart,
                                endTime: roundedEnd)
        drafts[key] = ""
        focusedKey = key
    }

    private func effectiveStart(of item: EditorItem) -> Double {
        switch item {
        case .provider(_, let line):
            return effectiveStart(line, store.edit(videoId: track.videoId, line: line))
        case .added(_, let edit):
            return edit.startTime ?? 0
        }
    }

    private func effectiveEnd(of item: EditorItem) -> Double {
        switch item {
        case .provider(let offset, let line):
            return effectiveEnd(offset: offset, line: line,
                                edit: store.edit(videoId: track.videoId, line: line))
        case .added(_, let edit):
            return edit.endTime ?? (edit.startTime ?? 0) + 3
        }
    }

    @ViewBuilder
    private func row(_ item: EditorItem, showsDotsToggle: Bool) -> some View {
        switch item {
        case .provider(let offset, let line):
            providerRow(offset: offset, line: line,
                        showsDotsToggle: showsDotsToggle)
        case .added(let key, let edit):
            addedRow(key: key, edit: edit,
                     showsDotsToggle: showsDotsToggle)
        }
    }

    @ViewBuilder
    private func providerRow(offset: Int, line: LyricLine,
                             showsDotsToggle: Bool) -> some View {
        let edit = store.edit(videoId: track.videoId, line: line)
        let deleted = edit?.deleted == true
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(timeText(effectiveStart(line, edit)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                if deleted {
                    Text("削除されます")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }
                Spacer()
            }
            TextField(line.text.isEmpty ? "（空行）" : line.text,
                      text: textBinding(for: line), axis: .vertical)
                .lineLimit(1...3)
                .focused($focusedKey, equals: CustomLyricsStore.lineKey(line))
                .disabled(deleted)
                .opacity(deleted ? 0.4 : 1)
            if let corrected = edit?.text, corrected != line.text {
                Text(line.text.isEmpty
                     ? "元の歌詞: （空行）"
                     : "元の歌詞: \(line.text)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !deleted {
                timeStepper(title: "開始時刻",
                            value: effectiveStart(line, edit),
                            original: line.time) { newValue in
                    store.setStartTime(newValue, videoId: track.videoId, line: line)
                }
                timeStepper(title: "終了時刻",
                            value: effectiveEnd(offset: offset, line: line, edit: edit),
                            original: defaultEnd(offset: offset, line: line)) { newValue in
                    store.setEndTime(newValue,
                                     defaultEnd: defaultEnd(offset: offset, line: line),
                                     videoId: track.videoId, line: line)
                }
                partSidePicker(selection: partSideBinding(for: line))
            }
            Toggle("この行を削除する", isOn: deletedBinding(for: line))
                .font(.subheadline)
                .padding(.vertical, 2)
            if showsDotsToggle, !deleted {
                Toggle("この行の前の間奏ドットを表示しない",
                       isOn: hideDotsBinding(for: line))
                    .font(.subheadline)
                    .padding(.vertical, 2)
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func addedRow(key: String, edit: CustomLyricEdit,
                          showsDotsToggle: Bool) -> some View {
        let start = edit.startTime ?? 0
        let end = edit.endTime ?? start + 3
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(timeText(start))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Text("追加した行")
                    .font(.subheadline)
                    .foregroundStyle(Color.accentColor)
                Spacer()
            }
            TextField("歌詞を入力してください",
                      text: addedTextBinding(for: key), axis: .vertical)
                .lineLimit(1...3)
                .focused($focusedKey, equals: key)
            timeStepper(title: "開始時刻", value: start, original: start) { newValue in
                store.setAddedStartTime(newValue, videoId: track.videoId, key: key)
            }
            timeStepper(title: "終了時刻", value: end, original: end) { newValue in
                store.setAddedEndTime(newValue, videoId: track.videoId, key: key)
            }
            partSidePicker(selection: addedPartSideBinding(for: key))
            if showsDotsToggle {
                Toggle("この行の前の間奏ドットを表示しない",
                       isOn: addedHideDotsBinding(for: key))
                    .font(.subheadline)
                    .padding(.vertical, 2)
            }
            Button("この追加行を削除する", role: .destructive) {
                if focusedKey == key { focusedKey = nil }
                drafts.removeValue(forKey: key)
                store.removeAddedLine(videoId: track.videoId, key: key)
            }
            .font(.subheadline)
            .padding(.vertical, 2)
        }
        .padding(.vertical, 8)
    }

    /// The start the line currently plays at: the
    /// hand-set override, else the provider's time.
    private func effectiveStart(_ line: LyricLine,
                                _ edit: CustomLyricEdit?) -> Double {
        edit?.startTime ?? line.time
    }

    /// The end an untouched line sweeps to, mirroring
    /// the scroller's derivation: the sung end with
    /// syllable timing, else the next line's start,
    /// else the track's length (or five seconds for
    /// the last line when that is unknown). This is
    /// the value stepping back to removes the
    /// override.
    private func defaultEnd(offset: Int, line: LyricLine) -> Double {
        if let syllables = line.syllables, let last = syllables.last {
            return last.time + last.duration
        }
        if offset + 1 < lines.count {
            return lines[offset + 1].time
        }
        let duration = Double(track.durationSeconds)
        return duration > line.time ? duration : line.time + 5
    }

    private func effectiveEnd(offset: Int, line: LyricLine,
                              edit: CustomLyricEdit?) -> Double {
        edit?.endTime ?? defaultEnd(offset: offset, line: line)
    }

    /// 分:秒.小数1桁, the editor's time format.
    private func timeText(_ seconds: Double) -> String {
        let clamped = max(0, seconds)
        let minutes = Int(clamped) / 60
        let rest = clamped - Double(minutes * 60)
        return String(format: "%d:%04.1f", minutes, rest)
    }

    /// One time row: -1 / -0.1, the time (marked
    /// when it differs from the original), +0.1 /
    /// +1, all in seconds. The step labels carry
    /// no unit and the buttons are a fixed width
    /// with one line each: with "秒" attached they
    /// wrapped to two lines and swelled into
    /// circles that crowded the whole row. The value never steps
    /// below zero.
    @ViewBuilder
    private func timeStepper(title: String, value: Double,
                             original: Double,
                             onChange: @escaping (Double) -> Void) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.subheadline)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: 4)
            stepButton("-1") { onChange(max(0, value - 1)) }
            stepButton("-0.1") { onChange(max(0, value - 0.1)) }
            Text(timeText(value))
                .font(.subheadline)
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(abs(value - original) < 0.05
                                 ? Color.secondary : Color.accentColor)
                .frame(minWidth: 52)
            stepButton("+0.1") { onChange(value + 0.1) }
            stepButton("+1") { onChange(value + 1) }
        }
    }

    private func stepButton(_ label: String,
                            action: @escaping () -> Void) -> some View {
        Button(label, action: action)
            .font(.caption)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .frame(minWidth: 42)
            .accessibilityLabel("\(label)秒")
    }

    /// The part-side row: automatic (the part
    /// data decides), left, or right. There is
    /// no centre choice.
    @ViewBuilder
    private func partSidePicker(selection: Binding<String>) -> some View {
        Picker("パート分け", selection: selection) {
            Text("自動").tag("")
            Text("左").tag("leading")
            Text("右").tag("trailing")
        }
        .pickerStyle(.segmented)
        .font(.subheadline)
        .padding(.vertical, 2)
    }

    private func partSideBinding(for line: LyricLine) -> Binding<String> {
        Binding(
            get: { store.edit(videoId: track.videoId, line: line)?.partSide ?? "" },
            set: {
                store.setPartSide(LyricPartSide(rawValue: $0),
                                  videoId: track.videoId, line: line)
            }
        )
    }

    private func addedPartSideBinding(for key: String) -> Binding<String> {
        Binding(
            get: { store.addedEdit(videoId: track.videoId, key: key)?.partSide ?? "" },
            set: {
                store.setAddedPartSide(LyricPartSide(rawValue: $0),
                                       videoId: track.videoId, key: key)
            }
        )
    }

    private func textBinding(for line: LyricLine) -> Binding<String> {
        let key = CustomLyricsStore.lineKey(line)
        return Binding(
            get: { drafts[key] ?? line.text },
            set: { newValue in
                drafts[key] = newValue
                store.setText(newValue, videoId: track.videoId, line: line)
            }
        )
    }

    private func addedTextBinding(for key: String) -> Binding<String> {
        Binding(
            get: { drafts[key] ?? store.addedEdit(videoId: track.videoId, key: key)?.text ?? "" },
            set: { newValue in
                drafts[key] = newValue
                store.setAddedText(newValue, videoId: track.videoId, key: key)
            }
        )
    }

    private func deletedBinding(for line: LyricLine) -> Binding<Bool> {
        Binding(
            get: { store.edit(videoId: track.videoId, line: line)?.deleted == true },
            set: { store.setDeleted($0, videoId: track.videoId, line: line) }
        )
    }

    private func hideDotsBinding(for line: LyricLine) -> Binding<Bool> {
        Binding(
            get: { store.edit(videoId: track.videoId, line: line)?.hideDotsBefore == true },
            set: { store.setHideDotsBefore($0, videoId: track.videoId, line: line) }
        )
    }

    private func addedHideDotsBinding(for key: String) -> Binding<Bool> {
        Binding(
            get: { store.addedEdit(videoId: track.videoId, key: key)?.hideDotsBefore == true },
            set: { store.setAddedHideDotsBefore($0, videoId: track.videoId, key: key) }
        )
    }
}

/// Hand-written translation editor: every lyric line with a text
/// box directly under it for that line's translation.
/// Typing saves at once; clearing a box removes that
/// line's hand-written translation so the automatic
/// one shows again. Repeated lines share one
/// translation (they are keyed by line text), so
/// editing one occurrence updates the others. The
/// automatic translation, when one has been fetched,
/// sits in the box as the placeholder for reference.
struct ManualTranslationEditorView: View {
    var track: Track
    var lines: [(index: Int?, text: String)]

    @ObservedObject private var store = ManualTranslationStore.shared
    @ObservedObject private var translationStore = TranslationStore.shared
    @State private var drafts: [String: String]
    /// Text set aside while a line is marked blank,
    /// so unmarking it in the same visit restores
    /// what was there instead of losing it.
    @State private var rememberedText: [String: String] = [:]
    @State private var confirmDeleteAll = false
    @State private var showBulkPaste = false
    /// A shift waiting for its confirmation: the
    /// line it starts at and which way the
    /// translations after it move.
    @State private var pendingShift: ShiftPlan?
    @FocusState private var focusedLine: Int?

    init(track: Track, lines: [(index: Int?, text: String)]) {
        self.track = track
        self.lines = lines
        _drafts = State(initialValue: ManualTranslationStore.shared.entries[track.videoId] ?? [:])
    }

    var body: some View {
        Form {
            Section {
                Button("まとめて貼り付け") {
                    showBulkPaste = true
                }
            } footer: {
                Text("和訳をまとめて貼り付けると、歌詞の行の順番に振り分けられます。")
            }
            Section {
                ForEach(Array(lines.enumerated()), id: \.offset) { offset, line in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(line.text)
                        if store.isBlank(videoId: track.videoId, lineText: line.text) {
                            Text("この行の和訳は表示されません。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            TextField(placeholder(for: line), text: binding(for: line.text), axis: .vertical)
                                .lineLimit(1...5)
                                .focused($focusedLine, equals: offset)
                        }
                        Toggle("この行は和訳を表示しない", isOn: blankBinding(for: line.text))
                            .font(.subheadline)
                        Menu("和訳をずらす") {
                            Button("ここに空白を入れて、以降の和訳を1行ずらす") {
                                pendingShift = shiftPlan(from: offset, down: true)
                            }
                            Button("空白を詰めて、以降の和訳を1行繰り上げる") {
                                pendingShift = shiftPlan(from: offset, down: false)
                            }
                        }
                        .font(.subheadline)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(track.title)
            } footer: {
                Text("空欄の行は自動翻訳が表示されます。「この行は和訳を表示しない」をオンにすると、自動翻訳も表示されません（公式和訳で前の行と1行にまとめられている場合などにご利用ください）。同じ歌詞行の繰り返しは、同じ和訳と空白指定を共有します。入力した和訳は自動で保存されます。")
            }
            if store.count(videoId: track.videoId) > 0 {
                Section {
                    Button("手動和訳をすべて削除", role: .destructive) {
                        confirmDeleteAll = true
                    }
                }
            }
        }
        .navigationTitle("和訳を手動で編集")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完了") { focusedLine = nil }
            }
        }
        .sheet(isPresented: $showBulkPaste) {
            ManualTranslationBulkPasteView(track: track, lines: lines, existing: store.entries[track.videoId] ?? [:]) { applied in
                for (key, text) in applied {
                    drafts[key] = text
                }
            }
        }
        .confirmationDialog(
            pendingShift?.title ?? "",
            isPresented: Binding(get: { pendingShift != nil },
                                 set: { if !$0 { pendingShift = nil } }),
            titleVisibility: .visible
        ) {
            Button("ずらす", role: .destructive) {
                if let plan = pendingShift {
                    store.replaceTrackEntries(plan.resultingEntries,
                                              videoId: track.videoId)
                    drafts = plan.resultingEntries
                    rememberedText = [:]
                }
                pendingShift = nil
            }
            Button("キャンセル", role: .cancel) { pendingShift = nil }
        } message: {
            Text(pendingShift?.message ?? "")
        }
        .confirmationDialog("この曲の手動和訳をすべて削除しますか？", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
            Button("すべて削除", role: .destructive) {
                store.clear(videoId: track.videoId)
                drafts = [:]
            }
            Button("キャンセル", role: .cancel) {}
        }
    }

    /// One shift operation, worked out in full
    /// before it runs so the confirmation can say
    /// exactly what will happen -- including a
    /// translation falling off the end and what
    /// repeated lines do to the result.
    struct ShiftPlan {
        var title: String
        var message: String
        var resultingEntries: [String: String]
    }

    /// Builds the plan for shifting from one line.
    /// Down: the line becomes an explicit blank and
    /// every later line takes the translation the
    /// line before it had, so a translation pasted
    /// one line too early (its line's meaning
    /// folded into the previous official
    /// translation line) lands back on its own
    /// line. Up: the line's entry goes away and
    /// every later line takes the next line's
    /// translation. Values are worked out per
    /// occurrence, then folded back into the
    /// text-keyed store first-occurrence-wins, the
    /// same rule as the paste preview: a repeated
    /// line shows its first occurrence's result
    /// everywhere, which the confirmation spells
    /// out when it bites.
    private func shiftPlan(from offset: Int, down: Bool) -> ShiftPlan {
        let current = store.entries[track.videoId] ?? [:]
        let keys = lines.map { ManualTranslationStore.lineKey($0.text) }
        // The value each occurrence would hold:
        // nil = no entry (automatic shows),
        // "" = explicit blank, otherwise the text.
        var intended: [String?] = keys.map { current[$0] }
        var lostText: String?
        if down {
            if let last = intended.last ?? nil,
               !last.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                lostText = last
            }
            if offset < intended.count {
                for index in stride(from: intended.count - 1, through: offset + 1, by: -1) {
                    intended[index] = intended[index - 1]
                }
                intended[offset] = ""
            }
        } else {
            if offset < intended.count {
                if let removed = intended[offset],
                   !removed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    lostText = removed
                }
                for index in offset..<(intended.count - 1) {
                    intended[index] = intended[index + 1]
                }
                intended[intended.count - 1] = nil
            }
        }
        // Fold back by key, first occurrence wins.
        // Entries for lines not on screen (a provider
        // change left them behind) are kept as they
        // are.
        var resulting = current
        var decided: Set<String> = []
        for (index, key) in keys.enumerated() where !decided.contains(key) {
            decided.insert(key)
            if let value = intended[index] {
                resulting[key] = value
            } else {
                resulting.removeValue(forKey: key)
            }
        }
        // Repeated lines whose occurrences do not
        // all land on the same value: the first
        // occurrence's result is what every
        // occurrence will show.
        var occurrences: [String: [Int]] = [:]
        for (index, key) in keys.enumerated() {
            occurrences[key, default: []].append(index)
        }
        var repeatedAffected: [String] = []
        for (key, indices) in occurrences where indices.count > 1 {
            let values = indices.map { intended[$0] }
            if values.contains(where: { $0 != (values.first ?? nil) }) {
                repeatedAffected.append(lines[indices[0]].text)
            }
        }
        // A translation that survives somewhere in
        // the result after all (a repeated last
        // line, say) is not lost.
        if let lost = lostText,
           resulting.values.contains(lost) {
            lostText = nil
        }
        var notes: [String] = []
        if down {
            notes.append("この行を空白にし、以降の行の手動和訳を1行ずつ後ろへずらします。")
        } else {
            notes.append("この行の手動和訳を取り除き、以降の行の手動和訳を1行ずつ繰り上げます。")
        }
        if let lostText {
            notes.append("「\(lostText)」は入る行がなくなり、削除されます。")
        }
        if !repeatedAffected.isEmpty {
            let example = repeatedAffected.sorted().first ?? ""
            notes.append("同じ歌詞行の繰り返し（「\(example)」など\(repeatedAffected.count)種類）は和訳を共有しているため、最初の出現箇所の結果がすべての出現箇所に表示されます。")
        }
        return ShiftPlan(
            title: down ? "ここに空白を入れて、以降の和訳を1行ずらしますか？"
                        : "空白を詰めて、以降の和訳を1行繰り上げますか？",
            message: notes.joined(separator: "\n"),
            resultingEntries: resulting)
    }

    private func placeholder(for line: (index: Int?, text: String)) -> String {
        if let index = line.index,
           let automatic = translationStore.map[index],
           !automatic.isEmpty, automatic != line.text {
            return automatic
        }
        return "和訳を入力"
    }

    /// The blank mark for one line. Turning it on
    /// stores an explicit blank (no translation at
    /// all, automatic included); turning it off
    /// restores the text set aside in this visit, or
    /// clears the mark so the automatic translation
    /// shows again.
    private func blankBinding(for lineText: String) -> Binding<Bool> {
        let key = ManualTranslationStore.lineKey(lineText)
        return Binding(
            get: { store.isBlank(videoId: track.videoId, lineText: lineText) },
            set: { blank in
                if blank {
                    rememberedText[key] = drafts[key] ?? ""
                    drafts[key] = ""
                    store.setBlank(true, videoId: track.videoId, lineText: lineText)
                } else {
                    let restored = rememberedText[key] ?? ""
                    rememberedText.removeValue(forKey: key)
                    drafts[key] = restored
                    if restored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        store.setBlank(false, videoId: track.videoId, lineText: lineText)
                    } else {
                        store.set(restored, videoId: track.videoId, lineText: lineText)
                    }
                }
            }
        )
    }

    private func binding(for lineText: String) -> Binding<String> {
        let key = ManualTranslationStore.lineKey(lineText)
        return Binding(
            get: { drafts[key] ?? "" },
            set: { newValue in
                drafts[key] = newValue
                store.set(newValue, videoId: track.videoId, lineText: lineText)
            }
        )
    }
}

/// Paste a whole translation at once (the follow-up request, 2026-12-20): the pasted text
/// is split into lines (blank lines ignored) and
/// dealt onto the lyric lines in order. A preview
/// shows exactly which translation lands on which
/// line before anything is applied; extra pasted
/// lines are dropped, lyric lines past the end of
/// the paste keep whatever they already have, and
/// cancelling changes nothing. Repeated lyric lines
/// share one translation, so the first assignment
/// for a repeated line wins and the preview says so.
/// A line the official translation joins into the
/// previous one can be merged away in the preview:
/// it takes no pasted line, the assignments after
/// it shift up, and it is saved as an explicit
/// blank.
struct ManualTranslationBulkPasteView: View {
    var track: Track
    var lines: [(index: Int?, text: String)]
    /// The hand-written translations as they stand,
    /// keyed by line key, for the preview.
    var existing: [String: String]
    /// Called with the applied line-key -> text pairs
    /// after they have been saved.
    var onApply: ([String: String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var pastedText = ""
    /// Line keys merged into the previous line: they
    /// take no pasted line (the assignments after
    /// them shift up) and are saved as explicit
    /// blanks. Keyed by line text like the
    /// translations themselves, so every occurrence
    /// of a repeated line merges together.
    @State private var mergedKeys: Set<String> = []
    /// The pasted lines that count: non-blank, trimmed.
    private var pastedLines: [String] {
        pastedText
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// The pasted line dealt to each lyric line, by
    /// offset; nil where the paste runs out. Merged
    /// lines take no pasted line, so everything after
    /// them shifts up by one.
    private var dealtByOffset: [Int: String] {
        var result: [Int: String] = [:]
        var pointer = 0
        for (offset, line) in lines.enumerated() {
            let key = ManualTranslationStore.lineKey(line.text)
            if mergedKeys.contains(key) { continue }
            if pointer < pastedLines.count {
                result[offset] = pastedLines[pointer]
            }
            pointer += 1
        }
        return result
    }

    /// How many pasted lines can be taken in: one
    /// per unmerged lyric line.
    private var pastedCapacity: Int {
        lines.reduce(0) { sum, line in
            mergedKeys.contains(ManualTranslationStore.lineKey(line.text))
                ? sum : sum + 1
        }
    }

    /// How many lyric lines are merged away.
    private var mergedCount: Int {
        lines.filter { mergedKeys.contains(ManualTranslationStore.lineKey($0.text)) }.count
    }

    /// Line key -> translation to save. The first
    /// assignment for a repeated lyric line wins;
    /// merged lines save as explicit blanks.
    private var assignments: [String: String] {
        var result: [String: String] = [:]
        for key in mergedKeys {
            result[key] = ""
        }
        for (offset, line) in lines.enumerated() {
            guard let dealt = dealtByOffset[offset] else { continue }
            let key = ManualTranslationStore.lineKey(line.text)
            if result[key] == nil {
                result[key] = dealt
            }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $pastedText)
                        .frame(minHeight: 180)
                } header: {
                    Text("和訳を貼り付け")
                } footer: {
                    Text("空行は無視されます。同じ歌詞行の繰り返しは、最初に割り当てられた和訳を共有します。")
                }
                Section {
                    LabeledContent("歌詞", value: "\(lines.count)行")
                    LabeledContent("貼り付け", value: "\(pastedLines.count)行")
                    if mergedCount > 0 {
                        LabeledContent("前の行とまとめる", value: "\(mergedCount)行")
                    }
                    if pastedLines.count > pastedCapacity {
                        Text("貼り付けのほうが\(pastedLines.count - pastedCapacity)行多いため、多い分は入りません。")
                            .foregroundStyle(.secondary)
                    } else if pastedLines.count < pastedCapacity {
                        Text("貼り付けのほうが\(pastedCapacity - pastedLines.count)行少ないため、足りない行は今のままになります。")
                            .foregroundStyle(.secondary)
                    } else if !pastedLines.isEmpty {
                        Text("行数が合っています。")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("行数")
                }
                if !pastedLines.isEmpty {
                    Section {
                        ForEach(Array(lines.enumerated()), id: \.offset) { offset, line in
                            previewRow(offset: offset, line: line)
                        }
                    } header: {
                        Text("プレビュー")
                    } footer: {
                        Text("公式和訳で前の行と1行にまとめられている行は、「前の行とまとめる」を押してください。その行には和訳が割り当てられず、以降の割り当てが繰り上がります。もう一度押すと戻ります。同じ歌詞行の繰り返しは、まとめる指定も共有します。割り当てられた行とまとめた行だけが上書きされ、それ以外の行は今のままになります。")
                    }
                }
            }
            .navigationTitle("まとめて貼り付け")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("適用する") {
                        let applied = assignments
                        ManualTranslationStore.shared.setMany(
                            applied.map { (lineText: $0.key, text: $0.value) },
                            videoId: track.videoId)
                        onApply(applied)
                        dismiss()
                    }
                    .disabled(pastedLines.isEmpty)
                }
            }
        }
    }

    private func previewRow(offset: Int, line: (index: Int?, text: String)) -> some View {
        let key = ManualTranslationStore.lineKey(line.text)
        let merged = mergedKeys.contains(key)
        return VStack(alignment: .leading, spacing: 4) {
            Text(line.text)
            if merged {
                Text("前の行とまとめるため、この行の和訳は表示されません。")
                    .foregroundStyle(.secondary)
            } else if let dealt = dealtByOffset[offset], let assigned = assignments[key] {
                Text(assigned)
                    .foregroundStyle(.secondary)
                if dealt != assigned {
                    Text("繰り返し行のため、最初の和訳を共有します。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if let current = existing[key] {
                if current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("今のまま（和訳を表示しません）")
                        .foregroundStyle(.secondary)
                } else {
                    Text("今のまま: \(current)")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("今のまま（自動翻訳）")
                    .foregroundStyle(.secondary)
            }
            if offset > 0 || merged {
                Button(merged ? "まとめるのをやめる" : "前の行とまとめる") {
                    if merged {
                        mergedKeys.remove(key)
                    } else {
                        mergedKeys.insert(key)
                    }
                }
                .font(.subheadline)
            }
        }
        .padding(.vertical, 2)
    }
}
/// The player's generated background: soft pools of
/// the artwork's own colours wandering freely, the
/// way the real app does it (the reference
/// screenshots and description, 2026-12-12) — no
/// fixed shapes, every boundary a blurred gradient,
/// mostly muted dark tones with vivid streaks, and
/// a small pulse with the music. Each pool is a
/// radial-gradient ellipse (soft edge built in, no
/// blur pass) drifting on its own slow orbit with
/// its own period, slowly turning and breathing, so
/// the colours never sit still or repeat a pattern.
/// The dominant-colour gradient stays underneath as
/// the fallback while artwork loads, and a dark
/// wash deepening toward the bottom keeps white
/// text readable.
struct PlayerBackgroundView: View {
    @ObservedObject var clock: PlaybackClock
    var palette: [UIColor]
    var dominantColor: UIColor
    var fallbackImage: UIImage?
    var trackId: String
    /// Outside lyrics mode the background is blurred
    /// further.
    var softened: Bool
    /// While the player is being dragged closed (or
    /// closing), the pool drift and the audio-level
    /// breathing pause so the offset animation gets the
    /// frame budget. Colours and blur stay exactly as
    /// they are; only the motion stops.
    var animationsPaused: Bool = false
    /// The album page reuses this background with the
    /// normal-mode settings (softened), but unlike the
    /// player -- where the square artwork card covers
    /// the middle and the pools stay hidden outside
    /// lyrics mode -- the page wants the generated
    /// pattern itself full-bleed behind the header,
    /// the way Apple Music's album page spreads the
    /// jacket's colours over the whole screen even
    /// when the album has no motion artwork (the
    /// request, 2026-12-23). Only the pools (or the
    /// blurred-artwork fallback) show; colours, style
    /// choice and brightness still follow the
    /// normal-mode settings.
    var pageBackground: Bool = false
    /// Whether the album page is in its light theme
    /// (dark text), so the generated page background
    /// stays light enough for that text instead of
    /// the dark treatment white text needs.
    var pageLight: Bool = false
    @State private var frozenAudioLevel: CGFloat = 0
    @AppStorage("bgBrightnessLyrics") private var bgBrightnessLyrics: Double = 0
    @AppStorage("bgBrightnessNormal") private var bgBrightnessNormal: Double = 0
    @AppStorage("bgSaturation") private var bgSaturation: Double = 1
    /// Background style per mode: "current" (the pool /
    /// gradient background), "lyricify" (modern),
    /// "lyricifyClassic", "hybrid" (mesh warp over
    /// scattered pools), "currentHybrid" (the
    /// current background's colours in the hybrid
    /// pattern), or "amll" (the artwork itself
    /// warped by a drifting mesh). Both default to
    /// current.
    @AppStorage("bgStyleLyrics") private var bgStyleLyrics = "current"
    @AppStorage("bgStyleNormal") private var bgStyleNormal = "current"
    @AppStorage("bgLyricifyPulse") private var bgLyricifyPulse = false
    /// "auto" measures the cover: a colourful,
    /// high-contrast cover keeps the current
    /// background, everything else uses hybrid
    ///. Measured once per track.
    @State private var autoUseCurrent: Bool?
    @State private var autoMeasuredTrackId: String?

    private var lyricifyVariant: LyricifyBackgroundVariant? {
        // The album page background is the generated
        // colour pools alone (no extended background), so no
        // artwork-warping style runs there whatever
        // the normal-mode style setting says. Tall
        // artwork and motion albums still show that
        // artwork over these pools, as before.
        if pageBackground { return nil }
        switch softened ? bgStyleNormal : bgStyleLyrics {
        case "lyricify": return .modern
        case "lyricifyClassic": return .classic
        case "hybrid": return .hybrid
        case "currentHybrid":
            // Without a palette there are no current
            // colours to show, so the current
            // background itself (with its blurred-
            // artwork fallback) stays until one lands.
            return palette.isEmpty ? nil : .currentHybrid
        case "amll": return .amll
        case "auto": return autoUseCurrent == false ? .hybrid : nil
        default: return nil
        }
    }

    private func measureAutoStyle() {
        guard autoMeasuredTrackId != trackId else { return }
        guard let fallbackImage else { return }
        autoMeasuredTrackId = trackId
        autoUseCurrent = Self.coverIsColourful(fallbackImage)
    }

    /// Vivid-pixel share and mean saturation of a
    /// 32x32 downsample. ANTENNA measures about
    /// 0.75 vivid / 0.50 mean saturation, breakfast
    /// about 0.06 / 0.11, so the thresholds sit
    /// between them.
    private static func coverIsColourful(_ image: UIImage) -> Bool {
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let cgImage = image.cgImage,
              let context = CGContext(
                data: &pixels, width: side, height: side,
                bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return false }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
        var vivid = 0
        var saturationSum = 0.0
        var hueBins = Set<Int>()
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]) / 255
            let g = Double(pixels[i + 1]) / 255
            let b = Double(pixels[i + 2]) / 255
            let mx = max(r, g, b), mn = min(r, g, b)
            let saturation = mx == 0 ? 0 : (mx - mn) / mx
            saturationSum += saturation
            if saturation > 0.35, mx > 0.2 {
                vivid += 1
                var hue: Double
                if mx == r { hue = (g - b) / (mx - mn) }
                else if mx == g { hue = 2 + (b - r) / (mx - mn) }
                else { hue = 4 + (r - g) / (mx - mn) }
                if hue < 0 { hue += 6 }
                hueBins.insert(Int(hue * 2) % 12)
            }
        }
        let count = Double(side * side)
        let vividShare = Double(vivid) / count
        let meanSaturation = saturationSum / count
        return vividShare >= 0.35
            || (meanSaturation >= 0.28 && hueBins.count >= 4)
    }

    /// One wandering pool: which palette colour, home
    /// position as screen fractions, size relative to
    /// screen width, base angle, orbit radii, and the
    /// periods/phases of its drift, turn, and breath.
    private struct Pool {
        var index: Int
        var x: CGFloat
        var y: CGFloat
        var size: CGFloat
        var angle: Double
        var orbitX: CGFloat
        var orbitY: CGFloat
        var period: Double
        var phase: Double
    }

    private var pools: [Pool] {
        [
            Pool(index: 0, x: 0.30, y: 0.85, size: 1.15, angle: 25,
                 orbitX: 0.16, orbitY: 0.07, period: 72, phase: 0.0),
            Pool(index: 1, x: 0.35, y: 0.20, size: 0.95, angle: -30,
                 orbitX: 0.20, orbitY: 0.09, period: 90, phase: 1.7),
            Pool(index: 2, x: 0.90, y: 0.45, size: 1.0, angle: 40,
                 orbitX: 0.14, orbitY: 0.11, period: 63, phase: 3.1),
            Pool(index: 3, x: 0.80, y: 0.08, size: 1.3, angle: -15,
                 orbitX: 0.18, orbitY: 0.06, period: 107, phase: 4.4),
            Pool(index: 4, x: 0.08, y: 0.55, size: 1.2, angle: 55,
                 orbitX: 0.15, orbitY: 0.10, period: 82, phase: 2.3),
            Pool(index: 0, x: 0.75, y: 0.70, size: 0.8, angle: -45,
                 orbitX: 0.22, orbitY: 0.08, period: 58, phase: 5.2),
            Pool(index: 1, x: 0.15, y: 0.95, size: 0.85, angle: 10,
                 orbitX: 0.19, orbitY: 0.05, period: 96, phase: 0.9)
        ]
    }

    var body: some View {
        let base = dominantColor
        // Apple Music lifts a light cover's colour into a
        // bright pastel background (the lilac side-by-side);
        // a dark cover stays dark. Lift by how bright the
        // base already is, outside lyrics mode only.
        var baseHue: CGFloat = 0
        var baseSaturation: CGFloat = 0
        var baseBrightness: CGFloat = 0
        var baseAlpha: CGFloat = 0
        base.getHue(&baseHue, saturation: &baseSaturation,
                    brightness: &baseBrightness, alpha: &baseAlpha)
        let lift: CGFloat = baseBrightness > 0.45 ? 0.30 : 0.10
        // Lightening toward white also washes the colour
        // out toward grey (the lilac side-by-side: Apple
        // Music stays a saturated purple, ours went
        // grey-lilac), so boost saturation before the
        // lift, outside lyrics mode only.
        let saturatedBase = UIColor(
            hue: baseHue,
            saturation: min(baseSaturation * 1.6, 0.85),
            brightness: baseBrightness,
            alpha: baseAlpha
        )
        // The Lyricify material has its own scrim, so
        // the pool background's darkening overlays only
        // apply when it is not showing.
        // The current-colours variant keeps the
        // current background's scrim and darkening
        // overlay, so it does not count as the
        // Lyricify material here.
        let lyricifyActive = lyricifyVariant != nil
            && lyricifyVariant != .currentHybrid
            && fallbackImage != nil
        return ZStack {
            LinearGradient(
                colors: pageBackground ? (pageLight ? [
                    Color(base.lightened(by: 0.18)),
                    Color(base),
                    Color(base.darkened(by: 0.08))
                ] : [
                    // Dark enough at the top that the
                    // page's white title reads over the
                    // pools, deepening toward the tint
                    // the lower page sits on, so the
                    // bottom edge is a dissolve and not
                    // a step from a pale photo mass to a
                    // dark plain colour (the report,
                    // 2026-12-24, breakfast screenshot).
                    Color(base.darkened(by: 0.32)),
                    Color(base.darkened(by: 0.48)),
                    Color(base.darkened(by: 0.62))
                ]) : softened ? [
                    Color(saturatedBase.lightened(by: lift)),
                    Color(saturatedBase.lightened(by: lift * 0.65)),
                    Color(saturatedBase.lightened(by: lift * 0.25))
                ] : [
                    Color(base.darkened(by: 0.08)),
                    Color(base),
                    Color(base.darkened(by: 0.45))
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            if let lyricifyVariant, let fallbackImage {
                // The Lyricify background selected for
                // this mode. The gradient above stays as
                // the fallback when there is no artwork
                // or Metal is unavailable.
                LyricifyBackgroundView(
                    image: fallbackImage,
                    trackId: trackId,
                    variant: lyricifyVariant,
                    // The current background's own pool
                    // colours, in its pools' order and
                    // treatment, over its base gradient
                    // (the lifted pastel stops outside
                    // lyrics mode, the dominant colour
                    // and its darkened stops in it --
                    // the same three stops the gradient
                    // above uses). Only the
                    // current-colours variant reads
                    // them.
                    poolColors: pools.map { pool in
                        pool.index < palette.count
                            ? palette[pool.index]
                                .backgroundPoolColor()
                            : UIColor(white: 0, alpha: 0)
                    },
                    baseColor: softened
                        ? saturatedBase.lightened(by: lift * 0.65)
                        : base,
                    baseTopColor: softened
                        ? saturatedBase.lightened(by: lift)
                        : base.darkened(by: 0.08),
                    baseBottomColor: softened
                        ? saturatedBase.lightened(by: lift * 0.25)
                        : base.darkened(by: 0.45),
                    lyricsMode: !softened,
                    pulse: bgLyricifyPulse,
                    audioLevel: animationsPaused
                        ? Double(frozenAudioLevel) : clock.audioLevel,
                    paused: animationsPaused
                )
                .transition(.opacity)
            }
            if !palette.isEmpty && lyricifyVariant == nil && (pageBackground || !softened) {
                TimelineView(.animation(minimumInterval: animationsPaused ? 3600.0 : 1.0 / 30.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    GeometryReader { geo in
                        ZStack {
                            ForEach(Array(pools.enumerated()), id: \.offset) { offset, pool in
                                if pool.index < palette.count {
                                    poolView(pool, variant: offset, in: geo.size, at: t)
                                }
                            }
                        }
                    }
                    .scaleEffect(1.0 + (animationsPaused ? frozenAudioLevel : clock.audioLevel) * (softened ? 0 : 0.05))
                }
                .blur(radius: pageBackground ? 16 : (softened ? 40 : 0))
                .animation(animationsPaused ? nil : .easeInOut(duration: 0.5), value: softened)
                .id(trackId)
                .transition(.opacity)
            } else if !softened, !pageBackground, lyricifyVariant == nil, let fallbackImage {
                Image(uiImage: fallbackImage)
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(1.5)
                    .blur(radius: 60)
                    .saturation(1.25)
                    .brightness(-0.08)
                    .id(trackId)
                    .transition(.opacity)
            }
            if !lyricifyActive {
                // On the album page this scrim is what
                // keeps the title readable over the
                // pools: dark under white text, pale
                // under dark text, deepening downward
                // so the pools hand over to the plain
                // tint below the bottom edge gradually.
                LinearGradient(
                    colors: pageBackground ? [
                        (pageLight ? Color.white : Color.black).opacity(0.16),
                        (pageLight ? Color.white : Color.black).opacity(0.30),
                        (pageLight ? Color.white : Color.black).opacity(0.48)
                    ] : [
                        Color.black.opacity(softened ? 0.0 : 0.10),
                        Color.black.opacity(softened ? 0.01 : 0.18),
                        Color.black.opacity(softened ? 0.04 : 0.36)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .brightness(softened ? bgBrightnessNormal : bgBrightnessLyrics)
        .saturation(bgSaturation)
        // Lyrics mode sits a little darker (darken,
        // not desaturate).
        .overlay(Color.black.opacity(softened || lyricifyActive ? 0.0 : 0.24))
        .allowsHitTesting(false)
        // (A no-op onChange writing @State at audio
        // level rate used to invalidate the whole
        // background up to 20x/sec; removed.)
        .animation(animationsPaused ? nil : .easeInOut(duration: 0.6), value: dominantColor)
        .animation(animationsPaused ? nil : .easeInOut(duration: 0.6), value: trackId)
        .animation(animationsPaused ? nil : .easeInOut(duration: 0.5), value: softened)
        .onChange(of: animationsPaused) { _, paused in
            if paused { frozenAudioLevel = clock.audioLevel }
        }
        .onAppear { measureAutoStyle() }
        .onChange(of: trackId) { _, _ in measureAutoStyle() }
        .onChange(of: fallbackImage) { _, _ in measureAutoStyle() }
    }

    private func poolView(_ pool: Pool, variant: Int, in size: CGSize, at t: Double) -> some View {
        let twoPi = 2.0 * Double.pi
        let drift: Double = twoPi * t / pool.period + pool.phase
        let centerX: CGFloat = (pool.x + pool.orbitX * CGFloat(sin(drift))) * size.width
        let centerY: CGFloat = (pool.y + pool.orbitY * CGFloat(cos(drift * 0.83))) * size.height
        let breath: Double = 1.0 + 0.10 * sin(twoPi * t / (pool.period * 0.6) + pool.phase)
        let turn: Double = pool.angle + 24.0 * sin(twoPi * t / (pool.period * 1.4) + pool.phase)
        let color = pageBackground
            ? Color(palette[pool.index].pageBackgroundPoolColor(variant: variant, light: pageLight))
            : Color(palette[pool.index].backgroundPoolColor())
        let diameter: CGFloat = size.width * pool.size * CGFloat(breath)
        // Three overlapping soft circles whose offsets
        // orbit at different rates: their union is a
        // blob whose outline keeps morphing, never a
        // fixed ellipse.
        let offset2X: CGFloat = diameter * 0.30 * CGFloat(sin(twoPi * t / (pool.period * 0.47) + pool.phase * 2.1))
        let offset2Y: CGFloat = diameter * 0.22 * CGFloat(cos(twoPi * t / (pool.period * 0.53) + pool.phase))
        let offset3X: CGFloat = diameter * 0.36 * CGFloat(cos(twoPi * t / (pool.period * 0.71) + pool.phase * 3.7))
        let offset3Y: CGFloat = diameter * 0.26 * CGFloat(sin(twoPi * t / (pool.period * 0.41) + pool.phase * 1.3))
        return ZStack {
            blob(color: color, diameter: diameter, alpha: 0.9)
            blob(color: color, diameter: diameter * 0.78, alpha: 0.75)
                .offset(x: offset2X, y: offset2Y)
            blob(color: color, diameter: diameter * 0.62, alpha: 0.7)
                .offset(x: offset3X, y: offset3Y)
        }
        .scaleEffect(x: 1.45, y: 0.85)
        .rotationEffect(.degrees(turn))
        .position(x: centerX, y: centerY)
    }

    private func blob(color: Color, diameter: CGFloat, alpha: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: color.opacity(alpha), location: 0),
                        .init(color: color.opacity(alpha * 0.55), location: 0.55),
                        .init(color: color.opacity(0), location: 1)
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: diameter / 2
                )
            )
            .frame(width: diameter, height: diameter)
    }
}

struct MotionArtworkView: View {
    var title: String
    var artist: String
    var album: String
    /// Accept the album's tall still artwork (Apple
    /// Music's extended jacket) when there is no
    /// motion video. The album page and the player
    /// both do; motion stays first choice either way.
    var allowsTallStill = false
    /// Where the motion video starts dissolving
    /// into the background, as a fraction of the
    /// frame height.
    var motionFadeStart: CGFloat = 0.78
    /// Where the tall still starts dissolving, as
    /// a fraction of the frame height. On the
    /// album page it stays visible to just above
    /// its own bottom edge; the player passes the
    /// place a little above its title instead, so
    /// motion and extended artwork blur out from
    /// the same place there.
    var tallFadeStart: CGFloat = 0.94
    /// Reports whether artwork is actually on screen,
    /// so the player can fade the square card out (and
    /// back in when there is none).
    var onActiveChange: ((Bool) -> Void)? = nil
    @AppStorage("motionArtwork") private var mode = "wifi"
    @State private var videoURL: URL?
    @State private var tallStill: UIImage?

    private var active: Bool {
        (videoURL != nil && mode != "off") || tallStill != nil
    }

    private var showingTallStill: Bool {
        !(mode != "off" && videoURL != nil) && tallStill != nil
    }

    private var query: String { title + "|" + artist + "|" + album }

    var body: some View {
        Group {
            if mode != "off", let videoURL {
                MotionVideoView(url: videoURL)
            } else if let tallStill {
                // The tall still already contains the
                // jacket inside its extended pattern,
                // so it stands in for the square card
                // the way the motion video does. Its
                // fitted size is computed explicitly
                // and pinned to the top centre of the
                // frame: scaledToFit inside a
                // max-size frame left the top edge
                // looking slightly cut and the bottom
                // edge short of where it belongs (the
                // report, 2026-12-24, with a
                // Mrs. GREEN APPLE screenshot: it is
                // not shown to its bottom edge, and
                // is the top not cut a little?).
                // Exact fitting means the width is
                // never cropped. The fitted image is
                // shorter than the frame (it is
                // width-bound), so the leftover
                // height goes above it as a mirrored
                // band: the image's own top strip,
                // flipped vertically, padding the
                // artwork up to the top edge of the
                // frame the way Apple Music does
                // (probably only the top edge is
                // mirror-padded a little -- that is
                // the original's doing). The seam is
                // the image's top edge against its
                // own reflection, so the pattern
                // continues without a step. On the
                // album page the leftover was only a
                // few points, so the seam sat on the
                // screen's top edge and the pattern
                // simply started cut off there,
                // while Apple Music's seam sits a
                // little below the top with the
                // mirrored strip visible above it
                // (the
                // top edge is a little hard to see,
                // but mirror it like this). The band
                // is therefore at least 31.5pt -- the
                // seam's place in that crop -- and
                // the image sits that far down; the
                // frame's bottom edge and the fade
                // into the background are unchanged,
                // the image's own bottom simply
                // runs under the fade.
                GeometryReader { geo in
                    let scale = min(geo.size.width / max(tallStill.size.width, 1),
                                    geo.size.height / max(tallStill.size.height, 1))
                    let fittedWidth = tallStill.size.width * scale
                    let fittedHeight = tallStill.size.height * scale
                    let bandHeight = max(31.5, geo.size.height - fittedHeight + 1.5)
                    ZStack {
                        if bandHeight > 0 {
                            // The mirrored strip is drawn
                            // twice: sharp underneath, and
                            // lightly blurred over it. The
                            // blurred copy fades out over
                            // the last 18pt above the seam,
                            // so the blur eases in going up
                            // instead of starting along a
                            // crisp line at the seam, where
                            // the sharp reflection meets the
                            // sharp artwork. Opaque keeps
                            // the blurred copy covering the
                            // frame edges instead of fading
                            // out there.
                            ZStack {
                                Image(uiImage: tallStill)
                                    .resizable()
                                    .frame(width: fittedWidth, height: fittedHeight)
                                    .scaleEffect(y: -1)
                                    .position(x: geo.size.width / 2,
                                              y: bandHeight - fittedHeight / 2)
                                Image(uiImage: tallStill)
                                    .resizable()
                                    .frame(width: fittedWidth, height: fittedHeight)
                                    .scaleEffect(y: -1)
                                    .blur(radius: 2.5, opaque: true)
                                    .position(x: geo.size.width / 2,
                                              y: bandHeight - fittedHeight / 2)
                                    .mask(
                                        LinearGradient(
                                            stops: [
                                                .init(color: .black, location: 0),
                                                .init(color: .black, location: max(0, (bandHeight - 18) / bandHeight)),
                                                .init(color: .clear, location: 1)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            }
                            .frame(width: geo.size.width, height: bandHeight)
                            .clipped()
                            .position(x: geo.size.width / 2,
                                      y: bandHeight / 2)
                        }
                        Image(uiImage: tallStill)
                            .resizable()
                            .frame(width: fittedWidth, height: fittedHeight)
                            .position(x: geo.size.width / 2,
                                      y: bandHeight + fittedHeight / 2)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
            } else {
                Color.clear
            }
        }
        // The artwork dissolves into the generated
        // background over the last stretch of the
        // frame, from wherever the caller put the
        // start: the album page keeps the tall
        // still fully visible until just above its
        // bottom edge, so the whole extended jacket
        // is shown to its bottom instead of fading
        // out a third of the way up (the report,
        // 2026-12-24), while the player starts both
        // the motion video and the tall still a
        // little above its title. Below the frame
        // nothing of the jacket remains either way.
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: showingTallStill ? tallFadeStart : motionFadeStart),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .task(id: query + "|" + mode) { await load() }
        .onChange(of: active, initial: true) { _, value in
            onActiveChange?(value)
        }
        .onDisappear { onActiveChange?(false) }
    }

    private static func normalized(_ s: String) -> String {
        s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// An album name with edition tails removed, so
    /// "Unity", "Unity - EP" and "Unity (Expanded
    /// Edition)" compare as the same album while a
    /// different single by the same artist does not.
    private static func albumCore(_ normalized: String) -> String {
        var words = normalized.split(separator: " ").map(String.init)
        let tails: [[String]] = [
            ["expanded", "edition"], ["deluxe", "edition"],
            ["single"], ["ep"], ["edition"], ["deluxe"]
        ]
        var stripped = true
        while stripped, words.count > 1 {
            stripped = false
            for tail in tails where words.count > tail.count
                && Array(words.suffix(tail.count)) == tail {
                words.removeLast(tail.count)
                stripped = true
            }
        }
        return words.joined(separator: " ")
    }

    /// One name containing the other, with the
    /// shorter side still most of the longer: a
    /// feat. credit present on one side only passes,
    /// while a short track name contained in a long
    /// album title (Super Shy inside NewJeans
    /// 'Super Shy') does not adopt that track's
    /// other album.
    private static func looseMatch(_ a: String, _ b: String) -> Bool {
        guard !a.isEmpty, !b.isEmpty,
              a.contains(b) || b.contains(a) else { return false }
        let shorter = min(a.count, b.count)
        let longer = max(a.count, b.count)
        return shorter * 5 >= longer * 3
    }

    /// The album's tall still artwork (the extended
    /// jacket Apple Music spreads full-screen on the
    /// album page, pattern and all) from the page's
    /// embedded JSON: the header lockup's
    /// tallArtwork. Only the header is read --
    /// related releases further down carry their own
    /// artwork, and another album's extended jacket
    /// must never be adopted. Verified against the
    /// real pages (2026-12-24): the New My Normal
    /// single carries a Features tallArtwork
    /// (2048x2732), Super Shy a video-preview one,
    /// and albums without one carry null.
    static func albumStillURL(in html: String) -> URL? {
        typealias Object = [String: Any]
        guard let marker = html.range(of: #"id="serialized-server-data""#),
              let start = html[marker.upperBound...].firstIndex(of: ">"),
              let end = html[start...].range(of: "</script>") else { return nil }
        let payload = Data(html[html.index(after: start)..<end.lowerBound].utf8)
        guard let root = try? JSONSerialization.jsonObject(with: payload) as? Object,
              let pages = root["data"] as? [Object],
              let page = pages.first?["data"] as? Object,
              let sections = page["sections"] as? [Object],
              let header = sections.first(where: { $0["itemKind"] as? String == "containerDetailHeaderLockup" }),
              let items = header["items"] as? [Object],
              let artwork = items.first?["tallArtwork"] as? Object,
              let info = artwork["dictionary"] as? Object,
              let template = info["url"] as? String else { return nil }
        let address = template.replacingOccurrences(of: "{w}", with: "1200")
            .replacingOccurrences(of: "{h}", with: "1600")
            .replacingOccurrences(of: "{f}", with: "jpg")
        guard let url = URL(string: address), url.scheme == "https",
              url.host?.hasSuffix(".mzstatic.com") == true else { return nil }
        return url
    }

    private func load() async {
        videoURL = nil
        tallStill = nil
        if mode == "off" && !allowsTallStill { return }
        // motion5: motion4 caches could hold another
        // album's video entirely (the report: the
        // "lulu." jacket on Blue Ambience -- an artist
        // match alone scored enough to adopt the first
        // album the search returned). Older caches
        // could also hold the first m3u8
        // found anywhere on the page (not necessarily the
        // motion artwork), were never validated, or hold
        // the square variant now that the tall full-bleed
        // variant is preferred, so they are not reused.
        let key = "motion5:" + query
        if mode != "off", let cached = UserDefaults.standard.string(forKey: key), !cached.isEmpty {
            videoURL = URL(string: cached)
            AppLog.log("motion: cache hit")
            return
        }
        // A cached tall still was stored only after a
        // page fetch found no motion video, so it can
        // stand without re-checking for one.
        let stillKey = "tall1:" + query
        if allowsTallStill,
           let cached = UserDefaults.standard.string(forKey: stillKey), !cached.isEmpty,
           let stillURL = URL(string: cached),
           let (imageData, imageResponse) = try? await URLSession.shared.data(from: stillURL),
           (imageResponse as? HTTPURLResponse)?.statusCode == 200,
           let image = UIImage(data: imageData), image.size.height > image.size.width {
            guard !Task.isCancelled else { return }
            tallStill = image
            AppLog.log("motion: tall still cache hit")
            return
        }
        AppLog.log("motion: title=\(title) artist=\(artist) album=\(album)")

        // Motion artwork belongs to the album, so search
        // by album + artist first (the old code searched
        // title + artist as a song and took the first hit,
        // which is often a single/compilation edition
        // with no motion artwork). Fall back to the song
        // search, and score the candidates instead of
        // blindly taking result #1.
        var page: String?
        // An empty album must not turn the album
        // search into an artist-only search: that
        // returns the artist's newest albums, none of
        // them this track's.
        var attempts: [(term: String, entity: String)] = []
        if !Self.normalized(album).isEmpty {
            attempts.append((album + " " + artist, "album"))
        }
        attempts.append((title + " " + artist, "song"))
        if !Self.normalized(album).isEmpty {
            attempts.append((album + " " + artist, "song"))
        }
        for attempt in attempts where page == nil {
            let cleaned = Self.normalized(attempt.term)
            if cleaned.isEmpty { continue }
            var comps = URLComponents(string: "https://itunes.apple.com/search")!
            comps.queryItems = [
                URLQueryItem(name: "term", value: cleaned),
                URLQueryItem(name: "entity", value: attempt.entity),
                URLQueryItem(name: "country", value: "jp"),
                URLQueryItem(name: "limit", value: "5")
            ]
            guard let url = comps.url,
                  let (data, response) = try? await URLSession.shared.data(from: url) else {
                AppLog.log("motion: search request failed (\(attempt.entity))")
                continue
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = json["results"] as? [[String: Any]] else {
                AppLog.log("motion: search HTTP \(status), unparseable (\(attempt.entity))")
                continue
            }
            AppLog.log("motion: search \(attempt.entity) HTTP \(status), \(results.count) results")
            let wantAlbum = Self.albumCore(Self.normalized(album))
            let wantArtist = Self.normalized(artist)
            let wantTitle = Self.normalized(title)
            var bestScore = -1
            var bestLengthGap = Int.max
            for result in results {
                guard let candidate = (result["collectionViewUrl"] as? String)
                        ?? (result["trackViewUrl"] as? String) else { continue }
                let gotAlbum = Self.albumCore(Self.normalized(result["collectionName"] as? String ?? ""))
                let gotArtist = Self.normalized(result["artistName"] as? String ?? "")
                let gotTitle = Self.normalized(result["trackName"] as? String ?? "")
                // Empty candidate fields contain-match
                // everything (contains("") is true), so
                // guard both sides: a generic title like
                // Magic must not adopt another album's
                // page (and its motion video) by accident.
                let albumExact = !wantAlbum.isEmpty && gotAlbum == wantAlbum
                let albumMatch = albumExact
                    || Self.looseMatch(wantAlbum, gotAlbum)
                let artistExact = !wantArtist.isEmpty && gotArtist == wantArtist
                let artistMatch = artistExact
                    || (!wantArtist.isEmpty && !gotArtist.isEmpty
                        && (gotArtist.contains(wantArtist) || wantArtist.contains(gotArtist)))
                // The feat. credit may sit on either
                // side only, so a title that contains
                // the other counts, not just equality.
                let titleExact = !wantTitle.isEmpty && gotTitle == wantTitle
                let titleMatch = titleExact
                    || Self.looseMatch(wantTitle, gotTitle)
                // An artist match alone must never adopt
                // a page (the report: searching the
                // album name of a feat. single returned
                // the artist's newest single "lulu."
                // first, and artist-exact alone scored
                // enough to take it). An album search
                // needs the album itself to match; a
                // song search needs the song itself.
                // Ambiguous or unmatched means no motion
                // artwork, never another album's.
                let eligible = attempt.entity == "album"
                    ? albumMatch && (artistMatch || wantArtist.isEmpty)
                    : titleMatch && (artistMatch || wantArtist.isEmpty)
                guard eligible else { continue }
                var score = 0
                if albumExact { score += 4 } else if albumMatch { score += 2 }
                if artistExact { score += 3 } else if artistMatch { score += 1 }
                if titleExact { score += 2 } else if titleMatch { score += 1 }
                // Between editions of the same album
                // ("Unity - EP" against "Unity
                // (Expanded Edition)"), the name closest
                // in length to the track's own album is
                // the plainer edition.
                let lengthGap = abs(gotAlbum.count - wantAlbum.count)
                if score > bestScore
                    || (score == bestScore && lengthGap < bestLengthGap) {
                    bestScore = score
                    bestLengthGap = lengthGap
                    page = candidate
                }
            }
            if bestScore < 0 { page = nil }
            if page != nil {
                AppLog.log("motion: picked score=\(bestScore) page=\(page!)")
            }
        }
        guard let page else {
            AppLog.log("motion: collectionViewUrl not found")
            return
        }

        // The album page embeds its data as JSON
        // (serialized-server-data) including
        // editorialVideo.motionDetailSquare. A desktop
        // user agent gets that full server-rendered page;
        // the old iPhone UA could be served a shell
        // without it. Try the JP page, then the US
        // storefront of the same album.
        var pageURLs = [page]
        if page.contains("/jp/") {
            pageURLs.append(page.replacingOccurrences(of: "/jp/", with: "/us/"))
        }
        for pageString in pageURLs {
            guard let pageURL = URL(string: pageString) else { continue }
            var req = URLRequest(url: pageURL)
            req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
            req.setValue("ja-JP,ja;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
            req.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")
            guard let (htmlData, response) = try? await URLSession.shared.data(for: req),
                  let html = String(data: htmlData, encoding: .utf8) else {
                AppLog.log("motion: HTML fetch failed \(pageString)")
                continue
            }
            if htmlData.count > 8 * 1024 * 1024 {
                AppLog.log("motion: page too large \(htmlData.count)")
                continue
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            AppLog.log("motion: page HTTP \(status) bytes=\(htmlData.count) tall=\(html.contains("motionDetailTall")) square=\(html.contains("motionDetailSquare")) mvod=\(html.components(separatedBy: "mvod.itunes.apple.com").count - 1)")
            guard !Task.isCancelled else { return }
            // Motion stays first choice; the tall
            // still only fills in when the album has
            // no motion video (or motion is off).
            let motion = mode == "off" ? nil : Self.extractMotionURL(from: html)
            if allowsTallStill, motion == nil,
               let stillURL = Self.albumStillURL(in: html),
               let (imageData, imageResponse) = try? await URLSession.shared.data(from: stillURL),
               (imageResponse as? HTTPURLResponse)?.statusCode == 200,
               let image = UIImage(data: imageData), image.size.height > image.size.width {
                guard !Task.isCancelled else { return }
                UserDefaults.standard.set(stillURL.absoluteString, forKey: stillKey)
                tallStill = image
                AppLog.log("motion: tall still \(String(stillURL.absoluteString.prefix(80)))")
                return
            }
            guard let found = motion else {
                AppLog.log("motion: HTML内にm3u8が見つからず")
                continue
            }
            // Validate the playlist before caching/playing
            // so a dead or wrong URL is never stored.
            var check = URLRequest(url: found)
            check.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
            if let (data, checkResponse) = try? await URLSession.shared.data(for: check) {
                let checkStatus = (checkResponse as? HTTPURLResponse)?.statusCode ?? -1
                let head = String(data: data.prefix(64), encoding: .utf8) ?? ""
                AppLog.log("motion: playlist HTTP \(checkStatus) extm3u=\(head.contains("#EXTM3U"))")
                guard checkStatus == 200, head.contains("#EXTM3U") else { continue }
            } else {
                AppLog.log("motion: playlist fetch failed")
                continue
            }
            AppLog.log("motion: m3u8=\(String(found.absoluteString.prefix(80)))")
            // Track changed while fetching: do not
            // publish (or cache under this query) a
            // video for the previous song.
            guard !Task.isCancelled else { return }
            UserDefaults.standard.set(found.absoluteString, forKey: key)
            videoURL = found
            return
        }
    }

    /// Pull the motion-artwork HLS URL out of the album
    /// page. URLs inside the embedded JSON may be
    /// escaped (\/ or \u002F), which the old regex could
    /// not match at all, and the first m3u8 on the page
    /// is not necessarily the motion artwork — prefer
    /// the tall full-bleed variant (motionDetailTall),
    /// then the square one (motionDetailSquare).
    private static func extractMotionURL(from html: String) -> URL? {
        let unescaped = html
            .replacingOccurrences(of: "\\/", with: "/")
            .replacingOccurrences(of: "\\u002F", with: "/")
            .replacingOccurrences(of: "\\u002f", with: "/")
            .replacingOccurrences(of: "&amp;", with: "&")
        let pattern = "https://mvod\\.itunes\\.apple\\.com/[^\"'\\s\\\\]+\\.m3u8"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let full = NSRange(unescaped.startIndex..., in: unescaped)
        let matches = regex.matches(in: unescaped, range: full).compactMap {
            Range($0.range, in: unescaped).map { String(unescaped[$0]) }
        }
        if matches.isEmpty { return nil }
        for key in ["motionDetailTall", "motionDetailSquare"] {
            if let keyRange = unescaped.range(of: key) {
                // Search in place from the key instead
                // of copying the rest of the page.
                let searchRange = NSRange(keyRange.upperBound..., in: unescaped)
                if let first = regex.firstMatch(in: unescaped, range: searchRange),
                   let range = Range(first.range, in: unescaped) {
                    return URL(string: String(unescaped[range]))
                }
            }
        }
        if let hls = matches.first(where: { $0.contains("HLSMusic") }) {
            return URL(string: hls)
        }
        return URL(string: matches[0])
    }
}

struct MotionVideoView: UIViewRepresentable {
    var url: URL

    final class PlayerView: UIView {
        let playerLayer = AVPlayerLayer()
        override init(frame: CGRect) {
            super.init(frame: frame)
            playerLayer.videoGravity = .resizeAspectFill
            layer.addSublayer(playerLayer)
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
        override func layoutSubviews() {
            super.layoutSubviews()
            playerLayer.frame = bounds
        }
    }

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        start(url, in: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.playerLayer.frame = view.bounds
        if context.coordinator.currentURL != url {
            start(url, in: view, coordinator: context.coordinator)
        } else if let player = context.coordinator.player, player.rate == 0 {
            player.play()
        }
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: Coordinator) {
        coordinator.loadTask?.cancel()
        coordinator.loadTask = nil
        coordinator.currentURL = nil
        coordinator.statusObservation?.invalidate()
        coordinator.statusObservation = nil
        coordinator.player?.pause()
        coordinator.player?.replaceCurrentItem(with: nil)
        coordinator.looper = nil
        coordinator.player = nil
        view.playerLayer.player = nil
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var player: AVQueuePlayer?
        var looper: AVPlayerLooper?
        var statusObservation: NSKeyValueObservation?
        var loadTask: Task<Void, Never>?
        var currentURL: URL?
    }

    private func start(_ url: URL, in view: PlayerView, coordinator: Coordinator) {
        coordinator.loadTask?.cancel()
        coordinator.statusObservation?.invalidate()
        coordinator.statusObservation = nil
        coordinator.player?.pause()
        coordinator.player?.replaceCurrentItem(with: nil)
        coordinator.looper = nil
        coordinator.player = nil
        view.playerLayer.player = nil
        coordinator.currentURL = url
        coordinator.loadTask = Task { @MainActor in
            let resolved = await Self.highQualityVariantURL(for: url)
            guard !Task.isCancelled, coordinator.currentURL == url else { return }
            let item = AVPlayerItem(url: resolved)
            let player = AVQueuePlayer()
            player.isMuted = true
            player.actionAtItemEnd = .advance
            let looper = AVPlayerLooper(player: player, templateItem: item)
            coordinator.looper = looper
            coordinator.player = player
            coordinator.statusObservation = item.observe(\.status, options: [.new]) { item, _ in
                if item.status == .failed {
                    AppLog.log("motion: playback failed \(item.error?.localizedDescription ?? "unknown")")
                } else if item.status == .readyToPlay {
                    AppLog.log("motion: ready to play")
                }
            }
            view.playerLayer.player = player
            view.playerLayer.frame = view.bounds
            player.play()
            AppLog.log("motion: playback started")
        }
    }

    /// Resolved variant playlists, kept for the
    /// launch so recreating the view does not fetch
    /// the multivariant playlist again.
    @MainActor private static var variantCache: [URL: URL] = [:]

    /// The artwork URL points at a multivariant
    /// playlist whose small renditions are listed
    /// first (664x886 on a verified tall playlist,
    /// with 2048x2732 further down). Handed the
    /// playlist as-is, adaptive selection is free
    /// to start on a small rendition, and a short
    /// loop can finish before it climbs to a large
    /// one, so the full-bleed artwork stays soft.
    /// Pick the largest rendition the playlist
    /// offers instead, keeping to the renditions
    /// at or under 12 Mbps average when there are
    /// any -- the largest size is offered at
    /// several bitrates, and the highest of those
    /// is far more data than the display can
    /// show. Any failure leaves the original
    /// playlist in place.
    @MainActor
    private static func highQualityVariantURL(for master: URL) async -> URL {
        if let cached = variantCache[master] { return cached }
        var request = URLRequest(url: master)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let playlist = String(data: data, encoding: .utf8),
              playlist.contains("#EXT-X-STREAM-INF:") else {
            return master
        }
        struct Variant {
            var url: URL
            var width: Int
            var height: Int
            var bitrate: Int
            var area: Int { width * height }
        }
        func attribute(_ pattern: String, in line: String) -> [Int] {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(
                      in: line, range: NSRange(line.startIndex..., in: line)) else {
                return []
            }
            return (1..<match.numberOfRanges).compactMap { index in
                Range(match.range(at: index), in: line)
                    .flatMap { Int(line[$0]) }
            }
        }
        var variants: [Variant] = []
        let lines = playlist.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated()
        where line.hasPrefix("#EXT-X-STREAM-INF:") {
            let resolution = attribute(#"RESOLUTION=(\d+)x(\d+)"#, in: line)
            guard resolution.count == 2 else { continue }
            let average = attribute(#"AVERAGE-BANDWIDTH=(\d+)"#, in: line).first
            let peak = attribute(#"[, :]BANDWIDTH=(\d+)"#, in: line).first
            guard let bitrate = average ?? peak else { continue }
            var address: String?
            if let uriRange = line.range(of: #"URI="([^"]+)""#,
                                         options: .regularExpression) {
                address = String(line[uriRange])
                    .replacingOccurrences(of: "URI=\"", with: "")
                    .replacingOccurrences(of: "\"", with: "")
            } else {
                for next in lines.dropFirst(index + 1) {
                    let trimmed = next.trimmingCharacters(in: .whitespaces)
                    if trimmed.isEmpty { continue }
                    if !trimmed.hasPrefix("#") { address = trimmed }
                    break
                }
            }
            guard let address,
                  let variantURL = URL(string: address, relativeTo: master)?.absoluteURL,
                  variantURL.scheme == "https" else { continue }
            variants.append(Variant(url: variantURL,
                                    width: resolution[0],
                                    height: resolution[1],
                                    bitrate: bitrate))
        }
        let capped = variants.filter { $0.bitrate <= 12_000_000 }
        let pool = capped.isEmpty ? variants : capped
        guard let best = pool.max(by: {
            ($0.area, $0.bitrate) < ($1.area, $1.bitrate)
        }) else {
            return master
        }
        if variantCache.count >= 64 { variantCache.removeAll() }
        variantCache[master] = best.url
        AppLog.log("motion: variant \(best.width)x\(best.height) avg=\(best.bitrate)")
        return best.url
    }
}
