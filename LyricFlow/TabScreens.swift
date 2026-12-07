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
    var id: String { label }
}

struct SearchView: View {
    @EnvironmentObject private var player: PlayerController
    @State private var query: String = ""
    @State private var results: [Track] = []
    @State private var isSearching: Bool = false
    @State private var errorMessage: String?
    @State private var hasSearched: Bool = false
    @State private var showSettings: Bool = false

    private let categories: [SearchCategory] = [
        SearchCategory(label: "J-Pop", color: Color(red: 0.96, green: 0.25, blue: 0.40)),
        SearchCategory(label: "アニメ", color: .purple),
        SearchCategory(label: "J-ロック", color: .orange),
        SearchCategory(label: "K-Pop", color: Color(red: 0.85, green: 0.20, blue: 0.55)),
        SearchCategory(label: "ポップ", color: .pink),
        SearchCategory(label: "キッズ", color: .green),
        SearchCategory(label: "ランキング", color: Color(red: 0.42, green: 0.45, blue: 0.12)),
        SearchCategory(label: "ラジオ", color: .red)
    ]

    private let categoryColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                searchField
                content
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("検索")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .floatingChromeInset(player: player)
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("アーティスト、曲、歌詞、その他", text: $query)
                .submitLabel(.search)
                .onSubmit { runSearch() }
            if !query.isEmpty {
                Button {
                    query = ""
                    results = []
                    hasSearched = false
                    errorMessage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder
    private var content: some View {
        if isSearching {
            HStack {
                ProgressView()
                Text("Searching...")
                    .foregroundStyle(.secondary)
            }
        } else if let errorMessage = errorMessage {
            VStack(alignment: .leading, spacing: 8) {
                Text("Search failed")
                    .font(.headline)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Retry") { runSearch() }
            }
        } else if hasSearched && !query.isEmpty {
            if results.isEmpty {
                Text("No songs found. Try another keyword.")
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(results) { track in
                        SongRow(track: track, queue: results)
                            .padding(.vertical, 5)
                        Divider()
                            .padding(.leading, 64)
                    }
                }
            }
        } else {
            categorySection
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("カテゴリ")
                .font(.title3.weight(.bold))
            LazyVGrid(columns: categoryColumns, spacing: 12) {
                ForEach(categories) { category in
                    Button {
                        query = category.label
                        runSearch()
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            category.color
                            Text(category.label)
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(12)
                        }
                        .frame(height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Search YouTube Music songs. Results play directly.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func runSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return }
        isSearching = true
        errorMessage = nil
        Task {
            do {
                let found = try await InnertubeClient.shared.searchSongs(query: trimmed)
                results = found
                hasSearched = true
                isSearching = false
            } catch {
                errorMessage = error.localizedDescription
                hasSearched = true
                isSearching = false
            }
        }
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
