import SwiftUI

struct PlayerView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var lyricsState: LyricsLoadState = .loading
    @State private var showSettings: Bool = false
    @State private var seekValue: Double = 0
    @State private var isSeeking: Bool = false
    @State private var showLyrics: Bool = false

    var body: some View {
        ZStack {
            playerBackground
            VStack(spacing: 0) {
                header
                if let track = player.currentTrack {
                    middleArea(track: track)
                    lyricsToggleRow
                } else {
                    Spacer()
                    Text("Nothing is loaded")
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                }
                controls
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task(id: player.currentTrack?.videoId) {
            await loadLyrics()
        }
        .onChange(of: player.currentTime) { _, newValue in
            if !isSeeking { seekValue = newValue }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                player.isFullPlayerPresented = false
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.title3)
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(player.currentTrack?.title ?? "")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(player.currentTrack?.artist ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }
            Spacer()
            if let track = player.currentTrack {
                Button {
                    library.toggleFavorite(track)
                } label: {
                    Image(systemName: library.isFavorite(track) ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundStyle(library.isFavorite(track) ? Color.accentColor : Color.white)
                }
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // Blurred-artwork background owned by the player root, so it stays behind
    // the header and controls instead of expanding over them.
    private var playerBackground: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                if let track = player.currentTrack, let url = track.thumbnailURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                                .blur(radius: 55)
                                .opacity(0.6)
                        default:
                            Color.black
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                Color.black.opacity(0.45)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    // The middle area shows the artwork screen by default; lyrics only appear
    // when the user turns the lyrics toggle on.
    @ViewBuilder
    private func middleArea(track: Track) -> some View {
        if showLyrics {
            LyricsView(track: track, state: lyricsState, currentTime: player.currentTime) { time in
                player.seek(to: time)
            }
        } else {
            artworkView(track: track)
        }
    }

    private func artworkView(track: Track) -> some View {
        VStack(spacing: 20) {
            Spacer()
            artworkImage(track)
            VStack(spacing: 4) {
                Text(track.title)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private func artworkImage(_ track: Track) -> some View {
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
        .frame(width: 300, height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.45), radius: 24, x: 0, y: 12)
    }

    private var artworkPlaceholder: some View {
        ZStack {
            Color.white.opacity(0.12)
            Image(systemName: "music.note")
                .font(.system(size: 64))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private var lyricsToggleRow: some View {
        HStack {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showLyrics.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "quote.bubble")
                    Text("歌詞")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(showLyrics ? Color.black : Color.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(showLyrics ? Color.white : Color.white.opacity(0.18))
                .clipShape(Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if player.isLoading {
                HStack(spacing: 8) {
                    ProgressView().tint(.white)
                    Text("Loading stream...")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            if let error = player.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            Slider(value: $seekValue, in: 0...max(player.duration, 1)) { editing in
                isSeeking = editing
                if !editing {
                    player.seek(to: seekValue)
                }
            }
            .tint(.white)
            HStack {
                Text(Track.formatTime(seekValue))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer()
                Text("-" + Track.formatTime(max(player.duration - seekValue, 0)))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.white)
            }
            .padding(.bottom, 6)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(Color.black.opacity(0.55))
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
