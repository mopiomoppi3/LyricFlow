import Foundation
import AVFoundation

struct Track: Identifiable, Codable, Hashable {
    var videoId: String
    var title: String
    var artist: String
    var album: String
    var durationText: String
    var durationSeconds: Int
    var thumbnailURLString: String
    /// True when YouTube Music greys the track out
    /// (Premium-only or otherwise unavailable without
    /// the right account). Optional so libraries saved
    /// by older versions still decode.
    var isUnavailable: Bool? = nil
    /// The imported audio file's name inside
    /// Documents/LocalTracks, for a track added
    /// from a file on the device. Nil for a
    /// streamed track. Optional so libraries
    /// saved by older versions still decode.
    var localFileName: String? = nil

    var id: String { videoId }

    var isLocal: Bool { localFileName != nil }

    var localFileURL: URL? {
        guard let localFileName else { return nil }
        return LocalTrackStore.directory
            .appendingPathComponent(localFileName)
    }

    var unavailable: Bool { isUnavailable ?? false }

    var thumbnailURL: URL? {
        if thumbnailURLString.isEmpty { return nil }
        // An imported track's jacket lives beside
        // its audio file; the stored string is
        // the artwork file's name, not a URL.
        if thumbnailURLString.hasPrefix("localfile:") {
            return LocalTrackStore.directory
                .appendingPathComponent(
                    String(thumbnailURLString.dropFirst("localfile:".count)))
        }
        return URL(string: thumbnailURLString)
    }

    /// The artist name alone, for display: some feeds
    /// store a whole byline in `artist` (the album name
    /// or a view count riding along in the same
    /// string), and the artist slots in the UI should
    /// show only the name (the report,
    ///).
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
        // fragment.
        return name ?? ""
    }

    /// The artist name as shown in artist slots: a
    /// featuring credit ("A feat. B", "A (featuring
    /// B)") is cut, so only the main artist shows,
    /// and several artists joined with 、 in the
    /// stored name show joined with " & " instead.
    /// The stored name and `displayArtist` keep the
    /// credit and the original joining for searching
    /// and matching.
    var shownArtist: String {
        Track.artistNameShown(displayArtist)
    }

    static func artistNameShown(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        var name = trimmed
        let pattern = #"(?i)[\s\(\[\-–—,&・]*\b(?:featuring|feat\.?|ft\.)(?=$|[\s\(\[\)\]]).*$"#
        if let range = trimmed.range(of: pattern, options: .regularExpression) {
            var cut = String(trimmed[..<range.lowerBound])
            while let last = cut.last,
                  " \t,\u{26}\u{3001}\u{30fb}-\u{2013}\u{2014}([\u{00b7}".contains(last) {
                cut.removeLast()
            }
            if !cut.isEmpty { name = cut }
        }
        return name
            .components(separatedBy: "、")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " & ")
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
    /// Hand-set end time from the custom synced-lyrics
    /// editor; nil means the end is derived as usual
    /// (next line's start, sung end, or dots start).
    var endTime: Double? = nil
    /// AI-suggested wrap positions (character offsets
    /// where a row should fold), filled in after the
    /// lyrics load when a Gemini API key is set.
    /// Empty means the built-in wrap rules decide.
    var aiBreaks: [Int] = []
    /// Who sings this line, from lrc.red's TTML
    /// part data (ttm:agent), attached after the
    /// lyrics themselves load: "v1", "v2", a group
    /// id, ... Nil when no part data matched, and
    /// the line then keeps the ordinary left
    /// alignment. Optional with defaults so custom
    /// lyrics, translations and backups -- none of
    /// which store these -- are untouched.
    var agentId: String? = nil
    /// The agent's kind from the same data:
    /// "person", "group" or "other".
    var agentType: String? = nil
    /// The whole line is background vocal
    /// (ttm:role="x-bg" over the entire line).
    var isBackground: Bool = false
    /// Character ranges inside the line that are
    /// background vocal (an x-bg span riding on a
    /// main line, e.g. the parenthesised echo).
    var backgroundRanges: [Range<Int>] = []
    /// Hand-set side from the custom synced-lyrics
    /// editor; nil means the part data (or the
    /// ordinary left side) decides.
    var partSideOverride: LyricPartSide? = nil
    var id: Int { index }
}

/// Which side of the lyrics screen a part line
/// sits on. There is no centre any more: every line
/// of a song with part data is left or right.
enum LyricPartSide: String, Codable {
    case leading
    case trailing

