import Foundation
import Compression
import CryptoKit

/// Credit-block lines (作词 / 作曲 / 編曲 …) that providers prepend
/// to lyrics. They are not sung lines, so they never display as
/// lyrics; the composer's name is kept for the end-of-lyrics
/// credits line. Providers write these in many shapes — with or
/// without a colon ("Produced by X", "作詞 X"), combined
/// ("作詞・作曲：X"), bracketed ("【作詞】X"), in Korean
/// (작사/작곡/편곡) as well as Japanese/Chinese/English — and
/// every shape that slipped through showed up as a lyric line
///so the matcher covers them all.
private let creditPrefixes = ["作詞・作曲", "作詞/作曲", "作詞／作曲", "作詞&作曲", "作詞＆作曲", "作詞作曲", "作曲・編曲", "作詞者", "作曲者", "編曲者", "作词", "作曲", "编曲", "編曲", "制作人", "製作人", "監製", "监制", "混音", "母帶", "母带", "錄音", "录音", "和聲", "和声", "吉他", "貝斯", "贝斯", "鍵盤", "键盘", "弦樂", "弦乐", "作詞", "作詩", "歌詞", "制作", "プロデュース", "コーラス", "작사", "작곡", "편곡", "프로듀싱", "프로듀서", "词", "曲", "Words and Music by", "Music and Lyrics by", "Lyrics and Music by", "Lyrics & Music by", "Music & Lyrics by", "Written & Produced by", "Produced & Written by", "Composed & Arranged by", "Produced by", "Lyrics by", "Composed by", "Arranged by", "Written by", "Music by", "Words by", "Mixed by", "Mastered by", "Recorded by", "Engineered by", "Additional Production by", "Vocal Production by", "Composers", "Lyricists", "Producers", "Songwriters", "Songwriter", "Composer", "Lyricist", "Producer", "Executive Producer", "Arranger", "Credits", "Credit", "Guitar", "Bass", "Drums", "Piano", "Keyboard", "Chorus Arrange", "Chorus", "Arrange", "Arrangement", "Vocal", "Vocals", "Mix", "Mastering", "Recording", "Programming", "Strings", "Brass"]

/// The line with any leading bracket decoration removed, so
/// "【作詞】X" and "[Produced by] X" match their labels.
private func creditLineText(_ trimmed: String) -> String {
    var text = trimmed
    while let first = text.first, "【[（(『「".contains(first) {
        text = String(text.dropFirst()).trimmingCharacters(in: .whitespaces)
    }
    return text
}

private func creditName(in trimmed: String, prefix: String) -> String? {
    let text = creditLineText(trimmed)
    guard text.lowercased().hasPrefix(prefix.lowercased()) else { return nil }
    let rest = String(text.dropFirst(prefix.count))
    var trimmedRest = rest.trimmingCharacters(in: .whitespaces)
    // A closing bracket after the label ("【作詞】X",
    // "[Produced by] X") is decoration, not part of the name.
    var hadClosingBracket = false
    while let first = trimmedRest.first, "】]）)".contains(first) {
        hadClosingBracket = true
        trimmedRest = String(trimmedRest.dropFirst()).trimmingCharacters(in: .whitespaces)
    }
    if trimmedRest.hasPrefix("：") || trimmedRest.hasPrefix(":") {
        let name = String(trimmedRest.dropFirst()).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }
    // "【作詞】X": the bracket itself separates label and
    // name. CJK/Korean labels only, so an English section
    // header like "[Chorus] la la la" stays a lyric line.
    if hadClosingBracket,
       prefix.unicodeScalars.contains(where: { !$0.isASCII }) {
        return trimmedRest.isEmpty ? nil : trimmedRest
    }
    // English "... by X" credits carry no colon.
    if prefix.lowercased().hasSuffix(" by") {
        return trimmedRest.isEmpty ? nil : trimmedRest
    }
    // CJK/Korean labels separated by a space or dash
    // ("作詞 X", "작사 X") carry no colon either. Single-
    // character labels (词/曲) still require the colon, so
    // a sung line starting with those characters is safe.
    if prefix.count >= 2,
       prefix.unicodeScalars.contains(where: { !$0.isASCII }),
       let first = rest.first,
       first == " " || first == "　" || first == "\t" || first == "-" {
        let name = trimmedRest.trimmingCharacters(in: CharacterSet(charactersIn: "-–— "))
        return name.isEmpty ? nil : name
    }
    return nil
}

private func isCreditLine(_ trimmed: String) -> Bool {
    creditPrefixes.contains { creditName(in: trimmed, prefix: $0) != nil }
}

private func creditNameValue(in trimmed: String, labels: [String]) -> String? {
    // A credit label may sit inside a combined credit
    // line ("作詞：X　作曲：Y", "作詞・作曲：X"), not only
    // at its start.
    let text = creditLineText(trimmed)
    for label in labels {
        var searchStart = text.startIndex
        while searchStart < text.endIndex,
              let range = text.range(of: label, options: .caseInsensitive,
                                     range: searchStart..<text.endIndex) {
            // Single-character labels (曲 / 詞) only count
            // at a segment boundary, so a word that merely
            // contains the character is never a credit.
            if label.count == 1, range.lowerBound != text.startIndex {
                let before = text[text.index(before: range.lowerBound)]
                if !" 　\t【[（(/／・".contains(before) {
                    searchStart = range.upperBound
                    continue
                }
            }
            guard let rawName = creditName(in: String(text[range.lowerBound...]), prefix: label)
            else {
                searchStart = range.upperBound
                continue
            }
            // Cut a following credit segment ("Y　編曲：Z",
            // "Y Arranged by Z") off the name; the
            // sanitiser would reject the colon.
            var name = rawName
            for nextLabel in ["作詞", "作曲", "編曲", "작사", "작곡", "편곡",
                              "Lyrics by", "Composed by", "Arranged by",
                              "Written by", "Produced by"] {
                if let next = name.range(of: nextLabel, options: .caseInsensitive),
                   next.lowerBound != name.startIndex {
                    let before = name[name.index(before: next.lowerBound)]
                    if " 　\t/／".contains(before) {
                        name = String(name[..<next.lowerBound])
                    }
                }
            }
            name = name.trimmingCharacters(in: CharacterSet(charactersIn: " 　\t/／・-–—"))
            if !name.isEmpty { return name }
            searchStart = range.upperBound
        }
    }
    return nil
}

/// The composer / songwriter credit in a credit line.
private func composerName(in trimmed: String) -> String? {
    creditNameValue(in: trimmed, labels: [
        "作詞・作曲", "作詞／作曲", "作詞/作曲", "作詞&作曲", "作詞＆作曲",
        "作詞作曲", "Words and Music by", "Music and Lyrics by",
        "Lyrics and Music by", "Lyrics & Music by", "Music & Lyrics by",
        "作曲者", "作曲", "작곡", "Composed by", "Music by",
        "Songwriters", "Songwriter", "Composers", "Composer", "曲"
    ])
}

/// The lyricist / writer credit, used only when no
/// composer or songwriter credit exists anywhere: the
/// credits line names a creator either way, and a
/// lyricist-only credit is still that name.
private func creatorFallbackName(in trimmed: String) -> String? {
    creditNameValue(in: trimmed, labels: [
        "作詞者", "作詞", "作词", "작사", "Lyrics by", "Words by",
        "Written by", "Lyricists", "Lyricist", "詞", "词"
    ])
}

/// Title and artist spellings differ between the
/// stored track and each credit source: a featuring
/// credit moves between title and artist, version
/// tails ("(Live)", "- Single", "【MV】") ride on one
/// side only, and the stored artist can be a byline
/// fragment. The helpers below give every credit
/// lookup the same variant sets and the same
/// acceptance test, so a source is never missed (or
/// a same-title song by someone else adopted) over
/// spelling alone.
private func creatorUnique(_ values: [String]) -> [String] {
    var seen: Set<String> = []
    var out: [String] = []
    for value in values {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = LyricsClient.normalizedForMatch(trimmed)
        guard !trimmed.isEmpty, !key.isEmpty, !seen.contains(key) else { continue }
        seen.insert(key)
        out.append(trimmed)
    }
    return out
}

private func creatorCoreTitle(_ raw: String) -> String {
    var title = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    let decorationWords = ["mv", "official", "music video", "lyric video",
                           "audio", "video", "映像", "動画", "歌詞", "字幕",
                           "高音質", "フル"]
    let versionWords = ["feat", "featuring", "ft.", "remaster", "live",
                        "acoustic", "instrumental", "tv size", "short",
                        "version", "ver.", "edit", "single", "ep",
                        "カラオケ", "オフボーカル", "インスト", "ライブ",
                        "アコースティック", "リマスター"]
    // ASCII words match as whole tokens only, so
    // "(Alive)" is not a live tail and "(Keep)" is
    // not an EP tail.
    func matchesWords(_ segment: String, _ words: [String]) -> Bool {
        for word in words {
            if word.allSatisfy({ $0.isASCII }) {
                let pattern = "(?<![a-z0-9])"
                    + NSRegularExpression.escapedPattern(for: word)
                    + "(?![a-z0-9])"
                if segment.range(of: pattern, options: .regularExpression) != nil {
                    return true
                }
            } else if segment.contains(word) {
                return true
            }
        }
        return false
    }
    // Leading decoration ("【MV】Title").
    while let range = title.range(
        of: #"^[\[【（(][^\]】）)]{1,40}[\]】）)]\s*[-–—:：]?\s*"#,
        options: .regularExpression) {
        let segment = String(title[range]).lowercased()
        guard matchesWords(segment, decorationWords) else { break }
        title = String(title[range.upperBound...])
    }
    // Trailing version / featuring bracket
    // ("Title (feat. B)", "Title [Live]").
    while let range = title.range(
        of: #"\s*[\[【（(][^\]】）)]{1,80}[\]】）)]\s*$"#,
        options: .regularExpression) {
        let segment = String(title[range]).lowercased()
        guard matchesWords(segment, versionWords) else { break }
        title = String(title[..<range.lowerBound])
    }
    // Trailing dash tail ("Title - Single",
    // "Title - feat. B").
    if let range = title.range(of: #"\s+[-–—]\s+([^-–—]+)$"#,
                               options: .regularExpression) {
        let tail = String(title[range]).lowercased()
        if matchesWords(tail, versionWords) {
            title = String(title[..<range.lowerBound])
        }
    }
    // Bare featuring tail ("Title feat. B").
    if let range = title.range(
        of: #"\s+(?:feat\.?|featuring|ft\.)\s+.*$"#,
        options: [.regularExpression, .caseInsensitive]) {
        title = String(title[..<range.lowerBound])
    }
    title = title.trimmingCharacters(in: CharacterSet(charactersIn: " 　\t-–—:："))
    return title.isEmpty ? raw.trimmingCharacters(in: .whitespacesAndNewlines) : title
}

private func creatorTitleVariants(_ track: Track) -> [String] {
    creatorUnique([track.title, creatorCoreTitle(track.title)])
}

private func creatorArtistNameVariants(_ raw: String) -> [String] {
    var name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    for suffix in [" - Topic", "VEVO", " Vevo"] where name.hasSuffix(suffix) {
        name = String(name.dropLast(suffix.count))
            .trimmingCharacters(in: .whitespaces)
    }
    var values = [name]
    // The primary artist before a featuring tail.
    if let range = name.range(
        of: #"\s*[\(\[]?\s*(?:feat\.?|featuring|ft\.)\s+.*$"#,
        options: [.regularExpression, .caseInsensitive]) {
        values.append(String(name[..<range.lowerBound]))
    }
    // Each side of a collaboration credit, so a
    // source listing only one side still matches.
    for part in name.components(separatedBy: CharacterSet(charactersIn: "、&×,/")) {
        values.append(part)
    }
    return creatorUnique(values)
}

private func creatorArtistVariants(_ track: Track) -> [String] {
    creatorUnique(
        creatorArtistNameVariants(track.displayArtist)
        + creatorArtistNameVariants(track.shownArtist)
        + creatorArtistNameVariants(track.artist))
}

private func creatorTitleMatches(_ candidate: String, track: Track) -> Bool {
    let wanted = Set(creatorTitleVariants(track)
        .map { LyricsClient.normalizedForMatch($0) })
    let candidateKeys = [candidate, creatorCoreTitle(candidate)]
        .map { LyricsClient.normalizedForMatch($0) }
    return candidateKeys.contains { !$0.isEmpty && wanted.contains($0) }
}

private func creatorArtistMatches(_ candidate: String, track: Track) -> Bool {
    let wanted = creatorArtistVariants(track)
        .map { LyricsClient.normalizedForMatch($0) }
        .filter { !$0.isEmpty }
    guard !wanted.isEmpty else { return false }
    for variant in creatorArtistNameVariants(candidate) {
        let key = LyricsClient.normalizedForMatch(variant)
        guard !key.isEmpty else { continue }
        for target in wanted {
            if key == target { return true }
            // Containment only for names long enough
            // that it cannot be a coincidence.
            if min(key.count, target.count) >= 4,
               key.contains(target) || target.contains(key) {
                return true
            }
        }
    }
    return false
}

/// HTML entities in scraped credit names, decoded
/// back to the name itself.
private func creatorDecodedHTMLText(_ raw: String) -> String {
    var text = raw
    for (entity, replacement) in [("&amp;", "&"), ("&quot;", "\""),
                                  ("&#39;", "'"), ("&apos;", "'"),
                                  ("&lt;", "<"), ("&gt;", ">"),
                                  ("&nbsp;", " ")] {
        text = text.replacingOccurrences(of: entity, with: replacement)
    }
    return text.trimmingCharacters(in: .whitespacesAndNewlines)
}

private func creatorStrippedHTMLText(_ raw: String) -> String {
    creatorDecodedHTMLText(
        raw.replacingOccurrences(of: "<[^>]+>", with: " ",
                                 options: .regularExpression))
}

/// Lyrics from several providers, chosen by quality: a time-synced
/// result always beats a plain one, and among equals the candidate whose
/// duration and title/artist best match the track wins.
final class LyricsClient {
    static let shared = LyricsClient()
    private init() {}

    /// Loaded lyrics kept in memory, keyed by track
    /// and provider preference: closing the player
    /// tears PlayerView down, and reopening it used
    /// to fetch the same song's lyrics all over
    /// again. With this, the reopened player shows
    /// the already-loaded lyrics immediately.
    private var resultCache: [String: LyricsResult] = [:]
    private let resultCacheLock = NSLock()
    /// Tracks whose lrc.red part lookup already
    /// ran this session, so reopening the player
    /// does not ask again for a song with no
    /// matching part data.
    private var partLookupDone: Set<String> = []

    private func cacheKey(for track: Track) -> String {
        let preference = LyricsPrefsStore.shared.provider(for: track.videoId)
            ?? UserDefaults.standard.string(forKey: AppSettings.providerKey) ?? "auto"
        return track.videoId + "|" + preference
    }

    func cachedLyrics(for track: Track) -> LyricsResult? {
        resultCacheLock.lock()
        defer { resultCacheLock.unlock() }
        return resultCache[cacheKey(for: track)]
    }

    /// Stores a result (or an updated copy, e.g. with
    /// AI break positions filled in) in the cache.
    func storeInCache(_ result: LyricsResult, for track: Track) {
        resultCacheLock.lock()
        // Keep the cache small: only recent songs
        // matter for close/reopen.
        if resultCache.count >= 30 { resultCache.removeAll() }
        resultCache[cacheKey(for: track)] = result
        resultCacheLock.unlock()
    }

    /// Attaches lrc.red part data (who sings
    /// which line) to an already-loaded result.
    /// Called after the lyrics are on screen, in
    /// parallel with the AI-break fill, so the
    /// display never waits on it; nil means no
    /// confident match and the lines keep the
    /// ordinary alignment. The merged result is
    /// the caller's to cache and display.
    func applyLrcRedParts(to result: LyricsResult, track: Track) async -> LyricsResult? {
        guard result.syncedLines != nil, !result.hasLrcRedParts else { return nil }
        let key = cacheKey(for: track)
        resultCacheLock.lock()
        let done = partLookupDone.contains(key)
        resultCacheLock.unlock()
        guard !done else { return nil }
        let merged = await LrcRedParts.mergedResult(result, track: track)
        resultCacheLock.lock()
        partLookupDone.insert(key)
        resultCacheLock.unlock()
        return merged
    }

    private struct Candidate {
        let result: LyricsResult
        let score: Int
        let note: String
    }

    func fetchLyrics(for track: Track) async throws -> LyricsResult {
        if let cached = cachedLyrics(for: track) { return cached }
        var result: LyricsResult
        do {
            result = try await fetchLyricsRaw(for: track)
            if result.syncedLines == nil, track.title.localizedCaseInsensitiveContains("selfcover") || track.title.localizedCaseInsensitiveContains("self cover") {
                var stripped = track
                stripped.title = track.title
                    .replacingOccurrences(of: "SelfCover", with: "", options: .caseInsensitive)
                    .replacingOccurrences(of: "Self Cover", with: "", options: .caseInsensitive)
                    .trimmingCharacters(in: CharacterSet(charactersIn: " -–—()[]"))
                if let retry = try? await fetchLyricsRaw(for: stripped), retry.syncedLines != nil {
                    result = retry
                }
            }
        } catch {
            if track.title.localizedCaseInsensitiveContains("selfcover") || track.title.localizedCaseInsensitiveContains("self cover") {
                var stripped = track
                stripped.title = track.title
                    .replacingOccurrences(of: "SelfCover", with: "", options: .caseInsensitive)
                    .replacingOccurrences(of: "Self Cover", with: "", options: .caseInsensitive)
                    .trimmingCharacters(in: CharacterSet(charactersIn: " -–—()[]"))
                result = try await fetchLyricsRaw(for: stripped)
            } else { throw error }
        }
        // The winning provider's own credit passes the
        // same sanity gate as the filled-in ones.
        result.composer = Self.sanitizedComposerName(result.composer)
        let final = Self.strippingTitleHeader(result, track: track)
        storeInCache(final, for: track)
        return final
    }

