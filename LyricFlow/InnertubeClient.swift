import Foundation
import UIKit
import WebKit
import Security
import Combine

/// A resolved playable stream: the URL plus what it is (itag / mime /
/// HLS) and which client identity minted it, for preflight and logging.
struct ResolvedStream {
    let url: URL
    let clientLabel: String
    let itag: Int?
    let mimeType: String?
    let isHLS: Bool
    let loudnessDb: Double?
    /// The length of the video actually being played
    /// (videoDetails.lengthSeconds in the player
    /// response), in seconds; 0 when the response
    /// carried none. This is the ground truth for
    /// the seek bar: the track's list metadata can
    /// be missing or belong to a different version
    /// (an MV track substituted with its album audio,
    /// a Premium substitute), and AVPlayerItem can
    /// report double or half the real length for
    /// HE-AAC streams (the report: Yes! 東京, 3:40,
    /// showed -1:49 — the item length halved).
    let lengthSeconds: Double

    static func lengthSeconds(from json: [String: Any]) -> Double {
        let details = json["videoDetails"] as? [String: Any]
        if let text = details?["lengthSeconds"] as? String,
           let value = Double(text), value > 0 {
            return value
        }
        if let value = (details?["lengthSeconds"] as? NSNumber)?.doubleValue, value > 0 {
            return value
        }
        // Fall back to the chosen format's own
        // approxDurationMs, the longest offered.
        let streaming = json["streamingData"] as? [String: Any]
        var formats: [[String: Any]] = []
        if let f = streaming?["formats"] as? [[String: Any]] { formats += f }
        if let f = streaming?["adaptiveFormats"] as? [[String: Any]] { formats += f }
        let longest = formats.compactMap { format -> Double? in
            if let text = format["approxDurationMs"] as? String { return Double(text) }
            return (format["approxDurationMs"] as? NSNumber)?.doubleValue
        }.max() ?? 0
        return longest > 0 ? longest / 1000 : 0
    }

    /// YouTube's own loudness-normalisation value for the
    /// track (playerConfig.audioConfig.loudnessDb): the gain
    /// in dB that brings the track to YouTube's reference
    /// level. Feeds the Sound Check setting.
    static func loudnessDb(from json: [String: Any]) -> Double? {
        let audio = (json["playerConfig"] as? [String: Any])?["audioConfig"] as? [String: Any]
        return (audio?["loudnessDb"] as? NSNumber)?.doubleValue
    }
}

enum InnertubeError: LocalizedError {
    case badResponse(String)
    case noStream(String)
    case noLyrics(String)

    var errorDescription: String? {
        switch self {
        case .badResponse(let message): return message
        case .noStream(let message): return message
        case .noLyrics(let message): return message
        }
    }
}

final class InnertubeClient {
    static let shared = InnertubeClient()
    /// Set for one retry when HLS segments 404: pick a
    /// direct audio format instead of the manifest.
    /// Callers that run alongside playback (the
    /// next-track prefetch) pass avoidHLS per call to
    /// streamURL instead of touching this, so the
    /// playing track's retry state is never shared.
    var avoidHLS = false

    private let apiKey = "AIzaSyC9XL3ZjWddXya6X74dJoCTL-WEYFDNX30"
    private let base = "https://music.youtube.com/youtubei/v1"
    private(set) var lastStreamDiagnostic = ""

    private init() {}

    // MARK: - Low level POST

    func post(path: String, body: [String: Any]) async throws -> [String: Any] {
        guard let url = URL(string: "\(base)/\(path)?key=\(apiKey)") else {
            throw InnertubeError.badResponse("Invalid Innertube URL for path \(path)")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        YouTubeAuth.shared.apply(to: &request)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw InnertubeError.badResponse("Innertube \(path) returned HTTP \(http.statusCode)")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw InnertubeError.badResponse("Innertube \(path) returned non-JSON data")
        }
        return json
    }

    private func webRemixContext() -> [String: Any] {
        // Metadata requests run under the Japanese locale on
        // purpose: with hl=en / gl=US, YouTube Music substitutes
        // localized metadata — Japanese songs come back with
        // English-translated titles, and stylized titles lose
        // their casing (an all-caps title returns in title
        // case). Under ja/JP the catalog returns the original
        // titles as released. (Playback clients keep their own
        // profiles; only the metadata context changes.)
        return [
            "context": [
                "client": [
                    "clientName": "WEB_REMIX",
                    "clientVersion": "1.20240111.09.00",
                    "hl": "ja",
                    "gl": "JP"
                ]
            ]
        ]
    }

    // MARK: - Search

    func searchSongs(query: String) async throws -> [Track] {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQIIAWoKEAoQAxAEEAUQCg=="
        let json = try await post(path: "search", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var tracks: [Track] = []
        var seen = Set<String>()
        for renderer in renderers {
            if let track = parseSongRenderer(renderer), !seen.contains(track.videoId) {
                seen.insert(track.videoId)
                tracks.append(track)
            }
        }
        // Kanji-only Japanese queries also match mainland
        // Chinese songs whose titles share the characters
        // Drop the Chinese tracks from search results.
        return tracks.filter { !Self.looksChinese($0) }
    }

    /// The album's most popular track, for the album
    /// page's bullet marker (the request,
    ///): among the album's tracks, the one
    /// with the highest view count in a song search
    /// for the artist (the bylines carry the counts).
    /// Falls back to the title track — the track whose
    /// title appears in the album's title — when no
    /// counts come back. Nil when neither resolves.
    func popularTrackId(among tracks: [Track], albumTitle: String, artist: String) async -> String? {
        let normalizedAlbum = LyricsClient.normalizedForMatch(albumTitle)
        let titleTrack = tracks.first { track in
            let t = LyricsClient.normalizedForMatch(track.title)
            return t.count >= 2 && normalizedAlbum.contains(t)
        }
        if !artist.isEmpty {
            var body = webRemixContext()
            body["query"] = artist
            body["params"] = "EgWKAQIIAWoKEAoQAxAEEAUQCg=="
            if let json = try? await post(path: "search", body: body) {
                var renderers: [[String: Any]] = []
                collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
                let albumIds = Set(tracks.map(\.videoId))
                var albumTitles: [String: String] = [:]
                for track in tracks {
                    albumTitles[LyricsClient.normalizedForMatch(track.title)] = track.videoId
                }
                var bestId = ""
                var bestViews = 0.0
                for renderer in renderers {
                    guard let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2,
                          let bylineColumn = columns[1]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { continue }
                    let byline = runText(bylineColumn["text"] as? [String: Any])
                    guard let views = Self.parseViewCount(byline), views > bestViews else { continue }
                    var matchedId: String?
                    if let vid = findWatchVideoId(in: renderer), albumIds.contains(vid) {
                        matchedId = vid
                    } else if let titleColumn = columns[0]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] {
                        let t = LyricsClient.normalizedForMatch(Self.cleanedTitle(runText(titleColumn["text"] as? [String: Any])))
                        matchedId = albumTitles[t]
                    }
                    if let matchedId {
                        bestId = matchedId
                        bestViews = views
                    }
                }
                if !bestId.isEmpty { return bestId }
            }
        }
        return titleTrack?.videoId
    }

