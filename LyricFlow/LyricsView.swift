import SwiftUI
import UIKit
import Combine
import NaturalLanguage
import Translation
import LinkPresentation

enum LyricsLoadState {
    case loading
    case loaded(LyricsResult)
    case failed(String)
}

struct LyricsView: View {
    var track: Track?
    var state: LyricsLoadState
    var player: PlayerController
    var transparentBackground: Bool = false
    var focusTopFraction: CGFloat? = nil
    /// Short 9:16 screens only: the provider credit
    /// gets its own reserved row so it cannot sit on
    /// top of a lyric line. Taller screens unchanged.
    var compact: Bool = false
    /// True while the player is being dragged closed:
    /// the follow/blur/scale animations pause (the
    /// current-line judgement itself keeps running).
    var animationsPaused: Bool = false
    /// Bumped by the player menu's 歌詞を共有:
    /// opens the lyric-card selection popup on
    /// the line being sung, the same popup a
    /// long press opens.
    var shareLyricsRequest: Int = 0
    var onSeek: (Double) -> Void

    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = false
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @ObservedObject private var lyricsPrefs = LyricsPrefsStore.shared

    @State private var backgroundAnimated: Bool = false
    @AppStorage("showTranslation") private var showTranslation: Bool = false
    @AppStorage("translationScale") private var translationScale: Double = 0.55
    @AppStorage("translationOpacity") private var translationOpacity: Double = 0.75
    @ObservedObject private var translationStore = TranslationStore.shared
    @ObservedObject private var manualTranslations = ManualTranslationStore.shared
    @ObservedObject private var customLyrics = CustomLyricsStore.shared
    @State private var translationConfig: Any?

    // The lyrics screen is intentionally dark in both appearance modes (like Apple Music lyrics).
    private let lyricsTextColor = Color.white

    var body: some View {
        ZStack {
            backgroundView
            content
        }
        .onChange(of: showTranslation) { _, on in
            if on { startTranslation() }
        }
        .onChange(of: track?.videoId) { _, _ in
            translationStore.map = [:]
            if showTranslation { startTranslation() }
        }
        .onChange(of: customLyrics.entries[track?.videoId ?? ""]) { _, _ in
            // A custom edit renumbers the lines and
            // may replace their text, so the automatic
            // translation (keyed by line position) is
            // fetched again against the edited lines.
            if showTranslation { startTranslation() }
        }
        .onAppear {
            if showTranslation { startTranslation() }
        }
        .modifier(translationModifier)
    }

    private var translationModifier: some ViewModifier {
        if #available(iOS 18.0, macCatalyst 26.0, *) {
            return AnyViewModifier(TranslationModifier(config: translationConfig) { session in
                await runTranslation(session)
            })
        }
        return AnyViewModifier(EmptyModifier())
    }

    @available(iOS 18.0, macCatalyst 26.0, *)
    private func runTranslation(_ session: TranslationSession) async {
        guard case .loaded(let result) = state,
              let synced = result.syncedLines else { return }
        // Translate the lines as displayed -- custom
        // edits applied, positions renumbered -- so
        // the position-keyed map lands on the right
        // rows and corrected text is what gets read.
        let lines = customLyrics.applied(lines: synced,
                                         videoId: track?.videoId ?? "").lines
        let kana = lines.prefix(20).flatMap { $0.text.unicodeScalars }
            .filter { (0x3040...0x30FF).contains($0.value) }.count
        let total = lines.prefix(20).reduce(0) { $0 + $1.text.count }
        guard total == 0 || Double(kana) / Double(total) < 0.1 else {
            translationStore.map = [:]
            return
        }
        let owner = track?.videoId
        var requests: [TranslationSession.Request] = []
        var templates: [Int: [String]] = [:]
        for line in lines where needsTranslationText(line.text) {
            let tokens = line.text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
            templates[line.index] = tokens
            for (offset, token) in tokens.enumerated() where needsTranslationText(token) {
                requests.append(TranslationSession.Request(
                    sourceText: token,
                    clientIdentifier: "\(line.index)-\(offset)"))
            }
        }
        if let responses = try? await session.translations(from: requests),
           track?.videoId == owner {
            var translated = templates
            for response in responses {
                if let id = response.clientIdentifier {
                    let parts = id.split(separator: "-")
                    if parts.count == 2, let index = Int(parts[0]), let offset = Int(parts[1]),
                       translated[index]?.indices.contains(offset) == true {
                        translated[index]?[offset] = response.targetText
                    }
                }
            }
            // Assign once: per-line writes published
            // every line, re-rendering (and re-wrapping)
            // the whole lyrics list N times on open.
            translationStore.map = translated.mapValues {
                $0.joined(separator: " ")
            }
        }
    }

    private func startTranslation() {
        if #available(iOS 18.0, macCatalyst 26.0, *) {
            translationConfig = nil
            DispatchQueue.main.async {
                translationConfig = TranslationSession.Configuration(
                    target: Locale.Language(identifier: "ja"))
            }
        }
    }

    @ViewBuilder
    private var backgroundView: some View {
        if transparentBackground {
            Color.clear
        } else {
            blurredBackground
        }
    }

    private var blurredBackground: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                if let track = track, let url = player.artworkURL(for: track) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                                .blur(radius: 55)
                                .opacity(0.75)
                                .scaleEffect(backgroundAnimated ? 1.28 : 1.1)
                                .rotationEffect(.degrees(backgroundAnimated ? 5 : -5))
                                .animation(.easeInOut(duration: 18).repeatForever(autoreverses: true), value: backgroundAnimated)
                                .onAppear { backgroundAnimated = true }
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
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            VStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                Text("Loading lyrics...")
                    .foregroundStyle(.white.opacity(0.7))
            }
        case .failed(let reason):
            ScrollView {
                VStack(spacing: 12) {
                    Text("No lyrics")
                        .font(.title3.bold())
                        .foregroundStyle(lyricsTextColor)
                    Text(reason)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(24)
            }
        case .loaded(let result):
            if let synced = result.syncedLines {
                syncedView(lines: synced, provider: result.provider, composer: result.composer,
                           hasLrcRedParts: result.hasLrcRedParts)
            } else if let plain = result.plainLines {
                plainView(lines: plain, provider: result.provider, composer: result.composer)
            } else {
                Text("No lyrics")
                    .foregroundStyle(lyricsTextColor)
            }
        }
    }

    /// Soft fade at the top and bottom edges of the lyrics scroll area,
    /// so lines dissolve instead of being hard-clipped (Apple Music style).
    private var edgeFadeMask: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .black, location: 0.07),
                .init(color: .black, location: 0.78),
                .init(color: .clear, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func syncedView(lines: [LyricLine], provider: String, composer: String?,
                            hasLrcRedParts: Bool = false) -> some View {
        let applied = customLyrics.applied(lines: lines,
                                           videoId: track?.videoId ?? "")
        return SyncedLyricsScroller(
            lines: applied.lines,
            hiddenDotsBefore: applied.hiddenDotsBefore,
            provider: provider,
            composer: composer,
            hasLrcRedParts: hasLrcRedParts,
            compact: compact,
            player: player,
            durationSeconds: track?.durationSeconds != nil ? Double(track!.durationSeconds) : 0,
            onSeek: onSeek,
            timingOffset: lyricsPrefs.offset(for: track?.videoId ?? "") ?? offset,
            focusTopFraction: focusTopFraction,
            trackId: track?.videoId ?? "",
            animationsPaused: animationsPaused,
            shareLyricsRequest: shareLyricsRequest,
            cardTitle: track?.title ?? "",
            cardArtist: track?.shownArtist ?? "",
            cardArtworkURL: track.flatMap { player.artworkURL(for: $0) }
        )
        .equatable()
        .id(track?.videoId ?? "")
    }

    private func plainView(lines: [String], provider: String, composer: String?) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: fontSize * 0.8) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(line)
                                .font(.system(size: fontSize, weight: AppSettings.fontWeight(for: lyricWeightName(for: line, base: fontWeightName))))
                                .foregroundStyle(lyricsTextColor)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            // Plain lyrics have no automatic
                            // translation; a hand-written one
                            // still shows under its line when
                            // translation is on.
                            if showTranslation,
                               let manual = manualTranslations.translation(videoId: track?.videoId ?? "", lineText: line) {
                                Text(manual)
                                    .font(.system(size: CGFloat(fontSize) * CGFloat(translationScale), weight: .medium))
                                    .foregroundStyle(lyricsTextColor.opacity(translationOpacity))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    // The composer credit closes plain
                    // lyrics too, in the same small style
                    // as the synced credits row (one
                    // wants the credit at the end of the
                    // lyrics on every song).
                    if let composer, !composer.isEmpty {
                        Text("作成: \(composer)")
                            .font(.system(size: fontSize * 0.7, weight: AppSettings.fontWeight(for: fontWeightName)))
                            .foregroundStyle(lyricsTextColor.opacity(0.7))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 40)
            }
            .mask(edgeFadeMask)
            if showProvider {
                Text("Lyrics: \(provider) (not time-synced)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.top, compact ? 6 : 0)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, alignment: compact ? .leading : .center)
                    .padding(.horizontal, compact ? 12 : 0)
            }
        }
    }
}

// MARK: - Synced lyrics scroller (plain ScrollView, like the real app)
// A regular ScrollView whose content is scrolled with scrollTo
// when the active line changes: the previous line is anchored to
// the top and the active line sits directly below it. Real layout
// heights drive everything -- no offset arithmetic, no estimated
// geometry -- so rows can never overlap or jump. The list itself
// never observes the playback clock: a guarded onReceive updates
// the follow position only when the active line actually changes,
// the karaoke sweep lives in a small leaf view that observes the
// player on its own, and the interlude dots do the same. While
// one drags, the follow is suspended; a few seconds after
// the drag ends it scrolls back to the active line.

/// Characters that advance the sweep: everything except
/// whitespace, which has no glyph for the highlight to cross.
private func sweepCharCount(_ text: String) -> Double {
    Double(text.filter { !$0.isWhitespace }.count)
}

/// Latin glyphs read visibly thinner than Japanese glyphs at
/// the same nominal weight, so a mostly-English
/// line renders one weight step heavier than the setting. Used
/// for both the SwiftUI font and the TextKit row measurement so
/// the two never disagree.
private func lyricWeightName(for text: String, base: String) -> String {
    var latin = 0
    var other = 0
    for scalar in text.unicodeScalars {
        let v = scalar.value
        // Korean (Hangul) counts with Latin here: the
        // system font renders it light at the same
        // nominal weight too, so Korean-dominant lines
        // take the same one-step bump (the
        // request).
        if (v >= 0x41 && v <= 0x5A) || (v >= 0x61 && v <= 0x7A) || (v >= 0xC0 && v <= 0x24F)
            || (v >= 0xAC00 && v <= 0xD7A3) || (v >= 0x1100 && v <= 0x11FF) || (v >= 0x3130 && v <= 0x318F) {
            latin += 1
        } else if v > 0x7F {
            other += 1
        }
    }
    guard latin > 0, latin >= other else { return base }
    // English-dominant lines sit ONE step above the
    // base (standard semibold -> bold). Two steps
    // (v1.67, up to heavy) was too much — one
    // called the bold parts too bold  —
    // so the bump is back to one step, capped at bold.
    switch base {
    case "regular": return "bold" // "regular" is the legacy tag for the standard, which IS semibold
    case "medium": return "semibold"
    default: return "bold"
    }
}

/// One weight step above the given name, capped at
/// bold (v1.73: heavy overshot).
private func oneStepUpWeight(_ name: String) -> String {
    switch name {
    case "regular": return "bold" // legacy tag for the standard (semibold); one step up is bold
    case "medium": return "semibold"
    default: return "bold"
    }
}

/// Splits a string into Latin-letter runs and the rest.
/// An ASCII-only run (spaces, digits, punctuation)
/// sandwiched between two Latin runs joins them, so
/// "Yes! Tokyo" stays one Latin run instead of three.
private func latinSegments(of text: String) -> [(text: String, isLatin: Bool)] {
    func isLatinLetter(_ ch: Character) -> Bool {
        guard ch.unicodeScalars.count == 1, let v = ch.unicodeScalars.first?.value else { return false }
        // Hangul included with Latin: Korean runs take
        // the same one-step weight bump .
        return (v >= 0x41 && v <= 0x5A) || (v >= 0x61 && v <= 0x7A) || (v >= 0xC0 && v <= 0x24F)
            || (v >= 0xAC00 && v <= 0xD7A3) || (v >= 0x1100 && v <= 0x11FF) || (v >= 0x3130 && v <= 0x318F)
    }
    var runs: [(text: String, isLatin: Bool)] = []
    for ch in text {
        let latin = isLatinLetter(ch)
        if let last = runs.last, last.isLatin == latin {
            runs[runs.count - 1].text.append(ch)
        } else {
            runs.append((String(ch), latin))
        }
    }
    for i in runs.indices where !runs[i].isLatin {
        let glueOnly = runs[i].text.unicodeScalars.allSatisfy { $0.value < 0x80 }
        if glueOnly, i > 0, i + 1 < runs.count, runs[i - 1].isLatin, runs[i + 1].isLatin {
            runs[i].isLatin = true
        }
    }
    var merged: [(text: String, isLatin: Bool)] = []
    for run in runs {
        if let last = merged.last, last.isLatin == run.isLatin {
            merged[merged.count - 1].text += run.text
        } else {
            merged.append(run)
        }
    }
    return merged
}

/// The string as an attributed string with per-run
/// fonts: Latin runs one step above the base weight,
/// everything else at the base. Latin characters are
/// the ONLY ones that get bolder — one pointed
/// out that in lines where the English got bolder the
/// Japanese got bolder too , because the
/// bump used to apply to the whole line.
private func mixedLyricAttributed(_ text: String, fontSize: Double, baseWeightName: String) -> NSAttributedString {
    let base = lyricUIFont(fontSize: fontSize, weightName: baseWeightName)
    let latin = lyricUIFont(fontSize: fontSize, weightName: oneStepUpWeight(baseWeightName))
    let result = NSMutableAttributedString()
    for seg in latinSegments(of: text) {
        result.append(NSAttributedString(string: seg.text, attributes: [.font: seg.isLatin ? latin : base]))
    }
    return result
}

/// A Text with per-run weights (Latin runs one step
/// up, the rest at base), for the rendered layers.
private func weightedLyricText(_ text: String, size: CGFloat, baseWeightName: String,
                               backgroundRanges: [Range<Int>] = []) -> Text {
    let base = AppSettings.fontWeight(for: baseWeightName)
    let latin = AppSettings.fontWeight(for: oneStepUpWeight(baseWeightName))
    // Background-vocal spans (x-bg) ride smaller
    // and thinner inside the main line. The row's
    // layout height is set by the main text, so
    // the smaller span never changes the row
    // height or the scroll advances measured from
    // it.
    func isBackground(_ offset: Int) -> Bool {
        backgroundRanges.contains { $0.contains(offset) }
    }
    var result = Text("")
    var offset = 0
    for seg in latinSegments(of: text) {
        var run = ""
        var runBackground: Bool? = nil
        func flush() {
            guard !run.isEmpty, let bg = runBackground else { return }
            result = result + Text(run).font(.system(
                size: bg ? size * 0.78 : size,
                weight: bg ? .regular : (seg.isLatin ? latin : base)))
            run = ""
        }
        for ch in seg.text {
            let bg = isBackground(offset)
            if runBackground != nil, runBackground != bg { flush() }
            runBackground = bg
            run.append(ch)
            offset += 1
        }
        flush()
    }
    return result
}

/// The background-vocal ranges of one wrapped
/// row, rebased to the row's own character
/// offsets. Rows are substrings of the line
/// (modulo trimmed spaces), so each row is
/// located from where the previous one ended.
private func rowBackgroundRanges(line: LyricLine, rows: [String]) -> [[Range<Int>]] {
    guard !line.backgroundRanges.isEmpty else { return rows.map { _ in [] } }
    var result: [[Range<Int>]] = []
    var cursor = line.text.startIndex
    for row in rows {
        let trimmed = row.trimmingCharacters(in: .whitespaces)
        var rowStart = line.text.distance(from: line.text.startIndex, to: cursor)
        if !trimmed.isEmpty,
           let found = line.text.range(of: trimmed, range: cursor..<line.text.endIndex) {
            rowStart = line.text.distance(from: line.text.startIndex, to: found.lowerBound)
            cursor = found.upperBound
        }
        let rowEnd = rowStart + row.count
        result.append(line.backgroundRanges.compactMap { range in
            let start = max(range.lowerBound, rowStart)
            let end = min(range.upperBound, rowEnd)
            guard start < end else { return nil }
            return (start - rowStart)..<(end - rowStart)
        })
    }
    return result
}

private func lyricUIFontWeight(weightName: String) -> UIFont.Weight {
    switch weightName {
    case "semibold": return .semibold
    case "regular": return .semibold // legacy tag: standard == semibold
    case "bold": return .bold
    case "heavy": return .heavy
    default: return .medium
    }
}

private func lyricUIFont(fontSize: Double, weightName: String) -> UIFont {
    UIFont.systemFont(ofSize: CGFloat(fontSize),
                      weight: lyricUIFontWeight(weightName: weightName))
}

/// Plain TextKit wrapping of a string at a fixed width —
/// the fallback fold, used for lines with no syllable data
/// and for single phrases longer than a whole row.
private func textKitRows(text: String, font: UIFont, effectiveWidth: CGFloat) -> [String] {
    let storage = NSTextStorage(string: text, attributes: [.font: font])
    let manager = NSLayoutManager()
    let container = NSTextContainer(size: CGSize(width: effectiveWidth, height: .greatestFiniteMagnitude))
    container.lineFragmentPadding = 0
    storage.addLayoutManager(manager)
    manager.addTextContainer(container)
    var rows: [String] = []
    var glyphIndex = 0
    while glyphIndex < manager.numberOfGlyphs {
        var glyphRange = NSRange()
        _ = manager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &glyphRange)
        let charRange = manager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
        let row = (text as NSString).substring(with: charRange)
        if !row.isEmpty { rows.append(row) }
        glyphIndex = NSMaxRange(glyphRange)
        if glyphRange.length == 0 { break }
    }
    return rows.isEmpty ? [text] : rows
}

/// Phrase segments of a lyric line, as UTF-16 ranges into
/// the line text, using the same break rules as the sweep
/// anchors: whitespace syllables end a phrase, silences
/// end a phrase, and a syllable held far longer than the
/// line's typical syllable stands alone. Wrapped rows
/// break at these boundaries, so a line folds at a sung
/// phrase edge — the "good place" the real app picks —
/// instead of mid-phrase wherever the width ran out.
/// Silences come in two tiers (the rule: a sung
/// pause is a line break too — 痛みと享楽 / 学びと /
/// 狂乱, not wherever the width happens to run out): a
/// pause of 0.15s or more is a break CANDIDATE, and a
/// pause of 0.3s or more is a FORCED break — when the
/// line wraps at all, the row always folds there. The
/// forced breaks come back as the second return value,
/// as UTF-16 offsets where a forced segment starts.
private func phraseSegments(text: String, syllables: [LyricSyllable]?) -> (segments: [NSRange], forcedBreaks: Set<Int>) {
    let fullLength = (text as NSString).length
    guard let syllables, !syllables.isEmpty, fullLength > 0 else {
        return ([NSRange(location: 0, length: fullLength)], [])
    }
    let countable = syllables.filter { sweepCharCount($0.text) > 0 }
    let sortedDurations = countable.map { $0.duration }.sorted()
    let medianDuration = sortedDurations.isEmpty ? 0 : sortedDurations[sortedDurations.count / 2]
    func isStretch(_ syllable: LyricSyllable) -> Bool {
        countable.count >= 3 && syllable.duration >= 0.45 && syllable.duration >= 2.0 * medianDuration
    }
    var segments: [NSRange] = []
    var forcedBreaks: Set<Int> = []
    var pendingForce = false
    var segStart: Int? = nil
    var segEndTime = 0.0
    var offset = 0
    func closeSegment(upTo end: Int) {
        guard let start = segStart else { return }
        if end > start { segments.append(NSRange(location: start, length: end - start)) }
        segStart = nil
    }
    for syllable in syllables {
        let length = (syllable.text as NSString).length
        if sweepCharCount(syllable.text) == 0 {
            closeSegment(upTo: offset)
            offset += length
            continue
        }
        if segStart != nil, syllable.time - segEndTime > 0.15 {
            closeSegment(upTo: offset)
            if syllable.time - segEndTime >= 0.3 { pendingForce = true }
        }
        if isStretch(syllable) {
            closeSegment(upTo: offset)
            if pendingForce { forcedBreaks.insert(offset); pendingForce = false }
            segments.append(NSRange(location: offset, length: length))
            segEndTime = syllable.time + syllable.duration
            offset += length
            continue
        }
        if segStart == nil {
            segStart = offset
            if pendingForce { forcedBreaks.insert(offset); pendingForce = false }
        }
        segEndTime = syllable.time + syllable.duration
        offset += length
    }
    closeSegment(upTo: offset)
    // The syllable texts should tile the line exactly; if a
    // provider's don't, fall back to a single segment (plain
    // TextKit wrapping) rather than dropping characters.
    guard offset == fullLength, !segments.isEmpty else {
        return ([NSRange(location: 0, length: fullLength)], [])
    }
    return (segments, forcedBreaks)
}

/// Widow control: a wrapped line whose last row holds
/// only one or two characters (矢を抜かず人は笑ってん /
/// の？ — the report) reads terribly. Whatever
/// path produced the rows, an orphan tail like that is
/// replaced by the word-balanced split of the whole
/// line, provided the balanced split does not itself
/// end in an orphan.
/// Never break immediately BEFORE a particle (the
/// screenshot: あの人 / はあんなに出来るのに —
/// the は belongs with the row above). If a row starts
/// with a particle, the particle moves up to the end of
/// the previous row, provided that row still fits;
/// two-character particles （から・まで・でも・のに
/// etc.) move as a unit.
/// Particles a wrapped row must not start with:
/// they belong to the word above them. Shared by
/// the post-wrap repair (particleFixed), the
/// balancer's scoring (wordBalancedRows) and the
/// re-balance trigger (widowFixed).
private let rowStartParticleSingles: Set<Character> = ["は", "が", "を", "に", "へ", "と", "も", "の", "か", "ね", "よ", "な", "わ", "や", "だ", "で", "て", "し"]
private let rowStartParticleDoubles: Set<String> = ["から", "まで", "より", "だけ", "しか", "でも", "けど", "のに", "ので", "ても", "とも", "には", "では", "とは"]

private func startsWithParticle(_ row: String) -> Bool {
    if row.count >= 2, rowStartParticleDoubles.contains(String(row.prefix(2))) { return true }
    if let first = row.first, rowStartParticleSingles.contains(first) { return true }
    return false
}

private func particleFixed(_ rows: [String], font: UIFont, effectiveWidth: CGFloat) -> [String] {
    guard rows.count > 1 else { return rows }
    let singles = rowStartParticleSingles
    let doubles = rowStartParticleDoubles
    func width(of string: String) -> CGFloat {
        (string as NSString).size(withAttributes: [.font: font]).width
    }
    var result = rows
    for i in 0..<(result.count - 1) {
        let next = result[i + 1]
        guard !next.isEmpty else { continue }
        var particle = ""
        if next.count >= 2, doubles.contains(String(next.prefix(2))) {
            particle = String(next.prefix(2))
        } else if let first = next.first, singles.contains(first) {
            particle = String(first)
        }
        guard !particle.isEmpty else { continue }
        let remainder = String(next.dropFirst(particle.count))
        guard !remainder.isEmpty else { continue }
        let grown = result[i] + particle
        guard width(of: grown) <= effectiveWidth else { continue }
        result[i] = grown
        result[i + 1] = remainder
    }
    return result
}

private func widowFixed(_ rows: [String], text: String, font: UIFont, effectiveWidth: CGFloat) -> [String] {
    // Repair triggers: an orphan row of one or two
    // characters ANYWHERE in the rows — the middle
    // counts too (されど / by / my side 不安 喝采 連帯,
    // the screenshot: the space rule stranded the
    // short English word between two breaks, and
    // checking only the first and last rows let it
    // through) — or any break that falls INSIDE a word
    // (精一杯 split as 精 / 一杯, あなた split as
    // あ / なた — the screenshots). Either one
    // replaces the rows with the word-balanced split,
    // provided that split is itself clean.
    let orphanRow = rows.count > 1 && rows.contains { sweepCharCount($0) <= 2 }
    // A row starting with a particle is the same
    // class of defect: だから split as だ / から
    //. The old
    // repair only moved the particle up when the
    // row above had room, so a full row above left
    // the break stranded; re-balancing the whole
    // line finds the break that keeps the word
    // together instead.
    let particleStart = rows.dropFirst().contains { startsWithParticle($0) }
    let midWord = breaksMidWord(rows: rows, text: text)
    guard orphanRow || particleStart || midWord,
          let balanced = wordBalancedRows(text: text, font: font, effectiveWidth: effectiveWidth),
          balanced.count > 1
    else { return rows }
    if !midWord {
        guard let balancedLast = balanced.last, sweepCharCount(balancedLast) > 2,
              !orphanRow || balanced.allSatisfy({ sweepCharCount($0) > 2 }),
              !breaksMidWord(rows: balanced, text: text)
        else { return rows }
    }
    if particleStart, balanced.dropFirst().contains(where: { startsWithParticle($0) }) {
        return rows
    }
    return balanced
}

/// True when any row break falls inside a word rather
/// than on a word boundary (NLTokenizer segmentation).
/// Rows always tile the line text, so cumulative row
/// lengths give the break offsets; a break touching a
/// space counts as clean.
/// Word tokens that tile the text exactly. NLTokenizer
/// skips punctuation and spaces, so its tokens alone do
/// not join back into the line when it ends in ？ or
/// carries a space -- and wordBalancedRows used to give
/// up entirely then, leaving widowFixed with no repair
/// for a line like ドキドキしていれるんでしょう？
/// (the screenshot: ドキド / キしていれるんでしょ /
/// う？). Gaps between tokens (punctuation, spaces)
/// attach to the token before them, so the tokens
/// always join into the original text.
private func wordTokens(_ text: String) -> [String] {
    let tokenizer = NLTokenizer(unit: .word)
    tokenizer.string = text
    var tokens: [String] = []
    var cursor = text.startIndex
    tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
        if cursor < range.lowerBound {
            let gap = String(text[cursor..<range.lowerBound])
            if tokens.isEmpty {
                tokens.append(gap)
            } else {
                tokens[tokens.count - 1] += gap
            }
        }
        tokens.append(String(text[range]))
        cursor = range.upperBound
        return true
    }
    if cursor < text.endIndex {
        let tail = String(text[cursor..<text.endIndex])
        if tokens.isEmpty {
            tokens.append(tail)
        } else {
            tokens[tokens.count - 1] += tail
        }
    }
    return tokens
}

private func breaksMidWord(rows: [String], text: String) -> Bool {
    guard rows.count > 1, rows.joined() == text else { return false }
    var boundaries = Set<Int>()
    var boundary = 0
    for token in wordTokens(text) {
        boundaries.insert(boundary)
        boundary += token.count
        boundaries.insert(boundary)
    }
    let chars = Array(text)
    var cumulative = 0
    for row in rows.dropLast() {
        cumulative += row.count
        if boundaries.contains(cumulative) { continue }
        if cumulative > 0, chars[cumulative - 1] == " " { continue }
        if cumulative < chars.count, chars[cumulative] == " " { continue }
        return true
    }
    return false
}

