import Foundation

struct Track: Identifiable, Codable, Hashable {
    var videoId: String
    var title: String
    var artist: String
    var album: String
    var durationText: String
    var durationSeconds: Int
    var thumbnailURLString: String

    var id: String { videoId }

    var thumbnailURL: URL? {
        if thumbnailURLString.isEmpty { return nil }
        return URL(string: thumbnailURLString)
    }

    /// The artist name alone, for display: some feeds
    /// store a whole byline in `artist` (the album name
    /// or a view count riding along in the same
    /// string), and the artist slots in the UI should
    /// show only the name (the user's report,
    /// 2026-12-08).
    var displayArtist: String {
        var parts = artist
            .components(separatedBy: " \u{2022} ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.contains("views") && !$0.contains("回視聴") && !$0.contains("再生回数") && !$0.contains("視聴回数") }
        if parts.count == 1, let only = parts.first, only.contains("・") {
            // A byline joined with ・ instead of the
            // bullet ("アルバム・Artist・"): split it
            // only when a release-type word shows
            // that is what it is, so a name that
            // itself contains ・ stays whole.
            let sub = only
                .components(separatedBy: "・")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            if sub.contains(where: { ["シングル", "アルバム", "EP", "プレイリスト"].contains($0) }) {
                parts = sub
            }
        }
        let name = parts.first { part in
            let stripped = part.hasSuffix("年") ? String(part.dropLast()) : part
            let isYear = stripped.count == 4 && Int(stripped) != nil
            return !["シングル", "アルバム", "EP", "プレイリスト"].contains(part)
                && !isYear
                && Track.parseDuration(part) == 0
        }
        // No name segment at all (a byline fragment
        // like "シングル • 2026年" stored as the
        // artist): show nothing rather than the
        // fragment (the user's report, 2026-12-09).
        return name ?? ""
    }

    /// The album name for display and album search:
    /// empty when the stored album is really a view
    /// count that slipped in from a byline (older
    /// saves can still hold one).
    var displayAlbum: String {
        if album.contains("再生回数") || album.contains("視聴回数")
            || album.contains("回視聴") || album.contains("views") {
            return ""
        }
        return album
    }

    static func parseDuration(_ text: String) -> Int {
        let parts = text.split(separator: ":").compactMap { Int($0) }
        if parts.isEmpty { return 0 }
        var total = 0
        for part in parts { total = total * 60 + part }
        return total
    }

    static func formatTime(_ seconds: Double) -> String {
        if seconds.isNaN || seconds.isInfinite || seconds < 0 { return "0:00" }
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }
}

struct LyricSyllable {
    var time: Double
    var duration: Double
    var text: String
}

struct LyricLine: Identifiable {
    var index: Int
    var time: Double
    var text: String
    /// Per-syllable timing when the provider has it (LyricsPlus);
    /// nil for line-synced sources like LRCLIB.
    var syllables: [LyricSyllable]? = nil
    var id: Int { index }
}

struct LyricsResult {
    var provider: String
    var syncedLines: [LyricLine]?
    var plainLines: [String]?
    /// Composer name from the provider's credit block, when one
    /// was present; shown as a small credits line after the last
    /// lyric line.
    var composer: String? = nil

    var isSynced: Bool { syncedLines != nil }
}

struct ArtistRef: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let thumbnailURLString: String

    var thumbnailURL: URL? {
        thumbnailURLString.isEmpty ? nil : URL(string: thumbnailURLString)
    }
}

struct ArtistPageData {
    var name: String
    var thumbnailURLString: String
    /// The immersive header's wide banner image (the hero at
    /// the top of the restyled artist page).
    var bannerURLString: String = ""
    var songs: [Track]
    var albums: [ReleaseItem]
    var singles: [ReleaseItem] = []

    var bannerURL: URL? {
        bannerURLString.isEmpty ? nil : URL(string: bannerURLString)
    }

    /// The release to feature as the newest: whichever of
    /// the first single / first album carries the latest
    /// year in its subtitle (singles win ties).
    var latestRelease: ReleaseItem? {
        func year(of item: ReleaseItem?) -> Int {
            guard let subtitle = item?.subtitle else { return 0 }
            var current = ""
            for character in subtitle {
                if character.isNumber {
                    current.append(character)
                    if current.count == 4 { return Int(current) ?? 0 }
                } else {
                    current = ""
                }
            }
            return 0
        }
        switch (singles.first, albums.first) {
        case let (single?, album?):
            return year(of: single) >= year(of: album) ? single : album
        case let (single?, nil):
            return single
        case let (nil, album?):
            return album
        default:
            return nil
        }
    }
}

struct AlbumPageData {
    var title: String
    var artist: String
    var year: String
    var thumbnailURLString: String
    var tracks: [Track]
    /// The album's editorial description when YouTube
    /// Music carries one (often empty).
    var description: String = ""

    var thumbnailURL: URL? {
        thumbnailURLString.isEmpty ? nil : URL(string: thumbnailURLString)
    }
}

struct ReleaseItem: Identifiable, Hashable, Codable {
    var browseId: String
    var title: String
    var subtitle: String
    var thumbnailURLString: String

    var id: String { browseId.isEmpty ? title + subtitle : browseId }

    var thumbnailURL: URL? {
        if thumbnailURLString.isEmpty { return nil }
        return URL(string: thumbnailURLString)
    }
}

