import SwiftUI

struct SongRow: View {
    var track: Track
    var queue: [Track] = []
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var resolvedArtwork: String?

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
            Button {
                library.toggleFavorite(track)
            } label: {
                Image(systemName: library.isFavorite(track) ? "star.fill" : "star")
                    .foregroundStyle(library.isFavorite(track) ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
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
        .task(id: track.videoId) {
            guard track.thumbnailURLString.contains("ytimg") else { return }
            resolvedArtwork = await InnertubeClient.shared.albumArtworkURL(for: track)
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if !track.artist.isEmpty { parts.append(track.displayArtist) }
        if !track.album.isEmpty { parts.append(track.album) }
        return parts.joined(separator: " - ")
    }

    @ViewBuilder
    private var artwork: some View {
        if let url = resolvedArtwork.flatMap(URL.init(string:)) ?? track.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Color(.secondarySystemBackground)
                }
            }
            .frame(width: 52, height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.secondarySystemBackground))
                .frame(width: 52, height: 52)
                .overlay {
                    Image(systemName: "music.note")
                        .foregroundStyle(.secondary)
                }
        }
    }
}
