import SwiftUI

// MARK: - Home tab

struct HomeView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @State private var songs: [Track] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showSettings: Bool = false

    private var recentTracks: [Track] {
        Array(library.history.prefix(10))
    }

    private var pickupTracks: [Track] {
        Array(songs.prefix(8))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if isLoading {
                    HStack {
                        ProgressView()
                        Text("Loading home feed...")
                            .foregroundStyle(.secondary)
                    }
                } else if let errorMessage = errorMessage {
                    statusBox(
                        title: "Home feed could not be loaded",
                        message: errorMessage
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
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("ホーム")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.gray)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .floatingChromeInset(player: player)
        .task { load() }
        .refreshable { load() }
    }

    private func statusBox(title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Retry") { load() }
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
                Text(track.artist)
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
        if let url = track.thumbnailURL {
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

    private func load() {
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                songs = try await InnertubeClient.shared.homeSongs()
                isLoading = false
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

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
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
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("新着")
        .navigationDestination(for: ReleaseItem.self) { item in
            ReleaseTracksView(item: item)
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
        ZStack {
            Color(.secondarySystemBackground)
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
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"

    private var accent: Color { AppSettings.accentColor(for: accentName) }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    LibrarySongListView(kind: .favorites)
                } label: {
                    menuRow(icon: "star.fill", title: "お気に入り")
                }
                NavigationLink {
                    LibrarySongListView(kind: .history)
                } label: {
                    menuRow(icon: "clock.fill", title: "最近再生した曲")
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("ライブラリ")
        .floatingChromeInset(player: player)
    }

    private func menuRow(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(accent)
                .frame(width: 28)
            Text(title)
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 4)
    }
}

struct LibrarySongListView: View {
    enum Kind {
        case favorites
        case history
    }

    var kind: Kind
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController

    private var tracks: [Track] {
        kind == .favorites ? library.favorites : library.history
    }

    private var title: String {
        kind == .favorites ? "お気に入り" : "最近再生した曲"
    }

    private var emptyMessage: String {
        kind == .favorites
            ? "No favorites yet. Tap the heart on a song or in the player."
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
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("検索")
        // While searching, the real app collapses the whole
        // header: the big title and the account icon go away
        // and the search field sits at the very top of the
        // screen. LyricFlow kept the large-title navigation
        // bar in place, which pushed the field, the segment
        // control and the results far too low (the user's
        // side-by-side report).
        .toolbarVisibility(searching ? .hidden : .visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    accountIcon
                }
            }
        }
        .sheet(isPresented: $showSettings) {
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

    /// The top-right account icon: the YouTube account's avatar
    /// once login lands; until then the grey default icon.
    private var accountIcon: some View {
        ZStack {
            Circle()
                .fill(Color(.systemGray3))
            Image(systemName: "person.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
        }
        .frame(width: 36, height: 36)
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
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: searching ? 20 : 10))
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
        } else if let errorMessage = errorMessage, results.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("検索できませんでした")
                    .font(.headline)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("リトライ") { runSearchNow() }
            }
        } else if !results.isEmpty {
            resultsList(results)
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
                    Button {
                        segment = 0
                        query = category.label
                        fieldFocused = true
                        runSearchNow()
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
            let found = try await InnertubeClient.shared.searchSongs(query: trimmed)
            if Task.isCancelled { return }
            results = found
            errorMessage = nil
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
        errorMessage = nil
        isSearching = false
        fieldFocused = false
    }
}

// MARK: - Artist and album pages (opened from the player)

struct ArtistPageView: View {
    var ref: ArtistRef
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @State private var page: ArtistPageData?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 14) {
                        Group {
                            if let url = ref.thumbnailURL {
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
                        .frame(width: 84, height: 84)
                        .clipShape(Circle())
                        Text(page?.name ?? ref.name)
                            .font(.title2.bold())
                            .lineLimit(2)
                        Spacer()
                    }
                    if let page {
                        if !page.songs.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("人気曲")
                                    .font(.headline)
                                VStack(spacing: 0) {
                                    ForEach(page.songs) { track in
                                        SongRow(track: track, queue: page.songs)
                                            .padding(.vertical, 6)
                                    }
                                }
                            }
                        }
                        if !page.albums.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("アルバム")
                                    .font(.headline)
                                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], alignment: .leading, spacing: 16) {
                                    ForEach(page.albums) { item in
                                        NavigationLink {
                                            AlbumPageView(item: item, showsDoneButton: false)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Group {
                                                    if let url = item.thumbnailURL {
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
                                                .aspectRatio(1, contentMode: .fit)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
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
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        if page.songs.isEmpty && page.albums.isEmpty {
                            Text("コンテンツが見つかりませんでした")
                                .foregroundStyle(.secondary)
                        }
                    } else if failed {
                        Text("読み込めませんでした")
                            .foregroundStyle(.secondary)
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
            .navigationTitle(page?.name ?? ref.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
            .task {
                do {
                    page = try await InnertubeClient.shared.fetchArtistPage(ref)
                } catch {
                    failed = true
                }
            }
        }
    }
}

struct AlbumPageView: View {
    var item: ReleaseItem
    var showsDoneButton: Bool = true
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @State private var page: AlbumPageData?
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top, spacing: 14) {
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
                    .frame(width: 110, height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(page?.title ?? item.title)
                            .font(.headline)
                            .lineLimit(3)
                        if let page {
                            Text(page.artist)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            let meta = [page.year, page.tracks.isEmpty ? "" : "\(page.tracks.count)曲"]
                                .filter { !$0.isEmpty }
                                .joined(separator: " • ")
                            if !meta.isEmpty {
                                Text(meta)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Spacer()
                }
                if let page {
                    VStack(spacing: 0) {
                        ForEach(Array(page.tracks.enumerated()), id: \.element.id) { index, track in
                            Button {
                                player.select(track, library: library, queue: page.tracks)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Text("\(index + 1)")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 24, alignment: .trailing)
                                    Text(track.title)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Spacer()
                                    if !track.durationText.isEmpty {
                                        Text(track.durationText)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if page.tracks.isEmpty {
                        Text("曲が見つかりませんでした")
                            .foregroundStyle(.secondary)
                    }
                } else if failed {
                    Text("読み込めませんでした")
                        .foregroundStyle(.secondary)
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
        .navigationTitle(page?.title ?? item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
        .task {
            do {
                page = try await InnertubeClient.shared.fetchAlbumPage(item)
            } catch {
                failed = true
            }
        }
    }
}