/// Splits a text that has no usable phrase structure
/// into rows at WORD boundaries (NLTokenizer's Japanese
/// morphological segmentation), choosing the breaks so
/// the rows come out balanced instead of filling the
/// first row to the brim: 不自由の海を自由に泳いでる
/// breaks as 不自由の海を / 自由に泳いでる, not
/// 不自由の海を自由に泳い / でる.
/// A break right after a strong particle (を・は・が・
/// と・へ・も) wins ties. Returns nil when the tokenizer
/// cannot segment the text, so the caller can fall back
/// to plain TextKit folding.
private func wordBalancedRows(text: String, font: UIFont, effectiveWidth: CGFloat) -> [String]? {
    let tokens = wordTokens(text)
    guard tokens.count > 1, tokens.joined() == text else { return nil }
    func width(of string: String) -> CGFloat {
        (string as NSString).size(withAttributes: [.font: font]).width
    }
    // A single token wider than a row is folded by
    // TextKit into pieces that then act as tokens.
    var units: [String] = []
    for token in tokens {
        if width(of: token) > effectiveWidth {
            units.append(contentsOf: textKitRows(text: token, font: font, effectiveWidth: effectiveWidth))
        } else {
            units.append(token)
        }
    }
    let widths = units.map { width(of: $0) }
    let total = widths.reduce(0, +)
    guard total > effectiveWidth else { return [text] }
    let rowCount = Int((total / effectiveWidth).rounded(.up))
    let strongParticles: [Character] = ["を", "は", "が", "と", "へ", "も"]
    var rows: [String] = []
    var index = 0
    var remaining = total
    var rowsLeft = rowCount
    while index < units.count {
        if rowsLeft <= 1 {
            rows.append(units[index...].joined())
            break
        }
        let target = remaining / CGFloat(rowsLeft)
        var bestEnd = index + 1
        var bestScore = CGFloat.greatestFiniteMagnitude
        var cumulative: CGFloat = 0
        var end = index
        while end < units.count {
            cumulative += widths[end]
            if cumulative > effectiveWidth, end > index { break }
            end += 1
            var score = abs(cumulative - target)
            if let last = units[end - 1].last, strongParticles.contains(last) {
                score -= 4
            }
            // A break that strands a particle at the
            // start of the next row （から・は・が …)
            // costs far more than any balance gain, so
            // it is only ever chosen when no other
            // break fits .
            if end < units.count, startsWithParticle(units[end]) {
                score += 40
            }
            // Never strand an orphan: a break leaving
            // one or two characters for everything
            // after it (う？ on its own), or making
            // this row itself that short, costs more
            // than any balance gain.
            if sweepCharCount(units[index..<end].joined()) <= 2 {
                score += 60
            }
            if end < units.count,
               sweepCharCount(units[end...].joined()) <= 2 {
                score += 60
            }
            if score < bestScore {
                bestScore = score
                bestEnd = end
            }
        }
        rows.append(units[index..<bestEnd].joined())
        remaining -= widths[index..<bestEnd].reduce(0, +)
        index = bestEnd
        rowsLeft -= 1
    }
    return rows.isEmpty ? nil : rows
}

/// The space-break rule: in a
/// Japanese lyric line, a space (half- or full-width)
/// with four or more characters after it is a line
/// break — the row folds at that space and the space
/// itself is dropped. Returns the first such break as
/// the text before and after the space run, with their
/// character offsets so syllable data can be sliced to
/// match. Characters after the space are counted
/// without whitespace, so further spaces do not pad
/// the count. Nil when the line has no Japanese
/// (kana or kanji) or no qualifying space.
/// One exception: a space between two Latin words is
/// never the break, so a short English phrase stays
/// whole in one row (by my side, not by / my side —
/// the screenshot, where the recursion stranded
/// "by" as its own row). The fold then lands before
/// or after the phrase; a phrase too wide for a row
/// on its own still folds through the ordinary
/// wrapping when its side is wrapped.
private func japaneseSpaceBreak(text: String) -> (before: String, after: String, beforeCount: Int, afterStart: Int)? {
    let hasJapanese = text.unicodeScalars.contains { scalar in
        switch scalar.value {
        case 0x3040...0x30FF, 0x31F0...0x31FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xFF66...0xFF9D:
            return true
        default:
            return false
        }
    }
    guard hasJapanese else { return nil }
    let chars = Array(text)
    var i = 0
    while i < chars.count {
        guard chars[i] == " " || chars[i] == "　" else {
            i += 1
            continue
        }
        var j = i
        while j < chars.count, chars[j] == " " || chars[j] == "　" {
            j += 1
        }
        // A space inside an English phrase (Latin
        // letter on both sides) is not a break.
        func isLatinLetter(_ ch: Character) -> Bool {
            ch.unicodeScalars.count == 1
                && ch.unicodeScalars.first.map { (0x41...0x5A).contains($0.value) || (0x61...0x7A).contains($0.value) } == true
        }
        if i > 0, j < chars.count, isLatinLetter(chars[i - 1]), isLatinLetter(chars[j]) {
            i = j
            continue
        }
        let before = String(chars[0..<i])
        let after = String(chars[j..<chars.count])
        if before.contains(where: { !$0.isWhitespace }),
           after.filter({ !$0.isWhitespace }).count >= 4 {
            return (before, after, i, j)
        }
        i = j
    }
    return nil
}

/// The syllables covering a character range of the
/// line, for wrapping one side of a space break with
/// its phrase data intact. A syllable straddling the
/// break is clipped to the part inside the range.
/// Nil when there is no syllable data or it does not
/// tile the line text exactly.
private func slicedSyllables(_ syllables: [LyricSyllable]?, text: String, range: Range<Int>) -> [LyricSyllable]? {
    guard let syllables, syllables.map({ $0.text }).joined() == text else { return nil }
    var result: [LyricSyllable] = []
    var offset = 0
    for syllable in syllables {
        let chars = Array(syllable.text)
        let start = offset
        let end = offset + chars.count
        offset = end
        let lo = max(start, range.lowerBound)
        let hi = min(end, range.upperBound)
        guard lo < hi else { continue }
        var piece = syllable
        piece.text = String(chars[(lo - start)..<(hi - start)])
        result.append(piece)
    }
    return result.isEmpty ? nil : result
}

/// Folds a line under a hard character cap. The whole
/// line is scored at once instead of first folding by
/// width and then repairing long rows: a width-first
/// fold can already strand a bad break in a row short
/// enough to pass the cap, and no later pass revisits
/// it. Every candidate row must fit both the cap and
/// the available width. Breaks at word, phrase and
/// particle boundaries are preferred; breaks inside a
/// word, before an inflectional ending （難しい split
/// before い, 笑い合えれば split before ば, わからない
/// split before ない) or before a particle token cost
/// far more than any gain in row balance. A content
/// word that merely begins with a kana that can also
/// be a particle （わからない, なんだかんだ) is not
/// treated as a particle start.
private func characterCappedLineRows(text: String,
                                     syllables: [LyricSyllable]?,
                                     maxWidth: CGFloat,
                                     fontSize: Double,
                                     weightName: String,
                                     aiBreaks: [Int],
                                     maxCharacters: Int) -> [String] {
    let chars = Array(text)
    let count = chars.count
    guard maxCharacters > 0, count > 0 else { return [text] }
    let effectiveWidth = max(maxWidth - 6, 1)
    func trimmed(_ string: String) -> String {
        string.trimmingCharacters(in: .whitespaces)
    }
    func width(of string: String) -> CGFloat {
        mixedLyricAttributed(string, fontSize: fontSize,
                             baseWeightName: weightName).size().width
    }
    let whole = trimmed(text)
    // A line of ten characters or fewer stays on one
    // row when it fits the width, even though folded
    // rows are capped at nine.
    if whole.count <= max(maxCharacters, 10),
       width(of: whole) <= effectiveWidth {
        return [text]
    }

    var wordBoundaries = Set<Int>()
    var tokenAtBoundary: [Int: String] = [:]
    var boundary = 0
    for token in wordTokens(text) {
        wordBoundaries.insert(boundary)
        if tokenAtBoundary[boundary] == nil {
            tokenAtBoundary[boundary] = trimmed(token)
        }
        boundary += token.count
        wordBoundaries.insert(boundary)
    }

    // Phrase segment edges arrive as UTF-16 offsets;
    // map them back to character offsets.
    var characterIndexByUTF16: [Int: Int] = [0: 0]
    var utf16Offset = 0
    for (index, character) in chars.enumerated() {
        utf16Offset += String(character).utf16.count
        characterIndexByUTF16[utf16Offset] = index + 1
    }
    let (segments, forcedBreaks) = phraseSegments(text: text,
                                                  syllables: syllables)
    var phraseBoundaries = Set<Int>()
    for segment in segments {
        if let index = characterIndexByUTF16[segment.location] {
            phraseBoundaries.insert(index)
        }
        if let index = characterIndexByUTF16[NSMaxRange(segment)] {
            phraseBoundaries.insert(index)
        }
    }
    var forcedBoundaries = Set<Int>()
    for offset in forcedBreaks {
        if let index = characterIndexByUTF16[offset] {
            forcedBoundaries.insert(index)
        }
    }
    let aiBoundaries = Set(aiBreaks.filter { $0 > 0 && $0 < count })

    func isKanji(_ character: Character) -> Bool {
        character.unicodeScalars.contains {
            (0x3400...0x4DBF).contains($0.value)
                || (0x4E00...0x9FFF).contains($0.value)
        }
    }
    // The cost of breaking at `end`, where `chunk` is
    // the row above the break and `rest` is everything
    // below it. Zero or negative is a natural place to
    // fold; large positive values are breaks that cut
    // a word or an inflection in two.
    func breakCost(end: Int, chunk: String, rest: String) -> Double {
        guard let last = chunk.last, let first = rest.first else { return 0 }
        var cost = 0.0
        let atSpace = chars[end - 1].isWhitespace || chars[end].isWhitespace
        if !wordBoundaries.contains(end), !atSpace {
            cost += 110
        }
        if atSpace { cost -= 18 }
        if phraseBoundaries.contains(end) { cost -= 18 }
        if forcedBoundaries.contains(end) { cost -= 30 }
        if aiBoundaries.contains(end) { cost -= 12 }

        // A row ending on a particle or a conjunctive
        // ending is a phrase edge.
        let particleEndings = ["から", "まで", "より", "だけ", "しか",
                               "でも", "けど", "のに", "ので", "ても",
                               "には", "では", "とは", "ながら", "たら",
                               "れば", "つつ"]
        if particleEndings.contains(where: { chunk.hasSuffix($0) })
            || "はがをにへとものかでやば".contains(last) {
            cost -= 12
        }

        // A particle token stranded at the next row's
        // start. Judged by the token that starts there,
        // so a content word beginning with the same
        // kana does not count.
        let nextToken = tokenAtBoundary[end] ?? ""
        let particleTokens: Set<String> = [
            "は", "が", "を", "に", "へ", "と", "も", "の", "か",
            "ね", "よ", "な", "わ", "や", "だ", "で", "て", "し",
            "から", "まで", "より", "だけ", "しか", "でも", "けど",
            "のに", "ので", "ても", "とも", "には", "では", "とは",
        ]
        if particleTokens.contains(nextToken) {
            cost += 45
        }

        // Inflectional endings belong to the stem above
        // them: auxiliaries, negative and desiderative
        // endings, conditional ば after an e-row kana,
        // the adjective ending い after its stem, and
        // the nominalising さ・み after an adjective stem.
        let auxiliaryStarts = ["じゃない", "ではない", "てしまう",
                               "てしまっ", "ている", "ていた", "られる",
                               "させる", "ければ", "かった", "くない",
                               "くなく", "ました", "ません", "でしょう",
                               "だろう", "ください", "ながら", "ない",
                               "なく", "なかっ", "たい", "たく", "ます",
                               "です", "した", "して", "する", "され",
                               "せる", "れる", "れば", "たら", "たり",
                               "ても", "でも", "いる", "いた", "ある",
                               "あった", "ちゃう", "じゃう", "ちゃっ",
                               "じゃっ", "つつ"]
        if auxiliaryStarts.contains(where: { rest.hasPrefix($0) }) {
            cost += 90
        }
        let eRow: Set<Character> = ["え", "け", "げ", "せ", "ぜ", "て",
                                    "で", "ね", "へ", "べ", "ぺ", "め", "れ"]
        let iRow: Set<Character> = ["い", "き", "ぎ", "し", "じ", "ち",
                                    "ぢ", "に", "ひ", "び", "ぴ", "み", "り"]
        if first == "ば", eRow.contains(last) {
            cost += 90
        }
        if first == "い",
           iRow.contains(last) || "さ".contains(last) {
            cost += 90
        }
        if (rest.hasPrefix("く") || rest.hasPrefix("かっ")
            || rest.hasPrefix("けれ")),
           iRow.contains(last) || "さ".contains(last) || isKanji(last) {
            cost += 90
        }
        if first == "る", eRow.contains(last) || iRow.contains(last) {
            cost += 90
        }
        if first == "た" || first == "て",
           last == "っ" || last == "ん" || eRow.contains(last)
            || iRow.contains(last) {
            cost += 90
        }
        if (first == "さ" || first == "み"),
           iRow.contains(last) {
            cost += 90
        }
        // Small kana, the long-vowel mark and iteration
        // marks never start or end a row cleanly.
        if "ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮー々".contains(first)
            || "ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮ".contains(last) {
            cost += 90
        }
        if "、。！？!?）」』".contains(first)
            || "（「『".contains(last) {
            cost += 70
        }
        // A break between two kanji with no particle
        // between them usually cuts a compound; a
        // genuine phrase edge there still wins when
        // the balance is close.
        if isKanji(last), isKanji(first), wordBoundaries.contains(end) {
            cost += 20
        }
        return cost
    }

    let totalCharacters = whole.count
    let estimatedRows = max(
        Int(ceil(Double(totalCharacters) / Double(maxCharacters))),
        Int(ceil(Double(width(of: whole)) / Double(effectiveWidth))),
        1)
    let target = Double(totalCharacters) / Double(estimatedRows)

    // Dynamic programming over character offsets: the
    // cheapest way to reach each offset, with the
    // previous break remembered for rebuilding.
    var bestCost = [Double](repeating: .infinity, count: count + 1)
    var bestChunks = [Int](repeating: Int.max, count: count + 1)
    var previous = [Int](repeating: -1, count: count + 1)
    bestCost[0] = 0
    bestChunks[0] = 0
    for start in 0..<count where bestCost[start].isFinite {
        var end = start + 1
        while end <= count {
            let chunk = trimmed(String(chars[start..<end]))
            if chunk.count > maxCharacters { break }
            defer { end += 1 }
            guard !chunk.isEmpty else { continue }
            if width(of: chunk) > effectiveWidth { break }
            var cost = bestCost[start] + 140
                + 2 * pow(Double(chunk.count) - target, 2)
            if chunk.count == 1, totalCharacters > 1 {
                cost += 70
            } else if chunk.count == 2, totalCharacters > 2 {
                cost += 18
            }
            if end < count {
                let rest = trimmed(String(chars[end..<count]))
                if !rest.isEmpty {
                    cost += breakCost(end: end, chunk: chunk, rest: rest)
                }
            }
            let chunks = bestChunks[start] + 1
            if cost < bestCost[end]
                || (cost == bestCost[end] && chunks < bestChunks[end]) {
                bestCost[end] = cost
                bestChunks[end] = chunks
                previous[end] = start
            }
        }
    }
    guard previous[count] >= 0 else {
        // No row fits both limits (a single glyph wider
        // than the row, for instance); fall back to the
        // ordinary width wrapping, then enforce the cap
        // by plain character count so nothing is lost.
        let rows = wrappedRowsUncapped(
            text: text, syllables: syllables,
            maxWidth: maxWidth, fontSize: fontSize,
            weightName: weightName, aiBreaks: aiBreaks)
        var result: [String] = []
        for row in rows {
            var rest = trimmed(row)
            while rest.count > maxCharacters {
                result.append(String(rest.prefix(maxCharacters)))
                rest = trimmed(String(rest.dropFirst(maxCharacters)))
            }
            if !rest.isEmpty { result.append(rest) }
        }
        return result.isEmpty ? [text] : result
    }
    var pieces: [String] = []
    var end = count
    while end > 0 {
        let start = previous[end]
        let piece = trimmed(String(chars[start..<end]))
        if !piece.isEmpty { pieces.append(piece) }
        end = start
    }
    return pieces.isEmpty ? [text] : pieces.reversed()
}

/// A lyric line's wrapped rows. With syllable data the
/// rows break at phrase boundaries (see phraseSegments);
/// a phrase longer than a row on its own is folded with
/// TextKit.
private func wrappedRows(text: String, syllables: [LyricSyllable]?, maxWidth: CGFloat, fontSize: Double, weightName: String, aiBreaks: [Int] = [], maxCharacters: Int? = nil) -> [String] {
    // A character cap (nine, on Japanese-only lines)
    // folds the whole line under both limits at once,
    // scoring every break for word and phrase
    // boundaries, so
    // a short row cannot keep a break that cuts a
    // word or an inflection in two.
    if let maxCharacters, maxCharacters > 0 {
        return characterCappedLineRows(
            text: text, syllables: syllables,
            maxWidth: maxWidth, fontSize: fontSize,
            weightName: weightName, aiBreaks: aiBreaks,
            maxCharacters: maxCharacters)
    }
    return wrappedRowsUncapped(
        text: text, syllables: syllables, maxWidth: maxWidth,
        fontSize: fontSize, weightName: weightName,
        aiBreaks: aiBreaks)
}

private func wrappedRowsUncapped(text: String, syllables: [LyricSyllable]?, maxWidth: CGFloat, fontSize: Double, weightName: String, aiBreaks: [Int] = []) -> [String] {
    guard maxWidth > 0, !text.isEmpty else { return [text] }
    // AI break positions (Gemini, when configured):
    // the AI rows are FINAL — they are never fed back
    // through the rule wrapping. That overlap was the
    // bug behind the one-character orphan row
    // (メリーゴーランドみたい / キ / ラキラ光って):
    // the AI chose a break, then the old wrapping
    // re-wrapped the too-wide side and stranded a
    // single character. So an AI break set is used
    // only when the line needs to wrap at this width
    // AND every AI row already fits that width and is
    // at least 3 characters; otherwise the whole set
    // is ignored and the rule wrapping decides alone.
    if !aiBreaks.isEmpty {
        let font = lyricUIFont(fontSize: fontSize, weightName: lyricWeightName(for: text, base: weightName))
        let effectiveWidth = max(maxWidth - 6, 1)
        let textWidth = (text as NSString).size(withAttributes: [.font: font]).width
        if textWidth > effectiveWidth {
            let chars = Array(text)
            let offsets = Array(Set(aiBreaks)).sorted()
            var rows: [String] = []
            var valid = offsets.allSatisfy { $0 > 0 && $0 < chars.count }
            if valid {
                let bounds = [0] + offsets + [chars.count]
                for i in 0..<(bounds.count - 1) {
                    let row = String(chars[bounds[i]..<bounds[i + 1]])
                        .trimmingCharacters(in: .whitespaces)
                    let rowWidth = (row as NSString).size(withAttributes: [.font: font]).width
                    if row.filter({ !$0.isWhitespace }).count < 3 || rowWidth > effectiveWidth {
                        valid = false
                        break
                    }
                    rows.append(row)
                }
            }
            // An AI set that is badly unbalanced or
            // starts a row with a particle is not used
            // either, whatever its source: the rule
            // wrapping below (with its orphan and
            // particle repairs) decides instead.
            // Gemini's own validation is stricter
            // still; this guards any set that reaches
            // here another way.
            if valid, rows.count > 1 {
                let widths = rows.map {
                    ($0 as NSString).size(withAttributes: [.font: font]).width
                }
                if let lo = widths.min(), let hi = widths.max(),
                   lo > 0, hi > lo * 2.0 {
                    valid = false
                }
                if rows.dropFirst().contains(where: { startsWithParticle($0) }) {
                    valid = false
                }
            }
            if valid, rows.count > 1 { return rows }
        }
    }
    // A line that fits on one row stays one row. The
    // space-break rule below used to fire regardless,
    // so a short line with spaces folded at every
    // space even though it fit whole (Yes! 東京:
    // ようこそ / ここは / yes 東京 in three rows, and
    // おのおの / のスタイルで with the particle
    // stranded at a row start). It also made the Gemini breaks look
    // ignored: the AI branch above only applies when
    // the line needs to wrap, so the space rule then
    // decided alone. Measured with the same per-run
    // weights the row renders with.
    let fitWidth = max(maxWidth - 6, 1)
    if mixedLyricAttributed(text, fontSize: fontSize, baseWeightName: weightName).size().width <= fitWidth {
        return [text]
    }
    // Space-break rule first (see japaneseSpaceBreak):
    // each side then wraps normally on its own, so a
    // side that is still too wide folds as usual and a
    // further qualifying space in it breaks again.
    if let split = japaneseSpaceBreak(text: text) {
        let beforeRows = wrappedRowsUncapped(
            text: split.before,
            syllables: slicedSyllables(syllables, text: text, range: 0..<split.beforeCount),
            maxWidth: maxWidth, fontSize: fontSize, weightName: weightName)
        let afterRows = wrappedRowsUncapped(
            text: split.after,
            syllables: slicedSyllables(syllables, text: text, range: split.afterStart..<text.count),
            maxWidth: maxWidth, fontSize: fontSize, weightName: weightName)
        // The space rows still go through the orphan
        // and particle repairs: a space right before
        // の/は/… must not strand the particle at the
        // next row's start, and a short segment the
        // recursion left as its own row (a two-letter
        // English word between two spaces) must not
        // survive just because it sits in the middle.
        let font = lyricUIFont(fontSize: fontSize, weightName: lyricWeightName(for: text, base: weightName))
        return particleFixed(widowFixed(beforeRows + afterRows, text: text, font: font, effectiveWidth: fitWidth), font: font, effectiveWidth: fitWidth)
    }
    // The single-font fallback helpers keep the
    // line-level weight (the whole line at the bumped
    // weight when English-dominant, as before); the
    // phrase packing below measures per-run instead,
    // matching the per-run rendering.
    let font = lyricUIFont(fontSize: fontSize, weightName: lyricWeightName(for: text, base: weightName))
    let effectiveWidth = max(maxWidth - 6, 1)
    let (segments, forcedBreaks) = phraseSegments(text: text, syllables: syllables)
    guard segments.count > 1 else {
        let single = wordBalancedRows(text: text, font: font, effectiveWidth: effectiveWidth)
            ?? textKitRows(text: text, font: font, effectiveWidth: effectiveWidth)
        return particleFixed(widowFixed(single, text: text, font: font, effectiveWidth: effectiveWidth), font: font, effectiveWidth: effectiveWidth)
    }
    func width(of string: String) -> CGFloat {
        mixedLyricAttributed(string, fontSize: fontSize, baseWeightName: weightName).size().width
    }
    // Forced breaks only bite when the line actually
    // wraps: a line that fits on one row stays one row.
    let needsWrap = width(of: text) > effectiveWidth
    var rows: [String] = []
    var current = ""
    for range in segments {
        let segment = (text as NSString).substring(with: range)
        if segment.isEmpty { continue }
        _ = forcedBreaks
        if !current.isEmpty, width(of: current + segment) > effectiveWidth {
            rows.append(current)
            current = ""
        }
        if current.isEmpty, width(of: segment) > effectiveWidth {
            let pieces = wordBalancedRows(text: segment, font: font, effectiveWidth: effectiveWidth)
                ?? textKitRows(text: segment, font: font, effectiveWidth: effectiveWidth)
            rows.append(contentsOf: pieces.dropLast())
            current = pieces.last ?? ""
        } else {
            current += segment
        }
    }
    if !current.isEmpty { rows.append(current) }
    return particleFixed(widowFixed(rows.isEmpty ? [text] : rows, text: text, font: font, effectiveWidth: effectiveWidth), font: font, effectiveWidth: effectiveWidth)
}

/// One laid-out glyph of a wrapped row: its character, its x
/// offset inside the row, and its index among the line's
/// countable (non-whitespace) characters — the same unit the
/// sweep's sung count uses, so a glyph knows when the front has
/// passed it.
private struct RowGlyph {
    var char: String
    var x: CGFloat
    var countableIndex: Int?
}

private struct RowLayout {
    var text: String
    var width: CGFloat
    var glyphs: [RowGlyph]
}

/// wrappedRows plus per-glyph positions: each chosen row
/// is laid out on its own (a single line fragment), so the
/// glyph x positions match exactly the rows the base text
/// renders — for the active line AND for inactive lines,
/// which render the same rows (see lineView), so a line's
/// folding can no longer change when it becomes active.
private func wrappedRowGlyphs(text: String, syllables: [LyricSyllable]?, maxWidth: CGFloat, fontSize: Double, weightName: String, aiBreaks: [Int] = [], maxCharacters: Int? = nil) -> [RowLayout] {
    guard maxWidth > 0, !text.isEmpty else { return [RowLayout(text: text, width: 0, glyphs: [])] }
    let rows = wrappedRows(text: text, syllables: syllables, maxWidth: maxWidth, fontSize: fontSize, weightName: weightName, aiBreaks: aiBreaks, maxCharacters: maxCharacters)
    var result: [RowLayout] = []
    var countable = 0
    for rowText in rows {
        let storage = NSTextStorage(attributedString: mixedLyricAttributed(rowText, fontSize: fontSize, baseWeightName: weightName))
        let manager = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        storage.addLayoutManager(manager)
        manager.addTextContainer(container)
        guard manager.numberOfGlyphs > 0 else {
            result.append(RowLayout(text: rowText, width: 0, glyphs: []))
            continue
        }
        let usedRect = manager.lineFragmentUsedRect(forGlyphAt: 0, effectiveRange: nil)
        var glyphs: [RowGlyph] = []
        var g = 0
        while g < manager.numberOfGlyphs {
            var effective = NSRange()
            let gRange = NSRange(location: g, length: 1)
            let rect = manager.boundingRect(forGlyphRange: gRange, in: container)
            let gCharRange = manager.characterRange(forGlyphRange: gRange, actualGlyphRange: &effective)
            let ch = (rowText as NSString).substring(with: gCharRange)
            let nonWhitespace = ch.filter { !$0.isWhitespace }.count
            glyphs.append(RowGlyph(char: ch, x: rect.minX - usedRect.minX, countableIndex: nonWhitespace > 0 ? countable : nil))
            countable += nonWhitespace
            g += max(effective.length, 1)
            if effective.length == 0 { break }
        }
        result.append(RowLayout(text: rowText, width: usedRect.width, glyphs: glyphs))
    }
    return result.isEmpty ? [RowLayout(text: text, width: 0, glyphs: [])] : result
}

struct SyncedLyricsScroller: View, Equatable {
    var lines: [LyricLine]
    /// Positions (in `lines`) before which the user
    /// has suppressed the interlude dots by hand.
    var hiddenDotsBefore: Set<Int> = []
    var provider: String
    var composer: String? = nil
    /// Part data came from lrc.red: its credit
    /// line shows with a link (the API terms).
    var hasLrcRedParts: Bool = false
    var compact: Bool = false
    var player: PlayerController
    var durationSeconds: Double
    var onSeek: (Double) -> Void
    /// The effective timing offset for this track: its
    /// own saved value when one exists, else the global
    /// Settings offset (resolved by LyricsView).
    var timingOffset: Double = 0
    var focusTopFraction: CGFloat? = nil
    /// The current track's id, for looking up its
    /// hand-written translations.
    var trackId: String = ""
    var animationsPaused: Bool = false
    var shareLyricsRequest: Int = 0
    /// Song identity for the lyric card made by
    /// long-pressing lines (Apple Music style).
    var cardTitle: String = ""
    var cardArtist: String = ""
    var cardArtworkURL: URL? = nil