    /// Some providers bake a "Title (translation) - Artist
    /// (reading)" header into the first lyric line (seen with
    /// クリスマスソング / back number, 2026-12-07). That is not a
    /// sung line, so drop leading lines that contain BOTH the
    /// track's title and its artist after normalisation. At most
    /// the first two lines are ever removed, and a real first
    /// line — which never carries the artist's name — is safe.
    static func strippingTitleHeader(_ result: LyricsResult, track: Track) -> LyricsResult {
        let title = normalizedForMatch(track.title)
        // Match against the raw artist AND the cleaned
        // display artist: for singles whose stored
        // artist is a byline fragment ("シングル •
        // 2026年"), the header line carries the real
        // artist name, which only the display artist
        // recovers — with the raw value alone the
        // header survived (the report with
        // Brand New, 2026-12-09).
        let artistCandidates = [track.artist, track.displayArtist]
            .map { normalizedForMatch($0) }
            .filter { $0.count >= 2 }
        let composer = result.composer.map { normalizedForMatch($0) } ?? ""
        func isHeader(_ text: String) -> Bool {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("作詞") || trimmed.hasPrefix("作曲") || trimmed.hasPrefix("編曲")
                || isCreditLine(trimmed) {
                return true
            }
            // Credit names spilling onto their own lines,
            // e.g. "(Jack Brady/Jordan Roman/...)" after a
            // Produced by line.
            if trimmed.hasPrefix("("), trimmed.contains("/") {
                return true
            }
            let n = normalizedForMatch(text)
            if !composer.isEmpty, n == composer { return true }
            guard title.count >= 2, !artistCandidates.isEmpty else { return false }
            guard n.contains(title) else { return false }
            if artistCandidates.contains(where: { n.contains($0) }) { return true }
            // The full artist string can miss when the
            // track's stored artist carries a suffix
            // the header does not (or the reverse):
            // a 4-character fragment of the artist in
            // the same leading line as the title is
            // still a header, not a sung lyric (the
            // クリスマスソング header survived on
            // device, 2026-12-09).
            for artist in artistCandidates {
                let chars = Array(artist)
                guard chars.count >= 4 else { continue }
                for i in 0...(chars.count - 4) {
                    if n.contains(String(chars[i..<(i + 4)])) { return true }
                }
            }
            return false
        }
        // Split headers: some providers print the title
        // and the artist across two lines ("Yes! 東京 -"
        // / "恵比寿学園男子部)"), so neither line alone
        // contains both and the header survived into the
        // lyrics. A
        // leading pair is a split header when each line
        // is itself a fragment of the combined
        // title+artist string, the pair contains the
        // title, and it contains a 4+ character fragment
        // of the artist.
        func isSplitHeader(_ a: String, _ b: String) -> Bool {
            guard title.count >= 2, !artistCandidates.isEmpty else { return false }
            let na = normalizedForMatch(a)
            let nb = normalizedForMatch(b)
            guard na.count >= 2, nb.count >= 2 else { return false }
            let joined = na + nb
            guard joined.contains(title) else { return false }
            for artist in artistCandidates {
                let combined = title + artist
                guard combined.contains(na), combined.contains(nb) else { continue }
                let artistChars = Array(artist)
                guard artistChars.count >= 4 else { continue }
                for i in 0...(artistChars.count - 4) {
                    if joined.contains(String(artistChars[i..<(i + 4)])) { return true }
                }
            }
            return false
        }
        var result = result
        // Credit lines are never sung lines, wherever a
        // provider puts them: QQ/LyricsPlus already drop
        // them in their parsers, but Musixmatch, PetitLyrics,
        // LRCLIB and YouTube plain lyrics reached the view
        // with credits intact whenever they were not in the
        // first few lines (or not in a shape isHeader knew).
        // Drop them here for every provider, keeping the
        // composer's name for the credits line. A result
        // that is nothing but credits is left alone rather
        // than emptied.
        var extractedComposer: String? = nil
        var extractedCreatorFallback: String? = nil
        func noteComposer(_ text: String) {
            if extractedComposer == nil {
                extractedComposer = composerName(in: text)
            }
            if extractedCreatorFallback == nil {
                extractedCreatorFallback = creatorFallbackName(in: text)
            }
        }
        if var lines = result.syncedLines {
            let kept = lines.filter {
                !isCreditLine($0.text.trimmingCharacters(in: .whitespaces))
            }
            var removed = 0
            if !kept.isEmpty, kept.count < lines.count {
                for line in lines where isCreditLine(line.text.trimmingCharacters(in: .whitespaces)) {
                    noteComposer(line.text.trimmingCharacters(in: .whitespaces))
                }
                removed = lines.count - kept.count
                lines = kept
            }
            var headerRemoved = 0
            while headerRemoved < 6, let first = lines.first, isHeader(first.text) {
                noteComposer(first.text.trimmingCharacters(in: .whitespaces))
                lines.removeFirst()
                headerRemoved += 1
            }
            if headerRemoved == 0, lines.count >= 2, isSplitHeader(lines[0].text, lines[1].text) {
                lines.removeFirst(2)
                headerRemoved = 2
            }
            if removed + headerRemoved > 0 {
                // Every parser establishes index == position,
                // and the lyrics view addresses lines through
                // the index field. Dropping lines here without
                // re-indexing left the tail lines pointing past
                // the end of the array, and opening lyrics mode
                // on a song with a baked-in title header crashed
                for i in lines.indices { lines[i].index = i }
            }
            result.syncedLines = lines
        }
        if var lines = result.plainLines {
            let kept = lines.filter {
                !isCreditLine($0.trimmingCharacters(in: .whitespaces))
            }
            if !kept.isEmpty, kept.count < lines.count {
                for line in lines where isCreditLine(line.trimmingCharacters(in: .whitespaces)) {
                    noteComposer(line.trimmingCharacters(in: .whitespaces))
                }
                lines = kept
            }
            var removed = 0
            while removed < 6, let first = lines.first, isHeader(first) {
                noteComposer(first.trimmingCharacters(in: .whitespaces))
                lines.removeFirst()
                removed += 1
            }
            if removed == 0, lines.count >= 2, isSplitHeader(lines[0], lines[1]) {
                lines.removeFirst(2)
            }
            result.plainLines = lines
        }
        if result.composer == nil {
            result.composer = sanitizedComposerName(extractedComposer)
                ?? sanitizedComposerName(extractedCreatorFallback)
        }
        return result
    }

    /// Lowercase, letters and digits only: spaces, brackets and
    /// punctuation vanish so "back number" matches "backnumber"
    /// and full-width decorations never block a match.
    static func normalizedForMatch(_ s: String) -> String {
        String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
    }

