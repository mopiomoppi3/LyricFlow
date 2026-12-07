import Foundation

/// Lyrics from several providers, chosen by quality: a time-synced
/// result always beats a plain one, and among equals the candidate whose
/// duration and title/artist best match the track wins.
final class LyricsClient {
    static let shared = LyricsClient()
    private init() {}

    private struct Candidate {
        let result: LyricsResult
        let score: Int
        let note: String
    }

    func fetchLyrics(for track: Track) async throws -> LyricsResult {
        // QQ Music directly first: the same QRC data Lyricify
        // displays, fetched and decrypted from QQ itself.
        if let qq = await QQMusic.fetchLyrics(track: track) {
            AppLog.log("歌詞: QQ Music を選択 (\(qq.syncedLines?.count ?? 0)行)")
            return qq
        }
        AppLog.log("歌詞: QQ Music で見つからず LyricsPlus へ")
        // LyricsPlus next: it aggregates Apple Music / QQ /
        // Musixmatch and carries per-syllable timing.
        if let plus = await lyricsPlus(track: track) {
            AppLog.log("歌詞: LyricsPlus を選択 (\(plus.syncedLines?.count ?? 0)行)")
            return plus
        }
        AppLog.log("歌詞: LyricsPlus で見つからず LRCLIB へ")
        async let lrclibExact = try? lrclibGet(track: track)
        async let lrclibSearched = try? lrclibSearch(track: track, withArtist: true)
        async let lrclibTitleOnly = try? lrclibSearch(track: track, withArtist: false)

        var candidates: [Candidate] = []
        if let c = await lrclibExact { candidates.append(c) }
        if let c = await lrclibSearched { candidates.append(c) }
        if let c = await lrclibTitleOnly { candidates.append(c) }

        if let best = candidates.max(by: { $0.score < $1.score }) {
            AppLog.log("歌詞: \(best.result.provider) を選択 (score \(best.score)) / 候補: \(candidates.map { $0.note }.joined(separator: ", "))")
            return best.result
        }
        AppLog.log("歌詞: LRCLIB で見つからず YouTube Music にフォールバック")
        return try await InnertubeClient.shared.youTubeMusicLyrics(videoId: track.videoId)
    }

    // MARK: - LyricsPlus

    private static let lyricsPlusMirrors = [
        "https://lyricsplus.prjktla.my.id",
        "https://lyricsplus.atomix.one",
        "https://lyricsplus.binimum.org",
        "https://lyricsplus.prjktla.workers.dev",
        "https://lyricsplus-seven.vercel.app",
        "https://lyrics-plus-backend.vercel.app"
    ]

    /// Races every mirror and takes the first usable answer (the
    /// mirrors are volunteer-run and most are down at any moment).
    /// The winning host is remembered for the next track.
    private func lyricsPlus(track: Track) async -> LyricsResult? {
        let defaultsKey = "lyricsPlusLastGoodMirror"
        var hosts = Self.lyricsPlusMirrors
        if let good = UserDefaults.standard.string(forKey: defaultsKey), hosts.contains(good) {
            hosts.removeAll { $0 == good }
            hosts.insert(good, at: 0)
        }
        return await withTaskGroup(of: (String, LyricsResult?).self) { group in
            for host in hosts {
                group.addTask {
                    (host, await self.fetchLyricsPlus(host: host, track: track))
                }
            }
            for await (host, result) in group {
                if let result {
                    UserDefaults.standard.set(host, forKey: defaultsKey)
                    group.cancelAll()
                    return result
                }
            }
            return nil
        }
    }