    /// A view count out of a byline segment:
    /// "1.2M views", "123K views", "12,345 views",
    /// "3.4万回視聴", "1.2億回視聴".
    static func parseViewCount(_ byline: String) -> Double? {
        for segment in byline.components(separatedBy: " \u{2022} ") {
            let s = segment.trimmingCharacters(in: .whitespaces)
            if s.hasSuffix("views") {
                let num = s.dropLast(5).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "")
                if num.hasSuffix("M"), let v = Double(num.dropLast()) { return v * 1_000_000 }
                if num.hasSuffix("K"), let v = Double(num.dropLast()) { return v * 1_000 }
                if num.hasSuffix("B"), let v = Double(num.dropLast()) { return v * 1_000_000_000 }
                if let v = Double(num) { return v }
            }
            if s.contains("再生回数") || s.contains("視聴回数") {
                var num = s
                    .replacingOccurrences(of: "再生回数", with: "")
                    .replacingOccurrences(of: "視聴回数", with: "")
                    .replacingOccurrences(of: ",", with: "")
                    .replacingOccurrences(of: " ", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if num.hasSuffix("回") { num = String(num.dropLast()) }
                if num.hasSuffix("億"), let v = Double(num.dropLast()) { return v * 100_000_000 }
                if num.hasSuffix("万"), let v = Double(num.dropLast()) { return v * 10_000 }
                if let v = Double(num) { return v }
            }
            if s.hasSuffix("回視聴") {
                let num = String(s.dropLast(3)).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "")
                if num.hasSuffix("億"), let v = Double(num.dropLast()) { return v * 100_000_000 }
                if num.hasSuffix("万"), let v = Double(num.dropLast()) { return v * 10_000 }
                if let v = Double(num) { return v }
            }
        }
        return nil
    }

    /// Glyphs that occur in Chinese text but never in
    /// Japanese: the simplified-only forms (plus a handful
    /// of traditional-only ones). If a track's title,
    /// artist or album carries any of them, the track is
    /// Chinese. Japanese shinjitai lookalikes (来, 写, 国,
    /// 双, 随, 触...) are deliberately NOT in the set, so
    /// Japanese tracks are never dropped by mistake.
    private static let chineseOnlyGlyphs: Set<Character> = Set(
        "爱乐这们为时现发过进对开关让说话语读听买卖红绿云风电车马龙鸟鱼华丽众从优价仅亿艺节铁银钱钟针钻贝贞负贡财责贤败购货质贱贴贵费贺贾贼赐赏赔赖赶趋跃踪镇镜镰镶长门问间闻阅队阶际陆陈险隐难欢观规视览觉订认训议讯记讲许论设访证评识诈诉词译试诗诚缠绵绸纸级纪约纯线织经练细终统给绞绥绰东变态亲远运达迟选适梦么还們麼這妳牠"
    )

    static func looksChinese(_ track: Track) -> Bool {
        (track.title + track.artist + track.album).contains { chineseOnlyGlyphs.contains($0) }
    }

    // MARK: - Browse (home / new releases)

    func browse(browseId: String) async throws -> [String: Any] {
        var body = webRemixContext()
        body["browseId"] = browseId
        return try await post(path: "browse", body: body)
    }

    func homeSongs() async throws -> [Track] {
        // FEwhat_to_watch returns no song rows for anonymous WEB_REMIX (only
        // empty item sections), so the home feed is read from FEmusic_home
        // first and falls back to the FEmusic_explore feed when that is empty.
        var tracks = try await songsFromBrowse(browseId: "FEmusic_home")
        if tracks.isEmpty {
            tracks = try await songsFromBrowse(browseId: "FEmusic_explore")
        }
        return tracks
    }

    private func songsFromBrowse(browseId: String) async throws -> [Track] {
        let json = try await browse(browseId: browseId)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var tracks: [Track] = []
        var seen = Set<String>()
        for renderer in renderers {
            if let track = parseSongRenderer(renderer), !seen.contains(track.videoId) {
                seen.insert(track.videoId)
                tracks.append(track)
            }
        }
        return tracks
    }

    func newReleases() async throws -> [ReleaseItem] {
        var items = try await releasesFromBrowse(browseId: "FEmusic_new_releases")
        if items.isEmpty {
            items = try await releasesFromBrowse(browseId: "FEmusic_new_releases_albums")
        }
        return items
    }

    private func releasesFromBrowse(browseId: String) async throws -> [ReleaseItem] {
        let json = try await browse(browseId: browseId)
        var twoRow: [[String: Any]] = []
        collectRenderers(json, key: "musicTwoRowItemRenderer", into: &twoRow)
        var items: [ReleaseItem] = []
        for renderer in twoRow {
            if let item = parseTwoRowItem(renderer) {
                items.append(item)
            }
        }
        if items.isEmpty {
            // Fall back to responsive list items presented as releases.
            var renderers: [[String: Any]] = []
            collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
            for renderer in renderers {
                if let track = parseSongRenderer(renderer) {
                    items.append(ReleaseItem(browseId: "", title: track.title, subtitle: track.artist, thumbnailURLString: track.thumbnailURLString.contains("ytimg.com") ? "" : track.thumbnailURLString))
                }
            }
        }
        return items
    }

    // MARK: - Stream URL

    private func postTo(urlString: String, body: [String: Any], userAgent: String) async throws -> [String: Any] {
        guard let url = URL(string: urlString) else {
            throw InnertubeError.badResponse("Invalid player URL")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        YouTubeAuth.shared.apply(to: &request)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw InnertubeError.badResponse("Player request returned HTTP \(http.statusCode)")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw InnertubeError.badResponse("Player request returned non-JSON data")
        }
        return json
    }


    // MARK: - Visitor data

    private var cachedVisitorData: String?

    /// The session's visitor id from the dedicated visitor_id endpoint
    /// (server-assigned, the same value the player session runs under).
    /// PO tokens are bound to it, so it must be the canonical one, not a
    /// homepage scrape the server then rotates. Cached per launch;
    /// refreshVisitorData forces a fresh one when the cached value
    /// has gone stale (the LOGIN_REQUIRED wall).
    func visitorData() async -> String? {
        if let cachedVisitorData { return cachedVisitorData }
        if let fresh = await fetchVisitorData() { return fresh }
        // Fallback: a previously stored visitor id.
        let saved = UserDefaults.standard.string(forKey: "lyricflow.visitorData")
        if let saved, !saved.isEmpty { cachedVisitorData = saved }
        return saved
    }

    /// Asks the visitor_id endpoint for a brand-new visitor id,
    /// ignoring the cache. Used by the LOGIN_REQUIRED retry: a stale
    /// visitor id is exactly what the bot wall rejects (the
    /// request).
    @discardableResult
    func refreshVisitorData() async -> String? {
        cachedVisitorData = nil
        if let fresh = await fetchVisitorData() { return fresh }
        return visitorDataFallback()
    }

    private func visitorDataFallback() -> String? {
        let saved = UserDefaults.standard.string(forKey: "lyricflow.visitorData")
        if let saved, !saved.isEmpty { cachedVisitorData = saved }
        return saved
    }

    private func fetchVisitorData() async -> String? {
        let body: [String: Any] = [
            "context": ["client": ["clientName": "WEB_REMIX", "clientVersion": "1.20240111.09.00", "hl": "en", "gl": "US"]]
        ]
        if let json = try? await post(path: "visitor_id", body: body),
           let context = json["responseContext"] as? [String: Any],
           let visitor = context["visitorData"] as? String, !visitor.isEmpty {
            cachedVisitorData = visitor
            UserDefaults.standard.set(visitor, forKey: "lyricflow.visitorData")
            return visitor
        }
        return nil
    }

    /// What kind of video a videoId is, from the
    /// player metadata (videoDetails.musicVideoType):
    /// the album audio version is MUSIC_VIDEO_TYPE_ATV,
    /// the official music video MUSIC_VIDEO_TYPE_OMV.
    /// Cached per id — the answer never changes for a
    /// given video.
    func musicVideoType(videoId: String) async -> String? {
        let key = "mvType:" + videoId
        if let saved = UserDefaults.standard.string(forKey: key) { return saved }
        var body = webRemixContext()
        body["videoId"] = videoId
        body["contentCheckOk"] = true
        body["racyCheckOk"] = true
        for attempt in 0..<2 {
            if attempt == 1 {
                // The metadata lookup can fail on its
                // own (a refused or empty player
                // response) while playback itself
                // works; an unknown type used to let
                // the MV through, so ask once more
                // under the plain web client before
                // giving up on the answer.
                body["context"] = ["client": [
                    "clientName": "WEB",
                    "clientVersion": "2.20240111.09.00",
                    "hl": "ja", "gl": "JP"]]
            }
            guard let json = try? await post(path: "player", body: body),
                  let details = json["videoDetails"] as? [String: Any],
                  let type = details["musicVideoType"] as? String
            else { continue }
            UserDefaults.standard.set(type, forKey: key)
            return type
        }
        return nil
    }

    /// The id to actually fetch audio for. When the
    /// track's own video is the official music video,
    /// its audio is the MV edit — a different intro
    /// length than the album audio the synced lyrics
    /// are timed against, so the lyrics drift (the
    /// report). When an album audio
    /// (ATV) version of the same song exists, play
    /// that instead; the track on screen stays the
    /// same. A found substitution is cached; a miss
    /// is not, so a song whose audio version appears
    /// later still gets picked up.
    func playbackVideoId(for track: Track,
                         excluding excludedId: String? = nil) async -> String {
        // v3: earlier substitutions could be an
        // unconfirmed album-art candidate or an album
        // page row that was itself the MV, cached and
        // never rechecked, so those tracks played the
        // MV for good. The new key drops them all, and
        // a cached id is only trusted once its type
        // is confirmed album audio (or still unknown,
        // for a page row accepted without an answer).
        let key = "atvVersion4:" + track.videoId
        if let saved = UserDefaults.standard.string(forKey: key),
           !saved.isEmpty, saved != excludedId {
            let savedType = await musicVideoType(videoId: saved)
            if savedType == nil
                || savedType == "MUSIC_VIDEO_TYPE_ATV" {
                return saved
            }
            UserDefaults.standard.removeObject(forKey: key)
            AppLog.log("キャッシュされた差し替え先がMV音源のため破棄: \(saved) (type=\(savedType ?? "不明"))")
        }
        // Only the album audio (ATV) is known-good.
        // Every other type -- OMV, UGC and
        // OFFICIAL_SOURCE_MUSIC alike -- can carry the
        // MV edit, and the old check let anything that
        // was not exactly OMV through untouched, which
        // is how some tracks kept playing from the MV
        // (the report). A failed type lookup also used
        // to pass silently; a video-still thumbnail
        // (ytimg) is the tell then, since album audio
        // carries album art.
        let type = await musicVideoType(videoId: track.videoId)
        let looksLikeVideo = track.thumbnailURLString.contains("ytimg.com")
        if type == "MUSIC_VIDEO_TYPE_ATV", excludedId == nil {
            if track.unavailable,
               let substitute = await albumAudioVersion(
                   of: track, requireConfirmed: true,
                   excluding: excludedId) {
                UserDefaults.standard.set(substitute, forKey: key)
                AppLog.log("再生できないアルバム音源のため別のアルバム音源に差し替え: \(track.videoId) -> \(substitute)")
                return substitute
            }
            return await unavailableFallback(for: track)
        }
        // A failed type lookup used to pass on the
        // thumbnail alone, but an MV track reached
        // from search or an album row often carries
        // album art, so those kept playing the MV
        // whenever the player metadata lookup failed
        // (the report). Look for the album audio
        // anyway then; only a confirmed album version
        // is taken, so a track that really is album
        // audio is not swapped for a lookalike.
        if let substitute = await albumAudioVersion(
            of: track, requireConfirmed: type == nil && !looksLikeVideo,
            excluding: excludedId) {
            UserDefaults.standard.set(substitute, forKey: key)
            AppLog.log("MV音源のためアルバム音源に差し替え: \(track.videoId) -> \(substitute) (type=\(type ?? "不明"))")
            return substitute
        }
        AppLog.log("アルバム音源が見つからず\(type == nil ? "そのまま" : "MV音源のまま")再生: \(track.videoId) (type=\(type ?? "不明"))")
        return await unavailableFallback(for: track)
    }

    /// Drop a cached album-audio substitution that
    /// turned out unplayable, so the next attempt
    /// resolves afresh instead of retrying the same
    /// dead id from the cache.
    func forgetSubstitution(for track: Track) {
        UserDefaults.standard.removeObject(forKey: "atvVersion4:" + track.videoId)
    }

    /// Greyed-out (Premium-only) tracks cannot play
    /// from their own video without a Premium
    /// account; fall back to a matching ordinary
    /// upload. This runs only after the album-audio
    /// substitution above, which used to be skipped
    /// entirely for greyed-out tracks, so those
    /// could land on an MV upload instead.
    private func unavailableFallback(for track: Track) async -> String {
        if track.unavailable, let substitute = await premiumSubstitute(for: track) {
            return substitute
        }
        return track.videoId
    }

    /// Whether two artist names are the same artist:
    /// an exact match after normalising, or one name
    /// riding inside the other (a featuring credit,
    /// a byline fragment). The containment side must
    /// be at least three characters -- the old checks
    /// accepted any substring, and an empty candidate
    /// artist passed every containment test, so a
    /// same-titled song by somebody else could be
    /// taken for the wanted one (the report).
    private static func artistAgrees(_ a: String, _ b: String) -> Bool {
        let x = LyricsClient.normalizedForMatch(a)
        let y = LyricsClient.normalizedForMatch(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        if x == y { return true }
        guard min(x.count, y.count) >= 4 else { return false }
        return x.contains(y) || y.contains(x)
    }

    /// Words that announce a different recording of
    /// the same song -- a live take, a remix, an
    /// acoustic or karaoke version -- in a title or
    /// an album name.
    private static let variantWords = [
        "live", "ライブ盤", "ライブアルバム", "ライブ音源",
        "ライブバージョン", "remix", "リミックス",
        "acoustic", "アコースティック",
        "instrumental", "インストゥルメンタル", "インスト",
        "karaoke", "カラオケ", "cover", "カバー",
        "歌ってみた", "弾き語り", "オルゴール",
        "spedup", "nightcore"
    ]

    /// Whether `text` announces a variant recording
    /// that `original` does not: a live album's plain
    /// track title is still a live take, so the album
    /// name is checked alongside the title.
    private static func carriesVariant(_ text: String,
                                       original: String) -> Bool {
        let candidate = LyricsClient.normalizedForMatch(text)
        let wanted = LyricsClient.normalizedForMatch(original)
        return variantWords.contains {
            candidate.contains($0) && !wanted.contains($0)
        }
    }

    /// The album-audio (ATV) version of the same
    /// song, from a song search. The old matching
    /// missed real counterparts several ways: the
    /// track title often carries an MV suffix
    /// ("(Official Music Video)" and the like) that
    /// the album title does not, the stored artist
    /// can be a byline fragment, and only the first
    /// three exact matches were type-checked, so a
    /// few MVs or karaoke uploads ahead of the album
    /// version exhausted the budget.
    private func albumAudioVersion(of track: Track, requireConfirmed: Bool = false,
                                   excluding excludedId: String? = nil) async -> String? {
        let artistName = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        let cleanTitle = Self.titleWithoutVideoSuffix(track.title)
        let title = Self.baseTitleForMatch(cleanTitle, artistName: artistName)
        // Every name the stored artist might be: the
        // display name, and each byline segment, since
        // some feeds store the whole byline (or the
        // album name) in the artist slot and the one
        // name checked before rejected every real
        // counterpart.
        var artistNames = [artistName]
        artistNames += track.artist.components(separatedBy: " \u{2022} ")
        let artists = Array(Set(artistNames
            .map { LyricsClient.normalizedForMatch($0) }
            .filter { $0.count >= 2 }))
        let album = LyricsClient.normalizedForMatch(
            Self.releaseBaseTitle(track.displayAlbum))
        guard title.count >= 2 else { return nil }
        func artistMatches(_ candidate: String) -> Bool {
            if artists.isEmpty {
                // With no stored artist there is
                // nothing to agree with, and a
                // same-titled song by somebody else
                // must not pass on title alone.
                return false
            }
            return artists.contains { Self.artistAgrees(candidate, $0) }
        }
        var queries = ["\(cleanTitle) \(artistName)"]
        if artists.isEmpty { queries = [cleanTitle] }
        else { queries.append(cleanTitle) }
        // The song search does not always surface the
        // album track under title + artist (a featuring
        // credit or a stylised title can bury it), so
        // the release name gets its own queries too.
        let storedAlbum = Self.releaseBaseTitle(track.displayAlbum)
        if !storedAlbum.isEmpty {
            queries.append("\(storedAlbum) \(artistName)")
            queries.append("\(cleanTitle) \(storedAlbum)")
        }
        var dedupedQueries: [String] = []
        for query in queries where !dedupedQueries.contains(query) {
            dedupedQueries.append(query)
        }
        queries = dedupedQueries
        var seen = Set<String>()
        // Confirmed album-audio candidates, ranked
        // after the search instead of taking the
        // first: the same title by the same artist
        // can sit on several releases -- the single,
        // the album, a live album, a re-recording --
        // and search order alone picked a different
        // recording (the report).
        var confirmed: [(candidate: Track, order: Int)] = []
        var order = 0
        var checked = 0
        for query in queries {
            guard let candidates = try? await searchSongs(query: query) else { continue }
            // Album-art rows first: they are the album
            // versions, while video-still rows are MVs.
            // This comparator used to run backwards --
            // video rows first -- so a run of MV and
            // karaoke uploads ahead of the album version
            // exhausted the type-check budget before the
            // album row was ever reached, and the track
            // stayed on the MV (the report).
            // Rank before the type-check budget is
            // spent: the track's own album first, then
            // album-art rows (video-still rows are MVs),
            // then an exact title, then length.
            func preRank(_ candidate: Track) -> (Int, Int, Int, Int) {
                let candidateAlbum = LyricsClient.normalizedForMatch(
                    Self.releaseBaseTitle(candidate.displayAlbum))
                let albumRank = !album.isEmpty
                    && candidateAlbum == album ? 0 : 1
                let artRank = candidate.thumbnailURLString
                    .contains("ytimg.com") ? 1 : 0
                let titleRank = Self.baseTitleForMatch(
                    Self.titleWithoutVideoSuffix(candidate.title),
                    artistName: candidate.displayArtist) == title ? 0 : 1
                let lengthRank = track.durationSeconds > 0
                    && candidate.durationSeconds > 0
                    ? abs(candidate.durationSeconds - track.durationSeconds)
                    : Int.max
                return (albumRank, artRank, titleRank, lengthRank)
            }
            let ordered = candidates.sorted { preRank($0) < preRank($1) }
            for candidate in ordered {
                guard candidate.videoId != track.videoId,
                      candidate.videoId != excludedId,
                      !seen.contains(candidate.videoId) else { continue }
                seen.insert(candidate.videoId)
                let candidateTitle = Self.baseTitleForMatch(
                    Self.titleWithoutVideoSuffix(candidate.title),
                    artistName: candidate.displayArtist)
                // Exact base title, or one title riding
                // inside the other with only a short
                // tail between them (a subtitle the MV
                // title carries and the album title
                // drops, or the reverse). The candidate
                // still has to confirm as album audio
                // below, so this cannot admit an MV.
                let exactTitle = candidateTitle == title
                let lengthsAgree = track.durationSeconds > 0
                    && candidate.durationSeconds > 0
                    && abs(candidate.durationSeconds
                           - track.durationSeconds) <= 12
                let titleAgrees = exactTitle
                    || (lengthsAgree
                        && min(candidateTitle.count, title.count) >= 4
                        && abs(candidateTitle.count - title.count) <= 8
                        && (candidateTitle.contains(title)
                            || title.contains(candidateTitle)))
                guard titleAgrees else { continue }
                let candidateName = candidate.displayArtist.isEmpty ? candidate.artist : candidate.displayArtist
                // The artist must agree, unless the
                // candidate sits on the very album this
                // track names -- then the album is the
                // agreement, for tracks whose stored
                // artist is a fragment that matches
                // nothing.
                let candidateAlbum = LyricsClient.normalizedForMatch(
                    Self.releaseBaseTitle(candidate.displayAlbum))
                // The album-name rescue also needs
                // the exact title and a matching
                // length: a same-titled song on a
                // same-named album by another artist
                // is a different song.
                guard artistMatches(candidateName)
                    || (!album.isEmpty && candidateAlbum == album
                        && exactTitle && lengthsAgree)
                else { continue }
                // A live / remix / acoustic take of the
                // same title is a different recording,
                // even with a plain track title on a
                // live album.
                guard !Self.carriesVariant(
                    candidate.title + " " + candidate.displayAlbum,
                    original: track.title + " " + track.displayAlbum)
                else { continue }
                checked += 1
                if checked > 40 { break }
                order += 1
                let type = await musicVideoType(videoId: candidate.videoId)
                if type == "MUSIC_VIDEO_TYPE_ATV" {
                    confirmed.append((candidate, order))
                }
                // An unconfirmed candidate is never
                // taken on album art alone any more: a
                // song-search row for the MV itself
                // carries album art too, and that
                // fallback was cached as the
                // substitution, so the MV kept playing.
            }
            if checked > 40 { break }
        }
        // Rank the confirmed candidates: the track's
        // own album first, then a title that matches
        // whole (not only after stripping a featuring
        // tail), then the length closest to the
        // track's, then search order.
        func rank(_ entry: (candidate: Track, order: Int))
            -> (Int, Int, Int, Int) {
            let candidate = entry.candidate
            let candidateAlbum = LyricsClient.normalizedForMatch(
                Self.releaseBaseTitle(candidate.displayAlbum))
            let albumRank = !album.isEmpty && candidateAlbum == album ? 0 : 1
            let titleRank = LyricsClient.normalizedForMatch(
                Self.titleWithoutVideoSuffix(candidate.title))
                == LyricsClient.normalizedForMatch(cleanTitle) ? 0 : 1
            let lengthRank = track.durationSeconds > 0
                && candidate.durationSeconds > 0
                ? abs(candidate.durationSeconds - track.durationSeconds)
                : Int.max
            return (albumRank, titleRank, lengthRank, entry.order)
        }
        let bestConfirmed = confirmed.min { rank($0) < rank($1) }
        if let bestConfirmed, rank(bestConfirmed).0 == 0 || album.isEmpty {
            return bestConfirmed.candidate.videoId
        }
        // The song search does not index every album
        // track as a song, so a counterpart can exist
        // and still never appear above (Brand New's
        // album audio was missed this way). The album
        // page itself always lists its tracks, and
        // those rows are the album audio by
        // construction, so pull the matching track
        // out of the page before giving up.
        if let pageVersion = await albumPageAudioVersion(
            of: track, cleanTitle: cleanTitle, title: title,
            artistName: artistName, artistMatches: artistMatches,
            excluding: excludedId) {
            return pageVersion
        }
        // A confirmed album version on another
        // release still beats the MV when the track's
        // own album page gave nothing.
        if let bestConfirmed {
            return bestConfirmed.candidate.videoId
        }
        // Nothing confirmed: play the track as it is
        // rather than guess at an unconfirmed row,
        // which could be the MV itself. The miss is
        // not cached, so the next play tries again.
        _ = requireConfirmed
        return nil
    }

    /// The album-audio version pulled from the
    /// track's own album (or single) page: search
    /// the release by the stored album name, then
    /// by the song title, fetch the page, and take
    /// the row with the same base title. Page rows
    /// are album audio even when the song search
    /// never surfaces them.
    private func albumPageAudioVersion(
        of track: Track, cleanTitle: String, title: String,
        artistName: String,
        artistMatches: (String) -> Bool,
        excluding excludedId: String? = nil
    ) async -> String? {
        var names: [String] = []
        let storedAlbum = Self.releaseBaseTitle(track.displayAlbum)
        if !storedAlbum.isEmpty { names.append(storedAlbum) }
        if !names.contains(cleanTitle) { names.append(cleanTitle) }
        var seenPages = Set<String>()
        for name in names {
            let query = artistName.isEmpty ? name : "\(name) \(artistName)"
            guard let candidates = try? await searchAlbums(query: query)
            else { continue }
            let nameNorm = LyricsClient.normalizedForMatch(
                Self.releaseBaseTitle(name))
            for candidate in candidates.prefix(8) {
                guard LyricsClient.normalizedForMatch(
                        Self.releaseBaseTitle(candidate.title)) == nameNorm,
                      seenPages.insert(candidate.browseId).inserted
                else { continue }
                let bylineArtist = Self.parseAlbumByline(candidate.subtitle).artist
                guard bylineArtist.isEmpty || artistMatches(bylineArtist)
                else { continue }
                guard let page = try? await fetchAlbumPage(candidate),
                      page.artist.isEmpty || artistMatches(page.artist)
                else { continue }
                // With no artist agreement anywhere
                // on the page, only the track's own
                // stored album name may vouch for it,
                // and the row length must match below:
                // a same-named release by another
                // artist carries a different song.
                let artistConfirmed =
                    (!bylineArtist.isEmpty && artistMatches(bylineArtist))
                    || (!page.artist.isEmpty && artistMatches(page.artist))
                let ownAlbumName = !storedAlbum.isEmpty
                    && name == storedAlbum
                guard artistConfirmed || ownAlbumName else { continue }
                let matches = page.tracks.filter { row in
                    guard row.videoId != track.videoId,
                          row.videoId != excludedId,
                          Self.baseTitleForMatch(
                            Self.titleWithoutVideoSuffix(row.title),
                            artistName: row.displayArtist) == title
                    else { return false }
                    // A same-titled instrumental, karaoke
                    // or live take -- or a plain title
                    // sitting on a live album -- is a
                    // different recording; skip it unless
                    // the track itself is that version.
                    if !artistConfirmed {
                        guard track.durationSeconds > 0,
                              row.durationSeconds > 0,
                              abs(row.durationSeconds
                                  - track.durationSeconds) <= 12
                        else { return false }
                    }
                    return !Self.carriesVariant(
                        row.title + " " + candidate.title,
                        original: track.title + " " + track.displayAlbum)
                }
                // Prefer a playable row, then the length
                // closest to the track's own.
                let ranked = matches.sorted {
                    if $0.unavailable != $1.unavailable {
                        return !$0.unavailable
                    }
                    let a = track.durationSeconds > 0 && $0.durationSeconds > 0
                        ? abs($0.durationSeconds - track.durationSeconds) : Int.max
                    let b = track.durationSeconds > 0 && $1.durationSeconds > 0
                        ? abs($1.durationSeconds - track.durationSeconds) : Int.max
                    return a < b
                }
                // A page row is not automatically album
                // audio: a release whose only catalog
                // entry is the MV lists that MV as its
                // track, and taking the row unchecked
                // cached the MV as its own substitute.
                // Confirm the type, and keep looking at
                // the other releases when a row turns
                // out to be a video. An unknown type is
                // accepted from a page row only, since
                // the row sits on the release itself.
                for row in ranked {
                    let rowType = await musicVideoType(videoId: row.videoId)
                    if rowType == nil
                        || rowType == "MUSIC_VIDEO_TYPE_ATV" {
                        return row.videoId
                    }
                }
            }
        }
        return nil
    }

    /// A title reduced to the song itself for
    /// matching the MV against its album version:
    /// featuring tails and an artist name riding on
    /// either end ("Artist - Title" uploads, album
    /// rows carrying "(feat. X)" the MV title lacks)
    /// are not part of the song's name, and keeping
    /// them made exact-title matching miss real
    /// counterparts.
    private static func baseTitleForMatch(_ raw: String, artistName: String) -> String {
        var title = raw.trimmingCharacters(in: .whitespaces)
        let artist = artistName.trimmingCharacters(in: .whitespaces)
        if !artist.isEmpty {
            for separator in [" - ", " – ", " — ", " / "] {
                if title.lowercased().hasPrefix((artist + separator).lowercased()) {
                    title = String(title.dropFirst(artist.count + separator.count))
                } else if title.lowercased().hasSuffix((separator + artist).lowercased()) {
                    title = String(title.dropLast(artist.count + separator.count))
                }
            }
        }
        for _ in 0..<2 {
            var stripped = false
            for open in ["(", "（", "[", "【"] {
                guard let range = title.range(of: open, options: .backwards)
                else { continue }
                let tail = title[range.lowerBound...].lowercased()
                if tail.contains("feat") || tail.contains("ft.")
                    || tail.contains("with ") {
                    title = String(title[..<range.lowerBound])
                        .trimmingCharacters(in: .whitespaces)
                    stripped = true
                    break
                }
            }
            if !stripped { break }
        }
        // A trailing "feat. X" without brackets.
        if let range = title.range(
            of: " feat", options: [.caseInsensitive, .backwards]) {
            title = String(title[..<range.lowerBound])
                .trimmingCharacters(in: .whitespaces)
        }
        let normalized = LyricsClient.normalizedForMatch(title)
        return normalized.isEmpty
            ? LyricsClient.normalizedForMatch(raw) : normalized
    }

    /// A track title with video-announcing suffixes
    /// removed, so an MV title can match the album
    /// title: bracketed tails naming a music video,
    /// and a trailing "- Official Video" style tail.
    static func titleWithoutVideoSuffix(_ raw: String) -> String {
        var title = raw.trimmingCharacters(in: .whitespaces)
        let markers = ["official music video", "official video",
                       "music video", "ミュージックビデオ",
                       "official mv", "mv"]
        for _ in 0..<2 {
            let lower = title.lowercased()
            var stripped = false
            for open in ["(", "（", "[", "【"] {
                guard let range = title.range(of: open, options: .backwards) else { continue }
                let tail = String(lower[range.lowerBound...])
                if markers.contains(where: { tail.contains($0) }) {
                    title = String(title[..<range.lowerBound])
                        .trimmingCharacters(in: .whitespaces)
                    stripped = true
                    break
                }
            }
            if stripped { continue }
            if let range = title.range(of: " - ", options: .backwards) {
                let tail = String(lower[range.upperBound...])
                if markers.contains(where: { tail.contains($0) }) {
                    title = String(title[..<range.lowerBound])
                        .trimmingCharacters(in: .whitespaces)
                    continue
                }
            }
            break
        }
        return title.isEmpty ? raw : title
    }

    /// A playable stand-in for a greyed-out track:
    /// a YouTube video search for title + artist,
    /// keeping uploads whose title carries both, whose
    /// length matches the album track, and which do
    /// not announce themselves as covers. The closest
    /// duration wins; the official channel beats
    /// everything. Cached; a miss is not.
    func premiumSubstitute(for track: Track) async -> String? {
        // v3 for the same reason as atvVersion3: a
        // cached stand-in could be the MV itself.
        let key = "altVersion4:" + track.videoId
        if let saved = UserDefaults.standard.string(forKey: key), !saved.isEmpty {
            let savedType = await musicVideoType(videoId: saved)
            if savedType == nil
                || savedType == "MUSIC_VIDEO_TYPE_ATV" {
                return saved
            }
            UserDefaults.standard.removeObject(forKey: key)
        }
        let artistName = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        let titleNorm = LyricsClient.normalizedForMatch(track.title)
        let artistNorm = LyricsClient.normalizedForMatch(artistName)
        guard titleNorm.count >= 2, artistNorm.count >= 2 else { return nil }
        var body = webRemixContext()
        body["query"] = "\(track.title) \(artistName)"
        body["params"] = "EgWKAQIQAWoKEAoQAxAEEAUQCg==" // videos
        guard let json = try? await post(path: "search", body: body) else { return nil }
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        let coverWords = ["カバー", "cover", "弾いてみた", "弾き語り",
                          "歌ってみた", "コピバン", "練習", "オルゴール"]
        var scored: [(videoId: String, score: Int)] = []
        for renderer in renderers {
            guard let videoId = (renderer["playlistItemData"] as? [String: Any])?["videoId"] as? String,
                  videoId != track.videoId,
                  let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2
            else { continue }
            func columnText(_ index: Int) -> String {
                guard let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any]
                else { return "" }
                return runText(column["text"] as? [String: Any])
            }
            let videoTitle = columnText(0)
            let byline = columnText(1)
            let lowered = videoTitle.lowercased()
            if coverWords.contains(where: { lowered.contains($0) }) { continue }
            // A live / remix / acoustic upload of the
            // same title is a different recording.
            if Self.carriesVariant(videoTitle, original: track.title) {
                continue
            }
            let videoTitleNorm = LyricsClient.normalizedForMatch(videoTitle)
            guard videoTitleNorm.contains(titleNorm) else { continue }
            let channel = byline.components(separatedBy: " \u{2022} ").first ?? ""
            let artistInTitle = artistNorm.count >= 3
                && videoTitleNorm.contains(artistNorm)
            let officialChannel = Self.artistAgrees(channel, artistName)
            let exactBaseTitle = Self.baseTitleForMatch(
                Self.titleWithoutVideoSuffix(videoTitle),
                artistName: artistName)
                == Self.baseTitleForMatch(track.title, artistName: artistName)
            // A title merely containing the song
            // name plus the artist name can be a
            // medley or another song; only the
            // exact title, or the artist's own
            // channel, vouches for the upload.
            guard exactBaseTitle || officialChannel else { continue }
            _ = artistInTitle
            let durationText = byline.components(separatedBy: " \u{2022} ").last ?? ""
            let duration = Track.parseDuration(durationText)
            var score = officialChannel ? 1000 : 0
            // A title that is the song itself (plus an
            // MV suffix) beats one that merely contains
            // the song's name.
            if exactBaseTitle {
                score += 200
            }
            if track.durationSeconds > 0 {
                guard duration > 0, abs(duration - track.durationSeconds) <= 15 else { continue }
                score += 100 - abs(duration - track.durationSeconds)
            }
            scored.append((videoId, score))
        }
        // A video search surfaces the MV first, so
        // score alone handed back the MV edit. Check
        // the leading candidates and take confirmed
        // album audio ahead of any video; a video is
        // only the last resort for a track that
        // cannot play from its own id at all.
        let ranked = scored.sorted { $0.score > $1.score }
        var best = ranked.first
        for entry in ranked.prefix(8) {
            if await musicVideoType(videoId: entry.videoId)
                == "MUSIC_VIDEO_TYPE_ATV" {
                best = entry
                break
            }
        }
        guard let best else { return nil }
        UserDefaults.standard.set(best.videoId, forKey: key)
        AppLog.log("Premium限定のため別音源に差し替え: \(track.videoId) -> \(best.videoId)")
        return best.videoId
    }

    func streamURL(videoId: String, avoidHLS: Bool? = nil, skipVisionOS: Bool = false, excludingClientLabel: String? = nil) async throws -> ResolvedStream {
        // First try: the visionOS client (the identity NewPipe uses and
        // BitChord's resolver puts first). It used to serve direct URLs
        // with no PO token and no range cap, but the 2026-12-24 device
        // log shows it now answering 403 past exactly 1 MiB on nearly
        // every track -- the same cap the PO-token comment below
        // describes for tokenless URLs. So a visionOS stream is probed
        // past the cap before it is handed out; a capped one falls
        // through to the PO-token clients instead of stranding
        // playback, and is kept only as a last resort. Callers whose
        // download already hit the cap pass skipVisionOS to go
        // straight to the token clients.
        var attemptLog: [String] = []
        var cappedVisionStream: ResolvedStream?
        if !skipVisionOS, excludingClientLabel != "VISIONOS" {
            if let vision = await usableVisionStream(videoId: videoId, avoidHLS: avoidHLS) {
                if !vision.capped {
                    lastStreamDiagnostic = "visionOS client (no token needed)"
                    return vision.stream
                }
                cappedVisionStream = vision.stream
                let note = "visionOS: 403 past 1 MiB (range cap), falling through to PO-token clients"
                attemptLog.append(note)
                AppLog.log(note)
            } else {
                attemptLog.append(lastVisionOSNote)
                AppLog.log(lastVisionOSNote)
                // A stale visitor id is what the LOGIN_REQUIRED wall
                // usually rejects: fetch a fresh one and retry
                // visionOS once before falling through to the other
                // clients.
                if lastVisionOSNote.contains("LOGIN_REQUIRED") {
                    await refreshVisitorData()
                    if let retry = await usableVisionStream(videoId: videoId, avoidHLS: avoidHLS) {
                        if !retry.capped {
                            lastStreamDiagnostic = "visionOS client after visitorData refresh"
                            return retry.stream
                        }
                        cappedVisionStream = retry.stream
                        let note = "visionOS retry (fresh visitorData): 403 past 1 MiB (range cap)"
                        attemptLog.append(note)
                        AppLog.log(note)
                    } else {
                        let retryNote = "visionOS retry (fresh visitorData): " + lastVisionOSNote
                        attemptLog.append(retryNote)
                        AppLog.log(retryNote)
                    }
                }
            }
        }

        struct Attempt {
            let label: String
            let urlString: String
            let userAgent: String
            let client: [String: Any]
        }
        let attempts: [Attempt] = [
            Attempt(
                label: "TVHTML5_SIMPLY_EMBEDDED_PLAYER",
                urlString: "\(base)/player?key=\(apiKey)",
                userAgent: Self.tvUserAgent,
                client: ["clientName": "TVHTML5_SIMPLY_EMBEDDED_PLAYER", "clientVersion": "2.0", "hl": "en", "gl": "US"]
            ),
            Attempt(
                label: "TVHTML5",
                urlString: "\(base)/player?key=\(apiKey)",
                userAgent: Self.tvUserAgent,
                client: ["clientName": "TVHTML5", "clientVersion": "7.20250205.16.00", "hl": "en", "gl": "US"]
            ),
            Attempt(
                label: "MWEB",
                urlString: "\(base)/player?key=\(apiKey)",
                userAgent: Self.mwebUserAgent,
                client: ["clientName": "MWEB", "clientVersion": "2.20250213.05.00", "hl": "en", "gl": "US"]
            ),
            Attempt(
                label: "IOS",
                urlString: "https://www.youtube.com/youtubei/v1/player?key=AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8",
                userAgent: "com.google.ios.youtube/21.26.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)",
                client: ["clientName": "IOS", "clientVersion": "21.26.4", "deviceModel": "iPhone16,2", "osVersion": "18.3.2.22D82", "hl": "en", "gl": "US"]
            ),
            Attempt(
                label: "ANDROID_MUSIC",
                urlString: "\(base)/player?key=\(apiKey)",
                userAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                client: ["clientName": "ANDROID_MUSIC", "clientVersion": "7.27.52", "androidSdkVersion": 30, "hl": "en", "gl": "US"]
            ),
            Attempt(
                label: "ANDROID",
                urlString: "\(base)/player?key=\(apiKey)",
                userAgent: "com.google.android.youtube/21.26.364 (Linux; U; Android 15; en_US; Pixel 9 Pro; Build/AP4A.250205.002; Cronet/132.0.6834.79) gzip",
                client: ["clientName": "ANDROID", "clientVersion": "21.26.364", "androidSdkVersion": 35, "hl": "en", "gl": "US"]
            ),

        ]
        // PO token session: without it googlevideo serves only about the
        // first megabyte of a file and then answers 403 (measured on device
        // and from the workstation).
        var visitor = await visitorData()
        var sessionToken: String?
        var videoToken: String?
        var poDiagnostic = "PO token not attempted (no visitor data)"
        // Two passes over the token clients. A minted URL can still
        // be capped at 1 MiB when the session behind it has gone
        // stale, and every client then hands back a URL that dies
        // mid-download; the second pass drops the PO session and
        // the visitor id and mints both afresh, which is the state
        // a fresh launch starts from, so recovery needs no restart.
        for pass in 0...1 {
        sessionToken = nil
        videoToken = nil
        if let visitor {
            if let tokens = await PoTokenService.shared.tokens(videoId: videoId, visitorData: visitor) {
                sessionToken = tokens.session
                videoToken = tokens.video
                poDiagnostic = "PO tokens minted"
            } else {
                poDiagnostic = await PoTokenService.shared.lastDiagnostic
                AppLog.log("PO token: \(poDiagnostic)")
            }
        }
        // With a token, ANDROID goes first: on device the IOS client's URL
        // still answered 403 with tokens attached (v0.10), while the
        // android/web family is the combination measured working in the
        // field. Without a token the historical order is kept.
        let usableAttempts = attempts.filter { $0.label != excludingClientLabel }
        let orderedAttempts: [Attempt]
        if sessionToken != nil {
            orderedAttempts = usableAttempts.filter { $0.label == "ANDROID" } + usableAttempts.filter { $0.label != "ANDROID" }
        } else {
            orderedAttempts = usableAttempts
        }
        var lastReason = "No client returned a streamingData section"
        for attempt in orderedAttempts {
            var client = attempt.client
            if let visitor { client["visitorData"] = visitor }
            var body: [String: Any] = [
                "context": ["client": client],
                "videoId": videoId,
                "contentCheckOk": true,
                "racyCheckOk": true
            ]
            if let sessionToken {
                // Binding differs per client (yt-dlp / BitChord behaviour):
                // the iOS client wants the video-bound token in the player
                // request too; the web/android clients want the session
                // (visitor-bound) token there and the video token on the URL.
                let requestToken = attempt.label == "IOS" ? (videoToken ?? sessionToken) : sessionToken
                body["serviceIntegrityDimensions"] = ["poToken": requestToken]
            }
            do {
                let json = try await postTo(urlString: attempt.urlString, body: body, userAgent: attempt.userAgent)
                if let picked = pickStream(from: json, avoidHLS: avoidHLS ?? self.avoidHLS) {
                    AppLog.log("\(attempt.label): playable URL obtained (token: \(sessionToken != nil ? "attached" : "none"), itag \(picked.itag.map(String.init) ?? "-"), \(picked.isHLS ? "HLS" : "direct")")
                    lastStreamDiagnostic = sessionToken != nil ? "PO tokens attached, client \(attempt.label)" : "No PO token (\(poDiagnostic))"
                    var finalURL = picked.url
                    if let videoToken, !picked.isHLS, var components = URLComponents(url: picked.url, resolvingAgainstBaseURL: false) {
                        var items = components.queryItems ?? []
                        items.append(URLQueryItem(name: "pot", value: videoToken))
                        components.queryItems = items
                        if let withToken = components.url { finalURL = withToken }
                    }
                    let stream = ResolvedStream(url: finalURL, clientLabel: attempt.label, itag: picked.itag, mimeType: picked.mimeType, isHLS: picked.isHLS, loudnessDb: ResolvedStream.loudnessDb(from: json), lengthSeconds: ResolvedStream.lengthSeconds(from: json))
                    // A playable URL is not proof the whole file is
                    // served: probe past the 1 MiB cap exactly as
                    // the visionOS stream is probed, and move on to
                    // the next client when this one is capped
                    // instead of handing playback a URL that dies
                    // mid-download.
                    if await Self.isRangeCapped(stream) {
                        let entry = "\(attempt.label): 403 past 1 MiB (range cap), trying the next client"
                        attemptLog.append(entry)
                        AppLog.log(entry)
                        if cappedVisionStream == nil { cappedVisionStream = stream }
                        continue
                    }
                    return stream
                }
                if let status = (json["playabilityStatus"] as? [String: Any])?["status"] as? String {
                    let reason = (json["playabilityStatus"] as? [String: Any])?["reason"] as? String ?? ""
                    let entry = "\(attempt.label): playability \(status) \(reason)"
                    attemptLog.append(entry)
                    AppLog.log(entry)
                } else {
                    let entry = "\(attempt.label): no direct audio/mp4 URL - \(responseShapeNote(json))"
                    attemptLog.append(entry)
                    AppLog.log(entry)
                }
            } catch {
                let entry = "\(attempt.label): \(error.localizedDescription)"
                attemptLog.append(entry)
                AppLog.log(entry)
            }
        }
        if pass == 0 {
            AppLog.log("全クライアントで取得できないためPOセッションとvisitorを新規に取り直して再試行")
            await PoTokenService.shared.invalidate()
            visitor = await refreshVisitorData()
            continue
        }
        }
        lastStreamDiagnostic = attemptLog.joined(separator: " | ")
        // Every token client failed too: the capped visionOS stream
        // is still better than nothing (AVPlayer may get further
        // than the download did), so hand it back rather than
        // failing outright.
        if let cappedVisionStream {
            AppLog.log("PO-token clients all failed; returning capped stream as a last resort")
            return cappedVisionStream
        }
        throw InnertubeError.noStream(lastStreamDiagnostic)
    }

    /// A visionOS stream plus whether googlevideo caps it at 1 MiB:
    /// a 2-byte range probe just past the cap. 403 means capped;
    /// 206/200 means the whole file is served, and 416 just means
    /// the file is shorter than the probe offset. A probe that
    /// cannot run at all does not block the stream.
    private func usableVisionStream(videoId: String, avoidHLS: Bool?) async -> (stream: ResolvedStream, capped: Bool)? {
        guard let stream = try? await visionOSStreamURL(videoId: videoId, avoidHLS: avoidHLS) else {
            return nil
        }
        guard !stream.isHLS else { return (stream, false) }
        var request = URLRequest(url: stream.url)
        request.setValue(Self.visionOSUserAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("bytes=1048576-1048577", forHTTPHeaderField: "Range")
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else {
            return (stream, false)
        }
        return (stream, http.statusCode == 403)
    }

    /// Whether googlevideo caps this stream at 1 MiB: a 2-byte
    /// range probe just past the cap, presenting as the client
    /// that minted the URL. 403 means capped; 206/200 means the
    /// whole file is served, and 416 just means the file is
    /// shorter than the probe offset. A probe that cannot run at
    /// all does not block the stream.
    static func isRangeCapped(_ stream: ResolvedStream) async -> Bool {
        guard !stream.isHLS else { return false }
        var request = URLRequest(url: stream.url)
        request.setValue(mediaUserAgent(forClientLabel: stream.clientLabel), forHTTPHeaderField: "User-Agent")
        request.setValue("bytes=1048576-1048577", forHTTPHeaderField: "Range")
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else {
            return false
        }
        return http.statusCode == 403
    }

    static let visionOSUserAgent = "com.google.visionos.youtube/1.02(RealityDevice14,1; U; CPU visionOS 25_6_0 like Mac OS X; US)"
    static let iosUserAgent = "com.google.ios.youtube/21.26.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)"
    static let androidUserAgent = "com.google.android.youtube/21.26.364 (Linux; U; Android 15; en_US; Pixel 9 Pro; Build/AP4A.250205.002; Cronet/132.0.6834.79) gzip"
    static let tvUserAgent = "Mozilla/5.0 (PlayStation; PlayStation 5/2.26) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0 Safari/605.1.15"
    static let mwebUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    /// googlevideo bakes the client into the URL and compares it against
    /// the headers of the request that fetches the bytes, so the media
    /// download must present as the client that minted the URL.
    static func mediaUserAgent(forClientLabel label: String) -> String {
        switch label {
        case "VISIONOS": return visionOSUserAgent
        case "ANDROID", "ANDROID_MUSIC": return androidUserAgent
        case "TVHTML5", "TVHTML5_SIMPLY_EMBEDDED_PLAYER": return tvUserAgent
        case "MWEB": return mwebUserAgent
        default: return iosUserAgent
        }
    }

    private static func randomToken(length: Int, alphabet: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") -> String {
        String((0..<length).map { _ in alphabet.randomElement()! })
    }

    /// The visionOS player request, exactly as NewPipe shapes it: the
    /// googleapis endpoint with `t`/`id` query parameters, client-name
    /// headers and no API key. Returns the best direct audio/mp4 URL.
    private var lastVisionOSNote = "visionOS not tried"

    private func visionOSStreamURL(videoId: String, avoidHLS: Bool? = nil) async throws -> ResolvedStream? {
        // BitChord's resolver passes the session's visitor data with every
        // client that accepts it; without it visionOS now answers
        // LOGIN_REQUIRED ("Sign in to confirm you're not a bot").
        let visitor = await visitorData()
        let t = Self.randomToken(length: 12)
        let cpn = Self.randomToken(length: 16, alphabet: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_")
        guard let url = URL(string: "https://youtubei.googleapis.com/youtubei/v1/player?prettyPrint=false&t=\(t)&id=\(videoId)") else { return nil }
        var client: [String: Any] = [
            "clientName": "VISIONOS", "clientVersion": "1.02", "hl": "en", "gl": "US",
            "utcOffsetMinutes": 0, "clientScreen": "WATCH", "platform": "MOBILE",
            "deviceMake": "Apple", "deviceModel": "RealityDevice14,1",
            "osName": "visionOS", "osVersion": "25.6.0.23O471",
            "userAgent": Self.visionOSUserAgent
        ]
        if let visitor { client["visitorData"] = visitor }
        let body: [String: Any] = [
            "context": [
                "client": client,
                "request": ["internalExperimentFlags": [Any](), "useSsl": true] as [String: Any],
                "user": ["lockedSafetyMode": false]
            ] as [String: Any],
            "videoId": videoId,
            "cpn": cpn,
            "contentCheckOk": true,
            "racyCheckOk": true
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.visionOSUserAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("101", forHTTPHeaderField: "X-YouTube-Client-Name")
        request.setValue("1.02", forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue("2", forHTTPHeaderField: "X-Goog-Api-Format-Version")
        if let visitor { request.setValue(visitor, forHTTPHeaderField: "X-Goog-Visitor-Id") }
        YouTubeAuth.shared.apply(to: &request)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            lastVisionOSNote = "visionOS: HTTP \(http.statusCode)"
            return nil
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            lastVisionOSNote = "visionOS: non-JSON response"
            return nil
        }
        if let status = (json["playabilityStatus"] as? [String: Any])?["status"] as? String, status != "OK" {
            let reason = (json["playabilityStatus"] as? [String: Any])?["reason"] as? String ?? ""
            lastVisionOSNote = "visionOS: playability \(status) \(reason)"
            return nil
        }
        if let picked = pickStream(from: json, avoidHLS: avoidHLS) {
            lastVisionOSNote = "visionOS: OK"
            return ResolvedStream(url: picked.url, clientLabel: "VISIONOS", itag: picked.itag, mimeType: picked.mimeType, isHLS: picked.isHLS, loudnessDb: ResolvedStream.loudnessDb(from: json), lengthSeconds: ResolvedStream.lengthSeconds(from: json))
        }
        lastVisionOSNote = "visionOS: OK but no direct audio/mp4 URL - \(responseShapeNote(json))"
        return nil
    }

    /// What a player response actually offered, for the error log: how
    /// many formats carry a direct URL vs a signatureCipher, and whether
    /// the response is SABR-only.
    private func responseShapeNote(_ json: [String: Any]) -> String {
        guard let streaming = json["streamingData"] as? [String: Any] else { return "no streamingData" }
        var all: [[String: Any]] = []
        if let formats = streaming["formats"] as? [[String: Any]] { all += formats }
        if let adaptive = streaming["adaptiveFormats"] as? [[String: Any]] { all += adaptive }
        let withURL = all.filter { ($0["url"] as? String) != nil }.count
        let withCipher = all.filter { ($0["signatureCipher"] as? String) != nil || ($0["cipher"] as? String) != nil }.count
        let sabr = (streaming["serverAbrStreamingUrl"] as? String) != nil
        return "formats \(all.count) (url \(withURL), cipher \(withCipher)), SABR \(sabr ? "yes" : "no")"
    }

    /// Picks the stream to play. An HLS manifest, when offered, goes to
    /// AVPlayer first (it is the iOS-native delivery and avoids the
    /// "cannot open" failures of raw files); otherwise the highest-bitrate
    /// direct audio/mp4 format.
    private func pickStream(from json: [String: Any], avoidHLS: Bool? = nil) -> (url: URL, itag: Int?, mimeType: String?, isHLS: Bool)? {
        guard let streaming = json["streamingData"] as? [String: Any] else { return nil }
        var candidates: [[String: Any]] = []
        if let formats = streaming["formats"] as? [[String: Any]] { candidates += formats }
        if let adaptive = streaming["adaptiveFormats"] as? [[String: Any]] { candidates += adaptive }
        // AVPlayer can only play audio/mp4 (AAC) among YouTube's audio
        // formats; webm/opus entries must never be selected, they fail with
        // an "unknown error" on device. Entries that only carry
        // signatureCipher are skipped (known limitation).
        let mp4Audio = candidates.filter {
            (($0["mimeType"] as? String) ?? "").contains("audio/mp4") && ($0["url"] as? String) != nil
        }
        let quality = AppSettings.currentAudioQuality()
        let sorted = mp4Audio.sorted {
            let a140 = ($0["itag"] as? Int) == 140
            let b140 = ($1["itag"] as? Int) == 140
            if a140 != b140 { return a140 }
            return (($0["bitrate"] as? Int) ?? 0) > (($1["bitrate"] as? Int) ?? 0)
        }
        let chosen: [String: Any]?
        switch quality {
        case "low":
            chosen = sorted.first { ($0["itag"] as? Int) == 140 } ?? sorted.last
        case "standard":
            chosen = sorted.first { (($0["bitrate"] as? Int) ?? 0) <= 140_000 } ?? sorted.last
        default:
            chosen = sorted.first
        }
        if let chosen, let urlString = chosen["url"] as? String, let url = URL(string: urlString) {
            return (url, chosen["itag"] as? Int, chosen["mimeType"] as? String, false)
        }
        if !(avoidHLS ?? self.avoidHLS), let hls = streaming["hlsManifestUrl"] as? String, let url = URL(string: hls) {
            return (url, nil, "application/vnd.apple.mpegurl", true)
        }
        return nil
    }

    // MARK: - YouTube Music plain lyrics fallback

    func youTubeMusicLyrics(videoId: String) async throws -> LyricsResult {
        var nextBody = webRemixContext()
        nextBody["videoId"] = videoId
        let nextJSON = try await post(path: "next", body: nextBody)
        guard let browseId = findLyricsBrowseId(in: nextJSON) else {
            throw InnertubeError.noLyrics("YouTube Music next response had no lyrics tab")
        }
        var browseBody = webRemixContext()
        browseBody["browseId"] = browseId
        let browseJSON = try await post(path: "browse", body: browseBody)
        var shelf: [String: Any]?
        var shelves: [[String: Any]] = []
        collectRenderers(browseJSON, key: "musicDescriptionShelfRenderer", into: &shelves)
        shelf = shelves.first
        guard let description = shelf?["description"] as? [String: Any],
              let runs = description["runs"] as? [[String: Any]] else {
            throw InnertubeError.noLyrics("YouTube Music lyrics browse had no description shelf")
        }
        let text = runs.compactMap { $0["text"] as? String }.joined()
        let lines = text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if lines.isEmpty {
            throw InnertubeError.noLyrics("YouTube Music lyrics text was empty")
        }
        return LyricsResult(provider: "YouTube Music", syncedLines: nil, plainLines: lines)
    }

    private func findLyricsBrowseId(in json: [String: Any]) -> String? {
        // Walk the tree looking for a tab whose endpoint points at a lyrics browse page.
        var found: String?
        func walk(_ value: Any) {
            if found != nil { return }
            if let dict = value as? [String: Any] {
                if let tab = dict["tabRenderer"] as? [String: Any],
                   let title = tab["title"] as? String, title.lowercased() == "lyrics" || title == "歌詞",
                   let endpoint = tab["endpoint"] as? [String: Any],
                   let browseEndpoint = endpoint["browseEndpoint"] as? [String: Any],
                   let browseId = browseEndpoint["browseId"] as? String {
                    found = browseId
                    return
                }
                for child in dict.values { walk(child) }
            } else if let array = value as? [Any] {
                for child in array { walk(child) }
            }
        }
        walk(json)
        return found
    }

    // MARK: - Parsing helpers

    func collectRenderers(_ value: Any, key: String, into result: inout [[String: Any]]) {
        if let dict = value as? [String: Any] {
            if let renderer = dict[key] as? [String: Any] {
                result.append(renderer)
            }
            for child in dict.values { collectRenderers(child, key: key, into: &result) }
        } else if let array = value as? [Any] {
            for child in array { collectRenderers(child, key: key, into: &result) }
        }
    }

    private func findWatchVideoId(in value: Any) -> String? {
        var found: String?
        func walk(_ value: Any) {
            if found != nil { return }
            if let dict = value as? [String: Any] {
                if let watch = dict["watchEndpoint"] as? [String: Any],
                   let videoId = watch["videoId"] as? String {
                    found = videoId
                    return
                }
                for child in dict.values { walk(child) }
            } else if let array = value as? [Any] {
                for child in array { walk(child) }
            }
        }
        walk(value)
        return found
    }

    private func runText(_ textDict: [String: Any]?) -> String {
        guard let runs = textDict?["runs"] as? [[String: Any]] else { return "" }
        return runs.compactMap { $0["text"] as? String }.joined()
    }

    private func thumbnailString(from renderer: [String: Any]) -> String {
        guard let thumbRenderer = renderer["thumbnail"] as? [String: Any],
              let musicThumb = thumbRenderer["musicThumbnailRenderer"] as? [String: Any],
              let thumb = musicThumb["thumbnail"] as? [String: Any],
              let thumbs = thumb["thumbnails"] as? [[String: Any]],
              let last = thumbs.last,
              let url = last["url"] as? String else { return "" }
        return Self.upgradedThumbnailURL(url)
    }

    // googleusercontent thumbnail URLs end with a size suffix such as
    // "=w60-h60-l90-rj"; rewrite it to a larger size so artwork stays sharp
    // in the full-screen player.
    static func upgradedThumbnailURL(_ url: String, size: Int = 540) -> String {
        guard let eq = url.range(of: "=w", options: .backwards) else { return url }
        let tail = url[eq.lowerBound...]
        guard tail.contains("-h") else { return url }
        // The -c crop matters: without it the server
        // FITS a wide source inside the bounds and
        // returns a rectangle (540x304 for the Mrs.
        // GREEN APPLE channel image), and the artist
        // row's circular clip then showed a D-shape
        //. With -c
        // the server returns a true centre-cropped
        // square. Every caller displays the image
        // square, so the crop is safe everywhere.
        return String(url[..<eq.lowerBound]) + "=w\(size)-h\(size)-c-l90-rj"
    }

    /// The largest thumbnail URL exactly as the API gave
    /// it — for wide images (the artist banner), where
    /// the square rewrite in thumbnailString would crush
    /// a 1440-wide banner down to 540 and the hero would
    /// render blurry.
    private func wideThumbnailString(from renderer: [String: Any]) -> String {
        guard let thumbRenderer = renderer["thumbnail"] as? [String: Any],
              let musicThumb = thumbRenderer["musicThumbnailRenderer"] as? [String: Any],
              let thumb = musicThumb["thumbnail"] as? [String: Any],
              let thumbs = thumb["thumbnails"] as? [[String: Any]],
              let last = thumbs.last,
              let url = last["url"] as? String else { return "" }
        return url
    }

    // Topic-style titles arrive as "共犯 - Kyohan": a Japanese title plus an
    // ASCII transliteration. Apple Music shows only the original title, so
    // drop the ASCII suffix when the prefix contains non-ASCII characters.
    static func cleanedTitle(_ raw: String) -> String {
        guard let range = raw.range(of: " - ", options: .backwards) else { return raw }
        let prefix = String(raw[..<range.lowerBound])
        let suffix = String(raw[range.upperBound...])
        if suffix.isEmpty { return raw }
        let prefixHasNonASCII = prefix.unicodeScalars.contains { !$0.isASCII }
        let suffixIsASCII = suffix.unicodeScalars.allSatisfy { $0.isASCII }
        if prefixHasNonASCII && suffixIsASCII { return prefix }
        return raw
    }

    /// Splits an album byline ("シングル • Artist •
    /// 2026", or the same joined with ・) into the
    /// artist name and the year: the type word and
    /// the year are not part of the artist's name.
    static func parseAlbumByline(_ byline: String) -> (artist: String, year: String) {
        var parts = byline
            .components(separatedBy: " \u{2022} ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if parts.count == 1, let only = parts.first,
           ["シングル", "アルバム", "EP"].contains(where: { only.hasPrefix($0 + "・") }) {
            parts = only
                .components(separatedBy: "・")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }
        var artist = ""
        var year = ""
        for part in parts {
            let stripped = part.hasSuffix("年") ? String(part.dropLast()) : part
            if stripped.count == 4, Int(stripped) != nil {
                year = stripped
            } else if ["シングル", "アルバム", "EP", "プレイリスト"].contains(part) {
                continue
            } else if artist.isEmpty {
                artist = part
            }
        }
        return (artist, year)
    }

    /// The segments of a track byline, split on the
    /// bullet separator (or on ・ when that is how
    /// the byline is joined and a release-type word
    /// gives it away), with view counts and a leading
    /// release-type word removed, so the first
    /// segment is the artist.
    static func bylineParts(_ text: String) -> [String] {
        var parts = text
            .components(separatedBy: " \u{2022} ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.contains("views") && !$0.contains("回視聴") && !$0.contains("再生回数") && !$0.contains("視聴回数") }
        if parts.count == 1, let only = parts.first, only.contains("・") {
            let sub = only
                .components(separatedBy: "・")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty && !$0.contains("views") && !$0.contains("回視聴") && !$0.contains("再生回数") && !$0.contains("視聴回数") }
            if sub.contains(where: { ["シングル", "アルバム", "EP", "プレイリスト"].contains($0) }) {
                parts = sub
            }
        }
        while let first = parts.first, ["シングル", "アルバム", "EP", "プレイリスト"].contains(first) {
            parts.removeFirst()
        }
        return parts
    }

    func parseSongRenderer(_ renderer: [String: Any],
                           includeUnavailable: Bool = false) -> Track? {
        // Greyed-out tracks (Premium-only and the like)
        // carry no watch endpoint, only their video id
        // in playlistItemData. They used to vanish
        // entirely — an album whose tracks are mostly
        // Premium-only showed a single song (the
        // report: クリープハイプ「踊り場から
        // 愛を込めて」). Callers that list a fixed
        // tracklist opt in to keeping them, flagged.
        let greyed = (renderer["musicItemRendererDisplayPolicy"] as? String)
            == "MUSIC_ITEM_RENDERER_DISPLAY_POLICY_GREY_OUT"
        if greyed, !includeUnavailable { return nil }
        let playlistVideoId = (renderer["playlistItemData"] as? [String: Any])?["videoId"] as? String
        guard let videoId = findWatchVideoId(in: renderer) ?? playlistVideoId else { return nil }
        guard let columns = renderer["flexColumns"] as? [[String: Any]], !columns.isEmpty else { return nil }
        func columnText(_ index: Int) -> String {
            guard index < columns.count,
                  let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
            return runText(column["text"] as? [String: Any])
        }
        let title = Self.cleanedTitle(columnText(0))
        if title.isEmpty { return nil }
        let second = columnText(1)
        // Some feeds (e.g. Explore) put a view count in the second column
        // ("Artist \u{2022} 1.2M views"); never store that as the album name.
        let parts = Self.bylineParts(second)
        var artist = ""
        var album = ""
        var durationText = ""
        if let last = parts.last, last.contains(":"), Track.parseDuration(last) > 0 {
            durationText = last
            let head = Array(parts.dropLast())
            if head.count >= 2 {
                artist = head[0]
                album = head[1]
            } else if head.count == 1 {
                artist = head[0]
            }
        } else {
            if parts.count >= 1 { artist = parts[0] }
            if parts.count >= 2 { album = parts[1] }
        }
        return Track(
            videoId: videoId,
            title: title,
            artist: artist,
            album: album,
            durationText: durationText,
            durationSeconds: Track.parseDuration(durationText),
            thumbnailURLString: thumbnailString(from: renderer),
            isUnavailable: greyed ? true : nil
        )
    }

    private func parseTwoRowItem(_ renderer: [String: Any]) -> ReleaseItem? {
        let title = runText(renderer["title"] as? [String: Any])
        if title.isEmpty { return nil }
        let subtitle = runText(renderer["subtitle"] as? [String: Any])
        var browseId = ""
        if let nav = renderer["navigationEndpoint"] as? [String: Any],
           let browseEndpoint = nav["browseEndpoint"] as? [String: Any],
           let bid = browseEndpoint["browseId"] as? String {
            browseId = bid
        }
        // Mix cards navigate by watch-playlist
        // instead of browse; the playlist page
        // browses them under the VL spelling.
        if browseId.isEmpty,
           let nav = renderer["navigationEndpoint"] as? [String: Any],
           let watch = nav["watchPlaylistEndpoint"] as? [String: Any],
           let playlistId = watch["playlistId"] as? String, !playlistId.isEmpty {
            browseId = playlistId.hasPrefix("VL") ? playlistId : "VL" + playlistId
        }
        var thumbString = ""
        if let thumbRenderer = renderer["thumbnailRenderer"] as? [String: Any],
           let musicThumb = thumbRenderer["musicThumbnailRenderer"] as? [String: Any],
           let thumb = musicThumb["thumbnail"] as? [String: Any],
           let thumbs = thumb["thumbnails"] as? [[String: Any]],
           let last = thumbs.last,
           let url = last["url"] as? String {
            thumbString = Self.upgradedThumbnailURL(url)
        }
        return ReleaseItem(browseId: browseId, title: title, subtitle: subtitle, thumbnailURLString: thumbString)
    }

    // MARK: - Related tracks (automix)

    /// YouTube Music's automix for a track: the watch-next
    /// playlist of similar songs (same artist / genre neighbourhood).
    func relatedTracks(videoId: String) async throws -> [Track] {
        var body = webRemixContext()
        body["videoId"] = videoId
        let json = try await post(path: "next", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "playlistPanelVideoRenderer", into: &renderers)
        var tracks: [Track] = []
        var seen = Set<String>()
        for renderer in renderers {
            guard let vid = renderer["videoId"] as? String, !vid.isEmpty, !seen.contains(vid) else { continue }
            let title = Self.cleanedTitle(runText(renderer["title"] as? [String: Any]))
            if title.isEmpty { continue }
            let byline = runText(renderer["longBylineText"] as? [String: Any])
            let parts = Self.bylineParts(byline)
            let artist = parts.first ?? ""
            let album = parts.count >= 2 ? parts[1] : ""
            let duration = runText(renderer["lengthText"] as? [String: Any])
            var thumb = ""
            if let thumbDict = renderer["thumbnail"] as? [String: Any],
               let thumbs = thumbDict["thumbnails"] as? [[String: Any]],
               let last = thumbs.last, let url = last["url"] as? String {
                thumb = url
            }
            seen.insert(vid)
            tracks.append(Track(videoId: vid, title: title, artist: artist, album: album,
                                durationText: duration, durationSeconds: Track.parseDuration(duration),
                                thumbnailURLString: thumb))
        }
        return tracks
    }

    // MARK: - Recommendations (ListenBrainz engine)

    /// One Apple Music catalog song from the iTunes
    /// Search API, before it is resolved to a playable
    /// YouTube Music track.
    private struct CatalogSong {
        var title: String
        var artist: String
        var album: String
        var durationSeconds: Int
        var artworkURLString: String
        /// Lower is more popular (the lookup's order).
        var rank: Int
    }

    /// The recommendation engine (おすすめは違うエンジン使った方が
    /// 良さそう; then Last.fmで; then デフォは
    /// ListenBrainzで元から埋め込められてるように).
    /// The default engine is ListenBrainz, embedded
    /// with no key: the seed is matched in MusicBrainz,
    /// ListenBrainz's similar recordings lead, and the
    /// top songs of its similar artists fill the list.
    /// A Last.fm API key in Settings switches the
    /// first engine to Last.fm (track.getSimilar,
    /// topped up by artist.getSimilar's artists' top
    /// tracks); only key holders use it. When neither
    /// answers enough, the Apple Music catalog through
    /// the keyless iTunes Search API fills in -- the
    /// seed artist's most popular songs plus those of
    /// the artists the listener actually plays
    /// (`tasteArtists`, most-played first), scored
    /// here with a per-artist cap. Every chosen song
    /// resolves to a playable track by exact
    /// title-and-artist match, and YouTube Music's
    /// automix (`relatedTracks`) survives only as the
    /// emergency fallback so autoplay never dies.
    func recommendedTracks(seed: Track, tasteArtists: [String],
                           excludingIds: Set<String>, limit: Int = 15) async -> [Track] {
        let lastfmKey = (UserDefaults.standard.string(forKey: AppSettings.lastfmApiKeyKey) ?? "")
            .trimmingCharacters(in: .whitespaces)
        if !lastfmKey.isEmpty {
            let similar = await lastfmSimilarSongs(seed: seed, apiKey: lastfmKey, limit: limit + 10)
            let tracks = await resolveChosen(similar, excludingIds: excludingIds, limit: limit)
            if tracks.count >= 5 { return tracks }
        }
        let listenBrainz = await listenBrainzSimilarSongs(seed: seed, limit: limit + 10)
        let lbTracks = await resolveChosen(listenBrainz, excludingIds: excludingIds, limit: limit)
        if lbTracks.count >= 5 { return lbTracks }
        var artistNames: [String] = []
        var seenArtists = Set<String>()
        for name in [seed.artist] + tasteArtists {
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            let key = LyricsClient.normalizedForMatch(trimmed)
            guard !trimmed.isEmpty, !key.isEmpty, seenArtists.insert(key).inserted else { continue }
            artistNames.append(trimmed)
            if artistNames.count >= 5 { break }
        }
        // Fetch every artist's popular songs in parallel.
        var songsByArtist: [String: [CatalogSong]] = [:]
        await withTaskGroup(of: (String, [CatalogSong]).self) { group in
            for name in artistNames {
                group.addTask { (name, await self.catalogTopSongs(artist: name)) }
            }
            for await (name, songs) in group {
                songsByArtist[name] = songs
            }
        }
        // Score: the seed artist leads, taste artists
        // follow in play order; within an artist the
        // catalog's popularity rank decides. Caps keep
        // the list from becoming one artist's best-of.
        let seedKey = LyricsClient.normalizedForMatch(seed.artist)
        var scored: [(song: CatalogSong, score: Double)] = []
        var seenTitles = Set<String>()
        for (position, name) in artistNames.enumerated() {
            let isSeed = LyricsClient.normalizedForMatch(name) == seedKey
            let cap = isSeed ? 6 : 3
            let base = isSeed ? 100.0 : 60.0 - Double(position) * 8.0
            for song in (songsByArtist[name] ?? []).prefix(cap * 2) {
                let titleKey = LyricsClient.normalizedForMatch(song.title)
                    + "|" + LyricsClient.normalizedForMatch(song.artist)
                guard seenTitles.insert(titleKey).inserted else { continue }
                if titleKey == LyricsClient.normalizedForMatch(seed.title) + "|" + seedKey { continue }
                scored.append((song, base - Double(song.rank)))
            }
        }
        scored.sort { $0.score > $1.score }
        // Interleave by taking the scored order but
        // enforcing the per-artist cap on the way out.
        var chosen: [CatalogSong] = []
        var perArtist: [String: Int] = [:]
        for entry in scored {
            let key = LyricsClient.normalizedForMatch(entry.song.artist)
            let cap = key == seedKey ? 6 : 3
            guard (perArtist[key] ?? 0) < cap else { continue }
            perArtist[key, default: 0] += 1
            chosen.append(entry.song)
            if chosen.count >= limit + 5 { break }
        }
        var tracks = await resolveChosen(chosen, excludingIds: excludingIds, limit: limit)
        if tracks.count >= 5 { return tracks }
        var seenIds = excludingIds.union(tracks.map { $0.videoId })
        // Emergency fallback only: the catalog gave
        // nothing usable (offline, unknown artist), so
        // the automix keeps autoplay alive.
        let related = (try? await relatedTracks(videoId: seed.videoId)) ?? []
        for track in related where seenIds.insert(track.videoId).inserted {
            tracks.append(track)
            if tracks.count >= limit { break }
        }
        return tracks
    }

    /// Resolves chosen songs to playable tracks in
    /// parallel, keeping the chosen order and dropping
    /// anything already excluded or duplicated.
    private func resolveChosen(_ chosen: [CatalogSong],
                               excludingIds: Set<String>, limit: Int) async -> [Track] {
        var resolved: [Int: Track] = [:]
        await withTaskGroup(of: (Int, Track?).self) { group in
            for (index, song) in chosen.enumerated() {
                group.addTask { (index, await self.resolveCatalogSong(song)) }
            }
            for await (index, track) in group {
                if let track { resolved[index] = track }
            }
        }
        var tracks: [Track] = []
        var seenIds = excludingIds
        for index in chosen.indices {
            guard let track = resolved[index], seenIds.insert(track.videoId).inserted else { continue }
            tracks.append(track)
            if tracks.count >= limit { break }
        }
        return tracks
    }

    /// The artist's top songs beyond the five the
    /// artist page shelf carries: the catalog's
    /// popularity-ordered songs for the artist
    /// (catalogTopSongs, up to fifty from the
    /// lookup), minus the titles already on the
    /// shelf, each resolved to a playable track by
    /// the same exact title-and-artist matching the
    /// recommendations use. The shelf tracks lead,
    /// in their own order; the resolved catalog
    /// songs follow in popularity order. Empty
    /// catalog (unknown artist, offline) returns
    /// the shelf tracks alone, so the list page
    /// never loses what it already showed.
    func expandedTopSongs(artist: String,
                          existing: [Track],
                          limit: Int = 25) async -> [Track] {
        let name = artist.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return existing }
        let catalog = await catalogTopSongs(artist: name)
        guard !catalog.isEmpty else { return existing }
        let shelfTitles = Set(existing.map {
            LyricsClient.normalizedForMatch(
                Self.baseTitleForMatch($0.title, artistName: name))
        })
        let chosen = catalog.filter {
            !shelfTitles.contains(LyricsClient.normalizedForMatch(
                Self.baseTitleForMatch($0.title, artistName: name)))
        }
        let extra = await resolveChosen(
            Array(chosen.prefix(limit + 10)),
            excludingIds: Set(existing.map { $0.videoId }),
            limit: limit)
        return existing + extra
    }

    /// ListenBrainz's similar songs for the seed, the
    /// default engine: no key, embedded. The seed is
    /// matched in MusicBrainz (one recording search
    /// gives both the recording and artist MBIDs),
    /// then ListenBrainz's similar recordings lead by
    /// score, and the similar artists' most popular
    /// catalog songs fill the list -- similar
    /// recordings alone are sparse for Japanese
    /// tracks (measured 2026-12-25: ライラック returns
    /// two), while similar artists are rich (Aimer,
    /// LiSA, YOASOBI... for Mrs. GREEN APPLE). Empty
    /// on any failure so the caller falls back.
    private func listenBrainzSimilarSongs(seed: Track, limit: Int) async -> [CatalogSong] {
        func getJSON(_ url: URL) async -> Any? {
            var request = URLRequest(url: url)
            // MusicBrainz requires a descriptive
            // User-Agent; ListenBrainz accepts it too.
            request.setValue("LyricFlow (https://github.com/nununununununununununununu/LyricFlow)",
                             forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }
            return try? JSONSerialization.jsonObject(with: data)
        }
        let cleanTitle = seed.title.replacingOccurrences(of: "\"", with: "")
        let cleanArtist = seed.artist.replacingOccurrences(of: "\"", with: "")
        var search = URLComponents(string: "https://musicbrainz.org/ws/2/recording/")
        search?.queryItems = [
            URLQueryItem(name: "query",
                         value: "recording:\"\(cleanTitle)\" AND artist:\"\(cleanArtist)\""),
            URLQueryItem(name: "fmt", value: "json"),
            URLQueryItem(name: "limit", value: "5")
        ]
        guard let searchURL = search?.url,
              let searchJSON = await getJSON(searchURL) as? [String: Any],
              let recordings = searchJSON["recordings"] as? [[String: Any]] else { return [] }
        let wantedTitle = LyricsClient.normalizedForMatch(seed.title)
        let wantedArtist = LyricsClient.normalizedForMatch(seed.artist)
        var recordingMBID: String?
        var artistMBID: String?
        for recording in recordings {
            guard LyricsClient.normalizedForMatch(recording["title"] as? String ?? "") == wantedTitle,
                  let credits = recording["artist-credit"] as? [[String: Any]],
                  let credit = credits.first,
                  let artist = credit["artist"] as? [String: Any] else { continue }
            let creditName = credit["name"] as? String ?? artist["name"] as? String ?? ""
            guard Self.artistAgrees(creditName, seed.artist) else { continue }
            recordingMBID = recording["id"] as? String
            artistMBID = artist["id"] as? String
            break
        }
        guard recordingMBID != nil || artistMBID != nil else { return [] }
        var scored: [(CatalogSong, Double)] = []
        if let recordingMBID {
            var components = URLComponents(string: "https://labs.api.listenbrainz.org/similar-recordings/json")
            components?.queryItems = [
                URLQueryItem(name: "recording_mbids", value: recordingMBID),
                URLQueryItem(name: "algorithm",
                             value: "session_based_days_7500_session_300_contribution_5_threshold_15_limit_50_skip_30")
            ]
            if let url = components?.url,
               let list = await getJSON(url) as? [[String: Any]] {
                for entry in list {
                    let title = (entry["recording_name"] as? String ?? "")
                        .trimmingCharacters(in: .whitespaces)
                    let artist = (entry["artist_credit_name"] as? String ?? "")
                        .trimmingCharacters(in: .whitespaces)
                    guard !title.isEmpty, !artist.isEmpty else { continue }
                    let score = (entry["score"] as? NSNumber)?.doubleValue ?? 0
                    scored.append((CatalogSong(
                        title: title, artist: artist,
                        album: entry["release_name"] as? String ?? "",
                        durationSeconds: 0, artworkURLString: "", rank: 0
                    ), 100 + score))
                }
            }
        }
        if let artistMBID {
            var components = URLComponents(string: "https://labs.api.listenbrainz.org/similar-artists/json")
            components?.queryItems = [
                URLQueryItem(name: "artist_mbids", value: artistMBID),
                URLQueryItem(name: "algorithm",
                             value: "session_based_days_7500_session_300_contribution_5_threshold_10_limit_100_filter_True_skip_30")
            ]
            if let url = components?.url,
               let list = await getJSON(url) as? [[String: Any]] {
                let artists: [(String, Double)] = list.prefix(5).compactMap { entry in
                    guard let name = entry["name"] as? String, !name.isEmpty else { return nil }
                    return (name, (entry["score"] as? NSNumber)?.doubleValue ?? 0)
                }
                let maxScore = max(artists.map { $0.1 }.max() ?? 1, 1)
                var topByArtist: [String: [CatalogSong]] = [:]
                await withTaskGroup(of: (String, [CatalogSong]).self) { group in
                    for (name, _) in artists {
                        group.addTask { (name, await self.catalogTopSongs(artist: name)) }
                    }
                    for await (name, songs) in group {
                        topByArtist[name] = songs
                    }
                }
                for (name, score) in artists {
                    for song in (topByArtist[name] ?? []).prefix(3) {
                        scored.append((song, 50 + (score / maxScore) * 40 - Double(song.rank)))
                    }
                }
            }
        }
        scored.sort { $0.1 > $1.1 }
        var chosen: [CatalogSong] = []
        var seen = Set<String>()
        var perArtist: [String: Int] = [:]
        for (item, _) in scored {
            let key = LyricsClient.normalizedForMatch(item.title)
                + "|" + LyricsClient.normalizedForMatch(item.artist)
            guard seen.insert(key).inserted else { continue }
            if key == wantedTitle + "|" + wantedArtist { continue }
            let artistKey = LyricsClient.normalizedForMatch(item.artist)
            guard (perArtist[artistKey] ?? 0) < 4 else { continue }
            perArtist[artistKey, default: 0] += 1
            chosen.append(item)
            if chosen.count >= limit { break }
        }
        return chosen
    }

    /// One Last.fm API call as JSON, nil on any
    /// failure (including the API's own error body,
    /// which is how a bad key answers).
    private func lastfmFetch(_ items: [URLQueryItem], apiKey: String) async -> [String: Any]? {
        var components = URLComponents(string: "https://ws.audioscrobbler.com/2.0/")
        components?.queryItems = items + [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "autocorrect", value: "1")
        ]
        guard let url = components?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["error"] == nil else { return nil }
        return json
    }

    /// Last.fm's similar songs for the seed, scored by
    /// match: track.getSimilar first, then the top
    /// tracks of the most similar artists
    /// (artist.getSimilar + artist.getTopTracks) when
    /// the similar list is short, which it often is
    /// for Japanese tracks. Empty on any failure --
    /// a bad key, an unknown track, no network -- so
    /// the caller falls back instead of failing.
    private func lastfmSimilarSongs(seed: Track, apiKey: String, limit: Int) async -> [CatalogSong] {
        func song(title: String, artist: String, score: Double) -> (CatalogSong, Double)? {
            let title = title.trimmingCharacters(in: .whitespaces)
            let artist = artist.trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty, !artist.isEmpty else { return nil }
            if LyricsClient.normalizedForMatch(title) == LyricsClient.normalizedForMatch(seed.title),
               LyricsClient.normalizedForMatch(artist) == LyricsClient.normalizedForMatch(seed.artist) {
                return nil
            }
            return (CatalogSong(title: title, artist: artist, album: "",
                                durationSeconds: 0, artworkURLString: "", rank: 0), score)
        }
        var scored: [(CatalogSong, Double)] = []
        if let json = await lastfmFetch([
            URLQueryItem(name: "method", value: "track.getsimilar"),
            URLQueryItem(name: "artist", value: seed.artist),
            URLQueryItem(name: "track", value: seed.title),
            URLQueryItem(name: "limit", value: "30")
        ], apiKey: apiKey), let similar = json["similartracks"] as? [String: Any],
           let list = similar["track"] as? [[String: Any]] {
            for entry in list {
                let match = Double(entry["match"] as? String ?? "") ?? 0
                let artist = (entry["artist"] as? [String: Any])?["name"] as? String ?? ""
                if let item = song(title: entry["name"] as? String ?? "",
                                   artist: artist, score: 100 + match * 100) {
                    scored.append(item)
                }
            }
        }
        if scored.count < limit,
           let json = await lastfmFetch([
               URLQueryItem(name: "method", value: "artist.getsimilar"),
               URLQueryItem(name: "artist", value: seed.artist),
               URLQueryItem(name: "limit", value: "8")
           ], apiKey: apiKey), let similar = json["similarartists"] as? [String: Any],
           let list = similar["artist"] as? [[String: Any]] {
            let artists: [(String, Double)] = list.prefix(4).compactMap { entry in
                guard let name = entry["name"] as? String, !name.isEmpty else { return nil }
                return (name, Double(entry["match"] as? String ?? "") ?? 0)
            }
            var topByArtist: [String: [(CatalogSong, Double)]] = [:]
            await withTaskGroup(of: (String, [(CatalogSong, Double)]).self) { group in
                for (name, match) in artists {
                    group.addTask {
                        var items: [(CatalogSong, Double)] = []
                        if let json = await self.lastfmFetch([
                            URLQueryItem(name: "method", value: "artist.gettoptracks"),
                            URLQueryItem(name: "artist", value: name),
                            URLQueryItem(name: "limit", value: "5")
                        ], apiKey: apiKey), let top = json["toptracks"] as? [String: Any],
                           let tracks = top["track"] as? [[String: Any]] {
                            for (rank, entry) in tracks.enumerated() {
                                let title = (entry["name"] as? String ?? "")
                                    .trimmingCharacters(in: .whitespaces)
                                guard !title.isEmpty else { continue }
                                items.append((CatalogSong(
                                    title: title, artist: name, album: "",
                                    durationSeconds: 0, artworkURLString: "", rank: 0
                                ), 50 + match * 50 - Double(rank)))
                            }
                        }
                        return (name, items)
                    }
                }
                for await (name, items) in group {
                    topByArtist[name] = items
                }
            }
            for (name, _) in artists {
                scored.append(contentsOf: topByArtist[name] ?? [])
            }
        }
        scored.sort { $0.1 > $1.1 }
        var chosen: [CatalogSong] = []
        var seen = Set<String>()
        var perArtist: [String: Int] = [:]
        for (item, _) in scored {
            let key = LyricsClient.normalizedForMatch(item.title)
                + "|" + LyricsClient.normalizedForMatch(item.artist)
            guard seen.insert(key).inserted else { continue }
            let artistKey = LyricsClient.normalizedForMatch(item.artist)
            guard (perArtist[artistKey] ?? 0) < 4 else { continue }
            perArtist[artistKey, default: 0] += 1
            chosen.append(item)
            if chosen.count >= limit { break }
        }
        return chosen
    }

    /// An artist's most popular catalog songs: resolve
    /// the artist in the iTunes Search API, then read
    /// the lookup's song list, which Apple returns in
    /// popularity order. Empty when the artist is not
    /// in the catalog.
    private func catalogTopSongs(artist: String) async -> [CatalogSong] {
        var search = URLComponents(string: "https://itunes.apple.com/search")
        search?.queryItems = [
            URLQueryItem(name: "term", value: artist),
            URLQueryItem(name: "entity", value: "musicArtist"),
            URLQueryItem(name: "limit", value: "5"),
            URLQueryItem(name: "country", value: "JP")
        ]
        guard let searchURL = search?.url,
              let (searchData, _) = try? await URLSession.shared.data(from: searchURL),
              let searchJSON = try? JSONSerialization.jsonObject(with: searchData) as? [String: Any],
              let artists = searchJSON["results"] as? [[String: Any]] else { return [] }
        let wanted = LyricsClient.normalizedForMatch(artist)
        // No exact artist, no songs: falling back to
        // the first search hit took a same-named or
        // similar artist's catalogue for the wanted
        // one.
        let match = artists.first {
            LyricsClient.normalizedForMatch($0["artistName"] as? String ?? "") == wanted
        } ?? artists.first {
            Self.artistAgrees($0["artistName"] as? String ?? "", artist)
        }
        guard let artistId = match?["artistId"] as? Int else { return [] }
        var lookup = URLComponents(string: "https://itunes.apple.com/lookup")
        lookup?.queryItems = [
            URLQueryItem(name: "id", value: String(artistId)),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "50"),
            URLQueryItem(name: "country", value: "JP")
        ]
        guard let lookupURL = lookup?.url,
              let (data, _) = try? await URLSession.shared.data(from: lookupURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]] else { return [] }
        var songs: [CatalogSong] = []
        var seen = Set<String>()
        for result in results where (result["wrapperType"] as? String) == "track" {
            let title = (result["trackName"] as? String ?? "")
                .trimmingCharacters(in: .whitespaces)
            let name = result["artistName"] as? String ?? artist
            guard !title.isEmpty else { continue }
            // Only the artist's own songs, not features
            // credited to someone else.
            guard Self.artistAgrees(name, artist) else { continue }
            let key = LyricsClient.normalizedForMatch(title)
            guard seen.insert(key).inserted else { continue }
            var artwork = result["artworkUrl100"] as? String ?? ""
            artwork = artwork.replacingOccurrences(of: "100x100", with: "600x600")
            songs.append(CatalogSong(
                title: title,
                artist: name,
                album: result["collectionName"] as? String ?? "",
                durationSeconds: (result["trackTimeMillis"] as? Int ?? 0) / 1000,
                artworkURLString: artwork,
                rank: songs.count
            ))
        }
        return songs
    }

    /// Fills a chosen song's missing album / length
    /// from the iTunes catalog (ListenBrainz and
    /// Last.fm songs arrive without a length, and
    /// Last.fm without an album), so the resolution
    /// below can tell recordings apart. Only an
    /// exact title by the same artist is taken.
    private func enrichCatalogSong(_ song: CatalogSong) async -> CatalogSong {
        var song = song
        var search = URLComponents(string: "https://itunes.apple.com/search")
        search?.queryItems = [
            URLQueryItem(name: "term", value: "\(song.title) \(song.artist)"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "10"),
            URLQueryItem(name: "country", value: "JP")
        ]
        guard let url = search?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]] else { return song }
        let wantedTitle = LyricsClient.normalizedForMatch(song.title)
        let wantedAlbum = LyricsClient.normalizedForMatch(
            Self.releaseBaseTitle(song.album))
        let matches = results.filter { result in
            (result["wrapperType"] as? String) == "track"
                && LyricsClient.normalizedForMatch(
                    result["trackName"] as? String ?? "") == wantedTitle
                && Self.artistAgrees(
                    result["artistName"] as? String ?? "", song.artist)
                && !Self.carriesVariant(
                    (result["trackName"] as? String ?? "") + " "
                        + (result["collectionName"] as? String ?? ""),
                    original: song.title + " " + song.album)
        }
        let best = matches.first {
            !wantedAlbum.isEmpty
                && LyricsClient.normalizedForMatch(Self.releaseBaseTitle(
                    $0["collectionName"] as? String ?? "")) == wantedAlbum
        } ?? matches.first
        guard let best else { return song }
        if song.durationSeconds <= 0 {
            song.durationSeconds = (best["trackTimeMillis"] as? Int ?? 0) / 1000
        }
        if song.album.isEmpty {
            song.album = best["collectionName"] as? String ?? ""
        }
        return song
    }

    /// Resolves one catalog song to a playable track:
    /// a song search for title and artist, accepting
    /// only a title match by the same artist, ranked
    /// by the song's own album, a whole-title match,
    /// album art over a video still, and the length
    /// closest to the catalog's. The old check took
    /// the first title match whose artist string
    /// contained -- or was contained in -- the wanted
    /// artist (an empty artist passed outright), and
    /// ignored the album, so a same-titled different
    /// recording played (the report).
    private func resolveCatalogSong(_ chosen: CatalogSong) async -> Track? {
        let song = chosen.durationSeconds > 0 && !chosen.album.isEmpty
            ? chosen : await enrichCatalogSong(chosen)
        guard let candidates = try? await searchSongs(query: "\(song.title) \(song.artist)")
        else { return nil }
        let wantedTitle = LyricsClient.normalizedForMatch(song.title)
        let wantedBase = Self.baseTitleForMatch(song.title, artistName: song.artist)
        let wantedAlbum = LyricsClient.normalizedForMatch(
            Self.releaseBaseTitle(song.album))
        var matches: [(candidate: Track, order: Int)] = []
        for (index, candidate) in candidates.enumerated() {
            let candidateName = candidate.displayArtist.isEmpty
                ? candidate.artist : candidate.displayArtist
            guard Self.artistAgrees(candidateName, song.artist),
                  Self.baseTitleForMatch(
                    Self.titleWithoutVideoSuffix(candidate.title),
                    artistName: candidateName) == wantedBase,
                  !Self.carriesVariant(
                    candidate.title + " " + candidate.displayAlbum,
                    original: song.title + " " + song.album),
                  song.durationSeconds <= 0
                    || candidate.durationSeconds <= 0
                    || abs(candidate.durationSeconds
                           - song.durationSeconds) <= 45
            else { continue }
            matches.append((candidate, index))
        }
        func rank(_ entry: (candidate: Track, order: Int))
            -> (Int, Int, Int, Int, Int) {
            let candidate = entry.candidate
            let candidateAlbum = LyricsClient.normalizedForMatch(
                Self.releaseBaseTitle(candidate.displayAlbum))
            let albumRank = !wantedAlbum.isEmpty
                && candidateAlbum == wantedAlbum ? 0 : 1
            let titleRank = LyricsClient.normalizedForMatch(
                Self.titleWithoutVideoSuffix(candidate.title))
                == wantedTitle ? 0 : 1
            let artRank = candidate.thumbnailURLString
                .contains("ytimg.com") ? 1 : 0
            let lengthRank = song.durationSeconds > 0
                && candidate.durationSeconds > 0
                ? abs(candidate.durationSeconds - song.durationSeconds)
                : Int.max
            return (albumRank, titleRank, artRank, lengthRank, entry.order)
        }
        return matches.min { rank($0) < rank($1) }?.candidate
    }

    /// Playlists for a raw search query, for the search
    /// screen's playlist results: the featured-playlist
    /// search without the genre page's token filtering,
    /// keeping the official (YouTube byline) playlists.
    func searchPlaylists(query: String) async throws -> [ReleaseItem] {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQI4AWoKEAoQAxAEEAUQCg==" // featured (official) playlists
        let json = try await post(path: "search", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var items: [ReleaseItem] = []
        var seen = Set<String>()
        for renderer in renderers {
            guard let nav = renderer["navigationEndpoint"] as? [String: Any],
                  let browse = nav["browseEndpoint"] as? [String: Any],
                  let browseId = browse["browseId"] as? String, !browseId.isEmpty,
                  !seen.contains(browseId) else { continue }
            guard let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2 else { continue }
            func columnText(_ index: Int) -> String {
                guard let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
                return runText(column["text"] as? [String: Any])
            }
            let title = columnText(0)
            let byline = columnText(1)
            guard !title.isEmpty, byline.contains("YouTube") else { continue }
            seen.insert(browseId)
            items.append(ReleaseItem(
                browseId: browseId,
                title: title,
                subtitle: byline,
                thumbnailURLString: thumbnailString(from: renderer)
            ))
            if items.count >= 20 { break }
        }
        return items
    }

    // MARK: - Artist and album pages

    /// Artist-filtered search; returns the best name match for
    /// the query (exact match first, then containment, then the
    /// top hit).
    func searchArtist(query: String) async throws -> ArtistRef? {
        let candidates = try await searchArtists(query: query)
        let wanted = query.lowercased()
        if let exact = candidates.first(where: { $0.name.lowercased() == wanted }) { return exact }
        if let partial = candidates.first(where: { $0.name.lowercased().contains(wanted) || wanted.contains($0.name.lowercased()) }) { return partial }
        return candidates.first
    }

    /// Artist-filtered search returning every candidate, for
    /// the search screen's artist results (previously search
    /// only ever looked up songs, so searching an artist's
    /// name surfaced no artist at all — the report).
    func searchArtists(query: String) async throws -> [ArtistRef] {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQIgAWoKEAoQAxAEEAUQCg=="
        let json = try await post(path: "search", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var candidates: [ArtistRef] = []
        for renderer in renderers {
            guard let columns = renderer["flexColumns"] as? [[String: Any]],
                  let first = columns.first?["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any],
                  let textDict = first["text"] as? [String: Any],
                  let nav = renderer["navigationEndpoint"] as? [String: Any],
                  let browseEndpoint = nav["browseEndpoint"] as? [String: Any],
                  let browseId = browseEndpoint["browseId"] as? String,
                  browseId.hasPrefix("UC")
            else { continue }
            let name = runText(textDict)
            if name.isEmpty { continue }
            candidates.append(ArtistRef(id: browseId, name: name, thumbnailURLString: thumbnailString(from: renderer)))
        }
        return candidates
    }

    /// Official playlists for a genre (the featured-playlist
    /// search): browse id, title, byline and artwork for
    /// each — the genre page's おすすめの再生リスト row.
    func genrePlaylists(query: String, tokens: [String]) async throws -> [ReleaseItem] {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQI4AWoKEAoQAxAEEAUQCg==" // featured (official) playlists
        // Throw instead of returning []: a failed request
        // and a genuinely empty result used to look the
        // same, so the radio tab sat blank white with no
        // error and no way to retry.
        let json = try await post(path: "search", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var items: [ReleaseItem] = []
        var seen = Set<String>()
        for renderer in renderers {
            guard let nav = renderer["navigationEndpoint"] as? [String: Any],
                  let browse = nav["browseEndpoint"] as? [String: Any],
                  let browseId = browse["browseId"] as? String, !browseId.isEmpty,
                  !seen.contains(browseId) else { continue }
            guard let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2 else { continue }
            func columnText(_ index: Int) -> String {
                guard let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
                return runText(column["text"] as? [String: Any])
            }
            let title = columnText(0)
            let byline = columnText(1)
            guard !title.isEmpty, byline.contains("YouTube") else { continue }
            seen.insert(browseId)
            items.append(ReleaseItem(
                browseId: browseId,
                title: title,
                subtitle: byline,
                thumbnailURLString: thumbnailString(from: renderer)
            ))
            if items.count >= 20 { break }
        }
        return items
    }

    /// The personal mixes behind the official app's
    /// Radio tab (Your Mixes with マイ ミックス 1, 2… on top,
    /// then エネルギー ミックス and the other
    /// category mixes, each with its own generated
    /// artwork and artist byline). They live on the
    /// FEmusic_mixed_for_you browse page, which is
    /// account-personal: measured 2026-12-21, an
    /// unauthenticated request returns HTTP 401, and
    /// the featured-playlist search the radio tab
    /// used before returns no マイ ミックス at all
    /// (six chart/editorial playlists). post()
    /// applies the signed-in account's auth, so on a
    /// signed-in device this returns the same
    /// sections and cards as the official tab.
    /// Cards are classified by kind (Your Mixes,
    /// discovery/new-release, each named category
    /// mix, genre, other) in that order; nothing
    /// is substituted when the account gets no
    /// personal mixes back.
    func radioMixSections() async throws -> [(String, [ReleaseItem])] {
        // The page needs its params: browseId alone
        // answers HTTP 401 even signed in (the
        // report: signed in, yet the radio tab fell
        // back to search). The params are the ones
        // the web client's Mixed for you shelf
        // carries.
        var body = webRemixContext()
        body["browseId"] = "FEmusic_mixed_for_you"
        body["params"] = "ggMEgAKCBA%3D%3D"
        let json = try await post(path: "browse", body: body)
        var sections: [(String, [ReleaseItem])] = []
        func items(from contents: [[String: Any]]) -> [ReleaseItem] {
            var out: [ReleaseItem] = []
            var seen = Set<String>()
            for content in contents {
                if let renderer = content["musicTwoRowItemRenderer"] as? [String: Any],
                   let item = parseTwoRowItem(renderer), !item.browseId.isEmpty,
                   !seen.contains(item.browseId) {
                    seen.insert(item.browseId)
                    out.append(item)
                } else if let renderer = content["musicResponsiveListItemRenderer"] as? [String: Any],
                          let nav = renderer["navigationEndpoint"] as? [String: Any],
                          let browse = nav["browseEndpoint"] as? [String: Any],
                          let browseId = browse["browseId"] as? String, !browseId.isEmpty,
                          !seen.contains(browseId),
                          let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2 {
                    func columnText(_ index: Int) -> String {
                        guard let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
                        return runText(column["text"] as? [String: Any])
                    }
                    let title = columnText(0)
                    if !title.isEmpty {
                        seen.insert(browseId)
                        out.append(ReleaseItem(
                            browseId: browseId,
                            title: title,
                            subtitle: columnText(1),
                            thumbnailURLString: thumbnailString(from: renderer)
                        ))
                    }
                }
            }
            return out
        }
        // The signed-in page is one untitled grid
        // of cards (My Mixes, the category mixes,
        // recaps), not titled carousels.
        // The cards are classified by kind (workout
        // mixes and the like were mixed into
        // Your Mixes, so sort them into groups):
        // Your Mixes proper first, then discovery
        // and new-release mixes, each named
        // category mix under its own heading
        // (エネルギーミックス, ワークアウトミックス
        // and so on, rather than one combined
        // mood/scene group) and genre mixes, with
        // anything the title rules miss kept under
        // その他 rather than dropped. Liked Music
        // is an auto playlist, not a mix, and
        // stays out.
        func classified(_ items: [ReleaseItem]) -> [(String, [ReleaseItem])] {
            // Heading, title keywords. Japanese and
            // English spellings both, matched
            // case-insensitively; the first group
            // whose keyword appears in the title
            // wins, so マイ ミックス stays Your
            // Mixes while マイ ワークアウト ミックス
            // (no マイ ミックス adjacency) lands
            // under ワークアウトミックス.
            let groups: [(String, [String])] = [
                ("Your Mixes", ["マイ ミックス", "マイミックス", "my mix",
                                "スーパーミックス", "スーパー ミックス",
                                "supermix", "super mix"]),
                ("発見・新着ミックス", ["ディスカバー", "discover", "新着",
                                        "ニューリリース", "new release",
                                        "おすすめ"]),
                ("エネルギーミックス", ["エネルギー", "energy"]),
                ("ワークアウトミックス", ["ワークアウト", "workout"]),
                ("チルミックス", ["チル", "chill"]),
                ("ドライブミックス", ["ドライブ", "drive", "driving"]),
                ("フォーカスミックス", ["フォーカス", "focus"]),
                ("集中ミックス", ["集中"]),
                ("気分が上がるミックス", ["気分が上がる", "feel good", "feel-good"]),
                ("リラックスミックス", ["リラックス", "relax"]),
                ("パーティーミックス", ["パーティー", "party"]),
                ("睡眠ミックス", ["睡眠", "sleep"]),
                ("ロマンスミックス", ["ロマンス", "romance"]),
                ("ハッピーミックス", ["ハッピー", "happy"]),
                ("悲しいミックス", ["悲し", "sad"]),
                ("朝ミックス", ["朝", "morning"]),
                ("夜ミックス", ["夜", "night"]),
                ("勉強ミックス", ["勉強", "study"]),
                ("ランニングミックス", ["ランニング", "running"]),
                ("ヨガミックス", ["ヨガ", "yoga"]),
                ("瞑想ミックス", ["瞑想", "meditation"]),
                ("カフェミックス", ["カフェ", "cafe", "café"]),
                ("雨の日ミックス", ["雨", "rainy"]),
                ("夏ミックス", ["夏", "summer"]),
                ("冬ミックス", ["冬", "winter"]),
                ("春ミックス", ["春", "spring"]),
                ("秋ミックス", ["秋", "autumn"]),
                ("クリスマスミックス", ["クリスマス", "christmas"]),
                ("ホリデーミックス", ["ホリデー", "holiday"]),
                ("通勤ミックス", ["通勤", "commute"]),
                ("仕事ミックス", ["仕事", "work mix"]),
                ("ジャンルミックス", ["j-pop", "k-pop", "ポップ",
                                      "ロック", "rock",
                                      "ジャズ", "jazz",
                                      "クラシック", "classical",
                                      "ヒップホップ", "hip-hop", "hip hop",
                                      "ラップ", "rap", "r&b", "edm",
                                      "アニメ", "anime",
                                      "カントリー", "country",
                                      "ブルース", "blues",
                                      "メタル", "metal",
                                      "パンク", "punk",
                                      "インディー", "indie",
                                      "フォーク", "folk",
                                      "レゲエ", "reggae",
                                      "ラテン", "latin",
                                      "演歌", "歌謡"])
            ]
            var buckets: [String: [ReleaseItem]] = [:]
            var seen = Set<String>()
            for item in items where item.browseId != "VLLM" && !seen.contains(item.browseId) {
                seen.insert(item.browseId)
                let title = item.title.lowercased()
                let heading = groups.first { group in
                    group.1.contains { title.contains($0) }
                }?.0 ?? "その他のミックス"
                buckets[heading, default: []].append(item)
            }
            // Fixed group order, server order kept
            // inside each group, empty groups hidden.
            return (groups.map { $0.0 } + ["その他のミックス"]).compactMap { heading in
                guard let groupItems = buckets[heading], !groupItems.isEmpty else { return nil }
                return (heading, groupItems)
            }
        }
        var grids: [[String: Any]] = []
        collectRenderers(json, key: "gridRenderer", into: &grids)
        var gridItems: [ReleaseItem] = []
        for grid in grids {
            gridItems += items(from: grid["items"] as? [[String: Any]] ?? [])
        }
        if !gridItems.isEmpty {
            let grouped = classified(gridItems)
            AppLog.log("ラジオ: FEmusic_mixed_for_you グリッド\(gridItems.count)件 \(grouped.count)セクション \(grouped.map { "\($0.0):\($0.1.count)" }.joined(separator: ", ")) ログイン=\(YouTubeAuth.shared.isLoggedIn)")
            return grouped
        }
        var carousels: [[String: Any]] = []
        collectRenderers(json, key: "musicCarouselShelfRenderer", into: &carousels)
        for carousel in carousels {
            let header = (carousel["header"] as? [String: Any])?["musicCarouselShelfBasicHeaderRenderer"] as? [String: Any]
            let title = runText(header?["title"] as? [String: Any])
            let shelfItems = items(from: carousel["contents"] as? [[String: Any]] ?? [])
            if !title.isEmpty, !shelfItems.isEmpty {
                sections.append((title, shelfItems))
            }
        }
        if sections.isEmpty {
            var shelves: [[String: Any]] = []
            collectRenderers(json, key: "musicShelfRenderer", into: &shelves)
            for shelf in shelves {
                let title = runText(shelf["title"] as? [String: Any])
                let shelfItems = items(from: shelf["contents"] as? [[String: Any]] ?? [])
                if !title.isEmpty, !shelfItems.isEmpty {
                    sections.append((title, shelfItems))
                }
            }
        }
        // Shelf-shaped responses go through the same
        // classification as the grid: a single shelf
        // holding every mix used to be renamed Your
        // Mixes wholesale, workout mixes included.
        let grouped = classified(sections.flatMap { $0.1 })
        AppLog.log("ラジオ: FEmusic_mixed_for_you グリッドなし \(grouped.count)セクション \(grouped.map { "\($0.0):\($0.1.count)" }.joined(separator: ", "))")
        return grouped
    }

    /// The tracks of a playlist page. Playlist rows carry
    /// their video id in playlistItemData (their navigation
    /// endpoint is empty), so they need their own parser.
    func fetchPlaylistTracks(_ item: ReleaseItem) async throws -> [Track] {
        var body = webRemixContext()
        body["browseId"] = item.browseId
        let json = try await post(path: "browse", body: body)
        var shelves: [[String: Any]] = []
        collectRenderers(json, key: "musicPlaylistShelfRenderer", into: &shelves)
        var tracks: [Track] = []
        for shelf in shelves {
            for content in shelf["contents"] as? [[String: Any]] ?? [] {
                guard let renderer = content["musicResponsiveListItemRenderer"] as? [String: Any],
                      let itemData = renderer["playlistItemData"] as? [String: Any],
                      let videoId = itemData["videoId"] as? String, !videoId.isEmpty else { continue }
                let columns = renderer["flexColumns"] as? [[String: Any]] ?? []
                func columnText(_ index: Int) -> String {
                    guard columns.count > index,
                          let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
                    return runText(column["text"] as? [String: Any])
                }
                var durationText = ""
                if let fixed = renderer["fixedColumns"] as? [[String: Any]], let first = fixed.first,
                   let column = first["musicResponsiveListItemFixedColumnRenderer"] as? [String: Any] {
                    durationText = runText(column["text"] as? [String: Any])
                }
                // The second column can be a whole
                // byline ("Artist \u{2022} Album"); the
                // artist slot takes only its first part.
                let bylineParts = Self.bylineParts(columnText(1))
                let album = columnText(2)
                tracks.append(Track(
                    videoId: videoId,
                    title: Self.cleanedTitle(columnText(0)),
                    artist: bylineParts.first ?? "",
                    album: album.isEmpty ? (bylineParts.count >= 2 ? bylineParts[1] : item.title) : album,
                    durationText: durationText,
                    durationSeconds: Track.parseDuration(durationText),
                    thumbnailURLString: Self.upgradedThumbnailURL(thumbnailString(from: renderer))
                ))
            }
        }
        return tracks.filter { !Self.looksChinese($0) }
    }

    func fetchArtistPage(_ ref: ArtistRef) async throws -> ArtistPageData {
        let json = try await browse(browseId: ref.id)
        var name = ref.name
        var thumb = ref.thumbnailURLString
        var banner = ""
        var headers: [[String: Any]] = []
        collectRenderers(json, key: "musicImmersiveHeaderRenderer", into: &headers)
        if headers.isEmpty {
            collectRenderers(json, key: "musicVisualHeaderRenderer", into: &headers)
        }
        if let header = headers.first {
            let t = runText(header["title"] as? [String: Any])
            if !t.isEmpty { name = t }
            // The immersive header's thumbnail is the wide
            // banner (up to 1440x600) — the artist page's
            // hero image, taken at its native size (the
            // square thumbnail rewrite would shrink it).
            let th = wideThumbnailString(from: header)
            if !th.isEmpty { banner = th }
        }
        // Top songs: the shelf titled 人気曲 when several
        // shelves exist, otherwise the first shelf.
        var songs: [Track] = []
        var shelves: [[String: Any]] = []
        collectRenderers(json, key: "musicShelfRenderer", into: &shelves)
        let songShelf = shelves.first(where: { runText($0["title"] as? [String: Any]).contains("人気曲") }) ?? shelves.first
        if let shelf = songShelf, let contents = shelf["contents"] as? [[String: Any]] {
            for entry in contents {
                if let renderer = entry["musicResponsiveListItemRenderer"] as? [String: Any],
                   let track = parseSongRenderer(renderer) {
                    songs.append(track)
                }
            }
        }
        // Releases come in titled carousels (アルバム /
        // シングルと EP / 動画 /...). Split albums and
        // singles into their own sections like the
        // reference; the old code lumped every two-row item
        // on the page into "albums".
        var albums: [ReleaseItem] = []
        var singles: [ReleaseItem] = []
        var carousels: [[String: Any]] = []
        collectRenderers(json, key: "musicCarouselShelfRenderer", into: &carousels)
        for carousel in carousels {
            let header = (carousel["header"] as? [String: Any])?["musicCarouselShelfBasicHeaderRenderer"] as? [String: Any]
            let sectionTitle = runText(header?["title"] as? [String: Any])
            var items: [ReleaseItem] = []
            for entry in carousel["contents"] as? [[String: Any]] ?? [] {
                if let renderer = entry["musicTwoRowItemRenderer"] as? [String: Any],
                   let item = parseTwoRowItem(renderer), !item.browseId.isEmpty {
                    items.append(item)
                }
            }
            if sectionTitle.contains("アルバム") {
                albums.append(contentsOf: items)
            } else if sectionTitle.contains("シングル") {
                singles.append(contentsOf: items)
            }
        }
        if albums.isEmpty && singles.isEmpty {
            // Fallback for page shapes without titled
            // carousels: every two-row release on the page.
            var twoRows: [[String: Any]] = []
            collectRenderers(json, key: "musicTwoRowItemRenderer", into: &twoRows)
            for renderer in twoRows {
                if let item = parseTwoRowItem(renderer), !item.browseId.isEmpty {
                    albums.append(item)
                }
            }
        }
        return ArtistPageData(name: name, thumbnailURLString: thumb, bannerURLString: banner, songs: songs, albums: albums, singles: singles)
    }

    /// Album-filtered search for a raw query: every album
    /// candidate, best first, deduplicated.
    func searchAlbums(query: String) async throws -> [ReleaseItem] {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQIYAWoKEAoQAxAEEAUQCg=="
        let json = try await post(path: "search", body: body)
        var renderers: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
        var candidates: [ReleaseItem] = []
        var seen = Set<String>()
        for renderer in renderers {
            guard let nav = renderer["navigationEndpoint"] as? [String: Any],
                  let browseEndpoint = nav["browseEndpoint"] as? [String: Any],
                  let browseId = browseEndpoint["browseId"] as? String, !browseId.isEmpty,
                  seen.insert(browseId).inserted,
                  let columns = renderer["flexColumns"] as? [[String: Any]], !columns.isEmpty,
                  let first = columns[0]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any]
            else { continue }
            let albumTitle = runText(first["text"] as? [String: Any])
            if albumTitle.isEmpty { continue }
            var subtitle = ""
            if columns.count > 1,
               let second = columns[1]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] {
                subtitle = runText(second["text"] as? [String: Any])
            }
            candidates.append(ReleaseItem(browseId: browseId, title: albumTitle, subtitle: subtitle, thumbnailURLString: thumbnailString(from: renderer)))
        }
        return candidates
    }

    /// Tracks YouTube Music search never surfaces,
    /// found by digging album tracklists. Some catalog
    /// tracks are missing from search entirely (the
    /// example: クリープハイプ
    /// 「風にふかれて」 sits in its album but no search
    /// returns it). The iTunes Search API indexes them,
    /// so: take its exact-title candidates that the
    /// song search missed, find each candidate's album
    /// on YouTube Music, and pull the matching track
    /// out of the album page. Greyed (Premium-only)
    /// tracks are kept, flagged unavailable.
    private var digCache: [String: [Track]] = [:]
    private let digCacheLock = NSLock()

    func digAlbumTracks(query: String, existing: [Track]) async -> [Track] {
        digCacheLock.lock()
        let cached = digCache[query]
        digCacheLock.unlock()
        if let cached { return cached }

        let queryNorm = LyricsClient.normalizedForMatch(query)
        guard queryNorm.count >= 2,
              var components = URLComponents(string: "https://itunes.apple.com/search")
        else { return [] }
        components.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "country", value: "JP"),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "15")
        ]
        guard let url = components.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]]
        else { return [] }

        struct Candidate { var title: String; var artist: String; var album: String }
        var candidates: [Candidate] = []
        var seenKeys = Set<String>()
        for result in results {
            guard let title = result["trackName"] as? String,
                  let artist = result["artistName"] as? String,
                  let album = result["collectionName"] as? String
            else { continue }
            let titleNorm = LyricsClient.normalizedForMatch(title)
            let artistNorm = LyricsClient.normalizedForMatch(artist)
            guard titleNorm.count >= 2, queryNorm.contains(titleNorm) else { continue }
            // Already in the song results: nothing to dig.
            let alreadyThere = existing.contains { track in
                LyricsClient.normalizedForMatch(track.title) == titleNorm
                    && Self.artistAgrees(track.displayArtist, artist)
            }
            if alreadyThere { continue }
            guard seenKeys.insert(titleNorm + "|" + artistNorm).inserted else { continue }
            candidates.append(Candidate(title: title, artist: artist, album: album))
            if candidates.count >= 6 { break }
        }
        guard !candidates.isEmpty else {
            digCacheLock.lock(); digCache[query] = []; digCacheLock.unlock()
            return []
        }

        let existingIds = Set(existing.map(\.videoId))
        let found: [(Int, Track)] = await withTaskGroup(of: (Int, Track)?.self) { group in
            for (index, candidate) in candidates.enumerated() {
                group.addTask {
                    guard let albums = try? await self.searchAlbums(
                        query: "\(candidate.album) \(candidate.artist)"),
                          !albums.isEmpty
                    else { return nil }
                    // Only the named album itself: the
                    // old fallback took the first album
                    // result whatever it was, then its
                    // same-titled track, so search could
                    // surface a different recording
                    // under the wanted title.
                    let albumNorm = LyricsClient.normalizedForMatch(
                        Self.releaseBaseTitle(candidate.album))
                    guard let item = albums.first(where: {
                        LyricsClient.normalizedForMatch(
                            Self.releaseBaseTitle($0.title)) == albumNorm
                    }), let page = try? await self.fetchAlbumPage(item),
                          page.artist.isEmpty
                            || Self.artistAgrees(page.artist, candidate.artist)
                    else { return nil }
                    let titleNorm = LyricsClient.normalizedForMatch(candidate.title)
                    guard let track = page.tracks.first(where: {
                        LyricsClient.normalizedForMatch($0.title) == titleNorm
                            && !Self.carriesVariant(
                                $0.title + " " + item.title,
                                original: candidate.title + " " + candidate.album)
                    }), !existingIds.contains(track.videoId)
                    else { return nil }
                    return (index, track)
                }
            }
            var collected: [(Int, Track)] = []
            for await result in group {
                if let result { collected.append(result) }
            }
            return collected.sorted { $0.0 < $1.0 }
        }
        var dug: [Track] = []
        var dugIds = Set<String>()
        for (_, track) in found where dugIds.insert(track.videoId).inserted {
            dug.append(track)
        }
        digCacheLock.lock(); digCache[query] = dug; digCacheLock.unlock()
        return dug
    }

    /// Album-filtered search; returns the best title match.
    func searchAlbum(title: String, artist: String) async throws -> ReleaseItem? {
        let candidates = try await searchAlbums(query: artist.isEmpty ? title : "\(title) \(artist)")
        let wanted = title.lowercased()
        let wantedArtist = artist.lowercased()
        let matching = candidates.filter {
            wantedArtist.isEmpty || $0.subtitle.lowercased().contains(wantedArtist)
        }
        if let exact = matching.first(where: { $0.title.lowercased() == wanted }) { return exact }
        if let partial = matching.first(where: { $0.title.lowercased().contains(wanted) || wanted.contains($0.title.lowercased()) }) { return partial }
        return nil
    }

    /// The release page to open from a track: the
    /// track's own release. A stored album name
    /// that names a release of its own -- an album
    /// title, or a single carrying its edition
    /// tail -- is the release the track came from,
    /// so a single version stays on that single
    /// even when a later album also contains the
    /// song. A stored name that is only the song
    /// title itself, or no stored name at all,
    /// does not say which release the track came
    /// from; a one-track page holding this very
    /// video is then only the advance single, so
    /// those tracks get the containing-album
    /// lookup -- the iTunes catalogue names the
    /// collection for the exact song and artist --
    /// adopted only after its YouTube Music page
    /// is fetched and shown to actually contain
    /// this track among several, under the same
    /// artist. Only the earliest such collection
    /// is ever adopted -- never the fullest, which
    /// put later best-of albums first -- and a
    /// tied or unverified choice keeps the direct
    /// match. Opening a single itself (search
    /// results, the artist page's singles
    /// carousel) never comes through here.
    private var containingAlbumCache: [String: ReleaseItem] = [:]
    private let containingAlbumCacheLock = NSLock()

    func albumPageItem(for track: Track) async -> ReleaseItem? {
        let artist = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        let storedAlbum = track.displayAlbum
        let albumName = storedAlbum.isEmpty ? track.title : storedAlbum
        let titleNorm = LyricsClient.normalizedForMatch(track.title)
        let artistNorm = LyricsClient.normalizedForMatch(artist)

        func artistMatches(_ candidate: String) -> Bool {
            if artistNorm.isEmpty { return true }
            return Self.artistAgrees(candidate, artist)
        }
        // A page only counts as this track's album
        // when it actually holds this track: the
        // same video, or the same title at (nearly)
        // the same length under the same artist. A
        // same-named song, a live take or another
        // edition's recording does not verify, and
        // an unverified page is never opened --
        // opening the single is better than opening
        // a completely different album.
        func pageHoldsTrack(_ page: AlbumPageData) -> Bool {
            if page.tracks.contains(where: { $0.videoId == track.videoId }) {
                return true
            }
            guard artistMatches(page.artist) else { return false }
            return page.tracks.contains { candidate in
                guard LyricsClient.normalizedForMatch(candidate.title) == titleNorm
                    || Self.baseTitleForMatch(candidate.title, artistName: artist)
                        == Self.baseTitleForMatch(track.title, artistName: artist)
                else { return false }
                if track.durationSeconds > 0, candidate.durationSeconds > 0 {
                    return abs(candidate.durationSeconds - track.durationSeconds) <= 4
                }
                return true
            }
        }
        func verifiedCandidate(named name: String, requireMultiTrack: Bool = false) async -> (item: ReleaseItem, holdsVideo: Bool, trackCount: Int)? {
            let nameNorm = LyricsClient.normalizedForMatch(Self.releaseBaseTitle(name))
            guard let candidates = try? await searchAlbums(
                query: "\(name) \(artist)") else { return nil }
            // The track's own release first: an exact
            // full-title match ("Brand New - Single"
            // for a single-named track) ahead of a
            // same-base-name release of another kind,
            // so the single is not crowded out of the
            // checked prefix by album editions.
            let ordered = candidates.sorted { a, b in
                func score(_ item: ReleaseItem) -> Int {
                    var value = 0
                    if LyricsClient.normalizedForMatch(item.title)
                        == LyricsClient.normalizedForMatch(name) { value += 2 }
                    if item.subtitle.contains("シングル")
                        == name.lowercased().contains("single") { value += 1 }
                    return value
                }
                return score(a) > score(b)
            }
            var firstVerified: (item: ReleaseItem, trackCount: Int)?
            for candidate in ordered.prefix(5) where
                LyricsClient.normalizedForMatch(Self.releaseBaseTitle(candidate.title)) == nameNorm {
                let bylineArtist = Self.parseAlbumByline(candidate.subtitle).artist
                guard bylineArtist.isEmpty || artistMatches(bylineArtist) else { continue }
                guard let page = try? await fetchAlbumPage(candidate),
                      page.tracks.count > 1 || !requireMultiTrack,
                      pageHoldsTrack(page)
                else { continue }
                // The page holding this very video is
                // the track's own release; a same-title
                // page holding only a same-length take
                // (the album version of a single's song)
                // is kept only if no own release shows.
                if page.tracks.contains(where: { $0.videoId == track.videoId }) {
                    return (candidate, true, page.tracks.count)
                }
                if firstVerified == nil {
                    firstVerified = (candidate, page.tracks.count)
                }
            }
            return firstVerified.map { ($0.item, false, $0.trackCount) }
        }

        // The track's own release first, verified on
        // its page. A stored album name that names a
        // release of its own -- an album title, or a
        // single carrying its edition tail -- opens
        // as-is, so a single version stays on that
        // single instead of jumping to a later album
        // containing the song. A stored name that is
        // only the song title itself, or no stored
        // name at all, does not say which release
        // the track came from: a one-track page
        // holding this very video is then just the
        // advance single, and the containing-album
        // lookup below gets to name the multi-track
        // release the song belongs to. A multi-track
        // direct match always opens as-is, and the
        // single remains the fallback when no
        // containing album verifies.
        let storedTrimmed = storedAlbum.trimmingCharacters(in: .whitespaces)
        let storedHasEditionTail =
            Self.releaseBaseTitle(storedTrimmed) != storedTrimmed
        let storedBase = Self.baseTitleForMatch(
            Self.releaseBaseTitle(storedAlbum), artistName: artist)
        let songBase = Self.baseTitleForMatch(track.title, artistName: artist)
        let storedNamesRelease = !storedTrimmed.isEmpty
            && (storedHasEditionTail || storedBase != songBase)
        let direct = await verifiedCandidate(named: albumName)
        if let direct, direct.trackCount > 1 || storedNamesRelease {
            return direct.item
        }
        containingAlbumCacheLock.lock()
        let cached = containingAlbumCache[track.videoId]
        containingAlbumCacheLock.unlock()
        if let cached { return cached }

        // Candidate containing collections from the
        // iTunes catalogue: exact song, agreeing
        // artist, more than one track. The earliest
        // such collection wins, never the fullest:
        // sorting by track count put best-of and
        // compilation albums first (In the Morning
        // resolved to a later best album instead of
        // the 2017 album that first contained it),
        // which is how a completely different album
        // opened. The original album is the earliest
        // multi-track collection; compilations come
        // years later. If two different collections
        // are effectively tied for earliest, the
        // choice is not confident and the single
        // stays.
        var collections: [(name: String, releaseDate: Date)] = []
        if var components = URLComponents(string: "https://itunes.apple.com/search") {
            components.queryItems = [
                URLQueryItem(name: "term", value: "\(track.title) \(artist)"),
                URLQueryItem(name: "country", value: "JP"),
                URLQueryItem(name: "media", value: "music"),
                URLQueryItem(name: "entity", value: "song"),
                URLQueryItem(name: "limit", value: "50")
            ]
            if let url = components.url,
               let (data, _) = try? await URLSession.shared.data(from: url),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]] {
                let formatter = ISO8601DateFormatter()
                var seen = Set<String>()
                for result in results {
                    guard let name = result["trackName"] as? String,
                          let resultArtist = result["artistName"] as? String,
                          let collection = result["collectionName"] as? String,
                          LyricsClient.normalizedForMatch(name) == titleNorm
                            || Self.baseTitleForMatch(name, artistName: resultArtist)
                                == songBase,
                          artistMatches(resultArtist)
                    else { continue }
                    if let collectionArtist = result["collectionArtistName"] as? String,
                       !collectionArtist.isEmpty,
                       !artistMatches(collectionArtist) {
                        continue
                    }
                    let count = (result["trackCount"] as? NSNumber)?.intValue ?? 0
                    let base = Self.releaseBaseTitle(collection)
                    let baseNorm = LyricsClient.normalizedForMatch(base)
                    guard count > 1,
                          baseNorm != titleNorm,
                          !baseNorm.contains("instrumental"),
                          !baseNorm.contains("karaoke"),
                          seen.insert(baseNorm).inserted,
                          let dateText = result["releaseDate"] as? String,
                          let releaseDate = formatter.date(from: dateText)
                    else { continue }
                    collections.append((base, releaseDate))
                }
                collections.sort { $0.releaseDate < $1.releaseDate }
            }
        }

        if let earliest = collections.first {
            let tied = collections.dropFirst().contains {
                $0.releaseDate.timeIntervalSince(earliest.releaseDate) < 31 * 24 * 3600
            }
            if !tied,
               let candidate = await verifiedCandidate(named: earliest.name, requireMultiTrack: true) {
                containingAlbumCacheLock.lock()
                containingAlbumCache[track.videoId] = candidate.item
                containingAlbumCacheLock.unlock()
                return candidate.item
            }
        }
        return direct?.item
    }

    /// A release title without its edition tail
    /// ("TRUE - Single" -> "TRUE", "Juliet" stays),
    /// so the same release in another edition
    /// compares equal.
    private static func releaseBaseTitle(_ title: String) -> String {
        var base = title.trimmingCharacters(in: .whitespaces)
        for tail in [" - Single", " - EP", " (Single)", " (EP)"] {
            if base.lowercased().hasSuffix(tail.lowercased()) {
                base = String(base.dropLast(tail.count))
                    .trimmingCharacters(in: .whitespaces)
                break
            }
        }
        return base
    }

    /// The album cover art for a track, resolved through the
    /// album page. Used when a track's own image is a video (MV)
    /// still rather than the album artwork.
    /// Artwork for a search-tab genre card:
    /// an official YouTube Music playlist's cover when one
    /// exists for the genre, otherwise the album cover of the
    /// genre's current top hit song.
    func genreArtworkURL(query: String, tokens: [String]) async -> URL? {
        var body = webRemixContext()
        body["query"] = query
        body["params"] = "EgWKAQI4AWoKEAoQAxAEEAUQCg==" // featured (official) playlists
        if let json = try? await post(path: "search", body: body) {
            var renderers: [[String: Any]] = []
            collectRenderers(json, key: "musicResponsiveListItemRenderer", into: &renderers)
            var best: (score: Int, url: String)?
            for renderer in renderers {
                guard let columns = renderer["flexColumns"] as? [[String: Any]], columns.count >= 2 else { continue }
                func columnText(_ index: Int) -> String {
                    guard let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
                    return runText(column["text"] as? [String: Any])
                }
                let title = columnText(0)
                let byline = columnText(1)
                guard byline.contains("YouTube") else { continue }
                var score = 50
                for token in tokens where title.localizedCaseInsensitiveContains(token) {
                    score += 30
                }
                let thumb = thumbnailString(from: renderer)
                if !thumb.isEmpty, best == nil || score > best!.score {
                    best = (score, thumb)
                }
            }
            if let best, let url = URL(string: best.url) { return url }
        }
        if let songs = try? await searchSongs(query: query), let top = songs.first {
            if let album = await albumArtworkURL(for: top), let url = URL(string: album) { return url }
            if top.thumbnailURLString.contains("ytimg.com") { return nil }
            return URL(string: top.thumbnailURLString)
        }
        return nil
    }

    private var albumArtworkCache: [String: String] = [:]
    private var albumArtworkTasks: [String: Task<String?, Never>] = [:]
    private let albumArtworkLock = NSLock()

    /// Resolved album artwork, cached and shared
    /// between every row asking for the same track
    /// at once, so a list of video-still tracks
    /// resolves each jacket once instead of once
    /// per appearance.
    func albumArtworkURL(for track: Track) async -> String? {
        let key = track.videoId + "|" + track.displayAlbum
            + "|" + track.displayArtist
        albumArtworkLock.lock()
        if let cached = albumArtworkCache[key] {
            albumArtworkLock.unlock()
            return cached
        }
        if let running = albumArtworkTasks[key] {
            albumArtworkLock.unlock()
            return await running.value
        }
        let task = Task<String?, Never> {
            await self.resolveAlbumArtworkURL(for: track)
        }
        albumArtworkTasks[key] = task
        albumArtworkLock.unlock()
        let resolved = await task.value
        albumArtworkLock.lock()
        if let resolved {
            albumArtworkCache[key] = resolved
        }
        albumArtworkTasks[key] = nil
        albumArtworkLock.unlock()
        return resolved
    }

    private func resolveAlbumArtworkURL(for track: Track) async -> String? {
        let artist = track.displayArtist.isEmpty
            ? track.artist : track.displayArtist
        // The stored album names the release the
        // track came from; a single whose album
        // field is missing or unusable is looked up
        // under its own title as well.
        var names: [String] = []
        for name in [track.displayAlbum, track.title]
        where !name.isEmpty && !names.contains(name) {
            names.append(name)
        }
        var artists: [String] = []
        for name in [artist, track.shownArtist]
        where !name.isEmpty && !artists.contains(name) {
            artists.append(name)
        }
        if artists.isEmpty { artists = [""] }
        for name in names {
            for candidateArtist in artists {
                guard let item = try? await searchAlbum(
                        title: name, artist: candidateArtist),
                      let page = try? await fetchAlbumPage(item),
                      !page.thumbnailURLString.isEmpty,
                      !page.thumbnailURLString.contains("ytimg.com")
                else { continue }
                return page.thumbnailURLString
            }
        }
        return nil
    }

    func fetchAlbumPage(_ item: ReleaseItem) async throws -> AlbumPageData {
        let json = try await browse(browseId: item.browseId)
        var title = item.title
        var artist = ""
        var year = ""
        var thumb = item.thumbnailURLString
        var headers: [[String: Any]] = []
        collectRenderers(json, key: "musicDetailHeaderRenderer", into: &headers)
        if let header = headers.first {
            let t = runText(header["title"] as? [String: Any])
            if !t.isEmpty { title = t }
            let subtitle = runText(header["subtitle"] as? [String: Any])
            let parsed = Self.parseAlbumByline(subtitle)
            artist = parsed.artist
            year = parsed.year
            if let thumbRenderer = header["thumbnail"] as? [String: Any],
               let cropped = thumbRenderer["croppedSquareThumbnailRenderer"] as? [String: Any],
               let thumbDict = cropped["thumbnail"] as? [String: Any],
               let thumbs = thumbDict["thumbnails"] as? [[String: Any]],
               let last = thumbs.last, let url = last["url"] as? String {
                thumb = Self.upgradedThumbnailURL(url)
            }
        }
        // Current browse responses carry a responsive
        // header instead of the old detail header: its
        // subtitle is only the type word and the year
        // ("シングル • 2026年"), and the artist's name
        // lives in the strapline. Without this, the
        // name never reached the page and the byline
        // fragment ended up shown as the artist (the
        // report; verified against
        // the live response for the Brand New single).
        var responsiveHeaders: [[String: Any]] = []
        collectRenderers(json, key: "musicResponsiveHeaderRenderer", into: &responsiveHeaders)
        if let header = responsiveHeaders.first {
            let t = runText(header["title"] as? [String: Any])
            if !t.isEmpty { title = t }
            if artist.isEmpty,
               let strapline = header["straplineTextOne"] as? [String: Any] {
                let name = runText(strapline)
                if !name.isEmpty { artist = name }
            }
            let parsed = Self.parseAlbumByline(runText(header["subtitle"] as? [String: Any]))
            if artist.isEmpty, !parsed.artist.isEmpty { artist = parsed.artist }
            if year.isEmpty, !parsed.year.isEmpty { year = parsed.year }
            if let thumbRenderer = header["thumbnail"] as? [String: Any],
               let musicThumb = thumbRenderer["musicThumbnailRenderer"] as? [String: Any],
               let thumbDict = musicThumb["thumbnail"] as? [String: Any],
               let thumbs = thumbDict["thumbnails"] as? [[String: Any]],
               let last = thumbs.last, let url = last["url"] as? String {
                thumb = Self.upgradedThumbnailURL(url)
            }
        }
        if artist.isEmpty {
            // The list byline carries the type word and
            // the year as well; only the name is the
            // artist (the screenshot showed the
            // whole byline in the artist slot). Never
            // the raw subtitle: when it holds no name
            // ("シングル • 2026年"), the fragment is
            // worse than an empty artist.
            let parsed = Self.parseAlbumByline(item.subtitle)
            artist = parsed.artist
            if year.isEmpty { year = parsed.year }
        }
        var tracks: [Track] = []
        var shelves: [[String: Any]] = []
        collectRenderers(json, key: "musicShelfRenderer", into: &shelves)
        if let shelf = shelves.first, let contents = shelf["contents"] as? [[String: Any]] {
            for entry in contents {
                guard let renderer = entry["musicResponsiveListItemRenderer"] as? [String: Any],
                      var track = parseSongRenderer(renderer, includeUnavailable: true) else { continue }
                if track.durationText.isEmpty,
                   let fixed = renderer["fixedColumns"] as? [[String: Any]],
                   let firstFixed = fixed.first?["musicResponsiveListItemFixedColumnRenderer"] as? [String: Any] {
                    let duration = runText(firstFixed["text"] as? [String: Any])
                    if !duration.isEmpty {
                        track = Track(videoId: track.videoId, title: track.title,
                                      artist: track.artist, album: track.album,
                                      durationText: duration,
                                      durationSeconds: Track.parseDuration(duration),
                                      thumbnailURLString: track.thumbnailURLString,
                                      isUnavailable: track.isUnavailable)
                    }
                }
                // Album-page rows often carry no byline of
                // their own: without this backfill the track
                // reaches the player with an empty artist and
                // the artist name simply never shows (the
                // Carrying Happiness report — it only
                // got filled on the duration-fix path above).
                track = Track(videoId: track.videoId, title: track.title,
                              artist: track.artist.isEmpty ? artist : track.artist,
                              album: track.album.isEmpty ? title : track.album,
                              durationText: track.durationText,
                              durationSeconds: track.durationSeconds,
                              thumbnailURLString: (track.thumbnailURLString.isEmpty || track.thumbnailURLString.contains("ytimg.com")) && !thumb.isEmpty && !thumb.contains("ytimg.com") ? thumb : track.thumbnailURLString,
                              isUnavailable: track.isUnavailable)
                tracks.append(track)
            }
        }
        // The album's editorial description, when the
        // browse carries one: a description shelf, or the
        // detail header's own description field.
        var albumDescription = ""
        var descShelves: [[String: Any]] = []
        collectRenderers(json, key: "musicDescriptionShelfRenderer", into: &descShelves)
        if let shelf = descShelves.first,
           let desc = shelf["description"] as? [String: Any] {
            albumDescription = runText(desc)
        }
        if albumDescription.isEmpty, let header = headers.first,
           let desc = header["description"] as? [String: Any] {
            albumDescription = runText(desc)
        }
        return AlbumPageData(title: title, artist: artist, year: year, thumbnailURLString: thumb.contains("ytimg.com") ? "" : thumb, tracks: tracks, description: albumDescription)
    }
}
// MARK: - PO token (BotGuard) support
// YouTube serves only about the first megabyte of a media file to requests
// carrying no proof-of-origin token; past that, googlevideo answers 403.
// The token is minted by running Google's BotGuard program inside a hidden
// WKWebView (the BgUtils flow): Create -> runBotGuard -> GenerateIT ->
// createPoTokenMinter -> obtainPoToken per identifier. The session token
// (bound to the visitor id) goes into the player request as
// serviceIntegrityDimensions.poToken; the video token (bound to the
// videoId) goes onto the media URL as the `pot` query parameter.

