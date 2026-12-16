import SwiftUI
import UIKit
import CoreImage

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

    var body: some View {
        Group {
            if youTubeAuth.isLoggedIn, let url = youTubeAuth.avatarURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        defaultIcon
                    }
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

struct HomeView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var songs: [Track] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showSettings: Bool = false
    @State private var resolvedArtwork: [String: String] = [:]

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

                if !songs.isEmpty {
                    pickupSection
                }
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
        .floatingChromeInset(player: player)
        .task { load() }
        .refreshable { load() }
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
                Text(track.displayArtist)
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
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Color(.secondarySystemBackground)
                }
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
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Color.clear
                    }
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
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        }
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
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        }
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
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    }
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
        }
    }

    private var title: String {
        switch source {
        case .favorites: return "お気に入り"
        case .user: return userPlaylist?.name ?? "プレイリスト"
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
                    Text(source == .favorites ? "お気に入りの曲はまだありません" : "曲はまだありません。プレイヤーのメニューから追加できます")
                        .foregroundStyle(.secondary)
                }
                ForEach(tracks) { track in
                    SongRow(track: track, queue: tracks)
                }
                .onDelete { offsets in
                    switch source {
                    case .favorites:
                        library.removeFavorites(at: offsets)
                    case .user(let id):
                        library.removeFromPlaylist(at: offsets, playlistId: id)
                    }
                }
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
        case .user:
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
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 52, height: 52)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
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

