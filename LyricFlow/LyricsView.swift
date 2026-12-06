import SwiftUI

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
        return VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: fontSize * 0.9) {
                        ForEach(lines) { line in
                            lineView(line: line, lines: lines, current: current)
                                .id(line.index)
                                .onTapGesture {
                                    onSeek(line.time)
                                }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 40)
                }
                .onChange(of: current) { _, newValue in
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
                .onAppear {
                    proxy.scrollTo(current, anchor: .center)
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

    @ViewBuilder
    private func lineView(line: LyricLine, lines: [LyricLine], current: Int) -> some View {
        let distance = abs(line.index - current)
        let blurRadius: CGFloat = distance <= 1 ? 0 : min(CGFloat(distance - 1) * 1.4, 5)
        let baseOpacity: Double = line.index == current ? 1.0 : (line.index < current ? 0.35 : 0.45)
        Group {
            if line.index == current {
                sweptText(line: line, lines: lines)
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

    private func sweptText(line: LyricLine, lines: [LyricLine]) -> Text {
        let adjusted = currentTime + offset
        let start = line.time
        let end = lineEnd(for: lines, at: line.index, trackDuration: track?.durationSeconds != nil ? Double(track!.durationSeconds) : 0)
        let span = max(end - start, 0.1)
        let fraction = min(max((adjusted - start) / span, 0), 1)
        let tokens = tokenize(line.text)
        let totalChars = max(tokens.reduce(0) { $0 + $1.count }, 1)
        let elapsedChars = fraction * Double(totalChars)
        let highlight = AppSettings.accentColor(for: accentName)
        var result = Text("")
        var consumed = 0.0
        for token in tokens {
            let tokenLength = Double(token.count)
            let tokenFraction = min(max((elapsedChars - consumed) / max(tokenLength, 1), 0), 1)
            let color = highlight.opacity(0.35 + 0.65 * tokenFraction)
            result = result + Text(token).foregroundColor(color)
            consumed += tokenLength
        }
        return result
    }

    private func tokenize(_ text: String) -> [String] {
        if text.contains(" ") {
            var tokens: [String] = []
            var current = ""
            for character in text {
                current.append(character)
                if character == " " {
                    tokens.append(current)
                    current = ""
                }
            }
            if !current.isEmpty { tokens.append(current) }
            return tokens
        }
        return text.map { String($0) }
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
            if showProvider {
                Text("Lyrics: \(provider) (not time-synced)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.bottom, 8)
            }
        }
    }
}
