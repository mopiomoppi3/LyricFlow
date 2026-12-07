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

    @State private var lineHeights: [Int: CGFloat] = [:]
    @State private var followIndex: Int = 0
    @State private var dragShift: CGFloat = 0
    @State private var dragBase: CGFloat = 0
    @State private var interacting: Bool = false
    @State private var settleTask: Task<Void, Never>? = nil

    private var spacing: CGFloat { CGFloat(fontSize) * 0.9 }
    private var current: Int { currentIndex() }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let contentWidth = max(geo.size.width - 24, 0)
                let followShift = -prefixHeight(upTo: max(followIndex - 1, 0), contentWidth: contentWidth)
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: spacing) {
                        ForEach(lines) { line in
                            lineView(line: line, contentWidth: contentWidth)
                                .background(GeometryReader { g in
                                    Color.clear.preference(key: LineHeightKey.self, value: [line.index: g.size.height])
                                })
                                .offset(y: followShift + dragShift)
                                .animation(.spring(response: 0.55, dampingFraction: 0.82).delay(Double(min(abs(line.index - followIndex), 12)) * 0.04), value: followIndex)
                                .onTapGesture {
                                    endInteractionNow()
                                    onSeek(line.time)
                                }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .clipped()
                .contentShape(Rectangle())
                .gesture(dragGesture(containerHeight: geo.size.height, contentWidth: contentWidth, followShift: followShift))
            }
            .mask(edgeFadeMask)
            .onPreferenceChange(LineHeightKey.self) { heights in
                lineHeights.merge(heights) { _, new in new }
            }
            .onAppear {
                followIndex = current
            }
            .onChange(of: current) { _, newValue in
                if !interacting {
                    followIndex = newValue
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

    private func height(of line: LyricLine, contentWidth: CGFloat) -> CGFloat {
        if let measured = lineHeights[line.index] { return measured }
        let rows = wrappedRows(text: line.text, maxWidth: contentWidth).count
        return CGFloat(rows) * CGFloat(fontSize) * 1.32
    }

    private func prefixHeight(upTo index: Int, contentWidth: CGFloat) -> CGFloat {
        var total: CGFloat = 0
        for line in lines where line.index < index {
            total += height(of: line, contentWidth: contentWidth) + spacing
        }
        return total
    }

    private func currentIndex() -> Int {
        let adjusted = currentTime + offset
        var index = 0
        for (i, line) in lines.enumerated() {
            if line.time <= adjusted {
                index = i
            } else {
                break
            }
        }
        return index
    }

    private func lineEnd(at index: Int) -> Double {
        if index + 1 < lines.count { return lines[index + 1].time }
        if durationSeconds > 0 { return durationSeconds }
        return lines[index].time + 5
    }

    // MARK: - Manual scrolling

    private func dragGesture(containerHeight: CGFloat, contentWidth: CGFloat, followShift: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                settleTask?.cancel()
                if !interacting {
                    interacting = true
                    dragBase = dragShift
                }
                let totalHeight = prefixHeight(upTo: lines.count, contentWidth: contentWidth) + 10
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
                followIndex = current
            }
        }
    }

    private func endInteractionNow() {
        settleTask?.cancel()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            dragShift = 0
            interacting = false
            followIndex = current
        }
    }

    // MARK: - Lines

    @ViewBuilder
    private func lineView(line: LyricLine, contentWidth: CGFloat) -> some View {
        let isCurrent = line.index == current
        let distance = abs(line.index - current)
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
        .animation(.easeInOut(duration: 0.25), value: interacting ? -1 : current)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The current line, swept row by row in reading order (the text
    /// is split into its real wrapped rows with TextKit). LRCLIB gives
    /// line-level timestamps only, so the sweep is distributed evenly
    /// across the line's span.
    private func sweptLine(line: LyricLine, contentWidth: CGFloat) -> some View {
        let adjusted = currentTime + offset
        let start = line.time
        let end = lineEnd(at: line.index)
        let span = max(end - start, 0.1)
        let fraction = min(max((adjusted - start) / span, 0), 1)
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
