import SwiftUI
import AVFoundation
import AVKit
import MediaPlayer

struct PlayerView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var lyricsState: LyricsLoadState = .loading
    @State private var showSettings: Bool = false
    @State private var showQueue: Bool = false
    @State private var showLyrics: Bool = false
    @State private var isScrubbing: Bool = false
    @State private var scrubValue: Double = 0
    @State private var dragOffset: CGFloat = 0
    @State private var outputName: String = "iPhone"

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundGradient
                VStack(spacing: 0) {
                    grabHandle
                    if let track = player.currentTrack {
                        Group {
                            if showLyrics {
                                VStack(spacing: 0) {
                                    lyricsHeader(track: track)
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
                            }
                        }
                        .frame(height: max(geo.size.height - 303, 0))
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
        }
        .offset(y: max(dragOffset, 0))
        .gesture(dragGesture)
        .task(id: player.currentTrack?.videoId) {
            await loadLyrics()
        }
        .onAppear { refreshOutputName() }
        .onChange(of: player.currentTrack?.videoId) { _, _ in
            refreshOutputName()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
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
        let regionHeight = max(geo.size.height - 303, 0)
        let size = max(min(geo.size.width * 0.879, geo.size.height - 303 - 8 - 58), 0)
        let total = max(regionHeight - 8 - size - 48, 0)
        let gapBottom = max((total - 22) / 2, 0)
        return (size, total - gapBottom, gapBottom)
    }

    // MARK: - Grab handle and drag to dismiss

    private var grabHandle: some View {
        HStack {
            Spacer()
            Capsule()
                .fill(Color.white.opacity(0.35))
                .frame(width: 36, height: 5)
            Spacer()
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
        .contentShape(Rectangle())
        .onTapGesture { dismissPlayer() }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = max(value.translation.height, 0)
            }
            .onEnded { value in
                if value.translation.height > 90 {
                    dismissPlayer()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        dragOffset = 0
                    }
                }
            }
    }

    private func dismissPlayer() {
        player.isFullPlayerPresented = false
        dismiss()
    }

    // MARK: - Artwork mode

    @ViewBuilder
    private func artworkView(track: Track, size: CGFloat) -> some View {
        Group {
            if let url = track.thumbnailURL {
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
                    Text(track.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if player.isLoading {
                        LoadingDotsView()
                    }
                }
                Text(track.artist)
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer()
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                library.toggleFavorite(track)
            } label: {
                Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                    .font(.system(size: 21))
                    .foregroundStyle(.white)
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 21))
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Lyrics mode header

    private func lyricsHeader(track: Track) -> some View {
        HStack(spacing: 12) {
            Group {
                if let url = track.thumbnailURL {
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
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(track.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if player.isLoading {
                        LoadingDotsView()
                    }
                }
                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer()
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                library.toggleFavorite(track)
            } label: {
                Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white.opacity(0.15)))
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white.opacity(0.15)))
            }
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
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: 6)
                    Capsule()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: geo.size.width * progressFraction, height: 6)
                }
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
        .padding(.top, 24)
        .padding(.bottom, 4)
    }

    // MARK: - Volume

    private var volumeRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.6))
            VolumeView()
                .frame(height: 24)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.top, 40)
        .padding(.horizontal, 12)
    }

    // MARK: - Bottom row (lyrics toggle / output / queue)

    private var bottomRow: some View {
        HStack {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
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
            RoutePickerView()
                .frame(width: 28, height: 28)
            Spacer()
            Button {
                showQueue = true
            } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 20)
        .padding(.horizontal, 48)
        .sheet(isPresented: $showQueue) {
            queueSheet
        }
    }

    private var queueSheet: some View {
        NavigationStack {
            List {
                if player.queue.isEmpty {
                    Text("No queue")
                        .foregroundStyle(.secondary)
                }
                ForEach(player.queue) { track in
                    Button {
                        player.select(track, library: library, queue: player.queue)
                        showQueue = false
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title)
                                    .lineLimit(1)
                                Text(track.artist)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if track.videoId == player.currentTrack?.videoId {
                                Image(systemName: "speaker.wave.2.fill")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                    .foregroundStyle(.primary)
                }
            }
            .navigationTitle("Up Next")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Helpers

    private func refreshOutputName() {
        outputName = AVAudioSession.sharedInstance().currentRoute.outputs.first?.portName ?? "iPhone"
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
        // The left piece settles early; the right piece follows a
        // smoothstep so the tip lingers, then snaps into the bar.
        let tL = min(max(p * 1.25, 0), 1)
        let tR = p * p * (3 - 2 * p)
        func mixL(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * tL }
        func mixR(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * tR }
        // Left piece: left half of the triangle <-> left bar.
        let left: [CGPoint] = [
            CGPoint(x: rect.minX + mixL(0, 0.07 * w), y: rect.minY),
            CGPoint(x: rect.minX + mixL(0.5 * w, 0.40 * w), y: rect.minY + mixL(0.25 * h, 0)),
            CGPoint(x: rect.minX + mixL(0.5 * w, 0.40 * w), y: rect.minY + mixL(0.75 * h, h)),
            CGPoint(x: rect.minX + mixL(0, 0.07 * w), y: rect.maxY)
        ]
        // Right piece: the triangle's tip half <-> right bar.
        let right: [CGPoint] = [
            CGPoint(x: rect.minX + mixR(0.5 * w, 0.60 * w), y: rect.minY + mixR(0.25 * h, 0)),
            CGPoint(x: rect.minX + mixR(w, 0.93 * w), y: rect.minY + mixR(0.5 * h, 0)),
            CGPoint(x: rect.minX + mixR(w, 0.93 * w), y: rect.minY + mixR(0.5 * h, h)),
            CGPoint(x: rect.minX + mixR(0.5 * w, 0.60 * w), y: rect.minY + mixR(0.75 * h, h))
        ]
        // Corner radii: the outer corners are always fully rounded;
        // the corners along the seam between the two pieces round
        // only as the morph progresses, so at the play position the
        // pieces meet flush and form one clean rounded triangle.
        let r = h * 0.11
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

    var body: some View {
        Button(action: action) {
            PlayPauseMorph(progress: isPlaying ? 1 : 0)
                .fill(color)
                .phaseAnimator([1.0, 1.07, 1.0], trigger: isPlaying) { content, scale in
                    content.scaleEffect(scale)
                } animation: { _ in
                    .easeInOut(duration: 0.16)
                }
                .frame(width: glyphWidth, height: glyphHeight)
                .frame(width: hitSize, height: hitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.38, dampingFraction: 0.72), value: isPlaying)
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

struct RoutePickerView: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = .white
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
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
        if let url = track.thumbnailURL {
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