@MainActor
final class PoTokenService: NSObject {
    static let shared = PoTokenService()

    private static let apiKey = "AIzaSyDyT5W0Jh49F30Pqqtyfdf7pDLFKLJoAnw"
    private static let requestKey = "O43z0dpjhgX20SCx4KAo"
    private static let createURL = URL(string: "https://www.youtube.com/api/jnn/v1/Create")!
    private static let generateITURL = URL(string: "https://www.youtube.com/api/jnn/v1/GenerateIT")!
    // The BotGuard page runs in iOS WebKit, so it presents as iOS Safari:
    // a desktop Chrome UA on a WebKit runtime is an incoherent fingerprint
    // and produces tokens googlevideo does not trust.
    private static let desktopUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_3 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.3 Mobile/15E148 Safari/604.1"

    private var webView: WKWebView?
    private var loadContinuation: CheckedContinuation<Void, Error>?
    private var sessionVisitor: String?
    private var sessionToken: String?
    private var integrityExpiresAt = Date.distantPast
    private var videoTokens: [String: String] = [:]
    /// Last failure point or success milestone, surfaced in playback errors
    /// so an on-device failure says where the token flow stopped.
    private(set) var lastDiagnostic = "PO token not attempted yet"

    private override init() { super.init() }

    /// Session + video tokens for one track, or nil when minting failed
    /// (callers then proceed without a token and surface whatever error
    /// playback returns).
    func tokens(videoId: String, visitorData: String) async -> (session: String, video: String)? {
        do {
            return try await Self.withTimeout(seconds: 40) {
                try await self.build(videoId: videoId, visitorData: visitorData)
            }
        } catch {
            lastDiagnostic = "PO failed: \(error.localizedDescription)"
            reset()
            return nil
        }
    }