    /// When the winning provider carried no composer
    /// credit, ask the other word-timed provider for one
    /// before giving up on the end-of-lyrics credits
    /// line: QQ and LyricsPlus carry credits for
    /// different catalogues, so each covers the other's
    /// gaps. Costs one extra lookup, only when the
    /// credit is missing.
    /// A composer credit is a person's name (or a few
    /// names joined by 、 or ・) — never markup. One
    /// J-Lyric page's fallback scrape swallowed the
    /// page's HTML after the name (the credit rendered
    /// as "大森元貴</p><p id=...>" plus the whole lyric
    /// text), so every
    /// credit passes through here: cut at the first
    /// tag, drop a trailing です, and reject anything
    /// that still carries markup, a label colon, a
    /// newline, or implausible length.
    static func sanitizedComposerName(_ raw: String?) -> String? {
        guard var value = raw else { return nil }
        if let cut = value.firstIndex(of: "<") {
            value = String(value[..<cut])
        }
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasSuffix("です") {
            value = String(value.dropLast(2)).trimmingCharacters(in: .whitespaces)
        }
        guard !value.isEmpty, value.count <= 40,
              !value.contains(">"), !value.contains("\n"),
              !value.contains("："), !value.contains(":") else { return nil }
        // One composer only: when a source lists several
        // names, keep just the first.
        let first = value
            .split(whereSeparator: { "、・，,／/＆&".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
        return first
    }

    private func fillComposer(_ result: LyricsResult, track: Track, tried: Set<String>) async -> LyricsResult {
        guard result.composer?.isEmpty != false else { return result }
        var result = result
        // The designated credit source first: the song's Apple
        // Music credits. The older sources below stay
        // as fallbacks for songs Apple Music has no
        // credit for.
        if let composer = LyricsClient.sanitizedComposerName(await AppleMusicComposer.lookup(track: track)) {
            result.composer = composer
            return result
        }
        if !tried.contains("lyricsplus"),
           let plus = await lyricsPlus(track: track),
           let composer = LyricsClient.sanitizedComposerName(plus.composer) {
            result.composer = composer
            return result
        }
        if !tried.contains("qq"),
           let qq = await QQMusic.fetchLyrics(track: track),
           let composer = LyricsClient.sanitizedComposerName(qq.composer) {
            result.composer = composer
            return result
        }
        // The remaining credit sources cover different
        // catalogues, so ask them together and take the
        // first answer in the established order instead
        // of waiting on each in turn.
        async let jLyric = JLyricComposer.lookup(track: track)
        async let utaNet = UtaNetComposer.lookup(track: track)
        async let genius = GeniusComposer.lookup(track: track)
        async let musicBrainz = MusicBrainzComposer.lookup(track: track)
        if let composer = LyricsClient.sanitizedComposerName(await jLyric) {
            result.composer = composer
            return result
        }
        if let composer = LyricsClient.sanitizedComposerName(await utaNet) {
            result.composer = composer
            return result
        }
        if let composer = LyricsClient.sanitizedComposerName(await genius) {
            result.composer = composer
            return result
        }
        if let composer = LyricsClient.sanitizedComposerName(await musicBrainz) {
            result.composer = composer
            return result
        }
        return result
    }

    private func fetchLyricsRaw(for track: Track) async throws -> LyricsResult {
        // The Settings lyrics-provider choice only reorders
        // the attempts: the chosen provider is tried first
        // and the rest follow in the standard order, so a
        // miss still falls back instead of showing nothing.
        // A per-track provider choice (saved from the
        // player's lyrics settings) wins over the
        // global Settings preference.
        let preference = LyricsPrefsStore.shared.provider(for: track.videoId)
            ?? UserDefaults.standard.string(forKey: AppSettings.providerKey) ?? "auto"
        var order = ["qq", "lyricsplus", "musixmatch", "petitlyrics", "lrclib", "ytmusic"]
        if preference != "auto", let index = order.firstIndex(of: preference) {
            order.remove(at: index)
            order.insert(preference, at: 0)
        }
        for provider in order {
            switch provider {
            case "qq":
                // QQ Music directly: the same QRC data
                // Lyricify displays, fetched and decrypted
                // from QQ itself.
                if let qq = await QQMusic.fetchLyrics(track: track) {
                    AppLog.log("歌詞: QQ Music を選択 (\(qq.syncedLines?.count ?? 0)行)")
                    return await fillComposer(qq, track: track, tried: ["qq"])
                }
                AppLog.log("歌詞: QQ Music で見つからず次へ")
            case "lyricsplus":
                // LyricsPlus: aggregates Apple Music / QQ /
                // Musixmatch and carries per-syllable timing.
                if let plus = await lyricsPlus(track: track) {
                    AppLog.log("歌詞: LyricsPlus を選択 (\(plus.syncedLines?.count ?? 0)行)")
                    return await fillComposer(plus, track: track, tried: ["lyricsplus"])
                }
                AppLog.log("歌詞: LyricsPlus で見つからず次へ")
            case "musixmatch":
                if let result = await musixmatch(track: track) {
                    AppLog.log("歌詞: Musixmatch を選択")
                    return await fillComposer(result, track: track, tried: ["musixmatch"])
                }
                AppLog.log("歌詞: Musixmatch で見つからず次へ")
            case "petitlyrics":
                if let result = await petitLyrics(track: track) {
                    AppLog.log("歌詞: プチリリ を選択")
                    return await fillComposer(result, track: track, tried: ["petitlyrics"])
                }
                AppLog.log("歌詞: プチリリ で見つからず次へ")
            case "lrclib":
                if let result = await lrclibBest(track: track) {
                    return await fillComposer(result, track: track, tried: [])
                }
                AppLog.log("歌詞: LRCLIB で見つからず次へ")
            default:
                if let result = try? await InnertubeClient.shared.youTubeMusicLyrics(videoId: track.videoId) {
                    AppLog.log("歌詞: YouTube Music を選択")
                    return await fillComposer(result, track: track, tried: [])
                }
                AppLog.log("歌詞: YouTube Music で見つからず次へ")
            }
        }
        // Every attempt missed: run the YouTube Music lookup
        // once more and let its error reach the UI, exactly
        // as the old fixed chain did.
        let last = try await InnertubeClient.shared.youTubeMusicLyrics(videoId: track.videoId)
        return await fillComposer(last, track: track, tried: [])
    }

    /// LRCLIB's three lookups raced in parallel, best score
    /// wins — the third step of the old fixed chain, now one
    /// reorderable attempt.
    private func lrclibBest(track: Track) async -> LyricsResult? {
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
        return nil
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
            URLQueryItem(name: "artist", value: track.displayArtist.isEmpty ? track.artist : track.displayArtist)
        ]
        if track.durationSeconds > 0 {
            items.append(URLQueryItem(name: "duration", value: String(track.durationSeconds)))
        }
        if !track.album.isEmpty {
            items.append(URLQueryItem(name: "album", value: track.displayAlbum))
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
        // Credit lines (when the source includes them) are not
        // lyrics; lift the composer out for the credits line and
        // drop the rest of the block.
        var composer: String? = nil
        var creatorFallback: String? = nil
        lines.removeAll { line in
            let trimmed = line.text.trimmingCharacters(in: .whitespaces)
            guard isCreditLine(trimmed) else { return false }
            if composer == nil { composer = composerName(in: trimmed) }
            if creatorFallback == nil { creatorFallback = creatorFallbackName(in: trimmed) }
            return true
        }
        if composer == nil { composer = creatorFallback }
        // No credit block in the lines: the response
        // metadata's writer list is the next best source
        // for the credits line.
        if composer == nil,
           let metadata = json["metadata"] as? [String: Any],
           let writers = metadata["songWriters"] as? [String] {
            composer = writers.first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        guard !lines.isEmpty else { return nil }
        lines.sort { $0.time < $1.time }
        // The response carries no title/artist to
        // verify against, so use the timing as the
        // same-title different-song guard: lyrics
        // running well past the track's end belong
        // to a different (longer) song.
        if track.durationSeconds > 0, let last = lines.last,
           last.time > Double(track.durationSeconds) + 15 {
            AppLog.log("歌詞: LyricsPlus の歌詞が曲長を大きく超えるため棄却 (last \(Int(last.time))s / \(track.durationSeconds)s)")
            return nil
        }
        for i in lines.indices { lines[i].index = i }
        return LyricsResult(provider: "LyricsPlus", syncedLines: lines, plainLines: nil, composer: composer)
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

    /// Name comparison for LRCLIB entries, where the
    /// featuring credit moves between the title and
    /// the artist and changes shape ("Title (feat. B)"
    /// by "A", "Title" by "A feat. B", "Title [feat. B]"
    /// by "A、B"). Dropping the feat/featuring/ft
    /// token before comparing lets those spellings of
    /// the same credit match each other.
    private func lrclibNormalized(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && !["feat", "featuring", "ft"].contains($0) }
            .joined()
    }

    private func lrclibNameMatch(_ candidate: String, _ target: String) -> Bool {
        let a = lrclibNormalized(candidate)
        let b = lrclibNormalized(target)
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
        let titleOK = lrclibNameMatch(json["trackName"] as? String ?? "", track.title)
        let artistOK = lrclibNameMatch(json["artistName"] as? String ?? "", track.artist)
            || (!track.displayArtist.isEmpty
                && lrclibNameMatch(json["artistName"] as? String ?? "", track.displayArtist))
        // Same-title different-song guard: LRCLIB search — the
        // title-only lookup especially — returns other
        // artists' songs with the same name, and with
        // no adoption floor they won by default.
        // Require the artist to match. The only
        // exception is an exact title with a
        // near-identical duration when the track's
        // artist is ASCII, where a romanised singer
        // name can fail the name check even for the
        // right song. For a non-ASCII artist that
        // exception adopted a different song outright:
        // "Puzzle" by 変な人 (214s) matched CNBLUE's
        // "Puzzle" at exactly 214s (report,
        // 2026-12-16), so there the artist must match.
        let exactTitle = lrclibNormalized(json["trackName"] as? String ?? "") == lrclibNormalized(track.title)
        let durationOK = delta.map { $0 <= 2 } ?? false
        let artistIsASCII = [track.artist, track.displayArtist]
            .allSatisfy { $0.allSatisfy { $0.isASCII } }
        guard titleOK,
              artistOK || (artistIsASCII && exactTitle && durationOK)
        else { return nil }
        // Word timing rides in the lyricsfile field:
        // syncedLyrics is line-timed only, so reading
        // just that field left every LRCLIB result
        // without the per-word timing the progressing
        // highlight needs, even on entries flagged
        // hasWordSync. Prefer the lyricsfile lines
        // (they carry each word's start) and keep the
        // line-timed parse as the fallback.
        var wordLines: [LyricLine] = []
        if let lyricsfile = json["lyricsfile"] as? String, !lyricsfile.isEmpty {
            wordLines = LRCLIBLyricsFileParser.parse(lyricsfile)
        }
        if !wordLines.isEmpty {
            var c = score(synced: true, durationDelta: delta, titleMatch: titleOK, artistMatch: artistOK, provider: "LRCLIB")
            // A word-timed entry beats a line-timed
            // entry of the same song.
            c = Candidate(result: LyricsResult(provider: "LRCLIB", syncedLines: wordLines, plainLines: nil), score: c.score + 50, note: c.note + " wordSync")
            return c
        }
        if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
            let lines = LRCParser.parse(synced)
            if !lines.isEmpty {
                var c = score(synced: true, durationDelta: delta, titleMatch: titleOK, artistMatch: artistOK, provider: "LRCLIB")
                let bonus = lines.contains { !($0.syllables?.isEmpty ?? true) } ? 50 : 0
                c = Candidate(result: LyricsResult(provider: "LRCLIB", syncedLines: lines, plainLines: nil), score: c.score + bonus, note: c.note)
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
        let wordTagRegex = try? NSRegularExpression(pattern: "<(\\d+):(\\d+(?:\\.\\d+)?)>")
        var collected: [(time: Double, text: String, syllables: [LyricSyllable]?)] = []
        for rawLine in raw.components(separatedBy: "\n") {
            let nsLine = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: nsLine.length))
            if matches.isEmpty { continue }
            var body = rawLine
            if let tagRegex = tagRegex {
                body = tagRegex.stringByReplacingMatches(in: body, range: NSRange(location: 0, length: (body as NSString).length), withTemplate: "")
            }
            // Enhanced LRC carries a <mm:ss.xx> tag
            // before each word. Those tags are timing,
            // not text: lift them into syllables and
            // keep only the words themselves on screen.
            var syllables: [LyricSyllable]? = nil
            var text = body
            if let wordTagRegex,
               wordTagRegex.firstMatch(in: body, range: NSRange(location: 0, length: (body as NSString).length)) != nil {
                var segments: [(time: Double, text: String)] = []
                var endTime: Double? = nil
                var cursor = body.startIndex
                var pendingTime: Double? = nil
                let nsBody = body as NSString
                for match in wordTagRegex.matches(in: body, range: NSRange(location: 0, length: nsBody.length)) {
                    guard let whole = Range(match.range, in: body),
                          let minuteRange = Range(match.range(at: 1), in: body),
                          let secondRange = Range(match.range(at: 2), in: body),
                          let minutes = Double(body[minuteRange]),
                          let seconds = Double(body[secondRange]) else { continue }
                    let before = String(body[cursor..<whole.lowerBound])
                    if let pendingTime {
                        if before.isEmpty {
                            endTime = minutes * 60 + seconds
                        } else {
                            segments.append((time: pendingTime, text: before))
                        }
                    }
                    pendingTime = minutes * 60 + seconds
                    cursor = whole.upperBound
                }
                let tail = String(body[cursor...])
                if let pendingTime, !tail.isEmpty {
                    segments.append((time: pendingTime, text: tail))
                }
                text = segments.map(\.text).joined()
                if !segments.isEmpty {
                    syllables = segments.enumerated().map { index, segment in
                        let next = index + 1 < segments.count
                            ? segments[index + 1].time
                            : (endTime ?? segment.time + max(0.2, 0.15 * Double(segment.text.count)))
                        return LyricSyllable(time: segment.time,
                                             duration: max(next - segment.time, 0.05),
                                             text: segment.text)
                    }
                }
            }
            text = text.trimmingCharacters(in: .whitespaces)
            if text.isEmpty { continue }
            for match in matches {
                guard match.numberOfRanges >= 3,
                      let minuteRange = Range(match.range(at: 1), in: rawLine),
                      let secondRange = Range(match.range(at: 2), in: rawLine),
                      let minutes = Double(rawLine[minuteRange]),
                      let seconds = Double(rawLine[secondRange]) else { continue }
                collected.append((time: minutes * 60 + seconds, text: text, syllables: syllables))
            }
        }
        collected.sort { $0.time < $1.time }
        var lines: [LyricLine] = []
        for (index, entry) in collected.enumerated() {
            lines.append(LyricLine(index: index, time: entry.time, text: entry.text, syllables: entry.syllables))
        }
        return lines
    }
}

/// LRCLIB's lyricsfile field: a small YAML document
/// whose lines each carry start_ms/end_ms and a words
/// list with a start_ms per word. That word timing is
/// what hasWordSync flags; syncedLyrics alone is
/// line-timed. Only the shape the field actually
/// uses is parsed here (plain, single-quoted and
/// double-quoted scalars under lines/words), and a
/// document that does not parse into timed lines
/// yields nothing, leaving the line-timed fallback.
enum LRCLIBLyricsFileParser {
    private struct Word {
        var text = ""
        var startMS: Double? = nil
        var endMS: Double? = nil
    }

    private struct Entry {
        var text = ""
        var startMS: Double? = nil
        var endMS: Double? = nil
        var words: [Word] = []
    }

    static func parse(_ raw: String) -> [LyricLine] {
        var entries: [Entry] = []
        var inLines = false
        var current: Entry? = nil
        var currentWord: Word? = nil

        func finishWord() {
            if let word = currentWord, current != nil {
                current?.words.append(word)
            }
            currentWord = nil
        }
        func finishEntry() {
            finishWord()
            if let entry = current {
                entries.append(entry)
            }
            current = nil
        }

        for rawLine in raw.components(separatedBy: "\n") {
            let line = rawLine.hasSuffix("\r") ? String(rawLine.dropLast()) : rawLine
            if !inLines {
                if line == "lines:" { inLines = true }
                continue
            }
            // The plain: block (and anything else at
            // the top level) ends the lines list.
            if !line.isEmpty, !line.hasPrefix(" "), !line.hasPrefix("- ") {
                break
            }
            if line.hasPrefix("- ") {
                finishEntry()
                current = Entry()
                if let value = scalarValue(in: String(line.dropFirst(2)), key: "text") {
                    current?.text = value
                }
                continue
            }
            guard current != nil else { continue }
            if line.hasPrefix("  - ") {
                finishWord()
                currentWord = Word()
                if let value = scalarValue(in: String(line.dropFirst(4)), key: "text") {
                    currentWord?.text = value
                }
                continue
            }
            if line.hasPrefix("    ") {
                let field = String(line.dropFirst(4))
                if let value = scalarValue(in: field, key: "start_ms") {
                    currentWord?.startMS = Double(value)
                } else if let value = scalarValue(in: field, key: "end_ms") {
                    currentWord?.endMS = Double(value)
                } else if let value = scalarValue(in: field, key: "text") {
                    currentWord?.text = value
                }
                continue
            }
            if line.hasPrefix("  ") {
                let field = String(line.dropFirst(2))
                if let value = scalarValue(in: field, key: "start_ms") {
                    current?.startMS = Double(value)
                } else if let value = scalarValue(in: field, key: "end_ms") {
                    current?.endMS = Double(value)
                } else if let value = scalarValue(in: field, key: "text") {
                    current?.text = value
                }
                continue
            }
        }
        finishEntry()

        var lines: [LyricLine] = []
        for (entryIndex, entry) in entries.enumerated() {
            let text = entry.text.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { continue }
            let timedWords = entry.words.filter { $0.startMS != nil && !$0.text.isEmpty }
            let startMS = entry.startMS ?? timedWords.first?.startMS
            guard let startMS else { continue }
            var syllables: [LyricSyllable]? = nil
            if !timedWords.isEmpty {
                syllables = timedWords.enumerated().map { index, word in
                    let wordStart = word.startMS ?? startMS
                    let nextStart = index + 1 < timedWords.count
                        ? timedWords[index + 1].startMS
                        : nil
                    let nextLineStart = entryIndex + 1 < entries.count
                        ? entries[entryIndex + 1].startMS
                        : nil
                    let endMS = word.endMS ?? nextStart ?? entry.endMS
                        ?? nextLineStart
                        ?? wordStart + max(200, 150 * Double(word.text.count))
                    return LyricSyllable(
                        time: wordStart / 1000,
                        duration: max(endMS - wordStart, 50) / 1000,
                        text: word.text)
                }
            }
            lines.append(LyricLine(index: lines.count,
                                   time: startMS / 1000,
                                   text: text,
                                   syllables: syllables))
        }
        lines.sort { $0.time < $1.time }
        for i in lines.indices { lines[i].index = i }
        return lines
    }

    /// The scalar after "key:" in one YAML line,
    /// unquoted. Plain scalars keep their inner
    /// spacing; quoted ones keep leading/trailing
    /// spaces that are part of the sung text.
    private static func scalarValue(in field: String, key: String) -> String? {
        guard field.hasPrefix(key + ":") else { return nil }
        var value = String(field.dropFirst(key.count + 1))
        if value.hasPrefix(" ") { value = String(value.dropFirst()) }
        if value.count >= 2, value.hasPrefix("'"), value.hasSuffix("'") {
            return String(value.dropFirst().dropLast())
                .replacingOccurrences(of: "''", with: "'")
        }
        if value.count >= 2, value.hasPrefix("\""), value.hasSuffix("\"") {
            return String(value.dropFirst().dropLast())
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return value.trimmingCharacters(in: .whitespaces)
    }
}


/// Lyrics fetched directly from QQ Music, the same source Lyricify
/// prefers: search the QQ catalog, download the encrypted QRC
/// (word-timed) lyrics, decrypt and parse them. When this succeeds
/// the timing data is identical to what Lyricify displays, because
/// both read the same QRC payload. Any failure returns nil and the
/// caller falls back to the other providers.
///
/// The QRC decryption (a DES variant) is ported from
/// Lyricify-Lyrics-Helper (Apache License 2.0, (c) WXRIW and
/// contributors) -- the bit-level behaviour, including its S-box
/// tables, is reproduced exactly; it was verified against real QQ
/// payloads before being ported.
enum QQMusic {

    private static let userAgent = "Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/63.0.3239.132 Safari/537.36"

    static func fetchLyrics(track: Track) async -> LyricsResult? {
        guard let songId = await searchSongId(track: track) else { return nil }
        guard let qrc = await fetchQrc(songId: songId) else { return nil }
        let parsed = parseQrc(qrc, track: track)
        guard parsed.lines.count >= 5 else { return nil }
        // Lyrics running well past the track's end
        // belong to a different (longer) song.
        if track.durationSeconds > 0,
           let last = parsed.lines.map(\.time).max(),
           last > Double(track.durationSeconds) + 15 {
            AppLog.log("歌詞: QQ Music の歌詞が曲長を大きく超えるため棄却 (last \(Int(last))s / \(track.durationSeconds)s)")
            return nil
        }
        return LyricsResult(provider: "QQ Music", syncedLines: parsed.lines, plainLines: nil, composer: parsed.composer)
    }

    // MARK: - Search

    private static func searchSongId(track: Track) async -> Int? {
        let queryArtist = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        let query = queryArtist.isEmpty ? track.title : "\(track.title) \(queryArtist)"
        let body: [String: Any] = [
            "req_1": [
                "method": "DoSearchForQQMusicDesktop",
                "module": "music.search.SearchCgiService",
                "param": [
                    "num_per_page": 10,
                    "page_num": 1,
                    "query": query,
                    "search_type": 0
                ]
            ]
        ]
        guard let bodyData = try? JSONSerialization.data(withJSONObject: body),
              let url = URL(string: "https://u6.y.qq.com/cgi-bin/musicu.fcg")
        else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = bodyData
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("https://c.y.qq.com/", forHTTPHeaderField: "Referer")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let req = json["req_1"] as? [String: Any],
              let dataNode = req["data"] as? [String: Any],
              let bodyNode = dataNode["body"] as? [String: Any],
              let songNode = bodyNode["song"] as? [String: Any],
              let list = songNode["list"] as? [[String: Any]]
        else { return nil }

        var bestId: Int? = nil
        var bestScore = Int.min
        var bestArtistMatched = false
        var bestExactTitle = false
        var bestDurationDelta: Int? = nil
        for song in list {
            guard let id = (song["id"] as? NSNumber)?.intValue,
                  let name = song["name"] as? String
            else { continue }
            var score = 0
            let exactTitle = name == track.title
            if exactTitle {
                score += 60
            } else if name.contains(track.title) || track.title.contains(name) {
                score += 30
            }
            let singers = (song["singer"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
            let artistNames = [track.artist, track.displayArtist].filter { !$0.isEmpty }
            let artistMatched = singers.contains { singer in
                artistNames.contains {
                    singer.caseInsensitiveCompare($0) == .orderedSame
                        || singer.contains($0) || $0.contains(singer)
                }
            }
            if artistMatched {
                score += 40
            }
            var durationDelta: Int? = nil
            if track.durationSeconds > 0, let interval = (song["interval"] as? NSNumber)?.intValue {
                durationDelta = abs(interval - track.durationSeconds)
                score -= min(durationDelta! * 2, 40)
            }
            if score > bestScore {
                bestScore = score
                bestId = id
                bestArtistMatched = artistMatched
                bestExactTitle = exactTitle
                bestDurationDelta = durationDelta
            }
        }
        guard let bestId, bestScore >= 50 else { return nil }
        // Same-title different-song guard: an exact title alone
        // scored 60, over the old threshold, so
        // another artist's same-name song was adopted
        // whenever the right song was missing. Now
        // the artist must match, or the title must be
        // exact with a near-identical duration
        // (romanised singer names fail the name check
        // even for the right song).
        if bestArtistMatched { return bestId }
        let artistIsASCII = [track.artist, track.displayArtist].allSatisfy { $0.allSatisfy { $0.isASCII } }
        if artistIsASCII, bestExactTitle, let delta = bestDurationDelta, delta <= 2 { return bestId }
        if track.artist.isEmpty, track.displayArtist.isEmpty { return bestId }
        AppLog.log("歌詞: QQ Music の候補を同名別曲の疑いで棄却 (score \(bestScore))")
        return nil
    }

    // MARK: - QRC download, decrypt, inflate

    private static func fetchQrc(songId: Int) async -> String? {
        guard let url = URL(string: "https://c.y.qq.com/qqmusic/fcgi-bin/lyric_download.fcg") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("https://c.y.qq.com/", forHTTPHeaderField: "Referer")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = "version=15&miniversion=82&lrctype=4&musicid=\(songId)".data(using: .utf8)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let xml = String(data: data, encoding: .utf8)
        else { return nil }
        guard let hex = extractContentHex(xml),
              let encrypted = hexToBytes(hex),
              encrypted.count % 8 == 0, !encrypted.isEmpty
        else { return nil }
        let decrypted = QrcDes.decrypt(encrypted)
        guard let inflated = inflate(zlibData: decrypted),
              let text = String(data: Data(inflated), encoding: .utf8)
        else { return nil }
        return text
    }

    private static func extractContentHex(_ xml: String) -> String? {
        // The main lyric payload is the first <content ...> element
        // (<contentts> and <contentroma> are translation / romaji).
        guard let regex = try? NSRegularExpression(pattern: "<content [^>]*>(?:<!\\[CDATA\\[)?\\s*([0-9A-Fa-f\\s]+)") else { return nil }
        let range = NSRange(xml.startIndex..., in: xml)
        guard let match = regex.firstMatch(in: xml, range: range),
              let hexRange = Range(match.range(at: 1), in: xml)
        else { return nil }
        return String(xml[hexRange]).filter { !$0.isWhitespace }
    }

    private static func hexToBytes(_ hex: String) -> [UInt8]? {
        guard hex.count % 2 == 0 else { return nil }
        var bytes: [UInt8] = []
        bytes.reserveCapacity(hex.count / 2)
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            bytes.append(byte)
            index = next
        }
        return bytes
    }

    /// The decrypted payload is zlib-wrapped deflate; the
    /// Compression framework's COMPRESSION_ZLIB is the raw deflate
    /// stream, so strip the 2-byte zlib header and 4-byte Adler-32.
    private static func inflate(zlibData: [UInt8]) -> [UInt8]? {
        guard zlibData.count > 6 else { return nil }
        let raw = Array(zlibData[2..<(zlibData.count - 4)])
        var capacity = max(raw.count * 6, 65536)
        while capacity <= (1 << 22) {
            var dst = [UInt8](repeating: 0, count: capacity)
            let written = raw.withUnsafeBufferPointer { src in
                dst.withUnsafeMutableBufferPointer { buffer in
                    compression_decode_buffer(buffer.baseAddress!, capacity,
                                              src.baseAddress!, raw.count,
                                              nil, COMPRESSION_ZLIB)
                }
            }
            if written > 0 { return Array(dst.prefix(written)) }
            capacity *= 2
        }
        return nil
    }

    // MARK: - QRC parsing

    private static func parseQrc(_ xml: String, track: Track) -> (lines: [LyricLine], composer: String?) {
        guard let regex = try? NSRegularExpression(pattern: "LyricContent=\"([^\"]*)\""),
              let match = regex.firstMatch(in: xml, range: NSRange(xml.startIndex..., in: xml)),
              let contentRange = Range(match.range(at: 1), in: xml)
        else { return ([], nil) }
        var content = String(xml[contentRange])
        content = content
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&amp;", with: "&")

        guard let lineRegex = try? NSRegularExpression(pattern: "^\\[(\\d+),(\\d+)\\](.*)$"),
              let segmentRegex = try? NSRegularExpression(pattern: "([^\\(\\[]*)\\((\\d+),(\\d+)\\)")
        else { return ([], nil) }

        var composer: String? = nil
        var creatorFallback: String? = nil
        var lines: [LyricLine] = []
        for rawLine in content.components(separatedBy: "\n") {
            let lineRange = NSRange(rawLine.startIndex..., in: rawLine)
            guard let lineMatch = lineRegex.firstMatch(in: rawLine, range: lineRange),
                  let startRange = Range(lineMatch.range(at: 1), in: rawLine),
                  let bodyRange = Range(lineMatch.range(at: 3), in: rawLine),
                  let lineStartMs = Double(rawLine[startRange])
            else { continue }
            let body = String(rawLine[bodyRange])
            let bodyRangeNs = NSRange(body.startIndex..., in: body)
            var syllables: [LyricSyllable] = []
            var text = ""
            for segment in segmentRegex.matches(in: body, range: bodyRangeNs) {
                guard let textRange = Range(segment.range(at: 1), in: body),
                      let timeRange = Range(segment.range(at: 2), in: body),
                      let durationRange = Range(segment.range(at: 3), in: body),
                      let startMs = Double(body[timeRange]),
                      let durationMs = Double(body[durationRange])
                else { continue }
                let segmentText = String(body[textRange])
                text += segmentText
                syllables.append(LyricSyllable(time: startMs / 1000, duration: durationMs / 1000, text: segmentText))
            }
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !syllables.isEmpty else { continue }
            // Drop the credit block QRC prepends (title / writer /
            // composer lines), like the aggregated providers do;
            // keep the composer's name for the credits line.
            if isCreditLine(trimmed) {
                if composer == nil { composer = composerName(in: trimmed) }
                if creatorFallback == nil { creatorFallback = creatorFallbackName(in: trimmed) }
                continue
            }
            if !track.title.isEmpty, !track.artist.isEmpty,
               trimmed.hasPrefix(track.title),
               trimmed.range(of: track.artist, options: .caseInsensitive) != nil {
                continue
            }
            lines.append(LyricLine(index: 0, time: lineStartMs / 1000, text: text, syllables: syllables))
        }
        lines.sort { $0.time < $1.time }
        for i in lines.indices { lines[i].index = i }
        return (lines, composer ?? creatorFallback)
    }
}

// MARK: - QRC decryption (DES variant, ported from Lyricify-Lyrics-Helper)

private enum QrcDes {

    private static let key: [UInt8] = Array("!@#)(*$%123ZXC!@!@#)(NHL".utf8)

    static func decrypt(_ encrypted: [UInt8]) -> [UInt8] {
        let schedule = tripleDesKeySetup(mode: 0) // DECRYPT
        var out: [UInt8] = []
        out.reserveCapacity(encrypted.count)
        for offset in stride(from: 0, to: encrypted.count, by: 8) {
            let block = Array(encrypted[offset..<(offset + 8)])
            out += crypt(crypt(crypt(block, schedule[0]), schedule[1]), schedule[2])
        }
        return out
    }

    // MARK: bit helpers (mirror the reference implementation)

    private static func bitNum(_ a: [UInt8], _ b: Int, _ c: Int) -> UInt32 {
        (UInt32(a[(b / 32) * 4 + 3 - (b % 32) / 8]) >> (7 - (b % 8)) & 0x01) << c
    }

    private static func bitNumIntr(_ a: UInt32, _ b: Int, _ c: Int) -> UInt32 {
        ((a >> (31 - b)) & 0x00000001) << c
    }

    private static func bitNumIntl(_ a: UInt32, _ b: Int, _ c: Int) -> UInt32 {
        ((a << b) & 0x80000000) >> c
    }

    private static func sboxBit(_ a: UInt8) -> Int {
        Int((a & 0x20) | ((a & 0x1F) >> 1) | ((a & 0x01) << 4))
    }

    private static let sbox1: [UInt8] = [14, 4, 13, 1, 2, 15, 11, 8, 3, 10, 6, 12, 5, 9, 0, 7, 0, 15, 7, 4, 14, 2, 13, 1, 10, 6, 12, 11, 9, 5, 3, 8, 4, 1, 14, 8, 13, 6, 2, 11, 15, 12, 9, 7, 3, 10, 5, 0, 15, 12, 8, 2, 4, 9, 1, 7, 5, 11, 3, 14, 10, 0, 6, 13]
    private static let sbox2: [UInt8] = [15, 1, 8, 14, 6, 11, 3, 4, 9, 7, 2, 13, 12, 0, 5, 10, 3, 13, 4, 7, 15, 2, 8, 15, 12, 0, 1, 10, 6, 9, 11, 5, 0, 14, 7, 11, 10, 4, 13, 1, 5, 8, 12, 6, 9, 3, 2, 15, 13, 8, 10, 1, 3, 15, 4, 2, 11, 6, 7, 12, 0, 5, 14, 9]
    private static let sbox3: [UInt8] = [10, 0, 9, 14, 6, 3, 15, 5, 1, 13, 12, 7, 11, 4, 2, 8, 13, 7, 0, 9, 3, 4, 6, 10, 2, 8, 5, 14, 12, 11, 15, 1, 13, 6, 4, 9, 8, 15, 3, 0, 11, 1, 2, 12, 5, 10, 14, 7, 1, 10, 13, 0, 6, 9, 8, 7, 4, 15, 14, 3, 11, 5, 2, 12]
    private static let sbox4: [UInt8] = [7, 13, 14, 3, 0, 6, 9, 10, 1, 2, 8, 5, 11, 12, 4, 15, 13, 8, 11, 5, 6, 15, 0, 3, 4, 7, 2, 12, 1, 10, 14, 9, 10, 6, 9, 0, 12, 11, 7, 13, 15, 1, 3, 14, 5, 2, 8, 4, 3, 15, 0, 6, 10, 10, 13, 8, 9, 4, 5, 11, 12, 7, 2, 14]
    private static let sbox5: [UInt8] = [2, 12, 4, 1, 7, 10, 11, 6, 8, 5, 3, 15, 13, 0, 14, 9, 14, 11, 2, 12, 4, 7, 13, 1, 5, 0, 15, 10, 3, 9, 8, 6, 4, 2, 1, 11, 10, 13, 7, 8, 15, 9, 12, 5, 6, 3, 0, 14, 11, 8, 12, 7, 1, 14, 2, 13, 6, 15, 0, 9, 10, 4, 5, 3]
    private static let sbox6: [UInt8] = [12, 1, 10, 15, 9, 2, 6, 8, 0, 13, 3, 4, 14, 7, 5, 11, 10, 15, 4, 2, 7, 12, 9, 5, 6, 1, 13, 14, 0, 11, 3, 8, 9, 14, 15, 5, 2, 8, 12, 3, 7, 0, 4, 10, 1, 13, 11, 6, 4, 3, 2, 12, 9, 5, 15, 10, 11, 14, 1, 7, 6, 0, 8, 13]
    private static let sbox7: [UInt8] = [4, 11, 2, 14, 15, 0, 8, 13, 3, 12, 9, 7, 5, 10, 6, 1, 13, 0, 11, 7, 4, 9, 1, 10, 14, 3, 5, 12, 2, 15, 8, 6, 1, 4, 11, 13, 12, 3, 7, 14, 10, 15, 6, 8, 0, 5, 9, 2, 6, 11, 13, 8, 1, 4, 10, 7, 9, 5, 0, 15, 14, 2, 3, 12]
    private static let sbox8: [UInt8] = [13, 2, 8, 4, 6, 15, 11, 1, 10, 9, 3, 14, 5, 0, 12, 7, 1, 15, 13, 8, 10, 3, 7, 4, 12, 5, 6, 11, 0, 14, 9, 2, 7, 11, 4, 1, 9, 12, 14, 2, 0, 6, 10, 13, 15, 3, 5, 8, 2, 1, 14, 7, 4, 10, 8, 13, 15, 12, 9, 0, 3, 5, 6, 11]

    private static func keySchedule(key: [UInt8], mode: UInt32) -> [[UInt8]] {
        let keyRndShift: [UInt32] = [1, 1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1]
        let keyPermC: [Int] = [56, 48, 40, 32, 24, 16, 8, 0, 57, 49, 41, 33, 25, 17, 9, 1, 58, 50, 42, 34, 26, 18, 10, 2, 59, 51, 43, 35]
        let keyPermD: [Int] = [62, 54, 46, 38, 30, 22, 14, 6, 61, 53, 45, 37, 29, 21, 13, 5, 60, 52, 44, 36, 28, 20, 12, 4, 27, 19, 11, 3]
        let keyCompression: [Int] = [13, 16, 10, 23, 0, 4, 2, 27, 14, 5, 20, 9, 22, 18, 11, 3, 25, 7, 15, 6, 26, 19, 12, 1, 40, 51, 30, 36, 46, 54, 29, 39, 50, 44, 32, 47, 43, 48, 38, 55, 33, 52, 45, 41, 49, 35, 28, 31]

        var schedule = [[UInt8]](repeating: [UInt8](repeating: 0, count: 6), count: 16)
        var c: UInt32 = 0
        var d: UInt32 = 0
        for i in 0..<28 {
            let j = 31 - i
            c |= bitNum(key, keyPermC[i], j)
            d |= bitNum(key, keyPermD[i], j)
        }
        for i in 0..<16 {
            let shift = Int(keyRndShift[i])
            c = ((c << shift) | (c >> (28 - shift))) & 0xFFFFFFF0
            d = ((d << shift) | (d >> (28 - shift))) & 0xFFFFFFF0
            let toGen = mode == 0 ? 15 - i : i // DECRYPT == 0
            for j in 0..<24 {
                schedule[toGen][j / 8] |= UInt8(bitNumIntr(c, keyCompression[j], 7 - (j % 8)))
            }
            for j in 24..<48 {
                schedule[toGen][j / 8] |= UInt8(bitNumIntr(d, keyCompression[j] - 27, 7 - (j % 8)))
            }
        }
        return schedule
    }

    private static func tripleDesKeySetup(mode: UInt32) -> [[[UInt8]]] {
        if mode == 1 { // ENCRYPT
            return [
                keySchedule(key: Array(key[0..<8]), mode: mode),
                keySchedule(key: Array(key[8..<16]), mode: 0),
                keySchedule(key: Array(key[16..<24]), mode: mode)
            ]
        }
        return [
            keySchedule(key: Array(key[16..<24]), mode: mode),
            keySchedule(key: Array(key[8..<16]), mode: 1),
            keySchedule(key: Array(key[0..<8]), mode: mode)
        ]
    }

    private static func ip(_ input: [UInt8]) -> [UInt32] {
        var state: [UInt32] = [0, 0]
        state[0] = bitNum(input, 57, 31) | bitNum(input, 49, 30) | bitNum(input, 41, 29) | bitNum(input, 33, 28) |
            bitNum(input, 25, 27) | bitNum(input, 17, 26) | bitNum(input, 9, 25) | bitNum(input, 1, 24) |
            bitNum(input, 59, 23) | bitNum(input, 51, 22) | bitNum(input, 43, 21) | bitNum(input, 35, 20) |
            bitNum(input, 27, 19) | bitNum(input, 19, 18) | bitNum(input, 11, 17) | bitNum(input, 3, 16) |
            bitNum(input, 61, 15) | bitNum(input, 53, 14) | bitNum(input, 45, 13) | bitNum(input, 37, 12) |
            bitNum(input, 29, 11) | bitNum(input, 21, 10) | bitNum(input, 13, 9) | bitNum(input, 5, 8) |
            bitNum(input, 63, 7) | bitNum(input, 55, 6) | bitNum(input, 47, 5) | bitNum(input, 39, 4) |
            bitNum(input, 31, 3) | bitNum(input, 23, 2) | bitNum(input, 15, 1) | bitNum(input, 7, 0)
        state[1] = bitNum(input, 56, 31) | bitNum(input, 48, 30) | bitNum(input, 40, 29) | bitNum(input, 32, 28) |
            bitNum(input, 24, 27) | bitNum(input, 16, 26) | bitNum(input, 8, 25) | bitNum(input, 0, 24) |
            bitNum(input, 58, 23) | bitNum(input, 50, 22) | bitNum(input, 42, 21) | bitNum(input, 34, 20) |
            bitNum(input, 26, 19) | bitNum(input, 18, 18) | bitNum(input, 10, 17) | bitNum(input, 2, 16) |
            bitNum(input, 60, 15) | bitNum(input, 52, 14) | bitNum(input, 44, 13) | bitNum(input, 36, 12) |
            bitNum(input, 28, 11) | bitNum(input, 20, 10) | bitNum(input, 12, 9) | bitNum(input, 4, 8) |
            bitNum(input, 62, 7) | bitNum(input, 54, 6) | bitNum(input, 46, 5) | bitNum(input, 38, 4) |
            bitNum(input, 30, 3) | bitNum(input, 22, 2) | bitNum(input, 14, 1) | bitNum(input, 6, 0)
        return state
    }

    private static func invIp(_ state: [UInt32]) -> [UInt8] {
        func byteFrom(_ a: Int) -> UInt8 {
            UInt8(bitNumIntr(state[1], a, 7) | bitNumIntr(state[0], a, 6) |
                  bitNumIntr(state[1], a + 8, 5) | bitNumIntr(state[0], a + 8, 4) |
                  bitNumIntr(state[1], a + 16, 3) | bitNumIntr(state[0], a + 16, 2) |
                  bitNumIntr(state[1], a + 24, 1) | bitNumIntr(state[0], a + 24, 0))
        }
        var out = [UInt8](repeating: 0, count: 8)
        out[3] = byteFrom(7)
        out[2] = byteFrom(6)
        out[1] = byteFrom(5)
        out[0] = byteFrom(4)
        out[7] = byteFrom(3)
        out[6] = byteFrom(2)
        out[5] = byteFrom(1)
        out[4] = byteFrom(0)
        return out
    }

    private static func f(_ state: UInt32, _ key: [UInt8]) -> UInt32 {
        let t1 = bitNumIntl(state, 31, 0) | ((state & 0xF0000000) >> 1) | bitNumIntl(state, 4, 5) |
            bitNumIntl(state, 3, 6) | ((state & 0x0F000000) >> 3) | bitNumIntl(state, 8, 11) |
            bitNumIntl(state, 7, 12) | ((state & 0x00F00000) >> 5) | bitNumIntl(state, 12, 17) |
            bitNumIntl(state, 11, 18) | ((state & 0x000F0000) >> 7) | bitNumIntl(state, 16, 23)
        let t2 = bitNumIntl(state, 15, 0) | ((state & 0x0000F000) << 15) | bitNumIntl(state, 20, 5) |
            bitNumIntl(state, 19, 6) | ((state & 0x00000F00) << 13) | bitNumIntl(state, 24, 11) |
            bitNumIntl(state, 23, 12) | ((state & 0x000000F0) << 11) | bitNumIntl(state, 28, 17) |
            bitNumIntl(state, 27, 18) | ((state & 0x0000000F) << 9) | bitNumIntl(state, 0, 23)
        var lrg: [UInt8] = [
            UInt8((t1 >> 24) & 0xFF), UInt8((t1 >> 16) & 0xFF), UInt8((t1 >> 8) & 0xFF),
            UInt8((t2 >> 24) & 0xFF), UInt8((t2 >> 16) & 0xFF), UInt8((t2 >> 8) & 0xFF)
        ]
        for i in 0..<6 { lrg[i] ^= key[i] }
        var result = (UInt32(sbox1[sboxBit(lrg[0] >> 2)]) << 28) |
            (UInt32(sbox2[sboxBit(((lrg[0] & 0x03) << 4) | (lrg[1] >> 4))]) << 24) |
            (UInt32(sbox3[sboxBit(((lrg[1] & 0x0F) << 2) | (lrg[2] >> 6))]) << 20) |
            (UInt32(sbox4[sboxBit(lrg[2] & 0x3F)]) << 16) |
            (UInt32(sbox5[sboxBit(lrg[3] >> 2)]) << 12) |
            (UInt32(sbox6[sboxBit(((lrg[3] & 0x03) << 4) | (lrg[4] >> 4))]) << 8) |
            (UInt32(sbox7[sboxBit(((lrg[4] & 0x0F) << 2) | (lrg[5] >> 6))]) << 4) |
            UInt32(sbox8[sboxBit(lrg[5] & 0x3F)])
        result = bitNumIntl(result, 15, 0) | bitNumIntl(result, 6, 1) | bitNumIntl(result, 19, 2) |
            bitNumIntl(result, 20, 3) | bitNumIntl(result, 28, 4) | bitNumIntl(result, 11, 5) |
            bitNumIntl(result, 27, 6) | bitNumIntl(result, 16, 7) | bitNumIntl(result, 0, 8) |
            bitNumIntl(result, 14, 9) | bitNumIntl(result, 22, 10) | bitNumIntl(result, 25, 11) |
            bitNumIntl(result, 4, 12) | bitNumIntl(result, 17, 13) | bitNumIntl(result, 30, 14) |
            bitNumIntl(result, 9, 15) | bitNumIntl(result, 1, 16) | bitNumIntl(result, 7, 17) |
            bitNumIntl(result, 23, 18) | bitNumIntl(result, 13, 19) | bitNumIntl(result, 31, 20) |
            bitNumIntl(result, 26, 21) | bitNumIntl(result, 2, 22) | bitNumIntl(result, 8, 23) |
            bitNumIntl(result, 18, 24) | bitNumIntl(result, 12, 25) | bitNumIntl(result, 29, 26) |
            bitNumIntl(result, 5, 27) | bitNumIntl(result, 21, 28) | bitNumIntl(result, 10, 29) |
            bitNumIntl(result, 3, 30) | bitNumIntl(result, 24, 31)
        return result
    }

    private static func crypt(_ input: [UInt8], _ schedule: [[UInt8]]) -> [UInt8] {
        var state = ip(input)
        for idx in 0..<15 {
            let t = state[1]
            state[1] = f(state[1], schedule[idx]) ^ state[0]
            state[0] = t
        }
        state[0] = f(state[1], schedule[15]) ^ state[0]
        return invIp(state)
    }
}


// MARK: - Composer lookup (J-Lyric)

/// Composer lookup against J-Lyric (j-lyric.net), a
/// plain-HTML lyrics site whose song pages carry a
/// credit line (作詞：…　作曲：…). Several title and
/// artist spellings are tried, and only a result
/// whose title matches the track (core title
/// included) is followed, so a same-title song by
/// someone else is never credited by mistake. A
/// lyricist-only credit is kept as the fallback.
/// Answers (including "no credit") are cached per
/// title + artist; a lookup that never completed is
/// not cached.
private enum JLyricComposer {
    static func lookup(track: Track) async -> String? {
        let key = "jlComposer3:" + track.title + "|" + track.artist
        if let cached = UserDefaults.standard.string(forKey: key) {
            return cached.isEmpty ? nil : cached
        }
        guard let answer = await fetch(track: track) else { return nil }
        UserDefaults.standard.set(answer ?? "", forKey: key)
        return answer
    }

    /// The creator's name, or nil when no matching
    /// song page carries a credit. A nil OUTER
    /// optional means the lookup did not complete.
    private static func fetch(track: Track) async -> String?? {
        var pairs: [(title: String, artist: String)] = []
        for artist in creatorArtistVariants(track).prefix(3) {
            for title in creatorTitleVariants(track) {
                pairs.append((title, artist))
            }
        }
        var completed = false
        var sawPageFailure = false
        var fallback: String? = nil
        for pair in pairs.prefix(6) {
            var comps = URLComponents(string: "https://j-lyric.net/search.php")
            comps?.queryItems = [
                URLQueryItem(name: "kt", value: pair.title),
                URLQueryItem(name: "ka", value: pair.artist),
                URLQueryItem(name: "kl", value: ""),
                URLQueryItem(name: "ex", value: "on"),
                URLQueryItem(name: "ct", value: "2"),
                URLQueryItem(name: "ca", value: "2"),
                URLQueryItem(name: "cl", value: "2")
            ]
            guard let url = comps?.url, let html = await getString(url) else { continue }
            completed = true
            for path in resultPaths(in: html, track: track).prefix(5) {
                guard let pageURL = URL(string: "https://j-lyric.net" + path),
                      let page = await getString(pageURL)
                else { sawPageFailure = true; continue }
                if let name = credit(in: page, labels: [
                    "作詞・作曲", "作詞／作曲", "作詞/作曲", "作詞作曲",
                    "作曲者", "作曲"
                ]) {
                    return .some(name)
                }
                if fallback == nil {
                    fallback = credit(in: page, labels: ["作詞者", "作詞"])
                }
            }
            if fallback != nil { break }
        }
        if fallback == nil, sawPageFailure { return nil }
        return completed ? .some(fallback) : nil
    }

    /// Song-page paths whose link text matches the
    /// track title (core title included).
    private static func resultPaths(in html: String, track: Track) -> [String] {
        let pattern = "<a href=\"(/artist/[a-z0-9]+/l[0-9]+\\.html)\"[^>]*>([^<]+)</a>"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var paths: [String] = []
        for match in regex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
            guard let pathRange = Range(match.range(at: 1), in: html),
                  let textRange = Range(match.range(at: 2), in: html)
            else { continue }
            let text = creatorDecodedHTMLText(String(html[textRange]))
            if creatorTitleMatches(text, track: track) {
                let path = String(html[pathRange])
                if !paths.contains(path) { paths.append(path) }
            }
        }
        return paths
    }

    /// A credit from a song page: the credit line
    /// above the lyrics first, then the page
    /// description's "…、作曲：…です" form.
    private static func credit(in page: String, labels: [String]) -> String? {
        if let sml = firstMatch(in: page, pattern: "<p class=\"sml\">(.*?)</p>") {
            let text = creatorStrippedHTMLText(sml)
            if let name = creditValue(in: text, labels: labels) { return name }
        }
        for label in labels {
            if let name = firstMatch(in: page,
                                     pattern: "\(label)\\s*[：:]([^<]{1,60}?)です") {
                return cleaned(name)
            }
        }
        return nil
    }

    /// LABEL：NAME inside a credit line; NAME runs to
    /// the next credit label or the line's end.
    private static func creditValue(in text: String, labels: [String]) -> String? {
        for label in labels {
            guard let raw = firstMatch(in: text,
                                       pattern: "\(label)\\s*[：:]\\s*([^　\\n]+)")
            else { continue }
            var value = raw
            for next in ["作詞", "作曲", "編曲"] {
                if let range = value.range(of: next), range.lowerBound != value.startIndex {
                    value = String(value[..<range.lowerBound])
                }
            }
            if let name = cleaned(value) { return name }
        }
        return nil
    }

    private static func cleaned(_ s: String) -> String? {
        let value = creatorDecodedHTMLText(s)
            .trimmingCharacters(in: CharacterSet(charactersIn: "　 "))
        return value.isEmpty ? nil : value
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text)
        else { return nil }
        return String(text[range])
    }

    private static func getString(_ url: URL) async -> String? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("ja", forHTTPHeaderField: "Accept-Language")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Composer lookup (Uta-Net)

/// Composer lookup against Uta-Net (uta-net.com).
/// Its title search result table carries the singer,
/// lyricist, composer and arranger in separate
/// columns, which covers Japanese releases the
/// other sources miss. A row only counts when both
/// its title and its singer match the track; when
/// the table shape is not recognised, matching song
/// pages are followed and their credit lines read
/// instead. A region-block page counts as an
/// incomplete lookup and is never cached.
private enum UtaNetComposer {
    static func lookup(track: Track) async -> String? {
        let key = "utaNetComposer1:" + track.title + "|" + track.artist
        if let cached = UserDefaults.standard.string(forKey: key) {
            return cached.isEmpty ? nil : cached
        }
        guard let answer = await fetch(track: track) else { return nil }
        UserDefaults.standard.set(answer ?? "", forKey: key)
        return answer
    }

    private static func fetch(track: Track) async -> String?? {
        var completed = false
        var sawPageFailure = false
        var fallback: String? = nil
        for title in creatorTitleVariants(track) {
            var comps = URLComponents(string: "https://www.uta-net.com/search/")
            comps?.queryItems = [
                URLQueryItem(name: "Keyword", value: title),
                URLQueryItem(name: "Aselect", value: "2"),
                URLQueryItem(name: "Bselect", value: "3")
            ]
            guard let url = comps?.url, let html = await getString(url) else { continue }
            if html.contains("GDPR") { return nil }
            completed = true
            // Result-table rows: title / singer /
            // lyricist / composer / arranger / opening.
            for cells in tableRows(in: html) where cells.count >= 4 {
                guard creatorTitleMatches(cells[0], track: track),
                      creatorArtistMatches(cells[1], track: track)
                else { continue }
                if let name = validName(cells[3]) { return .some(name) }
                if fallback == nil { fallback = validName(cells[2]) }
            }
            // Song pages for matching titles, verified
            // against the artist name on the page.
            for path in songPaths(in: html, track: track).prefix(5) {
                guard let pageURL = URL(string: "https://www.uta-net.com" + path),
                      let page = await getString(pageURL)
                else { sawPageFailure = true; continue }
                let text = creatorStrippedHTMLText(page)
                let pageKey = LyricsClient.normalizedForMatch(text)
                let artistOnPage = creatorArtistVariants(track).contains {
                    let key = LyricsClient.normalizedForMatch($0)
                    return key.count >= 2 && pageKey.contains(key)
                }
                guard artistOnPage else { continue }
                if let name = credit(in: text, labels: [
                    "作詞・作曲", "作詞／作曲", "作詞/作曲", "作詞作曲",
                    "作曲者", "作曲"
                ]) {
                    return .some(name)
                }
                if fallback == nil {
                    fallback = credit(in: text, labels: ["作詞者", "作詞"])
                }
            }
            if fallback != nil { break }
        }
        if fallback == nil, sawPageFailure { return nil }
        return completed ? .some(fallback) : nil
    }

    private static func tableRows(in html: String) -> [[String]] {
        guard let rowRegex = try? NSRegularExpression(
                pattern: "<tr[^>]*>(.*?)</tr>",
                options: [.dotMatchesLineSeparators, .caseInsensitive]),
              let cellRegex = try? NSRegularExpression(
                pattern: "<t[dh][^>]*>(.*?)</t[dh]>",
                options: [.dotMatchesLineSeparators, .caseInsensitive])
        else { return [] }
        var rows: [[String]] = []
        for row in rowRegex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
            guard let rowRange = Range(row.range(at: 1), in: html) else { continue }
            let rowHTML = String(html[rowRange])
            var cells: [String] = []
            for cell in cellRegex.matches(in: rowHTML,
                                          range: NSRange(rowHTML.startIndex..., in: rowHTML)) {
                guard let cellRange = Range(cell.range(at: 1), in: rowHTML) else { continue }
                cells.append(creatorStrippedHTMLText(String(rowHTML[cellRange])))
            }
            if !cells.isEmpty { rows.append(cells) }
        }
        return rows
    }

    private static func songPaths(in html: String, track: Track) -> [String] {
        let pattern = "<a[^>]+href=\"(/song/[0-9]+/)\"[^>]*>([^<]+)</a>"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var paths: [String] = []
        for match in regex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
            guard let pathRange = Range(match.range(at: 1), in: html),
                  let textRange = Range(match.range(at: 2), in: html)
            else { continue }
            let text = creatorDecodedHTMLText(String(html[textRange]))
            if creatorTitleMatches(text, track: track) {
                let path = String(html[pathRange])
                if !paths.contains(path) { paths.append(path) }
            }
        }
        return paths
    }

    private static func credit(in text: String, labels: [String]) -> String? {
        for label in labels {
            guard let regex = try? NSRegularExpression(
                    pattern: "\(label)\\s*[：:]\\s*([^　\\n]{1,60})"),
                  let match = regex.firstMatch(
                    in: text, range: NSRange(text.startIndex..., in: text)),
                  let range = Range(match.range(at: 1), in: text)
            else { continue }
            var value = String(text[range])
            for next in ["作詞", "作曲", "編曲", "歌詞", "歌手",
                         "アルバム", "発売", "収録"] {
                if let nextRange = value.range(of: next),
                   nextRange.lowerBound != value.startIndex {
                    value = String(value[..<nextRange.lowerBound])
                }
            }
            if let name = validName(value) { return name }
        }
        return nil
    }

    private static func validName(_ raw: String) -> String? {
        let value = creatorDecodedHTMLText(raw)
            .trimmingCharacters(in: CharacterSet(charactersIn: "　 "))
        guard !value.isEmpty, !["-", "－", "不明", "未定"].contains(value)
        else { return nil }
        return value
    }

    private static func getString(_ url: URL) async -> String? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        request.setValue("ja", forHTTPHeaderField: "Accept-Language")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Composer lookup (Genius)

/// Composer lookup against Genius. The site search
/// finds the song (title and artist both verified),
/// and the song record's writer list names its
/// creators. This covers Western and K-pop releases
/// whose other credits are empty. A blocked or
/// non-JSON answer counts as an incomplete lookup
/// and is never cached.
private enum GeniusComposer {
    static func lookup(track: Track) async -> String? {
        let key = "geniusComposer1:" + track.title + "|" + track.artist
        if let cached = UserDefaults.standard.string(forKey: key) {
            return cached.isEmpty ? nil : cached
        }
        guard let answer = await fetch(track: track) else { return nil }
        UserDefaults.standard.set(answer ?? "", forKey: key)
        return answer
    }

    private static func fetch(track: Track) async -> String?? {
        let artists = creatorArtistVariants(track)
        guard let primaryArtist = artists.first else { return .some(nil) }
        var queries = creatorTitleVariants(track).map { $0 + " " + primaryArtist }
        if artists.count > 1 {
            queries.append(creatorCoreTitle(track.title) + " " + artists[1])
        }
        var completed = false
        var sawSongFailure = false
        for query in creatorUnique(queries).prefix(2) {
            var comps = URLComponents(string: "https://genius.com/api/search/multi")
            comps?.queryItems = [
                URLQueryItem(name: "per_page", value: "10"),
                URLQueryItem(name: "q", value: query)
            ]
            guard let url = comps?.url, let json = await getJSON(url),
                  let response = json["response"] as? [String: Any],
                  let sections = response["sections"] as? [[String: Any]]
            else { continue }
            completed = true
            var songIds: [Int] = []
            for section in sections {
                guard let hits = section["hits"] as? [[String: Any]] else { continue }
                for hit in hits {
                    guard let result = hit["result"] as? [String: Any],
                          let id = (result["id"] as? NSNumber)?.intValue,
                          let title = result["title"] as? String,
                          creatorTitleMatches(title, track: track)
                    else { continue }
                    let primary = (result["primary_artist"] as? [String: Any])?["name"] as? String
                    let names = result["artist_names"] as? String
                    let artistOK = [primary, names].compactMap { $0 }
                        .contains { creatorArtistMatches($0, track: track) }
                    if artistOK, !songIds.contains(id) { songIds.append(id) }
                }
            }
            for id in songIds.prefix(5) {
                guard let songURL = URL(string: "https://genius.com/api/songs/\(id)?text_format=plain"),
                      let songJSON = await getJSON(songURL),
                      let songResponse = songJSON["response"] as? [String: Any],
                      let song = songResponse["song"] as? [String: Any]
                else { sawSongFailure = true; continue }
                if let writers = song["writer_artists"] as? [[String: Any]] {
                    let names = writers.compactMap { $0["name"] as? String }
                        .filter { !$0.isEmpty }
                    if !names.isEmpty {
                        return .some(names.joined(separator: "、"))
                    }
                }
                if let performances = song["custom_performances"] as? [[String: Any]] {
                    for performance in performances {
                        let label = (performance["label"] as? String ?? "").lowercased()
                        guard ["composer", "songwriter", "writer", "lyricist"]
                            .contains(where: { label.contains($0) }),
                              let credited = performance["artists"] as? [[String: Any]]
                        else { continue }
                        let names = credited.compactMap { $0["name"] as? String }
                            .filter { !$0.isEmpty }
                        if !names.isEmpty {
                            return .some(names.joined(separator: "、"))
                        }
                    }
                }
            }
        }
        if sawSongFailure { return nil }
        return completed ? .some(nil) : nil
    }

    private static func getJSON(_ url: URL) async -> [String: Any]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return json
    }
}

// MARK: - Composer lookup (Apple Music)

/// Composer credit from the song's Apple Music
/// page. The song page embeds a
/// "composer-and-lyrics" section whose items carry
/// a name and roleNames; the person whose roles
/// include the composer or songwriter role is the
/// creator, with a lyricist-only credit kept as
/// the fallback. Candidates come from iTunes
/// Search in both the Japanese and US catalogues,
/// verified by title and artist spellings, album
/// and duration, and several candidates are tried
/// because one release of a song can carry credits
/// another lacks.
private enum AppleMusicComposer {
    static func lookup(track: Track) async -> String? {
        let key = "amComposer2:" + track.title + "|" + track.artist
        if let cached = UserDefaults.standard.string(forKey: key) {
            return cached.isEmpty ? nil : cached
        }
        guard let answer = await fetch(track: track) else { return nil }
        UserDefaults.standard.set(answer ?? "", forKey: key)
        return answer
    }