    private func fetchLyricsPlus(host: String, track: Track) async -> LyricsResult? {
        var components = URLComponents(string: host + "/v2/lyrics/get")
        var items = [
            URLQueryItem(name: "title", value: track.title),
            URLQueryItem(name: "artist", value: track.artist)
        ]
        if track.durationSeconds > 0 {
            items.append(URLQueryItem(name: "duration", value: String(track.durationSeconds)))
        }
        if !track.album.isEmpty {
            items.append(URLQueryItem(name: "album", value: track.album))
        }
        components?.queryItems = items
        guard let url = components?.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawLines = json["lyrics"] as? [[String: Any]]
        else { return nil }
        var lines: [LyricLine] = []
        for raw in rawLines {
            guard let timeMs = raw["time"] as? NSNumber else { continue }
            let text = (raw["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            var syllables: [LyricSyllable]? = nil
            if let rawSyllables = raw["syllabus"] as? [[String: Any]], !rawSyllables.isEmpty {
                let parsed = rawSyllables.compactMap { rawSyllable -> LyricSyllable? in
                    guard let sTime = rawSyllable["time"] as? NSNumber,
                          let sText = rawSyllable["text"] as? String
                    else { return nil }
                    let sDuration = (rawSyllable["duration"] as? NSNumber)?.doubleValue ?? 0
                    return LyricSyllable(time: sTime.doubleValue / 1000, duration: sDuration / 1000, text: sText)
                }
                if !parsed.isEmpty { syllables = parsed }
            }
            guard !text.isEmpty || syllables != nil else { continue }
            let lineText = text.isEmpty ? (syllables?.map(\.text).joined() ?? "") : text
            guard !lineText.isEmpty else { continue }
            lines.append(LyricLine(index: 0, time: timeMs.doubleValue / 1000, text: lineText, syllables: syllables))
        }
        guard !lines.isEmpty else { return nil }
        lines.sort { $0.time < $1.time }
        for i in lines.indices { lines[i].index = i }
        return LyricsResult(provider: "LyricsPlus", syncedLines: lines, plainLines: nil)
    }

    // MARK: - Scoring

    private func score(synced: Bool, durationDelta: Double?, titleMatch: Bool, artistMatch: Bool, provider: String) -> Candidate {
        var value = synced ? 1000 : 0
        if titleMatch { value += 60 }
        if artistMatch { value += 40 }
        if let delta = durationDelta {
            value += max(0, 60 - Int(delta) * 6)
        }
        let note = "\(provider)(synced=\(synced), Δduration=\(durationDelta.map { String(format: "%.1f", $0) } ?? "-"))"
        return Candidate(result: LyricsResult(provider: provider, syncedLines: nil, plainLines: nil), score: value, note: note)
    }

    private func normalized(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined()
    }

    private func nameMatch(_ candidate: String, _ target: String) -> Bool {
        let a = normalized(candidate)
        let b = normalized(target)
        guard !a.isEmpty, !b.isEmpty else { return false }
        return a == b || a.contains(b) || b.contains(a)
    }

    // MARK: - LRCLIB

    private func lrclibGet(track: Track) async throws -> Candidate? {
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
        return candidate(fromLRCLIBJSON: json, track: track)
    }

    private func lrclibSearch(track: Track, withArtist: Bool) async throws -> Candidate? {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        var items = [URLQueryItem(name: "track_name", value: track.title)]
        if withArtist {
            items.append(URLQueryItem(name: "artist_name", value: track.artist))
        }
        components?.queryItems = items
        guard let url = components?.url else { return nil }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { return nil }
        guard let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
        return array.compactMap { candidate(fromLRCLIBJSON: $0, track: track) }.max(by: { $0.score < $1.score })
    }

    private func candidate(fromLRCLIBJSON json: [String: Any], track: Track) -> Candidate? {
        let duration = (json["duration"] as? NSNumber)?.doubleValue
        let delta = duration.map { abs($0 - Double(track.durationSeconds)) }
        let titleOK = nameMatch(json["trackName"] as? String ?? "", track.title)
        let artistOK = nameMatch(json["artistName"] as? String ?? "", track.artist)
        if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
            let lines = LRCParser.parse(synced)
            if !lines.isEmpty {
                var c = score(synced: true, durationDelta: delta, titleMatch: titleOK, artistMatch: artistOK, provider: "LRCLIB")
                c = Candidate(result: LyricsResult(provider: "LRCLIB", syncedLines: lines, plainLines: nil), score: c.score, note: c.note)
                return c
            }
        }
        if let plain = json["plainLyrics"] as? String, !plain.isEmpty {
            let lines = plain.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if !lines.isEmpty {
                var c = score(synced: false, durationDelta: delta, titleMatch: titleOK, artistMatch: artistOK, provider: "LRCLIB")
                c = Candidate(result: LyricsResult(provider: "LRCLIB", syncedLines: nil, plainLines: lines), score: c.score, note: c.note)
                return c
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