    private func build(videoId: String, visitorData: String) async throws -> (session: String, video: String) {
        try await ensureSession(visitorData: visitorData)
        guard let session = sessionToken else { throw PoTokenFailure.failed("no session token") }
        if let cached = videoTokens[videoId] { return (session, cached) }
        let video = try await mint(identifier: videoId)
        videoTokens[videoId] = video
        return (session, video)
    }

    private static func withTimeout<T>(seconds: TimeInterval, operation: @escaping @MainActor () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw PoTokenFailure.failed("PO token timed out")
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    // MARK: Session setup

    private func ensureSession(visitorData: String) async throws {
        if webView != nil, sessionVisitor == visitorData, sessionToken != nil, Date() < integrityExpiresAt {
            return
        }
        reset()
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.mediaTypesRequiringUserActionForPlayback = .all
        let view = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: configuration)
        view.customUserAgent = Self.desktopUA
        view.navigationDelegate = self
        view.isUserInteractionEnabled = false
        view.alpha = 0.01
        attachToWindow(view)
        webView = view
        try await loadPage(view)
        let challengeBody = try await botguardRequest(Self.createURL, body: [Self.requestKey])
        let challenge = try Self.parseChallengeData(challengeBody)
        let response = try await callJS(
            """
            const result = await runBotGuard(data);
            window.webPoSignalOutput = result.webPoSignalOutput;
            return result.botguardResponse;
            """,
            arguments: ["data": challenge]
        )
        guard let botguardResponse = response as? String, !botguardResponse.isEmpty else {
            throw PoTokenFailure.failed("BotGuard produced no response")
        }
        let integrityBody = try await botguardRequest(Self.generateITURL, body: [Self.requestKey, botguardResponse])
        let (tokenBytes, lifetime) = try Self.parseIntegrityTokenData(integrityBody)
        integrityExpiresAt = Date().addingTimeInterval(TimeInterval(max(lifetime - 600, 60)))
        _ = try await callJS(
            """
            await createPoTokenMinter(window.webPoSignalOutput, new Uint8Array(token));
            return true;
            """,
            arguments: ["token": tokenBytes.map(Int.init)]
        )
        // The session (streaming) token is minted first, before any video token.
        sessionToken = try await mint(identifier: visitorData)
        sessionVisitor = visitorData
        lastDiagnostic = "PO session token minted"
    }