    /// The creator's name, or nil when no candidate
    /// page has a credit. A nil OUTER optional means
    /// the lookup did not complete and must not be
    /// cached.
    private static func fetch(track: Track) async -> String?? {
        let artists = creatorArtistVariants(track)
        guard let primaryArtist = artists.first else { return .some(nil) }
        var terms = creatorTitleVariants(track).map { $0 + " " + primaryArtist }
        let album = track.displayAlbum
        if !album.isEmpty,
           !LyricsClient.normalizedForMatch(album)
               .contains(LyricsClient.normalizedForMatch(track.title)) {
            terms.insert(creatorCoreTitle(track.title) + " " + album, at: 1)
        }
        // 1. Candidate song ids via iTunes Search.
        var candidateScores: [Int: Int] = [:]
        var completedSearches = 0
        for country in ["JP", "US"] {
            for term in creatorUnique(terms).prefix(2) {
                var components = URLComponents(string: "https://itunes.apple.com/search")
                components?.queryItems = [
                    URLQueryItem(name: "term", value: term),
                    URLQueryItem(name: "entity", value: "song"),
                    URLQueryItem(name: "country", value: country),
                    URLQueryItem(name: "limit", value: "25"),
                ]
                guard let searchURL = components?.url,
                      let searchJSON = await getJSON(searchURL),
                      let results = searchJSON["results"] as? [[String: Any]]
                else { continue }
                completedSearches += 1
                for result in results {
                    guard let name = result["trackName"] as? String,
                          let artist = result["artistName"] as? String,
                          let id = (result["trackId"] as? NSNumber)?.intValue,
                          creatorTitleMatches(name, track: track),
                          creatorArtistMatches(artist, track: track)
                    else { continue }
                    var score = LyricsClient.normalizedForMatch(name)
                        == LyricsClient.normalizedForMatch(track.title) ? 40 : 30
                    if LyricsClient.normalizedForMatch(artist)
                        == LyricsClient.normalizedForMatch(primaryArtist) {
                        score += 10
                    }
                    var albumExact = false
                    if let collection = result["collectionName"] as? String,
                       !album.isEmpty {
                        let collectionKey = LyricsClient.normalizedForMatch(collection)
                        let albumKey = LyricsClient.normalizedForMatch(album)
                        let collectionCore = LyricsClient.normalizedForMatch(
                            creatorCoreTitle(collection))
                        let albumCore = LyricsClient.normalizedForMatch(
                            creatorCoreTitle(album))
                        if collectionKey == albumKey || collectionCore == albumCore {
                            score += 25
                            albumExact = true
                        } else if collectionKey.contains(albumKey)
                                    || albumKey.contains(collectionKey) {
                            score += 10
                        }
                    }
                    if track.durationSeconds > 0,
                       let millis = (result["trackTimeMillis"] as? NSNumber)?.doubleValue,
                       millis > 0 {
                        let delta = abs(millis / 1000 - Double(track.durationSeconds))
                        if delta <= 3 { score += 25 }
                        else if delta <= 8 { score += 15 }
                        else if delta <= 15 { score += 5 }
                        else if delta > 45, !albumExact { continue }
                    }
                    candidateScores[id] = max(candidateScores[id] ?? 0, score)
                }
            }
        }
        if candidateScores.isEmpty {
            return completedSearches > 0 ? .some(nil) : nil
        }
        // 2. Each candidate page's credits section,
        // Japanese storefront first, then US.
        let candidateIds = candidateScores
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { $0.key }
        var sawPage = false
        var fallback: String? = nil
        for trackId in candidateIds {
            for storefront in ["jp", "us"] {
                guard let pageURL = URL(string: "https://music.apple.com/\(storefront)/song/\(trackId)"),
                      let html = await getString(pageURL)
                else { continue }
                sawPage = true
                let entries = creditEntries(in: html)
                for entry in entries where isCreatorRole(entry.roles) {
                    return .some(entry.name)
                }
                if fallback == nil {
                    fallback = entries.first { isLyricistRole($0.roles) }?.name
                }
            }
        }
        return sawPage ? .some(fallback) : nil
    }

