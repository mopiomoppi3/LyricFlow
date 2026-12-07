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

    private func currentIndex(in lines: [LyricLine]) -> Int {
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

    private func lineEnd(for lines: [LyricLine], at index: Int, trackDuration: Double) -> Double {
        if index + 1 < lines.count { return lines[index + 1].time }
        if trackDuration > 0 { return trackDuration }
        return lines[index].time + 5
    }

    private func syncedView(lines: [LyricLine], provider: String) -> some View {
        let current = currentIndex(in: lines)
        return GeometryReader { geo in
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: fontSize * 0.9) {
                        ForEach(lines) { line in
                            lineView(line: line, lines: lines, current: current, contentWidth: max(geo.size.width - 48, 0))
                                .id(line.index)
                                .onTapGesture {
                                    onSeek(line.time)
                                }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 40)
                }
                .mask(edgeFadeMask)
                .onChange(of: current) { _, newValue in
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                        proxy.scrollTo(newValue, anchor: UnitPoint(x: 0.5, y: 0.16))
                    }
                }
                .onAppear {
                    proxy.scrollTo(current, anchor: UnitPoint(x: 0.5, y: 0.16))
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

    @ViewBuilder
    private func lineView(line: LyricLine, lines: [LyricLine], current: Int, contentWidth: CGFloat) -> some View {
        let distance = abs(line.index - current)
        let blurRadius: CGFloat
        let baseOpacity: Double
        if line.index == current {
            blurRadius = 0
            baseOpacity = 1.0
        } else if line.index < current {
            blurRadius = distance == 1 ? 0.8 : min(1.6 + CGFloat(distance - 2) * 1.3, 5)
            baseOpacity = 0.35
        } else {
            blurRadius = min(CGFloat(distance) * 1.3, 6.5)
            baseOpacity = max(0.52 - Double(distance) * 0.055, 0.2)
        }
        Group {
            if line.index == current {
                sweptLine(line: line, lines: lines, contentWidth: contentWidth)
            } else {
                Text(line.text)
                    .foregroundStyle(lyricsTextColor)
            }
        }
        .font(.system(size: fontSize, weight: AppSettings.fontWeight(for: fontWeightName)))
        .opacity(baseOpacity)
        .blur(radius: blurRadius)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The current line. The text is split into its REAL wrapped rows
    /// (measured with TextKit for this exact font and width) and the
    /// white sweep runs through the rows in reading order: row 1 fills,
    /// then row 2, then row 3. Before this, one horizontal gradient
    /// covered the whole wrapped block, so every row lit up at once.
    private func sweptLine(line: LyricLine, lines: [LyricLine], contentWidth: CGFloat) -> some View {
        let adjusted = currentTime + offset
        let start = line.time
        let end = lineEnd(for: lines, at: line.index, trackDuration: track?.durationSeconds != nil ? Double(track!.durationSeconds) : 0)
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
                .padding(.horizontal, 24)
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