    private func mint(identifier: String) async throws -> String {
        let result = try await callJS(
            """
            const token = await obtainPoToken(new Uint8Array(identifier));
            return Array.from(token);
            """,
            arguments: ["identifier": Array(identifier.utf8).map(Int.init)]
        )
        guard let numbers = result as? [NSNumber], !numbers.isEmpty else {
            throw PoTokenFailure.failed("obtainPoToken returned no bytes")
        }
        return Self.tokenString(numbers.map { UInt8(truncatingIfNeeded: $0.intValue) })
    }

    private func callJS(_ body: String, arguments: [String: Any]) async throws -> Any? {
        guard let view = webView else { throw PoTokenFailure.failed("no web view") }
        do {
            return try await view.callAsyncJavaScript(body, arguments: arguments, in: nil, contentWorld: .page)
        } catch {
            let nsError = error as NSError
            let detail = nsError.userInfo["WKJavaScriptExceptionMessage"] as? String ?? nsError.localizedDescription
            throw PoTokenFailure.failed("BotGuard page error: \(detail)")
        }
    }

    private func loadPage(_ view: WKWebView) async throws {
        let watchdog = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            self.resumeLoad(with: .failure(PoTokenFailure.failed("BotGuard page load timed out")))
        }
        defer { watchdog.cancel() }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.loadContinuation = continuation
            view.loadHTMLString(Self.pageHTML, baseURL: URL(string: "https://www.youtube.com"))
        }
    }

    private func resumeLoad(with result: Result<Void, Error>) {
        guard let continuation = loadContinuation else { return }
        loadContinuation = nil
        continuation.resume(with: result)
    }

    private func attachToWindow(_ view: WKWebView) {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        window?.addSubview(view)
    }

    /// Drops the minted session so the next request builds a new
    /// one from scratch, the state a fresh launch starts from.
    func invalidate() {
        reset()
    }

    private func reset() {
        webView?.stopLoading()
        webView?.navigationDelegate = nil
        webView?.removeFromSuperview()
        webView = nil
        sessionVisitor = nil
        sessionToken = nil
        integrityExpiresAt = .distantPast
        videoTokens = [:]
        resumeLoad(with: .failure(PoTokenFailure.failed("session reset")))
    }

    // MARK: BotGuard HTTP

    private func botguardRequest(_ url: URL, body: [String]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue(Self.desktopUA, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json+protobuf", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("grpc-web-javascript/0.1", forHTTPHeaderField: "x-user-agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200, !data.isEmpty else {
            throw PoTokenFailure.failed("BotGuard endpoint answered \(code)")
        }
        return data
    }

    // MARK: Wire format parsing

    enum PoTokenFailure: LocalizedError {
        case failed(String)
        var errorDescription: String? {
            switch self { case .failed(let message): return message }
        }
    }

    /// The raw Create response into the object runBotGuard takes. The
    /// challenge is either plain or scrambled (base64, each byte shifted
    /// by 97); the fields are positional.
    static func parseChallengeData(_ raw: Data) throws -> [String: Any] {
        guard let scrambled = try JSONSerialization.jsonObject(with: raw) as? [Any] else {
            throw PoTokenFailure.failed("Create response is not an array")
        }
        let challenge: [Any]
        if scrambled.count > 1, let encoded = scrambled[1] as? String {
            let bytes = try base64Bytes(encoded).map { $0 &+ 97 }
            guard let inner = try JSONSerialization.jsonObject(with: Data(bytes)) as? [Any] else {
                throw PoTokenFailure.failed("descrambled challenge is not an array")
            }
            challenge = inner
        } else if let plain = scrambled.first as? [Any] {
            challenge = plain
        } else {
            throw PoTokenFailure.failed("no challenge in Create response")
        }
        guard challenge.count > 7,
              let messageId = challenge[0] as? String,
              let interpreterHash = challenge[3] as? String,
              let program = challenge[4] as? String,
              let globalName = challenge[5] as? String,
              let experiments = challenge[7] as? String
        else { throw PoTokenFailure.failed("challenge is missing fields") }
        let safeScript = (challenge[1] as? [Any])?.first { $0 is String } as? String
        let trustedURL = (challenge[2] as? [Any])?.first { $0 is String } as? String
        var interpreter: [String: Any] = [:]
        if let safeScript { interpreter["privateDoNotAccessOrElseSafeScriptWrappedValue"] = safeScript }
        if let trustedURL { interpreter["privateDoNotAccessOrElseTrustedResourceUrlWrappedValue"] = trustedURL }
        return [
            "messageId": messageId,
            "interpreterJavascript": interpreter,
            "interpreterHash": interpreterHash,
            "program": program,
            "globalName": globalName,
            "clientExperimentsStateBlob": experiments
        ]
    }

    static func parseIntegrityTokenData(_ raw: Data) throws -> (token: [UInt8], lifetimeSeconds: Int) {
        guard let array = try JSONSerialization.jsonObject(with: raw) as? [Any], array.count > 1,
              let token = array[0] as? String
        else { throw PoTokenFailure.failed("GenerateIT response has no token") }
        let lifetime: Int
        if let number = array[1] as? NSNumber {
            lifetime = number.intValue
        } else if let text = array[1] as? String, let value = Int(text) {
            lifetime = value
        } else {
            throw PoTokenFailure.failed("GenerateIT response has no lifetime")
        }
        return (try base64Bytes(token), lifetime)
    }

    /// A minted token in YouTube's web-safe base64 (padding kept).
    static func tokenString(_ bytes: [UInt8]) -> String {
        Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
    }

    /// Decodes YouTube's base64 variant (`-`/`_` alphabet, `.` as padding).
    static func base64Bytes(_ text: String) throws -> [UInt8] {
        var standard = text
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
            .replacingOccurrences(of: ".", with: "=")
        let remainder = standard.count % 4
        if remainder != 0 { standard += String(repeating: "=", count: 4 - remainder) }
        guard let data = Data(base64Encoded: standard) else {
            throw PoTokenFailure.failed("cannot base64 decode")
        }
        return Array(data)
    }
}