    var opposite: LyricPartSide {
        self == .leading ? .trailing : .leading
    }
}

extension Array where Element == LyricLine {
    /// The side of every line, parallel to this
    /// array, from the lrc.red part data. The
    /// first singer sits left and the second
    /// right; a third or later singer takes the
    /// next side in turn (left, right, left,
    /// ...) instead of the centre they used to
    /// get. A group or other part -- the chorus
    /// -- sits opposite the singer before it, and
    /// a run of lines from the same group part
    /// stays on that one side instead of flipping
    /// line by line. A hand-set side from the
    /// editor wins over the part data for its
    /// line and sets the context the lines after
    /// it follow. A chorus before anyone has
    /// sung sits opposite the first singer who
    /// follows, or left when there is none. A
    /// line with no part data keeps the ordinary
    /// left side and does not reset the context,
    /// so a song without part data is unchanged.
    var partSides: [LyricPartSide] {
        var personOrder: [String] = []
        for line in self where line.agentType == "person" {
            if let id = line.agentId, !personOrder.contains(id) {
                personOrder.append(id)
            }
        }
        // The side a chorus opening the song sits
        // on: opposite the first singer to follow
        // (the first singer is left, so that is
        // right), left when nobody follows.
        let openingGroupSide: LyricPartSide =
            personOrder.isEmpty ? .leading : .trailing
        var sides: [LyricPartSide] = []
        sides.reserveCapacity(count)
        var previousSide: LyricPartSide? = nil
        var previousAgentId: String? = nil
        var previousWasGroup = false
        for line in self {
            if let override = line.partSideOverride {
                sides.append(override)
                previousSide = override
                previousAgentId = line.agentId
                previousWasGroup = line.agentType == "group"
                    || line.agentType == "other"
                continue
            }
            guard let agentId = line.agentId else {
                sides.append(.leading)
                continue
            }
            let isGroup = line.agentType == "group"
                || line.agentType == "other"
            let side: LyricPartSide
            if isGroup {
                if previousWasGroup, previousAgentId == agentId,
                   let previousSide {
                    side = previousSide
                } else if let previousSide {
                    side = previousSide.opposite
                } else {
                    side = openingGroupSide
                }
            } else if let order = personOrder.firstIndex(of: agentId) {
                side = order % 2 == 0 ? .leading : .trailing
            } else {
                // An agent kind neither person nor
                // group/other: treat it like a group
                // part rather than centring it.
                if previousAgentId == agentId, let previousSide {
                    side = previousSide
                } else if let previousSide {
                    side = previousSide.opposite
                } else {
                    side = openingGroupSide
                }
            }
            sides.append(side)
            previousSide = side
            previousAgentId = agentId
            previousWasGroup = isGroup
        }
        return sides
    }
}

struct LyricsResult {
    var provider: String
    var syncedLines: [LyricLine]?
    var plainLines: [String]?
    /// Composer name from the provider's credit block, when one
    /// was present; shown as a small credits line after the last
    /// lyric line.
    var composer: String? = nil
    /// Part data (who sings which line) came from
    /// lrc.red and is attached to the synced lines:
    /// the lyrics screen credits lrc.red with a
    /// link wherever that data is shown, per its
    /// API terms.
    var hasLrcRedParts: Bool = false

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
/// button): a name and its tracks, stored
/// with the rest of the library.
struct UserPlaylist: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var tracks: [Track]
}

/// One entry in the listening log behind the
/// monthly/yearly Replay (the request,
///). Appended when a track starts;
/// `seconds` grows while it actually plays, so a
/// skipped or failed track stays near zero and
/// does not count as a play.
struct PlayRecord: Codable {
    var videoId: String
    var title: String
    var artist: String
    var album: String
    var thumbnailURLString: String
    var date: Date
    var seconds: Double
}

/// One ranked row of a Replay period (a song, an
/// artist, or an album).
struct ReplayEntry: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let thumbnailURLString: String
    let plays: Int
    let seconds: Double
    let record: PlayRecord

    var track: Track {
        Track(videoId: record.videoId, title: record.title, artist: record.artist,
              album: record.album, durationText: "", durationSeconds: 0,
              thumbnailURLString: record.thumbnailURLString)
    }
}

