import SwiftUI
import UIKit
import Combine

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
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "medium"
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
                syncedView(lines: synced, provider: result.provider)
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

    private func syncedView(lines: [LyricLine], provider: String) -> some View {
        SyncedLyricsScroller(
            lines: lines,
            provider: provider,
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
                            .font(.system(size: fontSize, weight: AppSettings.fontWeight(for: fontWeightName)))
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

// MARK: - Synced lyrics scroller (single shared spring, Apple Music style)
//
// Every line shares ONE offset, animated by a single spring when the
// active line changes -- no per-line stagger, no extra movement, the
// whole block glides up by exactly one line like the real app.
// The list itself never observes the playback clock: a guarded
// onReceive updates the follow position only when the active line
// actually changes, the karaoke sweep lives in a small leaf view
// that observes the player on its own, and the interlude dots do
// the same. Lines far from the follow position are not rendered
// (an empty spacer keeps their height) to keep compositing cheap.
// While the user drags, the follow and the blur/depth effects are
// suspended so everything reads clearly; a few seconds after the
// drag ends it springs back to the active line.

private struct LineHeightKey: PreferenceKey {
    static var defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// Splits text into the rows it actually wraps to at the given font
/// size/weight and width, using NSLayoutManager.
private func wrappedRows(text: String, maxWidth: CGFloat, fontSize: Double, weightName: String) -> [String] {
    guard maxWidth > 0, !text.isEmpty else { return [text] }
    let weight: UIFont.Weight
    switch weightName {
    case "semibold": weight = .semibold
    case "regular": weight = .regular
    default: weight = .medium
    }
    let font = UIFont.systemFont(ofSize: CGFloat(fontSize), weight: weight)
    let storage = NSTextStorage(string: text, attributes: [.font: font])
    let manager = NSLayoutManager()
    let container = NSTextContainer(size: CGSize(width: maxWidth, height: .greatestFiniteMagnitude))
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

struct SyncedLyricsScroller: View, Equatable {
    var lines: [LyricLine]
    var provider: String
    var player: PlayerController
    var durationSeconds: Double
    var onSeek: (Double) -> Void

    static func == (lhs: SyncedLyricsScroller, rhs: SyncedLyricsScroller) -> Bool {
        lhs.provider == rhs.provider
            && lhs.lines.count == rhs.lines.count
            && lhs.lines.first?.time == rhs.lines.first?.time
            && lhs.lines.last?.time == rhs.lines.last?.time
            && lhs.durationSeconds == rhs.durationSeconds
            && lhs.player === rhs.player
    }

    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "medium"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0

    @State private var itemHeights: [Int: CGFloat] = [:]
    @State private var followPos: Int = 0
    @State private var dragShift: CGFloat = 0
    @State private var dragBase: CGFloat = 0
    @State private var interacting: Bool = false
    @State private var settleTask: Task<Void, Never>? = nil

    private var spacing: CGFloat { CGFloat(fontSize) * 0.9 }

    /// One row of the flow: either a lyric line or an interlude-dots
    /// slot inserted where the gap to the next line is 5s or more
    /// (including the intro before the first line).
    private struct FlowItem {
        var id: Int
        var lineIndex: Int?
        var start: Double
        var dotsEnd: Double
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
            if line.index + 1 < lines.count {
                let next = lines[line.index + 1]
                let span = next.time - line.time
                if span >= 5 {
                    let dotsStart = line.time + min(span * 0.4, 5.0)
                    result.append(FlowItem(id: nextId, lineIndex: nil, start: dotsStart, dotsEnd: next.time))
                    nextId += 1
                }
            }
        }
        return result
    }

    /// The item focused at the given playback time: the last item
    /// whose start has passed. During an interlude that is the dots
    /// slot, so no lyric line stays active while the dots breathe.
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

    private var activeLineIndex: Int {
        let flow = items
        guard flow.indices.contains(followPos) else { return -1 }
        return flow[followPos].lineIndex ?? -1
    }

    var body: some View {
        let flow = items
        return VStack(spacing: 0) {
            GeometryReader { geo in
                let contentWidth = max(geo.size.width - 24, 0)
                let followShift = -prefixHeight(upTo: max(followPos - 1, 0), in: flow, contentWidth: contentWidth)
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: spacing) {
                        ForEach(flow.indices, id: \.self) { pos in
                            let item = flow[pos]
                            Group {
                                if !interacting && abs(pos - followPos) > 10 {
                                    // Off-screen: keep the height, skip
                                    // the text layout and blur entirely.
                                    Color.clear
                                        .frame(height: height(of: item, in: flow, contentWidth: contentWidth))
                                } else if let lineIndex = item.lineIndex {
                                    lineView(line: lines[lineIndex], contentWidth: contentWidth)
                                        .onTapGesture {
                                            endInteractionNow()
                                            onSeek(lines[lineIndex].time)
                                        }
                                        .background(GeometryReader { g in
                                            Color.clear.preference(key: LineHeightKey.self, value: [item.id: g.size.height])
                                        })
                                } else {
                                    InterludeDotsView(player: player, start: item.start, end: item.dotsEnd, fullHeight: CGFloat(fontSize) * 1.32)
                                        .background(GeometryReader { g in
                                            Color.clear.preference(key: LineHeightKey.self, value: [item.id: g.size.height])
                                        })
                                }
                            }
                            .offset(y: followShift + dragShift)
                            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: followPos)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .clipped()
                .contentShape(Rectangle())
                .gesture(dragGesture(containerHeight: geo.size.height, contentWidth: contentWidth, followShift: followShift, flow: flow))
            }
            .mask(edgeFadeMask)
            .onPreferenceChange(LineHeightKey.self) { heights in
                itemHeights.merge(heights) { _, new in new }
            }
            .onAppear {
                followPos = focusPos(for: player.currentTime + offset, in: flow)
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

    // MARK: - Geometry

    private func height(of item: FlowItem, in flow: [FlowItem], contentWidth: CGFloat) -> CGFloat {
        if let measured = itemHeights[item.id] { return measured }
        if let lineIndex = item.lineIndex {
            let rows = wrappedRows(text: lines[lineIndex].text, maxWidth: contentWidth, fontSize: fontSize, weightName: fontWeightName).count
            return CGFloat(rows) * CGFloat(fontSize) * 1.32
        }
        return 0
    }

    private func prefixHeight(upTo pos: Int, in flow: [FlowItem], contentWidth: CGFloat) -> CGFloat {
        var total: CGFloat = 0
        for p in flow.indices where p < pos {
            total += height(of: flow[p], in: flow, contentWidth: contentWidth) + spacing
        }
        return total
    }

    private func lineEnd(at index: Int) -> Double {
        // If an interlude follows this line, its sweep completes
        // exactly when the dots take over.
        if index + 1 < lines.count {
            let next = lines[index + 1]
            let span = next.time - lines[index].time
            if span >= 5 {
                return lines[index].time + min(span * 0.4, 5.0)
            }
            return next.time
        }
        if durationSeconds > 0 { return durationSeconds }
        return lines[index].time + 5
    }

    // MARK: - Manual scrolling

    private func dragGesture(containerHeight: CGFloat, contentWidth: CGFloat, followShift: CGFloat, flow: [FlowItem]) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                settleTask?.cancel()
                if !interacting {
                    interacting = true
                    dragBase = dragShift
                }
                let totalHeight = prefixHeight(upTo: flow.count, in: flow, contentWidth: contentWidth) + 10
                let minTotal = -(totalHeight - containerHeight) - 40
                let maxTotal: CGFloat = 30
                let wanted = followShift + dragBase + value.translation.height
                let clamped = min(max(wanted, minTotal), maxTotal)
                dragShift = clamped - followShift
            }
            .onEnded { _ in
                scheduleSettle()
            }
    }

    private func scheduleSettle() {
        settleTask?.cancel()
        settleTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if Task.isCancelled { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                dragShift = 0
                interacting = false
                followPos = focusPos(for: player.currentTime + offset, in: items)
            }
        }
    }

    private func endInteractionNow() {
        settleTask?.cancel()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            dragShift = 0
            interacting = false
            followPos = focusPos(for: player.currentTime + offset, in: items)
        }
    }

    // MARK: - Lines

    @ViewBuilder
    private func lineView(line: LyricLine, contentWidth: CGFloat) -> some View {
        let isCurrent = line.index == activeLineIndex
        let distance = abs(line.index - activeLineIndex)
        let blurRadius: CGFloat = interacting ? 0 : isCurrent ? 0 : min(1.5 + CGFloat(distance - 1) * 0.5, 3.0)
        let baseOpacity: Double = interacting ? 0.95 : isCurrent ? 1.0 : max(0.37 - Double(distance - 1) * 0.03, 0.2)
        let scale: CGFloat = interacting ? 1.0 : isCurrent ? 1.02 : max(1.0 - CGFloat(distance) * 0.015, 0.95)
        Group {
            if isCurrent {
                ActiveSweepLine(player: player, line: line, end: lineEnd(at: line.index), contentWidth: contentWidth, fontSize: fontSize, fontWeightName: fontWeightName)
            } else {
                Text(line.text)
                    .foregroundStyle(Color.white)
            }
        }
        .font(.system(size: CGFloat(fontSize), weight: AppSettings.fontWeight(for: fontWeightName)))
        .opacity(baseOpacity)
        .blur(radius: blurRadius)
        .scaleEffect(scale, anchor: .leading)
        .animation(.easeInOut(duration: 0.25), value: interacting ? -1 : followPos)
        .frame(maxWidth: .infinity, alignment: .leading)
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

private struct ActiveSweepLine: View {
    @ObservedObject var player: PlayerController
    var line: LyricLine
    var end: Double
    var contentWidth: CGFloat
    var fontSize: Double
    var fontWeightName: String

    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0

    var body: some View {
        let adjusted = player.currentTime + offset
        let start = line.time
        let span = max(end - start, 0.1)
        let fraction: Double
        if let syllables = line.syllables, !syllables.isEmpty {
            // True syllable timing: the sung character count follows
            // each syllable's own window, the one in progress counting
            // partially.
            let total = syllables.reduce(0) { $0 + $1.text.count }
            var sung = 0.0
            for syllable in syllables {
                let count = Double(syllable.text.count)
                if adjusted >= syllable.time + syllable.duration {
                    sung += count
                } else if adjusted > syllable.time {
                    sung += count * (adjusted - syllable.time) / max(syllable.duration, 0.01)
                }
            }
            fraction = total > 0 ? min(max(sung / Double(total), 0), 1) : 0
        } else {
            fraction = min(max((adjusted - start) / span, 0), 1)
        }
        let rows = wrappedRows(text: line.text, maxWidth: contentWidth, fontSize: fontSize, weightName: fontWeightName)
        let rowCount = max(rows.count, 1)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                sweptRow(rows[rowIndex], localFraction: min(max(fraction * Double(rowCount) - Double(rowIndex), 0), 1))
            }
        }
    }

    private func sweptRow(_ text: String, localFraction: Double) -> some View {
        let feather = 0.06
        return ZStack(alignment: .leading) {
            Text(text)
                .foregroundStyle(Color.white.opacity(0.45))
                .lineLimit(1)
            if localFraction > 0.001 {
                Text(text)
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: max(localFraction - feather, 0)),
                                .init(color: .clear, location: min(localFraction + feather, 1))
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
        }
    }
}

// MARK: - Interlude dots
//
// Three dots shown during a 5s+ gap (intro or interlude). They
// spring open when the gap begins, breathe left-to-right while it
// lasts (also lighting up with the gap's progress), swell in the
// last 0.6s, then collapse with a fast spring in the last 0.25s so
// the next line springs up into the freed space. This leaf observes
// the player itself, so the breathing runs even though the list
// around it does not re-render with the clock.

struct InterludeDotsView: View {
    @ObservedObject var player: PlayerController
    var start: Double
    var end: Double
    var fullHeight: CGFloat

    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @State private var expanded: Bool = false

    private var now: Double { player.currentTime + offset }
    private var expandedTarget: Bool { now >= start && now < end - 0.25 }
    private var remaining: Double { end - now }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.white)
                    .frame(width: 11, height: 11)
                    .scaleEffect(dotScale(i))
                    .opacity(dotOpacity(i))
            }
        }
        .scaleEffect(expanded ? 1 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: expanded ? fullHeight : 0)
        .clipped()
        .onAppear {
            expanded = expandedTarget
        }
        .onChange(of: expandedTarget) { _, target in
            withAnimation(target ? .spring(response: 0.45, dampingFraction: 0.78) : .spring(response: 0.28, dampingFraction: 0.72)) {
                expanded = target
            }
        }
    }

    private func wave(_ i: Int) -> Double {
        sin((now - start) * (2 * Double.pi / 1.6) + Double(i) * (2 * Double.pi / 3))
    }

    private var swellT: Double {
        min(max((0.6 - remaining) / 0.35, 0), 1)
    }

    private func dotScale(_ i: Int) -> CGFloat {
        let breathing = 1.025 + 0.175 * wave(i)
        let swell = 1.05 + 0.27 * swellT
        return CGFloat(max(breathing, swell))
    }

    private func dotOpacity(_ i: Int) -> Double {
        let breathing = 0.675 + 0.325 * wave(i)
        let progress = min(max((now - start) / max(end - start, 0.1), 0), 1)
        let litBoost = min(max(progress * 3 - Double(i), 0), 1) * 0.25
        return min(max(breathing + litBoost, swellT), 1.0)
    }
}