extension PoTokenService: WKNavigationDelegate {
    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in self.resumeLoad(with: .success(())) }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        Task { @MainActor in self.resumeLoad(with: .failure(error)) }
    }

    nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        Task { @MainActor in self.resumeLoad(with: .failure(error)) }
    }
}

// MARK: - BotGuard client page

extension PoTokenService {
    /// The BotGuard client page (BgUtils flow). Static HTML with no remote
    /// subresources; loaded with a youtube.com base URL. The Swift side
    /// drives runBotGuard / createPoTokenMinter / obtainPoToken through
    /// callAsyncJavaScript.
    static let pageHTML = """
<!DOCTYPE html>
<html lang="en"><head><title></title><script>
    var bgVmFunctions = null;
    var bgVm = null;
    var bgProgram = null;
    var poTokenMinter = null;

    function loadBotGuard(challengeData) {
      bgVm = window[challengeData.globalName];
      bgProgram = challengeData.program;
      bgVmFunctions = null;

      if (!bgVm)
        throw new Error('[BotGuardClient]: VM not found in the global object');

      if (!bgVm.a)
        throw new Error('[BotGuardClient]: Could not load program');

      var vmFunctionsCallback = function (
        asyncSnapshotFunction,
        shutdownFunction,
        passEventFunction,
        checkCameraFunction
      ) {
        bgVmFunctions = {
          asyncSnapshotFunction: asyncSnapshotFunction,
          shutdownFunction: shutdownFunction,
          passEventFunction: passEventFunction,
          checkCameraFunction: checkCameraFunction
        };
      };

      try {
        bgVm.a(bgProgram, vmFunctionsCallback, true, undefined, function () {}, [ [], [] ]);
      } catch (e) {
        throw new Error('[BotGuardClient]: Failed to execute program: ' + e.message);
      }

      return new Promise(function (resolve, reject) {
        var attempts = 0;
        var maxAttempts = 10000;
        var checkInterval = setInterval(function () {
          if (bgVmFunctions && bgVmFunctions.asyncSnapshotFunction) {
            clearInterval(checkInterval);
            resolve({
              vmFunctions: bgVmFunctions,
              vm: bgVm,
              program: bgProgram
            });
          } else if (attempts >= maxAttempts) {
            clearInterval(checkInterval);
            reject(new Error('[BotGuardClient]: Timeout waiting for asyncSnapshotFunction'));
          }
          attempts++;
        }, 1);
      });
    }

    function snapshot(botguard, args) {
      return new Promise(function (resolve, reject) {
        if (!botguard.vmFunctions || !botguard.vmFunctions.asyncSnapshotFunction) {
          return reject(new Error('[BotGuardClient]: Async snapshot function not found'));
        }

        try {
          botguard.vmFunctions.asyncSnapshotFunction(
            function (response) { resolve(response); },
            [
              args.contentBinding,
              args.signedTimestamp,
              args.webPoSignalOutput,
              args.skipPrivacyBuffer
            ]
          );
        } catch (e) {
          reject(new Error('[BotGuardClient]: Snapshot failed: ' + e.message));
        }
      });
    }

    function runBotGuard(challengeData) {
      var interpreterJavascript = challengeData.interpreterJavascript.privateDoNotAccessOrElseSafeScriptWrappedValue;

      if (interpreterJavascript) {
        new Function(interpreterJavascript)();
      } else {
        throw new Error('[BotGuardClient]: Could not load VM - no interpreter JavaScript');
      }

      var webPoSignalOutput = [];

      return loadBotGuard({
        globalName: challengeData.globalName,
        program: challengeData.program
      }).then(function (botguard) {
        return snapshot(botguard, { webPoSignalOutput: webPoSignalOutput });
      }).then(function (botguardResponse) {
        return { webPoSignalOutput: webPoSignalOutput, botguardResponse: botguardResponse };
      });
    }

    async function createPoTokenMinter(webPoSignalOutput, integrityToken) {
      var getMinter = webPoSignalOutput[0];

      if (!getMinter) {
        throw new Error('PMD:Undefined - webPoSignalOutput[0] is not defined');
      }

      if (typeof getMinter !== 'function') {
        throw new Error('PMD:NotFunction - webPoSignalOutput[0] is not a function, got: ' + typeof getMinter);
      }

      var mintCallback;
      var minterResult = getMinter(integrityToken);
      if (minterResult && typeof minterResult.then === 'function') {
        mintCallback = await minterResult;
      } else {
        mintCallback = minterResult;
      }

      if (!mintCallback) {
        throw new Error('APF:Undefined - mintCallback is undefined');
      }

      if (typeof mintCallback !== 'function') {
        throw new Error('APF:NotFunction - mintCallback is not a function, got: ' + typeof mintCallback);
      }

      poTokenMinter = mintCallback;
    }

    async function obtainPoToken(identifier) {
      if (!poTokenMinter) {
        throw new Error('MNT:NotInit - poTokenMinter was not initialized. Call createPoTokenMinter first.');
      }

      var result;
      var mintResult = poTokenMinter(identifier);
      if (mintResult && typeof mintResult.then === 'function') {
        result = await mintResult;
      } else {
        result = mintResult;
      }

      if (!result) {
        throw new Error('YNJ:Undefined - mint result is undefined');
      }

      if (!(result instanceof Uint8Array)) {
        throw new Error('ODM:Invalid - result is not Uint8Array, got: ' + Object.prototype.toString.call(result));
      }

      return result;
    }
</script></head><body></body></html>
"""
}