    static func == (lhs: SyncedLyricsScroller, rhs: SyncedLyricsScroller) -> Bool {
        lhs.provider == rhs.provider
            && lhs.composer == rhs.composer
            && lhs.lines.count == rhs.lines.count
            && lhs.lines.first?.time == rhs.lines.first?.time
            && lhs.lines.last?.time == rhs.lines.last?.time
            && lhs.lines.map(\.aiBreaks) == rhs.lines.map(\.aiBreaks)
            && lhs.lines.map(\.text) == rhs.lines.map(\.text)
            && lhs.hasLrcRedParts == rhs.hasLrcRedParts
            && lhs.lines.map(\.agentId) == rhs.lines.map(\.agentId)
            && lhs.lines.map(\.agentType) == rhs.lines.map(\.agentType)
            && lhs.lines.map(\.isBackground) == rhs.lines.map(\.isBackground)
            && lhs.lines.map(\.backgroundRanges) == rhs.lines.map(\.backgroundRanges)
            && lhs.lines.map(\.endTime) == rhs.lines.map(\.endTime)
            && lhs.lines.map { $0.syllables?.last.map { $0.time + $0.duration } }
                == rhs.lines.map { $0.syllables?.last.map { $0.time + $0.duration } }
            && lhs.hiddenDotsBefore == rhs.hiddenDotsBefore
            && lhs.durationSeconds == rhs.durationSeconds
            && lhs.timingOffset == rhs.timingOffset
            && lhs.trackId == rhs.trackId
            && lhs.animationsPaused == rhs.animationsPaused
            && lhs.shareLyricsRequest == rhs.shareLyricsRequest
            && lhs.cardTitle == rhs.cardTitle
            && lhs.cardArtist == rhs.cardArtist
            && lhs.cardArtworkURL == rhs.cardArtworkURL
            && lhs.player === rhs.player
    }

    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = false
    @AppStorage(AppSettings.showDotsKey) private var showDots: Bool = true
    @AppStorage("showTranslation") private var showTranslation: Bool = false
    @AppStorage("translationScale") private var translationScale: Double = 0.55
    @AppStorage("translationOpacity") private var translationOpacity: Double = 0.75
    @ObservedObject private var translationStore = TranslationStore.shared
    @ObservedObject private var manualTranslations = ManualTranslationStore.shared

    @State private var followPos: Int = 0
    /// The first follow position after the scroller
    /// appears is where the song already is, not a
    /// line change: landing there must not run the
    /// cascade, or entering lyrics mode shows the
    /// lines arriving one after another from below
    ///. The flag is
    /// consumed by that first change; ordinary line
    /// changes afterwards cascade as before.
    @State private var initialFollowPending = true
    /// Every line taking part in an overlap right
    /// now (the requests 2026-12-21): the
    /// earlier line still singing past a later
    /// line's start, and that later line too, so
    /// both keep the full highlight together.
    /// Recomputed on every clock tick and only
    /// stored when it changes, so the list
    /// re-renders at the overlap's start and end,
    /// not twenty times a second. While an
    /// overlap runs the scroll does not move: the
    /// focus stays on the earliest overlapping
    /// line and only travels on once that line's
    /// sung end passes and the overlap clears.
    @State private var overlappingIndices: Set<Int> = []
    /// The scroll cascade (the real app's motion): the scroll
    /// itself still travels smoothly — every item moves
    /// the jump distance on the scroll's own curve. What
    /// the focus line and everything above it do NOT get
    /// is the stagger: they travel with zero delay, as
    /// one rigid block, exactly like a plain animated
    /// scroll (the distinction: スクロールは無効
    /// ではなくアニメーションだけ適用しない). Only the
    /// items below the focus are delayed on a
    /// widening curve (see cascadeRowDelay): each
    /// further row adds more delay than the one
    /// before it, so the gap between neighbouring
    /// rows grows the further down they sit.
    /// The travel is a GeometryEffect driven by one
    /// animated progress value: the render layer applies
    /// the transforms per frame and the rows' content is
    /// never re-rendered mid-flight — the earlier
    /// clock-observed items re-rendered every row on
    /// every tick and stuttered.
    @State private var cascadeProgress: Double = 0
    @State private var cascadeDuration: Double = 0.66
    @State private var cascadeFinishTask: Task<Void, Never>? = nil
    @State private var cascadeActive = false
    @State private var cascadeDelta: CGFloat = 0
    @State private var cascadeTarget: Int = 0
    /// The next line whose scroll travel has
    /// already started ahead of the focus flip.
    /// The flip itself still happens on the usual
    /// anticipation, so appearance and highlight
    /// timing do not move; only the travel starts
    /// early enough for the incoming line to be
    /// on its slot when its singing -- and the
    /// highlight front -- begins, instead of the
    /// front already being partway across while
    /// the line is still travelling up.
    @State private var preScrolledPos: Int? = nil
    /// Dots choreography — the standing rule,
    /// repeated many times : when the
    /// dots come out, the waiting lyrics must NOT
    /// move. So entering the dots never scrolls and
    /// never cascades. Instead a shift runs on the
    /// slot's own 0.85s curve: the dots and everything
    /// above them slide up by the previous item's
    /// advance (the dots land on the focus slot, the
    /// sung line leaves it), while every item below
    /// the dots is offset up by exactly the slot's
    /// growth so far — the growth is cancelled at
    /// every instant, so the waiting lines stay
    /// frozen where they were for the whole window.
    /// Leaving the dots releases the shift on the
    /// same curve, together with one animated scroll
    /// to the next line; the three motions compose
    /// into a single rigid travel. (Earlier designs
    /// — the cascade counting the slot height, a
    /// paired animated scrollTo, and a compensation
    /// held for the whole window — all moved or
    /// overlapped the waiting lines.)
    @State private var dotsShift: CGFloat = 0
    @State private var dotsShiftIndex: Int? = nil
    @State private var dotsShiftAdvance: CGFloat = 0

    /// Leaving the dots, reworked : the
    /// exit used to run three animations at once — the
    /// shift release, an animated scrollTo, and the
    /// dots slot's own time-triggered collapse — and
    /// their slight desync made the sung line above
    /// the dots hop up for an instant as the dots
    /// vanished. Now the scroller
    /// drives the collapse itself through
    /// dotsExitProgress: forward, the shift stays put
    /// while the slot collapses (the next line rises
    /// through the closing slot; the line above never
    /// moves), then ONE instant scroll lands the next
    /// line on the slot in the same frame the shift
    /// clears — the finishCascade pattern. Backward,
    /// the collapse and the shift release animate
    /// together and nothing snaps.
    @State private var dotsExitPos: Int? = nil
    @State private var dotsExitProgress: Double = 0
    @State private var dotsExitTask: Task<Void, Never>? = nil

