import SwiftUI
import UIKit
import CoreImage
import AVFoundation
import UniformTypeIdentifiers

// MARK: - Home tab

/// The account icon shown at the top right of
/// every tab: the YouTube account's avatar once
/// logged in, otherwise the grey default. One
/// shared view so the tabs can never drift apart
/// again.
extension View {
    /// The library header pill's background: real
    /// Liquid Glass on iOS 26 (the report:
    /// the pill was a flat fill, not glass), the
    /// flat capsule fill on older systems.
    @ViewBuilder
    func libraryPillBackground() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            self.background(Color(.secondarySystemBackground), in: Capsule())
                .overlay(Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1))
        }
    }
}

struct AccountIconView: View {
    @ObservedObject private var youTubeAuth = YouTubeAuth.shared
    @ObservedObject private var customIcon = CustomAccountIconStore.shared

    var body: some View {
        Group {
            if let custom = customIcon.image {
                Image(uiImage: custom)
                    .resizable()
                    .scaledToFill()
            } else if youTubeAuth.isLoggedIn, let url = youTubeAuth.avatarURL {
                ArtworkImage(url: url) {
                        defaultIcon
                }
            } else {
                defaultIcon
            }
        }
        .frame(width: 36, height: 36)
        .clipShape(Circle())
    }

    private var defaultIcon: some View {
        ZStack {
            Circle()
                .fill(Color(.systemGray3))
            Image(systemName: "person.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
        }
    }
}

/// Shown under an error while signed out: the
/// first-launch failures are often YouTube's bot
/// wall, which signing in can clear (the
/// request). Renders nothing once
/// signed in. `english` matches the older
/// English error surfaces; `onDark` matches the
/// player's error banner.
struct LoginHintView: View {
    @ObservedObject private var youTubeAuth = YouTubeAuth.shared
    @State private var showSettings = false
    var english = false
    var onDark = false