// MARK: - YouTube account info

extension InnertubeClient {
    /// After a login, fetch the account's name and
    /// photo from the account menu and store them for
    /// the Settings row and the search tab's icon. The
    /// two values sit in a header renderer somewhere in
    /// the response tree, so they are found by key.
    func fetchYouTubeAccount() async {
        guard YouTubeAuth.shared.isLoggedIn else { return }
        guard let json = try? await post(path: "account/account_menu", body: webRemixContext()) else {
            AppLog.log("アカウント情報の取得に失敗しました（account_menu）")
            return
        }
        var name: String?
        var avatar: String?
        func walk(_ value: Any) {
            if let dict = value as? [String: Any] {
                if name == nil,
                   let runs = (dict["accountName"] as? [String: Any])?["runs"] as? [[String: Any]] {
                    name = runs.compactMap { $0["text"] as? String }.joined()
                }
                if avatar == nil,
                   let photo = dict["accountPhoto"] as? [String: Any],
                   let thumbs = photo["thumbnails"] as? [[String: Any]] {
                    avatar = thumbs.last?["url"] as? String
                }
                for v in dict.values { walk(v) }
            } else if let arr = value as? [Any] {
                for v in arr { walk(v) }
            }
        }
        walk(json)
        if avatar == nil {
            AppLog.log("アカウント情報: 写真が見つかりませんでした（名前: \(name != nil ? "あり" : "なし")）")
        }
        await MainActor.run {
            YouTubeAuth.shared.setAccount(name: name, avatar: avatar.flatMap(URL.init(string:)))
        }
    }
}

