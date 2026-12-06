import SwiftUI

// MARK: - Search tab

struct SearchView: View {
    @State private var query: String = ""
    @State private var results: [Track] = []
    @State private var isSearching: Bool = false
    @State private var errorMessage: String?
    @State private var hasSearched: Bool = false
    @State private var showSettings: Bool = false

    var body: some View {
        List {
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
            } else if hasSearched && results.isEmpty {
                Text("No songs found. Try another keyword.")
                    .foregroundStyle(.secondary)
            } else if !hasSearched {
                Text("Search YouTube Music songs. Results play directly.")
                    .foregroundStyle(.secondary)
            }
            ForEach(results) { track in
                SongRow(track: track, queue: results)
            }
        }
        .navigationTitle("検索")
        .searchable(text: $query, prompt: "Song, artist")
        .onSubmit(of: .search) { runSearch() }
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

// MARK: - Home tab

struct HomeView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var songs: [Track] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?

    private var recentTracks: [Track] {
        Array(library.history.prefix(10))
    }

    var body: some View {
        List {
            Section {
                if isLoading {
                    HStack {
                        ProgressView()
                        Text("Loading home feed...")
                            .foregroundStyle(.secondary)
                    }
                } else if let errorMessage = errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Home feed could not be loaded")
                            .font(.headline)
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Retry") { load() }
                    }
                } else if songs.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No songs could be parsed from the home feed.")
                            .font(.headline)
                        Text("YouTube Music returned a layout with no playable song rows for this client. Your recently played songs are shown below when you have any.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Retry") { load() }
                    }
                }
                ForEach(songs) { track in
                    SongRow(track: track, queue: songs)
                }
            } header: {
                Text("YouTube Music Home")
            }

            if !recentTracks.isEmpty {
                Section {
                    ForEach(recentTracks) { track in
                        SongRow(track: track, queue: recentTracks)
                    }
                } header: {
                    Text("Recently Played")
                }
            }
        }
        .navigationTitle("ホーム")
        .task { load() }
        .refreshable { load() }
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
    @State private var releases: [ReleaseItem] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        List {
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
            ForEach(releases) { item in
                NavigationLink(value: item) {
                    HStack(spacing: 12) {
                        releaseArtwork(item)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.body)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(item.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
        .navigationTitle("新着")
        .navigationDestination(for: ReleaseItem.self) { item in
            ReleaseTracksView(item: item)
        }
        .task { load() }
        .refreshable { load() }
    }

    @ViewBuilder
    private func releaseArtwork(_ item: ReleaseItem) -> some View {
        if let url = item.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Color(.secondarySystemBackground)
                }
            }
            .frame(width: 52, height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.secondarySystemBackground))
                .frame(width: 52, height: 52)
                .overlay {
                    Image(systemName: "sparkles")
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
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        List {
            Section {
                if library.favorites.isEmpty {
                    Text("No favorites yet. Tap the heart on a song or in the player.")
                        .foregroundStyle(.secondary)
                }
                ForEach(library.favorites) { track in
                    SongRow(track: track, queue: library.favorites)
                }
                .onDelete { offsets in
                    library.removeFavorites(at: offsets)
                }
            } header: {
                Text("Favorites")
            }

            Section {
                if library.history.isEmpty {
                    Text("Nothing played yet. Played songs are recorded here automatically.")
                        .foregroundStyle(.secondary)
                }
                ForEach(library.history) { track in
                    SongRow(track: track, queue: library.history)
                }
                .onDelete { offsets in
                    library.removeHistory(at: offsets)
                }
            } header: {
                Text("History")
            }
        }
        .navigationTitle("ライブラリ")
    }
}