    var body: some View {
        if !youTubeAuth.isLoggedIn {
            VStack(alignment: .leading, spacing: 6) {
                Text(english
                     ? "Signing in to YouTube may fix this."
                     : "YouTubeにログインすると解消する場合があります。")
                    .font(.subheadline)
                    .foregroundStyle(onDark ? Color.white.opacity(0.85) : Color.secondary)
                Button(english ? "Open Settings" : "設定を開く") {
                    showSettings = true
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(onDark ? Color.white : Color.accentColor)
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }
}

/// Official seasonal playlists (Christmas now,
/// then winter, spring with graduation / sakura,
/// summer, autumn), shown as cards on Home and
/// Search. YouTube Music really does publish
/// these — a Christmas mood category with two
/// dozen official playlists, 冬のバラード,
/// 卒業ソングス, 桜ソングス, 春ソングス,
/// サマーパーティー, 秋のためのクラシック —
/// verified against the live featured-playlist
/// search. That search also mixes in unrelated
/// official playlists (a bare 冬 or 桜 query is
/// mostly hits collections), so results are kept
/// only when the title itself carries a seasonal
/// word, and several queries are merged because
/// no single one surfaces the whole season.
private enum SeasonalPlaylists {
    struct Season {
        var label: String
        var queries: [String]
        var tokens: [String]
        var color: Color
    }

    static func current(date: Date = Date()) -> Season {
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        switch month {
        case 11 where day >= 15, 12 where day <= 25:
            return Season(label: "クリスマス",
                          queries: ["クリスマス", "ホリデー"],
                          tokens: ["クリスマス", "Christmas"],
                          color: Color(red: 0.72, green: 0.10, blue: 0.16))
        case 12, 1, 2:
            return Season(label: "冬",
                          queries: ["冬のバラード", "冬のアコースティック"],
                          tokens: ["冬"],
                          color: Color(red: 0.16, green: 0.36, blue: 0.62))
        case 3, 4, 5:
            return Season(label: "春",
                          queries: ["卒業ソング", "桜ソング", "春ソング", "春"],
                          tokens: ["卒業", "桜", "春"],
                          color: Color(red: 0.85, green: 0.42, blue: 0.58))
        case 6, 7, 8:
            return Season(label: "夏",
                          queries: ["夏ソング", "サマー"],
                          tokens: ["夏", "サマー", "Summer"],
                          color: Color(red: 0.92, green: 0.48, blue: 0.10))
        default:
            return Season(label: "秋",
                          queries: ["秋の", "秋ソング"],
                          tokens: ["秋", "Autumn"],
                          color: Color(red: 0.62, green: 0.32, blue: 0.12))
        }
    }

    static func fetch() async -> [ReleaseItem] {
        let season = current()
        var byQuery: [Int: [ReleaseItem]] = [:]
        await withTaskGroup(of: (Int, [ReleaseItem]).self) { group in
            for (index, query) in season.queries.enumerated() {
                group.addTask {
                    let items = (try? await InnertubeClient.shared.genrePlaylists(query: query, tokens: season.tokens)) ?? []
                    return (index, items)
                }
            }
            for await (index, items) in group {
                byQuery[index] = items
            }
        }
        var seen = Set<String>()
        var playlists: [ReleaseItem] = []
        for index in season.queries.indices {
            for item in byQuery[index] ?? [] {
                // Official playlists only (chart
                // playlists ride along in the same
                // search), the title must carry the
                // season, and a festival lineup or
                // an anime season is not a seasonal
                // playlist even when its title
                // contains the word.
                guard item.subtitle.contains("YouTube Music"),
                      season.tokens.contains(where: { item.title.localizedCaseInsensitiveContains($0) }),
                      !item.title.localizedCaseInsensitiveContains("SONIC"),
                      !item.title.localizedCaseInsensitiveContains("Anime"),
                      seen.insert(item.browseId).inserted
                else { continue }
                playlists.append(item)
            }
        }
        return Array(playlists.prefix(12))
    }
}

/// The seasonal section on Home: the season's
/// name over a horizontal row of playlist
/// cards, the same card shape as the genre
/// page's おすすめの再生リスト. Renders
/// nothing until playlists arrive (and nothing
/// at all if the fetch comes back empty), so
/// Home gains no blank gap. Search keeps only
/// the single seasonal genre card.
private struct SeasonalPlaylistsSection: View {
    var playlists: [ReleaseItem]

    var body: some View {
        if !playlists.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(SeasonalPlaylists.current().label)
                    .font(.title3.weight(.bold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(playlists, id: \.browseId) { item in
                            NavigationLink {
                                PlaylistPageView(item: item)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Group {
                                        if let url = item.thumbnailURL {
                                            ArtworkImage(url: url) {
                                                    Color.secondary.opacity(0.15)
                                            }
                                        } else {
                                            Color.secondary.opacity(0.15)
                                        }
                                    }
                                    .frame(width: 150, height: 150)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    Text(item.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text(item.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(width: 150, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.horizontal, -16)
            }
        }
    }
}

/// The page behind the single seasonal card in
/// Search's genre grid: every official seasonal
/// playlist as a grid card.
private struct SeasonalPlaylistsPageView: View {
    @State private var playlists: [ReleaseItem]

    init(playlists: [ReleaseItem]) {
        _playlists = State(initialValue: playlists)
    }

    var body: some View {
        ScrollView {
            if playlists.isEmpty {
                ProgressView()
                    .padding(.top, 40)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16),
                                    GridItem(.flexible(), spacing: 16)],
                          spacing: 20) {
                    ForEach(playlists, id: \.browseId) { item in
                        NavigationLink {
                            PlaylistPageView(item: item)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Group {
                                    if let url = item.thumbnailURL {
                                        ArtworkImage(url: url) {
                                                Color.secondary.opacity(0.15)
                                        }
                                    } else {
                                        Color.secondary.opacity(0.15)
                                    }
                                }
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                Text(item.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Text(item.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(SeasonalPlaylists.current().label)
        .navigationBarTitleDisplayMode(.large)
        .task {
            if playlists.isEmpty {
                playlists = await SeasonalPlaylists.fetch()
            }
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var songs: [Track] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showSettings: Bool = false
    @State private var showReplayStory: Bool = false
    @State private var showMonthlyReplay: Bool = false
    @State private var resolvedArtwork: [String: String] = [:]
    @State private var seasonalPlaylists: [ReleaseItem] = []

    private var recentTracks: [Track] {
        Array(library.history.prefix(10))
    }

    private var pickupTracks: [Track] {
        Array(songs.prefix(8))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                // In-content header (no navigation
                // bar): the empty bar above the large
                // title read as wasted space on every
                // tab.
                // Title and account icon on ONE row:
                // the separate icon row that used to sit
                // above the title was the extra top space
                // still visible on Home and Search only
                // —
                // Library already puts them on one row
                // and New has no icon row at all.
                HStack(alignment: .center) {
                    Text("ホーム")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        AccountIconView()
                    }
                    .buttonStyle(.plain)
                }
                if isLoading {
                    HStack {
                        ProgressView()
                        Text("Loading home feed...")
                            .foregroundStyle(.secondary)
                    }
                } else if let errorMessage = errorMessage {
                    statusBox(
                        title: "Home feed could not be loaded",
                        message: errorMessage,
                        showLoginHint: true
                    )
                } else if songs.isEmpty {
                    statusBox(
                        title: "No songs could be parsed from the home feed.",
                        message: "YouTube Music returned a layout with no playable song rows for this client. Your recently played songs are shown below when you have any."
                    )
                }

                pickupSection
                SeasonalPlaylistsSection(playlists: seasonalPlaylists)
                if !recentTracks.isEmpty {
                    recentSection
                }
                if !songs.isEmpty {
                    recommendSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showReplayStory) {
            ReplayStoryView()
        }
        .navigationDestination(isPresented: $showMonthlyReplay) {
            LocalPlaylistPageView(source: .monthlyReplay)
        }
        .floatingChromeInset(player: player)
        .task { load() }
        .task { seasonalPlaylists = await SeasonalPlaylists.fetch() }
        .refreshable {
            load()
            seasonalPlaylists = await SeasonalPlaylists.fetch()
        }
    }

    private func statusBox(title: String, message: String, showLoginHint: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Retry") { load() }
            if showLoginHint {
                LoginHintView(english: true)
            }
        }
    }

    private var pickupSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("あなたへのピックアップ")
                .font(.title3.weight(.bold))
            replayCard
            if !songs.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(pickupTracks) { track in
                        songCard(track, queue: songs)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, -16)
            }
        }
    }

    /// The Replay entry: a large card at the top of
    /// the pickup section. In December it is the
    /// yearly Replay opening the full-screen story;
    /// in every other month it is that month's
    /// Replay as a playlist of its top songs.
    /// LyricFlow's own look — deep indigo to teal
    /// with lyric-line bars — not another app's
    /// red pill.
    private var replayCard: some View {
        let calendar = Calendar.current
        let now = Date()
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        let isYearEnd = month == 12
        let periodStart = isYearEnd
            ? calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? now
            : calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let stats = library.replayStats(
            from: periodStart,
            to: now.addingTimeInterval(1))
        return Button {
            ReplayHaptics.impact(.medium, intensity: 0.9)
            if isYearEnd {
                showReplayStory = true
            } else {
                showMonthlyReplay = true
            }
        } label: {
            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [Color(red: 0.13, green: 0.10, blue: 0.38),
                             Color(red: 0.30, green: 0.16, blue: 0.55),
                             Color(red: 0.05, green: 0.42, blue: 0.48)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                // Lyric-line bars, the LyricFlow motif.
                VStack(alignment: .leading, spacing: 7) {
                    ForEach([150, 104, 128, 72], id: \.self) { width in
                        Capsule()
                            .fill(Color.white.opacity(0.14))
                            .frame(width: CGFloat(width), height: 9)
                    }
                }
                .offset(x: 132, y: 34)
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("LyricFlow Replay")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.white.opacity(0.75))
                        Text(isYearEnd
                             ? "Replay'\(String(format: "%02d", year % 100))"
                             : "\(month)月のリプレイ")
                            .font(.system(size: 33, weight: .heavy, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .foregroundStyle(.white)
                        Text(stats.totalPlays > 0
                             ? "\(isYearEnd ? "今年" : "今月")は\(ReplayView.formatDuration(stats.totalSeconds))聴きました"
                             : "\(isYearEnd ? "今年" : "今月")のあなたの音楽を振り返ります")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 8)
                    if let top = stats.topArtists.first ?? stats.topSongs.first,
                       !top.thumbnailURLString.isEmpty,
                       let url = URL(string: top.thumbnailURLString) {
                        ArtworkImage(url: url) {
                                Color.white.opacity(0.15)
                        }
                        .frame(width: 84, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .rotationEffect(.degrees(5))
                        .shadow(color: .black.opacity(0.35), radius: 10, x: 0, y: 5)
                    }
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
                .padding(18)
            }
            .frame(height: 168)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近の再生")
                .font(.title3.weight(.bold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(recentTracks) { track in
                        songCard(track, queue: recentTracks)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, -16)
        }
    }

    private var recommendSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("おすすめ")
                .font(.title3.weight(.bold))
            VStack(spacing: 0) {
                ForEach(songs) { track in
                    SongRow(track: track, queue: songs)
                        .padding(.vertical, 5)
                    Divider()
                        .padding(.leading, 64)
                }
            }
        }
    }

    private func songCard(_ track: Track, queue: [Track]) -> some View {
        Button {
            player.select(track, library: library, queue: queue)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                cardArtwork(track)
                Text(track.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(track.shownArtist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 150, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func cardArtwork(_ track: Track) -> some View {
        if let url = resolvedArtwork[track.videoId].flatMap(URL.init(string:)) ?? track.thumbnailURL {
            ArtworkImage(url: url) {
                    Color(.secondarySystemBackground)
            }
            .frame(width: 150, height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
                .frame(width: 150, height: 150)
                .overlay {
                    Image(systemName: "music.note")
                        .foregroundStyle(.secondary)
                }
        }
    }

    private func resolveArtwork() {
        let targets = (songs + recentTracks).filter {
            $0.thumbnailURLString.contains("ytimg") && resolvedArtwork[$0.videoId] == nil
        }
        guard !targets.isEmpty else { return }
        Task {
            await withTaskGroup(of: (String, String?).self) { group in
                for track in targets {
                    group.addTask {
                        (track.videoId, await InnertubeClient.shared.albumArtworkURL(for: track))
                    }
                }
                for await (videoId, url) in group {
                    if let url { resolvedArtwork[videoId] = url }
                }
            }
        }
    }

    private func load() {
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                songs = try await InnertubeClient.shared.homeSongs()
                isLoading = false
                resolveArtwork()
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }
}

// MARK: - New releases tab

struct NewReleasesView: View {
    @EnvironmentObject private var player: PlayerController
    @State private var releases: [ReleaseItem] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showSettings = false

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    Text("新着")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        AccountIconView()
                    }
                    .buttonStyle(.plain)
                }
                if isLoading {
                    HStack {
                        ProgressView()
                        Text("Loading new releases...")
                            .foregroundStyle(.secondary)
                    }
                } else if let errorMessage = errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("New releases could not be loaded")
                            .font(.headline)
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Retry") { load() }
                        LoginHintView(english: true)
                    }
                } else if releases.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No new releases could be parsed.")
                            .font(.headline)
                        Text("The endpoint returned no album or song items for this client.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Retry") { load() }
                    }
                }

                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(releases) { item in
                        NavigationLink(value: item) {
                            releaseCard(item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: ReleaseItem.self) { item in
            ReleaseTracksView(item: item)
        }
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .floatingChromeInset(player: player)
        .task { load() }
        .refreshable { load() }
    }

    private func releaseCard(_ item: ReleaseItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            releaseArtwork(item)
            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
            Text(item.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func releaseArtwork(_ item: ReleaseItem) -> some View {
        Color(.secondarySystemBackground)
            .overlay {
            if let url = item.thumbnailURL {
                ArtworkImage(url: url) {
                        Color.clear
                }
            } else {
                Image(systemName: "sparkles")
                    .foregroundStyle(.secondary)
            }
            }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func load() {
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                releases = try await InnertubeClient.shared.newReleases()
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }
}

struct ReleaseTracksView: View {
    var item: ReleaseItem
    @EnvironmentObject private var player: PlayerController
    @State private var tracks: [Track] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            Text("Tracks are found by searching YouTube Music for this release title and artist.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if isLoading {
                HStack {
                    ProgressView()
                    Text("Searching tracks...")
                        .foregroundStyle(.secondary)
                }
            } else if let errorMessage = errorMessage {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Track search failed")
                        .font(.headline)
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Retry") { load() }
                    LoginHintView(english: true)
                }
            } else if tracks.isEmpty && !isLoading {
                Text("No playable tracks were found for this release.")
                    .foregroundStyle(.secondary)
            }
            ForEach(tracks) { track in
                SongRow(track: track, queue: tracks)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .floatingChromeInset(player: player)
        .task { load() }
    }

    private func load() {
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        let artistPart = item.subtitle.components(separatedBy: " \u{2022} ").first ?? item.subtitle
        let query = (item.title + " " + artistPart).trimmingCharacters(in: .whitespaces)
        Task {
            do {
                tracks = try await InnertubeClient.shared.searchSongs(query: query)
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }
}

// MARK: - Library tab

struct LibraryView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @State private var showSettings = false
    @State private var showCreatePlaylist = false
    @State private var newPlaylistName = ""
    @State private var playlistSort = 0 // 0 = recent, 1 = name
    // Grid navigation is state-driven with ONE
    // destination per type: a grid full of live
    // NavigationLinks cross-activated — tapping
    // one card opened a different (newly created)
    // playlist, and the back button then stepped
    // back through the stacked playlist pages one
    // by one.
    @State private var openPlaylistSource: LocalPlaylistPageView.Source?
    @State private var openAlbumItem: ReleaseItem?
    @State private var showLocalImporter = false
    @State private var isImportingLocal = false
    @State private var localImportMessage: String?
    @State private var showLocalTracks = false

    private var accent: Color { AppSettings.accentColor(for: accentName) }

    private var sortedPlaylists: [UserPlaylist] {
        playlistSort == 1
            ? library.userPlaylists.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
            : library.userPlaylists
    }

    var body: some View {
        // The header row is pinned above the scroll
        // view, so scrolling never moves it (the
        // request). The content
        // is a scroll view rather than a list so no
        // stray disclosure chevron appears beside
        // the grid cards (the report,
        //).
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                Text("ライブラリ")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer()
                HStack(spacing: 0) {
                    Button {
                        newPlaylistName = ""
                        showCreatePlaylist = true
                    } label: {
                        Image(systemName: "text.badge.plus")
                            .font(.system(size: 17))
                            .frame(width: 42, height: 40)
                    }
                    .buttonStyle(.plain)
                    Button {
                        showLocalImporter = true
                    } label: {
                        if isImportingLocal {
                            ProgressView()
                                .frame(width: 42, height: 40)
                        } else {
                            Image(systemName: "arrow.up.document")
                                .font(.system(size: 17))
                                .frame(width: 42, height: 40)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isImportingLocal)
                    .accessibilityLabel("ローカルの曲を追加")
                    Menu {
                        Button {
                            playlistSort = 0
                        } label: {
                            if playlistSort == 0 {
                                Label("最近追加した順", systemImage: "checkmark")
                            } else {
                                Text("最近追加した順")
                            }
                        }
                        Button {
                            playlistSort = 1
                        } label: {
                            if playlistSort == 1 {
                                Label("名前順", systemImage: "checkmark")
                            } else {
                                Text("名前順")
                            }
                        }
                    } label: {
                        Image(systemName: "checklist")
                            .font(.system(size: 17))
                            .frame(width: 42, height: 40)
                    }
                }
                .foregroundStyle(.primary)
                .libraryPillBackground()
                Button {
                    showSettings = true
                } label: {
                    AccountIconView()
                }
                .buttonStyle(.plain)
            }
            .padding(EdgeInsets(top: 2, leading: 16, bottom: 10, trailing: 16))
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Pinned songs sit at the very top
                    // of the library in three columns,
                    // artwork over name, at most nine;
                    // tapping one plays the pinned
                    // row as its queue.
                    if !library.pinnedTracks.isEmpty {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 18) {
                            ForEach(Array(library.pinnedTracks.prefix(9))) { track in
                                Button {
                                    player.select(track, library: library, queue: Array(library.pinnedTracks.prefix(9)))
                                } label: {
                                    pinnedCard(track)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        library.togglePinned(track)
                                    } label: {
                                        Label("ピン留めを解除", systemImage: "pin.slash")
                                    }
                                }
                            }
                        }
                        .padding(EdgeInsets(top: 6, leading: 16, bottom: 18, trailing: 16))
                    }
                    libraryMenuRow(icon: "music.note.list", title: "プレイリスト") {
                        LibraryPlaylistListView()
                    }
                    Divider()
                        .padding(.leading, 56)
                    libraryMenuRow(icon: "music.mic", title: "アーティスト") {
                        LibraryArtistListView()
                    }
                    Divider()
                        .padding(.leading, 56)
                    libraryMenuRow(icon: "rectangle.stack", title: "アルバム") {
                        LibraryAlbumListView()
                    }
                    Divider()
                        .padding(.leading, 56)
                    libraryMenuRow(icon: "music.note", title: "曲") {
                        LibrarySongListView(kind: .all)
                    }
                    Divider()
                        .padding(.leading, 56)
                    libraryMenuRow(icon: "folder", title: "ローカルの曲") {
                        LocalTracksView()
                    }
                    Divider()
                        .padding(.leading, 56)

                    // One grid for everything kept in
                    // the library: the favourites
                    // playlist, the own
                    // playlists, and the albums and
                    // singles added to the library
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 18) {
                        Button {
                            openPlaylistSource = .favorites
                        } label: {
                            playlistCard(name: "お気に入り", count: library.favorites.count) {
                                FavouritesArtworkView()
                            }
                        }
                        .buttonStyle(.plain)
                        ForEach(sortedPlaylists) { playlist in
                            Button {
                                openPlaylistSource = .user(playlist.id)
                            } label: {
                                playlistCard(name: playlist.name, count: playlist.tracks.count) {
                                    UserPlaylistArtworkView(track: playlist.tracks.first)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        ForEach(libraryAlbums) { item in
                            Button {
                                openAlbumItem = item
                            } label: {
                                albumCard(item)
                            }
                            .buttonStyle(.plain)
                        }
                        ForEach(librarySingles) { item in
                            Button {
                                openAlbumItem = item
                            } label: {
                                albumCard(item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(EdgeInsets(top: 14, leading: 16, bottom: 24, trailing: 16))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .floatingChromeInset(player: player)
            .navigationDestination(item: $openPlaylistSource) { source in
                LocalPlaylistPageView(source: source)
            }
            .navigationDestination(item: $openAlbumItem) { item in
                AlbumPageView(item: item, showsDoneButton: false)
            }
            .navigationDestination(isPresented: $showLocalTracks) {
                LocalTracksView()
            }
            .fileImporter(
                isPresented: $showLocalImporter,
                allowedContentTypes: [.audio, .mpeg4Audio, .mp3, .wav, .aiff],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    guard !urls.isEmpty else { return }
                    isImportingLocal = true
                    Task { @MainActor in
                        let outcome = await LocalTrackStore.importFiles(urls)
                        library.addLocalTracks(outcome.added)
                        isImportingLocal = false
                        if outcome.failed > 0 {
                            localImportMessage = outcome.added.isEmpty
                                ? "取り込めませんでした。再生できる音声ファイルを選んでください。"
                                : "\(outcome.added.count)曲を取り込みました。\(outcome.failed)曲は再生できない形式のため取り込めませんでした。"
                        } else if !outcome.added.isEmpty {
                            showLocalTracks = true
                        }
                    }
                case .failure:
                    localImportMessage = "ファイルを開けませんでした。もう一度お試しください。"
                }
            }
            .alert("ローカルの曲", isPresented: Binding(
                get: { localImportMessage != nil },
                set: { if !$0 { localImportMessage = nil } })) {
                Button("OK", role: .cancel) { localImportMessage = nil }
            } message: {
                Text(localImportMessage ?? "")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .alert("新規プレイリスト", isPresented: $showCreatePlaylist) {
            TextField("プレイリスト名", text: $newPlaylistName)
            Button("作成") {
                let name = newPlaylistName.trimmingCharacters(in: .whitespaces)
                library.createPlaylist(name: name.isEmpty ? "プレイリスト" : name)
            }
            Button("キャンセル", role: .cancel) {}
        }
    }

    private var libraryAlbums: [ReleaseItem] {
        library.favoriteAlbums.filter { !isSingleRelease($0) }
    }

    private var librarySingles: [ReleaseItem] {
        library.favoriteAlbums.filter { isSingleRelease($0) }
    }

    private func isSingleRelease(_ item: ReleaseItem) -> Bool {
        let subtitle = item.subtitle
        return subtitle.contains("シングル")
            || subtitle.contains("EP \u{30FB}")
            || subtitle.hasPrefix("EP")
    }

    private func libraryMenuRow<Destination: View>(icon: String, title: String, @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                menuRow(icon: icon, title: title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func albumCard(_ item: ReleaseItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                Color(.secondarySystemBackground)
                if let url = item.thumbnailURL {
                    ArtworkImage(url: url) {
                            Color.clear
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Text(item.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func pinnedCard(_ track: Track) -> some View {
        VStack(alignment: .center, spacing: 6) {
            ZStack {
                Color(.secondarySystemBackground)
                if let url = track.thumbnailURL {
                    ArtworkImage(url: url) {
                        Color.clear
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(track.title)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func playlistCard<Artwork: View>(name: String, count: Int, @ViewBuilder artwork: () -> Artwork) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            artwork()
                .aspectRatio(1, contentMode: .fit)
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Text("\(count)曲")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func menuRow(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(accent)
                .frame(width: 28)
            Text(title)
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 4)
    }
}

/// Monthly / yearly listening Replay, like Apple
/// Music's:
/// total listening time and the top songs,
/// artists and albums of the period, aggregated
/// from the on-device listening log. Recording
/// starts with the version that introduced the
/// log, so early periods are partial.
struct ReplayView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var yearly = false
    @State private var offset = 0

    private var period: (start: Date, end: Date, label: String) {
        let calendar = Calendar.current
        let now = Date()
        if yearly {
            let year = calendar.component(.year, from: now) + offset
            let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? now
            let end = calendar.date(byAdding: .year, value: 1, to: start) ?? now
            return (start, end, "\(year)年")
        }
        let base = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let start = calendar.date(byAdding: .month, value: offset, to: base) ?? base
        let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
        let year = calendar.component(.year, from: start)
        let month = calendar.component(.month, from: start)
        return (start, end, "\(year)年\(month)月")
    }

    var body: some View {
        let stats = library.replayStats(from: period.start, to: period.end)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Picker("期間", selection: $yearly) {
                    Text("月間").tag(false)
                    Text("年間").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: yearly) { offset = 0 }

                HStack {
                    Button { offset -= 1 } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    Spacer()
                    Text(period.label)
                        .font(.title3.weight(.bold))
                    Spacer()
                    Button { offset += 1 } label: {
                        Image(systemName: "chevron.right")
                            .font(.body.weight(.semibold))
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .disabled(offset >= 0)
                    .opacity(offset >= 0 ? 0.3 : 1)
                }
                .buttonStyle(.plain)

                if stats.totalPlays == 0 {
                    Text("この期間の記録はまだありません。曲を30秒以上聴くと1回として記録されます。記録はリプレイ機能が入ったバージョンから始まっているため、それ以前の再生は含まれません。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    summary(stats)
                    entrySection(title: "トップソング", entries: stats.topSongs, playable: true)
                    entrySection(title: "トップアーティスト", entries: stats.topArtists, playable: false)
                    entrySection(title: "トップアルバム", entries: stats.topAlbums, playable: false)
                }
            }
            .padding(16)
        }
        .navigationTitle("リプレイ")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func summary(_ stats: ReplayStats) -> some View {
        HStack(spacing: 12) {
            statBlock(value: Self.formatDuration(stats.totalSeconds), label: "合計時間")
            statBlock(value: "\(stats.totalPlays)回", label: "再生回数")
            statBlock(value: "\(stats.songCount)曲", label: "曲数")
            statBlock(value: "\(stats.artistCount)組", label: "アーティスト")
        }
    }

    private func statBlock(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func entrySection(title: String, entries: [ReplayEntry], playable: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title3.weight(.bold))
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                entryRow(rank: index + 1, entry: entry, playable: playable, entries: entries)
                if index < entries.count - 1 {
                    Divider().padding(.leading, 84)
                }
            }
        }
    }

    @ViewBuilder
    private func entryRow(rank: Int, entry: ReplayEntry, playable: Bool, entries: [ReplayEntry]) -> some View {
        let row = HStack(spacing: 12) {
            Text("\(rank)")
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .trailing)
            ZStack {
                Color(.secondarySystemBackground)
                if !entry.thumbnailURLString.isEmpty, let url = URL(string: entry.thumbnailURLString) {
                    ArtworkImage(url: url) {
                            Color.clear
                    }
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if !entry.subtitle.isEmpty {
                    Text(entry.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(entry.plays)回")
                    .font(.subheadline.weight(.semibold))
                Text(Self.formatDuration(entry.seconds))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())

        if playable {
            Button {
                let tracks = entries.map { $0.track }
                if let track = tracks.first(where: { $0.videoId == entry.id }) {
                    player.select(track, library: library, queue: tracks)
                }
            } label: {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }

    static func formatDuration(_ seconds: Double) -> String {
        let totalMinutes = Int(seconds) / 60
        if totalMinutes < 60 { return "\(totalMinutes)分" }
        return "\(totalMinutes / 60)時間\(totalMinutes % 60)分"
    }
}

/// Haptics for the Replay story: there are plenty of
/// them, so page turns, reveals, share and
/// button taps all tick, with varied styles and
/// intensity instead of one flat buzz.
enum ReplayHaptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 1.0) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: min(max(intensity, 0), 1))
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }
}

/// The yearly Replay story: full-screen pages with
/// progress bars, tap / swipe to move, a share
/// button that renders the current page as a card
/// image. LyricFlow's own naming and colours —
/// artwork-derived indigo/teal gradients with
/// lyric-line bars — rather than a copy of another
/// app's Replay. BGM changes per page on a
/// separate AVPlayer at low volume, so the main queue and
/// play log are untouched; main playback pauses
/// while the story is open and resumes after.
struct ReplayStoryView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    private enum Page {
        case intro, total, days, topArtist, topSongs, topAlbums, mood, peak, summary, empty
    }

    @State private var pageIndex = 0
    @State private var frozenPages: [Page]? = nil
    @State private var frozenStats: ReplayStats? = nil
    @StateObject private var progressModel = ReplayProgressModel()
    @State private var revealed = false
    @State private var displayedMinutes = 0
    @State private var images: [String: UIImage] = [:]
    @State private var baseColor = Color(red: 0.16, green: 0.12, blue: 0.42)
    @State private var shareItem: ReplayShareItem?
    @State private var forceRevealForShare = false
    @State private var showActivity = false
    @State private var saved = false
    @State private var bgmPlayer: AVPlayer?
    @State private var bgmVideoId: String?
    @State private var bgmGeneration = 0
    @State private var bgmStreamCache: [String: URL] = [:]
    @State private var resumeMainPlayback = false
    // Live mirror of scenePhase for the async loops.
    // The @Environment value in a captured view copy
    // is frozen at capture time, so runPage /
    // switchBGM checking scenePhase directly could
    // wait forever on a stale .inactive (BGM never
    // started) or never pause on a stale .active.
    // @State storage is shared across copies, so
    // this always reads current.
    @State private var isActive = true

    private let pageDuration: Double = 8.5

    private var year: Int { Calendar.current.component(.year, from: Date()) }

    private var stats: ReplayStats {
        // Frozen on open: aggregating the play log on
        // every render (and the progress timer renders
        // often) made page animations choppy.
        if let frozenStats { return frozenStats }
        let start = Calendar.current.date(from: DateComponents(year: year, month: 1, day: 1)) ?? Date()
        return library.replayStats(from: start, to: Date().addingTimeInterval(1))
    }

    /// Page list is frozen when the story opens so
    /// the progress-bar segment count always matches
    /// the pages actually navigable (2 in the empty
    /// state: intro + empty), even if the listening
    /// log changes while the story is open.
    private var pages: [Page] {
        if let frozenPages { return frozenPages }
        let current = stats
        guard current.totalPlays > 0 else { return [.intro, .empty] }
        var result: [Page] = [.intro, .total, .days]
        if !current.topArtists.isEmpty { result.append(.topArtist) }
        if !current.topSongs.isEmpty { result.append(.topSongs) }
        if !current.topAlbums.isEmpty { result.append(.topAlbums) }
        result += [.mood, .peak, .summary]
        return result
    }

    private var page: Page { pages[min(pageIndex, pages.count - 1)] }

    var body: some View {
        GeometryReader { geo in
            // Every layer reports exactly the screen
            // size. A plain .frame on the outer ZStack
            // was not enough: oversized background
            // shapes (the total page's 420pt ring, the
            // top artist's scaledToFill jacket) still
            // reported a wider layout size, so the
            // ZStack grew past the screen and centred
            // itself — page text slid left and the
            // controls landed in a different place on
            // every page. Exact frames on background,
            // page and controls keep all three pinned
            // to the same rectangle on every page.
            ZStack(alignment: .topLeading) {
                background
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                pageContent(page)
                    .id(pageIndex)
                    .transition(.opacity)
                    .padding(.horizontal, 26)
                    .padding(.top, 122)
                    .padding(.bottom, 96)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                controls
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        if value.location.x < geo.size.width * 0.32 {
                            goBack()
                        } else {
                            advance()
                        }
                    }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 40)
                    .onEnded { value in
                        if value.translation.width < -60 {
                            ReplayHaptics.selection()
                            advance()
                        } else if value.translation.width > 60 {
                            ReplayHaptics.selection()
                            goBack()
                        } else if value.translation.height > 90 {
                            close()
                        }
                    }
            )
            .animation(.easeInOut(duration: 0.28), value: pageIndex)
        }
        // Edge to edge: without this the reader is
        // inset by the safe area and the clipped
        // story left white bands at the top and
        // bottom of the screen.
        .ignoresSafeArea()
        .statusBarHidden(true)
        .onAppear {
            if frozenStats == nil { frozenStats = stats }
            if frozenPages == nil { frozenPages = pages }
            isActive = scenePhase == .active
        }
        .onDisappear { stopBGM() }
        .onChange(of: scenePhase) { _, phase in
            // Background audio keeps the app alive, so
            // without this the story kept advancing and
            // the BGM kept playing after leaving the app.
            // Pause the BGM here; runPage's timer only
            // counts time while active, and both resume
            // from where they stopped on return.
            // isActive mirrors the phase into @State so
            // the async loops read it live (see above).
            isActive = phase == .active
            if phase == .active {
                bgmPlayer?.play()
            } else {
                bgmPlayer?.pause()
            }
        }
        .task { await preloadImages() }
        .task(id: pageIndex) { await runPage() }
        .sheet(item: $shareItem) { item in shareSheet(item.image) }
    }

    // MARK: Chrome

    private var isLightPage: Bool { page == .intro || page == .total || page == .topSongs }
    private var chrome: Color { isLightPage ? .black : .white }

    private var background: some View {
        // Frame + clip first: the top-artist page's
        // full-bleed scaledToFill artwork otherwise
        // expands the ZStack past the screen width,
        // pushing page text off the right edge.
        backgroundContent(for: page)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .animation(.easeInOut(duration: 0.35), value: pageIndex)
    }

    @ViewBuilder
    private func backgroundContent(for page: Page) -> some View {
        switch page {
        case .intro:
            // Cream paper, black ink, red poster
            // shapes — restored at,
            // but confined to bands with no text:
            // the black ring only arcs through the
            // top-left corner (clear of the header,
            // progress bars and chip), the red circle
            // only fills the top-right corner (its
            // lowest point stays above the Replay'26
            // headline), and the red bars sit on the
            // right in the empty gap between the
            // artwork collage and the closing line,
            // ending well above that text and the
            // share button. Bar position is a height
            // fraction so the gap holds at both
            // full-screen and share-card sizes.
            GeometryReader { geo in
                ZStack {
                    Color(red:0.96,green:0.91,blue:0.82)
                    Circle()
                        .fill(Color(red:0.85,green:0.16,blue:0.12))
                        .frame(width:380,height:380)
                        .position(x:geo.size.width+70,y:-90)
                    Circle()
                        .stroke(Color.black,lineWidth:24)
                        .frame(width:370,height:370)
                        .position(x:-95,y:-125)
                    VStack(alignment:.leading,spacing:10){
                        ForEach([150,110,170],id:\.self){w in
                            Capsule().fill(Color(red:0.85,green:0.16,blue:0.12))
                                .frame(width:CGFloat(w),height:11)
                        }
                    }
                    .position(x:geo.size.width-55,y:geo.size.height*0.74+26)
                }
                .frame(width:geo.size.width,height:geo.size.height)
                .clipped()
            }
        case .total:
            ZStack {
                Color(red:1.0,green:0.82,blue:0.10)
                VStack(spacing:0){ ForEach(0..<9,id:\.self){i in Rectangle().fill(Color.black.opacity(i%2==0 ? 0.07 : 0)).frame(height:54)} }
                Circle().stroke(Color.black.opacity(0.18),lineWidth:26).frame(width:420,height:420).offset(x:190,y:-300)
            }
        case .days:
            // Flat cobalt poster with a cream ring and
            // yellow stripes, instead of the teal
            // gradient with a blurred mint blob.
            ZStack {
                Color(red:0.04,green:0.24,blue:0.78)
                Circle().stroke(Color(red:0.96,green:0.91,blue:0.82),lineWidth:20).frame(width:340,height:340).offset(x:180,y:-300)
                VStack(alignment:.leading,spacing:10){ ForEach([230,150,190],id:\.self){w in Capsule().fill(Color(red:1.0,green:0.82,blue:0.10)).frame(width:CGFloat(w),height:11)} }
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.bottomLeading).offset(x:-40,y:-110)
            }
        case .topArtist:
            ZStack {
                Color.black
                if let top = stats.topArtists.first, let img = images[top.thumbnailURLString] {
                    Image(uiImage: img).resizable().scaledToFill().frame(maxWidth: .infinity, maxHeight: .infinity).clipped().blur(radius:2).opacity(0.85)
                }
                LinearGradient(colors:[Color.black.opacity(0.15),Color(red:0.55,green:0.05,blue:0.28).opacity(0.88),Color.black],startPoint:.top,endPoint:.bottom)
            }
        case .topSongs:
            ZStack {
                Color(red:0.97,green:0.96,blue:0.93)
                VStack(spacing:0){ ForEach(0..<14,id:\.self){_ in Rectangle().fill(Color.black.opacity(0.05)).frame(height:1); Spacer() } }.padding(.top,90)
            }
        case .topAlbums:
            ZStack {
                LinearGradient(colors:[Color(red:0.24,green:0.10,blue:0.03),Color(red:0.55,green:0.22,blue:0.04),Color.black],startPoint:.topLeading,endPoint:.bottomTrailing)
                Circle().fill(Color.orange.opacity(0.4)).frame(width:360,height:360).blur(radius:40).offset(x:170,y:280)
            }
        case .mood:
            ZStack {
                LinearGradient(colors:[Color(red:0.32,green:0.05,blue:0.62),Color(red:0.85,green:0.20,blue:0.55),Color(red:1.0,green:0.55,blue:0.15)],startPoint:.topLeading,endPoint:.bottomTrailing)
                ForEach(0..<7,id:\.self){i in Circle().fill(Color.white.opacity(0.16)).frame(width:CGFloat(24+i*14),height:CGFloat(24+i*14)).offset(x:CGFloat(-150+i*52),y:CGFloat(-320+i*96)) }
            }
        case .peak:
            ZStack {
                LinearGradient(colors:[Color(red:0.02,green:0.05,blue:0.24),Color(red:0.05,green:0.18,blue:0.45),Color.black],startPoint:.top,endPoint:.bottom)
                ForEach(0..<26,id:\.self){i in Circle().fill(Color.white.opacity(0.7)).frame(width:3,height:3).offset(x:CGFloat((i*67)%360-180),y:CGFloat((i*113)%640-320)) }
            }
        case .summary, .empty:
            ZStack {
                Color(red:0.07,green:0.07,blue:0.09)
                Circle().fill(baseColor.opacity(0.8)).frame(width:380,height:380).blur(radius:44).offset(x:0,y:-300)
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            // Close button sits above the progress
            // bars, at the top right.
            HStack {
                Spacer()
                Button {
                    close()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(chrome)
                        .frame(width: 38, height: 38)
                        .background(chrome.opacity(0.16), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
            ReplayProgressBars(model: progressModel, count: pages.count,
                               pageIndex: pageIndex, chrome: chrome)
            HStack {
                Text("Replay'\(String(format: "%02d", year % 100))")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(chrome.opacity(0.85))
                Spacer()
                Text("LyricFlow")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(chrome.opacity(0.85))
            }
            .padding(.top, 2)
            Spacer()
            HStack {
                Text(pageIndex < pages.count - 1 ? "タップで次へ進みます" : "以上です")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(chrome.opacity(0.65))
                Spacer()
                Button {
                    shareCurrentPage()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(chrome)
                        .frame(width: 50, height: 50)
                        .background(chrome.opacity(0.18), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Navigation and timing

    private func runPage() async {
        // Reset without animation: an animated
        // progress value kept interpolating after a
        // skip, so the previous page's bar looked
        // like it was still moving. Progress is now
        // stepped by the timer below, never animated.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { progressModel.progress = 0 }
        revealed = false
        displayedMinutes = 0
        let current = pageIndex
        try? await Task.sleep(nanoseconds: 180_000_000)
        guard !Task.isCancelled, pageIndex == current else { return }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) { revealed = true }
        if page == .total {
            withAnimation(.easeOut(duration: 1.3)) {
                displayedMinutes = Int(stats.totalSeconds) / 60
            }
        }
        Task { await revealHaptics(for: page) }
        Task { await switchBGM(for: page) }
        // Step the current page's bar explicitly,
        // pausing while the share sheet is up or the
        // app is not active (background / app switcher),
        // so closing the app does not advance the story.
        // Completed bars stay full and future bars
        // empty via fill(for:); only this page moves.
        var waited = 0.2
        while waited < pageDuration {
            try? await Task.sleep(nanoseconds: 50_000_000)
            guard !Task.isCancelled, pageIndex == current else { return }
            if shareItem == nil && !showActivity && isActive {
                waited += 0.05
                progressModel.progress = min(1, waited / pageDuration)
            }
        }
        guard pageIndex == current else { return }
        progressModel.progress = 1
        advance(auto: true)
    }

    private func revealHaptics(for page: Page) async {
        switch page {
        case .intro:
            ReplayHaptics.impact(.medium, intensity: 0.8)
            try? await Task.sleep(nanoseconds: 160_000_000)
            ReplayHaptics.impact(.light, intensity: 0.6)
        case .total:
            for step in 0..<4 {
                ReplayHaptics.impact(.light, intensity: 0.35 + CGFloat(step) * 0.18)
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            ReplayHaptics.impact(.medium, intensity: 0.9)
        case .days, .mood, .peak:
            for step in 0..<5 {
                ReplayHaptics.impact(.light, intensity: 0.35 + CGFloat(step) * 0.15)
                try? await Task.sleep(nanoseconds: 130_000_000)
            }
            ReplayHaptics.impact(.medium, intensity: 0.9)
        case .topArtist:
            ReplayHaptics.impact(.heavy, intensity: 1.0)
            try? await Task.sleep(nanoseconds: 220_000_000)
            ReplayHaptics.success()
        case .topSongs, .topAlbums:
            let count = min(5, page == .topSongs ? stats.topSongs.count : stats.topAlbums.count)
            for step in 0..<count {
                ReplayHaptics.impact(.light, intensity: 0.4 + CGFloat(step) * 0.13)
                try? await Task.sleep(nanoseconds: 140_000_000)
            }
        case .summary:
            ReplayHaptics.impact(.medium, intensity: 0.85)
            try? await Task.sleep(nanoseconds: 200_000_000)
            ReplayHaptics.success()
        case .empty:
            ReplayHaptics.impact(.soft, intensity: 0.7)
        }
    }

    private func advance(auto: Bool = false) {
        if pageIndex >= pages.count - 1 {
            if auto {
                ReplayHaptics.success()
                dismiss()
            } else {
                ReplayHaptics.impact(.rigid, intensity: 0.7)
            }
            return
        }
        ReplayHaptics.impact(.light, intensity: 0.55 + CGFloat(pageIndex) * 0.09)
        revealed = false
        progressModel.progress = 0
        pageIndex += 1
    }

    private func goBack() {
        guard pageIndex > 0 else {
            ReplayHaptics.impact(.soft, intensity: 0.6)
            return
        }
        ReplayHaptics.impact(.soft, intensity: 0.75)
        revealed = false
        progressModel.progress = 0
        pageIndex -= 1
    }

    private func close() {
        ReplayHaptics.impact(.soft, intensity: 0.8)
        stopBGM()
        dismiss()
    }

    // MARK: BGM

    /// Which song(s) back each page: the top song
    /// for intro / total / summary, the top artist's
    /// most-played song on their page, a song from
    /// the top album on the albums page, and on the
    /// top-songs page a quick run up the ranking
    /// (#5 to #1, landing on #1).
    private func bgmVideoIds(for page: Page) -> [String] {
        let current = stats
        func id(_ entry: ReplayEntry?) -> String? {
            guard let videoId = entry?.record.videoId, !videoId.isEmpty else { return nil }
            return videoId
        }
        switch page {
        case .intro, .total, .days, .mood, .peak, .summary:
            return [id(current.topSongs.first)].compactMap { $0 }
        case .topArtist:
            let artist = current.topArtists.first
            let song = current.topSongs.first { $0.subtitle == artist?.title } ?? artist
            return [id(song)].compactMap { $0 }
        case .topSongs:
            return current.topSongs.prefix(5).reversed().compactMap { id($0) }
        case .topAlbums:
            let album = current.topAlbums.first
            let song = current.topSongs.first { $0.record.album == album?.title } ?? album
            return [id(song)].compactMap { $0 }
        case .empty:
            return []
        }
    }

    /// Crossfades the separate BGM player to the
    /// page's song. The main player's queue,
    /// position and play log are untouched; if music
    /// was playing it pauses for the story and
    /// resumes on close. A generation counter drops
    /// stale switches when pages change quickly.
    private func switchBGM(for page: Page) async {
        bgmGeneration += 1
        let generation = bgmGeneration
        let videoIds = bgmVideoIds(for: page)
        guard !videoIds.isEmpty else { return }
        if player.isPlaying {
            resumeMainPlayback = true
            player.pause()
        }
        for (index, videoId) in videoIds.enumerated() {
            // Hold the switch (including the ranking
            // page's song run-up) while backgrounded;
            // it picks up again on return.
            while !isActive {
                try? await Task.sleep(nanoseconds: 200_000_000)
                guard generation == bgmGeneration else { return }
            }
            guard generation == bgmGeneration else { return }
            if videoId != bgmVideoId || bgmPlayer == nil {
                await fadeOutBGM(generation: generation)
                guard generation == bgmGeneration else { return }
                let url: URL?
                if let cached = bgmStreamCache[videoId] {
                    url = cached
                } else {
                    url = (try? await InnertubeClient.shared.streamURL(videoId: videoId))?.url
                    if let url { bgmStreamCache[videoId] = url }
                }
                guard generation == bgmGeneration, let url else { return }
                let bgm = AVPlayer(playerItem: AVPlayerItem(url: url))
                bgm.volume = 0
                bgmPlayer = bgm
                bgmVideoId = videoId
                // Start a little in, past most intros.
                await bgm.seek(to: CMTime(seconds: 20, preferredTimescale: 600),
                               toleranceBefore: .zero, toleranceAfter: .zero)
                guard generation == bgmGeneration, bgmPlayer === bgm else { return }
                // If the app left the foreground during
                // the fetch/seek, stay paused; the
                // scenePhase handler resumes on return.
                if isActive { bgm.play() }
                await fadeBGM(bgm, to: 0.35, generation: generation)
            } else if let bgm = bgmPlayer {
                // Same song as the previous page:
                // keep it playing, just restore level
                // in case a fade was interrupted. Play
                // explicitly too: if an earlier pause
                // (backgrounding, a missed resume) left
                // it stopped, fading alone stays silent.
                if isActive { bgm.play() }
                await fadeBGM(bgm, to: 0.35, generation: generation)
            }
            // On the ranking page, move up to the
            // next song shortly; the last one stays.
            if index < videoIds.count - 1 {
                try? await Task.sleep(nanoseconds: 850_000_000)
            }
        }
    }

    private func fadeBGM(_ bgm: AVPlayer, to target: Float, generation: Int) async {
        let start = bgm.volume
        for step in 1...6 {
            try? await Task.sleep(nanoseconds: 60_000_000)
            guard generation == bgmGeneration, bgmPlayer === bgm else { return }
            bgm.volume = start + (target - start) * Float(step) / 6
        }
    }

    private func fadeOutBGM(generation: Int) async {
        guard let old = bgmPlayer else { return }
        await fadeBGM(old, to: 0, generation: generation)
        guard generation == bgmGeneration else { return }
        old.pause()
        old.replaceCurrentItem(with: nil)
        if bgmPlayer === old {
            bgmPlayer = nil
            bgmVideoId = nil
        }
    }

    private func stopBGM() {
        bgmGeneration += 1
        bgmPlayer?.pause()
        bgmPlayer?.replaceCurrentItem(with: nil)
        bgmPlayer = nil
        bgmVideoId = nil
        if resumeMainPlayback {
            resumeMainPlayback = false
            player.play()
        }
    }

    // MARK: Share

    private func shareCurrentPage() {
        ReplayHaptics.impact(.medium, intensity: 0.9)
        // Render fully BEFORE presenting: the sheet is
        // bound to the finished item, so the preview is
        // there on the first open, not only the second.
        if let image = renderShareCard() {
            presentShare(image)
        } else {
            // One retry on the next runloop turn in case
            // artwork/layout was not ready to render yet.
            DispatchQueue.main.async {
                if let image = self.renderShareCard() {
                    self.presentShare(image)
                }
            }
        }
    }

    private func presentShare(_ image: UIImage) {
        saved = false
        ReplayHaptics.selection()
        shareItem = ReplayShareItem(image: image)
    }

    private func renderShareCard() -> UIImage? {
        revealed = true
        displayedMinutes = Int(stats.totalSeconds) / 60
        forceRevealForShare = true
        defer { forceRevealForShare = false }
        let card = ZStack(alignment: .topLeading) {
            // Exact frames, same as the story: an
            // oversized background shape otherwise
            // widens the card layout and shifts the
            // page text left in the rendered image.
            backgroundContent(for: page)
                .frame(width: 360, height: 640)
                .clipped()
            pageContent(page)
                .padding(30)
                .frame(width: 360, height: 640, alignment: .topLeading)
            VStack {
                Spacer()
                Text("LyricFlow Replay \(String(year))")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isLightPage ? Color.black.opacity(0.6) : Color.white.opacity(0.75))
                    .padding(.bottom, 20)
            }
            .frame(width: 360, height: 640)
        }
        .frame(width: 360, height: 640)
        .clipped()
        let renderer = ImageRenderer(content: card)
        renderer.proposedSize = ProposedViewSize(width: 360, height: 640)
        renderer.scale = 3
        return renderer.uiImage
    }

    private func shareSheet(_ image: UIImage) -> some View {
        VStack(spacing: 18) {
            Text("このページを共有します")
                .font(.headline)
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 191, height: 340)
                .background(Color(red: 0.10, green: 0.08, blue: 0.30))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.black.opacity(0.08), lineWidth: 1))
            if saved {
                Text("保存しました")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 14) {
                Button {
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    saved = true
                    ReplayHaptics.success()
                } label: {
                    Label("保存", systemImage: "square.and.arrow.down")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                }
                .buttonStyle(.plain)
                Button {
                    ReplayHaptics.impact(.medium, intensity: 0.85)
                    showActivity = true
                } label: {
                    Label("共有", systemImage: "square.and.arrow.up")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.30, green: 0.22, blue: 0.72), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(22)
        .presentationDetents([.height(500)])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showActivity) {
            ReplayActivityView(items: [image])
        }
    }

    // MARK: Artwork

    private func preloadImages() async {
        let current = stats
        var urls: [String] = []
        for entry in Array(current.topSongs.prefix(5)) + Array(current.topArtists.prefix(1)) + Array(current.topAlbums.prefix(5)) {
            if !entry.thumbnailURLString.isEmpty, !urls.contains(entry.thumbnailURLString) {
                urls.append(entry.thumbnailURLString)
            }
        }
        for string in urls {
            guard let url = URL(string: string),
                  let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: data) else { continue }
            images[string] = image
        }
        if let top = current.topArtists.first ?? current.topSongs.first,
           let image = images[top.thumbnailURLString],
           let color = Self.averageColor(of: image) {
            baseColor = color
        }
    }

    private static func averageColor(of image: UIImage) -> Color? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let extent = ciImage.extent
        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: ciImage,
            kCIInputExtentKey: CIVector(cgRect: extent)
        ]), let output = filter.outputImage else { return nil }
        var bitmap = [UInt8](repeating: 0, count: 4)
        CIContext().render(output, toBitmap: &bitmap, rowBytes: 4,
                           bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                           format: .RGBA8,
                           colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        // Darken toward the story's indigo so white
        // text stays readable whatever the jacket.
        let r = Double(bitmap[0]) / 255 * 0.45 + 0.05
        let g = Double(bitmap[1]) / 255 * 0.45 + 0.04
        let b = Double(bitmap[2]) / 255 * 0.45 + 0.16
        return Color(red: r, green: g, blue: b)
    }

    @ViewBuilder
    private func artwork(_ entry: ReplayEntry, size: CGFloat, radius: CGFloat) -> some View {
        ZStack {
            Color.white.opacity(0.14)
            if let image = images[entry.thumbnailURLString] {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let url = URL(string: entry.thumbnailURLString),
                      !entry.thumbnailURLString.isEmpty {
                ArtworkImage(url: url) {
                        Color.clear
                }
            } else {
                Image(systemName: "music.note")
                    .foregroundStyle(Color.white.opacity(0.7))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }

    // MARK: Pages

    @ViewBuilder
    private func pageContent(_ page: Page) -> some View {
        switch page {
        case .intro: introPage
        case .total: totalPage
        case .days: daysPage
        case .topArtist: topArtistPage
        case .topSongs: songsPage
        case .topAlbums: albumsPage
        case .mood: moodPage
        case .peak: peakPage
        case .summary: summaryPage
        case .empty: emptyPage
        }
    }

    private func reveal(_ delay: Double = 0) -> some ViewModifier {
        ReplayRevealModifier(revealed: revealed || forceRevealForShare, delay: forceRevealForShare ? 0 : delay)
    }

    private func chip(_ text: String, dark: Bool = false) -> some View {
        Text(text).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.65)
            .foregroundStyle(dark ? Color.white : Color.black)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(dark ? Color.black.opacity(0.55) : Color.white.opacity(0.92), in: Capsule())
    }

    private var introPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Replay'\(String(year % 100))").font(.system(size: 64, weight: .black)).foregroundStyle(.black)
                .lineLimit(1).minimumScaleFactor(0.6).modifier(reveal(0.06))
            Text("\(String(year))年、あなたの音楽は\nこんな感じでした").font(.system(size: 30, weight: .heavy)).foregroundStyle(.black).lineLimit(2).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
                .modifier(reveal(0.14))
            ZStack {
                ForEach(Array(stats.topSongs.prefix(3).enumerated()), id: \.element.id) { index, entry in
                    artwork(entry, size: 150, radius: 18)
                        .rotationEffect(.degrees(Double(index - 1) * 9))
                        .offset(x: CGFloat(index - 1) * 92, y: CGFloat(abs(index - 1)) * 16)
                        .shadow(color: .black.opacity(0.5), radius: 16, y: 8)
                        .modifier(reveal(0.22 + Double(index) * 0.12))
                }
            }.frame(maxWidth: .infinity).frame(height: 190).padding(.top, 10)
            Spacer()
            Text("歌詞と一緒に振り返ります。準備はいいですか？").font(.title3.weight(.bold)).lineLimit(2).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.black.opacity(0.85)).modifier(reveal(0.55))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var totalPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            chip("合計時間", dark: true).modifier(reveal())
            Text("今年はこれだけ\n聴いていました").font(.system(size: 36, weight: .black)).foregroundStyle(.black).lineLimit(2).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true).modifier(reveal(0.06))
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("\(displayedMinutes)").font(.system(size: 104, weight: .black, design: .rounded)).foregroundStyle(.black)
                    .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.45)
                Text("分").font(.system(size: 36, weight: .black)).foregroundStyle(.black)
            }.modifier(reveal(0.14))
            Text("およそ\(ReplayView.formatDuration(stats.totalSeconds))です").font(.title2.weight(.heavy)).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.65).modifier(reveal(0.3))
            HStack(spacing: 10) {
                chip("\(stats.totalPlays)回再生", dark: true)
                chip("\(stats.songCount)曲", dark: true)
                chip("\(stats.artistCount)組", dark: true)
            }.modifier(reveal(0.42))
            Spacer()
            Text(stats.totalSeconds > 36000 ? "かなり聴いていますね！" : "ここからもっと増えそうです").font(.headline.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.black.opacity(0.75)).modifier(reveal(0.52))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var daysPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            chip("聴いた日").modifier(reveal())
            Text("\(stats.listeningDays)日も\n音楽と一緒でした").font(.system(size: 40, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true).modifier(reveal(0.06))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(26), spacing: 8), count: 7), alignment: .leading, spacing: 8) {
                ForEach(0..<min(max(stats.listeningDays, 1), 70), id: \.self) { i in
                    Circle().fill(i % 5 == 0 ? Color(red:1.0,green:0.82,blue:0.10) : Color.white.opacity(0.85)).frame(width: 22, height: 22)
                }
            }.modifier(reveal(0.15))
            HStack(spacing: 12) {
                VStack(alignment: .leading) {
                    Text("最長連続").font(.caption.weight(.bold)).foregroundStyle(Color.white.opacity(0.7))
                    Text("\(stats.longestStreak)日").font(.system(size: 34, weight: .black)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading) {
                    Text("1日平均").font(.caption.weight(.bold)).foregroundStyle(Color.white.opacity(0.7))
                    Text(stats.listeningDays > 0 ? ReplayView.formatDuration(stats.totalSeconds / Double(stats.listeningDays)) : "-")
                        .font(.system(size: 34, weight: .black)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 18))
            }.modifier(reveal(0.4))
            Spacer()
            Text(stats.longestStreak >= 7 ? "連続で聴いていた時期がありましたね！" : "思い出したときに聴く感じですね").font(.headline.weight(.bold)).foregroundStyle(Color.white.opacity(0.9)).modifier(reveal(0.5))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var topArtistPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            chip("いちばん聴いたアーティスト").modifier(reveal())
            if let top = stats.topArtists.first {
                artwork(top, size: 190, radius: 22).shadow(color: .black.opacity(0.55), radius: 20, y: 10).modifier(reveal(0.1))
                Text(top.title).font(.system(size: 44, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.45).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).modifier(reveal(0.22))
                Text("\(ReplayView.formatDuration(top.seconds))・\(top.plays)回です。\(stats.artistCount)組の中でダントツでした")
                    .font(.title3.weight(.bold)).foregroundStyle(Color.white.opacity(0.92)).lineLimit(3).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).modifier(reveal(0.34))
                if stats.topArtists.count > 1 {
                    HStack(spacing: 8) { ForEach(Array(stats.topArtists.dropFirst().prefix(3)), id: \.id) { chip($0.title, dark: true) } }.frame(maxWidth: .infinity, alignment: .leading).modifier(reveal(0.46))
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var songsPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            chip("よく聴いた曲", dark: true).modifier(reveal())
            Text("今年のベスト5です").font(.system(size: 34, weight: .black)).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.7).modifier(reveal(0.05))
            ForEach(Array(stats.topSongs.prefix(5).enumerated()), id: \.element.id) { index, entry in
                HStack(spacing: 12) {
                    Text("\(index + 1)").font(.system(size: index == 0 ? 40 : 28, weight: .black, design: .rounded))
                        .foregroundStyle(index == 0 ? Color.red : Color.black.opacity(0.45)).frame(width: 36)
                    artwork(entry, size: index == 0 ? 72 : 54, radius: 10)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.title).font(index == 0 ? .title3.weight(.black) : .headline).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity, alignment: .leading)
                        if !entry.subtitle.isEmpty { Text(entry.subtitle).font(.subheadline).foregroundStyle(Color.black.opacity(0.55)).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity, alignment: .leading) }
                        Capsule().fill(Color.black.opacity(0.85)).frame(width: CGFloat(40 + entry.plays * 8 > 150 ? 150 : 40 + entry.plays * 8), height: 5)
                    }.frame(maxWidth: .infinity, alignment: .leading).layoutPriority(1)
                    Text("\(entry.plays)回").font(.subheadline.weight(.black)).foregroundStyle(.black).lineLimit(1).fixedSize(horizontal: true, vertical: false).layoutPriority(2)
                }.padding(10).background(index == 0 ? Color.yellow.opacity(0.55) : Color.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 16))
                .modifier(reveal(0.12 + Double(index) * 0.13))
            }
            Spacer()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var albumsPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            chip("よく聴いたアルバム").modifier(reveal())
            Text("ジャケット棚は、\nこんな感じです").font(.system(size: 38, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true).modifier(reveal(0.06))
            if let top = stats.topAlbums.first {
                HStack(alignment: .bottom, spacing: 14) {
                    artwork(top, size: 196, radius: 16).shadow(color: .black.opacity(0.5), radius: 18, y: 10)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("1位").font(.caption.weight(.black)).foregroundStyle(Color.orange)
                        Text(top.title).font(.title2.weight(.black)).foregroundStyle(.white).lineLimit(3).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true)
                        Text("\(top.plays)回聴きました").font(.subheadline.weight(.bold)).foregroundStyle(Color.white.opacity(0.8)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }.modifier(reveal(0.16))
            }
            HStack(spacing: 12) {
                ForEach(Array(stats.topAlbums.dropFirst().prefix(4).enumerated()), id: \.element.id) { index, entry in
                    VStack(spacing: 6) {
                        artwork(entry, size: 68, radius: 10)
                        Text(entry.title).font(.caption2.weight(.bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7).frame(width: 72)
                    }.modifier(reveal(0.3 + Double(index) * 0.1))
                }
            }
            Spacer()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var moodPage: some View {
        let repeatHeavy = stats.songCount > 0 && Double(stats.totalPlays) / Double(max(stats.songCount, 1)) >= 3
        let artistHeavy = stats.artistCount > 0 && (stats.topArtists.first?.seconds ?? 0) > stats.totalSeconds * 0.4
        return VStack(alignment: .leading, spacing: 16) {
            chip("あなたの聴き方").modifier(reveal())
            Text(artistHeavy ? "推し集中\nタイプ" : (repeatHeavy ? "リピート職人\nタイプ" : "いろいろ開拓\nタイプ"))
                .font(.system(size: 42, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.6).modifier(reveal(0.08))
            Text(artistHeavy ? "好きなアーティストをとことん聴く感じですね" : (repeatHeavy ? "気に入った曲を何回も聴くタイプですね" : "新しい曲にもどんどん行くタイプですね"))
                .font(.title3.weight(.bold)).foregroundStyle(Color.white.opacity(0.92)).lineLimit(3).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true).modifier(reveal(0.2))
            VStack(spacing: 12) {
                moodBar(label: "リピート度", value: min(1, Double(stats.totalPlays) / Double(max(stats.songCount, 1)) / 5))
                moodBar(label: "アーティスト集中度", value: stats.totalSeconds > 0 ? min(1, (stats.topArtists.first?.seconds ?? 0) / stats.totalSeconds) : 0)
                moodBar(label: "開拓度", value: min(1, Double(stats.songCount) / 100))
            }.padding(18).background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 20)).modifier(reveal(0.34))
            HStack(spacing: 8) {
                chip("\(stats.songCount)曲")
                chip("\(stats.artistCount)組")
                chip("\(stats.totalPlays)回")
            }.modifier(reveal(0.48))
            Spacer()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func moodBar(label: String, value: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline.weight(.black)).foregroundStyle(.white)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25))
                    Capsule().fill(Color.white).frame(width: geo.size.width * CGFloat(max(0.04, value)))
                }
            }.frame(height: 10)
        }
    }

    private var peakPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            chip("いちばん聴いていた時間").modifier(reveal())
            Text("\(stats.peakHour)時ごろが\nピークでした").font(.system(size: 40, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true).modifier(reveal(0.06))
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<24, id: \.self) { hour in
                    let maxV = max(stats.hourSeconds.max() ?? 1, 1)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(hour == stats.peakHour ? Color.yellow : Color.white.opacity(0.55))
                        .frame(height: CGFloat(14 + 120 * stats.hourSeconds[hour] / maxV))
                        .frame(maxWidth: .infinity)
                }
            }.frame(height: 140).modifier(reveal(0.2))
            HStack { Text("0時").font(.caption.weight(.bold)); Spacer(); Text("12時").font(.caption.weight(.bold)); Spacer(); Text("23時").font(.caption.weight(.bold)) }
                .foregroundStyle(Color.white.opacity(0.7)).modifier(reveal(0.3))
            if let day = stats.peakDay {
                VStack(alignment: .leading, spacing: 4) {
                    Text("いちばん聴いた日").font(.caption.weight(.black)).foregroundStyle(Color.yellow)
                    Text(day, format: .dateTime.month().day().weekday()).font(.title2.weight(.black)).foregroundStyle(.white)
                    Text("\(ReplayView.formatDuration(stats.peakDaySeconds))聴いていました").font(.headline).foregroundStyle(Color.white.opacity(0.85))
                }.padding(16).background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 18)).modifier(reveal(0.42))
            }
            Spacer()
            Text(stats.peakHour >= 22 || stats.peakHour < 5 ? "夜型ですね！" : "昼の音楽タイムですね").font(.headline.weight(.bold)).foregroundStyle(Color.white.opacity(0.9)).modifier(reveal(0.52))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(String(year))年のまとめです").font(.system(size: 34, weight: .black)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7).modifier(reveal())
            VStack(alignment: .leading, spacing: 0) {
                if let top = stats.topArtists.first {
                    HStack(spacing: 14) {
                        artwork(top, size: 76, radius: 12)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("トップアーティスト").font(.caption.weight(.black)).foregroundStyle(Color.black.opacity(0.5))
                            Text(top.title).font(.title3.weight(.black)).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
                        }
                    }.padding(.bottom, 12)
                }
                summaryRow(label: "合計時間", value: ReplayView.formatDuration(stats.totalSeconds))
                summaryRow(label: "聴いた日", value: "\(stats.listeningDays)日")
                summaryRow(label: "再生回数", value: "\(stats.totalPlays)回")
                summaryRow(label: "聴いた曲", value: "\(stats.songCount)曲")
                summaryRow(label: "アーティスト", value: "\(stats.artistCount)組")
                if let song = stats.topSongs.first { summaryRow(label: "いちばん聴いた曲", value: song.title) }
                HStack(spacing: 4) { ForEach(0..<28, id: \.self) { i in Rectangle().fill(Color.black).frame(width: i % 3 == 0 ? 3 : 1.5, height: 34) } }
                    .frame(maxWidth: .infinity).padding(.top, 14)
            }.padding(20).background(Color.white, in: RoundedRectangle(cornerRadius: 22))
            .rotationEffect(.degrees(-1)).shadow(color: .black.opacity(0.45), radius: 18, y: 10).modifier(reveal(0.14))
            Spacer()
            Text("右下のボタンで共有できます。来年もいい曲に出会えますように！").font(.headline.weight(.bold)).foregroundStyle(Color.white.opacity(0.92)).modifier(reveal(0.4))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summaryRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(.subheadline.weight(.bold)).foregroundStyle(Color.black.opacity(0.55)).lineLimit(1).fixedSize()
            Spacer()
            Text(value).font(.headline.weight(.black)).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
        }.padding(.vertical, 9).overlay(alignment: .bottom) { Rectangle().fill(Color.black.opacity(0.12)).frame(height: 1) }
    }

    private var emptyPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("まだ記録が\nありません").font(.system(size: 44, weight: .black)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true).modifier(reveal())
            Text("曲を30秒以上聴くと記録されます。たくさん聴いて、また開いてみてください").font(.title3.weight(.bold)).lineLimit(4).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.white.opacity(0.88)).modifier(reveal(0.12))
            Spacer()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Progress lives in its own observable so the
/// 50ms timer only re-renders the bars, not the
/// whole story page (that was the choppiness).
private final class ReplayProgressModel: ObservableObject {
    @Published var progress: Double = 0
}

private struct ReplayProgressBars: View {
    @ObservedObject var model: ReplayProgressModel
    var count: Int
    var pageIndex: Int
    var chrome: Color

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(chrome.opacity(0.28))
                    .frame(height: 4)
                    .overlay(alignment: .leading) {
                        GeometryReader { bar in
                            Capsule()
                                .fill(chrome)
                                .frame(width: bar.size.width * fill(for: index), height: 4)
                        }
                    }
            }
        }
    }

    private func fill(for index: Int) -> CGFloat {
        if index < pageIndex { return 1 }
        if index == pageIndex { return CGFloat(model.progress) }
        return 0
    }
}

/// Staggered fade/rise used by every story page.
private struct ReplayRevealModifier: ViewModifier {
    var revealed: Bool
    var delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed ? 0 : 22)
            .animation(.spring(response: 0.42, dampingFraction: 0.88).delay(delay), value: revealed)
    }
}

/// A rendered share card. Presenting the sheet by
/// item guarantees the image exists before the sheet
/// appears, so the preview shows on first open.
private struct ReplayShareItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct ReplayActivityView: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// The favourites playlist's artwork: a white square
/// with a filled red star.
struct FavouritesArtworkView: View {
    var body: some View {
        ZStack {
            Color.white
            Image(systemName: "star.fill")
                .font(.system(size: 52))
                .foregroundStyle(.red)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.08), lineWidth: 1))
    }
}

