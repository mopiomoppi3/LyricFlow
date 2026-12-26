import SwiftUI
import UIKit

/// Artwork with retry. Plain AsyncImage shows its
/// failure placeholder forever after one transient
/// network error (many rows fetching 540px thumbnails
/// at once makes those common), so artwork "sometimes
/// never loads" until the view is recreated by
/// scrolling away and back (2026-12-18). Retry a few
/// times with backoff by recreating the AsyncImage.
struct ArtworkImage<Placeholder: View>: View {
    let url: URL?
    /// Tried when the main URL fails outright --
    /// the player's upgraded cover URL can fail
    /// where the track's own thumbnail works, and
    /// retrying the same failing URL left the
    /// lyrics header on its placeholder.
    var fallbackURL: URL? = nil
    @ViewBuilder var placeholder: () -> Placeholder
    @State private var attempt = 0
    @State private var useFallback = false
    @State private var retryTask: Task<Void, Never>?

    private var effectiveURL: URL? {
        useFallback ? (fallbackURL ?? url) : url
    }

    var body: some View {
        // A jacket stored on the device (an
        // imported track's) is read straight from
        // its file; AsyncImage is for remote URLs.
        if let effectiveURL, effectiveURL.isFileURL,
           let image = UIImage(contentsOfFile: effectiveURL.path) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            remoteBody
        }
    }

    private var remoteBody: some View {
        AsyncImage(url: effectiveURL) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                placeholder()
                    .onAppear {
                        if !useFallback, let fallbackURL,
                           fallbackURL != url {
                            useFallback = true
                        } else {
                            scheduleRetry()
                        }
                    }
            default:
                placeholder()
            }
        }
        .id("\(effectiveURL?.absoluteString ?? "")#\(attempt)")
        .onChange(of: url) { _, _ in
            retryTask?.cancel()
            attempt = 0
            useFallback = false
        }
        .onDisappear { retryTask?.cancel() }
    }

    private func scheduleRetry() {
        guard attempt < 4 else { return }
        retryTask?.cancel()
        let next = attempt + 1
        retryTask = Task { @MainActor in
            try? await Task.sleep(
                nanoseconds: UInt64(next) * 1_200_000_000)
            guard !Task.isCancelled else { return }
            attempt = next
        }
    }
}

/// A track's jacket. A video still (an
/// i.ytimg.com frame) is never shown as the
/// jacket: the placeholder stands until the
/// album artwork resolves, and stays if no
/// album artwork is found.
struct TrackArtworkImage<Placeholder: View>: View {
    var track: Track
    var noteWhenMissing: Bool = false
    @ViewBuilder var placeholder: () -> Placeholder
    @State private var resolvedArtwork: String?

    private var isVideoStill: Bool {
        track.thumbnailURLString.contains("ytimg.com")
    }

    private var displayURL: URL? {
        if isVideoStill {
            return resolvedArtwork.flatMap(URL.init(string:))
        }
        return track.thumbnailURL
    }

    var body: some View {
        Group {
            if let url = displayURL {
                ArtworkImage(url: url) {
                    placeholder()
                }
            } else if noteWhenMissing {
                placeholder()
                    .overlay {
                        Image(systemName: "music.note")
                            .foregroundStyle(.secondary)
                    }
            } else {
                placeholder()
            }
        }
        .task(id: track.videoId + "|" + track.thumbnailURLString) {
            guard isVideoStill else { return }
            resolvedArtwork = await InnertubeClient.shared
                .albumArtworkURL(for: track)
        }
    }
}

struct SongRow: View {
    var track: Track
    var queue: [Track] = []
    /// Search-tab variant: a favourited track shows
    /// the small filled star overlaid in the left
    /// margin (the artist/album pages' marker)
    /// instead of the star button at the right edge,
    /// and the right edge carries an ellipsis menu
    /// (play next / add to queue / favourite / share).
    /// Every other screen keeps the star button.
    var isSearchResult: Bool = false
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController

    var body: some View {
        HStack(spacing: 12) {
            artwork
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if !track.durationText.isEmpty {
                Text(track.durationText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if isSearchResult {
                Menu {
                    Button {
                        player.playNextAfterCurrent(track, library: library)
                    } label: {
                        Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                    }
                    Button {
                        player.addToQueue(track, library: library)
                    } label: {
                        Label("キューに追加", systemImage: "text.line.last.and.arrowtriangle.forward")
                    }
                    GoToAlbumMenuButton(track: track)
                    Button {
                        library.toggleFavorite(track)
                    } label: {
                        Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加", systemImage: "star")
                    }
                    if !track.isLocal,
                       let channelURL = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                        ShareLink(item: channelURL) {
                            Label("曲を共有", systemImage: "square.and.arrow.up")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 44)
                        .contentShape(Rectangle())
                }
            } else {
                Button {
                    library.toggleFavorite(track)
                } label: {
                    Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                        .foregroundStyle(library.isFavorite(track) ? Color.accentColor : Color.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        // Star spacing: 4pt from the screen edge
        // to the star's left edge and about 4pt
        // from its right edge to the artwork. The
        // left-margin star is the same small 8pt
        // marker on every screen -- search, the
        // artist page's top songs and the album
        // page (the search screen's favourite mark is
        // clearly too big, unify it with the
        // other screens; the artist page's is
        // too big as well. v17.40 had raised
        // search and top songs to the playlist
        // page's 17pt; that right-edge star
        // button is a different thing and keeps
        // its size). The search list is inset
        // 16pt, so the artwork sits at 16pt and
        // the 8pt star spans about 4...12pt,
        // placed by offset so the ellipsis
        // stays on the edge.
        .padding(.leading, 0)
        .overlay(alignment: .leading) {
            if isSearchResult, library.isFavorite(track) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.primary)
                    .offset(x: -12)
            }
        }
        .contentShape(Rectangle())
        // Greyed-out (Premium-only) tracks dug out of
        // album tracklists read as unavailable, like
        // the official app; tapping still tries, and
        // the player explains the failure.
        .opacity(track.unavailable ? 0.4 : 1)
        .onTapGesture {
            player.select(track, library: library, queue: queue)
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if !track.artist.isEmpty { parts.append(track.shownArtist) }
        if !track.album.isEmpty { parts.append(track.album) }
        return parts.joined(separator: " - ")
    }

    private var artwork: some View {
        TrackArtworkImage(track: track, noteWhenMissing: true) {
            Color(.secondarySystemBackground)
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// The track menu's go-to-album item, shared by
/// every track menu (search results, the artist
/// page's top songs, the album page's track list)
/// so they all carry the same items (put an item that jumps
/// to the album page in places like this too).
/// It resolves through the same verified
/// albumPageItem the player uses, so it never
/// opens a different album, and pushes the page
/// in the current tab's stack through the router.
struct GoToAlbumMenuButton: View {
    var track: Track
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        Button {
            Task {
                if let item = await InnertubeClient.shared.albumPageItem(for: track) {
                    router.openAlbum(item)
                }
            }
        } label: {
            Label("アルバムへ移動", systemImage: "rectangle.stack")
        }
    }
}
