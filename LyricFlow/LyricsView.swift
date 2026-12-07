import SwiftUI
import UIKit

enum LyricsLoadState {
    case loading
    case loaded(LyricsResult)
    case failed(String)
}

struct LyricsView: View {
    var track: Track?
    var state: LyricsLoadState
    var currentTime: Double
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
            currentTime: currentTime,
            durationSeconds: track?.durationSeconds != nil ? Double(track!.durationSeconds) : 0,
            onSeek: onSeek
        )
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

// MARK: - Synced lyrics scroller (per-line staggered spring wave)
//
// No ScrollViewReader and no bulk scrolling: every line carries its
// own offset(y:), animated with a spring whose delay grows with the
// line's distance from the active line, so a change ripples through
// the list like a wave -- the active line moves first and the lines
// below chase it 0.04s apart. While the user drags, the follow and
// the blur/depth effects are suspended so everything reads clearly;
// a few seconds after the drag ends it springs back to the active
// line and the wave resumes.

private struct LineHeightKey: PreferenceKey {
    static var defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
}

struct SyncedLyricsScroller: View {
    var lines: [LyricLine]
    var provider: String
    var currentTime: Double
    var durationSeconds: Double
    var onSeek: (Double) -> Void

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
    private var adjusted: Double { currentTime + offset }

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

    /// The item the view is focused on right now: the last item whose
    /// start has passed. During an interlude that is the dots slot,
    /// so no lyric line stays active while the dots breathe.
    private var focusPos: Int {
        var pos = 0
        for (i, item) in items.enumerated() {
            if item.start <= adjusted {
                pos = i
            } else {
                break
            }
        }
        return pos
    }

    private var activeLineIndex: Int {
        items.indices.contains(focusPos) ? (items[focusPos].lineIndex ?? -1) : -1
    }

    var body: some View {
        let flow = items
        let focus = focusPos
        return VStack(spacing: 0) {
            GeometryReader { geo in
                let contentWidth = max(geo.size.width - 24, 0)
                let followShift = -prefixHeight(upTo: max(followPos - 1, 0), in: flow, contentWidth: contentWidth)
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: spacing) {
                        ForEach(flow.indices, id: \.self) { pos in
                            let item = flow[pos]
                            Group {
                                if let lineIndex = item.lineIndex {
                                    lineView(line: lines[lineIndex], contentWidth: contentWidth)
                                        .onTapGesture {
                                            endInteractionNow()
                                            onSeek(lines[lineIndex].time)
                                        }
                                } else {
                                    InterludeDotsView(now: adjusted, start: item.start, end: item.dotsEnd, fullHeight: CGFloat(fontSize) * 1.32)
                                }
                            }
                            .background(GeometryReader { g in
                                Color.clear.preference(key: LineHeightKey.self, value: [item.id: g.size.height])
                            })
                            .offset(y: followShift + dragShift)
                            .animation(.spring(response: 0.55, dampingFraction: 0.82).delay(Double(min(abs(pos - followPos), 12)) * 0.04), value: followPos)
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
                followPos = focus
            }
            .onChange(of: focus) { _, newValue in
                if !interacting {
                    followPos = newValue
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
            let rows = wrappedRows(text: lines[lineIndex].text, maxWidth: contentWidth).count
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
                followPos = focusPos
            }
        }
    }

    private func endInteractionNow() {
        settleTask?.cancel()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            dragShift = 0
            interacting = false
            followPos = focusPos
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
                sweptLine(line: line, contentWidth: contentWidth)
            } else {
                Text(line.text)
                    .foregroundStyle(Color.white)
            }
        }
        .font(.system(size: CGFloat(fontSize), weight: AppSettings.fontWeight(for: fontWeightName)))
        .opacity(baseOpacity)
        .blur(radius: blurRadius)
        .scaleEffect(scale, anchor: .leading)
        .animation(.easeInOut(duration: 0.25), value: interacting ? -1 : focusPos)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The current line, swept row by row in reading order (the text
    /// is split into its real wrapped rows with TextKit). LRCLIB gives
    /// line-level timestamps only, so the sweep is distributed evenly
    /// across the line's span.
    private func sweptLine(line: LyricLine, contentWidth: CGFloat) -> some View {
        let start = line.time
        let end = lineEnd(at: line.index)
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
        let rows = wrappedRows(text: line.text, maxWidth: contentWidth)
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

    /// Splits text into the rows it actually wraps to at the current
    /// font size/weight and width, using NSLayoutManager.
    private func wrappedRows(text: String, maxWidth: CGFloat) -> [String] {
        guard maxWidth > 0, !text.isEmpty else { return [text] }
        let weight: UIFont.Weight
        switch fontWeightName {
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
}

// MARK: - Interlude dots
//
// Three dots shown during a 5s+ gap (intro or interlude). They
// spring open when the gap begins, breathe left-to-right while it
// lasts (also lighting up with the gap's progress), swell in the
// last 0.6s, then collapse with a fast spring in the last 0.25s so
// the next line springs up into the freed space.

struct InterludeDotsView: View {
    var now: Double
    var start: Double
    var end: Double
    var fullHeight: CGFloat

    @State private var expanded: Bool = false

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
