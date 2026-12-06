import Foundation

final class LyricsClient {
    static let shared = LyricsClient()
    private init() {}

    func fetchLyrics(for track: Track) async throws -> LyricsResult {
        // 1) LRCLIB exact get
        if let result = try? await lrclibGet(track: track) {
            return result
        }
        // 2) LRCLIB search fallback
        if let result = try? await lrclibSearch(track: track) {
            return result
        }
        // 3) YouTube Music plain lyrics fallback (throws with reason)
        return try await InnertubeClient.shared.youTubeMusicLyrics(videoId: track.videoId)
    }

    private func lrclibGet(track: Track) async throws -> LyricsResult? {
        var components = URLComponents(string: "https://lrclib.net/api/get")
        var items = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist)
        ]
        if track.durationSeconds > 0 {
            items.append(URLQueryItem(name: "duration", value: String(track.durationSeconds)))
        }
        if !track.album.isEmpty {
            items.append(URLQueryItem(name: "album_name", value: track.album))
        }
        components?.queryItems = items
        guard let url = components?.url else { return nil }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { return nil }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return result(fromLRCLIBJSON: json)
    }

    private func lrclibSearch(track: Track) async throws -> LyricsResult? {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        components?.queryItems = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist)
        ]
        guard let url = components?.url else { return nil }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { return nil }
        guard let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
        for entry in array {
            if let result = result(fromLRCLIBJSON: entry) {
                return result
            }
        }
        return nil
    }

    private func result(fromLRCLIBJSON json: [String: Any]) -> LyricsResult? {
        if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
            let lines = LRCParser.parse(synced)
            if !lines.isEmpty {
                return LyricsResult(provider: "LRCLIB", syncedLines: lines, plainLines: nil)
            }
        }
        if let plain = json["plainLyrics"] as? String, !plain.isEmpty {
            let lines = plain.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if !lines.isEmpty {
                return LyricsResult(provider: "LRCLIB", syncedLines: nil, plainLines: lines)
            }
        }
        return nil
    }
}

enum LRCParser {
    static func parse(_ raw: String) -> [LyricLine] {
        let timestampPattern = "\\[(\\d+):(\\d+(?:\\.\\d+)?)\\]"
        guard let regex = try? NSRegularExpression(pattern: timestampPattern) else { return [] }
        let tagRegex = try? NSRegularExpression(pattern: "\\[[^\\]]*\\]")
        var collected: [(time: Double, text: String)] = []
        for rawLine in raw.components(separatedBy: "\n") {
            let nsLine = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: nsLine.length))
            if matches.isEmpty { continue }
            var text = rawLine
            if let tagRegex = tagRegex {
                text = tagRegex.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length), withTemplate: "")
            }
            text = text.trimmingCharacters(in: .whitespaces)
            if text.isEmpty { continue }
            for match in matches {
                guard match.numberOfRanges >= 3,
                      let minuteRange = Range(match.range(at: 1), in: rawLine),
                      let secondRange = Range(match.range(at: 2), in: rawLine),
                      let minutes = Double(rawLine[minuteRange]),
                      let seconds = Double(rawLine[secondRange]) else { continue }
                collected.append((time: minutes * 60 + seconds, text: text))
            }
        }
        collected.sort { $0.time < $1.time }
        var lines: [LyricLine] = []
        for (index, entry) in collected.enumerated() {
            lines.append(LyricLine(index: index, time: entry.time, text: entry.text))
        }
        return lines
    }
}
