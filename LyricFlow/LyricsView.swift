import SwiftUI
import UIKit
import Combine
import NaturalLanguage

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
    var onSeek: (Double) -> Void

    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"

    @State private var backgroundAnimated: Bool = false

    // The lyrics screen is intentionally dark in both appearance modes (like Apple Music lyrics).
    private let lyricsTextColor = Color.white

    var body: some View {
        ZStack {
            backgroundView
            content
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
                if let track = track, let url = track.thumbnailURL {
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
                syncedView(lines: synced, provider: result.provider, composer: result.composer)
            } else if let plain = result.plainLines {
                plainView(lines: plain, provider: result.provider)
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
                .init(color: .black, location: 0.93),
                .init(color: .clear, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func syncedView(lines: [LyricLine], provider: String, composer: String?) -> some View {
        SyncedLyricsScroller(
            lines: lines,
            provider: provider,
            composer: composer,
            player: player,
            durationSeconds: track?.durationSeconds != nil ? Double(track!.durationSeconds) : 0,
            onSeek: onSeek
        )
        .equatable()
        .id(track?.videoId ?? "")
    }

    private func plainView(lines: [String], provider: String) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: fontSize * 0.8) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: fontSize, weight: AppSettings.fontWeight(for: lyricWeightName(for: line, base: fontWeightName))))
                            .foregroundStyle(lyricsTextColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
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
                    .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Synced lyrics scroller (plain ScrollView, like the real app)
//
// A regular ScrollView whose content is scrolled with scrollTo
// when the active line changes: the previous line is anchored to
// the top and the active line sits directly below it. Real layout
// heights drive everything -- no offset arithmetic, no estimated
// geometry -- so rows can never overlap or jump. The list itself
// never observes the playback clock: a guarded onReceive updates
// the follow position only when the active line actually changes,
// the karaoke sweep lives in a small leaf view that observes the
// player on its own, and the interlude dots do the same. While
// the user drags, the follow is suspended; a few seconds after
// the drag ends it scrolls back to the active line.

/// Characters that advance the sweep: everything except
/// whitespace, which has no glyph for the highlight to cross.
private func sweepCharCount(_ text: String) -> Double {
    Double(text.filter { !$0.isWhitespace }.count)
}

/// Latin glyphs read visibly thinner than Japanese glyphs at
/// the same nominal weight (the user's note), so a mostly-English
/// line renders one weight step heavier than the setting. Used
/// for both the SwiftUI font and the TextKit row measurement so
/// the two never disagree.
private func lyricWeightName(for text: String, base: String) -> String {
    var latin = 0
    var other = 0
    for scalar in text.unicodeScalars {
        let v = scalar.value
        if (v >= 0x41 && v <= 0x5A) || (v >= 0x61 && v <= 0x7A) || (v >= 0xC0 && v <= 0x24F) {
            latin += 1
        } else if v > 0x7F {
            other += 1
        }
    }
    guard latin > 0, latin >= other else { return base }
    switch base {
    case "regular": return "medium"
    case "medium": return "semibold"
    default: return "bold"
    }
}

private func lyricUIFont(fontSize: Double, weightName: String) -> UIFont {
    let weight: UIFont.Weight
    switch weightName {
    case "semibold": weight = .semibold
    case "regular": weight = .regular
    case "bold": weight = .bold
    default: weight = .medium
    }
    return UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight)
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
/// Silences come in two tiers (the user's rule: a sung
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
/// の？ — the user's report) reads terribly. Whatever
/// path produced the rows, an orphan tail like that is
/// replaced by the word-balanced split of the whole
/// line, provided the balanced split does not itself
/// end in an orphan.
/// Never break immediately BEFORE a particle (the
/// user's screenshot: あの人 / はあんなに出来るのに —
/// the は belongs with the row above). If a row starts
/// with a particle, the particle moves up to the end of
/// the previous row, provided that row still fits;
/// two-character particles （から・まで・でも・のに
/// etc.) move as a unit.
private func particleFixed(_ rows: [String], font: UIFont, effectiveWidth: CGFloat) -> [String] {
    guard rows.count > 1 else { return rows }
    let singles: Set<Character> = ["は", "が", "を", "に", "へ", "と", "も", "の", "か", "ね", "よ", "な", "わ", "や", "だ", "で", "て", "し"]
    let doubles: Set<String> = ["から", "まで", "より", "だけ", "しか", "でも", "けど", "のに", "ので", "ても", "とも", "には", "では", "とは"]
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
    // Repair triggers: an orphan tail of one or two
    // characters, or any break that falls INSIDE a word
    // (精一杯 split as 精 / 一杯, あなた split as
    // あ / なた — the user's screenshots). Either one
    // replaces the rows with the word-balanced split,
    // provided that split is itself clean.
    let orphanTail = rows.count > 1 && (rows.last.map { sweepCharCount($0) <= 2 } ?? false)
    guard orphanTail || breaksMidWord(rows: rows, text: text),
          let balanced = wordBalancedRows(text: text, font: font, effectiveWidth: effectiveWidth),
          balanced.count > 1, let balancedLast = balanced.last, sweepCharCount(balancedLast) > 2,
          !breaksMidWord(rows: balanced, text: text)
    else { return rows }
    return balanced
}

/// True when any row break falls inside a word rather
/// than on a word boundary (NLTokenizer segmentation).
/// Rows always tile the line text, so cumulative row
/// lengths give the break offsets; a break touching a
/// space counts as clean.
private func breaksMidWord(rows: [String], text: String) -> Bool {
    guard rows.count > 1, rows.joined() == text else { return false }
    let tokenizer = NLTokenizer(unit: .word)
    tokenizer.string = text
    var boundaries = Set<Int>()
    tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
        boundaries.insert(text.distance(from: text.startIndex, to: range.lowerBound))
        boundaries.insert(text.distance(from: text.startIndex, to: range.upperBound))
        return true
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
/// 不自由の海を自由に泳い / でる (the user's example).
/// A break right after a strong particle (を・は・が・
/// と・へ・も) wins ties. Returns nil when the tokenizer
/// cannot segment the text, so the caller can fall back
/// to plain TextKit folding.
private func wordBalancedRows(text: String, font: UIFont, effectiveWidth: CGFloat) -> [String]? {
    let tokenizer = NLTokenizer(unit: .word)
    tokenizer.string = text
    var tokens: [String] = []
    tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
        tokens.append(String(text[range]))
        return true
    }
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

/// A lyric line's wrapped rows. With syllable data the
/// rows break at phrase boundaries (see phraseSegments);
/// a phrase longer than a row on its own is folded with
/// TextKit.
private func wrappedRows(text: String, syllables: [LyricSyllable]?, maxWidth: CGFloat, fontSize: Double, weightName: String) -> [String] {
    guard maxWidth > 0, !text.isEmpty else { return [text] }
    let font = lyricUIFont(fontSize: fontSize, weightName: weightName)
    let effectiveWidth = max(maxWidth - 6, 1)
    let (segments, forcedBreaks) = phraseSegments(text: text, syllables: syllables)
    guard segments.count > 1 else {
        let single = wordBalancedRows(text: text, font: font, effectiveWidth: effectiveWidth)
            ?? textKitRows(text: text, font: font, effectiveWidth: effectiveWidth)
        return particleFixed(widowFixed(single, text: text, font: font, effectiveWidth: effectiveWidth), font: font, effectiveWidth: effectiveWidth)
    }
    func width(of string: String) -> CGFloat {
        (string as NSString).size(withAttributes: [.font: font]).width
    }
    // Forced breaks only bite when the line actually
    // wraps: a line that fits on one row stays one row.
    let needsWrap = width(of: text) > effectiveWidth
    var rows: [String] = []
    var current = ""
    for range in segments {
        let segment = (text as NSString).substring(with: range)
        if segment.isEmpty { continue }
        if needsWrap, forcedBreaks.contains(range.location), !current.isEmpty {
            rows.append(current)
            current = ""
        }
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
private func wrappedRowGlyphs(text: String, syllables: [LyricSyllable]?, maxWidth: CGFloat, fontSize: Double, weightName: String) -> [RowLayout] {
    guard maxWidth > 0, !text.isEmpty else { return [RowLayout(text: text, width: 0, glyphs: [])] }
    let font = lyricUIFont(fontSize: fontSize, weightName: weightName)
    let rows = wrappedRows(text: text, syllables: syllables, maxWidth: maxWidth, fontSize: fontSize, weightName: weightName)
    var result: [RowLayout] = []
    var countable = 0
    for rowText in rows {
        let storage = NSTextStorage(string: rowText, attributes: [.font: font])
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
    var provider: String
    var composer: String? = nil
    var player: PlayerController
    var durationSeconds: Double
    var onSeek: (Double) -> Void

    static func == (lhs: SyncedLyricsScroller, rhs: SyncedLyricsScroller) -> Bool {
        lhs.provider == rhs.provider
            && lhs.composer == rhs.composer
            && lhs.lines.count == rhs.lines.count
            && lhs.lines.first?.time == rhs.lines.first?.time
            && lhs.lines.last?.time == rhs.lines.last?.time
            && lhs.durationSeconds == rhs.durationSeconds
            && lhs.player === rhs.player
    }

    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "semibold"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0

    @State private var followPos: Int = 0
    /// The scroll cascade (the real app's motion, copied
    /// wholesale at the user's request, 2026-12-08): on
    /// a focus change the scroll does NOT move yet.
    /// Instead every flow item travels the jump distance
    /// itself, on the scroll's own curve, delayed by its
    /// distance from the new focus — each line runs the
    /// same path time-shifted, so the stack momentarily
    /// compresses like the original. When every item
    /// has arrived, the scroll is applied underneath
    /// them, landing exactly where they already are.
    /// Driven by ONE clock (cascadeElapsed, ticked by
    /// cascadeTask) — the first attempt let the instant
    /// scrollTo and the per-item offset animations run
    /// on separate clocks, and the lines tore through
    /// each other (the user's report: 挙動がおかしい).
    @State private var cascadeElapsed: Double? = nil
    @State private var cascadeDelta: CGFloat = 0
    @State private var cascadeTarget: Int = 0
    @State private var cascadeTask: Task<Void, Never>? = nil
    @State private var interacting: Bool = false
    @State private var settleTask: Task<Void, Never>? = nil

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
        if let first = lines.first, first.time >= 5 {
            result.append(FlowItem(id: nextId, lineIndex: nil, start: 0, dotsEnd: first.time))
            nextId += 1
        }
        for line in lines {
            result.append(FlowItem(id: nextId, lineIndex: line.index, start: line.time, dotsEnd: 0))
            nextId += 1
            if line.index + 1 < lines.count, let dotsStart = interludeStart(after: line.index) {
                let next = lines[line.index + 1]
                result.append(FlowItem(id: nextId, lineIndex: nil, start: dotsStart, dotsEnd: next.time))
                nextId += 1
            }
        }
        // Credits line: after the last line's sung end, the small
        // "作成：composer" row takes the focus slot and stays
        // highlighted for however much outro remains.
        if let composer, !composer.isEmpty, !lines.isEmpty {
            result.append(FlowItem(id: nextId, lineIndex: nil, start: creditsStart, dotsEnd: 0, isCredits: true))
            nextId += 1
        }
        return result
    }

    /// When the last line's sung part ends: the last syllable's
    /// end with syllable timing, otherwise a nominal line span.
    private var creditsStart: Double {
        guard let last = lines.last else { return 0 }
        if let syllables = last.syllables, let lastSyllable = syllables.last {
            return lastSyllable.time + lastSyllable.duration
        }
        return last.time + 3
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

    /// One flow item's vertical advance: a line takes
    /// its wrapped row count times the single-row height
    /// plus the inter-line spacing; the dots slot and
    /// the credits take exactly one row.
    private func advance(of item: FlowItem, contentWidth: CGFloat) -> CGFloat {
        if let lineIndex = item.lineIndex {
            let line = lines[lineIndex]
            let rows = wrappedRows(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: lyricWeightName(for: line.text, base: fontWeightName)).count
            return CGFloat(rows) * (focusSlotHeight - spacing) + spacing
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
    /// its scroll instantly: the items snap the last of
    /// their travel as the scroll lands where they were
    /// heading. Called when the cascade completes, when
    /// a new focus change supersedes it, and when the
    /// user grabs the list mid-flight.
    private func finishCascade(proxy: ScrollViewProxy, flow: [FlowItem]) {
        cascadeTask?.cancel()
        cascadeTask = nil
        guard cascadeElapsed != nil else { return }
        cascadeElapsed = nil
        if flow.indices.contains(cascadeTarget) {
            proxy.scrollTo(flow[cascadeTarget].id, anchor: .top)
        }
        cascadeDelta = 0
    }

    /// The line the focus sits on, if it sits on a line.
    private var focusLineIndex: Int? {
        let flow = items
        guard flow.indices.contains(followPos) else { return nil }
        return flow[followPos].lineIndex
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
    /// whole interlude (the user's report: the dots must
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
    /// Scroll easing with a clear speed profile (the user's
    /// request): a fast launch and a long, soft landing, instead
    /// of the near-linear spring used before. Used for every
    /// follow scroll and for the settle-back after a manual drag.
    private var scrollAnimation: Animation {
        .timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.85)
    }

    private var focusSlotHeight: CGFloat {
        let weight: UIFont.Weight
        switch fontWeightName {
        case "semibold": weight = .semibold
        case "regular": weight = .regular
        default: weight = .medium
        }
        let lineHeight = UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight).lineHeight
        return lineHeight + spacing
    }

    var body: some View {
        let flow = items
        return VStack(spacing: 0) {
            GeometryReader { geo in
                let contentWidth = max(geo.size.width - 24, 0)
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(flow.indices, id: \.self) { pos in
                            let item = flow[pos]
                            CascadeItem(elapsed: cascadeElapsed, delta: cascadeDelta, distance: pos - cascadeTarget) {
                            Group {
                                if let lineIndex = item.lineIndex {
                                    lineView(line: lines[lineIndex], contentWidth: contentWidth)
                                        .padding(.bottom, spacing)
                                        .onTapGesture {
                                            endInteractionNow()
                                            onSeek(lines[lineIndex].time)
                                        }
                                } else if item.isCredits {
                                    creditsView(pos: pos)
                                        .padding(.bottom, spacing)
                                } else {
                                    InterludeDotsView(player: player, start: item.start, end: item.dotsEnd, fullHeight: focusSlotHeight - spacing, spacing: spacing)
                                }
                            }
                            .id(item.id)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    // Enough trailing space that even the LAST
                    // line can be scrolled up to the fixed focus
                    // slot: without it the scroll range runs out
                    // near the end of the song and the active line
                    // stops below its pinned position.
                    .padding(.bottom, max(geo.size.height - focusSlotHeight, 60))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .mask(edgeFadeMask)
                .contentMargins(.top, focusSlotHeight, for: .scrollContent)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { _ in
                            settleTask?.cancel()
                            finishCascade(proxy: proxy, flow: flow)
                            interacting = true
                        }
                        .onEnded { _ in
                            scheduleSettle(proxy: proxy, flow: flow)
                        }
                )
                .onAppear {
                    followPos = focusPos(for: player.currentTime + offset, in: flow)
                    proxy.scrollTo(flow[followPos].id, anchor: .top)
                }
                .onChange(of: followPos) { oldValue, newValue in
                    guard !interacting, flow.indices.contains(newValue) else { return }
                    if abs(newValue - oldValue) <= 2 {
                        // Settle any cascade still in
                        // flight, then start the new one.
                        // The travel distance is the exact
                        // sum of the advances of the items
                        // passed.
                        finishCascade(proxy: proxy, flow: flow)
                        cascadeDelta = cascadeAdvance(from: oldValue, to: newValue, in: flow, contentWidth: contentWidth)
                        cascadeTarget = newValue
                        if cascadeDelta != 0 {
                            cascadeElapsed = 0
                            cascadeTask = Task { @MainActor in
                                let start = Date()
                                while !Task.isCancelled {
                                    let elapsed = Date().timeIntervalSince(start)
                                    if elapsed >= 0.72 { break }
                                    cascadeElapsed = elapsed
                                    try? await Task.sleep(for: .milliseconds(16))
                                }
                                if !Task.isCancelled {
                                    finishCascade(proxy: proxy, flow: flow)
                                }
                            }
                        }
                    } else {
                        finishCascade(proxy: proxy, flow: flow)
                        proxy.scrollTo(flow[newValue].id, anchor: .top)
                    }
                }
            }
            .onReceive(player.$currentTime) { t in
                let f = focusPos(for: t + offset, in: flow)
                if f != followPos && !interacting {
                    followPos = f
                }
            }
            if showProvider {
                Text("Lyrics: \(provider)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.bottom, 8)
            }
            }
        }
    }

    private var edgeFadeMask: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .black, location: 0.07),
                .init(color: .black, location: 0.93),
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
        guard index + 1 < lines.count else { return nil }
        let line = lines[index]
        let next = lines[index + 1]
        if let syllables = line.syllables, let last = syllables.last {
            let sungEnd = last.time + last.duration
            return next.time - sungEnd >= 5 ? sungEnd : nil
        }
        let span = next.time - line.time
        return span >= 8 ? line.time + span * 0.5 : nil
    }

    private func lineEnd(at index: Int) -> Double {
        // If an interlude follows this line, its sweep completes
        // exactly when the dots take over.
        if let dotsStart = interludeStart(after: index) {
            return dotsStart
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

    private func scheduleSettle(proxy: ScrollViewProxy, flow: [FlowItem]) {
        settleTask?.cancel()
        settleTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if Task.isCancelled { return }
            interacting = false
            followPos = focusPos(for: player.currentTime + offset, in: items)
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
        let isCurrent = pos == followPos
        let distance = abs(pos - followPos)
        // While the user is scrolling by hand (and
        // during the settle window after), the blur comes
        // off entirely so the lines they're browsing stay
        // readable — the user's request.
        let blurRadius: CGFloat = (isCurrent || interacting) ? 0 : min(1.5 + CGFloat(distance - 1) * 0.5, 3.0)
        let baseOpacity: Double = isCurrent ? 1.0 : max(0.37 - Double(distance - 1) * 0.03, 0.2)
        return Text("作成：\(composer ?? "")")
            .font(.system(size: CGFloat(fontSize) * 0.7, weight: AppSettings.fontWeight(for: fontWeightName)))
            .foregroundStyle(Color.white)
            .opacity(baseOpacity)
            .blur(radius: blurRadius)
            .animation(.easeInOut(duration: 0.3), value: followPos)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func lineView(line: LyricLine, contentWidth: CGFloat) -> some View {
        let weightName = lyricWeightName(for: line.text, base: fontWeightName)
        // The sweep belongs to the CLOCK, not to the scroll:
        // a line whose singing time has come renders its
        // sweep even while it is still rising into the focus
        // slot, and even while follow is suspended after a
        // manual scroll — the user asked for the next line
        // to already be highlighting as it comes up.
        let adjustedNow = player.currentTime + offset
        let singingNow = adjustedNow >= line.time && adjustedNow < lineEnd(at: line.index)
        let isCurrent = line.index == focusLineIndex || singingNow
        var rawDistance = abs(line.index - referenceLineIndex)
        if focusLineIndex == nil, line.index == referenceLineIndex {
            // The line just before the dots/credits: it has
            // finished, so it takes the passed-line distance
            // instead of staying at active distance 0.
            rawDistance = max(rawDistance, 1)
        }
        let distance = isCurrent ? 0 : rawDistance
        // While the user is scrolling by hand (and
        // during the settle window after), the blur comes
        // off entirely so the lines they're browsing stay
        // readable — the user's request.
        let blurRadius: CGFloat = (isCurrent || interacting) ? 0 : min(1.5 + CGFloat(distance - 1) * 0.5, 3.0)
        let baseOpacity: Double = isCurrent ? 1.0 : max(0.37 - Double(distance - 1) * 0.03, 0.2)
        let scale: CGFloat = isCurrent ? 1.05 : max(1.0 - CGFloat(distance) * 0.015, 0.95)
        // The highlight FADES out instead of snapping
        // off (the user's request, 2026-12-08): the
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
        let showSweep = isCurrent || line.index == previousIndex
        let base = ZStack(alignment: .leading) {
            // Inactive lines render through the SAME
            // phrase-aware rows as the active line, so
            // a line's folding never changes when it
            // becomes active (the sudden re-wrap while
            // scrolling came from SwiftUI's own
            // wrapping disagreeing with the sweep's
            // TextKit rows).
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(wrappedRows(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: weightName).enumerated()), id: \.offset) { _, row in
                    Text(row)
                        .foregroundStyle(Color.white)
                }
            }
            .opacity(isCurrent ? 0 : 1)
            if showSweep {
                ActiveSweepLine(player: player, line: line, end: lineEnd(at: line.index), contentWidth: contentWidth, fontSize: fontSize, fontWeightName: weightName)
                    .opacity(isCurrent ? 1 : 0)
            }
        }
        .animation(.easeInOut(duration: 0.45), value: followPos)
        .font(.system(size: CGFloat(fontSize), weight: AppSettings.fontWeight(for: weightName)))
        .opacity(baseOpacity)
        .blur(radius: blurRadius)
        .scaleEffect(scale, anchor: .leading)
        .animation(.easeInOut(duration: 0.3), value: followPos)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Waiting lines — the ones still to come, below
        // the active line — ride a gentle travelling wave
        // (the user's request). It is a render-only
        // offset: it never touches the layout, the scroll
        // position, or the lines' blur and opacity.
        if !isCurrent, line.index > referenceLineIndex, rawDistance <= 6 {
            // The moment (in playback time) the focused
            // line became active — when the list scrolled.
            let focusedMoment: Double = {
                guard items.indices.contains(followPos) else { return -1 }
                return items[followPos].start - offset
            }()
            return AnyView(
                WaitingWave(player: player, distance: rawDistance, interacting: interacting, focusMoment: focusedMoment) {
                    base
                }
            )
        }
        return AnyView(base)
    }
}

/// A gentle travelling wave for the waiting lyric lines.
/// The phase steps with each line's distance below the
/// active line, so a slow ripple runs down the stack. The
/// clock ticks twice a second and the offset animates
/// between ticks, so the motion is continuous without
/// re-rendering the lines at frame rate.
///
/// The wave lives ONLY in the short window right after
/// the list actually scrolls to a new line (the user's
/// rule: 歌詞が同期歌詞でスクロールされた時だけ). The
/// first version ran it for the whole time a song was
/// playing — and because the gate read `isPlaying`
/// through a non-observed player reference inside an
/// Equatable scroller, it did not even stop on pause:
/// the lines kept bobbing the whole time, which the
/// user called 不快. Now the player is observed, and
/// the window is measured on the playback clock itself.
///
/// And the motion is a SINGLE hump per scroll — the
/// recoil of the move （動いた反動）, not an oscillation:
/// each waiting line dips down once and settles back,
/// the dip starting a beat later for each line further
/// down, so one ripple passes through the stack and
/// everything rests until the next scroll.
private struct WaitingWave<Content: View>: View {
    @ObservedObject var player: PlayerController
    var distance: Int
    var interacting: Bool
    /// Playback time (offset-adjusted) at which the
    /// focused line became active — the scroll moment.
    var focusMoment: Double
    @ViewBuilder var content: () -> Content

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.25)) { _ in
            let t = player.livePlaybackTime()
            // This line's recoil clock: the scroll moment
            // plus a small delay per line of distance.
            let local = (t - focusMoment) - Double(distance) * 0.05
            let live = player.isPlaying && !interacting && local >= 0 && local < 1.1
            let hump = live ? sin(local / 1.1 * Double.pi) : 0
            content()
                .offset(y: CGFloat(2.2 * hump))
                .animation(.easeOut(duration: 0.3), value: hump)
        }
    }
}

// MARK: - Active line sweep (leaf view)
//
// Only this leaf observes the playback clock, so the karaoke sweep
// updates at the clock's rate while the rest of the list stays
// still. The sweep runs row by row in reading order (the text is
// split into its real wrapped rows with TextKit); with LyricsPlus
// syllable timing it follows the actual sung syllables, otherwise
// it is distributed across the line's span.

/// One flow item in the scroll cascade. Its offset is
/// a pure function of the shared cascade clock: zero
/// before its delay (0.05s per item of distance from
/// the focus, capped at four items), then the full
/// jump distance travelled on the scroll's timing
/// curve over 0.5s. No per-item animation state, so
/// every item stays in lockstep with the same clock —
/// and the item's own subviews (the karaoke sweep,
/// the highlight crossfade) are never recreated.
private struct CascadeItem<Content: View>: View {
    var elapsed: Double?
    var delta: CGFloat
    var distance: Int
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .offset(y: offsetY)
    }

    private var offsetY: CGFloat {
        guard let elapsed, delta != 0 else { return 0 }
        let delay = Double(min(abs(distance), 4)) * 0.05
        let x = (elapsed - delay) / 0.5
        if x <= 0 { return 0 }
        if x >= 1 { return -delta }
        return -delta * CGFloat(cascadeCurve(x))
    }
}

/// The scroll's timing curve (0.3, 0.85, 0.25, 1.0) as
/// a function: given the time fraction x, returns the
/// progress fraction y of the cubic bezier through
/// (0, 0), (0.3, 0.85), (0.25, 1.0), (1, 1), solved by
/// bisection on the bezier's x(t).
private func cascadeCurve(_ x: Double) -> Double {
    func bx(_ t: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * 0.3 + 3 * u * t * t * 0.25 + t * t * t
    }
    func by(_ t: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * 0.85 + 3 * u * t * t * 1.0 + t * t * t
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

    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0

    private var uiFont: UIFont {
        let weight: UIFont.Weight
        switch fontWeightName {
        case "semibold": weight = .semibold
        case "regular": weight = .regular
        case "bold": weight = .bold
        default: weight = .medium
        }
        return UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight)
    }

    private var fontWeight: Font.Weight {
        switch fontWeightName {
        case "semibold": return .semibold
        case "regular": return .regular
        case "bold": return .bold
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
        // visible stutter (the user's report).
        let rowLayouts = wrappedRowGlyphs(text: line.text, syllables: line.syllables, maxWidth: contentWidth, fontSize: fontSize, weightName: fontWeightName)
        let anchors = sweepAnchors()
        return TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
            sweepContent(rowLayouts: rowLayouts, anchors: anchors)
        }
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
                continue
            }
            if segStart == nil { segStart = syllable.time }
            segEnd = syllable.time + syllable.duration
            segChars += count
        }
        closeSegment()
        return (anchors, total)
    }

    private func sungCount(at adjusted: Double, anchors: [(time: Double, sung: Double)], total: Double) -> Double {
        guard total > 0, let first = anchors.first, let last = anchors.last else { return 0 }
        if adjusted <= first.time { return 0 }
        if adjusted >= last.time { return total }
        for i in 1..<anchors.count {
            let a = anchors[i - 1]
            let b = anchors[i]
            if adjusted <= b.time {
                let dt = b.time - a.time
                return dt > 0.0001 ? a.sung + (b.sung - a.sung) * (adjusted - a.time) / dt : b.sung
            }
        }
        return total
    }

    /// The sweep's progress right now, computed in a plain
    /// function: assignment statements are not allowed inside
    /// a @ViewBuilder body (that was the v0.75 build error).
    /// Reads the player's clock directly at display rate —
    /// the published currentTime arrives in bunches under
    /// load, which froze the sweep and then made it leap.
    private func sweepProgress(anchors: (anchors: [(time: Double, sung: Double)], total: Double)) -> (sung: Double, fraction: Double) {
        let adjusted = player.livePlaybackTime() + offset
        if anchors.total > 0 {
            let sung = sungCount(at: adjusted, anchors: anchors.anchors, total: anchors.total)
            return (sung, min(max(sung / anchors.total, 0), 1))
        }
        let span = max(end - line.time, 0.1)
        let fraction = min(max((adjusted - line.time) / span, 0), 1)
        return (fraction * Double(sweepCharCount(line.text)), fraction)
    }

    private func sweepContent(rowLayouts: [RowLayout], anchors: (anchors: [(time: Double, sung: Double)], total: Double)) -> some View {
        // The v0.75 Canvas rewrite (per-glyph immediate-mode
        // drawing) is REVERTED: on device the highlight no
        // longer advanced across the line (the user's
        // report), while this row-mask sweep is the renderer
        // that advanced correctly for the ~30 versions before
        // it. The Canvas existed only to smooth the rising
        // glyphs, which are abolished now, so nothing is lost
        // by going back. Each wrapped row is a dim Text with a
        // bright Text on top, revealed by a gradient mask
        // whose front follows the sweep fraction.
        let progress = sweepProgress(anchors: anchors)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(rowLayouts.indices, id: \.self) { rowIndex in
                sweepRow(rowLayouts[rowIndex], localFraction: min(max(progress.fraction * Double(max(rowLayouts.count, 1)) - Double(rowIndex), 0), 1))
            }
        }
    }

    /// One wrapped row of the active line: dim base text
    /// with the bright sung text revealed by a moving
    /// gradient mask (feather ~9pt, constant).
    private func sweepRow(_ row: RowLayout, localFraction: Double) -> some View {
        // The feather is a constant ~9pt wide wherever
        // the front is. It used to be 0.045 of each row's
        // own width, so a short row (a few characters,
        // usually a slow passage) got a physically narrower
        // blur than a full row and its edge read harder —
        // the user's report that the blur differs between
        // slow few-character stretches and normal ones. The
        // soft mid stop stays.
        let feather = row.width > 1 ? min(9.0 / Double(row.width), 0.5) : 0.045
        let sweepMask = LinearGradient(
            stops: [
                .init(color: .white, location: max(localFraction - feather, 0)),
                .init(color: .white.opacity(0.55), location: min(max(localFraction, 0), 1)),
                .init(color: .clear, location: min(localFraction + feather, 1))
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        return ZStack(alignment: .topLeading) {
            Text(row.text)
                .foregroundStyle(Color.white.opacity(0.45))
                .lineLimit(1)
                .minimumScaleFactor(0.9)
            if localFraction > 0.001 {
                Text(row.text)
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
                    .mask(sweepMask)
            }
        }
    }
}

// MARK: - Interlude dots
//
// Three dots shown during a 5s+ gap (intro or interlude). They
// spring open when the gap begins, light up one by one so all
// three are white by the time the gap ends, then collapse with a
// fast spring in the last 0.25s. This leaf observes the player
// itself, so the lighting runs even though the list around it
// does not re-render with the clock.

struct InterludeDotsView: View {
    @ObservedObject var player: PlayerController
    var start: Double
    var end: Double
    var fullHeight: CGFloat
    var spacing: CGFloat

    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @State private var expanded: Bool = false

    private var now: Double { player.currentTime + offset }
    private var expandedTarget: Bool { now >= start && now < end }

    /// The whole dots window.
    private var totalDuration: Double {
        max(end - start, 0.1)
    }

    /// The finale: the last stretch of the window. The
    /// user's image is a conductor's preparatory beats
    /// (前振り): the "1・2" is the CONTRACTIONS, and they
    /// land fast, in a "ターンタン" rhythm — two quick
    /// pulse cycles, the first beat a little longer than
    /// the second (a 60/40 split), the second contraction
    /// completing exactly when the next line enters and
    /// flowing into the dart-away shrink. No charge-up.
    private var finaleWindow: Double {
        min(0.7, totalDuration / 2)
    }

    private var finaleStart: Double {
        end - finaleWindow
    }

    /// The pulse cycle that divides the pre-finale span
    /// into whole cycles, nearest to the roughly
    /// four-second cycle the user settled on, so the last
    /// pulse settles back to rest exactly as the finale
    /// begins.
    private var pulseCycle: Double {
        let span = max(finaleStart - start, 0.1)
        let cycles = max(1.0, (span / 4.2).rounded())
        return span / cycles
    }

    /// Inside the finale: ONE big swell, then — without
    /// settling back — the dots shrink away to nothing
    /// and vanish exactly at `end`. The user's words
    /// (2026-12-08): 「大きく膨らんでそのまま縮んで消える」.
    /// Two readings were tried and rejected before this:
    /// two swell cycles (v1.28 on device: "swell, swell,
    /// shrink") and two contractions below resting size
    /// (v1.33). The window is split in half: rise to the
    /// usual pulse peak in the first half, shrink from
    /// the peak to zero in the second.
    private func scale(at now: Double) -> CGFloat {
        // Past the end the dots are GONE and stay gone:
        // the cosine shrink curve is periodic, so an
        // unclamped p > 1 past `end` swelled the dots
        // back up for an instant after they vanished
        // (the user's report on v1.37, 2026-12-08).
        if now >= end { return 0 }
        if now >= finaleStart {
            let local = now - finaleStart
            let half = finaleWindow / 2
            if local < half {
                let wave = 0.5 - 0.5 * cos(local / half * Double.pi)
                return CGFloat(1.0 + 0.35 * wave)
            }
            let p = min(max((local - half) / (finaleWindow - half), 0), 1)
            // A smooth, even shrink from the peak to
            // zero (cosine falloff). The first attempt
            // used 1 - p*p, which barely moves for half
            // the phase and then darts away in the last
            // instant — the user called the vanishing
            // wrong (2026-12-08), so the shrink now
            // starts immediately and stays steady.
            return CGFloat(1.35 * (0.5 + 0.5 * cos(p * Double.pi)))
        }
        return pulseScale(at: now)
    }

    /// All three dots pulse together (the user's spec): from
    /// their resting size they swell larger and settle back,
    /// repeating. They never get smaller than the resting
    /// size, and they move as one, not one after another.
    /// All motion is a function of a supplied time so the
    /// body can feed it the LIVE clock (see body).
    private func pulseScale(at now: Double) -> CGFloat {
        let phase = (now - start) / pulseCycle * 2 * Double.pi
        let wave = 0.5 - 0.5 * cos(phase)
        return CGFloat(1.0 + 0.35 * wave)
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
    /// is fast (the user asked for quicker): the last 0.15
    /// seconds. The vanishing STYLE is unchanged (the user
    /// said it was fine); only its speed was ever adjusted.
    private func shrinkFactor(at now: Double) -> CGFloat {
        guard now < finaleStart else { return 1 }
        let remaining = end - now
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

    /// The gaps breathe with the swell: spacing widens as
    /// the dots grow so they never look cramped at full
    /// size. It never narrows below the resting gap: while
    /// the dots shrink away at the end, letting the gap
    /// follow the scale down pulled the dots into each
    /// other and they vanished as one merged blob (the
    /// user's recording).
    private func dotSpacing(at now: Double) -> CGFloat {
        8 + max(dotScale(at: now) - 1, 0) * 12
    }

    var body: some View {
        // The dots run on a TimelineView reading the
        // player's LIVE clock, like the sweep. They used to
        // read the published currentTime, which arrives in
        // coarse, bunched updates, so the smooth pulse
        // advanced in visible steps (the user's report:
        // the dots' animation is jerky).
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
            let liveNow = player.livePlaybackTime() + offset
            HStack(spacing: dotSpacing(at: liveNow)) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 11, height: 11)
                        .scaleEffect(dotScale(at: liveNow))
                        .opacity(0.35 + 0.65 * lit(i, at: liveNow))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .opacity(expanded ? 1 : 0)
        .frame(height: expanded ? fullHeight : 0)
        .padding(.bottom, expanded ? spacing : 0)
        // No .clipped(): at full swell the first dot extends
        // a couple of points past the slot's leading edge,
        // and the user explicitly wants that overflow left
        // visible rather than cut off.
        .onAppear {
            expanded = expandedTarget
        }
        .onChange(of: expandedTarget) { _, target in
            // The slot opens and closes on the SAME timing
            // curve as the lyric scroll itself, and the dots
            // only fade in or out.
            withAnimation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.85)) {
                expanded = target
            }
        }
    }
}