    private static func isCreatorRole(_ roles: String) -> Bool {
        let lower = roles.lowercased()
        return roles.contains("作曲者") || roles.contains("ソングライター")
            || lower.contains("composer") || lower.contains("songwriter")
    }

    private static func isLyricistRole(_ roles: String) -> Bool {
        let lower = roles.lowercased()
        return roles.contains("作詞者") || lower.contains("lyrics")
            || lower.contains("lyricist")
    }

    /// Name/role pairs from every
    /// "composer-and-lyrics" section on the page.
    /// The pair order inside an item varies, so both
    /// orders are read.
    private static func creditEntries(in html: String) -> [(name: String, roles: String)] {
        var entries: [(name: String, roles: String)] = []
        var searchStart = html.startIndex
        while let marker = html.range(of: "\"id\":\"composer-and-lyrics\"",
                                      range: searchStart..<html.endIndex) {
            var windowEnd = html.index(marker.lowerBound,
                                       offsetBy: 60000,
                                       limitedBy: html.endIndex) ?? html.endIndex
            if let next = html.range(of: "\"id\":\"",
                                     range: marker.upperBound..<windowEnd) {
                windowEnd = next.lowerBound
            }
            let window = String(html[marker.lowerBound..<windowEnd])
            let patterns = [
                #"\"name\":\"((?:[^\"\\]|\\.)*)\",\"roleNames\":\[([^\]]*)\]"#,
                #"\"roleNames\":\[([^\]]*)\],\"name\":\"((?:[^\"\\]|\\.)*)\""#
            ]
            for (index, pattern) in patterns.enumerated() {
                guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
                for match in regex.matches(in: window,
                                           range: NSRange(window.startIndex..., in: window)) {
                    let nameGroup = index == 0 ? 1 : 2
                    let roleGroup = index == 0 ? 2 : 1
                    guard let nameRange = Range(match.range(at: nameGroup), in: window),
                          let roleRange = Range(match.range(at: roleGroup), in: window)
                    else { continue }
                    let rawName = String(window[nameRange])
                    guard let data = ("\"" + rawName + "\"").data(using: .utf8),
                          let decoded = try? JSONSerialization.jsonObject(
                            with: data, options: [.allowFragments]) as? String,
                          !decoded.isEmpty
                    else { continue }
                    let roles = String(window[roleRange])
                    if !entries.contains(where: { $0.name == decoded && $0.roles == roles }) {
                        entries.append((decoded, roles))
                    }
                }
            }
            searchStart = marker.upperBound
        }
        return entries
    }