    private func startDotsExit(pos: Int, scrollTarget: Int?, proxy: ScrollViewProxy, flow: [FlowItem]) {
        dotsExitTask?.cancel()
        dotsExitPos = pos
        dotsExitProgress = 0
        // Forward, the lyric used to arrive late: the
        // flip off the dots was held to the line's
        // exact start (no 0.15s anticipation like an
        // ordinary line change) and the slot then took
        // the full 0.84s scroll curve to close, so the
        // line only settled about 0.88s after it
        // started singing, against about 0.51s for an
        // ordinary change (0.66s travel starting 0.15s
        // early). The dots themselves are already gone
        // by then -- the finale ends 0.08s before the
        // line -- so only the invisible slot's collapse
        // is retimed: the flip now happens as the
        // finale ends (see the clock handler) and the
        // collapse runs 0.58s on the same curve shape,
        // landing the line about 0.50s after its start,
        // in step with an ordinary change. When the
        // dots vanish does not move. Backward exits
        // keep the original 0.84s release.
        let exitDuration = scrollTarget != nil ? 0.58 : 0.84
        withAnimation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: exitDuration)) {
            dotsExitProgress = 1
            introLift = 0
            if scrollTarget == nil {
                dotsShift = 0
            }
        }
        dotsExitTask = Task { @MainActor in
            // Just past the collapse curve, so the
            // instant scroll swap lands as the motion
            // ends instead of after a still pause in
            // which any residual geometry mismatch
            // showed as a separate hop.
            try? await Task.sleep(for: .seconds(exitDuration + 0.04))
            guard !Task.isCancelled, dotsExitPos == pos else { return }
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) {
                if let scrollTarget, flow.indices.contains(scrollTarget) {
                    proxy.scrollTo(flow[scrollTarget].id, anchor: .top)
                    dotsShift = 0
                }
                dotsShiftIndex = nil
                dotsExitPos = nil
                dotsExitProgress = 0
            }
        }
    }

    /// The dots shift's per-row offset: every item
    /// rides by the previous item's advance. Above
    /// and including the dots that lands the dots on
    /// the focus slot; below the dots it cancels the
    /// slot's growth AND takes up the previous line's
    /// extra rows — with a two-row previous line the
    /// waiting lines rise by the extra row instead of
    /// leaving a dead one-row gap under the dots (the
    /// report). For a one-row
    /// previous line the advance equals the slot
    /// height, so the waiting lines stay frozen.
    /// When the song OPENS with the dots there is no
    /// line above them, so the top content margin
    /// (one full slot, meant to frame the previous
    /// line) leaves a hole above the dots. The whole
    /// flow lifts by introLift while the opening dots
    /// hold the focus, so the gap above them is about
    /// the ordinary line spacing. The first version
    /// lifted ONLY the dots item, which stretched the
    /// gap BELOW them by the same amount — more air
    /// under the dots than above (the report,
    ///). The lift now applies to every
    /// item and releases inside the dots-exit
    /// animation as the first line takes over.
    @State private var introLift: CGFloat = 0

    private var introLiftAmount: CGFloat {
        guard let first = items.first, first.lineIndex == nil, !first.isCredits else { return 0 }
        return focusSlotHeight - spacing - 8
    }

    private func dotsOffset(for pos: Int) -> CGFloat {
        guard let idx = dotsShiftIndex, dotsShift != 0 else { return 0 }
        if pos <= idx { return -dotsShift * dotsShiftAdvance }
        return -dotsShift * dotsShiftAdvance
    }
    @State private var interacting: Bool = false
    @State private var settleTask: Task<Void, Never>? = nil
    /// Lyric-card selection: a long press opens
    /// a popup anchored on that line; inside the
    /// popup, taps move the far end of the range
    /// and the chosen lines stay highlighted.
    /// Nil anchor means ordinary lyrics.
    @State private var selectionAnchor: Int? = nil
    @State private var selectionEnd: Int? = nil
    @State private var selectionPopupPresented: Bool = false
    @State private var cardSharePresented: Bool = false
    @State private var cardShareItem: LyricCardShareItem? = nil
    @State private var cardArtwork: UIImage? = nil
    @State private var cardArtworkLoadedURL: URL? = nil
    @State private var trackSharePresented: Bool = false
    @Environment(\.openURL) private var openURL

    private var selectedRange: ClosedRange<Int>? {
        guard let selectionAnchor, let selectionEnd,
              lines.indices.contains(selectionAnchor),
              lines.indices.contains(selectionEnd) else { return nil }
        return min(selectionAnchor, selectionEnd)...max(selectionAnchor, selectionEnd)
    }

    private var selectedTexts: [String] {
        guard let selectedRange else { return [] }
        return selectedRange.compactMap { index in
            let text = lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : text
        }
    }

    private func beginSelection(at lineIndex: Int) {
        settleTask?.cancel()
        interacting = true
        selectionAnchor = lineIndex
        selectionEnd = lineIndex
        selectionPopupPresented = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func extendSelection(to lineIndex: Int) {
        guard let selectionAnchor else { return }
        // Twelve lines is already a tall card;
        // the far end stops there instead of
        // letting the card grow without bound.
        let clamped = min(max(lineIndex, selectionAnchor - 11),
                          selectionAnchor + 11)
        selectionEnd = min(max(clamped, 0), max(lines.count - 1, 0))
        interacting = true
    }

    private func cancelSelection() {
        selectionPopupPresented = false
        selectionAnchor = nil
        selectionEnd = nil
        endInteractionNow()
    }

    /// The selection screen a long press opens:
    /// the jacket and the selection count at the
    /// top, every line as a rounded card with the
    /// chosen range filled, and the share
    /// actions along the bottom. Sharing hands
    /// the chosen lines to the system share
    /// sheet as the rendered card image.
    @ViewBuilder
    private var selectionPopup: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.38)
                .ignoresSafeArea()
                .onTapGesture { cancelSelection() }
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    AsyncImage(url: cardArtworkURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Color.gray.opacity(0.25)
                    }
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(selectedTexts.count)行選択済み")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(.black)
                        Text("\(selectedTexts.joined().count) / 149 文字")
                            .font(.system(size: 17))
                            .foregroundStyle(.gray)
                    }
                    Spacer()
                    Button { cancelSelection() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(width: 52, height: 52)
                            .background(Color.gray.opacity(0.12), in: Circle())
                    }
                    .accessibilityLabel("閉じる")
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 14)
                ScrollViewReader { popupProxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(lines.indices, id: \.self) { index in
                                let text = lines[index].text
                                    .trimmingCharacters(in: .whitespacesAndNewlines)
                                if !text.isEmpty {
                                    let chosen = selectedRange?.contains(index) ?? false
                                    Text(text)
                                        .font(.system(size: 25, weight: .semibold))
                                        .foregroundStyle(chosen ? .white : Color.black.opacity(0.78))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 22)
                                        .padding(.vertical, 18)
                                        .background {
                                            if chosen {
                                                RoundedRectangle(cornerRadius: 20)
                                                    .fill(LinearGradient(
                                                        colors: [Color(uiColor: player.dominantColor),
                                                                 Color.gray.opacity(0.75)],
                                                        startPoint: .leading,
                                                        endPoint: .trailing))
                                            } else {
                                                RoundedRectangle(cornerRadius: 20)
                                                    .fill(Color.white)
                                                    .shadow(color: .black.opacity(0.08),
                                                            radius: 10, y: 3)
                                            }
                                        }
                                        .contentShape(RoundedRectangle(cornerRadius: 20))
                                        .onTapGesture { extendSelection(to: index) }
                                        .id(index)
                                }
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.vertical, 6)
                    }
                    .onAppear {
                        if let selectionAnchor {
                            popupProxy.scrollTo(selectionAnchor, anchor: .center)
                        }
                    }
                }
                VStack(spacing: 0) {
                    Button {
                        shareLyricCard()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 19, weight: .semibold))
                            Text("歌詞カードを共有")
                                .font(.system(size: 19, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color(red: 0.05, green: 0.45, blue: 1.0),
                                    in: RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(selectedTexts.isEmpty)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    Divider()
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                    HStack(alignment: .top, spacing: 34) {
                        circleAction(label: "曲を共有",
                                     symbol: "square.and.arrow.up") {
                            trackSharePresented = true
                        }
                        circleAction(label: "問題を報告",
                                     symbol: "exclamationmark.bubble") {
                            reportProblem()
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
                .background(Color.white)
            }
            .frame(maxWidth: 560, maxHeight: .infinity)
            .background(Color(red: 0.97, green: 0.97, blue: 0.97),
                        in: RoundedRectangle(cornerRadius: 36))
            .clipShape(RoundedRectangle(cornerRadius: 36))
            .padding(.horizontal, 6)
            .padding(.top, 64)
            .padding(.bottom, 6)
            .shadow(color: .black.opacity(0.35), radius: 24, y: 8)
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .task(id: cardArtworkURL) {
            guard let cardArtworkURL,
                  cardArtworkLoadedURL != cardArtworkURL,
                  let (data, _) = try? await URLSession.shared.data(from: cardArtworkURL),
                  let image = UIImage(data: data) else { return }
            cardArtwork = image
            cardArtworkLoadedURL = cardArtworkURL
        }
        .sheet(isPresented: $trackSharePresented) {
            if let track = player.currentTrack {
                if let fileURL = track.localFileURL {
                    LyricCardActivityView(items: [fileURL])
                } else if let url = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                    LyricCardActivityView(items: [url])
                }
            }
        }
    }

    /// Renders the chosen lines as the lyric
    /// card image and opens the system share
    /// sheet with it, so the destinations,
    /// preview header and actions are the
    /// stock ones.
    @MainActor
    private func shareLyricCard() {
        guard !selectedTexts.isEmpty else { return }
        let renderer = ImageRenderer(content:
            LyricCardExportView(texts: selectedTexts, title: cardTitle,
                                artist: cardArtist, artwork: cardArtwork,
                                player: player)
                .frame(width: 540, height: 675))
        renderer.scale = 2
        guard let image = renderer.uiImage else { return }
        cardShareItem = LyricCardShareItem(image: image,
                                           title: cardTitle,
                                           artist: cardArtist,
                                           artwork: cardArtwork)
        cardSharePresented = true
    }

    /// One round action under the share
    /// button, with its name under it.
    @ViewBuilder
    private func circleAction(label: String, symbol: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(.black)
                    .frame(width: 76, height: 76)
                    .background(Color.gray.opacity(0.14), in: Circle())
                Text(label)
                    .font(.system(size: 15))
                    .foregroundStyle(.black)
            }
        }
    }

    /// Opens a prefilled issue for this song;
    /// nothing is sent until it is submitted there.
    private func reportProblem() {
        guard let track = player.currentTrack else { return }
        let version = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        var components = URLComponents()
        components.scheme = "https"
        components.host = "github.com"
        components.path = "/nununununununununununununu/LyricFlow/issues/new"
        components.queryItems = [
            URLQueryItem(name: "title", value: "問題の報告: \(track.title)"),
            URLQueryItem(name: "body", value: """
            曲名: \(track.title)
            アーティスト: \(track.displayArtist)
            アルバム: \(track.displayAlbum)
            videoId: \(track.videoId)
            LyricFlow: v\(version)

            問題の内容:
            """)
        ]
        if let url = components.url {
            openURL(url)
        }
    }

    private var spacing: CGFloat { CGFloat(fontSize) * 0.65 }

    /// One row of the flow: either a lyric line or an interlude-dots
    /// slot inserted where the gap to the next line is 5s or more
    /// (including the intro before the first line).
    private struct FlowItem {
        var id: Int
        var lineIndex: Int?
        var start: Double
        var dotsEnd: Double
        var isCredits: Bool = false
    }

    private var items: [FlowItem] {
        var result: [FlowItem] = []
        var nextId = 0
        if showDots, !hiddenDotsBefore.contains(0),
           let first = lines.first, first.time >= 5 {
            result.append(FlowItem(id: nextId, lineIndex: nil, start: 0, dotsEnd: first.time))
            nextId += 1
        }
        // Address lines by position, never by the
        // stored index field: a provider/header path
        // that left index != position made the tail
        // lines point past the array and crash lyrics
        // mode on that song alone.
        for (position, line) in lines.enumerated() {
            result.append(FlowItem(id: nextId, lineIndex: position, start: line.time, dotsEnd: 0))
            nextId += 1
            if showDots, position + 1 < lines.count, let dotsStart = interludeStart(after: position) {
                let next = lines[position + 1]
                result.append(FlowItem(id: nextId, lineIndex: nil, start: dotsStart, dotsEnd: next.time))
                nextId += 1
            }
        }
        // Credits line: after the last line's sung end, the small
        // "作成：composer" row sits under the last line. It never
        // takes the focus slot and never scrolls (see creditsView
        // and the focus-change handler).
        if let composer, !composer.isEmpty, !lines.isEmpty {
            result.append(FlowItem(id: nextId, lineIndex: nil, start: creditsStart, dotsEnd: 0, isCredits: true))
            nextId += 1
        }
        return result
    }

    /// When the credits line's turn comes: one beat
    /// after the last line's sung part ends. the sequence: while the last line is
    /// being sung the credits stay blurred; when it
    /// ends, a beat passes with nothing changing; then
    /// the highlight hands over to the credits in place
    /// (they never scroll and never take the focus
    /// slot) and the last line recedes.
    private var creditsStart: Double {
        guard !lines.isEmpty else { return 0 }
        return lineEnd(at: lines.count - 1) + 0.5
    }

    /// The item focused at the given playback time: the last item
    /// whose start has passed. During an interlude that is the dots
    /// slot, so no lyric line stays active while the dots light up.
    private func focusPos(for adjusted: Double, in flow: [FlowItem]) -> Int {
        var pos = 0
        for (i, item) in flow.enumerated() {
            if item.start <= adjusted {
                pos = i
            } else {
                break
            }
        }
        return pos
    }

    /// The translation shown under a line: the
    /// hand-written one when there is one (even on a
    /// line the automatic translation would skip,
    /// such as an English-only line), else the
    /// automatic one.
    private func displayedTranslation(for line: LyricLine) -> String? {
        // A line explicitly marked blank (its
        // translation merged into the previous line)
        // shows nothing -- not even the automatic
        // translation.
        if manualTranslations.isBlank(videoId: trackId, lineText: line.text) {
            return nil
        }
        if let manual = manualTranslations.translation(videoId: trackId, lineText: line.text) {
            return manual
        }
        return translationStore.map[line.index]
    }

    /// Whether automatic translation runs for this
    /// song at all: the same kana check as
    /// runTranslation, which skips a song whose
    /// first twenty lines are at least a tenth
    /// kana. When it does not run, no line gets an
    /// automatic translation, so no line reserves a
    /// translation row for one.
    private var autoTranslationRuns: Bool {
        let kana = lines.prefix(20).flatMap { $0.text.unicodeScalars }
            .filter { (0x3040...0x30FF).contains($0.value) }.count
        let total = lines.prefix(20).reduce(0) { $0 + $1.text.count }
        return total == 0 || Double(kana) / Double(total) < 0.1
    }

    /// The reserved height of a line's translation
    /// row, shared by the row layout and the scroll
    /// advance so the two can never disagree. A line
    /// the automatic translation covers reserves one
    /// row even before the translation arrives, so
    /// toggling or loading never shifts the focus; a
    /// hand-written translation reserves as many rows
    /// as its text needs at the translation size.
    private func translationRowHeight(for line: LyricLine, contentWidth: CGFloat) -> CGFloat {
        guard showTranslation else { return 0 }
        // A blank-marked line takes no translation
        // row at all.
        if manualTranslations.isBlank(videoId: trackId, lineText: line.text) {
            return 0
        }
        // One translation row is never shorter than
        // the translation font's own line height: at
        // large translation scales the old
        // size-plus-0.15 formula fell below it and
        // the text outgrew its reserved frame.
        let translationFont = UIFont.systemFont(
            ofSize: CGFloat(fontSize) * CGFloat(translationScale),
            weight: .medium)
        let singleRow = max(CGFloat(fontSize) * CGFloat(translationScale + 0.15),
                            translationFont.lineHeight)
        guard let manual = manualTranslations.translation(videoId: trackId, lineText: line.text) else {
            // Reserve the row only for a line whose
            // automatic translation will actually
            // show. A Japanese song skips automatic
            // translation entirely (the kana check
            // in runTranslation), yet its English
            // lines pass needsTranslationText, so
            // they reserved an empty row under
            // themselves -- the mystery gap under
            // "Boys and girls" in ANTENNA. The same
            // goes for a translation that arrived
            // identical to the line, which is
            // never drawn. Lines that will show a
            // translation keep reserving one row
            // before it arrives, so its arrival
            // still shifts nothing.
            if let arrived = translationStore.map[line.index] {
                return arrived.isEmpty || arrived == line.text ? 0 : singleRow
            }
            return needsTranslationText(line.text) && autoTranslationRuns
                ? singleRow : 0
        }
        guard contentWidth > 0 else { return singleRow }
        // Measure the hand-written text with the
        // actual font instead of estimating character
        // widths: the estimate over-counted rows for
        // Japanese text (1.05em per character against
        // a true 1em advance), reserving empty space
        // the drawing never used.
        var rows = 0
        for paragraph in manual.split(separator: "\n", omittingEmptySubsequences: false) {
            if paragraph.isEmpty {
                rows += 1
                continue
            }
            let measured = (String(paragraph) as NSString).boundingRect(
                with: CGSize(width: contentWidth,
                             height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin],
                attributes: [.font: translationFont],
                context: nil).height
            rows += max(1, Int(ceil(measured / translationFont.lineHeight)))
        }
        rows = min(max(rows, 1), 6)
        return singleRow + CGFloat(rows - 1) * translationFont.lineHeight
    }

    /// One flow item's vertical advance: a line takes
    /// its wrapped row count times the single-row height
    /// plus the inter-line spacing; the dots slot and
    /// the credits take exactly one row.
    private func advance(of item: FlowItem, contentWidth: CGFloat) -> CGFloat {
        if let lineIndex = item.lineIndex, lines.indices.contains(lineIndex) {
            let line = lines[lineIndex]
            let rows = wrappedRows(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: fontWeightName, aiBreaks: line.aiBreaks, maxCharacters: rowCharacterCap(for: line)).count
            let reserved = translationRowHeight(for: line, contentWidth: contentWidth)
            // The drawn row is exactly: the wrapped
            // lyric rows, the 2pt VStack gap, the
            // translation frame at its reserved
            // height, and the bottom spacing padding.
            // The gap used to be counted twice here
            // (the standalone +2 and another +2 folded
            // into the translation height), so every
            // line with a translation row advanced
            // 2pt too far: the cascade carried the
            // focus line 2pt above its fixed slot and
            // the finishing scrollTo snapped it back
            // down -- the jerk with translation on.
            return CGFloat(rows) * (focusSlotHeight - spacing) + spacing + 2 + reserved
        }
        return focusSlotHeight
    }

    /// The signed distance the scroll jumps when the
    /// focus moves: the sum of the advances of the items
    /// passed over.
    private func cascadeAdvance(from old: Int, to new: Int, in flow: [FlowItem], contentWidth: CGFloat) -> CGFloat {
        guard old != new else { return 0 }
        let lo = min(old, new)
        let hi = max(old, new)
        var sum: CGFloat = 0
        for i in lo..<hi {
            sum += advance(of: flow[i], contentWidth: contentWidth)
        }
        return new > old ? sum : -sum
    }

    /// Ends the running cascade (if any) by applying
    /// its scroll instantly: the items have travelled
    /// the full jump distance by then, so the scroll
    /// lands exactly where they already are and their
    /// offsets reset to zero in the same frame. Called
    /// when the travel completes, when a new focus
    /// change supersedes it, and when one grabs
    /// the list mid-flight.
    private func finishCascade(proxy: ScrollViewProxy, flow: [FlowItem]) {
        cascadeFinishTask?.cancel()
        cascadeFinishTask = nil
        guard cascadeActive else { return }
        cascadeActive = false
        if flow.indices.contains(cascadeTarget) {
            proxy.scrollTo(flow[cascadeTarget].id, anchor: .top)
        }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { cascadeProgress = 0 }
        cascadeDelta = 0
    }

    /// Starts the cascade travel from one flow
    /// position to another: the exact advance of
    /// the items passed, driven by one linear
    /// progress value, settling through
    /// finishCascade when the latest row lands.
    private func startCascade(from old: Int, to new: Int,
                              proxy: ScrollViewProxy, flow: [FlowItem],
                              contentWidth: CGFloat) {
        cascadeDelta = cascadeAdvance(from: old, to: new, in: flow, contentWidth: contentWidth)
        cascadeTarget = new
        guard cascadeDelta != 0 else { return }
        cascadeActive = true
        let belowCount = max(min(flow.count - 1 - new, 10), 0)
        cascadeDuration = cascadeTotalDuration(belowCount: belowCount)
        cascadeProgress = 0
        withAnimation(.linear(duration: cascadeDuration)) {
            cascadeProgress = 1
        }
        let target = new
        let total = cascadeDuration
        cascadeFinishTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(total))
            guard !Task.isCancelled, cascadeTarget == target else { return }
            finishCascade(proxy: proxy, flow: flow)
        }
    }

    /// Starts the next line's scroll travel ahead
    /// of its focus flip, when it is an ordinary
    /// line following an ordinary line. The focus
    /// row's travel runs 0.66s on a curve whose
    /// last stretch is a long, soft landing, so
    /// starting half a second before the singing
    /// puts the line effectively on its slot when
    /// the highlight front sets off from the
    /// first character; starting only on the
    /// flip's 0.15s anticipation left the front
    /// already partway across while the line was
    /// still travelling up. The flip, appearance
    /// and highlight timing stay where they were.
    /// Dots, credits, overlaps and a cascade still
    /// in flight keep their existing paths: the
    /// travel is never cut short to start early,
    /// and a short line simply starts as early as
    /// the previous travel allows.
    private func maybePreScroll(adjusted: Double,
                                proxy: ScrollViewProxy, flow: [FlowItem],
                                contentWidth: CGFloat) {
        guard player.isPlaying, !interacting, !animationsPaused,
              !initialFollowPending, !cascadeActive,
              preScrolledPos == nil, dotsShiftIndex == nil,
              dotsExitPos == nil, overlappingIndices.isEmpty,
              flow.indices.contains(followPos) else { return }
        let nextPos = followPos + 1
        guard flow.indices.contains(nextPos),
              let currentIndex = flow[followPos].lineIndex,
              let nextIndex = flow[nextPos].lineIndex,
              lines.indices.contains(currentIndex),
              lines.indices.contains(nextIndex) else { return }
        if let currentEnd = sungEnd(at: currentIndex),
           currentEnd > flow[nextPos].start {
            return
        }
        let singingStart = min(
            flow[nextPos].start,
            lines[nextIndex].syllables?.first?.time ?? flow[nextPos].start)
        guard singingStart > adjusted + 0.15,
              singingStart <= adjusted + 0.5 else { return }
        preScrolledPos = nextPos
        if introLift != 0 {
            withAnimation(scrollAnimation) { introLift = 0 }
        }
        startCascade(from: followPos, to: nextPos,
                     proxy: proxy, flow: flow, contentWidth: contentWidth)
    }

    /// Whether a tap landed on the lyric text itself
    /// (within a small tolerance), as opposed to the
    /// empty space beside a short line, the reserved
    /// translation row, or the spacing below it. Only
    /// a text tap seeks; empty-space taps are left
    /// for the player to wake its controls with.
    private func isLyricTextTap(_ location: CGPoint, line: LyricLine,
                                contentWidth: CGFloat) -> Bool {
        let rows = wrappedRows(text: line.text, syllables: line.syllables,
                               maxWidth: contentWidth, fontSize: fontSize,
                               weightName: fontWeightName, aiBreaks: line.aiBreaks,
                               maxCharacters: rowCharacterCap(for: line))
        let rowHeight = focusSlotHeight - spacing
        guard rowHeight > 0, location.y >= -6,
              location.y < CGFloat(rows.count) * rowHeight + 6 else { return false }
        let rowIndex = min(max(Int(max(location.y, 0) / rowHeight), 0), rows.count - 1)
        let textWidth = mixedLyricAttributed(rows[rowIndex], fontSize: fontSize,
                                             baseWeightName: fontWeightName).size().width
        // The drawn line scales a little with distance
        // (and background-vocal lines sit smaller), so
        // allow a generous edge rather than measuring
        // the exact drawn glyphs.
        let reach = textWidth * 1.06 + 14
        if partAlignment(for: line) == .trailing {
            return location.x >= contentWidth - reach
        }
        return location.x <= reach
    }

    /// One flow row's content: a lyric line, the
    /// credits row, or an interlude-dots slot.
    @ViewBuilder
    private func flowRow(item: FlowItem, pos: Int, contentWidth: CGFloat) -> some View {
        Group {
            if let lineIndex = item.lineIndex, lines.indices.contains(lineIndex) {
                lineView(line: lines[lineIndex], contentWidth: contentWidth)
                    .background {
                        if let selectedRange, selectedRange.contains(lineIndex) {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.white.opacity(0.16))
                                .padding(.horizontal, -10)
                                .padding(.vertical, -6)
                        }
                    }
                    .padding(.bottom, spacing)
                    .contentShape(Rectangle())
                    .simultaneousGesture(SpatialTapGesture(coordinateSpace: .local)
                        .onEnded { value in
                            if selectionAnchor != nil {
                                extendSelection(to: lineIndex)
                            } else if isLyricTextTap(value.location,
                                                      line: lines[lineIndex],
                                                      contentWidth: contentWidth) {
                                endInteractionNow()
                                onSeek(lines[lineIndex].time)
                            }
                            // A tap in the empty space
                            // beside or below the text is
                            // not a seek: it falls to the
                            // player's tap watcher, which
                            // brings the playback controls
                            // out. The whole row used to
                            // seek, so there was nowhere
                            // to tap for the controls
                            // without jumping.
                        })
                    .onLongPressGesture(minimumDuration: 0.45) {
                        beginSelection(at: lineIndex)
                    }
            } else if item.isCredits {
                creditsView(pos: pos)
                    .padding(.top, -spacing * 0.5)
                    .padding(.bottom, spacing)
            } else {
                InterludeDotsView(player: player, clock: player.clock, start: item.start, end: item.dotsEnd, fullHeight: focusSlotHeight - spacing, spacing: spacing, collapseProgress: pos == dotsExitPos ? dotsExitProgress : nil, timingOffset: timingOffset)
            }
        }
        .id(item.id)
    }

    /// The line the focus sits on, if it sits on a line.
    private var focusLineIndex: Int? {
        let flow = items
        guard flow.indices.contains(followPos) else { return nil }
        return flow[followPos].lineIndex
    }

    /// Whether the focus sits on the composer credits.
    private var focusIsCredits: Bool {
        let flow = items
        return flow.indices.contains(followPos) && flow[followPos].isCredits
    }

    /// The reference line for appearance distances: the
    /// last line at or before the focused item. When the
    /// focus is on a line this is that line; when it is on
    /// the interlude dots or the credits it is the line
    /// just before them — so the lines below keep exactly
    /// the distances (and therefore the blur, opacity and
    /// scale) they had while that line was active. This
    /// used to return -1 for non-line focus, which slammed
    /// every line below the dots to maximum blur for the
    /// whole interlude (the report: the dots must
    /// never change the position or blur of the lines
    /// below them).
    private var referenceLineIndex: Int {
        let flow = items
        var ref = -1
        guard flow.indices.contains(followPos) else { return ref }
        for i in 0...followPos {
            if let li = flow[i].lineIndex { ref = li }
        }
        return ref
    }

    /// The fixed depth of the focused line from the top of the
    /// scroll area: exactly one line's height plus the inter-line
    /// spacing, so one previous line shows above it. The focus is
    /// scrolled to the top of the content area and this depth is
    /// applied as the scroll content's top margin, which pins the
    /// ACTIVE line at the same height no matter how many rows the
    /// previous line wraps to. (Scrolling the previous line to the
    /// top instead let a two-row previous line push the active
    /// line down.)
    /// Scroll easing: the speed starts from rest, rises
    /// quickly, then lands long and soft. The first
    /// control point sits on the time axis, so the
    /// opening speed is zero and travel eases in
    /// instead of jumping straight to near its fastest
    /// in the first frame. Used for every follow
    /// scroll and for the settle-back after a manual drag.
    private var scrollAnimation: Animation {
        .timingCurve(0.2, 0.0, 0.2, 1.0, duration: 0.84)
    }

    /// The follow easing, or nil while the player is
    /// being dragged closed: blur/opacity/scale then
    /// hold still instead of animating under the drag.
    private var followAnimation: Animation? {
        animationsPaused ? nil : .easeInOut(duration: 0.3)
    }

    private var focusSlotHeight: CGFloat {
        let weight: UIFont.Weight
        switch fontWeightName {
        case "semibold": weight = .semibold
        case "regular": weight = .semibold // legacy tag: standard == semibold
        default: weight = .medium
        }
        let lineHeight = UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight).lineHeight
        return lineHeight + spacing
    }

    var body: some View {
        let flow = items
        return ZStack(alignment: .bottom) {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let contentWidth = max(geo.size.width - 24, 0)
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(flow.indices, id: \.self) { pos in
                            let item = flow[pos]
                            flowRow(item: item, pos: pos, contentWidth: contentWidth)
                                .modifier(CascadeTravelEffect(progress: cascadeProgress, delta: cascadeActive ? cascadeDelta : 0, distance: pos - cascadeTarget, totalDuration: cascadeDuration))
                                .offset(y: dotsOffset(for: pos))
                                .offset(y: -introLift)
                        }
                    }
                    .padding(.horizontal, 12)
                    // Enough trailing space that even the LAST
                    // line can be scrolled up to the fixed focus
                    // slot: without it the scroll range runs out
                    // near the end of the song and the active line
                    // stops below its pinned position.
                    .padding(.bottom, max(geo.size.height - (focusTopFraction.map { geo.size.height * $0 } ?? focusSlotHeight), 60))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .mask(edgeFadeMask)
                .contentMargins(.top, focusTopFraction.map { geo.size.height * $0 } ?? focusSlotHeight, for: .scrollContent)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { _ in
                            settleTask?.cancel()
                            preScrolledPos = nil
                            finishCascade(proxy: proxy, flow: flow)
                            if dotsExitPos != nil {
                                dotsExitTask?.cancel()
                                dotsExitPos = nil
                                dotsExitProgress = 0
                                dotsShift = 0
                                dotsShiftIndex = nil
                            }
                            interacting = true
                            // Watchdog: if the gesture is
                            // cancelled before it ends (view
                            // churn, a system interruption),
                            // onEnded never fires, no settle
                            // is scheduled and follow stays
                            // suspended forever — the
                            // highlight then never advances
                            // again (the report,
                            //). Rescheduling a
                            // longer settle on every change
                            // guarantees recovery; onEnded
                            // replaces it with the normal
                            // 2.5s settle.
                            scheduleSettle(proxy: proxy, flow: flow, delayNanoseconds: 6_000_000_000)
                        }
                        .onEnded { _ in
                            scheduleSettle(proxy: proxy, flow: flow)
                        }
                )
                .onAppear {
                    overlappingIndices = overlappingLineIndices(
                        at: player.currentTime + timingOffset)
                    let ordinaryPos = focusPos(
                        for: player.currentTime + timingOffset, in: flow)
                    let initialPos = overlapHeldPos(ordinaryPos, in: flow) ?? ordinaryPos
                    // Starting at the very first item:
                    // no change is coming, so do not
                    // leave the flag to swallow the
                    // first real line change's cascade.
                    // (Any other initial position either
                    // changes followPos here or already
                    // did on an early clock tick, and
                    // that change consumes the flag.)
                    if initialPos == 0 {
                        initialFollowPending = false
                    }
                    var tx = Transaction()
                    tx.disablesAnimations = true
                    withTransaction(tx) {
                        followPos = initialPos
                        introLift = followPos == 0 ? introLiftAmount : 0
                        // Empty flow (synced lines stripped to
                        // nothing) crashed here on open.
                        if flow.indices.contains(followPos) {
                            proxy.scrollTo(flow[followPos].id, anchor: .top)
                        }
                    }
                }
                .onChange(of: followPos) { oldValue, newValue in
                    if initialFollowPending {
                        // Landing on the line the song is
                        // already on when lyrics mode
                        // opens: the lyrics are simply
                        // there, in place, with no cascade
                        // of lines arriving from below.
                        initialFollowPending = false
                        preScrolledPos = nil
                        finishCascade(proxy: proxy, flow: flow)
                        if flow.indices.contains(newValue),
                           !flow[newValue].isCredits {
                            var tx = Transaction()
                            tx.disablesAnimations = true
                            withTransaction(tx) {
                                proxy.scrollTo(flow[newValue].id, anchor: .top)
                            }
                        }
                        return
                    }
                    guard !interacting, flow.indices.contains(newValue) else { return }
                    if animationsPaused {
                        // Dragging the player closed: land on
                        // the new line instantly, no cascade
                        // or dots choreography competing with
                        // the offset animation. The follow
                        // itself (which line is current)
                        // keeps tracking the clock.
                        preScrolledPos = nil
                        finishCascade(proxy: proxy, flow: flow)
                        dotsExitTask?.cancel()
                        dotsExitPos = nil
                        dotsExitProgress = 0
                        dotsShift = 0
                        dotsShiftIndex = nil
                        if !flow[newValue].isCredits {
                            proxy.scrollTo(flow[newValue].id, anchor: .top)
                        }
                        return
                    }
                    if newValue == preScrolledPos {
                        // The travel to this line
                        // already started ahead of the
                        // flip (see maybePreScroll):
                        // the flip only brings the
                        // appearance and highlight with
                        // it, and the running cascade
                        // settles on its own schedule.
                        preScrolledPos = nil
                        return
                    }
                    preScrolledPos = nil
                    // A forward move of three or four
                    // items also cascades when no dots
                    // or credits item lies between:
                    // an overlap releasing after
                    // several short lines started, or
                    // a bunched clock tick, used to
                    // fall into the instant-scroll
                    // branch below and the highlight
                    // teleported instead of travelling
                    // Moves crossing a dots slot keep
                    // the dots choreography's own
                    // paths, and larger jumps (a real
                    // seek) still land instantly.
                    let forwardCascade = newValue > oldValue
                        && newValue - oldValue <= 4
                        && flow.indices.contains(oldValue)
                        && !(oldValue...newValue).contains {
                            flow[$0].lineIndex == nil
                        }
                    if abs(newValue - oldValue) <= 2 || forwardCascade {
                        // Settle any cascade still in
                        // flight, then start the new one.
                        // The travel distance is the exact
                        // sum of the advances of the items
                        // passed; one linear progress value
                        // drives every row's travel effect.
                        finishCascade(proxy: proxy, flow: flow)
                        // Dots transitions run on the
                        // shift choreography (see the
                        // declaration): entering never
                        // scrolls and never cascades, so
                        // the waiting lines stay frozen;
                        // leaving releases the shift
                        // with one animated scroll.
                        let oldIsDots = flow.indices.contains(oldValue) && flow[oldValue].lineIndex == nil && !flow[oldValue].isCredits
                        let newIsDots = flow.indices.contains(newValue) && flow[newValue].lineIndex == nil && !flow[newValue].isCredits
                        if newIsDots, newValue > oldValue {
                            if dotsExitPos == newValue {
                                dotsExitTask?.cancel()
                                dotsExitPos = nil
                                dotsExitProgress = 0
                            }
                            dotsShiftIndex = newValue
                            dotsShiftAdvance = cascadeAdvance(from: oldValue, to: newValue, in: flow, contentWidth: contentWidth)
                            dotsShift = 0
                            withAnimation(scrollAnimation) {
                                dotsShift = 1
                                if newValue == 0 { introLift = introLiftAmount }
                            }
                            return
                        }
                        if newValue != 0, introLift != 0, !(oldIsDots && !newIsDots) {
                            withAnimation(scrollAnimation) { introLift = 0 }
                        }
                        if oldIsDots, !newIsDots {
                            startDotsExit(pos: oldValue, scrollTarget: newValue > oldValue ? newValue : nil, proxy: proxy, flow: flow)
                            return
                        }
                        if flow[newValue].isCredits {
                            // The credits are never a
                            // scroll target: the focus
                            // resting on them only drives
                            // their appearance (the last
                            // line recedes, the credits
                            // stay sharp) — no cascade, no
                            // scroll (the rule,
                            //).
                            return
                        }
                        startCascade(from: oldValue, to: newValue,
                                     proxy: proxy, flow: flow,
                                     contentWidth: contentWidth)
                    } else {
                        finishCascade(proxy: proxy, flow: flow)
                        dotsExitTask?.cancel()
                        dotsExitPos = nil
                        dotsExitProgress = 0
                        introLift = newValue == 0 ? introLiftAmount : 0
                        dotsShift = 0
                        dotsShiftIndex = nil
                        proxy.scrollTo(flow[newValue].id, anchor: .top)
                    }
                }
                // Inside the ScrollViewReader, where
                // `proxy` exists: translation row
                // heights changing re-anchors the
                // focus (see reanchorFocus).
                .onChange(of: showTranslation) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                .onChange(of: translationScale) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                .onChange(of: manualTranslations.entries[trackId]) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                // A translation arriving identical to
                // its line drops that line's reserved
                // row; re-anchor so the focus does
                // not drift when it does.
                .onChange(of: translationStore.map) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                // AI line breaks arriving after the
                // lyrics are already on screen
                // re-wrap lines above the focus,
                // changing their heights and
                // displacing the highlighted line
                // from its slot until the next line
                // change snapped it back -- the
                // highlight position jumping
                // mid-line. Re-anchor exactly as
                // for a translation row change. A
                // width change (rotation, split
                // view) re-wraps everything the
                // same way.
                .onChange(of: lines.map(\.aiBreaks)) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                .onChange(of: contentWidth) { _, _ in
                    reanchorFocus(proxy: proxy, flow: flow)
                }
                // Inside the ScrollViewReader, where
                // `proxy` exists: the next line's
                // travel starts ahead of its focus
                // flip (see maybePreScroll). The
                // follow itself stays on the clock
                // handler below.
                .onReceive(player.clock.$currentTime) { t in
                    maybePreScroll(adjusted: t + timingOffset,
                                   proxy: proxy, flow: flow,
                                   contentWidth: contentWidth)
                }
            }
            .onReceive(player.clock.$currentTime) { t in
                // The follow runs 0.15s AHEAD of the clock:
                // the flip lands just before each line
                // begins (the slight anticipatory feint
                // one described — kept really
                // small), while the scroll travel itself
                // started earlier still (see
                // maybePreScroll). The sweep itself runs
                // on the true clock inside
                // ActiveSweepLine, so nothing highlights
                // early; the line is in place and lit
                // the moment its singing starts.
                let overlap = overlappingLineIndices(at: t + timingOffset)
                if overlap != overlappingIndices {
                    overlappingIndices = overlap
                }
                let f = focusPos(for: t + timingOffset + 0.15, in: flow)
                if f > followPos && !interacting,
                   let held = overlapHeldPos(f, in: flow), held < f {
                    // Overlapping lines: no scroll
                    // while the earlier line is still
                    // singing past the later one's
                    // start. The focus stays where it
                    // is (or lands on the earliest
                    // overlapping line when a seek
                    // jumped into the overlap), both
                    // lines highlight together below
                    // the slot, and the ordinary
                    // cascade only runs on the tick
                    // the overlap clears -- the
                    // earlier line's sung end -- with
                    // the usual travel curve, so the
                    // release does not jerk.
                    if held > followPos {
                        followPos = held
                    }
                } else if f != followPos && !interacting {
                    // Exception: never leave a dots slot
                    // while the dots are still vanishing.
                    // The finale ends 0.08s before the
                    // next line (finaleDelay), so the flip
                    // off the dots is held only until
                    // then, not to the line's exact start:
                    // the dots are already gone, and the
                    // slot's collapse -- the lyric's ride
                    // up to the focus slot -- starts that
                    // beat earlier instead of leaving the
                    // line a full slot below where it
                    // sings. Entering the dots still waits
                    // for the gap's true start.
                    let onDots = flow.indices.contains(followPos)
                        && flow[followPos].lineIndex == nil
                        && !flow[followPos].isCredits
                    let intoDots = flow.indices.contains(f)
                        && flow[f].lineIndex == nil
                        && !flow[f].isCredits
                    let holdUntil = onDots ? flow[f].start - 0.08 : flow[f].start
                    if (onDots || intoDots) && f > followPos && t + timingOffset < holdUntil {
                        // Stay on the dots until the
                        // finale has finished vanishing.
                    } else {
                        followPos = f
                    }
                }
            }
            if showProvider || hasLrcRedParts {
                // The provider credit follows its
                // setting; the lrc.red credit shows
                // whenever its part data is on
                // screen, with a link, per the API
                // terms.
                HStack(spacing: 6) {
                    if showProvider {
                        Text("Lyrics: \(provider)")
                    }
                    if hasLrcRedParts {
                        Text("パート情報:")
                        Link("lrc.red", destination: URL(string: "https://lrc.red")!)
                            .foregroundStyle(.white.opacity(0.75))
                            .underline()
                    }
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.top, compact ? 6 : 0)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: compact ? .leading : .center)
                .padding(.horizontal, compact ? 12 : 0)
            }
            }
        }
        }
        .overlay {
            if selectionPopupPresented {
                selectionPopup
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectionPopupPresented)
        .onChange(of: shareLyricsRequest) { _, _ in
            // 歌詞を共有 from the player menu: the
            // selection popup opens on the line
            // being sung (or the nearest sung line
            // with text around an interlude).
            let reference = max(referenceLineIndex, 0)
            let candidates = Array(reference..<lines.count) + Array((0..<reference).reversed())
            if let index = candidates.first(where: {
                !lines[$0].text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }) {
                beginSelection(at: index)
            }
        }
        .sheet(isPresented: $cardSharePresented) {
            if let cardShareItem {
                LyricCardActivityView(items: [cardShareItem])
            }
        }
    }

    private var edgeFadeMask: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .black, location: 0.07),
                .init(color: .black, location: 0.78),
                .init(color: .clear, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// When the interlude after the given line begins, or nil if
    /// there is none. With syllable timing the singing end is
    /// known exactly: an interlude is the SILENCE after it, and
    /// needs a full 5s. Without syllables the line's end is
    /// unknown, so only a very long start-to-start gap (8s+) is
    /// treated as an interlude, starting halfway through it.
    private func interludeStart(after index: Int) -> Double? {
        guard index >= 0, index + 1 < lines.count else { return nil }
        // Suppressed by hand for the next line: no
        // dots slot is generated, and the line before
        // simply stays up (its sweep runs to the next
        // line's start through lineEnd) until the
        // next line takes over.
        guard !hiddenDotsBefore.contains(index + 1) else { return nil }
        let line = lines[index]
        let next = lines[index + 1]
        // A hand-set end is the sung end for this
        // judgement too: the silence after it is what
        // counts, syllable timing or not.
        if let endTime = line.endTime {
            return next.time - endTime >= 5 ? endTime : nil
        }
        if let syllables = line.syllables, let last = syllables.last {
            let sungEnd = last.time + last.duration
            return next.time - sungEnd >= 5 ? sungEnd : nil
        }
        let span = next.time - line.time
        return span >= 8 ? line.time + span * 0.5 : nil
    }

    /// The end the provider or the editor actually
    /// measured for a line: a hand-set end, else
    /// the syllable timing's sung end. Nil when
    /// neither exists -- the end is then unknown
    /// and derived from the next line instead, so
    /// such a line can never be known to overlap.
    private func sungEnd(at index: Int) -> Double? {
        guard lines.indices.contains(index) else { return nil }
        if let endTime = lines[index].endTime { return endTime }
        if let syllables = lines[index].syllables, let last = syllables.last {
            return last.time + last.duration
        }
        return nil
    }

    /// Every line taking part in an overlap at
    /// this moment: an earlier line whose
    /// measured sung end runs past a later line's
    /// start while both are singing, and that
    /// later line itself. Starts are judged with
    /// the same 0.15s anticipation the focus flip
    /// uses, so both lines light together where
    /// the later one would have taken the focus.
    /// A later line whose own measured end has
    /// already passed drops back out even while
    /// the earlier line sings on; a later line
    /// with no measured end counts only while it
    /// is the latest line started, since past
    /// that its end is derived from the next
    /// line's start. Each line drops out the
    /// tick its sung end passes.
    private func overlappingLineIndices(at adjusted: Double) -> Set<Int> {
        let latestStarted = lines.indices.last {
            lines[$0].time <= adjusted + 0.15
        }
        var result: Set<Int> = []
        for index in lines.indices {
            guard let end = sungEnd(at: index),
                  lines[index].time <= adjusted + 0.15,
                  end > adjusted else { continue }
            for later in lines.indices where later > index
                && lines[later].time < end
                && lines[later].time <= adjusted + 0.15 {
                let laterStillSinging = sungEnd(at: later)
                    .map { $0 > adjusted } ?? (later == latestStarted)
                guard laterStillSinging else { continue }
                result.insert(index)
                result.insert(later)
            }
        }
        return result
    }

    /// Where the scroll focus rests while an
    /// overlap runs, given where it would
    /// ordinarily go: the earliest overlapping
    /// line's position, never ahead of the
    /// ordinary focus and never behind where the
    /// focus already sits -- so opening or
    /// seeking into an overlap lands on the
    /// earlier line, playback holds still for
    /// the whole overlap, and a focus already
    /// past the earliest line (opened mid-overlap
    /// before this rule, or seeked there by hand)
    /// simply stays put instead of scrolling
    /// back. Nil when no overlap holds the
    /// focus back.
    private func overlapHeldPos(_ ordinary: Int, in flow: [FlowItem]) -> Int? {
        guard let earliest = overlappingIndices.min(),
              let earliestPos = flow.firstIndex(where: { $0.lineIndex == earliest }),
              earliestPos < ordinary else { return nil }
        return min(max(earliestPos, followPos), ordinary)
    }

    private func lineEnd(at index: Int) -> Double {
        guard lines.indices.contains(index) else { return durationSeconds }
        // Overlapping lines: the measured sung end
        // runs past the next line's start, and the
        // sweep runs to that end alongside the next
        // line's own sweep instead of being cut off
        // where the next line begins. No dots can
        // follow such a line (the gap after its end
        // is not silence), so this never fights the
        // dots derivation below.
        if let end = sungEnd(at: index),
           index + 1 < lines.count,
           end > lines[index + 1].time {
            return end
        }
        // If an interlude follows this line, its sweep completes
        // exactly when the dots take over.
        if let dotsStart = interludeStart(after: index) {
            return dotsStart
        }
        // A hand-set end ends the sweep there even
        // when no dots follow (or they are hidden):
        // the line stays up, fully swept, until the
        // next line takes over.
        if let endTime = lines[index].endTime {
            return endTime
        }
        if index + 1 < lines.count {
            return lines[index + 1].time
        }
        // Last line: with syllable timing its sweep completes at
        // the sung end (the credits line takes over from there),
        // not stretched across the whole outro.
        if let syllables = lines[index].syllables, let lastSyllable = syllables.last {
            return lastSyllable.time + lastSyllable.duration
        }
        if durationSeconds > 0 { return durationSeconds }
        return lines[index].time + 5
    }

    // MARK: - Manual scrolling

    /// Puts the focus item back on its fixed slot
    /// after the translation rows change height
    /// (translation toggled, its size changed, a
    /// hand-written translation edited): every line
    /// above the focus grows or shrinks, so with the
    /// scroll offset untouched the focus line is
    /// displaced from its slot until the next line
    /// change corrects it with a jerk. Runs on the
    /// next runloop turn, once the new heights are
    /// laid out, with animations disabled so the
    /// correction itself does not travel. The
    /// credits are never a scroll target, so a
    /// credits focus anchors on the last line
    /// instead, which keeps the credits where they
    /// were relative to it.
    private func reanchorFocus(proxy: ScrollViewProxy, flow: [FlowItem]) {
        guard !interacting, !cascadeActive,
              flow.indices.contains(followPos) else { return }
        // A dots or credits focus is not itself the
        // scroll anchor (entering the dots never
        // scrolls; the credits never scroll), so
        // anchor on the line before them, which is
        // where the scroll already rests. A line
        // already travelled to ahead of its flip
        // is where the scroll rests instead.
        var target = preScrolledPos ?? followPos
        if !flow.indices.contains(target) { target = followPos }
        while target > 0, flow[target].lineIndex == nil {
            target -= 1
        }
        let targetId = flow[target].id
        DispatchQueue.main.async {
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) {
                proxy.scrollTo(targetId, anchor: .top)
            }
        }
    }

    private func scheduleSettle(proxy: ScrollViewProxy, flow: [FlowItem], delayNanoseconds: UInt64 = 2_500_000_000) {
        // While lines are being picked for a card
        // the follow stays held, however the list
        // was scrolled to reach them.
        guard selectionAnchor == nil else { return }
        settleTask?.cancel()
        settleTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            if Task.isCancelled { return }
            interacting = false
            // Settling back during an overlap
            // returns to the held line, not the
            // later one: the no-scroll rule covers
            // the settle too, and the release
            // cascade runs when the overlap clears.
            overlappingIndices = overlappingLineIndices(
                at: player.currentTime + timingOffset)
            let ordinaryPos = focusPos(
                for: player.currentTime + timingOffset, in: items)
            followPos = overlapHeldPos(ordinaryPos, in: items) ?? ordinaryPos
            if flow.indices.contains(followPos) {
                withAnimation(scrollAnimation) {
                    proxy.scrollTo(flow[followPos].id, anchor: .top)
                }
            }
        }
    }

    private func endInteractionNow() {
        settleTask?.cancel()
        interacting = false
    }

    // MARK: - Lines

    @ViewBuilder
    /// The end-of-lyrics credits row: smaller than a lyric line,
    /// plain emphasis only (no karaoke sweep front) — it just
    /// takes the focus appearance while the outro plays out.
    private func creditsView(pos: Int) -> some View {
        // The credits lose their blur as soon as the
        // LAST lyric line takes the focus, and their
        // size never changes when the highlight reaches
        // them — only the brightness does (the
        // instruction). They are never
        // scrolled to (the focus-change handler skips
        // them as a target).
        let isCurrent = followPos >= pos
        let sharp = followPos >= pos - 1
        let distance = isCurrent ? 0 : (pos - followPos)
        // While one is scrolling by hand (and
        // during the settle window after), the blur comes
        // off entirely so the lines they're browsing stay
        // readable — the request.
        let blurRadius: CGFloat = (sharp || interacting) ? 0 : min(1.5 + CGFloat(distance - 1) * 0.5, 3.0)
        let baseOpacity: Double = isCurrent ? 1.0 : max(0.37 - Double(distance - 1) * 0.03, 0.2)
        return Text("作成: \(composer ?? "")")
            .font(.system(size: CGFloat(fontSize) * 0.7, weight: AppSettings.fontWeight(for: fontWeightName)))
            .foregroundStyle(Color.white)
            .opacity(baseOpacity)
            .blur(radius: blurRadius)
            .animation(followAnimation, value: followPos)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Left or right only, never centre: the
    /// first singer sits left, the second right,
    /// a third or later singer takes the next
    /// side in turn, and a group or other part
    /// (the chorus) sits opposite the singer
    /// before it, a run from the same group part
    /// staying on that side. A line with no part
    /// data keeps the ordinary left side. The
    /// sides are worked out over the whole song
    /// in `partSides` (Models.swift), shared with
    /// the Mac panel.
    private func partAlignment(for line: LyricLine) -> HorizontalAlignment {
        let sides = lines.partSides
        guard lines.indices.contains(line.index),
              lines[line.index].index == line.index else {
            return .leading
        }
        return sides[line.index] == .trailing ? .trailing : .leading
    }

    /// Japanese-only lyric lines fold at nine
    /// characters a row, part-split or not. A line
    /// containing Latin letters folds by the available
    /// width instead, so a mixed line can fill the row
    /// past nine characters. The cap goes through the
    /// ordinary wrapping, so its phrase, orphan and
    /// particle rules still choose the breaks.
    private func rowCharacterCap(for line: LyricLine) -> Int? {
        let hasLatinLetter = line.text.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x41...0x5A, 0x61...0x7A, 0xC0...0x24F,
                 0xFF21...0xFF3A, 0xFF41...0xFF5A:
                return true
            default:
                return false
            }
        }
        return hasLatinLetter ? nil : 9
    }

    private func lineView(line: LyricLine, contentWidth: CGFloat) -> some View {
        // The BASE weight goes down from here; Latin
        // runs are bumped per-run inside the renderers
        // and measurement, never the whole line.
        let weightName = fontWeightName
        // "Current" is the FOCUS line only. It used to
        // also include any line inside its singing
        // window (a clock-based check), but this body
        // re-evaluates only when the focus changes: at
        // the flip the outgoing line's window still had
        // the anticipation span (0.15s) to run, so the
        // flag latched true and nothing re-evaluated it
        // when the window ended — the finished line kept
        // its full highlight, unblurred and undimmed,
        // for the whole next line (the report,
        //). The focus already flips with the
        // same anticipation the singing window uses, so
        // the incoming line is still current — and
        // highlighting — while it rises into the slot,
        // and the outgoing line's sweep now fades as the
        // focus leaves it.
        let adjustedNow = player.currentTime + timingOffset
        let isCurrent = line.index == focusLineIndex
            || overlappingIndices.contains(line.index)
        // When the credits take over after the last
        // line, only the last line's highlight goes
        // away: it does not shrink, blur or dim (the
        // instruction, reversing
        // the recede added in v2.67). The line before
        // interlude dots still recedes as before.
        // Appearance distances count from the
        // latest line taking part in an overlap,
        // not the held focus: the lines below the
        // pair keep exactly the blur and dimming
        // they would have had if the focus had
        // travelled to the later line as before.
        let appearanceReference = max(
            referenceLineIndex, overlappingIndices.max() ?? referenceLineIndex)
        var rawDistance = abs(line.index - appearanceReference)
        if focusLineIndex == nil, line.index == referenceLineIndex {
            // The line just before the dots/credits: it has
            // finished, so it takes the passed-line distance
            // instead of staying at active distance 0.
            rawDistance = max(rawDistance, 1)
        }
        let distance = isCurrent ? 0 : rawDistance
        // Lines whose highlight has finished recede
        // one step further than upcoming lines at the
        // same distance: they used to keep nearly the
        // presence of a line about to be sung, which
        // read as the finished line still being lit
        let alreadySung = !isCurrent && (line.index < appearanceReference
            || (focusLineIndex == nil && line.index == appearanceReference))
        let appearanceDistance = distance + (alreadySung ? 1 : 0)
        // While one is scrolling by hand (and
        // during the settle window after), the blur comes
        // off entirely so the lines they're browsing stay
        // readable — the request.
        let creditsHandover = focusIsCredits && line.index == referenceLineIndex
        let lit = isCurrent || creditsHandover
        let blurRadius: CGFloat = (lit || interacting) ? 0 : min(1.5 + CGFloat(appearanceDistance - 1) * 0.5, 3.0)
        // On the credits handover only the highlight
        // clears: the last line keeps its size and
        // sharpness (lit above) but its brightness
        // drops to the passed-line level, so it no
        // longer reads as highlighted once the
        // credits take over.
        // Part alignment (lrc.red): left or right
        // only, never centre -- first singer left,
        // second right, further singers in turn,
        // the chorus opposite the singer before
        // it. A whole background-vocal line sits
        // smaller and fainter; the shrink is a scale, so
        // the row height and every scroll advance
        // measured from it stay exactly as before.
        let alignment = partAlignment(for: line)
        let frameAlignment: Alignment = alignment == .trailing ? .trailing : .leading
        let scaleAnchor: UnitPoint = alignment == .trailing ? .trailing : .leading
        let baseOpacity: Double = (isCurrent ? 1.0 : max(0.37 - Double(appearanceDistance - 1) * 0.03, 0.2))
            * (line.isBackground ? 0.72 : 1.0)
        let scale: CGFloat = (lit ? 1.05 : max(1.0 - CGFloat(appearanceDistance) * 0.015, 0.95))
            * (line.isBackground ? 0.85 : 1.0)
        // The highlight FADES out instead of snapping
        // off: the
        // sweep view and the plain view are stacked and
        // crossfaded. The sweep stays mounted for the
        // current line AND the line just sung (the one
        // before the focus, or the reference line while
        // the dots hold the focus), so when the focus
        // moves on, that line's white sweep eases to 0
        // over the plain rows fading in beneath it,
        // instead of the branch swap that used to cut
        // the white off in one frame.
        let previousIndex: Int = focusLineIndex.map { $0 - 1 } ?? referenceLineIndex
        // The sweep also pre-mounts shortly before the
        // line starts, so it is already running when the
        // singing begins wherever the line still is in
        // its travel — one would rather have the
        // highlight start during the scroll than late
        let preMount = adjustedNow >= line.time - 0.5 && adjustedNow < lineEnd(at: line.index) + 1.0
        let showSweep = isCurrent || line.index == previousIndex || preMount
        let rows = wrappedRows(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: weightName, aiBreaks: line.aiBreaks, maxCharacters: rowCharacterCap(for: line))
        let rowBgRanges = rowBackgroundRanges(line: line, rows: rows)
        let base = ZStack(alignment: Alignment(horizontal: alignment, vertical: .top)) {
            // Inactive lines render through the SAME
            // phrase-aware rows as the active line, so
            // a line's folding never changes when it
            // becomes active (the sudden re-wrap while
            // scrolling came from SwiftUI's own
            // wrapping disagreeing with the sweep's
            // TextKit rows).
            VStack(alignment: alignment, spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                    weightedLyricText(row, size: CGFloat(fontSize), baseWeightName: weightName,
                                      backgroundRanges: rowBgRanges[rowIndex])
                        .foregroundStyle(Color.white)
                        // Same one-row treatment as the
                        // sweep layer: without it SwiftUI
                        // re-wrapped a row that only just
                        // fits, so the folding changed
                        // when the highlight arrived
                        // (breakfast: three rows before,
                        // two while lit).
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }
            }
            .opacity(isCurrent ? 0 : 1)
            if showSweep {
                ActiveSweepLine(player: player, line: line, end: lineEnd(at: line.index), contentWidth: contentWidth, fontSize: fontSize, fontWeightName: weightName, timingOffset: timingOffset, alignment: alignment, isCurrent: isCurrent, maxCharacters: rowCharacterCap(for: line))
                    .opacity(isCurrent ? 1 : 0)
                    // The crossfade animation applies to
                    // the SWEEP layer only. It used to
                    // cover the whole stack, so the plain
                    // layer — solid white text — faded out
                    // over the same interval while the row
                    // itself was undimming to full
                    // opacity: for the first instants of
                    // every line change the ENTIRE line
                    // rendered solid white, reading as a
                    // full-line highlight flash when the
                    // line reached the focus slot (the
                    // report). The
                    // plain layer now cuts instantly; the
                    // sweep still fades, which keeps the
                    // outgoing line's highlight fade-out
                    // from v1.40 intact.
                    // Asymmetric on purpose: the fade
                    // exists for the OUTGOING line
                    // (its highlight eases off), but
                    // the INCOMING line must be solid
                    // from the first frame. With the
                    // same easeInOut both ways, a
                    // short line's sweep front raced
                    // ahead while its layer was still
                    // fading in, so the highlight
                    // itself read as a fade-in (the
                    // report — only
                    // some lines: the short, fast
                    // ones where the front outruns
                    // the 0.45s fade).
                    .animation(animationsPaused ? nil : (isCurrent ? .linear(duration: 0.01) : .easeInOut(duration: cascadeActive ? 0.15 : 0.45)), value: isCurrent)
            }
        }
        .font(.system(size: CGFloat(fontSize), weight: AppSettings.fontWeight(for: weightName)))
        .opacity(baseOpacity)
        .blur(radius: blurRadius)
        .scaleEffect(scale, anchor: scaleAnchor)
        .animation(followAnimation, value: followPos)
        // Becoming (or stopping being) current
        // through an overlap does not move the
        // focus, so the undim/unblur needs its
        // own trigger or it would snap.
        .animation(followAnimation, value: isCurrent)
        .frame(maxWidth: .infinity, alignment: frameAlignment)
        // Always reserve the translation row height so
        // toggling translation does not shift the focus.
        // A hand-written translation wins over the
        // automatic one and shows even on lines the
        // automatic translation skips.
        let manual = manualTranslations.translation(videoId: trackId, lineText: line.text)
        let translated = displayedTranslation(for: line)
        return AnyView(VStack(alignment: alignment, spacing: 2) {
            base
            Text(translated ?? " ")
                .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
                .font(.system(size: CGFloat(fontSize) * CGFloat(translationScale), weight: .medium))
                .foregroundStyle(Color.white.opacity(translationOpacity))
                .opacity(showTranslation && translated != nil && (manual != nil || translated != line.text) ? baseOpacity : 0)
                .blur(radius: blurRadius)
                // The faint highlight on the current
                // line's translation brightens and
                // dims on exactly the lyric line's
                // timing: same animation, same
                // trigger as the base line above.
                .animation(followAnimation, value: followPos)
                .animation(followAnimation, value: isCurrent)
                .frame(maxWidth: .infinity,
                       alignment: alignment == .trailing ? .trailing : .leading)
                .frame(height: translationRowHeight(for: line, contentWidth: contentWidth),
                       alignment: Alignment(horizontal: alignment, vertical: .top))
        })
    }
}