/// A user playlist's artwork: its first track's jacket,
/// or a plain note placeholder while it is empty.
struct UserPlaylistArtworkView: View {
    var track: Track?

    var body: some View {
        ZStack {
            Color(.secondarySystemBackground)
            if let url = track?.thumbnailURL {
                ArtworkImage(url: url) {
                        Color.clear
                }
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 34))
                    .foregroundStyle(.secondary)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// A local playlist page: the favourites playlist
/// (live from the library) or one user playlist, with
/// the same header and play/shuffle controls as the
/// remote playlist page.
struct LocalPlaylistPageView: View {
    enum Source: Hashable {
        case favorites
        case user(String)
        /// This month's Replay, as a playlist of the
        /// month's top songs.
        case monthlyReplay
    }

    var source: Source
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss

    private var userPlaylist: UserPlaylist? {
        if case .user(let id) = source {
            return library.userPlaylists.first { $0.id == id }
        }
        return nil
    }

    private var tracks: [Track] {
        switch source {
        case .favorites: return library.favorites
        case .user: return userPlaylist?.tracks ?? []
        case .monthlyReplay:
            let calendar = Calendar.current
            let now = Date()
            let start = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
            return library.replayStats(from: start, to: now.addingTimeInterval(1))
                .topSongs.map { $0.track }
        }
    }

    private var title: String {
        switch source {
        case .favorites: return "お気に入り"
        case .user: return userPlaylist?.name ?? "プレイリスト"
        case .monthlyReplay:
            return "\(Calendar.current.component(.month, from: Date()))月のリプレイ"
        }
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    headerArtwork
                        .frame(width: 200, height: 200)
                        .shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 8)
                    Text(title)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                    Text("\(tracks.count)曲")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if !tracks.isEmpty {
                        HStack(spacing: 12) {
                            playButton(shuffle: false)
                            playButton(shuffle: true)
                        }
                        .padding(.top, 6)
                    }
                }
                .frame(maxWidth: .infinity)
                .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                .listRowSeparator(.hidden)
            }
            Section {
                if tracks.isEmpty {
                    Text(source == .favorites ? "お気に入りの曲はまだありません"
                         : source == .monthlyReplay ? "今月の記録はまだありません。曲を30秒以上聴くと記録されます"
                         : "曲はまだありません。プレイヤーのメニューから追加できます")
                        .foregroundStyle(.secondary)
                }
                ForEach(tracks) { track in
                    SongRow(track: track, queue: tracks)
                }
                .onDelete(perform: source == .monthlyReplay ? nil : { offsets in
                    switch source {
                    case .favorites:
                        library.removeFavorites(at: offsets)
                    case .user(let id):
                        library.removeFromPlaylist(at: offsets, playlistId: id)
                    case .monthlyReplay:
                        break
                    }
                })
            }
        }
        .listStyle(.plain)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if case .user(let id) = source {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("プレイリストを削除", role: .destructive) {
                            library.deletePlaylist(id: id)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(.primary)
                    }
                }
            }
        }
        .floatingChromeInset(player: player)
    }

    @ViewBuilder
    private var headerArtwork: some View {
        switch source {
        case .favorites:
            FavouritesArtworkView()
        case .user, .monthlyReplay:
            UserPlaylistArtworkView(track: tracks.first)
        }
    }

    private func playButton(shuffle: Bool) -> some View {
        Button {
            let queue = shuffle ? tracks.shuffled() : tracks
            if let first = queue.first {
                player.select(first, library: library, queue: queue)
            }
        } label: {
            Label(shuffle ? "シャッフル" : "再生", systemImage: shuffle ? "shuffle" : "play.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.secondary.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Albums added from the album page's add button,
/// listed in the library; tapping one reopens its
/// page, swiping removes it.

struct LibraryPlaylistListView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController

    private var monthlyReplayTracks: [Track] {
        let calendar = Calendar.current
        let now = Date()
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        return library.replayStats(from: start, to: now.addingTimeInterval(1))
            .topSongs.map { $0.track }
    }

    var body: some View {
        List {
            NavigationLink {
                LocalPlaylistPageView(source: .favorites)
            } label: {
                HStack(spacing: 12) {
                    FavouritesArtworkView()
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("お気に入り")
                        Text("\(library.favorites.count)曲")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
            if Calendar.current.component(.month, from: Date()) != 12 {
                NavigationLink {
                    LocalPlaylistPageView(source: .monthlyReplay)
                } label: {
                    HStack(spacing: 12) {
                        UserPlaylistArtworkView(track: monthlyReplayTracks.first)
                            .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Calendar.current.component(.month, from: Date()))月のリプレイ")
                                .lineLimit(1)
                            Text("\(monthlyReplayTracks.count)曲")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            ForEach(library.userPlaylists) { playlist in
                NavigationLink {
                    LocalPlaylistPageView(source: .user(playlist.id))
                } label: {
                    HStack(spacing: 12) {
                        UserPlaylistArtworkView(track: playlist.tracks.first)
                            .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(playlist.name)
                                .lineLimit(1)
                            Text("\(playlist.tracks.count)曲")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("プレイリスト")
        .floatingChromeInset(player: player)
    }
}

struct LibraryArtistListView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController

    private var artists: [(name: String, tracks: [Track])] {
        var seen = Set<String>()
        let all = (library.favorites + library.history).filter { seen.insert($0.videoId).inserted }
        return Dictionary(grouping: all, by: { $0.artist })
            .map { (name: $0.key, tracks: $0.value) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            if artists.isEmpty {
                Text("アーティストはまだありません")
                    .foregroundStyle(.secondary)
            }
            ForEach(artists, id: \.name) { artist in
                NavigationLink {
                    List {
                        ForEach(artist.tracks) { track in
                            SongRow(track: track, queue: artist.tracks)
                        }
                    }
                    .navigationTitle(artist.name)
                    .floatingChromeInset(player: player)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color.secondary.opacity(0.15))
                            Image(systemName: "person.fill")
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 52, height: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(artist.name)
                                .lineLimit(1)
                            Text("\(artist.tracks.count)曲")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("アーティスト")
        .floatingChromeInset(player: player)
    }
}

struct LibraryAlbumListView: View {
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        List {
            if library.favoriteAlbums.isEmpty {
                Text("追加したアルバムはまだありません")
                    .foregroundStyle(.secondary)
            }
            ForEach(library.favoriteAlbums) { item in
                NavigationLink {
                    AlbumPageView(item: item, showsDoneButton: false)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Color.secondary.opacity(0.15)
                            if let url = item.thumbnailURL {
                                ArtworkImage(url: url) {
                                    Color.clear
                                }
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .lineLimit(1)
                            Text(item.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .onDelete { library.removeFavoriteAlbums(at: $0) }
        }
        .listStyle(.plain)
        .navigationTitle("アルバム")
        .floatingChromeInset(player: player)
    }

    @EnvironmentObject private var player: PlayerController
}

struct LibrarySongListView: View {
    enum Kind {
        case favorites
        case history
        case all
    }

    var kind: Kind
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController

    private var tracks: [Track] {
        switch kind {
        case .favorites: return library.favorites
        case .history: return library.history
        case .all:
            var seen = Set<String>()
            return (library.favorites + library.history).filter { seen.insert($0.videoId).inserted }
        }
    }

    private var title: String {
        switch kind {
        case .favorites: return "お気に入り"
        case .history: return "最近再生した曲"
        case .all: return "曲"
        }
    }

    private var emptyMessage: String {
        kind == .favorites
            ? "No favorites yet. Tap the star on a song or in the player."
            : "Nothing played yet. Played songs are recorded here automatically."
    }

    var body: some View {
        List {
            if tracks.isEmpty {
                Text(emptyMessage)
                    .foregroundStyle(.secondary)
            }
            ForEach(tracks) { track in
                SongRow(track: track, queue: tracks)
            }
            .onDelete { offsets in
                if kind == .favorites {
                    library.removeFavorites(at: offsets)
                } else {
                    library.removeHistory(at: offsets)
                }
            }
        }
        .navigationTitle(title)
        .floatingChromeInset(player: player)
    }
}


/// Tracks added from audio files on the device.
/// The add button opens the file picker; picked
/// files are copied into the app with their tags
/// and jacket, and play from the library like
/// any other track. Swiping a row away deletes
/// the imported copy.
struct LocalTracksView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var showImporter = false
    @State private var isImporting = false
    @State private var importMessage: String?

    var body: some View {
        List {
            if library.localTracks.isEmpty {
                Text("ローカルの曲はまだありません。右上の追加ボタンから、端末内の音声ファイルを取り込めます。")
                    .foregroundStyle(.secondary)
            }
            ForEach(library.localTracks) { track in
                SongRow(track: track, queue: library.localTracks)
            }
            .onDelete { offsets in
                library.removeLocalTracks(at: offsets)
            }
        }
        .navigationTitle("ローカルの曲")
        .floatingChromeInset(player: player)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showImporter = true
                } label: {
                    if isImporting {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.up.document")
                    }
                }
                .disabled(isImporting)
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.audio, .mpeg4Audio, .mp3, .wav, .aiff],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                guard !urls.isEmpty else { return }
                isImporting = true
                Task { @MainActor in
                    let outcome = await LocalTrackStore.importFiles(urls)
                    library.addLocalTracks(outcome.added)
                    isImporting = false
                    if outcome.failed > 0 {
                        importMessage = outcome.added.isEmpty
                            ? "取り込めませんでした。再生できる音声ファイルを選んでください。"
                            : "\(outcome.added.count)曲を取り込みました。\(outcome.failed)曲は再生できない形式のため取り込めませんでした。"
                    }
                }
            case .failure:
                importMessage = "ファイルを開けませんでした。もう一度お試しください。"
            }
        }
        .alert("ローカルの曲", isPresented: Binding(
            get: { importMessage != nil },
            set: { if !$0 { importMessage = nil } })) {
            Button("OK", role: .cancel) { importMessage = nil }
        } message: {
            Text(importMessage ?? "")
        }
    }
}

/// Adding local tracks to one existing album:
/// import audio files straight onto the album,
/// or attach tracks that are already in the
/// local list. Attached tracks show on the
/// album page after its own tracks and play as
/// part of the album.
struct AlbumLocalTrackPickerView: View {
    var item: ReleaseItem
    var albumTitle: String
    var albumArtist: String
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var showImporter = false
    @State private var isImporting = false
    @State private var importMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showImporter = true
                    } label: {
                        HStack {
                            Label("ファイルから追加",
                                  systemImage: "arrow.up.document")
                            Spacer()
                            if isImporting {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isImporting)
                } footer: {
                    Text("選んだ音声ファイルを取り込み、このアルバムの曲として追加します。")
                }
                Section("ローカルの曲") {
                    if library.localTracks.isEmpty {
                        Text("ローカルの曲はまだありません。上のボタンから、端末内の音声ファイルを取り込めます。")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(library.localTracks) { track in
                        let attached = library.isLocalTrackAttached(
                            track, albumId: item.id,
                            albumTitle: albumTitle,
                            albumArtist: albumArtist)
                        Button {
                            if attached {
                                library.detachLocalTrack(
                                    track, albumId: item.id,
                                    albumTitle: albumTitle,
                                    albumArtist: albumArtist)
                            } else {
                                library.attachLocalTracks(
                                    [track], albumId: item.id,
                                    albumTitle: albumTitle,
                                    albumArtist: albumArtist)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                ArtworkImage(url: track.thumbnailURL) {
                                    Color.secondary.opacity(0.15)
                                }
                                .frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    if !track.shownArtist.isEmpty {
                                        Text(track.shownArtist)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                if attached {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("ローカルの曲を追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.audio, .mpeg4Audio, .mp3, .wav, .aiff],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    guard !urls.isEmpty else { return }
                    isImporting = true
                    Task { @MainActor in
                        let outcome = await LocalTrackStore.importFiles(urls)
                        library.addLocalTracksToAlbum(
                            outcome.added, albumId: item.id,
                            albumTitle: albumTitle,
                            albumArtist: albumArtist,
                            albumThumbnailURLString: item.thumbnailURLString)
                        isImporting = false
                        if outcome.failed > 0 {
                            importMessage = outcome.added.isEmpty
                                ? "取り込めませんでした。再生できる音声ファイルを選んでください。"
                                : "\(outcome.added.count)曲を追加しました。\(outcome.failed)曲は再生できない形式のため取り込めませんでした。"
                        }
                    }
                case .failure:
                    importMessage = "ファイルを開けませんでした。もう一度お試しください。"
                }
            }
            .alert("ローカルの曲", isPresented: Binding(
                get: { importMessage != nil },
                set: { if !$0 { importMessage = nil } })) {
                Button("OK", role: .cancel) { importMessage = nil }
            } message: {
                Text(importMessage ?? "")
            }
        }
    }
}

// MARK: - Search tab

private struct SearchCategory: Identifiable {
    var label: String
    var color: Color
    /// What to search when fetching this card's artwork, and
    /// the words an official playlist's title should contain.
    var query: String
    var tokens: [String]
    var id: String { label }
}

/// Genre-card artwork and its background colour,
/// cached across launches: the card colour matches
/// the genre playlist's artwork (the way a playlist
/// page takes its background from the jacket), and
/// neither the artwork nor the colour is reloaded
/// unless the playlist artwork itself changes.
private enum GenreCardCache {
    static func artworkURL(for categoryId: String) -> URL? {
        UserDefaults.standard.string(forKey: "genreCardArtwork:" + categoryId)
            .flatMap { URL(string: $0) }
    }

    static func storeArtworkURL(_ url: URL, for categoryId: String) {
        UserDefaults.standard.set(url.absoluteString, forKey: "genreCardArtwork:" + categoryId)
    }

    static func color(for artworkURL: URL) -> Color? {
        guard let rgb = UserDefaults.standard.array(forKey: "genreCardColor:" + artworkURL.absoluteString) as? [Double],
              rgb.count == 3 else { return nil }
        return Color(red: rgb[0], green: rgb[1], blue: rgb[2])
    }

    static func storeColor(_ rgb: [Double], for artworkURL: URL) {
        UserDefaults.standard.set(rgb, forKey: "genreCardColor:" + artworkURL.absoluteString)
    }

    /// The artwork's average colour, darkened only
    /// when it is so light that the white card label
    /// would wash out.
    static func averageRGB(of image: UIImage) -> [Double]? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let extent = ciImage.extent
        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: ciImage,
            kCIInputExtentKey: CIVector(cgRect: extent)
        ]), let output = filter.outputImage else { return nil }
        var bitmap = [UInt8](repeating: 0, count: 4)
        CIContext().render(output, toBitmap: &bitmap, rowBytes: 4,
                           bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                           format: .RGBA8,
                           colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        var rgb = [Double(bitmap[0]) / 255, Double(bitmap[1]) / 255, Double(bitmap[2]) / 255]
        let luminance = 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]
        if luminance > 0.55 {
            let scale = 0.55 / luminance
            rgb = rgb.map { $0 * scale }
        }
        return rgb
    }
}

struct SearchView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @ObservedObject private var searchHistory = SearchHistoryStore.shared
    @State private var query: String = ""
    @State private var results: [Track] = []
    @State private var artistResults: [ArtistRef] = []
    @State private var albumResults: [ReleaseItem] = []
    @State private var playlistResults: [ReleaseItem] = []
    /// The result-kind filter chips: 0 すべて,
    /// 1 曲, 2 アルバム, 3 アーティスト,
    /// 4 プレイリスト.
    @State private var resultFilter: Int = 0
    @State private var selectedArtist: ArtistRef?
    @State private var isSearching: Bool = false
    @State private var errorMessage: String?
    @State private var showSettings: Bool = false
    @State private var segment: Int = 0
    @State private var searchTask: Task<Void, Never>?
    @FocusState private var fieldFocused: Bool

    private let categories: [SearchCategory] = [
        SearchCategory(label: "J-Pop", color: Color(red: 0.20, green: 0.48, blue: 0.83), query: "J-Pop", tokens: ["J-Pop"]),
        SearchCategory(label: "アニメ", color: Color(red: 0.10, green: 0.16, blue: 0.42), query: "アニメソング", tokens: ["アニメ", "Anime"]),
        SearchCategory(label: "J-ヒップホップ", color: Color(red: 0.30, green: 0.55, blue: 0.85), query: "J-ヒップホップ", tokens: ["ヒップホップ", "Hip Hop"]),
        SearchCategory(label: "J-ロック", color: Color(red: 0.90, green: 0.35, blue: 0.10), query: "J-ロック", tokens: ["J-Rock", "ロック"]),
        SearchCategory(label: "K-Pop", color: Color(red: 0.72, green: 0.16, blue: 0.48), query: "K-Pop", tokens: ["K-Pop"]),
        SearchCategory(label: "ポップ", color: Color(red: 0.92, green: 0.20, blue: 0.45), query: "ポップ", tokens: ["ポップ", "Pop"]),
        SearchCategory(label: "キッズ", color: Color(red: 0.45, green: 0.30, blue: 0.65), query: "キッズ", tokens: ["キッズ", "Kids"]),
        SearchCategory(label: "ランキング", color: Color(red: 0.42, green: 0.45, blue: 0.12), query: "日本 トップソング", tokens: ["トップ", "Top", "チャート", "Hits"])
    ]

    @State private var categoryArtwork: [String: URL] = [:]
    @State private var categoryColors: [String: Color] = [:]
    @State private var seasonalPlaylists: [ReleaseItem] = []

    private let categoryColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    /// The search UI is in its active state while the field is
    /// focused or a query is present.
    private var searching: Bool { fieldFocused || !query.isEmpty }

    /// The Liquid Glass circle under the account
    /// icon: the same 36pt circle, with the bar
    /// and play glyph inside it at 20pt, 2pt larger
    /// than the account icon's own glyph. Real
    /// Liquid Glass on iOS 26, the flat circle fill
    /// on older systems.
    @ViewBuilder
    private var searchGlassCircle: some View {
        let glyph = HStack(spacing: 3) {
            Capsule()
                .frame(width: 5, height: 18)
            Image(systemName: "play.fill")
                .font(.system(size: 20, weight: .semibold))
        }
        .foregroundStyle(.primary)
        .frame(width: 36, height: 36)
        if #available(iOS 26.0, *) {
            glyph.glassEffect(.regular, in: Circle())
        } else {
            glyph
                .background(Color(.secondarySystemBackground), in: Circle())
                .overlay(Circle().stroke(Color.primary.opacity(0.08), lineWidth: 1))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !searching {
                    // The header lives in the content
                    // now: no navigation bar on this tab
                    // at all (one asked for the
                    // empty bar to go away and the title
                    // to move up). The account
                    // icon keeps its top-right spot, on the
                    // same row as the large title.
                    // Title and account icon on ONE row,
                    // like Library: the separate icon row
                    // above the title was the extra top
                    // space still visible on Search (and
                    // Home) only (the report,
                    //).
                    HStack(alignment: .top) {
                        Text("検索")
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(.primary)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 8) {
                            Button {
                                showSettings = true
                            } label: {
                                AccountIconView()
                            }
                            .buttonStyle(.plain)
                            searchGlassCircle
                        }
                    }
                }
                searchFieldRow
                if searching {
                    Picker("", selection: $segment) {
                        Text("LyricFlow").tag(0)
                        Text("ライブラリ").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                if searching, segment == 0, !query.isEmpty {
                    filterChips
                }
                content
            }
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // No navigation bar on the search tab: the
        // header (account icon + large title) is part of
        // the content above, and while searching it
        // collapses away entirely so the field sits at
        // the very top of the screen (the real app's
        // behaviour, kept from the earlier report).
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .floatingChromeInset(player: player)
        .task { await loadCategoryArtwork() }
        .task { seasonalPlaylists = await SeasonalPlaylists.fetch() }
        .onChange(of: query) { _, _ in scheduleSearch() }
        .onChange(of: segment) { _, _ in scheduleSearch() }
        .onChange(of: player.currentTrack?.videoId) { _, _ in
            // Playing a song dismisses the keyboard (it used to
            // stay up until the keyboard's own search button was
            // pressed) and files the song under recent searches
            // when it was picked from a search context.
            if fieldFocused { fieldFocused = false }
            if let track = player.currentTrack,
               results.contains(where: { $0.videoId == track.videoId })
                || libraryResults.contains(where: { $0.videoId == track.videoId })
                || searchHistory.tracks.contains(where: { $0.videoId == track.videoId }) {
                searchHistory.record(track)
            }
        }
    }

    /// Seeds the genre cards from the cache first
    /// (no flicker, no reload), then checks each
    /// genre's playlist artwork: only when it has
    /// changed is the image fetched again and its
    /// colour re-extracted for the card background.
    private func loadCategoryArtwork() async {
        for category in categories {
            if categoryArtwork[category.id] == nil,
               let cached = GenreCardCache.artworkURL(for: category.id) {
                categoryArtwork[category.id] = cached
                if let color = GenreCardCache.color(for: cached) {
                    categoryColors[category.id] = color
                }
            }
        }
        for category in categories {
            guard let url = await InnertubeClient.shared.genreArtworkURL(query: category.query, tokens: category.tokens) else { continue }
            if url == categoryArtwork[category.id], categoryColors[category.id] != nil {
                continue
            }
            categoryArtwork[category.id] = url
            GenreCardCache.storeArtworkURL(url, for: category.id)
            if let color = GenreCardCache.color(for: url) {
                withAnimation(.easeInOut(duration: 0.35)) { categoryColors[category.id] = color }
                continue
            }
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: data),
                  let rgb = GenreCardCache.averageRGB(of: image) else { continue }
            GenreCardCache.storeColor(rgb, for: url)
            withAnimation(.easeInOut(duration: 0.35)) {
                categoryColors[category.id] = Color(red: rgb[0], green: rgb[1], blue: rgb[2])
            }
        }
    }

    private var searchFieldRow: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("アーティスト、曲、歌詞、その他", text: $query)
                    .submitLabel(.search)
                    .focused($fieldFocused)
                    .onSubmit { runSearchNow() }
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(Color(.secondarySystemBackground), in: Capsule())
            if searching {
                Button {
                    closeSearch()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 36, height: 36)
                        .background(Color(.secondarySystemBackground), in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !searching {
            categorySection
        } else if segment == 1 {
            libraryContent
        } else if query.isEmpty {
            recentSection
        } else if let errorMessage = errorMessage, results.isEmpty, artistResults.isEmpty, albumResults.isEmpty, playlistResults.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("検索できませんでした")
                    .font(.headline)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("リトライ") { runSearchNow() }
                LoginHintView()
            }
        } else if !results.isEmpty || !artistResults.isEmpty || !albumResults.isEmpty || !playlistResults.isEmpty {
            topResultsSection
        } else if isSearching {
            HStack {
                ProgressView()
                Text("検索中...")
                    .foregroundStyle(.secondary)
            }
        } else {
            Text("見つかりませんでした")
                .foregroundStyle(.secondary)
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("最近検索された項目")
                    .font(.headline)
                Spacer()
                if !searchHistory.tracks.isEmpty {
                    Button("消去") {
                        searchHistory.clear()
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.accentColor)
                }
            }
            if searchHistory.tracks.isEmpty {
                Text("まだ検索履歴がありません")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                resultsList(searchHistory.tracks)
            }
        }
    }

    /// The results as a mixed top-results list, the way
    /// the real app lays them out:
    /// the best song first, then up to two albums, then
    /// ONE artist — not a block of artists filling the
    /// top of the screen so no song can be reached (the
    /// report). The remaining songs follow under
    /// a 曲 header.
    private var topSong: Track? {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return results.first(where: { $0.title.lowercased() == q }) ?? results.first
    }

    /// The kind filter chips above the results
    /// (the rebuild, 2026-12-25: 検索が使い物に
    /// ならない). すべて mixes the kinds like the
    /// real app; each other chip shows only that
    /// kind, in full -- before, albums stopped at
    /// two and artists at one, with no way to see
    /// the rest, and playlists never appeared.
    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(["すべて", "曲", "アルバム", "アーティスト", "プレイリスト"].enumerated()),
                        id: \.offset) { index, label in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { resultFilter = index }
                    } label: {
                        Text(label)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(resultFilter == index ? Color.white : Color.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule().fill(resultFilter == index
                                               ? Color.accentColor
                                               : Color(.secondarySystemBackground))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var topResultsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch resultFilter {
            case 1:
                if results.isEmpty { emptyKindText("曲") }
                else { resultsList(results) }
            case 2:
                if albumResults.isEmpty { emptyKindText("アルバム") }
                else { releaseList(albumResults, playlist: false) }
            case 3:
                if artistResults.isEmpty { emptyKindText("アーティスト") }
                else { artistList(artistResults) }
            case 4:
                if playlistResults.isEmpty { emptyKindText("プレイリスト") }
                else { releaseList(playlistResults, playlist: true) }
            default:
                allResultsSection
            }
        }
    }

    private func emptyKindText(_ kind: String) -> some View {
        Text(isSearching ? "検索中..." : "\(kind)が見つかりませんでした")
            .foregroundStyle(.secondary)
    }

    /// すべて: the best song first, then two albums,
    /// one artist and two playlists, then the rest
    /// of each kind under its own header.
    private var allResultsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(spacing: 0) {
                if let top = topSong {
                    SongRow(track: top, queue: results, isSearchResult: true)
                        .padding(.vertical, 5)
                    Divider()
                        .padding(.leading, 64)
                }
                ForEach(Array(albumResults.prefix(2))) { album in
                    albumResultRow(album)
                    Divider()
                        .padding(.leading, 64)
                }
                if let artist = artistResults.first {
                    artistRow(artist)
                    Divider()
                        .padding(.leading, 64)
                }
                ForEach(Array(playlistResults.prefix(2))) { playlist in
                    playlistResultRow(playlist)
                    Divider()
                        .padding(.leading, 64)
                }
            }
            let rest = results.filter { $0.id != topSong?.id }
            if !rest.isEmpty {
                kindSection("曲") { resultsList(rest) }
            }
            if albumResults.count > 2 {
                kindSection("アルバム") {
                    releaseList(Array(albumResults.dropFirst(2)), playlist: false)
                }
            }
            if artistResults.count > 1 {
                kindSection("アーティスト") {
                    artistList(Array(artistResults.dropFirst()))
                }
            }
            if playlistResults.count > 2 {
                kindSection("プレイリスト") {
                    releaseList(Array(playlistResults.dropFirst(2)), playlist: true)
                }
            }
        }
    }

    private func kindSection<Content: View>(_ title: String,
                                            @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            content()
        }
    }

    private func releaseList(_ items: [ReleaseItem], playlist: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                if playlist {
                    playlistResultRow(item)
                } else {
                    albumResultRow(item)
                }
                Divider()
                    .padding(.leading, 64)
            }
        }
    }

    private func artistList(_ artists: [ArtistRef]) -> some View {
        VStack(spacing: 0) {
            ForEach(artists) { artist in
                artistRow(artist)
                Divider()
                    .padding(.leading, 64)
            }
        }
    }

    /// One playlist in the results: square artwork,
    /// title, the byline, and a chevron -- tapping
    /// it opens the playlist page.
    private func playlistResultRow(_ playlist: ReleaseItem) -> some View {
        NavigationLink {
            PlaylistPageView(item: playlist)
        } label: {
            HStack(spacing: 12) {
                Group {
                    if let url = playlist.thumbnailURL {
                        ArtworkImage(url: url) {
                                Color.secondary.opacity(0.15)
                        }
                    } else {
                        Color.secondary.opacity(0.15)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(playlist.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(playlist.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// One album in the top results: square artwork,
    /// title, the アルバム byline, and a chevron —
    /// tapping it opens the album page.
    private func albumResultRow(_ album: ReleaseItem) -> some View {
        NavigationLink {
            AlbumPageView(item: album, showsDoneButton: false)
        } label: {
            HStack(spacing: 12) {
                Group {
                    if let url = album.thumbnailURL {
                        ArtworkImage(url: url) {
                                Color.secondary.opacity(0.15)
                        }
                    } else {
                        Color.secondary.opacity(0.15)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(album.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(album.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// One artist row: circular artwork, name, an
    /// アーティスト caption, and a chevron — tapping it
    /// opens the artist page.
    private func artistRow(_ artist: ArtistRef) -> some View {
        ArtistRowView(artist: artist)
    }

    private var libraryResults: [Track] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        var seen = Set<String>()
        var all: [Track] = []
        for track in library.favorites + library.history where seen.insert(track.videoId).inserted {
            all.append(track)
        }
        if q.isEmpty { return all }
        return all.filter {
            $0.title.lowercased().contains(q)
                || $0.artist.lowercased().contains(q)
                || $0.album.lowercased().contains(q)
        }
    }

    private var libraryContent: some View {
        Group {
            if libraryResults.isEmpty {
                Text(query.isEmpty ? "ライブラリに曲がありません" : "ライブラリに見つかりませんでした")
                    .foregroundStyle(.secondary)
            } else {
                resultsList(libraryResults)
            }
        }
    }

    private func resultsList(_ tracks: [Track]) -> some View {
        VStack(spacing: 0) {
            ForEach(tracks) { track in
                SongRow(track: track, queue: tracks, isSearchResult: true)
                    .padding(.vertical, 5)
                Divider()
                    .padding(.leading, 64)
            }
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ジャンル")
                .font(.title3.weight(.bold))
            LazyVGrid(columns: categoryColumns, spacing: 12) {
                // One seasonal card among the genre
                // cards (クリスマス now, then the
                // season as it turns), in the same
                // shape: season colour, name top
                // left, the top seasonal playlist's
                // cover tilted at the bottom right.
                NavigationLink {
                    SeasonalPlaylistsPageView(playlists: seasonalPlaylists)
                } label: {
                    ZStack(alignment: .topLeading) {
                        SeasonalPlaylists.current().color
                        if let url = seasonalPlaylists.first?.thumbnailURL {
                            ArtworkImage(url: url) {
                                    Color.clear
                            }
                            .frame(width: 92, height: 92)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .shadow(color: .black.opacity(0.3), radius: 6, x: 0, y: 3)
                            .rotationEffect(.degrees(18))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .offset(x: 16, y: 16)
                        }
                        Text(SeasonalPlaylists.current().label)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(12)
                    }
                    .frame(height: 114)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                ForEach(categories) { category in
                    NavigationLink {
                        GenrePageView(category: category)
                    } label: {
                        // The genre grid from the reference:
                        // a colour card, the name at the top
                        // left, and the genre's cover art
                        // tilted at the bottom right, cropped
                        // by the card's edge.
                        ZStack(alignment: .topLeading) {
                            categoryColors[category.id] ?? category.color
                            if let url = categoryArtwork[category.id] {
                                ArtworkImage(url: url) {
                                        Color.clear
                                }
                                .frame(width: 92, height: 92)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .shadow(color: .black.opacity(0.3), radius: 6, x: 0, y: 3)
                                .rotationEffect(.degrees(18))
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                .offset(x: 16, y: 16)
                            }
                            Text(category.label)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(12)
                        }
                        .frame(height: 114)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// Live results while typing: every keystroke (IME
    /// composition included) schedules a search after a short
    /// debounce, without waiting for the search button.
    private func scheduleSearch() {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard segment == 0, !trimmed.isEmpty else {
            if trimmed.isEmpty {
                results = []
                artistResults = []
                albumResults = []
                playlistResults = []
                errorMessage = nil
                isSearching = false
            }
            return
        }
        isSearching = true
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 350_000_000)
            if Task.isCancelled { return }
            await performSearch(trimmed)
        }
    }

    private func runSearchNow() {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard segment == 0, !trimmed.isEmpty else { return }
        isSearching = true
        searchTask = Task {
            await performSearch(trimmed)
        }
    }

    private func performSearch(_ trimmed: String) async {
        do {
            async let songsFetch = InnertubeClient.shared.searchSongs(query: trimmed)
            async let artistsFetch = InnertubeClient.shared.searchArtists(query: trimmed)
            async let albumsFetch = InnertubeClient.shared.searchAlbums(query: trimmed)
            async let playlistsFetch = InnertubeClient.shared.searchPlaylists(query: trimmed)
            let found = try await songsFetch
            let artists = (try? await artistsFetch) ?? []
            let albums = (try? await albumsFetch) ?? []
            let playlists = (try? await playlistsFetch) ?? []
            if Task.isCancelled { return }
            results = found.sorted { library.isFavorite($0) && !library.isFavorite($1) }
            artistResults = artists
            albumResults = albums
            playlistResults = playlists
            errorMessage = nil
            // Some catalog tracks never surface in song
            // search at all; dig them out of album
            // tracklists and put them up front once
            // found.
            let dug = await InnertubeClient.shared.digAlbumTracks(
                query: trimmed, existing: found)
            if Task.isCancelled { return }
            if !dug.isEmpty {
                results = (dug + found).sorted { library.isFavorite($0) && !library.isFavorite($1) }
            }
        } catch {
            if Task.isCancelled { return }
            errorMessage = error.localizedDescription
        }
        isSearching = false
    }

    private func closeSearch() {
        searchTask?.cancel()
        query = ""
        results = []
        artistResults = []
        albumResults = []
        playlistResults = []
        resultFilter = 0
        errorMessage = nil
        isSearching = false
        fieldFocused = false
    }
}

/// The height at which an mzstatic image URL (whose
/// path carries its pixel size, e.g. /1200x1200bb.jpg)
/// displays at the given width with its aspect ratio
/// intact — nothing cropped off the top or bottom,
/// the way Apple Music shows the artist photo (the
/// instruction). Nil when the URL
/// carries no size.
private func mzstaticAspectHeight(of url: URL?, width: CGFloat) -> CGFloat? {
    guard let last = url?.lastPathComponent else { return nil }
    let parts = last.split(separator: "x")
    guard parts.count == 2,
          let w = Double(parts[0]), w > 0,
          let h = Double(parts[1].prefix(while: { $0.isNumber })), h > 0
    else { return nil }
    return width * CGFloat(h / w)
}

// MARK: - Artist and album pages (opened from the player)

struct ArtistPageView: View {
    var ref: ArtistRef
    var showsDoneButton: Bool = false
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @AppStorage("motionArtwork") private var motionMode = "wifi"
    @State private var page: ArtistPageData?
    @State private var failed = false
    /// The artist's Apple Music extras (custom name
    /// logo, biography, genre), fetched by name.
    @State private var amInfo: AppleMusicArtistInfo.Info?
    /// Whether the Apple Music lookup has finished.
    /// Until it has, the hero shows no photo at all:
    /// showing the YouTube thumbnail first and then
    /// swapping in the Apple Music photo flashed a
    /// different artist photo on first open (the
    /// report).
    @State private var amInfoResolved = false
    @State private var showAbout = false
    /// The artist logo with its transparent margins
    /// trimmed off (see loadTrimmedLogo).
    @State private var logoImage: UIImage?
    /// The custom logo's average colour and the glyph
    /// colour that reads on it: when the artist has a
    /// custom logo, the play / info / favourite buttons
    /// take the logo's colour (the request,
    ///). Nil while there is no logo.
    @State private var logoAccent: Color?
    @State private var logoAccentGlyph: Color = .black
    /// The page's background tint, taken from the banner
    /// artwork once it loads (the reference tints the whole
    /// page to match the artist photo).
    @State private var tint: UIColor = UIColor(white: 0.13, alpha: 1)
    /// Whether the hero photo itself reads light
    /// (a white-background artist photo): the top
    /// buttons then stay black, since white glyphs
    /// would wash out on it. On any darker photo
    /// they are white.
    @State private var heroIsLight = false
    @State private var latestTrackCount: Int?
    /// The hero photo: Apple Music's official artist
    /// photo when it could be fetched (the
    /// request), the YouTube Music banner otherwise.
    private var heroURL: URL? {
        guard amInfoResolved else { return nil }
        return amInfo?.imageURL ?? page?.bannerURL ?? ref.thumbnailURL
    }

    /// The same rigid tock the player's favourite
    /// button gives.
    private func favoriteTock() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
    }

    private var tintColor: Color { Color(tint) }
    private var accentColor: Color { Color(tint.vibrantized()) }
    /// The top buttons' glyph colour: white unless
    /// the hero photo behind them is light or pale
    /// enough that white would be hard to read.
    private var topChromeColor: Color { heroIsLight ? .black : .white }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // The hero photo travels with the
                    // page for the first stretch of the
                    // scroll, then pins in place while
                    // the content keeps moving over it,
                    // blurring and fading out as it goes
                    // (the request). The name / play
                    // block and everything below stay in
                    // the scroll flow as before; only
                    // the photo layer is pinned (see
                    // hero(width:)).
                    ZStack(alignment: .bottom) {
                        hero(width: geo.size.width)
                        if let page {
                            nameAndPlay(page)
                                // The play row hangs 74 pt
                                // below the hero: the old
                                // 18, plus the requested
                                // 22 down, a further
                                // 30 down, and 4 more for
                                // the block below the logo
                                // (the request). The logo
                                // sits 16 pt above the play
                                // row (see nameAndPlay);
                                // the extra 4 in that gap
                                // cancels this extra hang
                                // for the logo itself, so
                                // the logo stays put while
                                // everything below it sits
                                // 4 pt lower.
                                .padding(.bottom, -74)
                        }
                    }
                    VStack(alignment: .leading, spacing: 26) {
                        if let page {
                            if let latest = page.latestRelease {
                                VStack(alignment: .leading, spacing: 10) {
                                    latestReleaseCard(latest)
                                }
                            }
                            if !page.songs.isEmpty {
                                topSongsSection(page.songs, artist: page.name)
                            }
                            if !page.albums.isEmpty {
                                releaseCarousel(title: "アルバム", items: page.albums)
                            }
                            if !page.singles.isEmpty {
                                releaseCarousel(title: "シングルと EP", items: page.singles)
                            }
                        } else if failed {
                            Text("読み込めませんでした")
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            HStack {
                                Spacer()
                                ProgressView()
                                Spacer()
                            }
                            .padding(.top, 30)
                        }
                    }
                    .padding(.horizontal, 20)
                    // Pinned-card gap: the play row hangs
                    // 74 pt below the hero, so 95.3 here
                    // leaves ~21 pt (two thirds of the
                    // old 32) between button and card.
                    // Both values carry the same +56 as
                    // the play row (22 + a further 30
                    // + 4), so everything below the logo
                    // moved down together.
                    .padding(.top, page?.latestRelease != nil ? 95.3 : 106)
                    .padding(.bottom, 24)
                    .frame(width: geo.size.width, alignment: .leading)
                }
                .frame(width: geo.size.width, alignment: .leading)
            }
            .ignoresSafeArea(edges: .top)
            .modifier(ScrollEdgeHiddenModifier())
        }
        .background(tintColor.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(heroIsLight ? .light : .dark, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .tint(topChromeColor)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                        .foregroundStyle(topChromeColor)
                }
            }
            // The reference's top-right cluster: share
            // and a menu.
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let channelURL = URL(string: "https://music.youtube.com/channel/\(ref.id)") {
                    ShareLink(item: channelURL) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(topChromeColor)
                    }
                }
                Menu {
                    Button {
                        if let first = page?.songs.first {
                            player.select(first, library: library, queue: Array(page?.songs.shuffled() ?? []))
                        }
                    } label: {
                        Label("シャッフル再生", systemImage: "shuffle")
                    }
                    Button {
                        favoriteTock()
                        library.toggleFavoriteArtist(ref)
                    } label: {
                        Label(library.isFavoriteArtist(id: ref.id) ? "お気に入りから削除" : "お気に入りに追加",
                              systemImage: library.isFavoriteArtist(id: ref.id) ? "star.slash" : "star")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(topChromeColor)
                }
            }
        }
        .sheet(isPresented: $showAbout) {
            if let page {
                ArtistAboutView(name: page.name, bannerURL: heroURL, info: amInfo, tint: tintColor)
            }
        }
        .task {
            amInfo = await AppleMusicArtistInfo.fetch(artistName: ref.name)
            if let hex = amInfo?.backgroundHex, let rgb = UInt32(hex, radix: 16) {
                let red = CGFloat((rgb >> 16) & 255) / 255
                let green = CGFloat((rgb >> 8) & 255) / 255
                let blue = CGFloat(rgb & 255) / 255
                // Keep the page's white labels readable on bright photos.
                let luminance = 0.299 * red + 0.587 * green + 0.114 * blue
                let scale = min(1, 0.40 / max(luminance, 0.01))
                tint = UIColor(red: red * scale, green: green * scale, blue: blue * scale, alpha: 1)
            }
            amInfoResolved = true
            if let logoURL = amInfo?.logoURL {
                logoImage = await Self.loadTrimmedLogo(logoURL)
                if let logoImage, let accent = Self.averageColor(of: logoImage) {
                    logoAccent = accent.color
                    logoAccentGlyph = accent.isLight ? Color.black.opacity(0.85) : Color.white
                }
            }
            do {
                let data = try await InnertubeClient.shared.fetchArtistPage(ref)
                page = data
                if let url = amInfo?.imageURL ?? data.bannerURL ?? ref.thumbnailURL {
                    await loadHeroLightness(from: Self.smallVariant(of: url))
                }
                if let latest = data.latestRelease {
                    latestTrackCount = (try? await InnertubeClient.shared.fetchAlbumPage(latest))?.tracks.count
                }
                if amInfo?.backgroundHex == nil,
                   let url = amInfo?.imageURL ?? data.bannerURL ?? ref.thumbnailURL {
                    await loadTint(from: Self.smallVariant(of: url))
                }
            } catch {
                failed = true
            }
        }
    }

    /// A small variant of an artwork URL for the
    /// average-colour read: mzstatic URLs carry their
    /// size in the path (.../1200x1200bb.jpg), so swap
    /// in a 120px version; anything else is used as-is.
    private static func smallVariant(of url: URL) -> URL {
        let string = url.absoluteString
        guard string.contains("mzstatic.com"),
              let range = string.range(of: #"/\d+x\d+bb\.(jpg|png)"#, options: .regularExpression)
        else { return url }
        let swapped = string.replacingCharacters(in: range, with: "/120x120bb.jpg")
        return URL(string: swapped) ?? url
    }

    /// Downloads the hero photo small and reads
    /// whether its average colour is light, for
    /// the top buttons' glyph colour. The 0.55
    /// luminance line is the same one the logo
    /// buttons use to decide a glyph reads dark.
    private func loadHeroLightness(from url: URL) async {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data),
              let average = Self.rawAverageColor(of: image) else { return }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard average.getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        heroIsLight = luminance > 0.55
    }

    /// Downloads the banner and takes its average colour
    /// (the same recipe as the player's background: richer
    /// saturation, brightness pulled down) as the page tint.
    private func loadTint(from url: URL) async {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data),
              let average = Self.averageArtworkColor(of: image) else { return }
        withAnimation(.easeInOut(duration: 0.6)) {
            tint = average
        }
    }

    /// Average colour of the whole image via CIAreaAverage,
    /// rendered to a 1x1 bitmap, then darkened the way the
    /// player background is.
    /// The artwork's plain average colour, with no
    /// darkening applied.
    static func rawAverageColor(of image: UIImage) -> UIColor? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let extent = ciImage.extent
        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: ciImage,
            kCIInputExtentKey: CIVector(cgRect: extent)
        ]), let outputImage = filter.outputImage else { return nil }
        var bitmap = [UInt8](repeating: 0, count: 4)
        let context = CIContext()
        context.render(
            outputImage,
            toBitmap: &bitmap,
            rowBytes: 4,
            bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
            format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        )
        return UIColor(
            red: CGFloat(bitmap[0]) / 255,
            green: CGFloat(bitmap[1]) / 255,
            blue: CGFloat(bitmap[2]) / 255,
            alpha: 1
        )
    }

    static func averageArtworkColor(of image: UIImage) -> UIColor? {
        guard let base = rawAverageColor(of: image) else { return nil }
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        if base.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) {
            return UIColor(
                hue: hue,
                saturation: min(1, saturation * 1.55),
                brightness: min(brightness * 0.55, 0.46),
                alpha: 1
            )
        }
        return base
    }

    /// Downloads the artist logo and trims its
    /// transparent margins: served logo files often
    /// carry wide empty padding, which shrank the
    /// visible logo inside its fixed frame (the
    /// report).
    /// The average colour of an image's opaque pixels,
    /// downscaled to 16x16 first, plus whether that
    /// colour reads as light (so a glyph on it should
    /// be dark). Used for the logo-tinted buttons.
    private static func averageColor(of image: UIImage) -> (color: Color, isLight: Bool)? {
        guard let cgImage = image.cgImage else { return nil }
        let w = 16
        let h = 16
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))
        var sumR = 0.0
        var sumG = 0.0
        var sumB = 0.0
        var count = 0.0
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let a = Double(pixels[i + 3]) / 255
            guard a > 0.5 else { continue }
            // The buffer is premultiplied; divide the
            // alpha back out for a true colour average.
            sumR += Double(pixels[i]) / 255 / a
            sumG += Double(pixels[i + 1]) / 255 / a
            sumB += Double(pixels[i + 2]) / 255 / a
            count += 1
        }
        guard count > 0 else { return nil }
        let r = min(sumR / count, 1)
        let g = min(sumG / count, 1)
        let b = min(sumB / count, 1)
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return (Color(red: r, green: g, blue: b), luminance > 0.55)
    }

    private static func loadTrimmedLogo(_ url: URL) async -> UIImage? {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data) else { return nil }
        return alphaTrimmed(image) ?? image
    }

    /// Crops an image to the bounding box of its
    /// non-transparent pixels, measured on a
    /// downscaled copy for speed. Bitmap-context rows
    /// run bottom-up, so the box is flipped back into
    /// image space before cropping.
    private static func alphaTrimmed(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        let maxDim: CGFloat = 300
        let scale = min(1, maxDim / max(image.size.width, image.size.height))
        let w = max(1, Int(image.size.width * scale))
        let h = max(1, Int(image.size.height * scale))
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(
            data: &pixels, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            for x in 0..<w where pixels[(y * w + x) * 4 + 3] > 8 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }
        let fx = CGFloat(cg.width) / CGFloat(w)
        let fy = CGFloat(cg.height) / CGFloat(h)
        let rect = CGRect(
            x: CGFloat(minX) * fx,
            y: CGFloat(h - 1 - maxY) * fy,
            width: CGFloat(maxX - minX + 1) * fx,
            height: CGFloat(maxY - minY + 1) * fy
        ).integral
        guard rect.width >= 2, rect.height >= 2,
              rect.width < CGFloat(cg.width) || rect.height < CGFloat(cg.height),
              let cropped = cg.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }

    /// The wide banner, full width at an explicit width (a
    /// maxWidth inside the scroll view let the page grow
    /// wider than the screen and cut everything off), with
    /// a gradient at its foot blending into the page tint.
    @ViewBuilder
    private func heroImage(width: CGFloat, height: CGFloat = 340) -> some View {
        Group {
            if let url = heroURL {
                ArtworkImage(url: url) {
                        Color.white.opacity(0.08)
                }
            } else {
                Color.white.opacity(0.08)
            }
        }
        .frame(width: width, height: height)
        .clipped()
    }

    /// The hero photo's display height: its own
    /// aspect ratio at full width, so the top and
    /// bottom are never cropped (Apple Music's
    /// artist photos are square masters shown whole;
    /// the fixed 286pt frame used to cut the top and
    /// bottom off — the instruction,
    ///). While the photo is still unknown
    /// the square default keeps the layout from
    /// jumping when it arrives; a fallback banner
    /// without a size in its URL keeps the old 286.
    private func heroPhotoHeight(width: CGFloat) -> CGFloat {
        return 400
    }

    private func hero(width: CGFloat) -> some View {
        // The photo goes all the way to the top edge,
        // no tint band above it.
        //
        // Scroll behaviour (the request): for the
        // first 72 pt of scrolling the photo moves
        // with the page; past that it pins where it
        // is (the offset cancels the further scroll)
        // and, over the next 260 pt, gradually blurs
        // and fades away under the content scrolling
        // over it. The fade starts part-way through
        // the blur so the photo is seen to blur
        // before it disappears, and the slight scale
        // keeps the blur's transparent edges off
        // screen. visualEffect reads the layout
        // position in the scroll view, so the offset
        // it applies does not feed back into the
        // measurement, and no scroll state is kept.
        heroPhoto(width: width)
            .frame(width: width, height: heroPhotoHeight(width: width))
            .visualEffect { content, proxy in
                // Pulling down past the top stretches
                // the photo the way Apple Music's
                // artist page does (the request, with
                // a screen recording of the original):
                // the photo's top stays pinned to the
                // top edge and it scales up in
                // proportion to the overscroll, so its
                // foot stays with the content moving
                // down and no tint gap opens above it.
                // The name / play block is in the
                // scroll flow and moves down as before.
                let pull = max(0, proxy.frame(in: .scrollView).minY)
                let scrolled = max(0, -proxy.frame(in: .scrollView).minY)
                let pinned = max(0, scrolled - 72)
                let progress = min(1, pinned / 260)
                let fade = max(0, (progress - 0.35) / 0.65)
                return content
                    .scaleEffect(
                        pull > 0
                            ? 1 + pull / heroPhotoHeight(width: width)
                            : 1 + progress * 0.08,
                        anchor: pull > 0 ? .top : .center
                    )
                    .blur(radius: progress * 24)
                    .opacity(Double(1 - fade))
                    .offset(y: pull > 0 ? -pull : pinned)
            }
            // The pinned, fading photo sits behind the
            // content scrolling over it; it must never
            // take touches meant for that content.
            .allowsHitTesting(false)
    }

    private func heroPhoto(width: CGFloat) -> some View {
        let photoHeight = heroPhotoHeight(width: width)
        return ZStack {
            if motionMode != "off", let motionURL = amInfo?.motionURL {
                MotionVideoView(url: motionURL)
                    .frame(width: width, height: photoHeight)
                    .clipped()
            } else {
                heroImage(width: width, height: photoHeight)
            }

            // Blend the portrait into progressively softer copies before adding tint.
            heroImage(width: width, height: photoHeight)
                .blur(radius: 1)
                .mask(
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.68),
                        .init(color: .black, location: 0.755)
                    ], startPoint: .top, endPoint: .bottom)
                )
            heroImage(width: width, height: photoHeight)
                .blur(radius: 3.5)
                .mask(
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.745),
                        .init(color: .black, location: 0.80)
                    ], startPoint: .top, endPoint: .bottom)
                )

            // Leave 24 points of blurred photo visible in the 400-point header.
            LinearGradient(stops: [
                .init(color: tintColor.opacity(0), location: 0.86),
                .init(color: tintColor.opacity(0.74), location: 0.92),
                .init(color: tintColor, location: 0.98)
            ], startPoint: .top, endPoint: .bottom)
        }
        .frame(width: width, height: photoHeight)
        .clipped()
    }

    /// The artist's name and the big play button, both
    /// centred — the reference's arrangement. Both are
    /// plain white / black-on-white: the name used to
    /// take the artwork's vivid colour, which on a
    /// same-hue page (a red artist photo on the red
    /// tint) was nearly invisible, and the tinted play
    /// button had the same problem (the report,
    ///: 文字とかボタンが見づらい).
    private func nameText(_ page: ArtistPageData) -> some View {
        Text(page.name)
            .font(.system(size: 30, weight: .bold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private func nameAndPlay(_ page: ArtistPageData) -> some View {
        // The logo-to-play gap is 16: two thirds
        // of the old 18 pt gap (12), plus the
        // requested 4 pt down for the block below
        // the logo. The -74 hang at the call site
        // carries the same extra 4, so the two
        // cancel for the logo itself -- it stays
        // where it was -- while the play row sits
        // 4 pt lower.
        VStack(spacing: 16) {
            // The artist's custom name logo from Apple
            // Music when the artist has one (the
            // request); the plain white name otherwise.
            if amInfo?.logoURL != nil {
                if let logoImage {
                    Image(uiImage: logoImage)
                        .resizable()
                        .scaledToFit()
                        // Slightly larger caps: wide
                        // wordmarks like LE SSERAFIM's
                        // read small at 340x56 (the
                        // report).
                        .frame(maxWidth: 320, maxHeight: 44)
                } else {
                    nameText(page)
                }
            } else {
                nameText(page)
            }
            HStack(spacing: 26) {
                // Biography button: always present so
                // the row never jumps; greyed out and
                // disabled when Apple Music has no
                // biography for the artist (the
                // request).
                Button {
                    showAbout = true
                } label: {
                    Image(systemName: "info")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle((logoAccent ?? .white).opacity(amInfo?.hasBio == true ? 1 : 0.35))
                        .frame(width: 46, height: 46)
                        .background(Color.white.opacity(amInfo?.hasBio == true ? 0.14 : 0.07), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(amInfo?.hasBio != true)
                if let first = page.songs.first {
                    Button {
                        player.select(first, library: library, queue: page.songs)
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 25, weight: .semibold))
                            .foregroundStyle(logoAccent != nil ? logoAccentGlyph : Color.black.opacity(0.85))
                            .frame(width: 72, height: 72)
                            .background(logoAccent ?? Color.white, in: Circle())
                            .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 5)
                    }
                    .buttonStyle(.plain)
                }
                // Favourite artist (persisted in the
                // library, like favourite tracks).
                Button {
                    favoriteTock()
                    library.toggleFavoriteArtist(ref)
                } label: {
                    Image(systemName: library.isFavoriteArtist(id: ref.id) ? "star.fill" : "star")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(logoAccent ?? .white)
                        .frame(width: 46, height: 46)
                        .background(Color.white.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The newest release as one translucent card —
    /// artwork, date, title, track count — like the
    /// reference; tapping it opens the album page.
    private func latestReleaseCard(_ item: ReleaseItem) -> some View {
        NavigationLink {
            AlbumPageView(item: item, showsDoneButton: false)
        } label: {
            HStack(spacing: 14) {
                artwork(item.thumbnailURL, size: 94, radius: 10)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let latestTrackCount {
                        Text("\(latestTrackCount) 曲")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
            }
            .padding(12)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func topSongsSection(_ songs: [Track], artist: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // The heading opens the full top-songs
            // list page (the request, 2026-12-25:
            // let the top songs come out as a list
            // like this, with the reference's list
            // page). The rows below stay as they
            // are.
            NavigationLink {
                TopSongsListView(songs: songs, artist: artist)
            } label: {
                HStack(spacing: 4) {
                    Text("トップソング")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            VStack(spacing: 0) {
                ForEach(songs) { track in
                    topSongRow(track, queue: songs)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    private func topSongRow(_ track: Track, queue: [Track]) -> some View {
        HStack(spacing: 12) {
            artwork(track.thumbnailURL, size: 44, radius: 6)
            VStack(alignment: .leading, spacing: 0) {
                Text(track.title)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(track.shownArtist)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            Spacer()
            Menu {
                // Same items and order as the search
                // results menu: play next, add to
                // queue, favourite, share.
                Button {
                    player.playNextAfterCurrent(track, library: library)
                } label: {
                    Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                }
                Button {
                    player.addToQueue(track, library: library)
                } label: {
                    Label("キューに追加", systemImage: "text.line.last.and.arrowtriangle.forward")
                }
                GoToAlbumMenuButton(track: track)
                Button { library.toggleFavorite(track) } label: {
                    Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加", systemImage: "star")
                }
                if !track.isLocal, let channelURL = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                    ShareLink(item: channelURL) {
                        Label("曲を共有", systemImage: "square.and.arrow.up")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 30, height: 44)
                    .contentShape(Rectangle())
            }
        }
        // Star spacing matches the search and
        // album pages: 4pt from the screen edge
        // to the star and about 4pt from the
        // star to the artwork, at the album
        // page's small 8pt size on every screen
        // (unify
        // with the other screens, the artist
        // page's is too big as well, make it
        // exactly the album page's. v17.40 had
        // raised this and search to the
        // playlist page's 17pt; that right-edge
        // star button keeps its size). This
        // page is inset 20pt, so the row
        // content shifts 4pt left (artwork at
        // 16pt) instead of an offset alone,
        // which would push the ellipsis off
        // the edge. The overlay still aligns
        // to the padded row frame at the 20pt
        // inset, not to the shifted artwork,
        // so the star needs a -16 offset to
        // span about 4...12pt; -12 left it at
        // about 8...16pt, touching the
        // artwork (the top songs star's
        // position has changed).
        .padding(.leading, -4)
        .overlay(alignment: .leading) {
            if library.isFavorite(track) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.white)
                    .offset(x: -16)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { player.select(track, library: library, queue: queue) }
    }

    /// A horizontal carousel of release cards — big square
    /// artwork, the title and the subtitle (year / kind)
    /// underneath — like the reference's album and
    /// singles rows.
    private func releaseCarousel(title: String, items: [ReleaseItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(items) { item in
                        NavigationLink {
                            AlbumPageView(item: item, showsDoneButton: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                artwork(item.thumbnailURL, size: 160, radius: 10)
                                Text(item.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Text(item.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                                    .lineLimit(1)
                            }
                            .frame(width: 160, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private func artwork(_ url: URL?, size: CGFloat, radius: CGFloat) -> some View {
        Group {
            if let url {
                ArtworkImage(url: url) {
                        Color.secondary.opacity(0.15)
                }
            } else {
                Color.secondary.opacity(0.15)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

/// The artist's top songs as a full list page:
/// the same rows as the top-songs section on
/// the artist page -- the small favourite star
/// in the left margin, 44pt artwork, the title
/// at 14pt with the artist name at 12pt
/// underneath, and an ellipsis menu at the
/// right edge -- on a light page titled
/// トップソング.
struct TopSongsListView: View {
    var songs: [Track]
    var artist: String
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    /// The shelf's five lead; the catalog's
    /// popularity-ordered songs follow once they
    /// resolve. Until then the shelf alone shows,
    /// so the page is never blank or shorter than
    /// what the artist page carried.
    @State private var expanded: [Track] = []
    @State private var loadingMore = false

    private var displayed: [Track] {
        expanded.isEmpty ? songs : expanded
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(displayed) { track in
                    row(track)
                }
                if loadingMore {
                    ProgressView()
                        .padding(.vertical, 16)
                }
            }
            .padding(.vertical, 8)
        }
        .task {
            guard expanded.isEmpty, !loadingMore else { return }
            loadingMore = true
            let name = artist.isEmpty
                ? (songs.first?.displayArtist ?? "") : artist
            let all = await InnertubeClient.shared
                .expandedTopSongs(artist: name, existing: songs)
            if all.count > songs.count { expanded = all }
            loadingMore = false
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .preferredColorScheme(.light)
        .tint(.primary)
        .navigationTitle("トップソング")
        .navigationBarTitleDisplayMode(.inline)
        .floatingChromeInset(player: player)
    }

    private func row(_ track: Track) -> some View {
        HStack(spacing: 12) {
            artwork(track.thumbnailURL)
            VStack(alignment: .leading, spacing: 0) {
                Text(track.title)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(track.shownArtist)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Menu {
                Button {
                    player.playNextAfterCurrent(track, library: library)
                } label: {
                    Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                }
                Button {
                    player.addToQueue(track, library: library)
                } label: {
                    Label("キューに追加", systemImage: "text.line.last.and.arrowtriangle.forward")
                }
                GoToAlbumMenuButton(track: track)
                Button { library.toggleFavorite(track) } label: {
                    Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加", systemImage: "star")
                }
                if !track.isLocal, let channelURL = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
                    ShareLink(item: channelURL) {
                        Label("曲を共有", systemImage: "square.and.arrow.up")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 44)
                    .contentShape(Rectangle())
            }
        }
        // The same geometry as the artist
        // page's top-song rows: artwork at
        // 16pt, the 8pt favourite star spanning
        // about 4...12pt in the left margin
        // (red on this light page), and the
        // ellipsis at the 20pt right inset.
        .padding(.leading, 16)
        .padding(.trailing, 20)
        .padding(.vertical, 6)
        .overlay(alignment: .leading) {
            if library.isFavorite(track) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.red)
                    .offset(x: -12)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { player.select(track, library: library, queue: displayed) }
    }

    private func artwork(_ url: URL?) -> some View {
        Group {
            if let url {
                ArtworkImage(url: url) {
                    Color(.secondarySystemBackground)
                }
            } else {
                Color(.secondarySystemBackground)
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

/// The full other-works list behind the album
/// page shelf heading: a light page with the
/// releases in a two-column grid, artwork over
/// the title (a single keeps its "- Single"
/// tail) over the year. Every entry is one the
/// shelf fetch already returned; tapping a card
/// opens that release's album page.
struct OtherWorksListView: View {
    struct Entry: Identifiable {
        var item: ReleaseItem
        var title: String
        var subtitle: String
        var id: String { item.id }
    }

    var title: String
    var entries: [Entry]
    @EnvironmentObject private var player: PlayerController

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 24) {
                ForEach(entries) { entry in
                    NavigationLink {
                        AlbumPageView(item: entry.item, showsDoneButton: false)
                    } label: {
                        card(entry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .preferredColorScheme(.light)
        .tint(.primary)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .floatingChromeInset(player: player)
    }

    private func card(_ entry: Entry) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Color(.secondarySystemBackground)
                .overlay {
                    if let url = entry.item.thumbnailURL {
                        ArtworkImage(url: url) {
                            Color.clear
                        }
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.bottom, 5)
            Text(entry.title)
                .font(.system(size: 16))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(entry.subtitle)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Resolves an artist by name, then shows their page.
/// Used where only the name is known (the album page's
/// artist button), so the destination works as a plain
/// NavigationLink at any stack depth — the programmatic
/// item destinations could swallow the push when two were
/// registered in one stack.
struct ArtistNamePageView: View {
    var name: String
    @State private var resolved: ArtistRef?
    @State private var failed = false

    var body: some View {
        Group {
            if let resolved {
                ArtistPageView(ref: resolved, showsDoneButton: false)
            } else if failed {
                Text("アーティストが見つかりませんでした")
                    .foregroundStyle(.secondary)
            } else {
                ProgressView()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let artist = try? await InnertubeClient.shared.searchArtist(query: name) {
                resolved = artist
            } else {
                failed = true
            }
        }
    }
}

/// The page behind a search genre card: the genre's
/// songs as a carousel of big square cards, then the
/// official playlists for the genre — the layout of the
/// reference one sent.
struct GenrePageView: View {
    fileprivate var category: SearchCategory
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var songs: [Track] = []
    @State private var playlists: [ReleaseItem] = []
    @State private var loaded = false
    /// Album artwork resolved per track (videoId ->
    /// URL string) for tracks whose own thumbnail is
    /// a YouTube video still.
    @State private var artworks: [String: String] = [:]

    /// Playlist tracks carry video thumbnails
    /// (i.ytimg.com stills from the MV), never album
    /// art — verified against the live playlist
    /// response . The standing rule is
    /// that artwork is never an MV still, so those
    /// tracks show a placeholder until their album
    /// artwork resolves.
    private static func isVideoThumbnail(_ urlString: String) -> Bool {
        urlString.contains("ytimg.com")
    }

    private func displayArtworkURL(for track: Track) -> URL? {
        if Self.isVideoThumbnail(track.thumbnailURLString) {
            return artworks[track.videoId].flatMap { URL(string: $0) }
        }
        return track.thumbnailURL
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if !songs.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("曲")
                            .font(.title3.weight(.bold))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 14) {
                                ForEach(songs) { track in
                                    Button {
                                        player.select(track, library: library, queue: songs)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            artwork(displayArtworkURL(for: track), size: 160, radius: 10)
                                            Text(track.title)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                            Text(track.shownArtist)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 160, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
                if !playlists.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("おすすめの再生リスト")
                            .font(.title3.weight(.bold))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 14) {
                                ForEach(playlists) { item in
                                    NavigationLink {
                                        PlaylistPageView(item: item)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            artwork(item.thumbnailURL, size: 160, radius: 10)
                                            Text(item.title)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                            Text(item.subtitle)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 160, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
                if !loaded {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                } else if songs.isEmpty && playlists.isEmpty {
                    Text("見つかりませんでした")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
        .navigationTitle(category.label)
        .navigationBarTitleDisplayMode(.large)
        .task {
            playlists = (try? await InnertubeClient.shared.genrePlaylists(query: category.query, tokens: category.tokens)) ?? []
            // The top 曲 section shows the genre's famous /
            // currently-trending songs (the
            // request): the tracks of the genre's top
            // official playlist, which YouTube Music
            // itself curates as the genre's current hits.
            // Plain genre search is only the fallback when
            // no official playlist (or no tracks) comes
            // back.
            if let top = playlists.first {
                let tracks = (try? await InnertubeClient.shared.fetchPlaylistTracks(top)) ?? []
                if !tracks.isEmpty {
                    songs = Array(tracks.prefix(20))
                }
            }
            if songs.isEmpty {
                songs = (try? await InnertubeClient.shared.searchSongs(query: category.query)) ?? []
            }
            loaded = true
            // Resolve album artwork for the tracks
            // whose thumbnail is a video still, in
            // parallel; each card fills in as its
            // artwork lands.
            let videoTracks = songs.filter { Self.isVideoThumbnail($0.thumbnailURLString) }
            if !videoTracks.isEmpty {
                await withTaskGroup(of: (String, String?).self) { group in
                    for track in videoTracks {
                        group.addTask {
                            (track.videoId, await InnertubeClient.shared.albumArtworkURL(for: track))
                        }
                    }
                    for await (videoId, url) in group {
                        if let url {
                            artworks[videoId] = url
                        }
                    }
                }
            }
        }
    }

    private func artwork(_ url: URL?, size: CGFloat, radius: CGFloat) -> some View {
        Group {
            if let url {
                ArtworkImage(url: url) {
                        Color.secondary.opacity(0.15)
                }
            } else {
                Color.secondary.opacity(0.15)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

/// A playlist's page: big artwork, title and byline,
/// play / shuffle, then the track list — the album
/// page's shape, for the genre page's playlists.
struct PlaylistPageView: View {
    var item: ReleaseItem
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var tracks: [Track] = []
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(spacing: 10) {
                    artwork(item.thumbnailURL, size: 200, radius: 12)
                        .shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 8)
                    Text(item.title)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                if !tracks.isEmpty {
                    HStack(spacing: 12) {
                        playButton(shuffle: false)
                        playButton(shuffle: true)
                    }
                    VStack(spacing: 0) {
                        ForEach(tracks) { track in
                            SongRow(track: track, queue: tracks)
                                .padding(.vertical, 6)
                        }
                    }
                    Text("\(tracks.count) 曲")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if failed {
                    Text("読み込めませんでした")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            }
            .padding(16)
        }
        .navigationBarTitleDisplayMode(.inline)
        .tint(.primary)
        .task {
            do {
                tracks = try await InnertubeClient.shared.fetchPlaylistTracks(item)
            } catch {
                failed = true
            }
        }
    }

    private func playButton(shuffle: Bool) -> some View {
        Button {
            let queue = shuffle ? tracks.shuffled() : tracks
            if let first = queue.first {
                player.select(first, library: library, queue: queue)
            }
        } label: {
            Label(shuffle ? "シャッフル" : "再生", systemImage: shuffle ? "shuffle" : "play.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.secondary.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func artwork(_ url: URL?, size: CGFloat, radius: CGFloat) -> some View {
        Group {
            if let url {
                ArtworkImage(url: url) {
                        Color.secondary.opacity(0.15)
                }
            } else {
                Color.secondary.opacity(0.15)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

/// One search-result artist row. The circular icon
/// uses the artist's Apple Music photo when one
/// exists — the same image the artist page's hero
/// shows — instead of the YouTube channel thumbnail,
/// which for some artists is a single's cover and
/// did not match the page (the report,
///). The channel thumbnail remains the
/// fallback while the info loads, and for artists
/// Apple Music does not carry.
private struct ArtistRowView: View {
    var artist: ArtistRef
    @State private var amImageURL: URL?

    var body: some View {
        NavigationLink {
            ArtistPageView(ref: artist)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Color.secondary.opacity(0.15)
                    ArtistThumbView(url: amImageURL ?? artist.thumbnailURL)
                        .frame(width: 52, height: 52)
                        .clipShape(Circle())
                }
                .frame(width: 52, height: 52)
                .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(artist.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text("アーティスト")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .task {
            if let url = await AppleMusicArtistInfo.fetch(artistName: artist.name)?.imageURL {
                amImageURL = Self.lowResVariant(of: url)
            }
        }
    }

    /// The hero photo at icon size: mzstatic URLs
    /// carry their pixel size in the last path
    /// segment, so the same image can be requested
    /// small instead of downloading the 1200px hero
    /// for a 52pt circle (the request,
    ///). 240px wide keeps the circle
    /// sharp at 3x, with headroom for the margin
    /// trim's crop. Non-mzstatic URLs pass through.
    private static func lowResVariant(of url: URL) -> URL {
        let string = url.absoluteString
        guard let regex = try? NSRegularExpression(pattern: #"/(\d+)x(\d+)bb\.(jpg|png)"#),
              let match = regex.firstMatch(in: string, range: NSRange(string.startIndex..., in: string)),
              let wRange = Range(match.range(at: 1), in: string),
              let hRange = Range(match.range(at: 2), in: string),
              let w = Int(string[wRange]), let h = Int(string[hRange]), w > 240
        else { return url }
        let newH = max(1, Int((240.0 * Double(h) / Double(w)).rounded()))
        let ext = string.hasSuffix(".png") ? "png" : "jpg"
        let replaced = (string as NSString).replacingCharacters(in: match.range, with: "/240x\(newH)bb.\(ext)")
        return URL(string: replaced) ?? url
    }
}

private struct AlbumActionRowTopKey: PreferenceKey {
    static var defaultValue: CGFloat = .greatestFiniteMagnitude
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// The album page scroll content's top edge in
/// the scroll view's own space: 0 at rest,
/// negative as the page scrolls up, positive
/// on a pull past the top. It drives the
/// extended / motion artwork's catch-and-pin
/// scroll behaviour, the same one the artist
/// page's hero photo has (the request,
/// 2026-12-25).
private struct AlbumScrollTopKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Artist thumbnails with their baked-in white
/// margins trimmed away. Some channel images (Mrs.
/// GREEN APPLE is the known case) are a wide photo
/// sitting off-centre in a white square canvas, so
/// the circular clip showed a cut, off-centre
/// rectangle instead of a round icon (the
/// reports). Cropping to the non-white
/// content centres the photo inside the circle.
private struct ArtistThumbView: View {
    let url: URL?
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color.secondary.opacity(0.15)
            }
        }
        .task(id: url?.absoluteString ?? "") {
            guard let url else { return }
            if let cached = ArtistThumbCache.shared.image(for: url) {
                image = cached
                return
            }
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let loaded = UIImage(data: data) else { return }
            let trimmed = Self.whiteMarginTrimmed(loaded) ?? loaded
            ArtistThumbCache.shared.store(trimmed, for: url)
            image = trimmed
        }
    }

    /// Crops the image to its non-white content when
    /// white margins take a real share of the frame.
    static func whiteMarginTrimmed(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        let w = cg.width, h = cg.height
        guard w > 8, h > 8 else { return nil }
        let sw = 90
        let sh = max(1, Int(Double(h) * 90.0 / Double(w)))
        var pixels = [UInt8](repeating: 0, count: sw * sh * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: sw, height: sh,
                                      bitsPerComponent: 8, bytesPerRow: sw * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: sw, height: sh))
            return true
        }
        guard drawn else { return nil }
        var minX = sw, minY = sh, maxX = -1, maxY = -1
        for y in 0..<sh {
            for x in 0..<sw {
                let i = (y * sw + x) * 4
                if pixels[i] < 242 || pixels[i + 1] < 242 || pixels[i + 2] < 242 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX >= 0 else { return nil }
        // Bitmap-context rows run bottom-up, so the
        // buffer's y axis is flipped against the
        // image's; convert before cropping.
        let fx = Double(w) / Double(sw)
        let fy = Double(h) / Double(sh)
        let top = Double(sh - 1 - maxY) * fy
        let bottom = Double(sh - 1 - minY) * fy
        var rect = CGRect(x: Double(minX) * fx, y: top,
                          width: Double(maxX - minX + 1) * fx,
                          height: bottom - top + fy)
        if rect.width > Double(w) * 0.92 && rect.height > Double(h) * 0.92 { return nil }
        if rect.width < 10 || rect.height < 10 { return nil }
        rect = rect.insetBy(dx: -rect.width * 0.02, dy: -rect.height * 0.02)
            .intersection(CGRect(x: 0, y: 0, width: w, height: h))
        guard rect.width >= 10, rect.height >= 10,
              let cropped = cg.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }
}

private final class ArtistThumbCache {
    static let shared = ArtistThumbCache()
    private let cache = NSCache<NSURL, UIImage>()
    func image(for url: URL) -> UIImage? { cache.object(forKey: url as NSURL) }
    func store(_ image: UIImage, for url: URL) { cache.setObject(image, forKey: url as NSURL) }
}

struct AlbumPageView: View {
    var item: ReleaseItem
    var showsDoneButton: Bool = true
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var page: AlbumPageData?
    @State private var failed = false
    /// The page background, taken from the album
    /// artwork's average colour.
    @State private var tint: UIColor = UIColor(white: 0.13, alpha: 1)
    /// Light artwork (a mostly white jacket) gets a
    /// light page with dark text: a white jacket on a
    /// grey page looked wrong (the report,
    ///).
    @State private var isLight = false
    /// The jacket, downscaled, and its colour palette
    /// for the generated page background (the same
    /// extraction the player's background uses).
    @State private var artworkImage: UIImage?
    @State private var artworkPalette: [UIColor] = []
    /// Whether this album's motion artwork video is
    /// actually on screen over the generated
    /// background.
    @State private var motionActive = false
    @State private var showFullDescription = false
    /// The footer's release date (YYYY年M月D日) and record
    /// label line, from the iTunes Search API's album
    /// entry matched to this page (the request,
    /// 2026-12-23). Empty until that match lands, and
    /// stays empty when no candidate matches safely:
    /// the footer then keeps the year alone rather
    /// than borrowing another edition's date or label.
    @State private var releaseDateText = ""
    @State private var labelText = ""
    /// The reference album page's own header data,
    /// from the matched Apple Music album page
    /// (the report, 2026-12-25: something is
    /// different -- side-by-side screenshots of
    /// the New My Normal single): the full title
    /// with its " - Single" tail, the genre, the
    /// editorial paragraph, and the audio badges.
    /// All empty/false until the matched page
    /// lands, and left that way when nothing
    /// matches safely -- never guessed.
    @State private var appleTitle = ""
    @State private var genreText = ""
    @State private var editorialText = ""
    @State private var dolbyAtmos = false
    @State private var hiResLossless = false
    @State private var lossless = false
    @State private var digitalMaster = false
    /// Total length from the matched album's track
    /// listing, used only when the page's own tracks
    /// carry no durations (the New My Normal single's
    /// row had none, so its footer read a bare
    /// "1曲" with no length).
    @State private var fallbackTotalSeconds = 0
    /// The album's most popular track, marked with
    /// a bullet when no track on the album is
    /// favourited.
    @State private var popularTrackId: String? = nil
    /// The action row's top edge in the scroll
    /// coordinate space; when it scrolls up out of
    /// view, a compact copy of the row pins to the
    /// top like the reference app (the
    /// request).
    @State private var actionRowTop: CGFloat = .greatestFiniteMagnitude
    /// The scroll content's top edge, for the
    /// artwork's catch-and-pin scroll behaviour
    /// (see AlbumScrollTopKey).
    @State private var albumScrollTop: CGFloat = 0
    /// The shelves under the footer, like the
    /// reference album page (the request,
    /// 2026-12-25): the artist's other works,
    /// recommended content and other
    /// recommendations. Each is real fetched
    /// data and a shelf that comes back empty
    /// is not shown at all.
    @State private var otherWorks: [ReleaseItem] = []
    /// Every other work the fetch returned, for
    /// the list behind the shelf heading; the
    /// shelf itself keeps showing the first
    /// twenty.
    @State private var otherWorksAll: [ReleaseItem] = []
    @State private var recommendedContent: [ReleaseItem] = []
    @State private var otherRecommendations: [ReleaseItem] = []
    @State private var showAlbumLocalTrackPicker = false

    private var tintColor: Color { Color(tint) }

    private var deepTintColor: Color {
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if tint.getHue(&h, saturation: &sat, brightness: &b, alpha: &a) {
            return Color(UIColor(hue: h, saturation: sat, brightness: isLight ? b * 0.93 : b * 0.55, alpha: 1))
        }
        return tintColor
    }

    /// The single flat colour behind an album with
    /// no motion or tall artwork. The tint itself
    /// is the jacket average already pulled down
    /// to at most 0.46 brightness, and the page
    /// then deepened further into deepTint, so a
    /// bright green jacket (POPS) sat on a very
    /// dark green page (the report, 2026-12-25:
    /// too dark -- make it a single colour). The
    /// flat colour lifts that tint back up and
    /// eases its saturation, staying dark enough
    /// for the white text. Light pages keep their
    /// pastel tint as the single colour.
    private var solidTintColor: Color {
        if isLight { return tintColor }
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if tint.getHue(&h, saturation: &sat, brightness: &b, alpha: &a) {
            return Color(UIColor(
                hue: h,
                saturation: min(sat, 0.82),
                brightness: min(0.55, max(b * 1.45, b + 0.08)),
                alpha: 1
            ))
        }
        return tintColor
    }

    private var primaryText: Color { isLight ? Color.black.opacity(0.88) : .white }
    /// The top buttons' glyph colour: white unless
    /// the page background is light or pale enough
    /// that white would be hard to read.
    private var topChromeColor: Color { isLight ? .black : .white }
    private var secondaryText: Color { isLight ? Color.black.opacity(0.55) : Color.white.opacity(0.6) }
    private var faintText: Color { isLight ? Color.black.opacity(0.45) : Color.white.opacity(0.5) }
    private var separatorColor: Color { isLight ? Color.black.opacity(0.12) : Color.white.opacity(0.15) }

    /// The same rigid tock the player's favourite
    /// button gives.
    private func favoriteTock() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
    }

    var body: some View {
        ZStack(alignment: .top) {
        ScrollView {
            VStack(spacing: 22) {
                header
                if let page {
                    actionRow(page)
                        .background {
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: AlbumActionRowTopKey.self,
                                    value: geo.frame(in: .named("albumScroll")).minY)
                            }
                        }
                    if !page.description.isEmpty || !editorialText.isEmpty {
                        descriptionBlock(page)
                    }
                    trackList(page)
                    footer(page)
                    bottomShelves(page)
                } else if failed {
                    Text("読み込めませんでした")
                        .foregroundStyle(secondaryText)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(isLight ? .black : .white)
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .frame(maxWidth: .infinity)
            .background {
                GeometryReader { geo in
                    Color.clear.preference(
                        key: AlbumScrollTopKey.self,
                        value: geo.frame(in: .scrollView).minY)
                }
            }
        }
        .coordinateSpace(name: "albumScroll")
        .onPreferenceChange(AlbumActionRowTopKey.self) { actionRowTop = $0 }
        .onPreferenceChange(AlbumScrollTopKey.self) { albumScrollTop = $0 }
        if let page, actionRowTop < 56 {
            pinnedActionBar(page)
                .transition(.opacity)
                .zIndex(1)
        }
        }
        .animation(.easeInOut(duration: 0.25), value: actionRowTop < 56)
        .background {
            // Apple Music's album page spreads a
            // background generated from the jacket's
            // colours over the whole screen even when
            // the album has no motion artwork (the
            // request, 2026-12-23, with a screenshot of
            // the New My Normal single). The player's
            // generated background does that here with
            // the normal-mode style and brightness
            // settings, full-bleed behind the header
            // and dissolving into the page tint lower
            // down so the track list keeps the old
            // readability. The background is fixed
            // while the page scrolls, like the tint
            // gradient it replaces; the square jacket
            // keeps its place and size on top. Until
            // the jacket loads, the tint gradient shows.
            ZStack {
                LinearGradient(colors: [tintColor, deepTintColor], startPoint: .top, endPoint: .bottom)
                // The generated background is masked
                // to the top of the page. Below the
                // bottom edge at 62% of the screen
                // height (the motion frame's bottom)
                // no jacket is used at all (do
                // not use the jacket at the bottom
                // edge), so the track list and footer
                // sit on the plain tint gradient
                // instead of blurred jacket pattern.
                // The mask fades over the last stretch
                // so the edge does not cut. The tall
                // still and motion video sit above
                // this group and the tint overlay
                // below, with their own fade inside
                // MotionArtworkView: when they lived
                // in this group, this mask (and the
                // tint overlay over them) faded the
                // tall still out well above its
                // bottom edge, so the extended jacket
                // was never shown to its bottom (the
                // report, 2026-12-24).
                ZStack {
                if artworkImage != nil || !artworkPalette.isEmpty {
                    PlayerBackgroundView(
                        clock: player.clock,
                        palette: artworkPalette,
                        dominantColor: tint,
                        fallbackImage: artworkImage,
                        trackId: item.id,
                        softened: true,
                        animationsPaused: scenePhase != .active,
                        pageBackground: true,
                        pageLight: isLight
                    )
                    .transition(.opacity)
                }
                }
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: 0.44),
                            .init(color: .clear, location: 0.62)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                // The lower page deepens into the tint
                // over the generated background's fade,
                // so below the bottom edge only the
                // plain tint gradient remains.
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .clear, location: 0.42),
                        .init(color: deepTintColor.opacity(0.35), location: 0.68),
                        .init(color: deepTintColor.opacity(0.75), location: 0.86),
                        .init(color: deepTintColor, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                // An album with no motion or tall
                // artwork sits on the single flat
                // colour instead of the generated
                // pools and the deepening gradient
                // (the report, 2026-12-25: too dark
                // -- make it a single colour). The
                // flat colour covers those layers
                // and fades out only when motion or
                // tall artwork is actually on
                // screen, so those albums keep the
                // background they had, dissolving
                // into the generated pools as
                // before.
                solidTintColor
                    .opacity(motionActive ? 0 : 1)
                    .animation(.easeInOut(duration: 0.45), value: motionActive)
                // When this album has motion artwork,
                // the video itself runs full-bleed over
                // the generated background behind the
                // header, dissolving into it (on the
                // album page too). The fetch is the
                // player's existing one -- album +
                // artist first, tall variant preferred,
                // cached, muted and looping -- aimed at
                // the album this page is showing, and it
                // only starts once the page data has
                // the album's real title and artist.
                // Albums without motion but with tall
                // still artwork show that extended
                // jacket here instead, visible to its
                // bottom edge at the frame's bottom;
                // albums with neither keep the
                // generated background alone. The
                // square jacket, title and buttons
                // stay exactly where they are on top.
                if let page {
                    GeometryReader { geo in
                        // The artwork catches and pins
                        // the way the artist page's
                        // hero photo does: for the
                        // first 72 pt of scrolling it
                        // moves up with the page, past
                        // that it stays where it caught
                        // while the content scrolls
                        // over it, and over the next
                        // 260 pt it blurs to a radius
                        // of 24 and fades away, on the
                        // same progress as the hero.
                        // Pulling down
                        // past the top stretches it
                        // from its top edge, its foot
                        // following the content. The
                        // artwork lives in the fixed
                        // background, so the measured
                        // scroll top stands in for the
                        // artist hero's visualEffect;
                        // the mirror band, the fade's
                        // starting place inside the
                        // artwork and its bottom edge
                        // are untouched.
                        let pull = max(0, albumScrollTop)
                        let scrolled = max(0, -albumScrollTop)
                        let pinned = max(0, scrolled - 72)
                        let progress = min(1, pinned / 260)
                        let fade = max(0, (progress - 0.35) / 0.65)
                        MotionArtworkView(
                            title: page.tracks.first?.title ?? page.title,
                            artist: page.artist,
                            album: page.title,
                            allowsTallStill: true,
                            motionFadeStart: 0.68
                        ) { active in
                            motionActive = active
                        }
                        .frame(width: geo.size.width, height: geo.size.height * 0.62)
                        .clipped()
                        .scaleEffect(
                            pull > 0
                                ? 1 + pull / (geo.size.height * 0.62)
                                : 1 + progress * 0.08,
                            anchor: pull > 0 ? .top : .center
                        )
                        .blur(radius: progress * 24)
                        .opacity(motionActive ? Double(1 - fade) : 0)
                        .animation(.easeInOut(duration: 0.45), value: motionActive)
                        .offset(y: pull > 0 ? 0 : -min(scrolled, 72))
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                    }
                    .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showAlbumLocalTrackPicker) {
            AlbumLocalTrackPickerView(
                item: item,
                albumTitle: page?.title ?? item.title,
                albumArtist: page?.artist ?? "")
        }
        .preferredColorScheme(isLight ? .light : .dark)
        .tint(topChromeColor)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(isLight ? .light : .dark, for: .navigationBar, .tabBar)
        .toolbar {
            // The top buttons -- back chevron, share
            // and ellipsis -- are white on a dark or
            // rich page background, and black only
            // when the page is light or pale enough
            // that white glyphs would wash out. The
            // toolbar colour scheme carries the same
            // choice to the system back chevron and
            // to the tab bar's unselected icons.
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                        .foregroundStyle(topChromeColor)
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(topChromeColor)
                }
                Menu {
                    if let page, !page.tracks.isEmpty {
                        Button {
                            let shuffled = playableTracks(page).shuffled()
                            if let first = shuffled.first {
                                player.select(first, library: library, queue: shuffled)
                            }
                        } label: {
                            Label("シャッフル再生", systemImage: "shuffle")
                        }
                    }
                    Button {
                        showAlbumLocalTrackPicker = true
                    } label: {
                        Label("ローカルの曲を追加",
                              systemImage: "arrow.up.document")
                    }
                    Button {
                        favoriteTock()
                        library.toggleFavoriteAlbum(item)
                    } label: {
                        Label(library.isFavoriteAlbum(item) ? "ライブラリから削除" : "ライブラリに追加",
                              systemImage: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(topChromeColor)
                }
            }
        }
        .task {
            do {
                let data = try await InnertubeClient.shared.fetchAlbumPage(item)
                page = data
                Task { await loadReleaseInfo(data) }
                Task { await loadBottomShelves(data) }
                if !data.tracks.contains(where: { library.isFavorite($0) }) {
                    popularTrackId = await InnertubeClient.shared.popularTrackId(
                        among: data.tracks, albumTitle: data.title, artist: data.artist)
                }
                if let url = data.thumbnailURL {
                    await loadTint(from: url)
                }
            } catch {
                failed = true
            }
        }
    }

    /// Local tracks attached to this album, shown
    /// after the album's own tracks. A track with
    /// no artist or jacket of its own takes the
    /// album's for display and playback; the
    /// stored local track is left as it is.
    private func attachedLocalTracks(_ page: AlbumPageData) -> [Track] {
        library.localTracksForAlbum(
            albumId: item.id, albumTitle: page.title,
            albumArtist: page.artist
        ).map { track in
            var copy = track
            copy.album = page.title
            if copy.artist.trimmingCharacters(in: .whitespaces).isEmpty {
                copy.artist = page.artist
            }
            if copy.thumbnailURLString.isEmpty {
                copy.thumbnailURLString = page.thumbnailURLString.isEmpty
                    ? item.thumbnailURLString
                    : page.thumbnailURLString
            }
            return copy
        }
    }

    /// The tracks play/shuffle should queue: greyed
    /// (Premium-only) tracks are skipped while signed
    /// out so playback does not die on the first one;
    /// signed in they stay, since a Premium account
    /// can play them. Tapping a greyed row still
    /// tries, and the player explains the failure.
    /// Attached local tracks always play, after the
    /// album's own tracks.
    private func playableTracks(_ page: AlbumPageData) -> [Track] {
        let attached = attachedLocalTracks(page)
        if YouTubeAuth.shared.isLoggedIn {
            return page.tracks + attached
        }
        let playable = page.tracks.filter { !$0.unavailable }
        return (playable.isEmpty ? page.tracks : playable) + attached
    }

    private var shareText: String {
        let artist = page?.artist ?? item.subtitle
        return artist.isEmpty ? item.title : "\(item.title) — \(artist)"
    }

    /// Downloads the jacket and takes its average
    /// colour as the page tint. A bright average
    /// flips the page to the light theme; a dark one
    /// keeps the deep tinted theme.
    private func loadTint(from url: URL) async {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data),
              let raw = ArtistPageView.rawAverageColor(of: image) else { return }
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        let light = raw.getHue(&h, saturation: &sat, brightness: &b, alpha: &a) && b > 0.74
        let target: UIColor
        if light {
            var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0
            raw.getRed(&r, green: &g, blue: &bl, alpha: &a)
            target = UIColor(
                red: r + (1 - r) * 0.45,
                green: g + (1 - g) * 0.45,
                blue: bl + (1 - bl) * 0.45,
                alpha: 1
            )
        } else {
            target = ArtistPageView.averageArtworkColor(of: image) ?? tint
        }
        let backgroundImage = PlayerController.downscaled(image, to: 160)
        let palette = PlayerController.palette(of: image)
        withAnimation(.easeInOut(duration: 0.6)) {
            tint = target
            isLight = light
            artworkImage = backgroundImage
            artworkPalette = palette
        }
    }

    /// Centred header: big artwork, the title, the
    /// artist (a button — it opens the artist page),
    /// and a small meta line.
    private var header: some View {
        VStack(spacing: 0) {
            Group {
                if let url = page?.thumbnailURL ?? item.thumbnailURL {
                    ArtworkImage(url: url) {
                            Color.secondary.opacity(0.15)
                    }
                } else {
                    Color.secondary.opacity(0.15)
                }
            }
            .frame(width: 258, height: 258)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isLight ? Color.black.opacity(0.12) : Color.white.opacity(0.1), lineWidth: 1)
                    .opacity(motionActive ? 0 : 1)
            }
            .shadow(color: .black.opacity((isLight ? 0.18 : 0.3) * (motionActive ? 0 : 1)), radius: 18, x: 0, y: 9)
            // When the album's motion artwork is running
            // behind the header, the still jacket steps
            // aside and the motion itself is the jacket,
            // the way Apple Music's album page shows it
            // (the report, 2026-12-24, with a Super Shy
            // screenshot: on album pages with motion
            // artwork the ordinary jacket overlaps it).
            // The 258pt frame stays, so the title and
            // everything below keep their places and
            // nothing jumps when the video arrives;
            // while it is still fetching, or when the
            // album has none, the still jacket shows
            // over the generated background as before.
            .opacity(motionActive ? 0 : 1)
            .animation(.easeInOut(duration: 0.45), value: motionActive)
            Text(appleTitle.isEmpty ? (page?.title ?? item.title) : appleTitle)
                .padding(.top, 20)
                .font(.system(size: 24, weight: .bold))
                // The header text is white like the
                // action row below it; on a light
                // page a soft shadow keeps the white
                // letters readable over the pale
                // artwork and tint.
                .foregroundStyle(Color.white)
                .shadow(color: .black.opacity(isLight ? 0.45 : 0),
                        radius: 6, x: 0, y: 2)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            if let page {
                NavigationLink {
                    ArtistNamePageView(name: page.artist)
                } label: {
                    Text(Track.artistNameShown(page.artist))
                        .padding(.top, 7)
                        .font(.system(size: 19))
                        .foregroundStyle(Color.white)
                        .shadow(color: .black.opacity(isLight ? 0.45 : 0),
                                radius: 6, x: 0, y: 2)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                // The reference meta line: genre,
                // year, and the audio badges
                // (ロック・2022年・Dolby Atmos・
                // ハイレゾロスレス). Until the
                // matched page supplies any of
                // that, the old year-and-count
                // line stands.
                let badgeParts: [String] = {
                    var parts: [String] = []
                    if !genreText.isEmpty { parts.append(genreText) }
                    if !page.year.isEmpty { parts.append("\(page.year)年") }
                    if dolbyAtmos { parts.append("Dolby Atmos") }
                    if hiResLossless { parts.append("ハイレゾロスレス") }
                    else if lossless { parts.append("ロスレス") }
                    return parts
                }()
                let meta = (!genreText.isEmpty || dolbyAtmos || hiResLossless || lossless)
                    ? badgeParts.joined(separator: "・")
                    : [page.year, page.tracks.isEmpty && attachedLocalTracks(page).isEmpty ? "" : "\(page.tracks.count + attachedLocalTracks(page).count)曲"]
                        .filter { !$0.isEmpty }
                        .joined(separator: " ・ ")
                if !meta.isEmpty {
                    Text(meta)
                        .padding(.top, 4)
                        // Pull the action row up: the
                        // outer stack's 22pt gap below
                        // the year read too wide (the
                        // request).
                        .padding(.bottom, -10)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.8))
                        .shadow(color: .black.opacity(isLight ? 0.45 : 0),
                                radius: 6, x: 0, y: 2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// A white shape with its glyph knocked out of
    /// it: the play pill is white, and its icon and
    /// text are cut out of the white so the page
    /// behind shows through the glyphs themselves.
    /// A shadow and, on a light page, a faint edge
    /// keep the white shape visible over pale
    /// artwork.
    private func whiteKnockout<ShapeType: Shape, Content: View>(
        shape: ShapeType,
        shadowRadius: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ZStack {
            shape
                .fill(Color.white)
                .shadow(color: .black.opacity(isLight ? 0.22 : 0.25),
                        radius: shadowRadius, x: 0, y: 4)
            content()
                .foregroundStyle(Color.black)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .overlay {
            shape.stroke(Color.black.opacity(isLight ? 0.10 : 0),
                         lineWidth: 1)
        }
        .contentShape(shape)
    }

    /// A translucent pale circle with a white glyph:
    /// the shuffle and add-to-library buttons flanking
    /// the play pill. The page colour shows through
    /// the fill, so the circle reads as a lighter
    /// shade of the page itself.
    private func translucentCircle<Content: View>(
        shadowRadius: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.24))
                .shadow(color: .black.opacity(0.12),
                        radius: shadowRadius, x: 0, y: 4)
            content()
                .foregroundStyle(Color.white)
        }
        .overlay {
            Circle().stroke(Color.white.opacity(0.10),
                            lineWidth: 1)
        }
        .contentShape(Circle())
    }

    /// The reference's button row at a modest size: a
    /// translucent shuffle circle, the big white play
    /// pill with its glyphs knocked out, and a
    /// translucent add-to-library circle. Playing no
    /// longer closes the page.
    private func actionRow(_ page: AlbumPageData) -> some View {
        HStack(spacing: 16) {
            Button {
                let shuffled = playableTracks(page).shuffled()
                if let first = shuffled.first {
                    player.select(first, library: library, queue: shuffled)
                }
            } label: {
                translucentCircle(shadowRadius: 8) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 19, weight: .semibold))
                }
                .frame(width: 48, height: 48)
            }
            .buttonStyle(.plain)
            Button {
                let queue = playableTracks(page)
                if let first = queue.first {
                    player.select(first, library: library, queue: queue)
                }
            } label: {
                whiteKnockout(shape: Capsule(), shadowRadius: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Text("再生")
                            .font(.system(size: 18, weight: .semibold))
                    }
                }
                .frame(width: 156, height: 44)
            }
            .buttonStyle(.plain)
            Button {
                favoriteTock()
                library.toggleFavoriteAlbum(item)
            } label: {
                translucentCircle(shadowRadius: 8) {
                    Image(systemName: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                        .font(.system(size: 20, weight: .semibold))
                }
                .frame(width: 48, height: 48)
            }
            .buttonStyle(.plain)
        }
    }

    /// The compact action row that pins to the top
    /// once the real one has scrolled away, mirroring
    /// the reference app's scrolled state (the
    /// request): shuffle, play, and the
    /// library toggle over a blurred tint.
    private func pinnedActionBar(_ page: AlbumPageData) -> some View {
        HStack(spacing: 16) {
            Button {
                let shuffled = playableTracks(page).shuffled()
                if let first = shuffled.first {
                    player.select(first, library: library, queue: shuffled)
                }
            } label: {
                translucentCircle(shadowRadius: 6) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 15, weight: .semibold))
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            Button {
                let queue = playableTracks(page)
                if let first = queue.first {
                    player.select(first, library: library, queue: queue)
                }
            } label: {
                whiteKnockout(shape: Capsule(), shadowRadius: 6) {
                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text("再生")
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
                .frame(maxWidth: 200)
                .frame(height: 44)
            }
            .buttonStyle(.plain)
            Button {
                favoriteTock()
                library.toggleFavoriteAlbum(item)
            } label: {
                translucentCircle(shadowRadius: 6) {
                    Image(systemName: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                        .font(.system(size: 16, weight: .semibold))
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(tintColor.opacity(isLight ? 0.5 : 0.4))
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(separatorColor).frame(height: 0.5)
        }
    }

    /// The album's editorial description when YouTube
    /// Music carries one, three lines with an expand
    /// button like the reference.
    private func descriptionBlock(_ page: AlbumPageData) -> some View {
        // Apple Music's editorial paragraph when
        // the matched page carries one; YouTube
        // Music's own description otherwise.
        let text = editorialText.isEmpty ? page.description : editorialText
        return VStack(alignment: .leading, spacing: 6) {
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(isLight ? Color.black.opacity(0.75) : Color.white.opacity(0.78))
                .lineLimit(showFullDescription ? nil : 3)
            if text.count > 90 {
            Button(showFullDescription ? "閉じる" : "さらに表示") {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showFullDescription.toggle()
                }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primaryText)
            .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func trackList(_ page: AlbumPageData) -> some View {
        let attached = attachedLocalTracks(page)
        let anyFavorite = page.tracks.contains { library.isFavorite($0) }
            || attached.contains { library.isFavorite($0) }
        return VStack(spacing: 0) {
            if !page.tracks.isEmpty {
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
            }
            if page.tracks.isEmpty {
                Text("曲が見つかりませんでした")
                    .foregroundStyle(secondaryText)
            }
            ForEach(Array(page.tracks.enumerated()), id: \.element.id) { index, track in
                HStack(spacing: 0) {
                    // The marker (a star for a
                    // favourited track; when nothing on
                    // the album is favourited, a bullet
                    // for the album's most popular track
                    // instead) is overlaid in the left
                    // margin below, out of the row's
                    // flow: as a column of its own it
                    // pushed every number and title
                    // right and the left gap read as
                    // too wide (the report).
                    Button {
                        player.select(track, library: library,
                                      queue: track.unavailable ? [track] : playableTracks(page))
                    } label: {
                        HStack(spacing: 8) {
                            // Leading-aligned so the
                            // number's left edge sits
                            // 4pt from the favourite
                            // star's right edge: the page is
                            // inset 16pt, the 8pt star
                            // in its 10pt marker frame
                            // at -13 spans about
                            // 4...12pt, and the number
                            // starts at 16pt. Trailing
                            // alignment left a wide,
                            // digit-count-dependent gap
                            // before one-digit numbers.
                            // The frame width is
                            // unchanged, so titles stay
                            // where they were.
                            // The playing track keeps
                            // its number like every
                            // other row; its title is
                            // semibold instead.
                            Text("\(index + 1)")
                                .font(.system(size: 14))
                                .foregroundStyle(secondaryText)
                                .frame(width: 16, alignment: .leading)
                            Text(track.title)
                                .font(.system(size: 16,
                                              weight: player.currentTrack?.videoId == track.videoId
                                                  ? .semibold : .regular))
                                .foregroundStyle(primaryText)
                                .lineLimit(1)
                            Spacer()
                            if !track.durationText.isEmpty {
                                Text(track.durationText)
                                    .font(.caption)
                                    .foregroundStyle(faintText)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Menu {
                        // Same items and order as the
                        // search results menu:
                        // play next, add to queue,
                        // favourite, share.
                        Button {
                            player.playNextAfterCurrent(track, library: library)
                        } label: {
                            Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                        }
                        Button {
                            player.addToQueue(track, library: library)
                        } label: {
                            Label("キューに追加", systemImage: "text.line.last.and.arrowtriangle.forward")
                        }
                        GoToAlbumMenuButton(track: track)
                        Button {
                            library.toggleFavorite(track)
                        } label: {
                            Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加",
                                  systemImage: library.isFavorite(track) ? "star.slash" : "star")
                        }
                        ShareLink(item: "\(track.title) — \(track.shownArtist)") {
                            Label("曲を共有", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(faintText)
                            .frame(width: 30, height: 30)
                    }
                }
                .overlay(alignment: .leading) {
                    ZStack {
                        if library.isFavorite(track) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(isLight ? Color.black.opacity(0.6) : Color.white.opacity(0.75))
                        } else if !anyFavorite, track.videoId == popularTrackId {
                            Circle()
                                .fill(isLight ? Color.black.opacity(0.6) : Color.white.opacity(0.75))
                                .frame(width: 5, height: 5)
                        }
                    }
                    .frame(width: 10)
                    .offset(x: -13)
                }
                .padding(.vertical, 9)
                .opacity(track.unavailable ? 0.4 : 1)
                if index < page.tracks.count - 1 {
                    Rectangle()
                        .fill(separatorColor)
                        .frame(height: 0.5)
                        .padding(.leading, 24)
                }
            }
            if !page.tracks.isEmpty {
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
            }
            if !attached.isEmpty {
                Text("ディスク2")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(primaryText)
                    .padding(.top, 22)
                    .padding(.bottom, 6)
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
                ForEach(Array(attached.enumerated()), id: \.element.id) { index, track in
                    HStack(spacing: 0) {
                        Button {
                            player.select(track, library: library,
                                          queue: playableTracks(page))
                        } label: {
                            HStack(spacing: 8) {
                                Text(track.title)
                                    .font(.system(size: 16,
                                                  weight: player.currentTrack?.videoId == track.videoId
                                                      ? .semibold : .regular))
                                    .foregroundStyle(primaryText)
                                    .lineLimit(1)
                                Spacer()
                                if !track.durationText.isEmpty {
                                    Text(track.durationText)
                                        .font(.caption)
                                        .foregroundStyle(faintText)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Menu {
                            Button {
                                player.playNextAfterCurrent(track, library: library)
                            } label: {
                                Label("次に再生", systemImage: "text.line.first.and.arrowtriangle.forward")
                            }
                            Button {
                                player.addToQueue(track, library: library)
                            } label: {
                                Label("キューに追加", systemImage: "text.line.last.and.arrowtriangle.forward")
                            }
                            Button {
                                library.toggleFavorite(track)
                            } label: {
                                Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加",
                                      systemImage: library.isFavorite(track) ? "star.slash" : "star")
                            }
                            Button(role: .destructive) {
                                library.detachLocalTrack(
                                    track, albumId: item.id,
                                    albumTitle: page.title,
                                    albumArtist: page.artist)
                            } label: {
                                Label("このアルバムから外す", systemImage: "minus.circle")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(faintText)
                                .frame(width: 30, height: 30)
                        }
                    }
                    .overlay(alignment: .leading) {
                        if library.isFavorite(track) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(isLight ? Color.black.opacity(0.6) : Color.white.opacity(0.75))
                                .frame(width: 10)
                                .offset(x: -13)
                        }
                    }
                    .padding(.vertical, 9)
                    if index < attached.count - 1 {
                        Rectangle()
                            .fill(separatorColor)
                            .frame(height: 0.5)
                    }
                }
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The small print under the track list: the
    /// release date as YY M D, the track count with
    /// the total length, and the record label line
    /// (the request, 2026-12-23, replacing the bare
    /// year and count). The date and label come from
    /// the matched iTunes album entry; until it
    /// lands -- or when nothing matches safely --
    /// the year alone stands in for the date and the
    /// label line is left out, never guessed. The
    /// length is left out when no track carries one
    /// and the matched listing could not supply it
    /// either (a bare "0分" looked broken). The
    /// header's own year-and-count line is untouched.
    private func footer(_ page: AlbumPageData) -> some View {
        let attached = attachedLocalTracks(page)
        let ownSeconds = page.tracks.reduce(0) { $0 + $1.durationSeconds }
        let attachedSeconds = attached.reduce(0) { $0 + $1.durationSeconds }
        let totalSeconds = (ownSeconds > 0 ? ownSeconds : fallbackTotalSeconds)
            + attachedSeconds
        let durationText: String = {
            if totalSeconds >= 3600 {
                return "\(totalSeconds / 3600)時間\((totalSeconds % 3600) / 60)分"
            }
            return "\(totalSeconds / 60)分"
        }()
        let trackCount = page.tracks.count + attached.count
        let countText = totalSeconds > 0 ? "\(trackCount)曲、\(durationText)" : "\(trackCount)曲"
        let dateText = releaseDateText.isEmpty ? page.year : releaseDateText
        let lines = [dateText, countText, labelText].filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 3) {
            if digitalMaster {
                Text("Apple Digital Master")
                    .font(.system(size: 15))
                    .foregroundStyle(faintText)
                    .padding(.bottom, 10)
            }
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.caption)
                    .foregroundStyle(faintText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The shelves under the footer. Other works
    /// are this artist's own albums and singles
    /// from their artist page (the current album
    /// left out); recommended content is the
    /// official playlists a featured-playlist
    /// search for the artist returns (the
    /// Essentials / chart kind the reference
    /// shows); other recommendations are the
    /// current new releases. Anything that fails
    /// or comes back empty simply does not
    /// render -- no substitute rows.
    @ViewBuilder
    private func bottomShelves(_ page: AlbumPageData) -> some View {
        if !otherWorks.isEmpty || !recommendedContent.isEmpty || !otherRecommendations.isEmpty {
            VStack(alignment: .leading, spacing: 30) {
                if !otherWorks.isEmpty {
                    shelf(title: "\(Track.artistNameShown(page.artist))のその他の作品",
                          items: otherWorks, kind: .album, artistName: page.artist,
                          listItems: otherWorksAll.isEmpty ? otherWorks : otherWorksAll)
                }
                if !recommendedContent.isEmpty {
                    shelf(title: "おすすめコンテンツ",
                          items: recommendedContent, kind: .playlist, artistName: nil)
                }
                if !otherRecommendations.isEmpty {
                    shelf(title: "他のおすすめ",
                          items: otherRecommendations, kind: .album, artistName: nil)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    private enum ShelfKind { case album, playlist }

    private func shelf(title: String, items: [ReleaseItem],
                       kind: ShelfKind, artistName: String?,
                       listItems: [ReleaseItem]? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let artistName {
                NavigationLink {
                    if let listItems {
                        OtherWorksListView(
                            title: title,
                            entries: listItems.map { entry in
                                OtherWorksListView.Entry(
                                    item: entry,
                                    title: shelfTitle(entry),
                                    subtitle: shelfSubtitle(entry, kind: .album))
                            })
                    } else {
                        ArtistNamePageView(name: artistName)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(primaryText)
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(secondaryText)
                    }
                }
                .buttonStyle(.plain)
            } else {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(primaryText)
                    .lineLimit(1)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(items) { entry in
                        NavigationLink {
                            if kind == .album {
                                AlbumPageView(item: entry, showsDoneButton: false)
                            } else {
                                PlaylistPageView(item: entry)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Group {
                                    if let url = entry.thumbnailURL {
                                        ArtworkImage(url: url) {
                                            Color.secondary.opacity(0.15)
                                        }
                                    } else {
                                        Color.secondary.opacity(0.15)
                                    }
                                }
                                .frame(width: 146, height: 146)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .padding(.bottom, 5)
                                Text(shelfTitle(entry))
                                    .font(.system(size: 15))
                                    .foregroundStyle(primaryText)
                                    .lineLimit(1)
                                    .multilineTextAlignment(.leading)
                                Text(shelfSubtitle(entry, kind: kind))
                                    .font(.system(size: 14))
                                    .foregroundStyle(secondaryText)
                                    .lineLimit(1)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(width: 146, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, -16)
            .scrollClipDisabled()
        }
    }

    /// "ライラック - Single" the reference's way:
    /// the kind from the byline rides on the
    /// title when it is a single or EP and the
    /// title does not already carry it.
    private func shelfTitle(_ entry: ReleaseItem) -> String {
        let byline = entry.subtitle
        if (byline.contains("シングル") || byline.contains("Single")),
           !entry.title.contains("Single") {
            return "\(entry.title) - Single"
        }
        if byline.contains("EP"), !entry.title.contains("EP") {
            return "\(entry.title) - EP"
        }
        return entry.title
    }

    /// The year alone under a release ("2024年"),
    /// the byline under a playlist with the
    /// service name kept as fetched.
    private func shelfSubtitle(_ entry: ReleaseItem, kind: ShelfKind) -> String {
        if kind == .playlist { return entry.subtitle }
        var current = ""
        for character in entry.subtitle {
            if character.isNumber {
                current.append(character)
                if current.count == 4 { return "\(current)年" }
            } else {
                current = ""
            }
        }
        // No year in the byline: the artist part
        // of it, with the kind words removed.
        let cleaned = entry.subtitle
            .replacingOccurrences(of: "アルバム", with: "")
            .replacingOccurrences(of: "シングル", with: "")
            .replacingOccurrences(of: "EP", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " \u{2022}·-"))
        return cleaned
    }

    private func loadBottomShelves(_ page: AlbumPageData) async {
        // The three fetches are independent; a
        // failure in one leaves the others.
        async let worksFetch: [ReleaseItem] = {
            guard !page.artist.isEmpty,
                  let ref = try? await InnertubeClient.shared.searchArtist(query: page.artist),
                  let artistPage = try? await InnertubeClient.shared.fetchArtistPage(ref)
            else { return [] }
            let currentTitle = LyricsClient.normalizedForMatch(page.title)
            var seen = Set<String>()
            var merged: [ReleaseItem] = []
            for entry in artistPage.singles + artistPage.albums {
                guard !entry.browseId.isEmpty,
                      entry.browseId != item.browseId,
                      LyricsClient.normalizedForMatch(entry.title) != currentTitle,
                      seen.insert(entry.browseId).inserted
                else { continue }
                merged.append(entry)
            }
            func year(_ entry: ReleaseItem) -> Int {
                var current = ""
                for character in entry.subtitle {
                    if character.isNumber {
                        current.append(character)
                        if current.count == 4 { return Int(current) ?? 0 }
                    } else {
                        current = ""
                    }
                }
                return 0
            }
            // Newest first, server order kept
            // inside one year. The whole list is
            // kept for the page behind the shelf
            // heading; the shelf shows the first
            // twenty of it.
            return merged.enumerated()
                .sorted { a, b in
                    year(a.element) != year(b.element)
                        ? year(a.element) > year(b.element)
                        : a.offset < b.offset
                }
                .map(\.element)
        }()
        async let recommendedFetch: [ReleaseItem] = {
            guard !page.artist.isEmpty else { return [] }
            let playlists = (try? await InnertubeClient.shared.genrePlaylists(
                query: page.artist, tokens: [])) ?? []
            return Array(playlists.prefix(12))
        }()
        async let otherFetch: [ReleaseItem] = {
            let releases = (try? await InnertubeClient.shared.newReleases()) ?? []
            let currentTitle = LyricsClient.normalizedForMatch(page.title)
            var seen = Set<String>()
            return Array(releases.filter { entry in
                !entry.browseId.isEmpty
                    && entry.browseId != item.browseId
                    && LyricsClient.normalizedForMatch(entry.title) != currentTitle
                    && seen.insert(entry.browseId).inserted
            }.prefix(12))
        }()
        let (works, recommended, other) = await (worksFetch, recommendedFetch, otherFetch)
        withAnimation(.easeInOut(duration: 0.3)) {
            otherWorks = Array(works.prefix(20))
            otherWorksAll = works
            recommendedContent = recommended
            otherRecommendations = other
        }
    }

    /// Finds this album in the iTunes Search API --
    /// the same keyless catalogue the motion artwork
    /// and artist info already use -- for the
    /// footer's release date and label. YouTube
    /// Music's album browse carries only the year,
    /// while the iTunes album entry carries the full
    /// releaseDate and the copyright line naming the
    /// label (verified against the live response for
    /// the New My Normal single: 2022-03-18, "An EMI
    /// Records release; \u{2117} 2022 UNIVERSAL MUSIC
    /// LLC"). The match is strict so another
    /// edition's details never land here: the artist
    /// must agree, the track count must equal this
    /// page's, and the release year must equal the
    /// page's year when it has one. Japanese titles
    /// are often romanised there ("New My Normal -
    /// Single"), so a title match is only required
    /// to break a tie between several survivors; a
    /// lone survivor is accepted, an unresolved tie
    /// is not. The matched entry's track listing
    /// also supplies the total length when the
    /// page's own tracks carry no durations.
    private func loadReleaseInfo(_ page: AlbumPageData) async {
        guard !page.artist.isEmpty, !page.tracks.isEmpty,
              var components = URLComponents(string: "https://itunes.apple.com/search")
        else { return }
        components.queryItems = [
            URLQueryItem(name: "term", value: "\(page.title) \(page.artist)"),
            URLQueryItem(name: "country", value: "JP"),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "album"),
            URLQueryItem(name: "limit", value: "25")
        ]
        guard let url = components.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]]
        else { return }
        let artistNorm = LyricsClient.normalizedForMatch(page.artist)
        let titleNorm = LyricsClient.normalizedForMatch(page.title)
        func strippedTitleNorm(_ name: String) -> String {
            var value = name
            for suffix in [" - Single", " - EP", " - Album"] {
                if value.hasSuffix(suffix) { value = String(value.dropLast(suffix.count)) }
            }
            return LyricsClient.normalizedForMatch(value)
        }
        let survivors = results.filter { result in
            guard let artist = result["artistName"] as? String,
                  LyricsClient.normalizedForMatch(artist) == artistNorm,
                  let count = result["trackCount"] as? Int,
                  count == page.tracks.count,
                  let release = result["releaseDate"] as? String, release.count >= 4
            else { return false }
            return page.year.isEmpty || String(release.prefix(4)) == page.year
        }
        let matched: [String: Any]?
        if survivors.count == 1 {
            matched = survivors[0]
        } else {
            let titled = survivors.filter {
                strippedTitleNorm(($0["collectionName"] as? String) ?? "") == titleNorm
            }
            matched = titled.count == 1 ? titled[0] : nil
        }
        guard let matched,
              let release = matched["releaseDate"] as? String
        else { return }
        // "2022-03-18T07:00:00Z" -> "22 3 18", the
        // YY M D shape. The date
        // part alone is read, so the UTC time of day
        // never shifts the day.
        let parts = release.prefix(10).split(separator: "-")
        if parts.count == 3, let year = Int(parts[0]),
           let month = Int(parts[1]), let day = Int(parts[2]) {
            releaseDateText = "\(year)年\(month)月\(day)日"
        }
        if let copyright = matched["copyright"] as? String, !copyright.isEmpty {
            labelText = copyright
        }
        if let genre = matched["primaryGenreName"] as? String, !genre.isEmpty {
            genreText = genre
        }
        // The " - Single" / " - EP" tail the
        // reference title carries, from the matched
        // collection name, until the album page
        // itself supplies the full localised title
        // below. Only the tail is borrowed -- the
        // collection name may be in another
        // language (New My Normal for
        // ニュー・マイ・ノーマル).
        if let collection = matched["collectionName"] as? String {
            for suffix in [" - Single", " - EP"]
            where collection.hasSuffix(suffix) && !page.title.hasSuffix(suffix) {
                appleTitle = page.title + suffix
            }
        }
        await loadAppleHeader(matched)
        // Total length fallback from the matched
        // listing, only when the page's own tracks
        // have no durations and the listing's track
        // count agrees with the page's.
        if page.tracks.reduce(0, { $0 + $1.durationSeconds }) == 0,
           let collectionId = matched["collectionId"] as? Int,
           let lookup = URL(string: "https://itunes.apple.com/lookup?id=\(collectionId)&country=JP&entity=song"),
           let (lookupData, _) = try? await URLSession.shared.data(from: lookup),
           let lookupJSON = try? JSONSerialization.jsonObject(with: lookupData) as? [String: Any],
           let entries = lookupJSON["results"] as? [[String: Any]] {
            let millis = entries.compactMap { $0["trackTimeMillis"] as? Int }
            if millis.count == page.tracks.count {
                fallbackTotalSeconds = millis.reduce(0, +) / 1000
            }
        }
    }

    /// The matched Apple Music album page's header
    /// lockup, from its embedded JSON
    /// (serialized-server-data, the same payload
    /// the tall artwork is read from): the full
    /// localised title, the editorial paragraph,
    /// and the audio badges (Dolby Atmos,
    /// hi-res lossless, Apple Digital Master).
    /// Verified against the real New My Normal
    /// page, 2026-12-25. Anything missing simply
    /// stays unset; the page keeps what it had.
    private func loadAppleHeader(_ matched: [String: Any]) async {
        guard let address = matched["collectionViewUrl"] as? String,
              let url = URL(string: address) else { return }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
                         forHTTPHeaderField: "User-Agent")
        request.setValue("ja-JP,ja;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              data.count <= 8 * 1024 * 1024,
              let html = String(data: data, encoding: .utf8),
              let marker = html.range(of: #"id="serialized-server-data""#),
              let start = html[marker.upperBound...].firstIndex(of: ">"),
              let end = html[start...].range(of: "</script>") else { return }
        let payload = Data(html[html.index(after: start)..<end.lowerBound].utf8)
        typealias Object = [String: Any]
        guard let root = try? JSONSerialization.jsonObject(with: payload) as? Object,
              let pages = root["data"] as? [Object],
              let pageData = pages.first?["data"] as? Object,
              let sections = pageData["sections"] as? [Object],
              let header = sections.first(where: {
                  $0["itemKind"] as? String == "containerDetailHeaderLockup"
              }),
              let item = (header["items"] as? [Object])?.first else { return }
        if let title = item["title"] as? String, !title.isEmpty {
            appleTitle = title
        }
        if let descriptor = item["modalPresentationDescriptor"] as? Object,
           let paragraph = descriptor["paragraphText"] as? String,
           !paragraph.isEmpty {
            editorialText = paragraph
        }
        if let badges = item["audioBadges"] as? Object {
            dolbyAtmos = badges["dolbyAtmos"] as? Bool ?? false
            hiResLossless = badges["hiResLossless"] as? Bool ?? false
            lossless = badges["lossless"] as? Bool ?? false
            digitalMaster = badges["digitalMaster"] as? Bool ?? false
        }
    }
}


// MARK: - Artist biography sheet (from Apple Music)

/// The artist's about page, mirroring the reference's
/// (i) sheet: banner, name, genre chip and the editorial
/// biography from Apple Music. Shown only when a
/// biography exists.
struct ArtistAboutView: View {
    var name: String
    var bannerURL: URL?
    var info: AppleMusicArtistInfo.Info?
    var tint: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let bannerURL {
                            ArtworkImage(url: bannerURL) {
                                Color.white.opacity(0.08)
                            }
                            .frame(width: geo.size.width,
                                   height: mzstaticAspectHeight(of: bannerURL, width: geo.size.width) ?? 250)
                            .clipped()
                        }
                        VStack(alignment: .leading, spacing: 20) {
                            Text(name)
                                .font(.title.weight(.bold))
                                .foregroundStyle(.white)
                            if let genre = info?.genre, !genre.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("ジャンル")
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.55))
                                    Text(genre)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(Color.white.opacity(0.14), in: Capsule())
                                }
                            }
                            if let bio = info?.bio, !bio.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("情報")
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(.white)
                                    Text(bio)
                                        .font(.body)
                                        .foregroundStyle(.white.opacity(0.92))
                                        .lineSpacing(5)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        .padding(.bottom, 32)
                    }
                }
            }
            .background(tint.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .preferredColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                    }
                }
            }
        }
    }
}


private struct ScrollEdgeHiddenModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.scrollEdgeEffectHidden(true, for: .top)
        } else {
            content
        }
    }
}


struct RadioView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @ObservedObject private var youTubeAuth = YouTubeAuth.shared
    @AppStorage("radioLoginPromptDismissed") private var loginPromptDismissed = false
    @State private var sections: [(String, [ReleaseItem])] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var loadAttempt = 0
    @State private var showLoginPrompt = false
    @State private var showYouTubeLogin = false
    @State private var showSettings = false
    // Once per launch, not on every visit to the tab:
    // the personal mixes need the signed-in account,
    // but the fallback mixes still work signed out,
    // so the prompt explains rather than blocks.
    private static var loginPromptShownThisLaunch = false
    // Section title, search query. The query is the plain
    // category word, not "…ミックス": YouTube Music's
    // official mixes no longer carry ミックス in their
    // titles (EDM ワークアウト, ジャズ フォーカス,
    // J-Pop ドライブ…), and エネルギーミックス as a
    // featured-playlist search returns nothing at all.
    // Filtering the results to titles containing both the
    // category and ミックス therefore dropped every
    // single playlist and left the tab blank white.
    private let categories: [(String, String)] = [
        ("ワークアウトミックス", "ワークアウト"),
        ("エネルギーミックス", "エネルギー"),
        ("チルミックス", "チル"),
        ("ドライブミックス", "ドライブ"),
        ("フォーカスミックス", "フォーカス"),
        ("気分が上がるミックス", "気分が上がる"),
        ("リラックスミックス", "リラックス"),
        ("パーティーミックス", "パーティー")
    ]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                HStack(alignment: .center) {
                    Text("ラジオ")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        AccountIconView()
                    }
                    .buttonStyle(.plain)
                }
                if isLoading && sections.isEmpty {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("ミックスを読み込んでいます")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 24)
                } else if sections.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(loadError == nil ? "ミックスが見つかりませんでした" : "ミックスを読み込めませんでした")
                            .font(.headline)
                        if let loadError {
                            Text(loadError)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Button("もう一度読み込む") {
                            loadAttempt += 1
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.top, 24)
                }
                ForEach(sections, id: \.0) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(section.0).font(.title3.bold())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 14) {
                                ForEach(section.1, id: \.browseId) { item in
                                    Button {
                                        Task {
                                            if let tracks = try? await InnertubeClient.shared.fetchPlaylistTracks(item), let first = tracks.first {
                                                player.select(first, library: library, queue: tracks)
                                            }
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            ArtworkImage(url: item.thumbnailURL) {
                                                Color.secondary.opacity(0.2)
                                            }
                                            .frame(width: section.0 == "Your Mixes" ? 300 : 180, height: section.0 == "Your Mixes" ? 300 : 180)
                                            .clipShape(RoundedRectangle(cornerRadius: 16))
                                            Text(item.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(.primary).lineLimit(2)
                                            Text(item.subtitle).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(2)
                                        }
                                        .frame(width: section.0 == "Your Mixes" ? 300 : 180, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .refreshable {
            loadAttempt += 1
        }
        .task(id: loadAttempt) {
            await load()
        }
        .onAppear {
            guard !youTubeAuth.isLoggedIn,
                  !loginPromptDismissed,
                  !Self.loginPromptShownThisLaunch else { return }
            Self.loginPromptShownThisLaunch = true
            showLoginPrompt = true
        }
        .onChange(of: youTubeAuth.isLoggedIn) { _, isLoggedIn in
            // Signing in from the prompt (or anywhere
            // else) reloads the tab so Your Mixes
            // replace the fallback mixes right away.
            if isLoggedIn { loadAttempt += 1 }
        }
        .alert("ログインするとYour Mixesが使えます", isPresented: $showLoginPrompt) {
            Button("ログインする") {
                // Let the alert finish dismissing
                // before the login sheet presents.
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    showYouTubeLogin = true
                }
            }
            Button("今後表示しない") {
                loginPromptDismissed = true
            }
            Button("閉じる", role: .cancel) {}
        } message: {
            Text("YouTubeにログインすると、あなた向けのYour Mixes（マイ ミックス）や、エネルギー ミックスなどのカテゴリミックスがラジオタブに表示されるようになります。ログインしなくても、公式プレイリストのミックスはそのままお聴きいただけます。")
        }
        .sheet(isPresented: $showYouTubeLogin) {
            YouTubeLoginView()
        }
    }

    private func load() async {
        isLoading = true
        loadError = nil
        // The official tab's own source first: the
        // personal mixes page, Your Mixes on top
        // with the big cards, then the category
        // mixes, same artwork and bylines. It needs
        // the signed-in account (unauthenticated it
        // returns HTTP 401, measured 2026-12-21);
        // when it yields nothing, fall through to
        // the featured-playlist search below rather
        // than substituting other mixes for the
        // personal ones.
        do {
            let personal = try await InnertubeClient.shared.radioMixSections()
            if !personal.isEmpty {
                if Task.isCancelled { return }
                sections = personal
                loadError = nil
                isLoading = false
                return
            }
            AppLog.log("ラジオ: mixed_for_youが空のため検索フォールバック")
        } catch {
            // The reason the personal mixes did not
            // load stays in the in-app log instead
            // of vanishing into the fallback.
            AppLog.log("ラジオ: mixed_for_you取得失敗 \(error.localizedDescription) ログイン=\(YouTubeAuth.shared.isLoggedIn)")
        }
        // Fetch every section in parallel: six sequential
        // searches left the tab blank for as long as the
        // slowest chain took, with no loading state.
        // Index 0 is Your Mixes, then the categories in
        // order, so the sections keep their order whatever
        // finishes first.
        let queries = ["マイ ミックス"] + categories.map { $0.1 }
        var results: [Int: [ReleaseItem]] = [:]
        var firstError: String?
        await withTaskGroup(of: (Int, Result<[ReleaseItem], Error>).self) { group in
            for (index, query) in queries.enumerated() {
                group.addTask {
                    do {
                        return (index, .success(try await InnertubeClient.shared.genrePlaylists(query: query, tokens: [])))
                    } catch {
                        return (index, .failure(error))
                    }
                }
            }
            for await (index, result) in group {
                switch result {
                case .success(let items):
                    results[index] = items
                case .failure(let error):
                    if firstError == nil {
                        firstError = error.localizedDescription
                    }
                }
            }
        }
        if Task.isCancelled { return }
        var loaded: [(String, [ReleaseItem])] = []
        // Your Mixes only when the account actually gets
        // personal mixes back; never substitute other
        // people's playlists or chart playlists for them.
        let mine = (results[0] ?? []).filter {
            $0.title.contains("マイ") && $0.title.contains("ミックス")
        }
        if !mine.isEmpty { loaded.append(("Your Mixes", mine)) }
        for (offset, category) in categories.enumerated() {
            // Official YouTube Music playlists only; the
            // chart playlists (YouTube チャート) that the
            // featured search mixes in are not mixes.
            let items = (results[offset + 1] ?? []).filter {
                $0.subtitle.contains("YouTube Music")
            }
            if !items.isEmpty { loaded.append((category.0, items)) }
        }
        sections = loaded
        // An error only surfaces when nothing loaded at
        // all; a partial result is shown as-is.
        loadError = loaded.isEmpty ? firstError : nil
        isLoading = false
    }
}
