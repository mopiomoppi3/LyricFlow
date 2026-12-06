import Foundation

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

    private let apiKey = "AIzaSyC9XL3ZjWddXya6X74dJoCTL-WEYFDNX30"
    private let base = "https://music.youtube.com/youtubei/v1"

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
        return [
            "context": [
                "client": [
                    "clientName": "WEB_REMIX",
                    "clientVersion": "1.20240111.09.00",
                    "hl": "en",
                    "gl": "US"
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
        return tracks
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
                    items.append(ReleaseItem(browseId: "", title: track.title, subtitle: track.artist, thumbnailURLString: track.thumbnailURLString))
                }
            }
        }
        return items
    }

    // MARK: - Stream URL

    func streamURL(videoId: String) async throws -> URL {
        let clients: [(name: String, version: String, extra: [String: Any])] = [
            ("ANDROID", "20.10.38", ["androidSdkVersion": 30]),
            ("IOS", "19.09.3", ["deviceModel": "iPhone16,2", "osVersion": "17.0"]),
            ("WEB_REMIX", "1.20240111.09.00", [:])
        ]
        var lastReason = "No client returned a streamingData section"
        for client in clients {
            var clientDict: [String: Any] = [
                "clientName": client.name,
                "clientVersion": client.version,
                "hl": "en",
                "gl": "US"
            ]
            for (key, value) in client.extra { clientDict[key] = value }
            let body: [String: Any] = [
                "context": ["client": clientDict],
                "videoId": videoId,
                "contentCheckOk": true,
                "racyCheckOk": true
            ]
            do {
                let json = try await post(path: "player", body: body)
                if let url = bestAudioURL(from: json) {
                    return url
                }
                if let status = (json["playabilityStatus"] as? [String: Any])?["status"] as? String {
                    let reason = (json["playabilityStatus"] as? [String: Any])?["reason"] as? String ?? ""
                    lastReason = "Client \(client.name): playability \(status) \(reason)"
                } else {
                    lastReason = "Client \(client.name): streamingData had no direct audio URL (signatureCipher-only formats are not supported in v0.1)"
                }
            } catch {
                lastReason = "Client \(client.name): \(error.localizedDescription)"
            }
        }
        throw InnertubeError.noStream(lastReason)
    }

    private func bestAudioURL(from json: [String: Any]) -> URL? {
        guard let streaming = json["streamingData"] as? [String: Any] else { return nil }
        var candidates: [[String: Any]] = []
        if let formats = streaming["formats"] as? [[String: Any]] { candidates += formats }
        if let adaptive = streaming["adaptiveFormats"] as? [[String: Any]] { candidates += adaptive }
        // Prefer audio/mp4 with the highest bitrate among entries that carry a direct url.
        // Entries that only carry signatureCipher are skipped on purpose (v0.1 limitation).
        let audioFormats = candidates.filter { (($0["mimeType"] as? String) ?? "").hasPrefix("audio") && ($0["url"] as? String) != nil }
        if !audioFormats.isEmpty {
            let sorted = audioFormats.sorted { (($0["bitrate"] as? Int) ?? 0) > (($1["bitrate"] as? Int) ?? 0) }
            let mp4 = sorted.first { (($0["mimeType"] as? String) ?? "").contains("audio/mp4") }
            let chosen = mp4 ?? sorted.first
            if let urlString = chosen?["url"] as? String { return URL(string: urlString) }
        }
        // Fall back to any direct-url format (muxed video) if no audio-only format exists.
        let anyDirect = candidates.filter { ($0["url"] as? String) != nil }
        if let first = anyDirect.sorted(by: { (($0["bitrate"] as? Int) ?? 0) > (($1["bitrate"] as? Int) ?? 0) }).first,
           let urlString = first["url"] as? String {
            return URL(string: urlString)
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
                   let title = tab["title"] as? String, title.lowercased() == "lyrics",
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
        return url
    }

    func parseSongRenderer(_ renderer: [String: Any]) -> Track? {
        guard let videoId = findWatchVideoId(in: renderer) else { return nil }
        guard let columns = renderer["flexColumns"] as? [[String: Any]], !columns.isEmpty else { return nil }
        func columnText(_ index: Int) -> String {
            guard index < columns.count,
                  let column = columns[index]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else { return "" }
            return runText(column["text"] as? [String: Any])
        }
        let title = columnText(0)
        if title.isEmpty { return nil }
        let second = columnText(1)
        // Some feeds (e.g. Explore) put a view count in the second column
        // ("Artist \u{2022} 1.2M views"); never store that as the album name.
        let parts = second.components(separatedBy: " \u{2022} ").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && !$0.contains("views") && !$0.contains("回視聴") }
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
            thumbnailURLString: thumbnailString(from: renderer)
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
        var thumbString = ""
        if let thumbRenderer = renderer["thumbnailRenderer"] as? [String: Any],
           let musicThumb = thumbRenderer["musicThumbnailRenderer"] as? [String: Any],
           let thumb = musicThumb["thumbnail"] as? [String: Any],
           let thumbs = thumb["thumbnails"] as? [[String: Any]],
           let last = thumbs.last,
           let url = last["url"] as? String {
            thumbString = url
        }
        return ReleaseItem(browseId: browseId, title: title, subtitle: subtitle, thumbnailURLString: thumbString)
    }
}