/// One row's travel during a cascade, as a geometry
/// effect: SwiftUI interpolates `progress` in the
/// render layer and calls effectValue per frame, so
/// the row's content (text, blur, the karaoke sweep)
/// is rendered once and only transformed — never
/// re-rendered mid-flight. The offset runs the full
/// jump distance on the scroll's timing curve,
/// delayed by distance below the focus (see
/// cascadeRowDelay; the focus line and everything
/// above it get zero delay and travel as one rigid
/// block — a plain animated scroll with no stagger
/// applied).
private struct CascadeTravelEffect: GeometryEffect {
    var progress: Double
    var delta: CGFloat
    var distance: Int
    var totalDuration: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        guard delta != 0, totalDuration > 0 else {
            return ProjectionTransform(CGAffineTransform.identity)
        }
        let elapsed = progress * totalDuration
        // Below the focus, each row starts a little
        // later the further down it sits — but then
        // travels FASTER than the focus row, so every
        // row still completes its full travel quickly.
        // Two earlier models failed the eye:
        // stretching each row's duration (start
        // together, move slower the lower the row)
        // made the lower rows' travel read as smaller
        // in amplitude; a delayed start at the SAME
        // speed left the lower rows still travelling
        // when the next line change cut them off, so
        // they read as not moving a full line at all.
        // The delay follows a widening curve (see
        // cascadeRowDelay), travel is 0.66s shrinking
        // by 0.024s per row (floor 0.36s), both capped
        // at ten rows down; the focus and everything
        // above it travel the plain 0.66s at once.
        // The curve's per-row step widens with
        // distance -- about 0.06s between the focus
        // and the row below it, about 0.08s between
        // the fifth and sixth rows down, about 0.10s
        // between the ninth and tenth -- so the lower
        // rows never bunch up and start together.
        let steps = Double(min(max(distance, 0), 10))
        let delay = distance > 0 ? cascadeRowDelay(steps) : 0
        let localDuration = distance > 0 ? cascadeRowTravel(steps) : 0.66
        let x = (elapsed - delay) / localDuration
        let travelled: Double
        if x <= 0 { travelled = 0 }
        else if x >= 1 { travelled = 1 }
        else { travelled = cascadeCurve(x) }
        return ProjectionTransform(CGAffineTransform(translationX: 0, y: -delta * CGFloat(travelled)))
    }
}

/// How long a row below the focus waits before it
/// starts travelling, by its distance in rows. The
/// delay grows on a widening curve -- 0.055 * n +
/// 0.0025 * n * n -- so each further row adds more
/// delay than the one before it: about 0.06s one
/// row down, 0.12s two rows down, 0.34s five rows
/// down and 0.80s ten rows down, with the step
/// between neighbouring rows growing from about
/// 0.06s near the focus to about 0.10s at the
/// bottom instead of shrinking until the lowest
/// rows start together.
private func cascadeRowDelay(_ steps: Double) -> Double {
    0.055 * steps + 0.0025 * steps * steps
}

/// How long a row below the focus takes to travel:
/// 0.66s shrinking by 0.024s per row of distance,
/// floored at 0.36s, so a delayed row still
/// completes its full travel quickly.
private func cascadeRowTravel(_ steps: Double) -> Double {
    max(0.66 - steps * 0.024, 0.36)
}

/// The whole cascade's duration: the latest finish
/// among the focus row and the rows below it, so
/// no row is cut off mid-travel when the cascade
/// settles. It is taken over every row in range,
/// so the widening delay's late finish at the
/// bottom rows is covered.
private func cascadeTotalDuration(belowCount: Int) -> Double {
    guard belowCount > 0 else { return 0.66 }
    return (1...belowCount)
        .map { cascadeRowDelay(Double($0)) + cascadeRowTravel(Double($0)) }
        .max() ?? 0.66
}

/// The scroll's timing curve (0.2, 0.0, 0.2, 1.0) as
/// a function: given the time fraction x, returns the
/// progress fraction y of the cubic bezier through
/// (0, 0), (0.2, 0.0), (0.2, 1.0), (1, 1), solved by
/// bisection on the bezier's x(t). The first control
/// point on the time axis makes the opening speed
/// zero: each row eases in from rest when its turn
/// comes instead of starting at near its fastest
/// speed in a single frame, and the long soft
/// landing at the end is unchanged.
private func cascadeCurve(_ x: Double) -> Double {
    func bx(_ t: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * 0.2 + 3 * u * t * t * 0.2 + t * t * t
    }
    func by(_ t: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * 1.0 + t * t * t
    }
    var lo = 0.0
    var hi = 1.0
    for _ in 0..<24 {
        let mid = (lo + hi) / 2
        if bx(mid) < x { lo = mid } else { hi = mid }
    }
    return by((lo + hi) / 2)
}

private struct ActiveSweepLine: View {
    @ObservedObject var player: PlayerController
    var line: LyricLine
    var end: Double
    var contentWidth: CGFloat
    var fontSize: Double
    var fontWeightName: String
    var timingOffset: Double = 0
    /// Which side this line's singer sits on; the
    /// sweep itself still travels left to right
    /// in reading order on every side.
    var alignment: HorizontalAlignment = .leading
    /// Whether this line is the focused one. The sweep
    /// pre-mounts before the line starts, so mounting
    /// alone does not say when the line became visible.
    var isCurrent: Bool = false
    /// The row cap when one applies, so
    /// the sweep folds exactly where the plain rows do.
    var maxCharacters: Int? = nil

    @State private var mountedAt: Double = 0
    /// Sung count the highlight had already passed when
    /// this line became visible. Scroll travel can keep
    /// the line out of the focus slot while its first
    /// characters are sung; those glyphs are already
    /// behind the front when the line arrives, so the
    /// lift slope is drawn shifted ahead for them
    /// (see drawGlyphs) instead of only partway up it.
    @State private var liftedThrough: Double = 0
    @State private var mountedLine: Int = -1
    /// Free-running sweep clock anchor: the playback
    /// position and the wall time it was read at.
    /// Between anchors the sweep's time is the anchor
    /// position plus elapsed wall time, so it advances
    /// evenly at display rate (see displayAdjusted).
    @State private var anchorPlayback: Double? = nil
    @State private var anchorWall: Date? = nil
    @Environment(\.scenePhase) private var scenePhase