struct SearchView: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @ObservedObject private var searchHistory = SearchHistoryStore.shared
    @State private var query: String = ""
    @State private var results: [Track] = []
    @State private var artistResults: [ArtistRef] = []
    @State private var albumResults: [ReleaseItem] = []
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

    private let categoryColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    /// The search UI is in its active state while the field is
    /// focused or a query is present.
    private var searching: Bool { fieldFocused || !query.isEmpty }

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
                    HStack(alignment: .center) {
                        Text("検索")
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
                }
                searchFieldRow
                if searching {
                    Picker("", selection: $segment) {
                        Text("Apple Music").tag(0)
                        Text("ライブラリ").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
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
        .task {
            for category in categories where categoryArtwork[category.id] == nil {
                if let url = await InnertubeClient.shared.genreArtworkURL(query: category.query, tokens: category.tokens) {
                    categoryArtwork[category.id] = url
                }
            }
        }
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
        } else if let errorMessage = errorMessage, results.isEmpty, artistResults.isEmpty, albumResults.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("検索できませんでした")
                    .font(.headline)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("リトライ") { runSearchNow() }
                LoginHintView()
            }
        } else if !results.isEmpty || !artistResults.isEmpty || !albumResults.isEmpty {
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

    private var topResultsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(spacing: 0) {
                if let top = topSong {
                    SongRow(track: top, queue: results)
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
            }
            let rest = results.filter { $0.id != topSong?.id }
            if !rest.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("曲")
                        .font(.headline)
                    resultsList(rest)
                }
            }
        }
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
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                            default:
                                Color.secondary.opacity(0.15)
                            }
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
                SongRow(track: track, queue: tracks)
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
                            category.color
                            if let url = categoryArtwork[category.id] {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    default:
                                        Color.clear
                                    }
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
            let found = try await songsFetch
            let artists = (try? await artistsFetch) ?? []
            let albums = (try? await albumsFetch) ?? []
            if Task.isCancelled { return }
            results = found.sorted { library.isFavorite($0) && !library.isFavorite($1) }
            artistResults = artists
            albumResults = albums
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

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // The hero sits in the scroll flow and
                    // scrolls away with the page, exactly
                    // as in the Apple Music
                    // recording: the photo leaves the
                    // screen and is gone. (v2.64 pinned it
                    // behind the content with a progressive
                    // blur — a misread of the recording;
                    // the pinned layer also sat below the
                    // safe area, pushing the photo far
                    // down the screen with a large empty
                    // band above it. The reports,
                    //.)
                    ZStack(alignment: .bottom) {
                        hero(width: geo.size.width)
                        if let page {
                            nameAndPlay(page)
                                .padding(.bottom, -56)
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
                                topSongsSection(page.songs)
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
                    .padding(.top, 88)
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
        .tint(.black)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
            // The reference's top-right cluster: share
            // and a menu.
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let channelURL = URL(string: "https://music.youtube.com/channel/\(ref.id)") {
                    ShareLink(item: channelURL) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(.black)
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
                        .foregroundStyle(.black)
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
                if let latest = data.latestRelease {
                    latestTrackCount = (try? await InnertubeClient.shared.fetchAlbumPage(latest))?.tracks.count
                }
                // The tint comes from the hero photo
                // itself, read from a small variant: the
                // search thumbnail's average came out
                // grey and muddy next to the reference,
                // whose background matches the photo
                if let url = amInfo?.imageURL ?? data.bannerURL ?? ref.thumbnailURL {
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
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Color.white.opacity(0.08)
                    }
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
        heroPhoto(width: width)
            .frame(width: width, height: heroPhotoHeight(width: width))
    }

    private func maskStops(from start: Double) -> some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: start),
                .init(color: .black.opacity(0.25), location: start + (1 - start) * 0.35),
                .init(color: .black.opacity(0.6), location: start + (1 - start) * 0.65),
                .init(color: .black, location: 1.0)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func heroPhoto(width: CGFloat) -> some View {
        let photoHeight = heroPhotoHeight(width: width)
        return ZStack(alignment: .bottom) {
            heroImage(width: width, height: photoHeight)
            // The photo's own lower part blurs out
            // into the page: a second copy of the same
            // photo, blurred and masked to the lower
            // stretch, over the sharp one and under the
            // tint gradient — the reference's treatment
            // (the request: ぼかし＋
            // グラデーション).
            // Apple Music web's own treatment (read from
            // its CSS): a backdrop blur of 30px and the
            // page tint at 95%, both masked by a radial
            // ellipse centred above the photo, so the
            // lower part dissolves in an arc.
            heroImage(width: width, height: photoHeight)
                .blur(radius: 12)
                .mask(maskStops(from: 0.45))
            heroImage(width: width, height: photoHeight)
                .blur(radius: 30)
                .mask(maskStops(from: 0.60))
            tintColor.opacity(0.95)
                .mask(maskStops(from: 0.70))
        }
        .frame(width: width, height: photoHeight)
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
        VStack(spacing: 18) {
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
                        .frame(maxWidth: 320, maxHeight: 58)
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

    private func topSongsSection(_ songs: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("トップソング")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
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
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 17))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(track.displayArtist)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            Spacer()
            Menu {
                Button { library.toggleFavorite(track) } label: {
                    Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加", systemImage: "star")
                }
                if let channelURL = URL(string: "https://music.youtube.com/watch?v=\(track.videoId)") {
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
        .overlay(alignment: .leading) {
            if library.isFavorite(track) {
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.white)
                    .offset(x: -14)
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
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Color.secondary.opacity(0.15)
                    }
                }
            } else {
                Color.secondary.opacity(0.15)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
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
                                            Text(track.displayArtist)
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
            playlists = await InnertubeClient.shared.genrePlaylists(query: category.query, tokens: category.tokens)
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
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Color.secondary.opacity(0.15)
                    }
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
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Color.secondary.opacity(0.15)
                    }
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
    @State private var showFullDescription = false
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

    private var tintColor: Color { Color(tint) }

    private var deepTintColor: Color {
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if tint.getHue(&h, saturation: &sat, brightness: &b, alpha: &a) {
            return Color(UIColor(hue: h, saturation: sat, brightness: isLight ? b * 0.93 : b * 0.55, alpha: 1))
        }
        return tintColor
    }

    private var primaryText: Color { isLight ? Color.black.opacity(0.88) : .white }
    private var secondaryText: Color { isLight ? Color.black.opacity(0.55) : Color.white.opacity(0.6) }
    private var faintText: Color { isLight ? Color.black.opacity(0.45) : Color.white.opacity(0.5) }
    private var circleFill: Color { isLight ? Color.black.opacity(0.07) : Color.white.opacity(0.14) }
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
                    if !page.description.isEmpty {
                        descriptionBlock(page)
                    }
                    trackList(page)
                    footer(page)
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
        }
        .coordinateSpace(name: "albumScroll")
        .onPreferenceChange(AlbumActionRowTopKey.self) { actionRowTop = $0 }
        if let page, actionRowTop < 56 {
            pinnedActionBar(page)
                .transition(.opacity)
                .zIndex(1)
        }
        }
        .animation(.easeInOut(duration: 0.25), value: actionRowTop < 56)
        .background {
            LinearGradient(colors: [tintColor, deepTintColor], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .preferredColorScheme(isLight ? .light : .dark)
        .tint(primaryText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(primaryText)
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
                        favoriteTock()
                        library.toggleFavoriteAlbum(item)
                    } label: {
                        Label(library.isFavoriteAlbum(item) ? "ライブラリから削除" : "ライブラリに追加",
                              systemImage: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(primaryText)
                }
            }
        }
        .task {
            do {
                let data = try await InnertubeClient.shared.fetchAlbumPage(item)
                page = data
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

    /// The tracks play/shuffle should queue: greyed
    /// (Premium-only) tracks are skipped while signed
    /// out so playback does not die on the first one;
    /// signed in they stay, since a Premium account
    /// can play them. Tapping a greyed row still
    /// tries, and the player explains the failure.
    private func playableTracks(_ page: AlbumPageData) -> [Track] {
        if YouTubeAuth.shared.isLoggedIn { return page.tracks }
        let playable = page.tracks.filter { !$0.unavailable }
        return playable.isEmpty ? page.tracks : playable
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
        withAnimation(.easeInOut(duration: 0.6)) {
            tint = target
            isLight = light
        }
    }

    /// Centred header: big artwork, the title, the
    /// artist (a button — it opens the artist page),
    /// and a small meta line.
    private var header: some View {
        VStack(spacing: 0) {
            Group {
                if let url = page?.thumbnailURL ?? item.thumbnailURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            Color.secondary.opacity(0.15)
                        }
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
            }
            .shadow(color: .black.opacity(isLight ? 0.18 : 0.3), radius: 18, x: 0, y: 9)
            Text(page?.title ?? item.title)
                .padding(.top, 20)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(primaryText)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            if let page {
                NavigationLink {
                    ArtistNamePageView(name: page.artist)
                } label: {
                    Text(page.artist)
                        .padding(.top, 7)
                        .font(.system(size: 19))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                let meta = [page.year, page.tracks.isEmpty ? "" : "\(page.tracks.count)曲"]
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
                        .foregroundStyle(secondaryText)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The reference's button row at a modest size: a
    /// translucent shuffle circle, the big play pill,
    /// and a translucent add-to-library circle.
    /// Playing no longer closes the page (the
    /// report).
    private func actionRow(_ page: AlbumPageData) -> some View {
        HStack(spacing: 16) {
            Button {
                let shuffled = playableTracks(page).shuffled()
                if let first = shuffled.first {
                    player.select(first, library: library, queue: shuffled)
                }
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(primaryText)
                    .frame(width: 48, height: 48)
                    .background(circleFill, in: Circle())
            }
            .buttonStyle(.plain)
            Button {
                let queue = playableTracks(page)
                if let first = queue.first {
                    player.select(first, library: library, queue: queue)
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text("再生")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(isLight ? .white : .black.opacity(0.85))
                .frame(width: 156, height: 44)
                .background(isLight ? Color.black.opacity(0.88) : Color.white, in: Capsule())
                .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            Button {
                favoriteTock()
                library.toggleFavoriteAlbum(item)
            } label: {
                Image(systemName: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(primaryText)
                    .frame(width: 48, height: 48)
                    .background(circleFill, in: Circle())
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
                Image(systemName: "shuffle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primaryText)
                    .frame(width: 44, height: 44)
                    .background(circleFill, in: Circle())
            }
            .buttonStyle(.plain)
            Button {
                let queue = playableTracks(page)
                if let first = queue.first {
                    player.select(first, library: library, queue: queue)
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("再生")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(isLight ? .white : .black.opacity(0.85))
                .frame(maxWidth: 200)
                .frame(height: 44)
                .background(isLight ? Color.black.opacity(0.88) : Color.white, in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                favoriteTock()
                library.toggleFavoriteAlbum(item)
            } label: {
                Image(systemName: library.isFavoriteAlbum(item) ? "checkmark" : "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(primaryText)
                    .frame(width: 44, height: 44)
                    .background(circleFill, in: Circle())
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
        VStack(alignment: .leading, spacing: 6) {
            Text(page.description)
                .font(.system(size: 14))
                .foregroundStyle(isLight ? Color.black.opacity(0.75) : Color.white.opacity(0.78))
                .lineLimit(showFullDescription ? nil : 3)
            Button(showFullDescription ? "閉じる" : "さらに表示") {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showFullDescription.toggle()
                }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primaryText)
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func trackList(_ page: AlbumPageData) -> some View {
        let anyFavorite = page.tracks.contains { library.isFavorite($0) }
        return VStack(spacing: 0) {
            if !page.tracks.isEmpty {
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
                    .padding(.leading, 4)
            }
            if page.tracks.isEmpty {
                Text("曲が見つかりませんでした")
                    .foregroundStyle(secondaryText)
            }
            ForEach(Array(page.tracks.enumerated()), id: \.element.id) { index, track in
                HStack(spacing: 4) {
                    // The far-left marker column (the
                    // reference's layout): a star for a
                    // favourited track; when nothing on
                    // the album is favourited, a bullet
                    // for the album's most popular track
                    // instead (the requests,
                    //). The whole left
                    // build-up is tighter than before —
                    // the gap read as too wide.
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
                    Button {
                        player.select(track, library: library,
                                      queue: track.unavailable ? [track] : playableTracks(page))
                    } label: {
                        HStack(spacing: 8) {
                            Text("\(index + 1)")
                                .font(.system(size: 14))
                                .foregroundStyle(secondaryText)
                                .frame(width: 16, alignment: .trailing)
                            Text(track.title)
                                .font(.system(size: 16))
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
                            library.toggleFavorite(track)
                        } label: {
                            Label(library.isFavorite(track) ? "お気に入りから削除" : "お気に入りに追加",
                                  systemImage: library.isFavorite(track) ? "star.slash" : "star")
                        }
                        ShareLink(item: "\(track.title) — \(track.artist)") {
                            Label("曲を共有", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(faintText)
                            .frame(width: 30, height: 30)
                    }
                }
                .padding(.vertical, 9)
                .opacity(track.unavailable ? 0.4 : 1)
                if index < page.tracks.count - 1 {
                    Rectangle()
                        .fill(separatorColor)
                        .frame(height: 0.5)
                        .padding(.leading, 38)
                }
            }
            if !page.tracks.isEmpty {
                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 0.5)
                    .padding(.leading, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Release year, track count and total duration,
    /// the small print under the track list. The
    /// duration is left out when no track carries
    /// one (a bare "0分" looked broken).
    private func footer(_ page: AlbumPageData) -> some View {
        let totalSeconds = page.tracks.reduce(0) { $0 + $1.durationSeconds }
        let durationText: String = {
            if totalSeconds >= 3600 {
                return "\(totalSeconds / 3600)時間\((totalSeconds % 3600) / 60)分"
            }
            return "\(totalSeconds / 60)分"
        }()
        let countText = totalSeconds > 0 ? "\(page.tracks.count)曲、\(durationText)" : "\(page.tracks.count)曲"
        let lines = [page.year, countText].filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 3) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.caption)
                    .foregroundStyle(faintText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                            AsyncImage(url: bannerURL) { phase in
                                if let image = phase.image {
                                    image
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Color.white.opacity(0.08)
                                }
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
    @State private var loading: String?
    @State private var artwork: [String: URL] = [:]
    private let sections: [(String, [(String, String, String)])] = [
        ("Your Mixes", [
            ("My Mix 01", "あなた向けのミックス", "My Music mix"),
            ("My Mix 02", "最近よく聴く曲から", "My Mix"),
            ("スーパーミックス", "お気に入りから", "スーパーミックス")
        ]),
        ("エネルギーミックス", [
            ("エネルギーミックス", "元気が出る曲", "エネルギーミックス"),
            ("ミックス 1", "アップテンポ", "アップテンポ ミックス"),
            ("ミックス 2", "盛り上がる曲", "パーティーミックス")
        ]),
        ("ワークアウトミックス", [
            ("ワークアウトミックス", "運動のお供に", "ワークアウトミックス"),
            ("ランニング", "走るペースに", "ランニング ミックス"),
            ("トレーニング", "集中して動く", "トレーニング ミックス")
        ]),
        ("チルミックス", [
            ("チルミックス", "ゆったりくつろぐ", "チルミックス"),
            ("リラックスミックス", "落ち着きたいときに", "リラックスミックス"),
            ("フォーカスミックス", "集中したいときに", "フォーカスミックス 作業用")
        ]),
        ("ドライブミックス", [
            ("ドライブミックス", "ドライブに合う曲", "ドライブミックス"),
            ("夜のドライブ", "夜道に合う曲", "夜 ドライブ ミックス")
        ])
    ]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("ラジオ").font(.largeTitle.bold()).padding(.horizontal, 16)
                ForEach(sections, id: \.0) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(section.0).font(.title3.bold()).padding(.horizontal, 16)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(section.1, id: \.0) { mix in
                                    Button {
                                        Task {
                                            loading = mix.0
                                            if let tracks = try? await InnertubeClient.shared.searchSongs(query: mix.2), let first = tracks.first {
                                                player.select(first, library: library, queue: tracks)
                                            }
                                            loading = nil
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Group {
                                                if let url = artwork[mix.0] {
                                                    AsyncImage(url: url) { phase in
                                                        if let image = phase.image { image.resizable().scaledToFill() }
                                                        else { Color.secondary.opacity(0.2) }
                                                    }
                                                } else {
                                                    Color.secondary.opacity(0.2)
                                                }
                                            }
                                            .frame(width: section.0 == "Your Mixes" ? 220 : 150, height: section.0 == "Your Mixes" ? 220 : 150)
                                            .clipShape(RoundedRectangle(cornerRadius: 16))
                                            Text(mix.0).font(.system(size: 16, weight: .semibold)).foregroundStyle(.primary)
                                            Text(mix.1).font(.system(size: 13)).foregroundStyle(.secondary)
                                        }
                                        .frame(width: section.0 == "Your Mixes" ? 220 : 150, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }
            }
            .padding(.vertical, 16)
        }
        .navigationTitle("ラジオ")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            for section in sections {
                for mix in section.1 where artwork[mix.0] == nil {
                    if let tracks = try? await InnertubeClient.shared.searchSongs(query: mix.2),
                       let url = tracks.first?.thumbnailURL {
                        artwork[mix.0] = url
                    }
                }
            }
        }
    }
}