    private static func getJSON(_ url: URL) async -> [String: Any]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return json
    }

    private static func getString(_ url: URL) async -> String? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Composer lookup (MusicBrainz)

/// Composer lookup against MusicBrainz, the open
/// music database. A recording links to its work,
/// and the work carries the creator relationships:
/// composer first, then the generic writer, then
/// lyricist. Title and artist spelling variants are
/// tried, and a work only counts when one of its
/// performed recordings is verified against the
/// track. The answer (including "no credit") is
/// cached per title + artist; a lookup that never
/// completed is not cached.
private enum MusicBrainzComposer {
    static func lookup(track: Track) async -> String? {
        let key = "mbComposer3:" + track.title + "|" + track.artist
        if let cached = UserDefaults.standard.string(forKey: key) {
            return cached.isEmpty ? nil : cached
        }
        guard let answer = await fetch(track: track) else { return nil }
        UserDefaults.standard.set(answer ?? "", forKey: key)
        return answer
    }

    /// The creator's name(s), or nil when no credit
    /// could be verified. A nil OUTER optional means
    /// the lookup did not complete and must not be
    /// cached.
    private static func fetch(track: Track) async -> String?? {
        guard !creatorArtistVariants(track).isEmpty else { return .some(nil) }
        // Path 1: the recording's own linked work.
        let viaRecording = await composersViaRecording(track: track)
        if let names = viaRecording ?? nil, !names.isEmpty {
            return .some(names)
        }
        // Path 2: works are not always linked from
        // the recording, so search the works by title
        // and verify each candidate against the
        // track's artist.
        let viaWork = await composersViaWorkSearch(track: track)
        if let names = viaWork ?? nil, !names.isEmpty {
            return .some(names)
        }
        if viaRecording == nil || viaWork == nil { return nil }
        return .some(nil)
    }

    /// Creator names credited on a work's relations,
    /// composer tier first, then writer, then
    /// lyricist; deduped, in order.
    private static func composerNames(in relations: [[String: Any]]) -> [String] {
        for type in ["composer", "writer", "lyricist"] {
            var names: [String] = []
            for relation in relations where (relation["type"] as? String) == type {
                if let artist = relation["artist"] as? [String: Any],
                   let name = artist["name"] as? String, !name.isEmpty,
                   !names.contains(name) {
                    names.append(name)
                }
            }
            if !names.isEmpty { return names }
        }
        return []
    }

    private static func composersViaRecording(track: Track) async -> String?? {
        var pairs: [(title: String, artist: String)] = []
        for artist in creatorArtistVariants(track).prefix(3) {
            for title in creatorTitleVariants(track) {
                pairs.append((title, artist))
            }
        }
        var completed = false
        for pair in pairs.prefix(4) {
            var search = URLComponents(string: "https://musicbrainz.org/ws/2/recording/")
            search?.queryItems = [
                URLQueryItem(name: "query",
                             value: "recording:\"\(luceneEscaped(pair.title))\" AND artist:\"\(luceneEscaped(pair.artist))\""),
                URLQueryItem(name: "inc", value: "work-rels+artist-credits"),
                URLQueryItem(name: "fmt", value: "json"),
                URLQueryItem(name: "limit", value: "10")
            ]
            guard let searchURL = search?.url,
                  let data = await get(searchURL),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let recordings = json["recordings"] as? [[String: Any]]
            else { continue }
            completed = true
            let ranked = recordings.sorted {
                (($0["score"] as? NSNumber)?.intValue ?? 0)
                    > (($1["score"] as? NSNumber)?.intValue ?? 0)
            }
            for recording in ranked {
                guard let score = (recording["score"] as? NSNumber)?.intValue,
                      score >= 70,
                      let title = recording["title"] as? String,
                      creatorTitleMatches(title, track: track),
                      artistMatches(recording, track: track),
                      let relations = recording["relations"] as? [[String: Any]]
                else { continue }
                if track.durationSeconds > 0,
                   let length = (recording["length"] as? NSNumber)?.doubleValue,
                   length > 0,
                   abs(length / 1000 - Double(track.durationSeconds)) > 45,
                   score < 95 {
                    continue
                }
                for relation in relations where (relation["type"] as? String) == "performance" {
                    guard let work = relation["work"] as? [String: Any],
                          let workId = work["id"] as? String,
                          let workURL = URL(string: "https://musicbrainz.org/ws/2/work/\(workId)?inc=artist-rels&fmt=json"),
                          let workData = await get(workURL),
                          let workJson = try? JSONSerialization.jsonObject(with: workData) as? [String: Any],
                          let workRelations = workJson["relations"] as? [[String: Any]]
                    else { continue }
                    let names = composerNames(in: workRelations)
                    if !names.isEmpty {
                        return .some(names.joined(separator: "、"))
                    }
                }
            }
        }
        return completed ? .some(nil) : nil
    }

    private static func composersViaWorkSearch(track: Track) async -> String?? {
        var completed = false
        for title in creatorTitleVariants(track) {
            var search = URLComponents(string: "https://musicbrainz.org/ws/2/work/")
            search?.queryItems = [
                URLQueryItem(name: "query",
                             value: "work:\"\(luceneEscaped(title))\""),
                URLQueryItem(name: "inc", value: "artist-rels+recording-rels"),
                URLQueryItem(name: "fmt", value: "json"),
                URLQueryItem(name: "limit", value: "25")
            ]
            guard let searchURL = search?.url,
                  let data = await get(searchURL),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let works = json["works"] as? [[String: Any]]
            else { continue }
            completed = true
            for work in works {
                guard let score = (work["score"] as? NSNumber)?.intValue,
                      score >= 60,
                      let workTitle = work["title"] as? String,
                      creatorTitleMatches(workTitle, track: track),
                      let relations = work["relations"] as? [[String: Any]]
                else { continue }
                let names = composerNames(in: relations)
                if names.isEmpty { continue }
                // Same-title works by other artists are
                // common and can outscore the right
                // one, so a work only counts when one
                // of its performed recordings matches
                // this track's title and artist.
                var recordingIds: [String] = []
                for relation in relations where (relation["type"] as? String) == "performance" {
                    if let recording = relation["recording"] as? [String: Any],
                       let rid = recording["id"] as? String {
                        recordingIds.append(rid)
                    }
                }
                if recordingIds.isEmpty { continue }
                var verified = false
                for rid in recordingIds.prefix(5) {
                    guard let recURL = URL(string: "https://musicbrainz.org/ws/2/recording/\(rid)?inc=artist-credits&fmt=json"),
                          let recData = await get(recURL),
                          let recJson = try? JSONSerialization.jsonObject(with: recData) as? [String: Any]
                    else { continue }
                    let recTitle = recJson["title"] as? String ?? ""
                    if creatorTitleMatches(recTitle, track: track),
                       artistMatches(recJson, track: track) {
                        verified = true
                        break
                    }
                }
                if verified {
                    return .some(names.joined(separator: "、"))
                }
            }
        }
        return completed ? .some(nil) : nil
    }

    /// Whether a recording's artist credit names the
    /// track's artist under any spelling variant.
    private static func artistMatches(_ recording: [String: Any], track: Track) -> Bool {
        guard let credits = recording["artist-credit"] as? [[String: Any]] else {
            return false
        }
        let names = credits.compactMap { $0["name"] as? String }
            .filter { !$0.isEmpty }
        if names.contains(where: { creatorArtistMatches($0, track: track) }) {
            return true
        }
        return creatorArtistMatches(names.joined(separator: " "), track: track)
    }

    private static func luceneEscaped(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
    }

    private static func get(_ url: URL) async -> Data? {
        // MusicBrainz asks for at most one request
        // per second from a client; a short pause
        // keeps the variant searches inside that.
        try? await Task.sleep(nanoseconds: 250_000_000)
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("LyricFlow (iOS lyrics app; composer lookup)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200
        else { return nil }
        return data
    }
}

extension LyricsClient {
    func musixmatch(track: Track) async -> LyricsResult? {
        var comps = URLComponents(string: "https://apic-desktop.musixmatch.com/ws/1.1/matcher.lyrics.get")!
        comps.queryItems = [
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "namespace", value: "lyrics_richsynched"),
            URLQueryItem(name: "subtitle_format", value: "lrc"),
            URLQueryItem(name: "app_id", value: "web-desktop-app-v1.0"),
            URLQueryItem(name: "q_track", value: track.title),
            URLQueryItem(name: "q_artist", value: track.artist)
        ]
        guard let url = comps.url else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let message = json["message"] as? [String: Any],
              let body = message["body"] as? [String: Any],
              let lyrics = body["lyrics"] as? [String: Any],
              let text = lyrics["lyrics_body"] as? String, !text.isEmpty else { return nil }
        let lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
        // Some responses carry the writer credit
        // alongside the lyrics; read it when present
        // instead of relying on the fallback sources.
        func writerName(in dict: [String: Any]) -> String? {
            for key in ["composer", "songwriter", "songwriters",
                        "writer", "writers", "writer_list",
                        "lyricist", "lyricists"] {
                if let value = dict[key] as? String,
                   !value.trimmingCharacters(in: .whitespaces).isEmpty {
                    return value
                }
                if let values = dict[key] as? [String],
                   let first = values.first(where: {
                       !$0.trimmingCharacters(in: .whitespaces).isEmpty
                   }) {
                    return first
                }
                if let values = dict[key] as? [[String: Any]] {
                    for entry in values {
                        if let name = (entry["name"] as? String)
                            ?? (entry["artist_name"] as? String),
                           !name.isEmpty {
                            return name
                        }
                    }
                }
            }
            return nil
        }
        let composer = writerName(in: lyrics) ?? writerName(in: body)
        return LyricsResult(provider: "Musixmatch", syncedLines: nil,
                            plainLines: lines, composer: composer)
    }
}


extension LyricsClient {
    /// PetitLyrics (プチリリ) app API: one form POST to
    /// p0.petitlyrics.com returns XML songs with a base64
    /// lyricsData payload. Asking for lyricsType 3 returns
    /// the best tier the track has: 3 = WSY word-sync XML,
    /// 2 = LSY line-sync binary (timings only; the words
    /// come from a second lyricsType 1 request pinned to
    /// the same lyricsId), 1 = plain text. Verified live
    /// 2026-12-17 with 変な人「Puzzle」 (lyricsId 4035368,
    /// tier 2: 50 timings zipping exactly onto 50 text
    /// lines). Shape follows public open-source clients
    /// (canticle's petitlyrics package).
    func petitLyrics(track: Track) async -> LyricsResult? {
        guard let songs = await petitRequest(track: track, tier: 3),
              let song = petitSelect(songs, track: track),
              let raw = Data(base64Encoded: song.lyricsData,
                             options: .ignoreUnknownCharacters) else { return nil }
        let composer = !song.composer.isEmpty ? song.composer
            : (song.writer.isEmpty ? nil : song.writer)
        if petitIsWordSync(raw) {
            guard let lines = petitParseWSY(raw), !lines.isEmpty else { return nil }
            AppLog.log("歌詞: プチリリ 文字同期 \(lines.count)行")
            return LyricsResult(provider: "プチリリ", syncedLines: lines,
                                plainLines: nil, composer: composer)
        }
        if petitIsLineSync(raw) {
            guard let timings = petitDecodeLSYTimings(raw),
                  let textSongs = await petitRequest(track: track, tier: 1, lyricsId: song.lyricsId),
                  let textSong = textSongs.first(where: { $0.lyricsId == song.lyricsId }),
                  let textRaw = Data(base64Encoded: textSong.lyricsData,
                                     options: .ignoreUnknownCharacters),
                  !petitIsWordSync(textRaw), !petitIsLineSync(textRaw),
                  let text = String(data: textRaw, encoding: .utf8) else { return nil }
            var textLines = text.replacingOccurrences(of: "\r\n", with: "\n")
                .components(separatedBy: "\n")
            var alignedTimings = timings
            // Some tracks carry one extra timing for a
            // trailing empty line (an end marker after the
            // last sung line: 一生片想い / ガラクタ has 35
            // timings for 34 text lines). Reconcile only
            // that trailing difference; a mismatch anywhere
            // else would attribute every later line to the
            // wrong moment.
            while textLines.count > alignedTimings.count,
                  let last = textLines.last,
                  last.trimmingCharacters(in: .whitespaces).isEmpty {
                textLines.removeLast()
            }
            if alignedTimings.count == textLines.count + 1 {
                alignedTimings.removeLast()
            }
            guard textLines.count == alignedTimings.count else {
                // The words are still real even when the
                // timings cannot be zipped onto them; show
                // them unsynced instead of no lyrics.
                AppLog.log("歌詞: プチリリ 行数不一致 \(timings.count)/\(textLines.count) 同期なしで表示")
                let plain = textLines
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                guard !plain.isEmpty else { return nil }
                return LyricsResult(provider: "プチリリ", syncedLines: nil,
                                    plainLines: plain, composer: composer)
            }
            var lines: [LyricLine] = []
            for (time, rawLine) in zip(alignedTimings, textLines) {
                let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { continue }
                lines.append(LyricLine(index: lines.count, time: time,
                                       text: trimmed))
            }
            guard !lines.isEmpty else { return nil }
            AppLog.log("歌詞: プチリリ 行同期 \(lines.count)行")
            return LyricsResult(provider: "プチリリ", syncedLines: lines,
                                plainLines: nil, composer: composer)
        }
        guard let text = String(data: raw, encoding: .utf8) else { return nil }
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }
        AppLog.log("歌詞: プチリリ 同期なし \(lines.count)行")
        return LyricsResult(provider: "プチリリ", syncedLines: nil,
                            plainLines: lines, composer: composer)
    }

    private struct PetitSong {
        var lyricsId = ""
        var title = ""
        var artist = ""
        var composer = ""
        var writer = ""
        var durationMS = 0
        var lyricsType = 0
        var lyricsData = ""
    }

    private func petitRequest(track: Track, tier: Int, lyricsId: String? = nil) async -> [PetitSong]? {
        let artist = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        var request = URLRequest(
            url: URL(string: "https://p0.petitlyrics.com/api/GetPetitLyricsData.php")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded",
                         forHTTPHeaderField: "Content-Type")
        // The service refuses known automation user agents.
        request.setValue("LyricFlow/1.0", forHTTPHeaderField: "User-Agent")
        var fields = [("clientAppId", "p1110417"), ("terminalType", "10"),
                      ("lyricsType", String(tier)), ("key_title", track.title),
                      ("key_artist", artist), ("key_album", "")]
        if let lyricsId { fields.append(("key_lyricsId", lyricsId)) }
        request.httpBody = fields.map { name, value in
            "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? value)"
        }.joined(separator: "&").data(using: .utf8)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let parser = PetitResponseParser()
        let xml = XMLParser(data: data)
        xml.delegate = parser
        guard xml.parse(), !parser.songs.isEmpty else { return nil }
        return parser.songs
    }