    private var uiFont: UIFont {
        let weight: UIFont.Weight
        switch fontWeightName {
        case "semibold": weight = .semibold
        case "regular": weight = .semibold // legacy tag: standard == semibold
        case "bold": weight = .bold
        case "heavy": weight = .heavy
        default: weight = .medium
        }
        return UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight)
    }

    private var fontWeight: Font.Weight {
        switch fontWeightName {
        case "semibold": return .semibold
        case "regular": return .semibold // legacy tag: standard == semibold
        case "bold": return .bold
        case "heavy": return .heavy
        default: return .medium
        }
    }

    var body: some View {
        // Everything that does not depend on the clock is
        // computed ONCE per line, outside the frame loop: the
        // TextKit glyph layout and the sweep anchors. The
        // glyph layers are drawn in a single Canvas — one
        // view, immediate-mode drawing — instead of dozens of
        // one-character Text views re-laid-out every frame.
        // That per-frame view churn dropped frames
        // irregularly, and the rising glyphs, whose whole
        // travel is only 2pt, showed every dropped frame as a
        // visible stutter. The lift is back (v17.90); since
        // v17.97 it is an offset transform on glyphs at
        // fixed measured positions under the same row mask
        // -- no Canvas, and no per-frame Text re-layout
        // (see sweepRow).
        let rowLayouts = wrappedRowGlyphs(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: fontWeightName, aiBreaks: line.aiBreaks, maxCharacters: maxCharacters)
        let anchors = sweepAnchors()
        // Placed glyphs (Latin/background membership, top
        // padding) are also settled once here. They used
        // to be rebuilt inside the frame loop, twice per
        // frame (dim and bright layers), segmenting the
        // row text and scanning the background ranges
        // every time; with dozens of one-character Text
        // views to diff on top of that, frames dropped
        // irregularly and the 2.3pt float showed every
        // drop as a stutter (the floating movement is jerky).
        let rowBgRanges = rowBackgroundRanges(line: line, rows: rowLayouts.map(\.text))
        let placedRows = rowLayouts.enumerated().map {
            placedGlyphs(row: $0.element, backgroundRanges: rowBgRanges[$0.offset])
        }
        // The display-rate timeline only runs while the scene
        // is active: backgrounded or inactive, the
        // sweep freezes on a single static frame
        // instead of churning (background optimisation,
        // the report).
        return Group {
            if scenePhase == .active {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { context in
                    sweepContent(rowLayouts: rowLayouts, placedRows: placedRows, anchors: anchors, wall: context.date)
                }
            } else {
                sweepContent(rowLayouts: rowLayouts, placedRows: placedRows, anchors: anchors, wall: Date())
            }
        }
        .onAppear {
            mountedAt = player.livePlaybackTime() + timingOffset
            mountedLine = line.index
            liftedThrough = isCurrent ? passedSungCount() : 0
            reanchorSweep()
        }
        .onChange(of: line.index) { _, newIndex in
            mountedAt = player.livePlaybackTime() + timingOffset
            mountedLine = newIndex
            liftedThrough = isCurrent ? passedSungCount() : 0
            reanchorSweep()
        }
        .onChange(of: player.isPlaying) { _, _ in
            reanchorSweep()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reanchorSweep() }
        }
        // onReceive, not an observed clock: observing
        // the clock would re-evaluate this body -- and
        // with it the TextKit row layout settled in it
        // -- on every one of its twenty ticks a second.
        // The publisher subscription alone does not
        // invalidate the view; it only runs the drift
        // check.
        .onReceive(player.clock.$currentTime) { _ in
            // A seek (or a long stall) puts the
            // free-running sweep time far from the real
            // position: snap the anchor back. Small
            // drift is left alone -- correcting it
            // would reintroduce the steps.
            guard let anchorPlayback, let anchorWall else {
                reanchorSweep()
                return
            }
            let predicted = player.isPlaying
                ? anchorPlayback + Date().timeIntervalSince(anchorWall)
                : anchorPlayback
            let live = player.livePlaybackTime() + timingOffset
            if abs(predicted - live) > 1.0 {
                // A seek: land on the real position.
                reanchorSweep()
            } else if abs(predicted - live) > 0.3 {
                // A stall's drift, corrected without a
                // step: the drawn time is already clamped
                // near the real position, so re-anchoring
                // on the drawn time itself keeps the
                // front exactly where it is instead of
                // snapping it by the clamp offset.
                anchorPlayback = displayAdjusted(live: live, wall: Date())
                anchorWall = Date()
            }
        }
        .onChange(of: isCurrent) { _, nowCurrent in
            // The line only became visible now, however
            // long the sweep has been pre-mounted: every
            // glyph the front has already passed counts
            // as raised from here on.
            if nowCurrent {
                liftedThrough = max(liftedThrough, passedSungCount())
            }
        }
    }

    /// How much of the line the highlight front has
    /// already passed at this moment, on the same
    /// anchors the sweep follows (without the mount
    /// ramp: that ramp only softens how the front is
    /// drawn, it does not un-sing the characters).
    private func passedSungCount() -> Double {
        let anchors = sweepAnchors()
        guard anchors.total > 0 else { return 0 }
        return sungCount(at: player.livePlaybackTime() + timingOffset,
                         anchors: anchors.anchors, total: anchors.total)
    }

    /// Sweep anchors (time -> sung character count), built
    /// per PHRASE segment rather than per syllable. Raw
    /// per-character timings are jerky (one character held
    /// for a second, the next three in a tenth), which made
    /// the front squirm; inside a segment the front advances
    /// at one steady speed across the segment's whole span.
    /// Segments break at whitespace syllables and at
    /// silences longer than 0.3s. Interpolating between the
    /// anchors also glides the front across the gaps, so it
    /// never stops dead mid-line. Whitespace syllables
    /// consume no travel: otherwise the front silently
    /// crosses the blank gap and appears to leap onto the
    /// next glyph. A syllable held far longer than the line's
    /// typical syllable (a sustained note: the \u{3066}\u{30fc} /
    /// \u{308b}\u{30fc} in \u{3042}\u{3044}\u{3057}\u{3066}\u{30fc}\u{308b}\u{30fc}\u{304b}\u{3089}\u{30fc})
    /// forms its own segment, so the front glides across it
    /// at its own slow pace instead of dragging the whole
    /// phrase's speed around.
    private func sweepAnchors() -> (anchors: [(time: Double, sung: Double)], total: Double) {
        guard let syllables = line.syllables, !syllables.isEmpty else { return ([], 0) }
        var anchors: [(time: Double, sung: Double)] = []
        var cum = 0.0
        var total = 0.0
        var segStart: Double? = nil
        var segEnd = 0.0
        var segChars = 0.0
        func closeSegment() {
            guard let st = segStart else { return }
            anchors.append((st, cum))
            cum += segChars
            total += segChars
            anchors.append((segEnd, cum))
            segStart = nil
            segChars = 0
        }
        let countable = syllables.filter { sweepCharCount($0.text) > 0 }
        let sortedDurations = countable.map { $0.duration }.sorted()
        let medianDuration = sortedDurations.isEmpty ? 0 : sortedDurations[sortedDurations.count / 2]
        func isStretch(_ syllable: LyricSyllable) -> Bool {
            countable.count >= 3 && syllable.duration >= 0.45 && syllable.duration >= 2.0 * medianDuration
        }
        var firstSyllableDone = false
        for syllable in syllables {
            let count = sweepCharCount(syllable.text)
            if count == 0 {
                // Whitespace: a phrase boundary (and invisible,
                // so it consumes no sweep travel).
                closeSegment()
                continue
            }
            if segStart != nil, syllable.time - segEnd > 0.3 {
                closeSegment()
            }
            if isStretch(syllable) {
                closeSegment()
                segStart = syllable.time
                segEnd = syllable.time + syllable.duration
                segChars = count
                closeSegment()
                firstSyllableDone = true
                continue
            }
            if segStart == nil { segStart = syllable.time }
            segEnd = syllable.time + syllable.duration
            segChars += count
            if !firstSyllableDone {
                // The first syllable is always its own
                // segment, so the front crosses the first
                // character(s) in exactly their own sung
                // time instead of the first phrase's
                // average speed (the request,
                //: the highlight must be right
                // from the first character's timing).
                // Phrase averaging resumes from the
                // second syllable on.
                closeSegment()
                firstSyllableDone = true
            }
        }
        closeSegment()
        // Syllable durations routinely run past the
        // next syllable's start (a held vowel under
        // the next phrase, word timings whose end is
        // the next word's end), so a segment's end
        // anchor can sit AFTER the next segment's
        // start anchor. sungCount scans for the
        // first interval containing the clock, so
        // with anchor times going backwards the
        // front interpolated inside the earlier
        // segment until its end passed, then fell
        // into the later segment's interval already
        // partway through it -- the highlight
        // position leapt forward mid-line in one
        // frame.
        // Cap every anchor at the next anchor's
        // time (a segment ends where the next one
        // begins at the latest), then spread any
        // remaining compressed sung interval over
        // a minimum span -- at most about thirty
        // characters a second -- so the front can
        // never race across a stretch of characters
        // in a frame or two. The old floor (0.015s
        // a character) still let a capped segment
        // cross several characters almost at once,
        // which read as the highlight jumping.
        // Ordinary monotonic anchors are untouched.
        if anchors.count > 1 {
            for i in stride(from: anchors.count - 2, through: 0, by: -1) {
                anchors[i].time = min(anchors[i].time, anchors[i + 1].time)
            }
            for i in 1..<anchors.count {
                let sungDelta = anchors[i].sung - anchors[i - 1].sung
                if sungDelta > 0 {
                    let earliest = anchors[i - 1].time
                        + max(0.06, sungDelta * 0.03)
                    if anchors[i].time < earliest {
                        anchors[i].time = earliest
                    }
                } else if anchors[i].time < anchors[i - 1].time {
                    anchors[i].time = anchors[i - 1].time
                }
            }
        }
        return (anchors, total)
    }

    /// Sung count at a moment, interpolated through the
    /// anchors with a monotone cubic (Fritsch-Carlson)
    /// instead of straight lines between them. Piecewise
    /// linear travel changes speed in one frame at every
    /// segment boundary -- racing into a silence gap,
    /// halting dead, then bursting into the next phrase
    /// -- and each of those steps read as the highlight
    /// position jumping. The cubic passes through every
    /// anchor at its own time, never overshoots or runs
    /// backwards, and its speed is continuous: it eases
    /// into a stop before a long silence gap (the tangent
    /// at a long flat interval's ends is zero) and out of
    /// it again. A short flat interval is only the seam
    /// between two phrases sung back to back: holding
    /// the front still across it dropped its speed to
    /// zero in one frame at every seam, so the front
    /// creeps through a short seam instead (see the
    /// seam handling below) and only eases to a stop
    /// for a real silence.
    private func sungCount(at adjusted: Double, anchors: [(time: Double, sung: Double)], total: Double) -> Double {
        guard total > 0, let first = anchors.first, let last = anchors.last else { return 0 }
        if adjusted <= first.time { return 0 }
        if adjusted >= last.time { return total }
        let n = anchors.count
        guard n > 2 else {
            guard n == 2 else { return total }
            let a = anchors[0]
            let b = anchors[1]
            let dt = b.time - a.time
            guard dt > 0.0001 else { return b.sung }
            return a.sung + (b.sung - a.sung) * (adjusted - a.time) / dt
        }
        // A short flat interval between phrases still
        // held the front dead still for its whole span,
        // so the speed fell from the phrase speed to
        // zero in one frame and jumped back just as
        // suddenly, however the end tangents were set.
        // Instead the front creeps through a short
        // seam at a little over half the neighbouring
        // phrase speed, borrowing that much sung count
        // half from the phrase before and half from
        // the phrase after, so the speed eases down
        // into the seam and back up out of it with no
        // step either way. A long silence keeps its
        // flat interval and its ease to a stop.
        var pts = anchors
        for i in 1..<(n - 2) {
            let dt = pts[i + 1].time - pts[i].time
            guard dt > 0.0001, dt < 0.35,
                  pts[i + 1].sung <= pts[i].sung else { continue }
            let prevDt = pts[i].time - pts[i - 1].time
            let nextDt = pts[i + 2].time - pts[i + 1].time
            let prevSung = pts[i].sung - pts[i - 1].sung
            let nextSung = pts[i + 2].sung - pts[i + 1].sung
            guard prevDt > 0.0001, nextDt > 0.0001,
                  prevSung > 0, nextSung > 0 else { continue }
            let speed = min(prevSung / prevDt, nextSung / nextDt)
            let advance = min(0.6 * speed * dt,
                              0.4 * min(prevSung, nextSung))
            pts[i].sung -= advance / 2
            pts[i + 1].sung += advance / 2
        }
        for i in 1..<n {
            pts[i].sung = min(max(pts[i].sung, pts[i - 1].sung), total)
        }
        // Interval speeds, then a tangent at every anchor:
        // the weighted harmonic mean of the neighbouring
        // speeds. Where one side is flat, the tangent is
        // zero only when that flat span is a real silence
        // (0.35s or more); a shorter flat span is a phrase
        // seam, and the anchor keeps the sung side's speed
        // so the front crosses the seam without stalling.
        var delta = [Double](repeating: 0, count: n - 1)
        for i in 0..<(n - 1) {
            let dt = pts[i + 1].time - pts[i].time
            delta[i] = dt > 0.0001
                ? (pts[i + 1].sung - pts[i].sung) / dt : 0
        }
        func isLongFlat(_ i: Int) -> Bool {
            delta[i] <= 0 && pts[i + 1].time - pts[i].time >= 0.35
        }
        var tangent = [Double](repeating: 0, count: n)
        tangent[0] = delta[0]
        tangent[n - 1] = delta[n - 2]
        for i in 1..<(n - 1) {
            if delta[i - 1] > 0, delta[i] > 0 {
                let h0 = pts[i].time - pts[i - 1].time
                let h1 = pts[i + 1].time - pts[i].time
                let w1 = 2 * h1 + h0
                let w2 = h1 + 2 * h0
                tangent[i] = (w1 + w2) / (w1 / delta[i - 1] + w2 / delta[i])
            } else if delta[i - 1] > 0, !isLongFlat(i) {
                tangent[i] = delta[i - 1]
            } else if delta[i] > 0, !isLongFlat(i - 1) {
                tangent[i] = delta[i]
            }
        }
        // Fritsch-Carlson limiting, so no interval can
        // overshoot its end anchors. A short flat seam
        // keeps its end tangents (it evaluates as a
        // constant below, so they cannot overshoot it);
        // only a long silence zeroes them.
        for i in 0..<(n - 1) {
            if delta[i] <= 0 {
                if isLongFlat(i) {
                    tangent[i] = 0
                    tangent[i + 1] = 0
                }
            } else {
                let alpha = tangent[i] / delta[i]
                let beta = tangent[i + 1] / delta[i]
                let sum = alpha * alpha + beta * beta
                if sum > 9 {
                    let scale = 3 / sum.squareRoot()
                    tangent[i] = scale * alpha * delta[i]
                    tangent[i + 1] = scale * beta * delta[i]
                }
            }
        }
        for i in 1..<n {
            let a = pts[i - 1]
            let b = pts[i]
            if adjusted <= b.time {
                // A flat interval (a phrase seam or a
                // silence) holds the front where it is;
                // the end tangents describe the sung
                // intervals either side, not travel
                // across the flat span itself.
                if b.sung <= a.sung { return a.sung }
                let dt = b.time - a.time
                guard dt > 0.0001 else { return b.sung }
                let u = (adjusted - a.time) / dt
                let u2 = u * u
                let u3 = u2 * u
                return (2 * u3 - 3 * u2 + 1) * a.sung
                    + (u3 - 2 * u2 + u) * dt * tangent[i - 1]
                    + (-2 * u3 + 3 * u2) * b.sung
                    + (u3 - u2) * dt * tangent[i]
            }
        }
        return total
    }

    private func reanchorSweep() {
        anchorPlayback = player.livePlaybackTime() + timingOffset
        anchorWall = Date()
    }

    /// The time the sweep is drawn at. The player's own
    /// clock does not advance evenly: its delivered
    /// values move in coarse steps (the interlude dots
    /// established this -- their slow pulse juddered on
    /// the raw clock and had to free-run from a wall
    /// anchor). The highlight's feathered edge hides
    /// those steps, but the glyphs' 2.3pt float shows
    /// every one: sampled from the raw clock, the lift
    /// sat still, then jumped to catch up (the
    /// floating movement is jerky -- interpolating each
    /// glyph's offset over 1/30s in that version only
    /// smoothed the landing of each step, it did not
    /// remove the steps, and restarting dozens of
    /// offset animations every frame added its own
    /// unevenness). So the sweep time itself free-runs
    /// from the anchor at wall speed while playing,
    /// exactly like the dots' pulse time, and the lift
    /// and the highlight read the same interpolated
    /// time, so they still cannot drift apart. The
    /// offset from the raw clock is capped on BOTH
    /// sides, so a stall (buffering with isPlaying
    /// still true) cannot run the front far ahead of
    /// the singing, and a clock that steps ahead
    /// cannot leave it far behind either. The cap is
    /// a clamp, never a snap back to the raw clock:
    /// returning the raw value once the drift passed
    /// a threshold moved the drawn time by that whole
    /// drift in one frame, which read as the
    /// highlight jumping. Clamped, the drawn time
    /// follows the raw clock at a fixed offset until
    /// the drift check re-anchors, with no step.
    /// Paused, the raw clock is used exactly as
    /// before.
    private func displayAdjusted(live: Double, wall: Date) -> Double {
        guard player.isPlaying,
              let anchorPlayback, let anchorWall else { return live }
        let predicted = anchorPlayback + wall.timeIntervalSince(anchorWall)
        return min(max(predicted, live - 0.15), live + 0.15)
    }

    /// The sweep's progress right now, computed in a plain
    /// function: assignment statements are not allowed inside
    /// a @ViewBuilder body (that was the v0.75 build error).
    /// Reads the player's clock directly at display rate —
    /// the published currentTime arrives in bunches under
    /// load, which froze the sweep and then made it leap.
    private func sweepProgress(anchors: (anchors: [(time: Double, sung: Double)], total: Double), wall: Date) -> (sung: Double, fraction: Double) {
        let adjusted = displayAdjusted(live: player.livePlaybackTime() + timingOffset, wall: wall)
        // The highlight must never be SEEN to start
        // mid-line. If
        // this view only mounted after the line had
        // already started — a held follow flip, a
        // bunched clock — the front ramps in from zero
        // over 0.18s instead of appearing at the second
        // or third character.
        var factor = 1.0
        // Only for a mount just after the line
        // started (the held-flip case above). A
        // remount long into the line -- the
        // scene-phase branch swap, a re-wrap --
        // used to reset the front to zero and race
        // it back to the sung position in 0.18s,
        // which read as the highlight jumping
        // backwards and flying forward mid-line
        //. A late
        // remount now shows the front where the
        // singing actually is.
        if mountedLine == line.index, mountedAt > line.time,
           mountedAt - line.time <= 0.6 {
            let elapsed = adjusted - mountedAt
            if elapsed < 0.18 {
                let u = min(max(elapsed, 0) / 0.18, 1)
                factor = 1 - (1 - u) * (1 - u)
            }
        }
        // Tail speed-up, ONLY when the front would
        // otherwise not finish in time (the
        // refinement): the front completes
        // at the last syllable's end, and the focus
        // flip + fade-out starts at the line's end, so
        // when the sung end sits too close to the line
        // end the last character never lights up fully.
        // In that case alone, the tail of the sweep
        // clock runs progressively faster so completion
        // lands a margin before the line ends; lines
        // with time to spare keep the exact sung timing
        // all the way to the last character.
        let spanEnd = anchors.total > 0 ? (anchors.anchors.last?.time ?? end) : end
        let span = max(spanEnd - line.time, 0.1)
        let p = (adjusted - line.time) / span
        var warped = adjusted
        let deadline = end - 0.12
        if spanEnd > deadline {
            let pDeadline = (deadline - line.time) / span
            if pDeadline > 0.05 {
                let warpStart = min(0.65, pDeadline * 0.7)
                if p > warpStart {
                    let u = min((p - warpStart) / max(pDeadline - warpStart, 0.01), 1)
                    let uD = min((pDeadline - warpStart) / max(pDeadline - warpStart, 0.01), 1)
                    let k = min((1 / pDeadline - 1) / max(uD * uD, 0.01), 3)
                    warped = line.time + span * min(p * (1 + k * u * u), 1.2)
                }
            }
        }
        if anchors.total > 0 {
            var sung = sungCount(at: warped, anchors: anchors.anchors, total: anchors.total) * factor
            // After the front completes the line, the
            // lift keeps climbing at the line's own
            // singing speed for up to 1.25 characters'
            // worth of time, so the final glyphs --
            // whose slope no longer compresses below
            // two characters of travel (see drawGlyphs)
            // -- finish rising during the gap before
            // the next line instead of snapping up
            // inside the line's last character (only the last
            // glyph floats up fast). The highlight
            // fraction stays capped at the line's end.
            if adjusted > spanEnd {
                sung += min((adjusted - spanEnd) * anchors.total / span, 1.25)
            }
            return (sung, min(max(sung / anchors.total, 0), 1))
        }
        return (Double(sweepCharCount(line.text)), 1)
    }

    private func sweepContent(rowLayouts: [RowLayout], placedRows: [[PlacedGlyph]], anchors: (anchors: [(time: Double, sung: Double)], total: Double), wall: Date) -> some View {
        // The v0.75 Canvas rewrite (per-glyph immediate-mode
        // drawing) is REVERTED: on device the highlight no
        // longer advanced across the line (the
        // report), while this row-mask sweep is the renderer
        // that advanced correctly for the ~30 versions before
        // it. The rising glyphs ride this same renderer now
        // (v17.90): glyphs at fixed measured positions under
        // the same row mask, so the mask and the front are
        // the exact machinery that already advanced correctly.
        // Each wrapped row is a dim Text with a
        // bright Text on top, revealed by a gradient mask
        // whose front follows the sweep fraction.
        let progress = sweepProgress(anchors: anchors, wall: wall)
        // The sung count runs in the syllables' own
        // character units, while the glyphs are indexed
        // by the line text's countable characters. The
        // two counts differ whenever the timed syllables
        // omit characters the text carries (punctuation,
        // a parenthesised echo), and then the glyphs past
        // the syllable total never lifted at all while
        // the earlier stretch sat raised. Map the count
        // into glyph units so every glyph the front
        // passes takes part in the lift.
        let glyphTotal = rowLayouts.flatMap(\.glyphs)
            .compactMap(\.countableIndex).max()
            .map { Double($0 + 1) } ?? 0
        let scale = anchors.total > 0 && glyphTotal > 0
            ? glyphTotal / anchors.total : 1
        let sung = anchors.total > 0 ? progress.sung * scale : -10
        let slowFactors = slowGlyphFactors(anchors: anchors, scale: scale)
        return VStack(alignment: alignment, spacing: 0) {
            ForEach(rowLayouts.indices, id: \.self) { rowIndex in
                sweepRow(rowLayouts[rowIndex],
                         placed: placedRows[rowIndex],
                         localFraction: rowFrontFraction(
                            rowLayouts[rowIndex],
                            sung: anchors.total > 0 ? sung : progress.sung),
                         // No syllable timing: the whole line
                         // is simply lit, with no travelling
                         // front for a lift wave to ride.
                         sung: sung,
                         total: anchors.total > 0 ? glyphTotal : anchors.total,
                         liftedThrough: liftedThrough * scale,
                         slowFactors: slowFactors.lift,
                         glowFactors: slowFactors.glow)
            }
        }
    }

    /// How slow the singing is at each countable glyph,
    /// 0 at an ordinary pace and 1 when the front
    /// crawls. The pace comes from the sweep anchors
    /// themselves (seconds per countable character in
    /// the segment covering the glyph), so a held,
    /// drawn-out stretch reads as slow and a fast line
    /// stays at 0 everywhere. Slow glyphs rise higher
    /// and glow at the front (see drawGlyphs); ordinary
    /// lines keep the plain 1.3pt lift with no glow.
    private func slowGlyphFactors(anchors: (anchors: [(time: Double, sung: Double)], total: Double),
                                  scale: Double = 1) -> (lift: [Double], glow: [Double]) {
        guard anchors.total > 0 else { return ([], []) }
        let count = Int(ceil(anchors.total * scale))
        var factors = [Double](repeating: 0, count: count)
        var glowFactors = [Double](repeating: 0, count: count)
        for i in anchors.anchors.indices.dropLast() {
            let a = anchors.anchors[i]
            let b = anchors.anchors[i + 1]
            let dsung = b.sung - a.sung
            guard dsung > 0.01 else { continue }
            let duration = b.time - a.time
            let pace = duration / dsung
            let u = min(max((pace - 0.22) / (0.55 - 0.22), 0), 1)
            let factor = u * u * (3 - 2 * u)
            // Pace alone is not enough for the glow:
            // a couple of characters sung inside a
            // second have a slow pace on paper, but
            // nothing about them is drawn out. The
            // glow needs the stretch itself to last
            // -- nothing under a second, full
            // strength from a second and a half -- and
            // a single character never glows, however
            // long it is held. The lift keeps
            // following the pace alone, on the square
            // root of the pace factor, so a stretch
            // slow enough to glow also rises most of
            // the way to the full slow lift instead of
            // glowing at nearly the ordinary height.
            let s = min(max((duration - 1.0) / 0.5, 0), 1)
            let glowFactor = dsung > 1
                ? factor * s * s * (3 - 2 * s) : 0
            guard factor > 0 else { continue }
            let lo = max(Int(floor(a.sung * scale)), 0)
            let hi = min(Int(ceil(b.sung * scale)), factors.count)
            if lo < hi {
                for idx in lo..<hi {
                    factors[idx] = max(factors[idx], factor.squareRoot())
                    glowFactors[idx] = max(glowFactors[idx], glowFactor)
                }
            }
        }
        // The factor used to step at every segment
        // boundary -- the first syllable is always its
        // own segment, so one held opening character
        // rose up to 3.5pt beside neighbours at the
        // ordinary 1.3pt, a 2.2pt cliff in the
        // baseline. Spread the lift factor over the
        // neighbouring glyphs so the raised stretch
        // slopes into the ordinary stretch instead of
        // stepping; the inside of a long slow stretch
        // keeps its full factor.
        let kernel: [Double] = [1, 2, 3, 4, 3, 2, 1]
        let kernelSum = kernel.reduce(0, +)
        for _ in 0..<2 {
            let source = factors
            for idx in factors.indices {
                var weighted = 0.0
                for (offset, weight) in kernel.enumerated() {
                    let neighbour = min(max(idx + offset - 3, 0),
                                        source.count - 1)
                    weighted += weight * source[neighbour]
                }
                factors[idx] = weighted / kernelSum
            }
        }
        return (factors, glowFactors)
    }

    /// Where the sweep front sits inside one row, as a
    /// fraction of the row's own width. This used to be
    /// fraction x rowCount - rowIndex, which assumes
    /// every row holds an equal share of the line's
    /// characters; phrase-wrapped rows are uneven, so
    /// on a line whose early row holds few characters
    /// the front reached the next row long after the
    /// singing did, and that row's highlight stayed
    /// pale while it was being sung (the
    /// report). The front now follows the
    /// sung character count through the row's actual
    /// glyph positions.
    private func rowFrontFraction(_ row: RowLayout, sung: Double) -> Double {
        let countable = row.glyphs.filter { $0.countableIndex != nil }
        guard let first = countable.first?.countableIndex, row.width > 1 else { return 0 }
        let rowSung = sung - Double(first)
        if rowSung <= 0 { return 0 }
        if rowSung >= Double(countable.count) { return 1 }
        let whole = Int(rowSung)
        let glyph = countable[whole]
        let nextX = whole + 1 < countable.count ? countable[whole + 1].x : row.width
        let x = glyph.x + (nextX - glyph.x) * CGFloat(rowSung - Double(whole))
        return Double(min(max(x / row.width, 0), 1))
    }

    /// One wrapped row of the active line: dim base glyphs
    /// with the bright sung glyphs revealed by a moving
    /// gradient mask (feather ~6.5pt, constant), the sung
    /// stretch rising 1.3pt behind the front and staying
    /// raised for the rest of the line (don't let them return).
    ///
    /// The rise is an offset transform on glyphs placed at
    /// their measured x positions -- NOT a baselineOffset
    /// recomputed from the clock every frame. That was the
    /// v17.90-v17.96 shape, and it stayed jerky (the floating movement is
    /// still jerky) even after the 0.05pt quantisation
    /// came out: a changing baselineOffset invalidates the
    /// whole concatenated Text's layout on every
    /// TimelineView frame, in both layers, so dropped
    /// frames showed directly in the 2.3pt travel. Here
    /// the glyph Texts never change -- same characters,
    /// same fonts, same fixed positions -- so nothing
    /// re-lays-out per frame; only transforms and the mask
    /// move. This is not the old failed per-character
    /// shape either: those glyphs sat in a flow layout
    /// that re-laid-out around their changing baselines
    /// every frame. These sit at fixed measured positions
    /// with stable identities.
    ///
    /// Since v17.103 the lift amount is one continuous
    /// slope tied to the sweep front itself, not a
    /// per-glyph animation triggered ahead of it. The
    /// v17.97-v17.102 shape flipped each glyph's lifted
    /// state half a character BEFORE the front reached it
    /// and ran its own 0.45s ease-out, so glyphs floated
    /// up ahead of the highlight and each one read as
    /// floating on its own. Now a glyph does not move at all until
    /// the front is a quarter character into it, then
    /// climbs along a smoothstep spread over the next
    /// four characters of front travel: neighbours always
    /// differ by a fraction of the 1.3pt, several glyphs
    /// are always mid-climb together, and the sung stretch
    /// reads as one connected raised run with a gentle
    /// slope at the front, at any singing speed. The
    /// amount follows the same sung count the mask does,
    /// so lift and highlight can never drift apart.
    private func sweepRow(_ row: RowLayout, placed: [PlacedGlyph],
                          localFraction: Double,
                          sung: Double = 0,
                          total: Double = 0,
                          liftedThrough: Double = 0,
                          slowFactors: [Double] = [],
                          glowFactors: [Double] = []) -> some View {
        // The feather is a constant ~6.5pt wide wherever
        // the front is. It used to be 0.045 of each row's
        // own width, so a short row (a few characters,
        // usually a slow passage) got a physically narrower
        // blur than a full row and its edge read harder.
        // The soft mid stop stays.
        let feather = row.width > 1 ? min(6.5 / Double(row.width), 0.5) : 0.033
        let rowHeight = UIFont.systemFont(ofSize: CGFloat(fontSize)).lineHeight
        // One Canvas for the whole row, dim layer and
        // bright masked layer alike, blitting the
        // glyphs pre-rendered in placedGlyphs. This
        // replaces two ZStacks of dozens of
        // one-character Text views rebuilt and diffed
        // on every TimelineView frame -- the cost that
        // kept dropping frames and jerking the float
        // through the v17.11.4 and v17.12.8 fixes,
        // which smoothed the values but not the work
        // of drawing them (the float is still
        // jerky). The canvas is taller than the row
        // by the headroom on both sides so a raised
        // glyph is never clipped; the outer frame
        // keeps the row's layout height exactly.
        let headroom: CGFloat = 10
        let lifted = liftedThrough
        // (in glyph units, mapped by the caller)
        return Canvas { context, size in
            context.opacity = 0.45
            drawGlyphs(&context, placed: placed, sung: sung, total: total,
                       liftedThrough: lifted, yOffset: headroom,
                       slowFactors: slowFactors)
            if localFraction > 0.001 {
                context.opacity = 1
                context.drawLayer { layer in
                    drawGlyphs(&layer, placed: placed, sung: sung, total: total,
                               liftedThrough: lifted, yOffset: headroom,
                               sungLayer: true, slowFactors: slowFactors,
                               glowFactors: glowFactors)
                    // The same feathered front the mask
                    // gradient drew before, applied as a
                    // destination-in alpha ramp.
                    layer.blendMode = .destinationIn
                    let gradient = Gradient(stops: [
                        .init(color: .white, location: max(localFraction - feather, 0)),
                        .init(color: .white.opacity(0.55), location: min(max(localFraction, 0), 1)),
                        .init(color: .clear, location: min(localFraction + feather, 1))
                    ])
                    layer.fill(Path(CGRect(origin: .zero, size: size)),
                               with: .linearGradient(gradient,
                                                     startPoint: CGPoint(x: 0, y: 0),
                                                     endPoint: CGPoint(x: size.width, y: 0)))
                }
            }
        }
        .frame(width: max(row.width, 1), height: rowHeight + headroom * 2)
        .offset(y: -headroom)
        .frame(width: max(row.width, 1), height: rowHeight,
               alignment: .topLeading)
    }

    /// Blit one layer of the row's pre-rendered glyph
    /// images at their measured x positions and their
    /// lift for this frame. Both layers carry the
    /// same lift, so no dim ghost sits under a raised
    /// bright glyph. The bright (sung) layer blits
    /// the slightly heavier rendering of each
    /// glyph, so only the stretch the highlight has
    /// passed reads a little bolder; the feathered mask that
    /// reveals it is unchanged, so the highlight's
    /// boundary does not move.
    private func drawGlyphs(_ context: inout GraphicsContext,
                            placed: [PlacedGlyph], sung: Double,
                            total: Double, liftedThrough: Double,
                            yOffset: CGFloat, sungLayer: Bool = false,
                            slowFactors: [Double] = [],
                            glowFactors: [Double] = []) {
        // When the line only became visible after the
        // front had already passed a stretch, that
        // stretch sits raised -- but as the same slope
        // the front would have drawn, shifted ahead,
        // not as a block at full height beside glyphs
        // still at rest. The binary form stepped the
        // whole lift amount between neighbouring
        // glyphs at the arrival point.
        let liftSung = liftedThrough >= 1
            ? max(sung, liftedThrough + 2.25) : sung
        for item in placed {
            guard let image = sungLayer ? (item.sungImage ?? item.image)
                                        : item.image else { continue }
            // Continuous lift slope (see sweepRow):
            // u runs 0 -> 1 as the front travels from
            // a quarter character into this glyph to
            // four characters past that, smoothstepped
            // so the climb enters and leaves with zero
            // slope and neighbours never step apart.
            // Every glyph anchors to its own countable
            // index, so each character climbs on its
            // own, Latin and non-Latin alike.
            let glyphIndex = item.liftIndex ?? item.glyph.countableIndex
            let slow = glyphIndex.flatMap {
                slowFactors.indices.contains($0) ? slowFactors[$0] : nil
            } ?? 0
            // A slow, drawn-out stretch rises further
            // than the ordinary 1.3pt, up to 3.5pt at
            // the slowest pace.
            let liftAmount = 1.3 + 2.2 * slow
            let lift: CGFloat = glyphIndex.map { index in
                // Near the line's end the four-character
                // runway no longer exists: the front stops
                // at the last character, so a fixed four
                // left the final glyphs only partway up
                // when the line scrolled away. The slope
                // therefore compresses over the last few
                // glyphs, one character of travel less
                // for each glyph nearer the end, down to
                // two for the last glyph. The gentler
                // compression before it left the
                // second-to-last glyph fully raised beside
                // a last glyph barely started, the widest
                // neighbour step in the whole slope. The
                // sung count keeps advancing past the
                // line's end at singing speed (see
                // sweepProgress), so the last glyph still
                // reaches the full lift before the line
                // scrolls away, while the start of each
                // climb still waits for the front to enter
                // the glyph.
                var travel = min(4.0, 2.0 + max(total - 1 - Double(index), 0))
                // On a slow stretch the climb also runs
                // over less travel, so the glyphs at the
                // glowing front are already most of the
                // way up while they glow. At the ordinary
                // four-character travel the front glyph
                // had barely moved and the raised stretch
                // sat behind the glow, so the slow line
                // read as glowing without the large lift.
                travel *= 1 - 0.375 * slow
                let u = min(max((liftSung - Double(index) - 0.25) / travel, 0), 1)
                return CGFloat(-liftAmount * u * u * (3 - 2 * u))
            } ?? 0
            let rect = CGRect(x: item.glyph.x - 3,
                              y: yOffset + item.topPadding + lift - 3,
                              width: item.imageSize.width,
                              height: item.imageSize.height)
            // On a slow stretch the glyphs at the front
            // glow, strongest right where the singing
            // is and fading a few characters behind it,
            // while the raised stretch stays up. The
            // feathered mask still decides what of the
            // bright layer shows, so the glow never
            // runs ahead of the highlight.
            let glowSlow = glyphIndex.flatMap {
                glowFactors.indices.contains($0) ? glowFactors[$0] : nil
            } ?? 0
            if sungLayer, glowSlow > 0.01, let glyphIndex {
                let behind = sung - Double(glyphIndex)
                let glow = glowSlow * min(max(1 - max(behind - 0.5, 0) / 3, 0), 1)
                if glow > 0.01 {
                    context.drawLayer { layer in
                        layer.opacity = 0.55 * glow
                        layer.addFilter(.shadow(color: .white.opacity(0.9),
                                                radius: CGFloat(2 + 4 * glow),
                                                x: 0, y: 0))
                        layer.draw(
                            Image(decorative: image, scale: UIScreen.main.scale),
                            in: rect)
                    }
                }
            }
            context.draw(
                Image(decorative: image, scale: UIScreen.main.scale),
                in: rect)
        }
    }

    /// The row's glyphs at their measured positions, dim
    /// or bright depending on the caller's foreground.
    /// Both layers carry the same lift, so no dim ghost
    /// sits under a raised bright glyph. The lift is the
    /// continuous slope described on sweepRow: zero until
    /// the front is a quarter character into the glyph,
    /// full 1.3pt four characters of front travel later,
    /// raised for the rest of the line; whitespace never
    /// lifts. Lines without syllable timing pass
    /// sung = -10, so nothing lifts, exactly as before.

    /// One glyph settled for drawing: its character and
    /// measured x, whether it takes the Latin weight,
    /// whether it is a background vocal, and the top
    /// padding that puts a smaller background glyph's
    /// baseline on the row's baseline.
    private struct PlacedGlyph {
        var glyph: RowGlyph
        var isLatin: Bool
        var isBackground: Bool
        var topPadding: CGFloat
        /// The countable index the lift slope is
        /// anchored to: the glyph's own index, so
        /// every character rises on its own.
        var liftIndex: Int? = nil
        /// The glyph pre-rendered once, white on
        /// transparent, with 3pt of padding around
        /// the line box. The frame loop only blits
        /// this image at the glyph's x and lift;
        /// it never lays out or rasterises text.
        var image: CGImage? = nil
        /// The same glyph rendered a little heavier
        /// (weight +0.02 for Latin glyphs, +0.18 for
        /// the rest, capped at black), for the bright
        /// layer the highlight reveals. Same origin
        /// and image size, so nothing shifts when
        /// the front passes.
        var sungImage: CGImage? = nil
        var imageSize: CGSize = .zero
    }

    /// Settle a row's glyphs once per line (called from
    /// body, outside the frame loop): Latin-run
    /// membership, the same weighting weightedLyricText
    /// applies, so a glyph here matches the plain rows
    /// exactly, and background-vocal membership.
    private func placedGlyphs(row: RowLayout,
                              backgroundRanges: [Range<Int>]) -> [PlacedGlyph] {
        // Without syllable timing there is no travelling
        // highlight front, so the bright layer keeps the
        // ordinary weight instead of the heavier sung
        // rendering.
        let hasSyllableTiming = !(line.syllables?.isEmpty ?? true)
        var latinByOffset: [Bool] = []
        for seg in latinSegments(of: row.text) {
            latinByOffset += Array(repeating: seg.isLatin, count: seg.text.count)
        }
        let mainAscender = UIFont.systemFont(ofSize: CGFloat(fontSize)).ascender
        let bgAscender = UIFont.systemFont(ofSize: CGFloat(fontSize) * 0.78).ascender
        // Every glyph anchors the lift slope to its
        // own countable index, so Latin characters
        // rise one at a time, the same way non-Latin
        // glyphs do.
        let liftIndices: [Int?] = row.glyphs.map { $0.countableIndex }
        var charOffset = 0
        var glyphPosition = 0
        return row.glyphs.map { glyph in
            defer { glyphPosition += 1 }
            defer { charOffset += max(glyph.char.count, 1) }
            let isBackground = backgroundRanges.contains { $0.contains(charOffset) }
            let isLatin = charOffset < latinByOffset.count ? latinByOffset[charOffset] : false
            var placed = PlacedGlyph(
                glyph: glyph,
                isLatin: isLatin,
                isBackground: isBackground,
                topPadding: isBackground ? mainAscender - bgAscender : 0)
            placed.liftIndex = liftIndices[glyphPosition]
            // Pre-render the glyph once, here outside
            // the frame loop. The float stayed jerky
            // through v17.11.4 (per-glyph offset
            // interpolation) and v17.12.8 (free-running
            // sweep clock) because neither touched the
            // real cost: every TimelineView frame
            // rebuilt and diffed dozens of one-character
            // Text views in two layers, at up to 120Hz,
            // on top of the animated background and the
            // blurred neighbouring lines, so frames
            // dropped irregularly and the 2.3pt travel
            // showed every drop. One Canvas per row
            // blitting these settled images is the
            // whole per-frame work now.
            if !glyph.char.trimmingCharacters(in: .whitespaces).isEmpty {
                let size = isBackground ? CGFloat(fontSize) * 0.78 : CGFloat(fontSize)
                let weight: UIFont.Weight = isBackground
                    ? .regular
                    : lyricUIFontWeight(weightName: isLatin ? oneStepUpWeight(fontWeightName) : fontWeightName)
                let font = UIFont.systemFont(ofSize: size, weight: weight)
                // The sung rendering: the same glyph a
                // little heavier than its own weight, so
                // the stretch the highlight has passed
                // reads a little bolder as it lifts, and
                // the rest is untouched. Latin glyphs
                // already sit one weight step above the
                // base and their font interpolates the
                // weight axis continuously, so a small
                // extra step (+0.02) is enough. The
                // fallback faces behind dense glyphs
                // change in coarser steps, where a step
                // of that size can land on nearly the
                // same face, so the rest take +0.18 --
                // from the standard semibold that reaches
                // between bold and heavy -- capped at
                // black so a bold or heavy base setting
                // does not run past the axis.
                let sungFont = hasSyllableTiming
                    ? UIFont.systemFont(
                        ofSize: size,
                        weight: UIFont.Weight(rawValue: min(
                            weight.rawValue + (isLatin ? 0.02 : 0.18),
                            UIFont.Weight.black.rawValue)))
                    : font
                let pad: CGFloat = 3
                let textSize = (glyph.char as NSString).size(withAttributes: [.font: font])
                let sungTextSize = hasSyllableTiming
                    ? (glyph.char as NSString).size(withAttributes: [.font: sungFont])
                    : textSize
                let imageSize = CGSize(width: ceil(max(textSize.width, sungTextSize.width)) + pad * 2,
                                       height: ceil(font.lineHeight) + pad * 2)
                let format = UIGraphicsImageRendererFormat()
                format.scale = UIScreen.main.scale
                format.opaque = false
                func render(_ renderFont: UIFont) -> CGImage? {
                    UIGraphicsImageRenderer(size: imageSize, format: format).image { _ in
                        (glyph.char as NSString).draw(
                            at: CGPoint(x: pad, y: pad),
                            withAttributes: [.font: renderFont, .foregroundColor: UIColor.white])
                    }.cgImage
                }
                placed.image = render(font)
                placed.sungImage = hasSyllableTiming ? render(sungFont) : nil
                placed.imageSize = imageSize
            }
            return placed
        }
    }

}