// MARK: - Local library (history + favorites), persisted as JSON in Documents

/// A favourited artist (the star on the artist page).
struct FavoriteArtist: Codable, Equatable {
    let id: String
    let name: String
}

/// A user-created playlist (the library header's create
/// button, 2026-12-09): a name and its tracks, stored
/// with the rest of the library.
struct UserPlaylist: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var tracks: [Track]
}

final class LibraryStore: ObservableObject {
    @Published var history: [Track] = []
    @Published var favorites: [Track] = []
    @Published var favoriteArtists: [FavoriteArtist] = []
    @Published var favoriteAlbums: [ReleaseItem] = []
    @Published var userPlaylists: [UserPlaylist] = []

    private let fileURL: URL

    private struct LibraryFile: Codable {
        var history: [Track]
        var favorites: [Track]
        // Optional so library files written before
        // artist favourites existed still decode.
        var favoriteArtists: [FavoriteArtist]?
        // Optional so library files written before
        // album favourites existed still decode.
        var favoriteAlbums: [ReleaseItem]?
        // Optional so library files written before
        // user playlists existed still decode.
        var userPlaylists: [UserPlaylist]?
    }

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        fileURL = (docs ?? URL(fileURLWithPath: NSTemporaryDirectory())).appendingPathComponent("library.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(LibraryFile.self, from: data) else {
            history = []
            favorites = []
            return
        }
        history = decoded.history
        favorites = decoded.favorites
        favoriteArtists = decoded.favoriteArtists ?? []
        favoriteAlbums = decoded.favoriteAlbums ?? []
        userPlaylists = decoded.userPlaylists ?? []
    }

    func save() {
        let file = LibraryFile(history: history, favorites: favorites, favoriteArtists: favoriteArtists, favoriteAlbums: favoriteAlbums, userPlaylists: userPlaylists)
        if let data = try? JSONEncoder().encode(file) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }

    func clearHistory() {
        history = []
        save()
    }

    func recordPlay(_ track: Track) {
        history.removeAll { $0.videoId == track.videoId }
        history.insert(track, at: 0)
        if history.count > 200 { history = Array(history.prefix(200)) }
        save()
    }

    func isFavorite(_ track: Track) -> Bool {
        favorites.contains { $0.videoId == track.videoId }
    }

    func isFavoriteArtist(id: String) -> Bool {
        favoriteArtists.contains { $0.id == id }
    }

    func toggleFavoriteArtist(_ ref: ArtistRef) {
        if isFavoriteArtist(id: ref.id) {
            favoriteArtists.removeAll { $0.id == ref.id }
        } else {
            favoriteArtists.insert(FavoriteArtist(id: ref.id, name: ref.name), at: 0)
        }
        save()
    }

    func isFavoriteAlbum(_ item: ReleaseItem) -> Bool {
        favoriteAlbums.contains { $0.browseId == item.browseId && !item.browseId.isEmpty }
    }

    func toggleFavoriteAlbum(_ item: ReleaseItem) {
        if isFavoriteAlbum(item) {
            favoriteAlbums.removeAll { $0.browseId == item.browseId }
        } else {
            favoriteAlbums.insert(item, at: 0)
        }
        save()
    }

    func removeFavoriteAlbums(at offsets: IndexSet) {
        favoriteAlbums.remove(atOffsets: offsets)
        save()
    }

    func toggleFavorite(_ track: Track) {
        if isFavorite(track) {
            favorites.removeAll { $0.videoId == track.videoId }
        } else {
            favorites.insert(track, at: 0)
        }
        save()
    }

    // MARK: User playlists

    @discardableResult
    func createPlaylist(name: String) -> UserPlaylist {
        let playlist = UserPlaylist(id: UUID().uuidString, name: name, tracks: [])
        userPlaylists.insert(playlist, at: 0)
        save()
        return playlist
    }

    func deletePlaylist(id: String) {
        userPlaylists.removeAll { $0.id == id }
        save()
    }

    func addToPlaylist(_ track: Track, playlistId: String) {
        guard let index = userPlaylists.firstIndex(where: { $0.id == playlistId }) else { return }
        userPlaylists[index].tracks.removeAll { $0.videoId == track.videoId }
        userPlaylists[index].tracks.insert(track, at: 0)
        save()
    }

    func removeFromPlaylist(at offsets: IndexSet, playlistId: String) {
        guard let index = userPlaylists.firstIndex(where: { $0.id == playlistId }) else { return }
        userPlaylists[index].tracks.remove(atOffsets: offsets)
        save()
    }

    func removeHistory(at offsets: IndexSet) {
        history.remove(atOffsets: offsets)
        save()
    }

    func removeFavorites(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        save()
    }

}

/// Tracks the user picked from search results, newest first —
/// the search tab's "recently searched items".
final class SearchHistoryStore: ObservableObject {
    static let shared = SearchHistoryStore()

    @Published private(set) var tracks: [Track] = []

    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        fileURL = (docs ?? URL(fileURLWithPath: NSTemporaryDirectory())).appendingPathComponent("search-history.json")
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) {
            tracks = decoded
        }
    }

    func record(_ track: Track) {
        tracks.removeAll { $0.videoId == track.videoId }
        tracks.insert(track, at: 0)
        if tracks.count > 30 { tracks = Array(tracks.prefix(30)) }
        save()
    }

    func clear() {
        tracks = []
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(tracks) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

}