/// Aggregated listening stats for one Replay period.
struct ReplayStats {
    var totalSeconds: Double = 0
    var totalPlays: Int = 0
    var songCount: Int = 0
    var artistCount: Int = 0
    var topSongs: [ReplayEntry] = []
    var topArtists: [ReplayEntry] = []
    var topAlbums: [ReplayEntry] = []
    var listeningDays: Int = 0
    var longestStreak: Int = 0
    var peakDay: Date? = nil
    var peakDaySeconds: Double = 0
    var hourSeconds: [Double] = Array(repeating: 0, count: 24)
    var peakHour: Int = 0
}


/// Audio files added from the device: copied into
/// Documents/LocalTracks so playback does not
/// depend on the original file staying where it
/// was, with the title, artist, album, length
/// and jacket read from the file's own tags.
enum LocalTrackStore {
    static var directory: URL {
        let docs = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return docs.appendingPathComponent("LocalTracks", isDirectory: true)
    }

    /// Imports picked files, newest first in the
    /// returned array. A file AVFoundation cannot
    /// play is left out and counted as failed, so
    /// an unplayable format never lands in the
    /// library as a track that only errors.
    static func importFiles(_ urls: [URL]) async -> (added: [Track], failed: Int) {
        var added: [Track] = []
        var failed = 0
        try? FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        for url in urls {
            if let track = await importFile(url) {
                added.append(track)
            } else {
                failed += 1
            }
        }
        return (added, failed)
    }

    private static func importFile(_ url: URL) async -> Track? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let asset = AVURLAsset(url: url)
        guard (try? await asset.load(.isPlayable)) == true else { return nil }
        let id = UUID().uuidString
        let ext = url.pathExtension.isEmpty ? "m4a" : url.pathExtension
        let fileName = "\(id).\(ext)"
        let destination = directory.appendingPathComponent(fileName)
        do {
            try FileManager.default.copyItem(at: url, to: destination)
        } catch {
            return nil
        }
        var title = url.deletingPathExtension().lastPathComponent
        var artist = ""
        var album = ""
        var artworkName = ""
        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                switch item.commonKey {
                case .commonKeyTitle:
                    if let value = try? await item.load(.stringValue),
                       !value.trimmingCharacters(in: .whitespaces).isEmpty {
                        title = value
                    }
                case .commonKeyArtist:
                    artist = (try? await item.load(.stringValue)) ?? ""
                case .commonKeyAlbumName:
                    album = (try? await item.load(.stringValue)) ?? ""
                case .commonKeyArtwork:
                    if let data = try? await item.load(.dataValue),
                       !data.isEmpty {
                        let name = "\(id)-artwork.jpg"
                        if (try? data.write(
                            to: directory.appendingPathComponent(name),
                            options: [.atomic])) != nil {
                            artworkName = "localfile:" + name
                        }
                    }
                default:
                    break
                }
            }
        }
        var seconds = 0
        if let duration = try? await asset.load(.duration),
           duration.seconds.isFinite, duration.seconds > 0 {
            seconds = Int(duration.seconds.rounded())
        }
        return Track(
            videoId: "local:" + id,
            title: title,
            artist: artist,
            album: album,
            durationText: seconds > 0 ? Track.formatTime(Double(seconds)) : "",
            durationSeconds: seconds,
            thumbnailURLString: artworkName,
            localFileName: fileName)
    }

    /// Deletes an imported track's audio and
    /// jacket files.
    static func removeFiles(for track: Track) {
        if let fileURL = track.localFileURL {
            try? FileManager.default.removeItem(at: fileURL)
        }
        if track.thumbnailURLString.hasPrefix("localfile:"),
           let artworkURL = track.thumbnailURL {
            try? FileManager.default.removeItem(at: artworkURL)
        }
    }
}

/// Local tracks attached to an existing album
/// page. The album is matched by its browse id
/// when it has one, and otherwise by title and
/// artist, so the same album opened from search,
/// the library or an artist page keeps its
/// attached tracks.
struct AlbumLocalTrackLink: Codable, Equatable {
    var albumId: String
    var albumTitle: String
    var albumArtist: String
    var trackIds: [String]
}