    /// Title and artist must both match after normalisation
    /// (a same-title song by someone else is never adopted);
    /// duration agreement then picks between versions.
    private func petitSelect(_ songs: [PetitSong], track: Track) -> PetitSong? {
        let wantedTitle = Self.normalizedForMatch(track.title)
        let wantedArtists = [track.displayArtist, track.artist]
            .map { Self.normalizedForMatch($0) }
            .filter { $0.count >= 2 }
        func matches(_ a: String, _ b: String) -> Bool {
            !a.isEmpty && !b.isEmpty && (a == b || a.contains(b) || b.contains(a))
        }
        var best: PetitSong?
        var bestScore = -1
        for song in songs where !song.lyricsData.isEmpty {
            guard matches(Self.normalizedForMatch(song.title), wantedTitle) else { continue }
            let candidateArtist = Self.normalizedForMatch(song.artist)
            guard wantedArtists.contains(where: { matches(candidateArtist, $0) }) else { continue }
            var score = song.lyricsType
            if track.durationSeconds > 0, song.durationMS > 0 {
                let delta = abs(track.durationSeconds - song.durationMS / 1000)
                if delta > 15 { continue }
                if delta <= 3 { score += 10 } else if delta <= 8 { score += 5 }
            }
            if score > bestScore { best = song; bestScore = score }
        }
        return best
    }

    private func petitIsWordSync(_ raw: Data) -> Bool {
        guard let text = String(data: raw, encoding: .utf8) else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}"))
        return trimmed.hasPrefix("<wsy")
    }

    private func petitIsLineSync(_ raw: Data) -> Bool {
        raw.contains(0) || String(data: raw, encoding: .utf8) == nil
    }

    /// LSY tier-2 timings: u16 LE centiseconds at 0xcc,
    /// XOR-masked with the protection id at 0x1a (permuted
    /// once when the flag at 0x19 is set), rolling over
    /// every 65536 centiseconds. Returns seconds.
    private func petitDecodeLSYTimings(_ raw: Data) -> [Double]? {
        let bytes = [UInt8](raw)
        func u16(_ offset: Int) -> Int {
            Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
        }
        guard bytes.count >= 0xcc else { return nil }
        let count = Int(bytes[0x38]) | Int(bytes[0x39]) << 8
            | Int(bytes[0x3a]) << 16 | Int(bytes[0x3b]) << 24
        guard count > 0, count <= 10000, bytes.count >= 0xcc + 2 * count else { return nil }
        let lineLength = u16(0x42)
        if lineLength > 0, bytes.count != 0xcc + 2 * count + lineLength * count {
            return nil
        }
        var key = u16(0x1a)
        if bytes[0x19] != 0 {
            key = (key & 0x0003) | (key & 0x000c) << 2 | (key & 0x0030) >> 2
                | (key & 0x00c0) << 2 | (key & 0x0300) >> 2 | (key & 0x0c00) << 2
                | (key & 0x3000) >> 2 | (key & 0xc000)
        }
        var times: [Double] = []
        var wraps = 0
        var previous = 0
        for i in 0..<count {
            let centiseconds = u16(0xcc + 2 * i) ^ key
            if i > 0, centiseconds < previous { wraps += 1 }
            previous = centiseconds
            times.append(Double(centiseconds + wraps * 65536) / 100)
        }
        return times
    }

    /// WSY tier-3: <line> elements with <linestring> and
    /// per-word <starttime>/<endtime> in milliseconds.
    private func petitParseWSY(_ raw: Data) -> [LyricLine]? {
        let parser = PetitWSYParser()
        let xml = XMLParser(data: raw)
        xml.delegate = parser
        guard xml.parse() else { return nil }
        var lines: [LyricLine] = []
        for entry in parser.lines where !entry.words.isEmpty {
            let text = entry.text.trimmingCharacters(in: .whitespaces)
            let joined = entry.words.map(\.text).joined()
                .trimmingCharacters(in: .whitespaces)
            let syllables = entry.words.map { word in
                LyricSyllable(time: Double(max(word.start, 0)) / 1000,
                              duration: Double(max(word.end - word.start, 0)) / 1000,
                              text: word.text)
            }
            lines.append(LyricLine(
                index: lines.count,
                time: Double(max(entry.words[0].start, 0)) / 1000,
                text: text.isEmpty ? joined : text,
                syllables: syllables))
        }
        lines.sort { $0.time < $1.time }
        for i in lines.indices { lines[i].index = i }
        return lines
    }

    private final class PetitResponseParser: NSObject, XMLParserDelegate {
        var songs: [PetitSong] = []
        private var current: PetitSong?
        private var element = ""
        private var buffer = ""

        func parser(_ parser: XMLParser, didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String: String] = [:]) {
            element = elementName
            buffer = ""
            if elementName == "song" { current = PetitSong() }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            buffer += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            guard var song = current else { return }
            let value = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
            switch elementName {
            case "lyricsId": song.lyricsId = value
            case "title": song.title = value
            case "artist": song.artist = value
            case "composer": song.composer = value
            case "writer", "lyricist", "songwriter", "songWriter":
                song.writer = value
            case "duration": song.durationMS = Int(value) ?? 0
            case "lyricsType": song.lyricsType = Int(value) ?? 0
            case "lyricsData": song.lyricsData = value
            case "song":
                songs.append(song)
                current = nil
                return
            default: break
            }
            current = song
        }
    }

    private final class PetitWSYParser: NSObject, XMLParserDelegate {
        struct Word { var start = 0; var end = 0; var text = "" }
        struct Line { var text = ""; var words: [Word] = [] }
        var lines: [Line] = []
        private var line: Line?
        private var word: Word?
        private var element = ""
        private var buffer = ""

        func parser(_ parser: XMLParser, didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String: String] = [:]) {
            element = elementName
            buffer = ""
            if elementName == "line" { line = Line() }
            if elementName == "word" { word = Word() }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            buffer += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            switch elementName {
            case "linestring": line?.text = buffer
            case "starttime":
                word?.start = Int(buffer.trimmingCharacters(in: .whitespaces)) ?? 0
            case "endtime":
                word?.end = Int(buffer.trimmingCharacters(in: .whitespaces)) ?? 0
            case "wordstring": word?.text = buffer
            case "word":
                if let word { line?.words.append(word) }
                word = nil
            case "line":
                if let line { lines.append(line) }
                line = nil
            default: break
            }
        }
    }
}

/// AI lyric line-break positions from Gemini
/// Flash-Lite (the request: a light model judging
/// where long Japanese lines should fold). One
/// request per song, asking for every long line at
/// once; results are cached on disk keyed by track
/// + a hash of the lyric text, so a song is only
/// ever asked about once. No API key, a spent free
/// quota, or any error simply yields no breaks and
/// the built-in wrap rules decide, exactly as
/// before. The model name is a Settings field so a
/// renamed/retired model can be fixed without a
/// rebuild.
final class GeminiLineBreakClient {
    static let shared = GeminiLineBreakClient()
    private init() {}

    private let lock = NSLock()
    private var diskCache: [String: [String: [Int]]]?
    private var inFlight: [String: Task<([Int: [Int]], Bool), Never>] = [:]
    private var failureUntil: [String: Date] = [:]