// MARK: - Interlude dots
// Three dots shown during a 5s+ gap (intro or interlude). They
// spring open when the gap begins, light up one by one so all
// three are white by the time the gap ends, then collapse with a
// fast spring in the last 0.25s. This leaf observes the player
// itself, so the lighting runs even though the list around it
// does not re-render with the clock.

struct InterludeDotsView: View {
    @ObservedObject var player: PlayerController
    /// The playback clock, observed directly: the
    /// slot's open/close trigger reads the published
    /// time, and the controller does not republish
    /// the clock's ticks — watching the controller
    /// alone, the trigger only re-evaluated when
    /// something else happened to re-render the view,
    /// so the dots opened late (mid-interlude) or
    /// not at all.
    @ObservedObject var clock: PlaybackClock
    var start: Double
    var end: Double
    var fullHeight: CGFloat
    var spacing: CGFloat
    /// When the scroller is running this slot's exit,
    /// it drives the collapse through here (0 = fully
    /// open, 1 = fully closed) and the view's own
    /// time-triggered close stands down — the two
    /// clocks disagreeing was the exit hop.
    var collapseProgress: Double? = nil
    var timingOffset: Double = 0

    @State private var expanded: Bool = false
    /// Wall-clock anchor for the pre-finale pulse: the
    /// pulse time free-runs from this anchor at display
    /// rate instead of sampling the player's clock each
    /// frame, whose delivered values advance in coarse
    /// steps — at the pulse's slow contraction speed
    /// each step showed as a visible judder (the report:
    /// every contraction but the last is choppy; the
    /// finale moves fast enough to mask the steps, and
    /// it keeps reading the raw live time untouched).
    @State private var pulseAnchorPlayback: Double? = nil
    @State private var pulseAnchorWall: Date? = nil
    /// Fallback for the natural forward exit: the
    /// scroller drives the slot collapse when the
    /// next line takes the focus, so this view must
    /// not start its own collapse when the finale
    /// ends 0.08s earlier — the two collapses ran
    /// back to back, the second restarting the curve
    /// mid-rise, and the incoming lyric jerked
    /// (the report). The slot stays open until the
    /// scroller takes over; this task only collapses
    /// it if that never happens (the user is dragging
    /// through the exit, so the follow flip is held).
    @State private var collapseFallbackTask: Task<Void, Never>? = nil
    @Environment(\.scenePhase) private var scenePhase

    private var now: Double { clock.currentTime + timingOffset }
    private var expandedTarget: Bool { now >= start && now < finaleEnd }

    /// How open the slot is: the scroller's exit
    /// progress while it drives the collapse, else
    /// the view's own expanded state.
    private var slotFraction: CGFloat {
        if let collapseProgress { return CGFloat(1 - collapseProgress) }
        return expanded ? 1 : 0
    }

    /// The whole dots window.
    private var totalDuration: Double {
        max(end - start, 0.1)
    }

    /// The finale: the last stretch of the window. The
    /// image is a conductor's preparatory beats
    /// (前振り): the "1・2" is the CONTRACTIONS, and they
    /// land fast, in a "ターンタン" rhythm — two quick
    /// pulse cycles, the first beat a little longer than
    /// the second (a 60/40 split), the second contraction
    /// completing exactly when the next line enters and
    /// flowing into the dart-away shrink. No charge-up.
    private var finaleWindow: Double {
        min(0.9, totalDuration / 2)
    }

    /// The finale is shifted this much from the
    /// lyric's start: negative, so the contraction
    /// completes and the dots are fully gone a
    /// beat BEFORE the next lyric arrives. (It
    /// used to run 0.15s late, finishing after the
    /// lyric had already come in — the report:
    /// the dots had not fully vanished when the
    /// lyric arrived.) Its spacing and movement
    /// shape are exactly as before — only the
    /// timing moves.
    private var finaleDelay: Double { -0.08 }

    private var finaleStart: Double {
        end - finaleWindow + finaleDelay
    }

    private var finaleEnd: Double {
        end + finaleDelay
    }

    /// The pulse cycle that divides the pre-finale span
    /// into whole cycles, nearest to a roughly
    /// six-second cycle, so the last pulse settles
    /// back to rest exactly as the finale begins.
    /// (Slowed from ~4.2s: the normal contraction
    /// read as too fast.)
    private var pulseCycle: Double {
        let span = max(finaleStart - start, 0.1)
        let cycles = max(1.0, (span / 5.8).rounded())
        return span / cycles
    }

    /// Inside the finale: ONE swell, then — without
    /// settling back — the dots shrink past their
    /// resting size to a little smaller than rest and
    /// fade out from there, gone by `finaleEnd`. The
    /// finale peak (1.45) stays bigger than the regular
    /// pulse peak (1.20), but only a little. The split:
    /// half the window swelling, a short hold at the
    /// peak, then the shrink-and-fade. The shrink runs
    /// on a cosine falloff from the peak down to 0.8
    /// over the first 65% of its span; over the last
    /// 35% the scale only eases a touch further (to
    /// 0.74) while the opacity fades to zero (see
    /// `finaleOpacity`), so the dots dissolve at a
    /// slightly-small size instead of shrinking away
    /// to nothing.
    private func scale(at now: Double) -> CGFloat {
        // Past the finale's end the dots are GONE and stay gone:
        // the cosine curves are periodic, so an
        // unclamped p > 1 past `end` would swell the dots
        // back up for an instant after they vanished.
        if now >= finaleEnd { return 0 }
        if now >= finaleStart {
            let local = now - finaleStart
            let swellDur = finaleWindow * 0.5
            let holdDur = finaleWindow * 0.05
            if local < swellDur {
                let wave = 0.5 - 0.5 * cos(local / swellDur * Double.pi)
                return CGFloat(1.0 + 0.45 * wave)
            }
            if local < swellDur + holdDur {
                return 1.45
            }
            let p = min(max((local - swellDur - holdDur) / (finaleWindow - swellDur - holdDur), 0), 1)
            if p < 0.65 {
                let q = p / 0.65
                let fall = 0.5 - 0.5 * cos(q * Double.pi)
                return CGFloat(1.45 + (0.8 - 1.45) * fall)
            }
            let r = (p - 0.65) / 0.35
            let fall = 0.5 - 0.5 * cos(r * Double.pi)
            return CGFloat(0.8 + (0.74 - 0.8) * fall)
        }
        return pulseScale(at: now)
    }

    /// Opacity through the finale: full until the
    /// shrink has brought the dots a little below
    /// their resting size, then a cosine fade to zero
    /// over the last 35% of the shrink span, matching
    /// the scale's own split in `scale(at:)`.
    private func finaleOpacity(at now: Double) -> Double {
        if now >= finaleEnd { return 0 }
        guard now >= finaleStart else { return 1 }
        let local = now - finaleStart
        let swellDur = finaleWindow * 0.5
        let holdDur = finaleWindow * 0.05
        guard local >= swellDur + holdDur else { return 1 }
        let p = min(max((local - swellDur - holdDur) / (finaleWindow - swellDur - holdDur), 0), 1)
        guard p >= 0.65 else { return 1 }
        let r = (p - 0.65) / 0.35
        return 0.5 + 0.5 * cos(r * Double.pi)
    }

    /// All three dots pulse together: from
    /// their resting size they swell larger and settle back,
    /// repeating. They never get smaller than the resting
    /// size, and they move as one, not one after another.
    /// All motion is a function of a supplied time so the
    /// body can feed it the LIVE clock (see body).
    private func pulseScale(at now: Double) -> CGFloat {
        let phase = (now - start) / pulseCycle * 2 * Double.pi
        let wave = 0.5 - 0.5 * cos(phase)
        return CGFloat(1.0 + 0.20 * wave)
    }

    /// Whitening across the pre-finale span: the dots
    /// turn fully white one after another, each one's
    /// colour deepening gradually (an opacity ramp, not a
    /// karaoke sweep), and all three are fully white when
    /// the finale's "1・2" begins.
    private func progress(at now: Double) -> Double {
        min(max((now - start) / max(finaleStart - start, 0.1), 0), 1)
    }

    private func lit(_ i: Int, at now: Double) -> Double {
        min(max(progress(at: now) * 3 - Double(i), 0), 1)
    }

    /// The very end darts smaller — the shrink to nothing
    /// is fast: the last 0.15
    /// seconds. The vanishing STYLE is unchanged (one
    /// said it was fine); only its speed was ever adjusted.
    private func shrinkFactor(at now: Double) -> CGFloat {
        guard now < finaleStart else { return 1 }
        let remaining = finaleEnd - now
        guard remaining < 0.15 else { return 1 }
        let p = min(max(1 - remaining / 0.15, 0), 1)
        return CGFloat(1 - p * p)
    }

    /// All three dots share one scale (they move as one):
    /// the fitted pulse before the finale, the two
    /// "1・2" cycles inside it, and the final dart-shrink
    /// multiplying everything.
    private func dotScale(at now: Double) -> CGFloat {
        scale(at: now) * shrinkFactor(at: now)
    }

    /// The gaps breathe with the dots: the spacing is a
    /// function of the dots' full scale (pulse/finale
    /// scale times the final dart-shrink), widening as
    /// they grow and closing proportionally as they
    /// shrink — all the way to zero as they vanish.
    /// An earlier version froze the gaps at the peak
    /// width during the finale shrink (a request from
    /// earlier the same day); one reversed it —
    /// frozen gaps read wrong next to the regular
    /// pulse, whose gaps close as the dots shrink
    private func dotSpacing(at now: Double) -> CGFloat {
        let s = dotScale(at: now)
        let finaleExtra: CGFloat = now >= finaleStart ? max(s - 1, 0) * 10 : 0
        return 8 * s + (now >= finaleStart ? 0 : max(s - 1, 0) * 8) + finaleExtra
    }

    /// The time the dots are drawn at. Before the finale
    /// (and while playing) it is interpolated from the
    /// wall-clock anchor, so the slow pulse contraction
    /// advances evenly every frame; it never crosses
    /// into the finale early. Inside the finale, or
    /// while paused, the raw live time is used exactly
    /// as before — the finale's movement is unchanged.
    private func displayNow(live: Double, wall: Date) -> Double {
        guard live < finaleStart, player.isPlaying,
              let anchorPlayback = pulseAnchorPlayback,
              let anchorWall = pulseAnchorWall else { return live }
        let predicted = anchorPlayback + wall.timeIntervalSince(anchorWall)
        return min(predicted, finaleStart)
    }

    private func reanchorPulse() {
        pulseAnchorPlayback = player.livePlaybackTime() + timingOffset
        pulseAnchorWall = Date()
    }

    private func dotsRow(at liveNow: Double) -> some View {
        if liveNow >= finaleStart {
            // Finale: the same layout and spacing shape
            // as the pre-finale pulse, with the middle
            // dot's centre fixed at 32.5 in content
            // coordinates (the whole row sits 4pt left
            // of where it used to).
            let s = dotScale(at: liveNow)
            let middleOffset: CGFloat = 8 - dotSpacing(at: liveNow)
            return AnyView(HStack(spacing: dotSpacing(at: liveNow)) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 11, height: 11)
                        .scaleEffect(dotScale(at: liveNow))
                        .opacity((0.35 + 0.65 * lit(i, at: liveNow)) * finaleOpacity(at: liveNow))
                }
            }
            .offset(x: middleOffset)
            .animation(nil, value: s)
            .padding(.leading, 8)
            .frame(maxWidth: .infinity, alignment: .leading))
        }
        // Pre-finale: the same geometry (middle dot
        // centre fixed, gaps breathing with the scale)
        // as the finale's HStack, but the pulse runs
        // as Core Animation on the compositor instead
        // of being redrawn by SwiftUI every timeline
        // frame. The transform-only SwiftUI version
        // still juddered (the report: every
        // contraction but the last is not smooth) --
        // each frame's scale/offset waited on the main
        // thread, which is also running the blurred
        // lyric rows and the Metal background, so the
        // slow contraction advanced in uneven steps
        // while the fast finale masked them. CA
        // interpolates the same cosine pulse on the
        // render server at display rate regardless.
        // At the finale boundary the pulse is back at
        // rest (scale 1, spacing 8, all dots lit), so
        // both paths draw identical geometry and the
        // hand-over is invisible; the finale itself
        // is drawn exactly as before above.
        return AnyView(PulseDotsView(
            start: start,
            finaleStart: finaleStart,
            pulseCycle: pulseCycle,
            liveNow: liveNow,
            isPlaying: player.isPlaying
        )
        .frame(width: 80, height: 11)
        .frame(maxWidth: .infinity, alignment: .leading))
    }

    var body: some View {
        // The dots run on a TimelineView reading the
        // player's LIVE clock, like the sweep. They used to
        // read the published currentTime, which arrives in
        // coarse, bunched updates, so the smooth pulse
        // advanced in visible steps (the report:
        // the dots' animation is jerky).
        // Like the sweep, the 60fps timeline only runs
        // while the scene is active; otherwise the dots
        // render one static frame (background
        // optimisation).
        Group {
            if scenePhase == .active, now >= start - 0.5, now <= finaleEnd + 0.5 {
                TimelineView(.animation(minimumInterval: 1.0 / 120.0)) { context in
                    dotsRow(at: displayNow(live: player.livePlaybackTime() + timingOffset, wall: context.date))
                }
            } else {
                dotsRow(at: player.livePlaybackTime() + timingOffset)
            }
        }
        .opacity(collapseProgress != nil ? Double(slotFraction) : (expanded ? 1 : 0))
        .frame(height: fullHeight * slotFraction)
        .padding(.bottom, spacing * slotFraction)
        // No.clipped: at full swell the first dot extends
        // a couple of points past the slot's leading edge,
        // and one explicitly wants that overflow left
        // visible rather than cut off.
        .onAppear {
            expanded = expandedTarget
            reanchorPulse()
        }
        .onChange(of: player.isPlaying) { _, _ in
            reanchorPulse()
        }
        .onChange(of: end) { _, _ in
            reanchorPulse()
        }
        .onChange(of: clock.currentTime) { _, _ in
            // A seek (or a long stall) puts the free-running
            // pulse time far from the real position: snap
            // the anchor back. Small drift is left alone —
            // correcting it would reintroduce the steps.
            guard let anchorPlayback = pulseAnchorPlayback,
                  let anchorWall = pulseAnchorWall else {
                reanchorPulse()
                return
            }
            let predicted = anchorPlayback + Date().timeIntervalSince(anchorWall)
            if abs(predicted - (player.livePlaybackTime() + timingOffset)) > 0.3 {
                reanchorPulse()
            }
        }
        .onChange(of: collapseProgress) { _, progress in
            if progress != nil {
                // The scroller has taken over the
                // collapse: cancel the fallback and
                // settle the fallback state now, so
                // handing control back at the end of
                // the exit does not reopen the slot.
                collapseFallbackTask?.cancel()
                collapseFallbackTask = nil
                if !expandedTarget { expanded = false }
            }
        }
        .onDisappear {
            collapseFallbackTask?.cancel()
            collapseFallbackTask = nil
        }
        .onChange(of: expandedTarget) { _, target in
            if collapseProgress != nil {
                // The scroller's exit owns the slot's
                // height; just keep the fallback state
                // correct for when it hands control back.
                expanded = target
            } else if !target, now >= finaleEnd, now <= end + 0.5 {
                // Natural forward exit: the finale just
                // ended and the next line takes the
                // focus at `end`, where the scroller
                // starts the one collapse. Starting
                // this view's own collapse here as well
                // made the incoming lyric rise, then
                // jerk as the scroller's collapse
                // restarted the curve (the report).
                // Keep the slot open and only collapse
                // it ourselves if the scroller never
                // takes over.
                collapseFallbackTask?.cancel()
                collapseFallbackTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.35))
                    guard !Task.isCancelled, !expandedTarget else { return }
                    withAnimation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.84)) {
                        expanded = false
                    }
                }
            } else {
                collapseFallbackTask?.cancel()
                collapseFallbackTask = nil
                // The slot opens and closes on the SAME timing
                // curve as the lyric scroll itself, and the dots
                // only fade in or out.
                withAnimation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.84)) {
                    expanded = target
                }
            }
        }
    }
}


/// The pre-finale interlude pulse as three shape
/// layers animated by Core Animation. The scale and
/// side-dot positions follow the same cosine wave
/// the SwiftUI version sampled (rest 1.0, peak 1.20,
/// spacing 8 + 3.2 * wave, middle centre fixed at
/// 32.5), and each dot's opacity ramps to full white
/// in turn across the pre-finale span, exactly as
/// `lit` computed it. Animations are (re)built only
/// when the window, cycle or play state changes, or
/// when the live position jumps (a seek); the
/// per-frame timeline updates in between are no-ops,
/// so nothing on the main thread paces the pulse.
private struct PulseDotsView: UIViewRepresentable {
    var start: Double
    var finaleStart: Double
    var pulseCycle: Double
    var liveNow: Double
    var isPlaying: Bool

    func makeUIView(context: Context) -> PulseDotsUIView {
        PulseDotsUIView()
    }

    func updateUIView(_ view: PulseDotsUIView, context: Context) {
        view.update(start: start, finaleStart: finaleStart,
                    pulseCycle: pulseCycle, liveNow: liveNow,
                    isPlaying: isPlaying)
    }
}