final class LibraryStore: ObservableObject {
    @Published var history: [Track] = []
    @Published var favorites: [Track] = []
    /// Songs pinned to the top of the library
    /// (Apple Music's pin, from the player menu).
    @Published var pinnedTracks: [Track] = []
    @Published var favoriteArtists: [FavoriteArtist] = []
    @Published var favoriteAlbums: [ReleaseItem] = []
    @Published var userPlaylists: [UserPlaylist] = []
    /// Tracks added from audio files on the
    /// device, newest first.
    @Published var localTracks: [Track] = []
    /// Which local tracks belong to which
    /// existing album page, in the order they
    /// were added to that album.
    @Published var albumLocalTrackLinks: [AlbumLocalTrackLink] = []
    /// The listening log for Replay. Not @Published:
    /// it grows while music plays and no view needs
    /// to tick along with it.
    var playLog: [PlayRecord] = []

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
        // Optional so library files written before
        // the Replay listening log existed decode.
        var playLog: [PlayRecord]?
        // Optional so library files written before
        // pinned songs existed decode.
        var pinnedTracks: [Track]?
        // Optional so library files written before
        // local tracks existed decode.
        var localTracks: [Track]?
        // Optional so library files written before
        // local tracks could join an album decode.
        var albumLocalTrackLinks: [AlbumLocalTrackLink]?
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
        playLog = decoded.playLog ?? []
        pinnedTracks = decoded.pinnedTracks ?? []
        localTracks = decoded.localTracks ?? []
        albumLocalTrackLinks = decoded.albumLocalTrackLinks ?? []
    }

    func save() {
        let file = LibraryFile(history: history, favorites: favorites, favoriteArtists: favoriteArtists, favoriteAlbums: favoriteAlbums, userPlaylists: userPlaylists, playLog: playLog, pinnedTracks: pinnedTracks, localTracks: localTracks,
                              albumLocalTrackLinks: albumLocalTrackLinks)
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
        playLog.append(PlayRecord(
            videoId: track.videoId,
            title: track.title,
            artist: track.displayArtist.isEmpty ? track.artist : track.displayArtist,
            album: track.displayAlbum,
            thumbnailURLString: track.thumbnailURLString,
            date: Date(),
            seconds: 0
        ))
        // A year of heavy listening stays well under
        // this; the cap only guards the file size.
        if playLog.count > 20000 { playLog = Array(playLog.suffix(20000)) }
        save()
    }

    /// Adds actually-heard seconds to the most
    /// recent log entry for a track (the player
    /// flushes these in small batches).
    func addListenedSeconds(_ seconds: Double, forVideoId videoId: String) {
        guard seconds > 0,
              let index = playLog.lastIndex(where: { $0.videoId == videoId }) else { return }
        playLog[index].seconds += seconds
        save()
    }

    /// Aggregates the listening log for one period
    /// (a month or a year) for the Replay page. A
    /// record counts as one play once 30 seconds of
    /// it were actually heard; listening time sums
    /// every second regardless.
    func replayStats(from start: Date, to end: Date) -> ReplayStats {
        let records = playLog.filter { $0.date >= start && $0.date < end }
        var stats = ReplayStats()
        stats.totalSeconds = records.reduce(0) { $0 + $1.seconds }
        let plays = records.filter { $0.seconds >= 30 }
        stats.totalPlays = plays.count
        stats.songCount = Set(plays.map(\.videoId)).count
        stats.artistCount = Set(plays.map(\.artist).filter { !$0.isEmpty }).count

        func entries(key: (PlayRecord) -> String,
                     title: (PlayRecord) -> String,
                     subtitle: (PlayRecord) -> String) -> [ReplayEntry] {
            var groups: [String: (record: PlayRecord, plays: Int, seconds: Double)] = [:]
            for record in plays {
                let k = key(record)
                guard !k.isEmpty else { continue }
                if var group = groups[k] {
                    group.plays += 1
                    group.seconds += record.seconds
                    group.record = record
                    groups[k] = group
                } else {
                    groups[k] = (record, 1, record.seconds)
                }
            }
            return groups.map { k, group in
                ReplayEntry(id: k, title: title(group.record), subtitle: subtitle(group.record),
                            thumbnailURLString: group.record.thumbnailURLString,
                            plays: group.plays, seconds: group.seconds, record: group.record)
            }
            .sorted { ($0.plays, $0.seconds) > ($1.plays, $1.seconds) }
        }

        stats.topSongs = Array(entries(key: { $0.videoId }, title: { $0.title },
                                       subtitle: { $0.artist }).prefix(10))
        stats.topArtists = Array(entries(key: { $0.artist }, title: { $0.artist },
                                         subtitle: { _ in "" }).prefix(10))
        stats.topAlbums = Array(entries(key: { $0.album }, title: { $0.album },
                                        subtitle: { $0.artist }).prefix(10))
        let cal = Calendar.current
        let days = Set(plays.map { cal.startOfDay(for: $0.date) }).sorted()
        stats.listeningDays = days.count
        var streak = 0, best = 0
        var prev: Date? = nil
        for day in days {
            if let prev, cal.dateComponents([.day], from: prev, to: day).day == 1 { streak += 1 } else { streak = 1 }
            best = max(best, streak); prev = day
        }
        stats.longestStreak = best
        var byDay: [Date: Double] = [:]
        for r in records {
            byDay[cal.startOfDay(for: r.date), default: 0] += r.seconds
            stats.hourSeconds[cal.component(.hour, from: r.date)] += r.seconds
        }
        if let peak = byDay.max(by: { $0.value < $1.value }) {
            stats.peakDay = peak.key; stats.peakDaySeconds = peak.value
        }
        stats.peakHour = stats.hourSeconds.enumerated().max(by: { $0.element < $1.element })?.offset ?? 0
        return stats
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

    func isPinned(_ track: Track) -> Bool {
        pinnedTracks.contains { $0.videoId == track.videoId }
    }

    func togglePinned(_ track: Track) {
        if isPinned(track) {
            pinnedTracks.removeAll { $0.videoId == track.videoId }
        } else {
            pinnedTracks.insert(track, at: 0)
            // The library shows at most nine
            // pinned songs, three across; pinning
            // a tenth lets the oldest one go.
            if pinnedTracks.count > 9 {
                pinnedTracks.removeLast(pinnedTracks.count - 9)
            }
        }
        save()
    }

    /// The player menu's ライブラリから削除: the
    /// song leaves the favourites and the pinned
    /// row at the top of the library together.
    func removeFromLibrary(_ track: Track) {
        favorites.removeAll { $0.videoId == track.videoId }
        pinnedTracks.removeAll { $0.videoId == track.videoId }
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

    func addLocalTracks(_ tracks: [Track]) {
        guard !tracks.isEmpty else { return }
        localTracks.insert(contentsOf: tracks, at: 0)
        save()
    }

    private static func normalizedAlbumKey(_ text: String) -> String {
        var value = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        for suffix in [" - single", " - ep", " (single)", " (ep)"] {
            if value.hasSuffix(suffix) {
                value = String(value.dropLast(suffix.count))
            }
        }
        return value
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private func albumLinkIndex(albumId: String,
                                albumTitle: String,
                                albumArtist: String) -> Int? {
        let titleKey = Self.normalizedAlbumKey(albumTitle)
        let artistKey = Self.normalizedAlbumKey(albumArtist)
        return albumLocalTrackLinks.firstIndex { link in
            if !albumId.isEmpty, link.albumId == albumId {
                return true
            }
            guard !titleKey.isEmpty,
                  Self.normalizedAlbumKey(link.albumTitle) == titleKey else {
                return false
            }
            let linkArtistKey = Self.normalizedAlbumKey(link.albumArtist)
            return artistKey.isEmpty || linkArtistKey.isEmpty
                || artistKey == linkArtistKey
        }
    }

    /// The local tracks attached to one album, in
    /// the order they were added to it. Tracks
    /// whose imported file has been removed are
    /// skipped.
    func localTracksForAlbum(albumId: String,
                             albumTitle: String,
                             albumArtist: String) -> [Track] {
        guard let index = albumLinkIndex(
            albumId: albumId, albumTitle: albumTitle,
            albumArtist: albumArtist) else { return [] }
        let byId = Dictionary(
            uniqueKeysWithValues: localTracks.map { ($0.videoId, $0) })
        return albumLocalTrackLinks[index].trackIds.compactMap { byId[$0] }
    }

    func isLocalTrackAttached(_ track: Track,
                              albumId: String,
                              albumTitle: String,
                              albumArtist: String) -> Bool {
        guard let index = albumLinkIndex(
            albumId: albumId, albumTitle: albumTitle,
            albumArtist: albumArtist) else { return false }
        return albumLocalTrackLinks[index].trackIds.contains(track.videoId)
    }

    /// Attaches already-imported local tracks to
    /// an album, keeping the order given and
    /// never listing the same track twice.
    func attachLocalTracks(_ tracks: [Track],
                           albumId: String,
                           albumTitle: String,
                           albumArtist: String) {
        let ids = tracks.map(\.videoId).filter { id in
            localTracks.contains { $0.videoId == id }
        }
        guard !ids.isEmpty else { return }
        if let index = albumLinkIndex(
            albumId: albumId, albumTitle: albumTitle,
            albumArtist: albumArtist) {
            if !albumId.isEmpty {
                albumLocalTrackLinks[index].albumId = albumId
            }
            if !albumTitle.isEmpty {
                albumLocalTrackLinks[index].albumTitle = albumTitle
            }
            if !albumArtist.isEmpty {
                albumLocalTrackLinks[index].albumArtist = albumArtist
            }
            for id in ids
            where !albumLocalTrackLinks[index].trackIds.contains(id) {
                albumLocalTrackLinks[index].trackIds.append(id)
            }
        } else {
            albumLocalTrackLinks.append(AlbumLocalTrackLink(
                albumId: albumId, albumTitle: albumTitle,
                albumArtist: albumArtist, trackIds: ids))
        }
        save()
    }

    func detachLocalTrack(_ track: Track,
                          albumId: String,
                          albumTitle: String,
                          albumArtist: String) {
        guard let index = albumLinkIndex(
            albumId: albumId, albumTitle: albumTitle,
            albumArtist: albumArtist) else { return }
        albumLocalTrackLinks[index].trackIds.removeAll {
            $0 == track.videoId
        }
        if albumLocalTrackLinks[index].trackIds.isEmpty {
            albumLocalTrackLinks.remove(at: index)
        }
        save()
    }

    /// Imports picked files straight onto an
    /// album: the tracks join the local list as
    /// usual and are attached to the album in
    /// the order they were picked. A track with
    /// no artist or jacket of its own takes the
    /// album's, so it sits on the page as one of
    /// the album's tracks.
    func addLocalTracksToAlbum(_ tracks: [Track],
                               albumId: String,
                               albumTitle: String,
                               albumArtist: String,
                               albumThumbnailURLString: String) {
        guard !tracks.isEmpty else { return }
        let prepared = tracks.map { track -> Track in
            var copy = track
            copy.album = albumTitle
            if copy.artist.trimmingCharacters(in: .whitespaces).isEmpty {
                copy.artist = albumArtist
            }
            if copy.thumbnailURLString.isEmpty {
                copy.thumbnailURLString = albumThumbnailURLString
            }
            return copy
        }
        localTracks.insert(contentsOf: prepared, at: 0)
        attachLocalTracks(prepared, albumId: albumId,
                          albumTitle: albumTitle,
                          albumArtist: albumArtist)
    }

    /// Removes imported tracks together with
    /// their files, and drops every other
    /// reference to them so no list keeps a
    /// track whose file is gone.
    func removeLocalTracks(at offsets: IndexSet) {
        let removed = offsets.map { localTracks[$0] }
        let removedIds = Set(removed.map(\.videoId))
        for track in removed {
            LocalTrackStore.removeFiles(for: track)
        }
        localTracks.remove(atOffsets: offsets)
        for index in albumLocalTrackLinks.indices {
            albumLocalTrackLinks[index].trackIds.removeAll {
                removedIds.contains($0)
            }
        }
        albumLocalTrackLinks.removeAll { $0.trackIds.isEmpty }
        favorites.removeAll { removedIds.contains($0.videoId) }
        history.removeAll { removedIds.contains($0.videoId) }
        pinnedTracks.removeAll { removedIds.contains($0.videoId) }
        for index in userPlaylists.indices {
            userPlaylists[index].tracks.removeAll {
                removedIds.contains($0.videoId)
            }
        }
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

    /// Everything the backup file carries from the
    /// library (data migration).
    var backupSnapshot: LibraryBackup {
        LibraryBackup(history: history, favorites: favorites,
                      favoriteArtists: favoriteArtists, favoriteAlbums: favoriteAlbums,
                      userPlaylists: userPlaylists, playLog: playLog,
                      pinnedTracks: pinnedTracks)
    }

    func applyBackup(_ backup: LibraryBackup) {
        history = backup.history
        favorites = backup.favorites
        favoriteArtists = backup.favoriteArtists
        favoriteAlbums = backup.favoriteAlbums
        userPlaylists = backup.userPlaylists
        playLog = backup.playLog
        pinnedTracks = backup.pinnedTracks ?? []
        save()
    }

}

/// Tracks one picked from search results, newest first —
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

    func applyBackup(_ newTracks: [Track]) {
        tracks = newTracks
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(tracks) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

}
