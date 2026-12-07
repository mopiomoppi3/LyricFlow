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
    @State private var artistResults: [ArtistRef] = []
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
        .toolbar(searching ? .hidden : .visible, for: .navigationBar)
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
        .navigationDestination(item: $selectedArtist) { artist in
            ArtistPageView(ref: artist)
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
        } else if let errorMessage = errorMessage, results.isEmpty, artistResults.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("検索できませんでした")
                    .font(.headline)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("リトライ") { runSearchNow() }
            }
        } else if !results.isEmpty || !artistResults.isEmpty {
            VStack(alignment: .leading, spacing: 20) {
                if !artistResults.isEmpty {
                    artistResultsSection
                }
                if !results.isEmpty {
                    resultsList(results)
                }
            }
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

    /// Artist matches for the query, above the song
    /// results: circular artwork, name, an アーティスト
    /// caption, and a chevron — tapping one opens the
    /// artist page. Search used to run the song filter
    /// only, so an artist's name never produced the
    /// artist themself (the user's report).
    private var artistResultsSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("アーティスト")
                .font(.headline)
            ForEach(artistResults) { artist in
                Button {
                    selectedArtist = artist
                } label: {
                    HStack(spacing: 12) {
                        Group {
                            if let url = artist.thumbnailURL {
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
                Divider()
                    .padding(.leading, 64)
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
                artistResults = []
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
            let found = try await songsFetch
            let artists = (try? await artistsFetch) ?? []
            if Task.isCancelled { return }
            results = found
            artistResults = artists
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
        artistResults = []
        errorMessage = nil
        isSearching = false
        fieldFocused = false
    }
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

    var body: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    hero
                    VStack(alignment: .leading, spacing: 26) {
                        Text(page?.name ?? ref.name)
                            .font(.largeTitle.weight(.bold))
                            .lineLimit(2)
                        if let page {
                            if !page.songs.isEmpty {
                                HStack {
                                    Spacer()
                                    playButton(songs: page.songs)
                                    Spacer()
                                }
                            }
                            if let latest = page.albums.first ?? page.singles.first {
                                latestReleaseSection(latest)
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
                            if page.songs.isEmpty && page.albums.isEmpty && page.singles.isEmpty {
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
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 16)
                }
            }
            .ignoresSafeArea(edges: .top)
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
                    page = try await InnertubeClient.shared.fetchArtistPage(ref)
                } catch {
                    failed = true
                }
            }
    }

    /// The hero: the artist's wide banner image across the
    /// full width, fading into the page background at its
    /// bottom edge, like the reference. Falls back to the
    /// search result's square image before the page loads.
    private var hero: some View {
        ZStack(alignment: .bottom) {
            Group {
                if let url = page?.bannerURL ?? ref.thumbnailURL {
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
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .clipped()
            LinearGradient(
                colors: [Color.clear, Color(.systemBackground)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 90)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 280)
    }

    /// The big circular play button under the artist's
    /// name: plays the top songs as a queue.
    private func playButton(songs: [Track]) -> some View {
        Button {
            if let first = songs.first {
                player.select(first, library: library, queue: songs)
            }
        } label: {
            Image(systemName: "play.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Color.accentColor, in: Circle())
                .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }

    private func latestReleaseSection(_ item: ReleaseItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最新リリース")
                .font(.title3.weight(.bold))
            NavigationLink {
                AlbumPageView(item: item, showsDoneButton: false)
            } label: {
                HStack(spacing: 14) {
                    artwork(item.thumbnailURL, size: 100, radius: 10)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(item.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func topSongsSection(_ songs: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("トップソング")
                .font(.title3.weight(.bold))
            VStack(spacing: 0) {
                ForEach(songs) { track in
                    SongRow(track: track, queue: songs)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    /// A horizontal carousel of release cards — big square
    /// artwork, the title and the subtitle (year / kind)
    /// underneath — like the reference's album and
    /// singles rows.
    private func releaseCarousel(title: String, items: [ReleaseItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.bold))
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

struct AlbumPageView: View {
    var item: ReleaseItem
    var showsDoneButton: Bool = true
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    @State private var page: AlbumPageData?
    @State private var failed = false
    @State private var selectedArtist: ArtistRef?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                if let page {
                    playButtons(page)
                    trackList(page)
                    footer(page)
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
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
        .navigationDestination(item: $selectedArtist) { artist in
            ArtistPageView(ref: artist)
        }
        .task {
            do {
                page = try await InnertubeClient.shared.fetchAlbumPage(item)
            } catch {
                failed = true
            }
        }
    }

    /// The reference's centred header: big artwork, the
    /// title, the artist in the accent colour (a button —
    /// it opens the artist page), and a small meta line.
    private var header: some View {
        VStack(spacing: 10) {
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
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 8)
            Text(page?.title ?? item.title)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .lineLimit(3)
            if let page {
                Button {
                    openArtist(named: page.artist)
                } label: {
                    Text(page.artist)
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                let meta = [page.year, page.tracks.isEmpty ? "" : "\(page.tracks.count)曲"]
                    .filter { !$0.isEmpty }
                    .joined(separator: " • ")
                if !meta.isEmpty {
                    Text(meta)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Play / shuffle capsules, like the reference. Both
    /// are real: shuffle plays the album in a shuffled
    /// queue order.
    private func playButtons(_ page: AlbumPageData) -> some View {
        HStack(spacing: 12) {
            Button {
                if let first = page.tracks.first {
                    player.select(first, library: library, queue: page.tracks)
                    dismiss()
                }
            } label: {
                Label("再生", systemImage: "play.fill")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            Button {
                let shuffled = page.tracks.shuffled()
                if let first = shuffled.first {
                    player.select(first, library: library, queue: shuffled)
                    dismiss()
                }
            } label: {
                Label("シャッフル", systemImage: "shuffle")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground), in: Capsule())
                    .foregroundStyle(Color.accentColor)
            }
            .buttonStyle(.plain)
        }
    }

    private func trackList(_ page: AlbumPageData) -> some View {
        VStack(spacing: 0) {
            if page.tracks.isEmpty {
                Text("曲が見つかりませんでした")
                    .foregroundStyle(.secondary)
            }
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
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if index < page.tracks.count - 1 {
                    Divider()
                        .padding(.leading, 36)
                }
            }
        }
    }

    /// Release year, track count and total duration, the
    /// small print under the reference's track list.
    private func footer(_ page: AlbumPageData) -> some View {
        let totalSeconds = page.tracks.reduce(0) { $0 + $1.durationSeconds }
        let durationText: String = {
            if totalSeconds >= 3600 {
                return "\(totalSeconds / 3600)時間\((totalSeconds % 3600) / 60)分"
            }
            return "\(totalSeconds / 60)分"
        }()
        let lines = [page.year, "\(page.tracks.count)曲、\(durationText)"]
            .filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 3) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func openArtist(named name: String) {
        Task {
            if let artist = try? await InnertubeClient.shared.searchArtist(query: name) {
                selectedArtist = artist
            }
        }
    }
}