    private var cacheFileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        // v4: the prompt and validation now balance
        // rows by visual width (Latin letters count
        // half) and keep short English phrases whole,
        // so songs cached under v3 — where such lines
        // were omitted or rejected — are asked once
        // more under the new rules. (v3 had dropped
        // the candidate threshold from 14 to 11
        // characters.)
        return docs.appendingPathComponent("gemini-line-breaks-v4.json")
    }

    private func loadDiskCacheLocked() -> [String: [String: [Int]]] {
        if let diskCache { return diskCache }
        var loaded: [String: [String: [Int]]] = [:]
        if let data = try? Data(contentsOf: cacheFileURL),
           let decoded = try? JSONDecoder().decode([String: [String: [Int]]].self, from: data) {
            loaded = decoded
        }
        diskCache = loaded
        return loaded
    }

    private func saveDiskCacheLocked() {
        guard let diskCache,
              let data = try? JSONEncoder().encode(diskCache) else { return }
        try? data.write(to: cacheFileURL, options: [.atomic])
    }

    private static func isLongJapanese(_ text: String) -> Bool {
        // 11, not 14: at the default lyric size a row
        // holds about 11 full-width characters, so
        // 11-13 character lines already wrap — and
        // were never sent to Gemini, which read as
        // "the API key is set but breaks do nothing"
        // (Yes! 東京, 2026-12-20). 11 is also the
        // shortest line that can split into the
        // validated 5...12-character rows.
        guard text.count >= 11 else { return false }
        return text.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x3040...0x30FF, 0x31F0...0x31FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xFF66...0xFF9D:
                return true
            default:
                return false
            }
        }
    }

    /// Break positions by line index, or empty when
    /// unavailable for any reason (no key, quota,
    /// network, unparsable answer).
    func breaks(track: Track, lines: [LyricLine]) async -> [Int: [Int]] {
        let apiKey = (UserDefaults.standard.string(forKey: AppSettings.geminiApiKeyKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !apiKey.isEmpty else { return [:] }
        let candidates: [(index: Int, text: String)] = lines
            .filter { Self.isLongJapanese($0.text) }
            .map { (index: $0.index, text: $0.text) }
        guard !candidates.isEmpty else { return [:] }

        let joined = lines.map(\.text).joined(separator: "\n")
        let digest = SHA256.hash(data: Data(joined.utf8))
        let hash = digest.map { String(format: "%02x", $0) }.joined()
        let key = "v4|" + track.videoId + "|" + hash

        lock.lock()
        if let hit = loadDiskCacheLocked()[key] {
            lock.unlock()
            let texts = Dictionary(candidates.map { ($0.index, $0.text) }, uniquingKeysWith: { first, _ in first })
            return Dictionary(hit.compactMap { k, v in
                guard let index = Int(k), let text = texts[index] else { return nil }
                let valid = Self.validatedBreaks(text: text, offsets: v)
                return valid.isEmpty ? nil : (index, valid)
            }, uniquingKeysWith: { first, _ in first })
        }
        if let until = failureUntil[key], until > Date() {
            lock.unlock()
            return [:]
        }
        if let task = inFlight[key] {
            lock.unlock()
            return await task.value.0
        }
        let modelSetting = (UserDefaults.standard.string(forKey: AppSettings.geminiModelKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let model = modelSetting.isEmpty ? AppSettings.geminiDefaultModel : modelSetting
        // The request runs in its own task so closing
        // the player mid-request does not cancel it:
        // the answer still lands in the disk cache.
        let task = Task.detached {
            await Self.requestBreaks(apiKey: apiKey, model: model, candidates: candidates)
        }
        inFlight[key] = task
        lock.unlock()

        let (result, succeeded) = await task.value
        lock.lock()
        inFlight.removeValue(forKey: key)
        if succeeded {
            var cache = loadDiskCacheLocked()
            if cache.count >= 1000 {
                for oldKey in Array(cache.keys.prefix(500)) { cache.removeValue(forKey: oldKey) }
            }
            cache[key] = Dictionary(uniqueKeysWithValues: result.map { (String($0.key), $0.value) })
            diskCache = cache
            saveDiskCacheLocked()
        } else {
            // Do not hammer a spent quota or a broken
            // key on every reopen; retry in 10 minutes.
            failureUntil[key] = Date().addingTimeInterval(600)
        }
        lock.unlock()
        return result
    }

    private static func requestBreaks(apiKey: String, model: String,
                                      candidates: [(index: Int, text: String)]) async -> ([Int: [Int]], Bool) {
        let listing = candidates.map { "\($0.index): \($0.text)" }.joined(separator: "\n")
        let prompt = """
        You choose line-break positions for Japanese song lyrics shown in rows of about 11 characters.
        For each numbered line below, decide where it should fold so every row is a natural, balanced phrase.
        Hard rules (a break violating any of these is discarded):
        - A break position is the number of characters before the break, counting every character including spaces.
        - Every resulting row must be 5 to 12 characters. Never make a row of 1-4 characters.
        - Rows must be balanced by visual width: Latin letters are about half the width of Japanese characters, so a row containing English may hold more characters. The longest row may be at most 1.8x the shortest row, counting each Latin letter as half a character. For a 19-character Japanese line break near 9-10, not at 12-13.
        - Break at phrase boundaries. Never break immediately before a particle such as は, が, を, に, へ, と, も, の, で, て, から, まで, のに, けど.
        - Never split a word, and never split a repeated katakana word: キラキラ, ドキドキ, ワクワク must stay whole in one row.
        - Never split a short English phrase: keep English word groups together in one row (by my side stays whole) and break before or after the phrase instead. A short English word must never end up as its own row.
        - One break for a line up to about 24 characters, two breaks only for longer lines.
        - Omit a line entirely if no break satisfies every rule.
        Examples:
        - Good: メリーゴーランドみたいに / キラキラ光って (break after に, repeated word intact, rows 12 and 7)
        - Good: されど by my side / 不安 喝采 連帯 (English phrase intact; the first row has more characters but about the same visual width)
        - Bad: メリーゴーランドみたいにキ / ラキラ光って (splits キラキラ)
        - Bad: any break leaving a 1-2 character row such as キ on its own.
        Answer with JSON only, in exactly this shape: {"breaks":{"3":[9],"7":[8,17]}}
        Lines:
        \(listing)
        """
        let encodedModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
        var components = URLComponents(string: "https://generativelanguage.googleapis.com/v1beta/models/\(encodedModel):generateContent")
        components?.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        guard let url = components?.url else { return ([:], false) }
        let body: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": ["temperature": 0, "responseMimeType": "application/json"]
        ]
        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else { return ([:], false) }

        // Free-tier endpoints throw transient 500/503s;
        // retry those a couple of times. A 429 (quota)
        // or a 4xx (bad key/model) fails straight to
        // the built-in rules.
        for attempt in 0..<3 {
            if attempt > 0 {
                try? await Task.sleep(nanoseconds: UInt64(attempt) * 1_000_000_000)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData
            request.timeoutInterval = 20
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let http = response as? HTTPURLResponse else { continue }
            if http.statusCode == 500 || http.statusCode == 503 { continue }
            guard http.statusCode == 200 else {
                AppLog.log("歌詞改行AI: HTTP \(http.statusCode) のため通常ルール")
                return ([:], false)
            }
            guard let parsed = parseBreaks(data: data, candidates: candidates) else {
                AppLog.log("歌詞改行AI: 応答を解釈できず通常ルール")
                return ([:], false)
            }
            AppLog.log("歌詞改行AI: \(parsed.count)行分の改行位置を取得")
            return (parsed, true)
        }
        AppLog.log("歌詞改行AI: 取得できず通常ルール")
        return ([:], false)
    }


    /// The model does not always obey the prompt
    /// (it produced a one-character row by splitting
    /// キラキラ), so every suggested break set is
    /// checked here and rejected wholesale — falling
    /// back to the built-in wrap rules — unless each
    /// resulting row is 5...12 characters, rows are
    /// balanced, and no repeated katakana word is
    /// split. Rejecting the whole set matters: keeping
    /// one break of a bad pair can orphan a character
    /// when that side then wraps again.
    static func validatedBreaks(text: String, offsets: [Int]) -> [Int] {
        let chars = Array(text)
        let sorted = Array(Set(offsets)).sorted()
        guard !sorted.isEmpty, sorted.count <= 2 else { return [] }
        // Range-check BEFORE slicing: model output is
        // untrusted (and the disk cache re-validates
        // through here), and an offset past the end
        // trapped on the slice below — crash right
        // after lyrics opened, every time for that
        // song (Magic, 2026-12-18).
        guard sorted.allSatisfy({ $0 > 0 && $0 < chars.count }) else { return [] }
        let bounds = [0] + sorted + [chars.count]
        var segments: [Double] = []
        for i in 0..<(bounds.count - 1) {
            let row = chars[bounds[i]..<bounds[i + 1]]
                .filter { !$0.isWhitespace }
            guard (5...12).contains(row.count) else { return [] }
            // Balance is judged by visual width, not
            // raw character count: a Latin letter is
            // about half a Japanese character wide, so
            // されど by my side (11 characters) against
            // 不安 喝采 連帯 (6) is balanced on screen
            // even though 11/6 breaks the raw 1.8x cap
            // and the natural break was discarded,
            // dropping the line to the rule wrapping
            // that stranded "by" on its own row.
            let visual = row.reduce(0.0) { sum, ch in
                let latin = ch.unicodeScalars.count == 1
                    && ch.unicodeScalars.first.map {
                        (0x41...0x5A).contains($0.value) || (0x61...0x7A).contains($0.value)
                            || (0x30...0x39).contains($0.value)
                    } == true
                return sum + (latin ? 0.5 : 1.0)
            }
            segments.append(visual)
        }
        if let lo = segments.min(), let hi = segments.max(),
           hi > lo * 1.8 { return [] }
        for offset in sorted {
            guard offset > 0, offset < chars.count else { return [] }
            if splitsRepeatedKatakana(chars: chars, at: offset) { return [] }
        }
        return sorted
    }

    private static func isKatakana(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy {
            (0x30A0...0x30FF).contains($0.value) || (0x31F0...0x31FF).contains($0.value)
        }
    }

    /// True when the break falls inside a katakana run
    /// built from a repeated 2- or 3-character unit
    /// (キラキラ, ドキドキ, …), i.e. it would cut the
    /// repeated word apart.
    private static func splitsRepeatedKatakana(chars: [Character], at offset: Int) -> Bool {
        guard isKatakana(chars[offset - 1]), isKatakana(chars[offset]) else { return false }
        var start = offset - 1
        while start > 0, isKatakana(chars[start - 1]) { start -= 1 }
        var end = offset
        while end + 1 < chars.count, isKatakana(chars[end + 1]) { end += 1 }
        let run = Array(chars[start...end])
        for period in [2, 3] where run.count >= period * 2 {
            let unit = Array(run[0..<period])
            var repeated = true
            for i in run.indices where run[i] != unit[i % period] { repeated = false; break }
            if repeated { return true }
        }
        return false
    }

    private static func parseBreaks(data: Data, candidates: [(index: Int, text: String)]) -> [Int: [Int]]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let responseCandidates = json["candidates"] as? [[String: Any]],
              let content = responseCandidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else { return nil }
        var text = parts.compactMap { $0["text"] as? String }.joined()
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            text = text.replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        struct Answer: Decodable { var breaks: [String: [Int]] }
        guard let answerData = text.data(using: .utf8),
              let answer = try? JSONDecoder().decode(Answer.self, from: answerData) else { return nil }
        let texts = Dictionary(candidates.map { ($0.index, $0.text) }, uniquingKeysWith: { first, _ in first })
        var result: [Int: [Int]] = [:]
        for (key, offsets) in answer.breaks {
            guard let index = Int(key), let text = texts[index] else { continue }
            let valid = validatedBreaks(text: text, offsets: offsets)
            if !valid.isEmpty { result[index] = valid }
        }
        return result
    }
}


// MARK: - lrc.red part data (who sings which line)

/// One TTML line from lrc.red, reduced to what the
/// left/right part display needs.
private struct LrcRedLine {
    var time: Double
    var text: String
    var agentId: String?
    var agentType: String?
    var isBackground: Bool
    var backgroundTexts: [String]
}

/// Part data from lrc.red (https://lrc.red/api):
/// its TTML carries ttm:agent (v1 / v2 / group ...)
/// and ttm:role="x-bg" background spans, the same
/// part information Apple Music's own lyrics carry.
/// Only that part information is taken -- the lyric
/// text and timing always stay with the winning
/// provider above -- and it is attached after the
/// lyrics are already on screen, so the display
/// never waits on this lookup. A song whose part
/// data cannot be matched with confidence simply
/// keeps the ordinary left alignment.
enum LrcRedParts {
    /// The API terms ask for a User-Agent naming
    /// the app, with a link and a contact email.
    /// No contact email exists in the code or on
    /// the site yet, so none is invented here; add
    /// it to this string when one exists. The
    /// lyrics screen credits lrc.red with a link
    /// wherever its part data is shown.
    private static var userAgent: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        return "LyricFlow/\(version) (https://lyricflow.pages.dev/)"
    }

    private static var cooldownUntil: Date? = nil
    private static let cooldownLock = NSLock()

    private static func inCooldown() -> Bool {
        cooldownLock.lock()
        defer { cooldownLock.unlock() }
        if let until = cooldownUntil, until > Date() { return true }
        return false
    }

    private static func noteRateLimited(retryAfter: String?) {
        let seconds = retryAfter.flatMap { Double($0) } ?? 60
        cooldownLock.lock()
        cooldownUntil = Date().addingTimeInterval(min(max(seconds, 5), 3600))
        cooldownLock.unlock()
        AppLog.log("歌詞: lrc.red レート制限のため \(Int(seconds))秒休止")
    }

    private static func fetchData(_ url: URL) async -> Data? {
        if inCooldown() { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return nil }
        if http.statusCode == 429 || http.statusCode == 503 {
            noteRateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After"))
            return nil
        }
        guard http.statusCode == 200 else { return nil }
        return data
    }

    private struct Candidate {
        var isrc: String
        var title: String
        var artist: String
        var duration: Double?
    }

    private static func candidates(from data: Data) -> [Candidate] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        // search.json wraps hits; match.json may
        // answer with a hit list or a single match.
        var rawHits: [[String: Any]] = []
        if let hits = json["hits"] as? [[String: Any]] {
            rawHits = hits
        } else if let matches = json["matches"] as? [[String: Any]] {
            rawHits = matches
        } else if json["isrc"] != nil {
            rawHits = [json]
        } else if let match = json["match"] as? [String: Any] {
            rawHits = [match]
        }
        return rawHits.compactMap { hit in
            guard let isrc = hit["isrc"] as? String, !isrc.isEmpty else { return nil }
            return Candidate(
                isrc: isrc,
                title: hit["title"] as? String ?? "",
                artist: hit["artist"] as? String ?? "",
                duration: (hit["duration"] as? NSNumber)?.doubleValue)
        }
    }

    /// Artist agreement tolerant of the catalogue's
    /// romanised / simplified spellings: any one
    /// named artist on either side appearing in the
    /// other side counts (DAOKO matches even when
    /// the featured name's kanji differ).
    private static func artistMatches(track: Track, candidate: Candidate) -> Bool {
        let trackArtist = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        let candNorm = LyricsClient.normalizedForMatch(candidate.artist)
        guard !candNorm.isEmpty else { return false }
        let separators = CharacterSet(charactersIn: ",、&・/＋+")
        let names = trackArtist.components(separatedBy: separators)
            .map { LyricsClient.normalizedForMatch($0) }
            .filter { $0.count >= 2 }
        if names.contains(where: { candNorm.contains($0) || $0.contains(candNorm) }) {
            return true
        }
        let whole = LyricsClient.normalizedForMatch(trackArtist)
        return !whole.isEmpty && (candNorm.contains(whole) || whole.contains(candNorm))
    }

    private static func titleMatches(track: Track, candidate: Candidate) -> Bool {
        let title = LyricsClient.normalizedForMatch(track.title)
        let cand = LyricsClient.normalizedForMatch(candidate.title)
        guard title.count >= 2, cand.count >= 2 else { return false }
        return cand.contains(title) || title.contains(cand)
    }

    /// Featured singers named in the track title
    /// ("ブルーアンビエンス (feat. asmi)"), in
    /// order. A duet's second singer is exactly
    /// who the part split is for, and their name
    /// is often the only handle the catalogue
    /// search can grip: the Japanese title alone
    /// finds nothing there (it is romanised,
    /// "Blue Ambience"), while the two artists'
    /// names together return that one song.
    private static func featuredNames(in title: String) -> [String] {
        var tail: Substring? = nil
        for marker in ["featuring", "feat.", "ft."] {
            if let range = title.range(of: marker, options: .caseInsensitive) {
                let rest = title[range.upperBound...]
                if tail == nil || rest.count > tail!.count {
                    tail = rest
                }
            }
        }
        guard var rest = tail else { return [] }
        // The featured tail ends at the closing
        // bracket, or at a dash starting a version
        // note ("feat. asmi - Live").
        for terminator in [")", "]", "}", "）", "】", " - "] {
            if let range = rest.range(of: terminator) {
                rest = rest[..<range.lowerBound]
            }
        }
        let separators = CharacterSet(charactersIn: ",、&/＋+×")
        return rest.components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " .・")) }
            .filter { $0.count >= 2 }
    }

    /// The candidate carries one of the track's
    /// featured singers in its title or artist
    /// ("Blue Ambience (feat. asmi)").
    private static func featuredMatches(track: Track, candidate: Candidate) -> Bool {
        let haystack = LyricsClient.normalizedForMatch(
            candidate.title + " " + candidate.artist)
        guard !haystack.isEmpty else { return false }
        return featuredNames(in: track.title).contains { name in
            let needle = LyricsClient.normalizedForMatch(name)
            return needle.count >= 2 && haystack.contains(needle)
        }
    }

    /// A candidate worth fetching TTML for: the
    /// artist agrees and the duration is within
    /// about three seconds (when both are known).
    /// The title need not match -- Japanese titles
    /// are romanised in the catalogue, so a title
    /// test would reject the right song; the final
    /// gate is the lyric text itself (see merge).
    /// A featured singer named on both sides also
    /// passes whatever the durations say: the
    /// playing track can be the music video
    /// (ブルーアンビエンス's PV runs 4:49 against
    /// the album's 4:11), and the duration gate
    /// alone rejected the right song while
    /// same-length songs by the same artist used
    /// up the TTML budget (the part split is gone for
    /// ブルーアンビエンス).
    private static func plausible(track: Track, candidate: Candidate) -> Bool {
        guard artistMatches(track: track, candidate: candidate) else { return false }
        if featuredMatches(track: track, candidate: candidate) {
            return true
        }
        if track.durationSeconds > 0, let duration = candidate.duration, duration > 0 {
            return abs(duration - Double(track.durationSeconds)) <= 3.5
        }
        return titleMatches(track: track, candidate: candidate)
    }

    /// Fetches part lines for the track, trying a
    /// featured-singer search first when the title
    /// names one, then the match endpoint, then a
    /// title+artist search, then an artist-only
    /// search (the one that finds romanised
    /// Japanese titles).
    /// Returns the first candidate whose TTML
    /// actually merges onto the loaded lines.
    static func mergedResult(_ result: LyricsResult, track: Track) async -> LyricsResult? {
        guard let lines = result.syncedLines, lines.count >= 4 else { return nil }
        let artist = track.displayArtist.isEmpty ? track.artist : track.displayArtist
        var queries: [URL] = []
        // A featured singer goes first: searching
        // the two artists' names together returns
        // the duet itself, where the match query
        // below can spend the whole TTML budget on
        // same-length songs by the main artist
        // when the playing track is the longer
        // music video (ブルーアンビエンス, above).
        let featured = featuredNames(in: track.title)
        if !featured.isEmpty {
            var components = URLComponents(string: "https://lrc.red/search.json")
            components?.queryItems = [URLQueryItem(
                name: "q",
                value: artist + " " + featured.joined(separator: " "))]
            if let url = components?.url { queries.append(url) }
        }
        var matchComponents = URLComponents(string: "https://lrc.red/match.json")
        var matchItems = [
            URLQueryItem(name: "title", value: track.title),
            URLQueryItem(name: "artist", value: artist)
        ]
        if track.durationSeconds > 0 {
            matchItems.append(URLQueryItem(name: "duration", value: String(track.durationSeconds)))
        }
        matchComponents?.queryItems = matchItems
        if let url = matchComponents?.url { queries.append(url) }
        for query in ["\(track.title) \(artist)", artist] where !query.trimmingCharacters(in: .whitespaces).isEmpty {
            var components = URLComponents(string: "https://lrc.red/search.json")
            components?.queryItems = [URLQueryItem(name: "q", value: query)]
            if let url = components?.url { queries.append(url) }
        }

        var triedIsrc: Set<String> = []
        var ttmlFetches = 0
        for queryURL in queries {
            if inCooldown() { return nil }
            guard let data = await fetchData(queryURL) else { continue }
            let found = candidates(from: data)
                .filter { plausible(track: track, candidate: $0) && !triedIsrc.contains($0.isrc) }
                .sorted { a, b in
                    let aFeatured = featuredMatches(track: track, candidate: a)
                    let bFeatured = featuredMatches(track: track, candidate: b)
                    if aFeatured != bFeatured { return aFeatured }
                    let aTitle = titleMatches(track: track, candidate: a)
                    let bTitle = titleMatches(track: track, candidate: b)
                    if aTitle != bTitle { return aTitle }
                    let aDelta = abs((a.duration ?? 0) - Double(track.durationSeconds))
                    let bDelta = abs((b.duration ?? 0) - Double(track.durationSeconds))
                    return aDelta < bDelta
                }
            for candidate in found.prefix(3) {
                if ttmlFetches >= 3 || inCooldown() { return nil }
                triedIsrc.insert(candidate.isrc)
                ttmlFetches += 1
                guard let ttmlURL = URL(string: "https://lrc.red/s/\(candidate.isrc).ttml"),
                      let ttmlData = await fetchData(ttmlURL) else { continue }
                let partLines = TTMLPartParser.parse(ttmlData)
                if let merged = merge(partLines: partLines, into: result) {
                    AppLog.log("歌詞: lrc.red パート情報を付与 (\(candidate.title) / \(candidate.artist))")
                    return merged
                }
            }
        }
        AppLog.log("歌詞: lrc.red パート情報は照合できず")
        return nil
    }

    /// Text similarity on normalised strings:
    /// containment counts in full, otherwise the
    /// Dice coefficient over character bigrams.
    private static func similarity(_ a: String, _ b: String) -> Double {
        let na = LyricsClient.normalizedForMatch(a)
        let nb = LyricsClient.normalizedForMatch(b)
        guard !na.isEmpty, !nb.isEmpty else { return 0 }
        if na == nb { return 1 }
        if na.contains(nb) || nb.contains(na) {
            return Double(min(na.count, nb.count)) / Double(max(na.count, nb.count)) * 0.5 + 0.5
        }
        func bigrams(_ s: String) -> Set<String> {
            let chars = Array(s)
            guard chars.count >= 2 else { return [s] }
            return Set((0..<(chars.count - 1)).map { String(chars[$0...($0 + 1)]) })
        }
        let ba = bigrams(na)
        let bb = bigrams(nb)
        guard !ba.isEmpty, !bb.isEmpty else { return 0 }
        return 2.0 * Double(ba.intersection(bb).count) / Double(ba.count + bb.count)
    }

    /// Attaches agent / background data line by
    /// line, matched on start time and text
    /// together. The whole attachment is rejected
    /// unless a solid share of the loaded lines
    /// matched and the result actually separates
    /// parts (two or more agents, or background
    /// vocal) -- a single-agent song gains nothing
    /// and must not pick up a wrong song's parts.
    private static func merge(partLines: [LrcRedLine], into result: LyricsResult) -> LyricsResult? {
        guard var lines = result.syncedLines, !partLines.isEmpty else { return nil }
        var matched = 0
        var agents: Set<String> = []
        var hasBackground = false
        for index in lines.indices {
            let line = lines[index]
            var best: (part: LrcRedLine, score: Double)? = nil
            for part in partLines {
                let timeDelta = abs(part.time - line.time)
                guard timeDelta <= 1.2 else { continue }
                let sim = similarity(part.text, line.text)
                guard sim >= 0.6 else { continue }
                let score = sim - timeDelta * 0.1
                if best == nil || score > best!.score {
                    best = (part, score)
                }
            }
            guard let chosen = best?.part else { continue }
            matched += 1
            lines[index].agentId = chosen.agentId
            lines[index].agentType = chosen.agentType
            if let agentId = chosen.agentId { agents.insert(agentId) }
            if chosen.isBackground {
                lines[index].isBackground = true
                hasBackground = true
            } else if !chosen.backgroundTexts.isEmpty {
                var ranges: [Range<Int>] = []
                for bgText in chosen.backgroundTexts {
                    let needle = bgText.trimmingCharacters(in: .whitespaces)
                    guard needle.count >= 2,
                          let range = line.text.range(of: needle) else { continue }
                    let start = line.text.distance(from: line.text.startIndex, to: range.lowerBound)
                    let end = line.text.distance(from: line.text.startIndex, to: range.upperBound)
                    ranges.append(start..<end)
                }
                if !ranges.isEmpty {
                    lines[index].backgroundRanges = ranges
                    hasBackground = true
                }
            }
        }
        guard matched >= max(4, lines.count * 2 / 5),
              agents.count >= 2 || hasBackground else { return nil }
        var merged = result
        merged.syncedLines = lines
        merged.hasLrcRedParts = true
        return merged
    }
}

/// Minimal TTML reader for part data only: the
/// agent table from the head, and each body line's
/// begin time, agent, text and x-bg spans. The
/// head's translations and transliterations are
/// skipped whole, so their text never leaks into
/// a line.
private final class TTMLPartParser: NSObject, XMLParserDelegate {
    private var agentTypes: [String: String] = [:]
    private var lines: [LrcRedLine] = []
    private var inBody = false
    private var current: (time: Double, agentId: String?, role: String?,
                          text: String, bgTexts: [String], bgDepth: Int,
                          currentBg: String)? = nil
    private var spanBgStack: [Bool] = []

    static func parse(_ data: Data) -> [LrcRedLine] {
        let parser = TTMLPartParser()
        let xml = XMLParser(data: data)
        xml.delegate = parser
        _ = xml.parse()
        return parser.lines
    }

    private static func parseTime(_ raw: String?) -> Double? {
        guard let raw, !raw.isEmpty else { return nil }
        var value = raw
        if value.hasSuffix("s") { value = String(value.dropLast()) }
        let parts = value.split(separator: ":").map { Double($0) }
        guard !parts.isEmpty, parts.allSatisfy({ $0 != nil }) else { return nil }
        return parts.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        let name = elementName.lowercased()
        if name == "body" { inBody = true }
        if name.hasSuffix("agent"), !inBody {
            if let id = attributeDict["xml:id"] ?? attributeDict["id"] {
                agentTypes[id] = attributeDict["type"] ?? "person"
            }
            return
        }
        guard inBody else { return }
        if name == "p" {
            current = (time: Self.parseTime(attributeDict["begin"]) ?? 0,
                       agentId: attributeDict["ttm:agent"],
                       role: attributeDict["ttm:role"],
                       text: "", bgTexts: [], bgDepth: 0, currentBg: "")
            spanBgStack = []
        } else if name == "span", current != nil {
            let isBg = attributeDict["ttm:role"] == "x-bg"
            spanBgStack.append(isBg)
            if isBg {
                if current!.bgDepth == 0 { current!.currentBg = "" }
                current!.bgDepth += 1
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inBody, current != nil else { return }
        current!.text += string
        if current!.bgDepth > 0 {
            current!.currentBg += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        let name = elementName.lowercased()
        if name == "body" { inBody = false }
        guard inBody || name == "p" else { return }
        if name == "span", current != nil, !spanBgStack.isEmpty {
            let wasBg = spanBgStack.removeLast()
            if wasBg {
                current!.bgDepth = max(0, current!.bgDepth - 1)
                if current!.bgDepth == 0, !current!.currentBg.isEmpty {
                    current!.bgTexts.append(current!.currentBg)
                    current!.currentBg = ""
                }
            }
        } else if name == "p", let finished = current {
            current = nil
            let text = finished.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            let bgJoined = finished.bgTexts.joined()
            let wholeBackground = finished.role == "x-bg"
                || (!bgJoined.isEmpty
                    && LyricsClient.normalizedForMatch(bgJoined).count
                        >= LyricsClient.normalizedForMatch(text).count * 9 / 10)
            lines.append(LrcRedLine(
                time: finished.time,
                text: text,
                agentId: finished.agentId,
                agentType: finished.agentId.flatMap { agentTypes[$0] },
                isBackground: wholeBackground,
                backgroundTexts: wholeBackground ? [] : finished.bgTexts))
        }
    }
}