private final class PulseDotsUIView: UIView {
    private let dots: [CAShapeLayer] = (0..<3).map { _ in CAShapeLayer() }
    private var builtStart: Double?
    private var builtFinaleStart: Double?
    private var builtCycle: Double?
    private var builtPlaying: Bool?
    private var syncLiveNow: Double = 0
    private var syncMediaTime: CFTimeInterval = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        for dot in dots {
            dot.path = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 11, height: 11), transform: nil)
            dot.bounds = CGRect(x: 0, y: 0, width: 11, height: 11)
            dot.fillColor = UIColor.white.cgColor
            dot.contentsScale = UIScreen.main.scale
            layer.addSublayer(dot)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func update(start: Double, finaleStart: Double, pulseCycle: Double,
                liveNow: Double, isPlaying: Bool) {
        let mediaNow = CACurrentMediaTime()
        let expected = (builtPlaying == true)
            ? syncLiveNow + (mediaNow - syncMediaTime)
            : syncLiveNow
        let needsBuild = builtStart != start
            || builtFinaleStart != finaleStart
            || builtCycle != pulseCycle
            || builtPlaying != isPlaying
            || abs(liveNow - expected) > 0.25
        guard needsBuild else { return }
        builtStart = start
        builtFinaleStart = finaleStart
        builtCycle = pulseCycle
        builtPlaying = isPlaying
        syncLiveNow = liveNow
        syncMediaTime = mediaNow

        let span = max(finaleStart - start, 0.1)
        let phase = min(max(liveNow - start, 0), span)
        let waveNow = 0.5 - 0.5 * cos(phase / pulseCycle * 2 * Double.pi)
        let scaleNow = 1.0 + 0.20 * waveNow
        let centresNow: [Double] = [13.5 - 3.2 * waveNow, 32.5, 51.5 + 3.2 * waveNow]

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (i, dot) in dots.enumerated() {
            dot.removeAllAnimations()
            dot.position = CGPoint(x: centresNow[i], y: 5.5)
            dot.transform = CATransform3DMakeScale(scaleNow, scaleNow, 1)
            let litNow = min(max(phase / span * 3 - Double(i), 0), 1)
            dot.opacity = Float(0.35 + 0.65 * litNow)
        }
        CATransaction.commit()

        guard isPlaying, liveNow < finaleStart else { return }
        let remaining = finaleStart - liveNow
        // One pulse cycle of the cosine wave, sampled
        // densely so linear interpolation between the
        // samples is indistinguishable from the curve.
        let samples = 60
        var scaleValues: [NSNumber] = []
        var leftValues: [NSNumber] = []
        var rightValues: [NSNumber] = []
        var keyTimes: [NSNumber] = []
        for k in 0...samples {
            let f = Double(k) / Double(samples)
            let wave = 0.5 - 0.5 * cos(f * 2 * Double.pi)
            scaleValues.append(NSNumber(value: 1.0 + 0.20 * wave))
            leftValues.append(NSNumber(value: 13.5 - 3.2 * wave))
            rightValues.append(NSNumber(value: 51.5 + 3.2 * wave))
            keyTimes.append(NSNumber(value: f))
        }
        // Begin in the past by the position inside the
        // current cycle, so the animation is already
        // at the right phase on its first frame.
        let cyclePhase = phase.truncatingRemainder(dividingBy: pulseCycle)
        let begin = mediaNow - cyclePhase
        // The repeat count must cover the part of
        // the cycle already elapsed as well as the
        // time left: the animation begins
        // cyclePhase in the past, so counting only
        // the remaining time ended it cyclePhase
        // before the finale and the dots froze
        // mid-pulse (the report: the dots sometimes
        // stop partway). With the elapsed part
        // included, the animation runs exactly to
        // the finale boundary, where the pulse is
        // back at rest.
        let repeats = Float((remaining + cyclePhase) / pulseCycle)
        for (i, dot) in dots.enumerated() {
            let scaleAnim = CAKeyframeAnimation(keyPath: "transform.scale")
            scaleAnim.values = scaleValues
            scaleAnim.keyTimes = keyTimes
            scaleAnim.duration = pulseCycle
            scaleAnim.beginTime = begin
            scaleAnim.repeatCount = repeats
            scaleAnim.fillMode = .forwards
            scaleAnim.isRemovedOnCompletion = false
            dot.add(scaleAnim, forKey: "pulseScale")

            if i != 1 {
                let posAnim = CAKeyframeAnimation(keyPath: "position.x")
                posAnim.values = i == 0 ? leftValues : rightValues
                posAnim.keyTimes = keyTimes
                posAnim.duration = pulseCycle
                posAnim.beginTime = begin
                posAnim.repeatCount = repeats
                posAnim.fillMode = .forwards
                posAnim.isRemovedOnCompletion = false
                dot.add(posAnim, forKey: "pulsePosition")
            }

            // Whitening: this dot reaches full white
            // when its third of the span completes.
            let litFullAt = start + span * Double(i + 1) / 3
            if liveNow < litFullAt {
                let litNow = min(max(phase / span * 3 - Double(i), 0), 1)
                let fade = CABasicAnimation(keyPath: "opacity")
                fade.fromValue = 0.35 + 0.65 * litNow
                fade.toValue = 1.0
                fade.duration = litFullAt - liveNow
                fade.beginTime = mediaNow
                fade.fillMode = .forwards
                fade.isRemovedOnCompletion = false
                dot.add(fade, forKey: "pulseLit")
            }
        }
    }
}

@available(iOS 18.0, macCatalyst 26.0, *)
private struct TranslationModifier: ViewModifier {
    var config: Any?
    var action: (TranslationSession) async -> Void
    func body(content: Content) -> some View {
        content.translationTask(config as? TranslationSession.Configuration) { session in
            await action(session)
        }
    }
}


private struct AnyViewModifier: ViewModifier {
    private let apply: (Content) -> AnyView
    init<M: ViewModifier>(_ modifier: M) {
        apply = { AnyView($0.modifier(modifier)) }
    }
    func body(content: Content) -> some View { apply(content) }
}

private struct EmptyModifier: ViewModifier {
    func body(content: Content) -> some View { content }
}


func needsTranslationText(_ text: String) -> Bool {
    if text.range(of: "[A-Za-z]{2,}", options: .regularExpression) != nil,
       !text.unicodeScalars.contains(where: { (0x3040...0x30FF).contains($0.value) }) {
        return true
    }
    return text.unicodeScalars.contains { scalar in
        (0xAC00...0xD7AF).contains(scalar.value) ||
        (0x1100...0x11FF).contains(scalar.value) ||
        (0x0400...0x04FF).contains(scalar.value) ||
        (0x4E00...0x9FFF).contains(scalar.value) && !text.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) }
    }
}

final class TranslationStore: ObservableObject {
    static let shared = TranslationStore()
    @Published var map: [Int: String] = [:]
}

/// Hand-written translations: a translation typed for a lyric line
/// in the per-track lyrics settings, saved per track
/// and shown ahead of the automatic translation.
/// Lines are keyed by their text (whitespace
/// collapsed), so a repeated chorus line shares one
/// translation, and a provider change that keeps the
/// same line text keeps its translation too. An
/// empty-string entry is an explicit blank: the line
/// shows no translation at all (its translation is
/// merged into the previous line, as official
/// translations often join two lyric lines into
/// one), while a missing key means the automatic
/// translation shows. Stored
/// as JSON in Documents, written atomically like the
/// library file and the Gemini break cache.
final class ManualTranslationStore: ObservableObject {
    static let shared = ManualTranslationStore()

    /// videoId -> line key -> translation text.
    @Published private(set) var entries: [String: [String: String]] = [:]

    private let fileURL: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        fileURL = (docs ?? URL(fileURLWithPath: NSTemporaryDirectory()))
            .appendingPathComponent("manual-translations.json")
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([String: [String: String]].self, from: data) {
            entries = decoded
        }
    }

    /// The key a lyric line is stored under: its text
    /// with runs of whitespace collapsed to one space.
    static func lineKey(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    func translation(videoId: String, lineText: String) -> String? {
        guard !videoId.isEmpty,
              let stored = entries[videoId]?[Self.lineKey(lineText)] else { return nil }
        let trimmed = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Whether the line is explicitly marked blank:
    /// an entry exists but is empty, so no translation
    /// (automatic included) is shown for it. A missing
    /// entry is not blank -- the automatic translation
    /// shows there.
    func isBlank(videoId: String, lineText: String) -> Bool {
        guard !videoId.isEmpty,
              let stored = entries[videoId]?[Self.lineKey(lineText)] else { return false }
        return stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Marks a line blank (stored as an empty string)
    /// or clears the mark, which removes the entry so
    /// the automatic translation shows again.
    func setBlank(_ blank: Bool, videoId: String, lineText: String) {
        guard !videoId.isEmpty else { return }
        let key = Self.lineKey(lineText)
        guard !key.isEmpty else { return }
        var trackEntries = entries[videoId] ?? [:]
        if blank {
            trackEntries[key] = ""
        } else {
            trackEntries.removeValue(forKey: key)
        }
        if trackEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = trackEntries
        }
        persist()
    }

    func count(videoId: String) -> Int {
        entries[videoId]?.count ?? 0
    }

    /// Saves one line's translation; an empty (or
    /// whitespace-only) text removes it, so the line
    /// falls back to the automatic translation.
    func set(_ text: String, videoId: String, lineText: String) {
        guard !videoId.isEmpty else { return }
        let key = Self.lineKey(lineText)
        guard !key.isEmpty else { return }
        var trackEntries = entries[videoId] ?? [:]
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            trackEntries.removeValue(forKey: key)
        } else {
            trackEntries[key] = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if trackEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = trackEntries
        }
        persist()
    }

    /// Applies a batch of line translations at once
    /// (the paste-in editor). Only the lines handed
    /// in are overwritten; every other saved line for
    /// the track stays as it was. An empty text is
    /// stored as an explicit blank (the line merged
    /// into the previous one), not a removal.
    func setMany(_ translations: [(lineText: String, text: String)], videoId: String) {
        guard !videoId.isEmpty, !translations.isEmpty else { return }
        var trackEntries = entries[videoId] ?? [:]
        for item in translations {
            let key = Self.lineKey(item.lineText)
            guard !key.isEmpty else { continue }
            let trimmed = item.text.trimmingCharacters(in: .whitespacesAndNewlines)
            trackEntries[key] = trimmed
        }
        if trackEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = trackEntries
        }
        persist()
    }

    /// Replaces a track's whole entry set at once
    /// (the editor's shift operations, which move
    /// many lines' translations together). Keys
    /// handed in are stored as they stand, explicit
    /// blanks included.
    func replaceTrackEntries(_ newEntries: [String: String], videoId: String) {
        guard !videoId.isEmpty else { return }
        if newEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = newEntries
        }
        persist()
    }

    func clear(videoId: String) {
        entries.removeValue(forKey: videoId)
        persist()
    }

    func applyBackup(_ newEntries: [String: [String: String]]) {
        entries = newEntries
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }
}

/// One line's hand-made correction to the synced
/// lyrics: the line
/// is deleted, its text is replaced, and/or the
/// interlude dots before it are suppressed. Every
/// field is optional; an edit with nothing set is
/// removed rather than stored.
struct CustomLyricEdit: Codable, Equatable {
    var deleted: Bool?
    var text: String?
    var hideDotsBefore: Bool?
    /// Hand-set start/end times in seconds. The line
    /// key still carries the ORIGINAL start time, so
    /// moving a line never orphans its own edit.
    /// Optional, so v17.13 records decode unchanged.
    var startTime: Double?
    var endTime: Double?
    /// A line the user added by hand (the + buttons
    /// in the editor, 2026-12-21): it has no
    /// provider line behind it, so it is stored
    /// under its own stable key ("added" + a UUID)
    /// with its text and start/end times in the
    /// fields above, and `insertAfter` remembers
    /// where in the editor it was inserted -- the
    /// line key of the row above it, an added
    /// line's key, or "" for before the first line.
    /// Display ignores the anchor and inserts the
    /// line by its start time, so a provider change
    /// that orphans the anchor never loses the
    /// line. Optional, so older records and
    /// backups decode unchanged.
    var added: Bool?
    var insertAfter: String?
    /// Hand-set part side, "leading" or
    /// "trailing"; nil leaves the side to the
    /// part data. Optional, so older records
    /// and backups decode unchanged.
    var partSide: String?

    var isEmpty: Bool {
        added != true
            && deleted != true
            && (text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            && hideDotsBefore != true
            && startTime == nil
            && endTime == nil
            && partSide == nil
    }
}

/// The synced lines after a track's custom edits
/// have been applied: deleted lines gone, corrected
/// text in place, positions renumbered from zero
/// (the scroller addresses lines by position), plus
/// the positions before which no interlude dots may
/// be generated and where each surviving line sat
/// in the original list (the editor maps its rows
/// through that).
struct AppliedCustomLyrics {
    var lines: [LyricLine]
    var hiddenDotsBefore: Set<Int>
    var sourceOffsets: [Int]
    /// Parallel to `lines`: the storage key where
    /// the line is one the user added by hand, nil
    /// for provider lines (whose sourceOffsets
    /// entry is -1 for added lines). The editor
    /// maps its added rows through this.
    var addedKeys: [String?]
}

/// Hand-made corrections to synced lyrics, stored
/// as JSON in Documents like the hand-written
/// translations. A line is keyed by its start time
/// (to the centisecond) and its original text, so a
/// repeated chorus line at a different time is a
/// different line and edits never bleed across
/// occurrences. If the provider or the lyrics
/// change and a key no longer matches any line, the
/// edit simply stops applying; nothing breaks.
final class CustomLyricsStore: ObservableObject {
    static let shared = CustomLyricsStore()

    /// videoId -> line key -> edit.
    @Published private(set) var entries: [String: [String: CustomLyricEdit]] = [:]

    private let fileURL: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        fileURL = (docs ?? URL(fileURLWithPath: NSTemporaryDirectory()))
            .appendingPathComponent("custom-lyrics.json")
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([String: [String: CustomLyricEdit]].self, from: data) {
            entries = decoded
        }
    }

    /// The key a synced line is stored under: its
    /// start time and its original text with runs of
    /// whitespace collapsed to one space. The time
    /// keeps repeated lines apart; the text keeps an
    /// edit from landing on a different line that
    /// merely shares the time after a provider
    /// change.
    static func lineKey(_ line: LyricLine) -> String {
        let time = String(format: "%.2f", line.time)
        let text = line.text.split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        return time + "\u{1}" + text
    }

    func edit(videoId: String, line: LyricLine) -> CustomLyricEdit? {
        guard !videoId.isEmpty else { return nil }
        return entries[videoId]?[Self.lineKey(line)]
    }

    func count(videoId: String) -> Int {
        entries[videoId]?.count ?? 0
    }

    func setDeleted(_ deleted: Bool, videoId: String, line: LyricLine) {
        update(videoId: videoId, line: line) { $0.deleted = deleted ? true : nil }
    }

    /// Saves a corrected text; empty, whitespace-only
    /// or unchanged text removes the correction, so
    /// the provider's line shows again.
    func setText(_ text: String, videoId: String, line: LyricLine) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        update(videoId: videoId, line: line) {
            $0.text = (trimmed.isEmpty || trimmed == line.text) ? nil : trimmed
        }
    }

    func setHideDotsBefore(_ hide: Bool, videoId: String, line: LyricLine) {
        update(videoId: videoId, line: line) { $0.hideDotsBefore = hide ? true : nil }
    }

    /// Saves a hand-set part side; nil removes
    /// the override, so the part data decides
    /// the side again.
    func setPartSide(_ side: LyricPartSide?, videoId: String, line: LyricLine) {
        update(videoId: videoId, line: line) { $0.partSide = side?.rawValue }
    }

    /// Saves a hand-set start time, rounded to the
    /// editor's 0.1s step; handing the original time
    /// back (within half a step) removes the
    /// override, so the provider's timing returns.
    func setStartTime(_ time: Double, videoId: String, line: LyricLine) {
        let rounded = (time * 10).rounded() / 10
        update(videoId: videoId, line: line) {
            $0.startTime = abs(rounded - line.time) < 0.05 ? nil : max(0, rounded)
        }
    }

    /// Same for the end time, against the end the
    /// editor derived for the untouched line.
    func setEndTime(_ time: Double, defaultEnd: Double,
                    videoId: String, line: LyricLine) {
        let rounded = (time * 10).rounded() / 10
        update(videoId: videoId, line: line) {
            $0.endTime = abs(rounded - defaultEnd) < 0.05 ? nil : max(0, rounded)
        }
    }

    /// This track's hand-added lines, oldest start
    /// first, as (storage key, edit) pairs.
    func addedLines(videoId: String) -> [(key: String, edit: CustomLyricEdit)] {
        (entries[videoId] ?? [:])
            .filter { $0.value.added == true }
            .map { (key: $0.key, edit: $0.value) }
            .sorted {
                let a = $0.edit.startTime ?? 0
                let b = $1.edit.startTime ?? 0
                return a != b ? a < b : $0.key < $1.key
            }
    }

    func addedEdit(videoId: String, key: String) -> CustomLyricEdit? {
        entries[videoId]?[key]
    }

    /// Creates an empty hand-added line at the
    /// given times and returns its storage key.
    /// The text starts empty; an added line with
    /// no text yet is kept in the editor but not
    /// shown in the lyrics until it has words.
    @discardableResult
    func addLine(videoId: String, insertAfter: String,
                 startTime: Double, endTime: Double) -> String {
        let key = "added\u{1}" + UUID().uuidString
        guard !videoId.isEmpty else { return key }
        var trackEntries = entries[videoId] ?? [:]
        trackEntries[key] = CustomLyricEdit(
            text: "", startTime: max(0, startTime),
            endTime: max(max(0, startTime) + 0.1, endTime),
            added: true, insertAfter: insertAfter)
        entries[videoId] = trackEntries
        persist()
        return key
    }

    func setAddedText(_ text: String, videoId: String, key: String) {
        update(videoId: videoId, key: key) {
            $0.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    func setAddedStartTime(_ time: Double, videoId: String, key: String) {
        update(videoId: videoId, key: key) {
            $0.startTime = max(0, (time * 10).rounded() / 10)
        }
    }

    func setAddedEndTime(_ time: Double, videoId: String, key: String) {
        update(videoId: videoId, key: key) {
            $0.endTime = max(0, (time * 10).rounded() / 10)
        }
    }

    func setAddedHideDotsBefore(_ hide: Bool, videoId: String, key: String) {
        update(videoId: videoId, key: key) {
            $0.hideDotsBefore = hide ? true : nil
        }
    }

    func setAddedPartSide(_ side: LyricPartSide?, videoId: String, key: String) {
        update(videoId: videoId, key: key) {
            $0.partSide = side?.rawValue
        }
    }

    /// Deleting an added line removes its record
    /// outright; there is no provider line to
    /// fall back to.
    func removeAddedLine(videoId: String, key: String) {
        guard var trackEntries = entries[videoId] else { return }
        trackEntries.removeValue(forKey: key)
        if trackEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = trackEntries
        }
        persist()
    }

    private func update(videoId: String, line: LyricLine,
                        _ change: (inout CustomLyricEdit) -> Void) {
        update(videoId: videoId, key: Self.lineKey(line), change)
    }

    private func update(videoId: String, key: String,
                        _ change: (inout CustomLyricEdit) -> Void) {
        guard !videoId.isEmpty else { return }
        var trackEntries = entries[videoId] ?? [:]
        var edit = trackEntries[key] ?? CustomLyricEdit()
        change(&edit)
        if edit.isEmpty {
            trackEntries.removeValue(forKey: key)
        } else {
            trackEntries[key] = edit
        }
        if trackEntries.isEmpty {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = trackEntries
        }
        persist()
    }

    func clear(videoId: String) {
        entries.removeValue(forKey: videoId)
        persist()
    }

    func applyBackup(_ newEntries: [String: [String: CustomLyricEdit]]) {
        entries = newEntries
        persist()
    }

    /// This track's edits applied to its synced
    /// lines, ready for display.
    func applied(lines: [LyricLine], videoId: String) -> AppliedCustomLyrics {
        Self.apply(lines: lines, edits: entries[videoId] ?? [:])
    }

    /// The pure application step, shared by the
    /// display and the editor's preview of where
    /// dots would be generated. A corrected line
    /// loses its syllable timing and AI breaks: both
    /// were measured against the original text and
    /// would highlight and fold the new text in the
    /// wrong places.
    static func apply(lines: [LyricLine],
                      edits: [String: CustomLyricEdit]) -> AppliedCustomLyrics {
        // One surviving row before renumbering: the
        // line as displayed, the untouched line
        // behind it (for the timing pass), its edit,
        // where it sat in the provider list (-1 for
        // a hand-added line) and its storage key
        // when hand-added.
        struct Row {
            var line: LyricLine
            var original: LyricLine
            var edit: CustomLyricEdit?
            var sourceOffset: Int
            var addedKey: String?
            var sequence: Int
            var effectiveStart: Double {
                edit?.startTime ?? original.time
            }
        }
        var rows: [Row] = []
        for (offset, line) in lines.enumerated() {
            let edit = edits[lineKey(line)]
            if edit?.deleted == true { continue }
            var applied = line
            if let text = edit?.text?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !text.isEmpty, text != line.text {
                applied.text = text
                applied.syllables = nil
                applied.aiBreaks = []
            }
            if let raw = edit?.partSide,
               let side = LyricPartSide(rawValue: raw) {
                applied.partSideOverride = side
            }
            rows.append(Row(line: applied, original: line, edit: edit,
                            sourceOffset: offset, addedKey: nil,
                            sequence: offset))
        }
        // Hand-added lines join by their start time,
        // wherever their editor anchor pointed: the
        // anchor is editor bookkeeping only, so a
        // provider change cannot lose the line. One
        // with no text yet stays out of the lyrics
        // (it would highlight a blank row) until
        // words are typed in the editor.
        let added = edits
            .filter { $0.value.added == true && $0.value.deleted != true }
            .sorted {
                let a = $0.value.startTime ?? 0
                let b = $1.value.startTime ?? 0
                return a != b ? a < b : $0.key < $1.key
            }
        for (addedIndex, pair) in added.enumerated() {
            let text = (pair.value.text ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let start = max(0, pair.value.startTime ?? 0)
            var synthetic = LyricLine(index: 0, time: start, text: text)
            if let raw = pair.value.partSide,
               let side = LyricPartSide(rawValue: raw) {
                synthetic.partSideOverride = side
            }
            rows.append(Row(line: synthetic, original: synthetic,
                            edit: pair.value, sourceOffset: -1,
                            addedKey: pair.key,
                            sequence: lines.count + addedIndex))
        }
        // Time order, stable on ties: a provider
        // line keeps its place ahead of an added
        // line starting at the same instant.
        rows.sort {
            $0.effectiveStart != $1.effectiveStart
                ? $0.effectiveStart < $1.effectiveStart
                : $0.sequence < $1.sequence
        }
        var result: [LyricLine] = []
        var hidden: Set<Int> = []
        var sourceOffsets: [Int] = []
        var addedKeys: [String?] = []
        var originals: [LyricLine] = []
        var timingEdits: [CustomLyricEdit?] = []
        for row in rows {
            var applied = row.line
            if row.edit?.hideDotsBefore == true {
                hidden.insert(result.count)
            }
            applied.index = result.count
            result.append(applied)
            sourceOffsets.append(row.sourceOffset)
            addedKeys.append(row.addedKey)
            originals.append(row.original)
            timingEdits.append(row.edit)
        }
        applyTiming(&result, originals: originals, edits: timingEdits)
        return AppliedCustomLyrics(lines: result,
                                   hiddenDotsBefore: hidden,
                                   sourceOffsets: sourceOffsets,
                                   addedKeys: addedKeys)
    }

    /// Start/end overrides, clamped so the flow can
    /// never invert: starts stay at or after zero and
    /// strictly after the previous surviving line's
    /// start (the focus scan takes the last item
    /// whose start has passed, so an earlier or equal
    /// start would swallow the line before), and an
    /// end stays at least 0.1s after its start. An
    /// end may run past the next line's start: that
    /// is an overlapping line, and both highlight
    /// together until the earlier end passes.
    /// Syllable
    /// timing follows the line: a pure start move
    /// shifts every syllable by the same amount, and
    /// an end override stretches or squeezes them
    /// proportionally between the new start and end,
    /// so the sweep keeps tracking the singing.
    private static func applyTiming(_ result: inout [LyricLine],
                                    originals: [LyricLine],
                                    edits: [CustomLyricEdit?]) {
        var previousStart: Double? = nil
        var previousMoved = false
        for index in result.indices {
            let original = originals[index]
            let edit = edits[index]
            var start = max(0, edit?.startTime ?? original.time)
            // Only an override can invert the flow;
            // untouched lines keep the provider's
            // times exactly, even where they tie.
            if let previousStart, start <= previousStart,
               edit?.startTime != nil || previousMoved {
                start = previousStart + 0.1
            }
            result[index].time = start
            previousStart = start
            previousMoved = edit?.startTime != nil
            guard edit?.startTime != nil || edit?.endTime != nil else {
                continue
            }
            // No upper clamp against the next line:
            // an end past its start is an overlap,
            // sung and highlighted alongside it.
            let end = edit?.endTime.map { max(start + 0.1, $0) }
            result[index].endTime = end
            guard let syllables = result[index].syllables,
                  let last = syllables.last else { continue }
            let originalEnd = last.time + last.duration
            if let end, originalEnd > original.time {
                let scale = (end - start) / (originalEnd - original.time)
                result[index].syllables = syllables.map { syllable in
                    LyricSyllable(
                        time: start + (syllable.time - original.time) * scale,
                        duration: syllable.duration * scale,
                        text: syllable.text)
                }
            } else {
                let shift = start - original.time
                if shift != 0 {
                    result[index].syllables = syllables.map { syllable in
                        LyricSyllable(time: syllable.time + shift,
                                      duration: syllable.duration,
                                      text: syllable.text)
                    }
                }
            }
        }
    }

    /// The positions in an applied line list before
    /// which interlude dots would be generated if
    /// nothing suppressed them -- the same condition
    /// the scroller's flow uses (intro of 5s or more;
    /// after a line, 5s of silence past the sung end
    /// with syllable timing, else an 8s start-to-start
    /// gap). The editor shows its hide-dots toggle
    /// exactly on these lines, so the toggle never
    /// sits somewhere it could not take effect, and
    /// hiding the dots does not make the toggle
    /// itself vanish.
    static func dotsWouldGenerateBefore(_ lines: [LyricLine]) -> Set<Int> {
        var positions: Set<Int> = []
        if let first = lines.first, first.time >= 5 {
            positions.insert(0)
        }
        for index in lines.indices where index + 1 < lines.count {
            let line = lines[index]
            let next = lines[index + 1]
            let generates: Bool
            if let endTime = line.endTime {
                generates = next.time - endTime >= 5
            } else if let syllables = line.syllables, let last = syllables.last {
                generates = next.time - (last.time + last.duration) >= 5
            } else {
                generates = next.time - line.time >= 8
            }
            if generates {
                positions.insert(index + 1)
            }
        }
        return positions
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }
}


/// The shareable picture itself: the lyrics-mode
/// background filling the frame (frozen, so the
/// render is one still frame of it) and the
/// translucent card centred on it.
private struct LyricCardExportView: View {
    var texts: [String]
    var title: String
    var artist: String
    var artwork: UIImage?
    var player: PlayerController

    var body: some View {
        ZStack {
            PlayerBackgroundView(
                clock: player.clock,
                palette: player.backgroundPalette,
                dominantColor: player.dominantColor,
                fallbackImage: player.backgroundImage,
                trackId: player.currentTrack?.videoId ?? "",
                softened: false,
                animationsPaused: true
            )
            LyricCardView(texts: texts, title: title,
                          artist: artist, artwork: artwork)
                .frame(width: 440)
                .shadow(color: .black.opacity(0.35), radius: 24, y: 10)
        }
        .clipped()
    }
}

private struct LyricCardView: View {
    var texts: [String]
    var title: String
    var artist: String
    var artwork: UIImage?

    private var lyricSize: CGFloat {
        let longest = texts.map(\.count).max() ?? 0
        if texts.count > 6 || longest > 26 { return 21 }
        if texts.count > 4 || longest > 18 { return 25 }
        return 30
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: lyricSize * 0.42) {
                ForEach(Array(texts.enumerated()), id: \.offset) { _, text in
                    Text(text)
                        .font(.system(size: lyricSize, weight: .bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(22)
            Divider().overlay(Color.white.opacity(0.22))
            HStack(spacing: 14) {
                Group {
                    if let artwork {
                        Image(uiImage: artwork)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color.white.opacity(0.18)
                    }
                }
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(artist)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                    Text("LyricFlow")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer(minLength: 0)
            }
            .padding(18)
        }
        // Translucent, so the lyrics-mode
        // background shows through the card; the
        // thin material and the light wash keep
        // the white text readable over bright
        // pools, and the hairline edge keeps the
        // card's shape over dark ones.
        .background(Color.black.opacity(0.16))
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Color.white.opacity(0.20)))
    }
}

private struct LyricCardActivityView: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController,
                                context: Context) {}
}

/// The lyric card image as a share item with
/// link metadata, so the system share sheet
/// shows its stock preview header (jacket and
/// title) above the destinations.
private final class LyricCardShareItem: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let title: String
    private let artist: String
    private let artwork: UIImage?

    init(image: UIImage, title: String, artist: String,
         artwork: UIImage?) {
        self.image = image
        self.title = title
        self.artist = artist
        self.artwork = artwork
        super.init()
    }

    func activityViewControllerPlaceholderItem(
        _ activityViewController: UIActivityViewController) -> Any {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        title
    }

    func activityViewControllerLinkMetadata(
        _ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = artist.isEmpty ? title : "\(title) - \(artist)"
        metadata.iconProvider = NSItemProvider(object: artwork ?? image)
        return metadata
    }
}