// MARK: - YouTube sign-in state

/// The YouTube sign-in, captured by the in-app
/// browser login (SettingsView) as youtube.com
/// cookies and kept in the Keychain. Requests carry
/// the cookies plus a SAPISIDHASH authorization
/// header — the combination YouTube's own web client
/// uses. This is also what gets playback past the
/// "Sign in to confirm you're not a bot" wall that
/// stopped every anonymous client profile on
/// (LOGIN_REQUIRED on all of them).
final class YouTubeAuth: ObservableObject {
    static let shared = YouTubeAuth()

    @Published private(set) var accountName: String?
    @Published private(set) var avatarURL: URL?

    private let service = "com.lyricflow.app.youtube"
    private var cookies: [String: String] = [:]

    var sapisid: String? {
        cookies["SAPISID"] ?? cookies["__Secure-3PAPISID"] ?? cookies["__Secure-1PAPISID"]
    }

    var isLoggedIn: Bool { sapisid != nil }

    private init() {
        cookies = Self.loadCookies(service: service)
        accountName = UserDefaults.standard.string(forKey: "youtubeAccountName")
        if let s = UserDefaults.standard.string(forKey: "youtubeAvatarURL") {
            avatarURL = URL(string: s)
        }
    }

    private static func loadCookies(service: String) -> [String: String] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "cookies",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let dict = try? JSONDecoder().decode([String: String].self, from: data) else {
            return [:]
        }
        return dict
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(cookies) else { return }
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "cookies"
        ]
        SecItemDelete(base as CFDictionary)
        var attrs = base
        attrs[kSecValueData as String] = data
        SecItemAdd(attrs as CFDictionary, nil)
    }

    /// The stored session cookies, for the data
    /// backup file (data migration).
    /// The backup file therefore contains login
    /// credentials; Settings warns about that.
    var cookiesForBackup: [String: String] { cookies }

    func save(cookies newCookies: [String: String]) {
        cookies = newCookies
        persist()
        objectWillChange.send()
    }

    func logout() {
        cookies = [:]
        accountName = nil
        avatarURL = nil
        UserDefaults.standard.removeObject(forKey: "youtubeAccountName")
        UserDefaults.standard.removeObject(forKey: "youtubeAvatarURL")
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "cookies"
        ]
        SecItemDelete(base as CFDictionary)
        objectWillChange.send()
    }

    func setAccount(name: String?, avatar: URL?) {
        // A fetch that came back empty must not wipe
        // what an earlier fetch stored.
        if let name {
            accountName = name
            UserDefaults.standard.set(name, forKey: "youtubeAccountName")
        }
        if let avatar {
            avatarURL = avatar
            UserDefaults.standard.set(avatar.absoluteString, forKey: "youtubeAvatarURL")
        }
    }

    private var cookieHeader: String? {
        guard isLoggedIn else { return nil }
        return cookies.map { "\($0.key)=\($0.value)" }.joined(separator: "; ")
    }

    /// SAPISIDHASH for the music.youtube.com origin:
    /// "SAPISIDHASH <ts>_<sha1(ts + ' ' + sapisid +
    /// ' ' + origin)>".
    private var authorizationHeader: String? {
        guard let sapisid else { return nil }
        let ts = Int(Date().timeIntervalSince1970)
        let hash = SHA1.hexDigest("\(ts) \(sapisid) https://music.youtube.com")
        return "SAPISIDHASH \(ts)_\(hash)"
    }

    /// Adds the sign-in headers to a request; a no-op
    /// while logged out, so anonymous behaviour is
    /// untouched.
    func apply(to request: inout URLRequest) {
        guard isLoggedIn else { return }
        if let cookieHeader {
            request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        }
        if let authorizationHeader {
            request.setValue(authorizationHeader, forHTTPHeaderField: "Authorization")
        }
        request.setValue("0", forHTTPHeaderField: "X-Goog-AuthUser")
        // The SAPISIDHASH is minted for this
        // origin; the web client sends it as the
        // Origin header too, and account-personal
        // pages (mixed_for_you) check it.
        request.setValue("https://music.youtube.com", forHTTPHeaderField: "Origin")
    }
}

// MARK: - SHA-1

/// Minimal SHA-1 (FIPS 180-1), needed for the
/// SAPISIDHASH header: CryptoKit has no SHA-1 and
/// CommonCrypto is not importable from Swift here.
/// Verified against the standard "abc" test vector
/// (a9993e364706816aba3e25717850c26c9cd0d89d).
enum SHA1 {
    static func hexDigest(_ string: String) -> String {
        digest([UInt8](string.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func rol(_ value: UInt32, _ bits: UInt32) -> UInt32 {
        (value << bits) | (value >> (32 - bits))
    }

    static func digest(_ message: [UInt8]) -> [UInt8] {
        var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]
        var msg = message
        let bitLength = UInt64(message.count) * 8
        msg.append(0x80)
        while msg.count % 64 != 56 { msg.append(0) }
        for i in (0..<8).reversed() {
            msg.append(UInt8((bitLength >> UInt64(i * 8)) & 0xff))
        }
        for chunkStart in stride(from: 0, to: msg.count, by: 64) {
            var w = [UInt32](repeating: 0, count: 80)
            for i in 0..<16 {
                let j = chunkStart + i * 4
                w[i] = UInt32(msg[j]) << 24 | UInt32(msg[j + 1]) << 16 | UInt32(msg[j + 2]) << 8 | UInt32(msg[j + 3])
            }
            for i in 16..<80 {
                w[i] = rol(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)
            }
            var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4]
            for i in 0..<80 {
                let f: UInt32
                let k: UInt32
                switch i {
                case 0..<20:
                    f = (b & c) | (~b & d)
                    k = 0x5A827999
                case 20..<40:
                    f = b ^ c ^ d
                    k = 0x6ED9EBA1
                case 40..<60:
                    f = (b & c) | (b & d) | (c & d)
                    k = 0x8F1BBCDC
                default:
                    f = b ^ c ^ d
                    k = 0xCA62C1D6
                }
                let temp = rol(a, 5) &+ f &+ e &+ k &+ w[i]
                e = d
                d = c
                c = rol(b, 30)
                b = a
                a = temp
            }
            h[0] &+= a
            h[1] &+= b
            h[2] &+= c
            h[3] &+= d
            h[4] &+= e
        }
        var out = [UInt8]()
        for value in h {
            out.append(UInt8((value >> 24) & 0xff))
            out.append(UInt8((value >> 16) & 0xff))
            out.append(UInt8((value >> 8) & 0xff))
            out.append(UInt8(value & 0xff))
        }
        return out
    }
}


// MARK: - Artist info from Apple Music (custom name logo + biography)

/// The artist-page extras that YouTube Music does not
/// provide, fetched from Apple Music's public pages (the
/// request): the artist's custom name
/// logo (the stylised wordmark Apple Music shows instead
/// of plain text), the editorial biography, and the
/// genre. Resolution is by name through the keyless
/// iTunes Search API; the logo and bio are read from the
/// artist page's embedded data. Results — including
/// "not found" — are cached per artist name.
enum AppleMusicArtistInfo {
    struct Info: Codable {
        var logoURLString: String = ""
        var bio: String = ""
        var genre: String = ""
        var backgroundHex: String?
        var imageURLString: String = ""
        var motionURLString: String = ""

        var logoURL: URL? {
            logoURLString.isEmpty ? nil : URL(string: logoURLString)
        }
        var imageURL: URL? {
            imageURLString.isEmpty ? nil : URL(string: imageURLString)
        }
        var motionURL: URL? {
            motionURLString.isEmpty ? nil : URL(string: motionURLString)
        }
        var hasBio: Bool { !bio.isEmpty }
    }

    private static func cacheKey(_ name: String) -> String {
        // v3 : the v2 cache could hold a
        // logo + photo entry with an empty biography
        // from the crash-era build, and the cache
        // guard kept serving it, so the artist page's
        // information button never appeared (the
        // repeated report). Bumping the key
        // forces one refetch; the guard still keeps
        // any entry with a page-scraped field.
        // v5 : the extractor itself was
        // broken (see bioText), so every v4 entry has
        // an empty biography; bump to force a refetch
        // with the fixed extractor.
        // v8 : a near-black bgColor could be cached
        // and turn the whole artist page black (the
        // =LOVE report); bump so those entries are
        // fetched again with the guard below.
        "amArtistInfo8:" + name.lowercased()
    }

    /// Artists whose cached entry has an empty
    /// biography and were already retried this launch.
    private static var bioRetriedThisLaunch: Set<String> = []

    static func fetch(artistName: String) async -> Info? {
        let key = cacheKey(artistName)
        if let data = UserDefaults.standard.data(forKey: key),
           let cached = try? JSONDecoder().decode(Info.self, from: data),
           !(cached.logoURLString.isEmpty && cached.bio.isEmpty && cached.imageURLString.isEmpty) {
            // An entry with a logo/photo but an EMPTY
            // biography can be a partial scrape from a
            // page variant the extractor missed — and
            // it sticks forever, so the artist page's
            // information button never appears (back
            // number; the page does carry a
            // biography, verified off-device). Retry
            // the fetch once per launch for such
            // entries and keep whichever is fuller.
            if cached.bio.isEmpty, !bioRetriedThisLaunch.contains(key) {
                bioRetriedThisLaunch.insert(key)
                if let fresh = await fetchUncached(artistName: artistName),
                   !fresh.bio.isEmpty {
                    if let data = try? JSONEncoder().encode(fresh) {
                        UserDefaults.standard.set(data, forKey: key)
                    }
                    return fresh
                }
            }
            return cached
        }
        // A cache entry without any page-scraped field
        // means the page fetch never succeeded (one
        // transient failure used to stick forever and,
        // among other things, the biography button
        // never appeared) — fall through and retry.
        let info = await fetchUncached(artistName: artistName)
        let toCache = info ?? Info()
        if let data = try? JSONEncoder().encode(toCache) {
            UserDefaults.standard.set(data, forKey: key)
        }
        return info
    }

    private static func artistBackground(in html: String) -> String? {
        typealias Object = [String: Any]
        guard let marker = html.range(of: #"id="serialized-server-data""#),
              let start = html[marker.upperBound...].firstIndex(of: ">"),
              let end = html[start...].range(of: "</script>") else { return nil }
        let data = Data(html[html.index(after: start)..<end.lowerBound].utf8)
        guard let root = try? JSONSerialization.jsonObject(with: data) as? Object,
              let pages = root["data"] as? [Object],
              let page = pages.first?["data"] as? Object,
              let sections = page["sections"] as? [Object],
              let header = sections.first(where: { $0["itemKind"] as? String == "artistDetailHeader" }),
              let items = header["items"] as? [Object],
              let artist = items.first else { return nil }
        for key in ["colorBackdropArtwork", "artwork", "circleArtwork"] {
            if let asset = artist[key] as? Object,
               let fields = asset["dictionary"] as? Object,
               let hex = fields["bgColor"] as? String, hex.count == 6,
               let rgb = UInt32(hex, radix: 16) {
                // Some headers carry a near-black
                // placeholder here even over a bright
                // photo; taking it turned the whole
                // page black (=LOVE, while other
                // artists were fine). Skip it and let
                // the next artwork -- or, failing
                // that, the photo average -- supply
                // the tint instead.
                let brightest = max((rgb >> 16) & 255,
                                    max((rgb >> 8) & 255, rgb & 255))
                if brightest >= 0x20 { return hex }
            }
        }
        return nil
    }

    private static func fetchUncached(artistName: String) async -> Info? {
        // 1. Name -> Apple Music artist id + genre, via
        // the keyless iTunes Search API.
        var components = URLComponents(string: "https://itunes.apple.com/search")
        components?.queryItems = [
            URLQueryItem(name: "term", value: artistName),
            URLQueryItem(name: "entity", value: "musicArtist"),
            URLQueryItem(name: "country", value: "JP"),
            URLQueryItem(name: "limit", value: "5"),
        ]
        guard let searchURL = components?.url,
              let (searchData, _) = try? await URLSession.shared.data(from: searchURL),
              let searchJSON = try? JSONSerialization.jsonObject(with: searchData) as? [String: Any],
              let results = searchJSON["results"] as? [[String: Any]], !results.isEmpty else { return nil }
        let wanted = artistName.lowercased().replacingOccurrences(of: " ", with: "")
        let match = results.first { (($0["artistName"] as? String) ?? "").lowercased().replacingOccurrences(of: " ", with: "") == wanted } ?? results[0]
        guard let artistId = match["artistId"] as? Int else { return nil }
        var info = Info()
        info.genre = (match["primaryGenreName"] as? String) ?? ""

        // 2. The artist page's embedded data carries the
        // custom name logo and the editorial biography.
        guard let pageURL = URL(string: "https://music.apple.com/jp/artist/\(artistId)") else { return nil }
        var request = URLRequest(url: pageURL)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        guard let (pageData, _) = try? await URLSession.shared.data(for: request),
              let html = String(data: pageData, encoding: .utf8) else {
            return info.genre.isEmpty ? nil : info
        }
        info.backgroundHex = artistBackground(in: html)
        if let logo = logoURLString(in: html) { info.logoURLString = logo }
        if let bio = bioText(in: html) { info.bio = bio }
        if let image = artistImageURLString(in: html) { info.imageURLString = image }
        if let motion = artistMotionURLString(in: html) { info.motionURLString = motion }
        AppLog.log("ArtistInfo \(artistName) motion=\(!info.motionURLString.isEmpty)")
        if info.bio.isEmpty {
            // Diagnostic (the report:
            // the biography button never appears even for
            // artists whose page carries one). The same
            // code extracts the biography from the same
            // page fetched off-device, so record what the
            // device actually received.
            AppLog.log("ArtistInfo \(artistName) id=\(artistId) bytes=\(html.count) logo=\(!info.logoURLString.isEmpty) image=\(!info.imageURLString.isEmpty) bioKey=\(html.contains("\"bio\":"))")
        }
        return (info.logoURLString.isEmpty && info.bio.isEmpty && info.genre.isEmpty && info.imageURLString.isEmpty) ? nil : info
    }

    /// "artistLogo":{"dictionary":{...,"url":".../{w}x{h}{c}.{f}",
    /// "width":6332,"height":734}} — build a ~1264px-wide
    /// transparent PNG URL from the template.
    private static func logoURLString(in html: String) -> String? {
        guard let marker = html.range(of: "\"artistLogo\":{\"dictionary\":{") else { return nil }
        // A standalone String, NOT a Substring slice of
        // the page: the regex ranges below are converted
        // to indices of THIS string, and indices taken
        // from a converted copy do not apply to a
        // Substring (its indices are offset into the
        // parent). That mix trapped in
        // Substring.subscript and killed the artist
        // page for every artist WITH a logo — Mrs.
        // GREEN APPLE included (crash log
        // 22:28, symbolicated against v1.91).
        let window = String(html[marker.lowerBound...].prefix(600))
        func field(_ pattern: String) -> String? {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let m = regex.firstMatch(in: window, range: NSRange(window.startIndex..., in: window)),
                  let r = Range(m.range(at: 1), in: window) else { return nil }
            return String(window[r])
        }
        guard let template = field("\"url\":\"([^\"]+)\""),
              let width = field("\"width\":(\\d+)").flatMap({ Int($0) }),
              let height = field("\"height\":(\\d+)").flatMap({ Int($0) }),
              width > 0, height > 0 else { return nil }
        let w = 1264
        let h = max(1, Int((Double(w) * Double(height) / Double(width)).rounded()))
        return template
            .replacingOccurrences(of: "{w}", with: String(w))
            .replacingOccurrences(of: "{h}", with: String(h))
            .replacingOccurrences(of: "{c}", with: "bb")
            .replacingOccurrences(of: "{f}", with: "png")
    }


    /// The artist's own photo: the page's social
    /// image (og:image) is a crop of it, and the
    /// full artwork template carrying the same base
    /// URL sits in the embedded data — build a
    /// 1200px version from that template (verified
    /// against a real artist page). 1200px, not the
    /// 1440px of the first version: the hero is
    /// 393pt wide (1179px at 3x), and the app runs
    /// inside LiveContainer, whose process shares
    /// one memory budget with the guest app — the
    /// Mrs. GREEN APPLE page (the only one pulling
    /// this photo at the largest native size) kept
    /// dying there, so the page's image load is kept
    /// as light as the display allows.
    private static func artistImageURLString(in html: String) -> String? {
        guard let ogMarker = html.range(of: "og:image\" content=\"") else { return nil }
        let ogStart = ogMarker.upperBound
        guard let ogEnd = html[ogStart...].firstIndex(of: "\"") else { return nil }
        let ogURL = String(html[ogStart..<ogEnd])
        guard let slash = ogURL.lastIndex(of: "/") else { return nil }
        let base = String(ogURL[..<slash])
        var searchFrom = html.startIndex
        while let hit = html.range(of: base, range: searchFrom..<html.endIndex) {
            if html[hit.upperBound...].hasPrefix("/{w}") {
                guard let quoteEnd = html[hit.lowerBound...].firstIndex(of: "\"") else { return nil }
                let template = String(html[hit.lowerBound..<quoteEnd])
                func field(_ pattern: String, in window: String, last: Bool) -> Int? {
                    guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
                    let matches = regex.matches(in: window, range: NSRange(window.startIndex..., in: window))
                    guard let m = last ? matches.last : matches.first,
                          let r = Range(m.range(at: 1), in: window) else { return nil }
                    return Int(window[r])
                }
                let afterStart = hit.lowerBound
                let afterEnd = html.index(afterStart, offsetBy: 800, limitedBy: html.endIndex) ?? html.endIndex
                let beforeStart = html.index(afterStart, offsetBy: -500, limitedBy: html.startIndex) ?? html.startIndex
                guard let width = field("\"width\":(\\d+)", in: String(html[afterStart..<afterEnd]), last: false),
                      let height = field("\"height\":(\\d+)", in: String(html[beforeStart..<afterStart]), last: true),
                      width > 0, height > 0 else { return nil }
                let w = 1200
                let h = max(1, Int((Double(w) * Double(height) / Double(width)).rounded()))
                return template
                    .replacingOccurrences(of: "{w}", with: String(w))
                    .replacingOccurrences(of: "{h}", with: String(h))
                    .replacingOccurrences(of: "{c}", with: "bb")
                    .replacingOccurrences(of: "{f}", with: "jpg")
            }
            searchFrom = hit.upperBound
        }
        return nil
    }

    /// Artist-page motion artwork: the page embeds it
    /// under videoArtwork / wideVideoArtwork as
    /// motionArtistSquare1x1 (preferred for the hero),
    /// motionArtistFullscreen16x9 and
    /// motionArtistWide16x9, each with a "video" HLS
    /// URL. Verified on FRUITS ZIPPER's page, which
    /// carries all three; the old code read only the
    /// logo, photo and bio, so the hero stayed still.
    private static func artistMotionURLString(in html: String) -> String? {
        let unescaped = html
            .replacingOccurrences(of: "\\/", with: "/")
            .replacingOccurrences(of: "\\u002F", with: "/")
            .replacingOccurrences(of: "\\u002f", with: "/")
        for key in ["motionArtistSquare1x1", "motionArtistFullscreen16x9", "motionArtistWide16x9"] {
            guard let keyRange = unescaped.range(of: key) else { continue }
            let window = String(unescaped[keyRange.upperBound...].prefix(1200))
            if let videoRange = window.range(of: "\"video\":\""),
               let end = window[videoRange.upperBound...].firstIndex(of: "\"") {
                let url = String(window[videoRange.upperBound..<end])
                if url.contains(".m3u8") { return url }
            }
        }
        return nil
    }

    /// The editorial biography is embedded as a JSON
    /// string under the "bio" key; decode it properly so
    /// the escape sequences (\n paragraph breaks etc.)
    /// come out as real text.
    private static func bioText(in html: String) -> String? {
        var searchFrom = html.startIndex
        while let marker = html.range(of: "\"bio\":\"", range: searchFrom..<html.endIndex) {
            var i = marker.upperBound
            var raw = ""
            var escaped = false
            while i < html.endIndex {
                let ch = html[i]
                if escaped {
                    raw.append("\\")
                    raw.append(ch)
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    break
                } else {
                    raw.append(ch)
                }
                i = html.index(after: i)
            }
            if let data = ("\"" + raw + "\"").data(using: .utf8),
               let decoded = try? JSONSerialization.jsonObject(with: data, options: [.allowFragments]) as? String,
               decoded.count > 50 {
                //.allowFragments is load-bearing: a
                // bare JSON string is a fragment, and
                // without the option jsonObject throws,
                // so EVERY biography was silently
                // dropped and the artist page's
                // information button never appeared —
                // while the page fetch itself succeeded
                // (the device log: bytes,
                // logo and the "bio": key all present,
                // extraction still empty). Off-device
                // checks passed because the Python
                // re-implementation used json.loads,
                // which accepts fragments.
                return cleanedBio(decoded)
            }
            searchFrom = marker.upperBound
        }
        return nil
    }

    /// The biography text carries light HTML
    /// (<br><br> between paragraphs): turn breaks
    /// into newlines, drop any other tags, and
    /// unescape the common entities, so the about
    /// sheet shows plain text.
    private static func cleanedBio(_ bio: String) -> String {
        var text = bio
        if let brRegex = try? NSRegularExpression(pattern: "(?i)<br\\s*/?>") {
            text = brRegex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "\n")
        }
        if let tagRegex = try? NSRegularExpression(pattern: "<[^>]+>") {
            text = tagRegex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }
        text = text
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
        while text.contains("\n\n\n") {
            text = text.replacingOccurrences(of: "\n\n\n", with: "\n\n")
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
