import SwiftUI
import UIKit

enum AppTab: Int, CaseIterable {
    case home
    case newReleases
    case library
    case search

    var title: String {
        switch self {
        case .home: return "ホーム"
        case .newReleases: return "新着"
        case .library: return "ライブラリ"
        case .search: return "検索"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .newReleases: return "square.grid.2x2.fill"
        case .library: return AppTab.libraryIcon
        case .search: return "magnifyingglass"
        }
    }

    /// The real app's library glyph (a music note over stacked
    /// albums) ships in SF Symbols as music.note.square.stack.fill
    /// on recent systems; fall back to the list glyph elsewhere.
    private static var libraryIcon: String {
        UIImage(systemName: "music.note.square.stack.fill") != nil
            ? "music.note.square.stack.fill"
            : "music.note.list"
    }
}

struct ContentView: View {
    @EnvironmentObject private var player: PlayerController
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @State private var selection: AppTab = .home

    private var accent: Color { AppSettings.accentColor(for: accentName) }

    var body: some View {
        ZStack {
            Group {
                if #available(iOS 26.0, *) {
                    nativeChrome
                } else {
                    legacyChrome
                }
            }
            // The full player is an OVERLAY over the tab
            // interface, not a full-screen cover: a cover
            // removes the presenting view, so while the
            // player was dragged down (or closing) the
            // background was a black void — the user wants
            // the tab screen visible behind the closing
            // player. The overlay slides up over the tabs
            // and reveals them again on the way down.
            if player.isFullPlayerPresented {
                FullPlayerOverlay()
                    .preferredColorScheme(.dark)
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
                    .zIndex(1)
            }
        }
        .tint(accent)
        .preferredColorScheme(AppSettings.colorScheme(for: appearanceMode))
        .animation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.38), value: player.isFullPlayerPresented)
    }

    // iOS 26: use the system tab bar, which IS the floating Liquid Glass
    // bar Apple Music uses, plus the system bottom accessory for the mini
    // player. Hand-rolled glass imitations looked off next to the real one.
    @available(iOS 26.0, *)
    private var nativeChrome: some View {
        ZStack {
        TabView(selection: $selection) {
            NavigationStack {
                HomeView()
            }
            .tabItem { Label(AppTab.home.title, systemImage: AppTab.home.icon) }
            .tag(AppTab.home)

            NavigationStack {
                NewReleasesView()
            }
            .tabItem { Label(AppTab.newReleases.title, systemImage: AppTab.newReleases.icon) }
            .tag(AppTab.newReleases)

            NavigationStack {
                LibraryView()
            }
            .tabItem { Label(AppTab.library.title, systemImage: AppTab.library.icon) }
            .tag(AppTab.library)

            NavigationStack {
                SearchView()
            }
            .tabItem { Label(AppTab.search.title, systemImage: AppTab.search.icon) }
            .tag(AppTab.search)
        }
        // The mini player is a custom capsule, not the
        // system bottom accessory: the accessory's frame
        // is fixed by iOS and cannot be shrunk, and the
        // user drew the exact frame they want
        // (2026-12-08) — side margins of about 36pt,
        // height hugging the artwork at about 30.5pt,
        // same centre the system capsule had.
        CustomMiniPlayer()
        }
    }

    // iOS 17–25 fallback: hidden native bar + hand-rolled floating chrome.
    private var legacyChrome: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selection) {
                NavigationStack {
                    HomeView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.home)

                NavigationStack {
                    NewReleasesView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.newReleases)

                NavigationStack {
                    LibraryView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.library)

                NavigationStack {
                    SearchView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.search)
            }

            VStack(spacing: 8) {
                if player.currentTrack != nil {
                    MiniPlayerBar()
                }
                FloatingTabBar(selection: $selection, accent: accent)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
    }
}

// MARK: - Custom mini player capsule (iOS 26)

/// A free-floating mini player sized exactly as the
/// user drew it on their screenshot (2026-12-08): the
/// capsule's left and right edges sit 36pt in from the
/// screen edges (symmetrically), its height hugs the
/// 26pt artwork (30.5pt), and it keeps the vertical
/// centre the system capsule had (108pt above the
/// screen's bottom edge on the user's phone). The row
/// content is MiniPlayerAccessory's, unchanged.
@available(iOS 26.0, *)
struct CustomMiniPlayer: View {
    var body: some View {
        GeometryReader { geo in
            MiniPlayerAccessory()
                .frame(width: max(geo.size.width - 72, 0), height: 30.5)
                .glassEffect(.regular, in: Capsule())
                .position(x: geo.size.width / 2, y: geo.size.height - 108)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Mini player row content
// Only the content row; the custom capsule above
// supplies the glass background and the frame.

@available(iOS 26.0, *)
struct MiniPlayerAccessory: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if player.currentTrack == nil {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 26, height: 26)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                Text("再生停止中")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button {
                    if let last = library.history.first {
                        player.select(last, library: library, queue: library.history)
                    }
                } label: {
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .foregroundStyle(library.history.isEmpty ? Color.secondary.opacity(0.4) : Color.primary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(library.history.isEmpty)
                Image(systemName: "forward.fill")
                    .font(.body)
                    .foregroundStyle(Color.secondary.opacity(0.4))
                    .frame(width: 36, height: 36)
            }
            .padding(.horizontal, 3)
        } else if let track = player.currentTrack {
            HStack(spacing: 10) {
                Group {
                    if let url = player.artworkURL(for: track) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                            default:
                                Color(.secondarySystemBackground)
                            }
                        }
                    } else {
                        Color(.secondarySystemBackground)
                            .overlay {
                                Image(systemName: "music.note")
                                    .foregroundStyle(.secondary)
                            }
                    }
                }
                .frame(width: 26, height: 26)
                .clipShape(RoundedRectangle(cornerRadius: 6))

                VStack(alignment: .leading, spacing: 1) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if !track.artist.isEmpty {
                        Text(track.artist)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                // The transport cluster is its own tight
                // HStack: inside the row's spacing-10 stack
                // the three buttons spread too wide (the
                // user's screenshot: ここちょっと広い).
                HStack(spacing: 2) {
                    Button {
                        player.playPrevious()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.body)
                            .frame(width: 32, height: 36)
                    }
                    .buttonStyle(.plain)
                    PlayPauseMorphButton(isPlaying: player.isPlaying, color: colorScheme == .dark ? .white : .black, glyphSize: 15, hitSize: 34) {
                        player.togglePlayPause()
                    }
                    Button {
                        player.playNext()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.body)
                            .foregroundStyle(player.hasNext ? Color.primary : Color.secondary.opacity(0.4))
                            .frame(width: 32, height: 36)
                    }
                    .buttonStyle(.plain)
                    .disabled(!player.hasNext)
                }
            }
            .padding(.horizontal, 3)
            .contentShape(Rectangle())
            .onTapGesture {
                player.isFullPlayerPresented = true
            }
        }
    }
}

// MARK: - Floating glass tab bar

struct FloatingTabBar: View {
    @Binding var selection: AppTab
    var accent: Color
    @Environment(\.colorScheme) private var colorScheme

    private var selectedFill: Color {
        colorScheme == .dark ? Color.white.opacity(0.18) : Color.black.opacity(0.07)
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20))
                        Text(tab.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(selection == tab ? accent : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background {
                        if selection == tab {
                            Capsule()
                                .fill(selectedFill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
        }
        .shadow(color: Color.black.opacity(0.16), radius: 14, x: 0, y: 5)
    }
}

// MARK: - Floating mini player

struct MiniPlayerBar: View {
    @EnvironmentObject private var player: PlayerController

    var body: some View {
        if let track = player.currentTrack {
            HStack(spacing: 10) {
                artwork(track)
                VStack(alignment: .leading, spacing: 1) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if !track.artist.isEmpty {
                        Text(track.artist)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                Button {
                    player.playNext()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.body)
                        .foregroundStyle(player.hasNext ? Color.primary : Color.secondary.opacity(0.4))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(!player.hasNext)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
            }
            .shadow(color: Color.black.opacity(0.16), radius: 14, x: 0, y: 5)
            .contentShape(Capsule())
            .onTapGesture {
                player.isFullPlayerPresented = true
            }
        }
    }

    @ViewBuilder
    private func artwork(_ track: Track) -> some View {
        if let url = player.artworkURL(for: track) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Color(.secondarySystemBackground)
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.secondarySystemBackground))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "music.note")
                        .foregroundStyle(.secondary)
                }
        }
    }
}

// MARK: - Bottom inset for scroll content behind the floating chrome

extension View {
    /// Adds scroll bottom inset so list content is not hidden behind the
    /// floating tab bar (and the mini player when a track is loaded).
    func floatingChromeInset(player: PlayerController) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            // On iOS 26 the native tab bar + accessory inset the content
            // themselves; the manual inset is only for the legacy chrome.
            Color.clear
                .frame(height: floatingChromeInsetHeight(player: player))
                .allowsHitTesting(false)
        }
    }

    private func floatingChromeInsetHeight(player: PlayerController) -> CGFloat {
        if #available(iOS 26.0, *) {
            return 0
        }
        return player.currentTrack == nil ? 78 : 142
    }
}

/// The full-player overlay shell. It owns ONLY the
/// drag-to-dismiss offset: a drag writes the offset
/// dozens of times a second, and while that state lived
/// inside PlayerView every write re-rendered the whole
/// player — its heavy body landed in bursts, so a slow
/// drag stuttered in steps instead of tracking the
/// finger (the user's report). With the offset here, a
/// write re-renders only this shell; the player is
/// passed identical inputs, its body is skipped, and
/// the offset itself is applied by the render server.
private struct FullPlayerOverlay: View {
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        PlayerView(dragOffset: $dragOffset)
            .offset(y: dragOffset)
    }
}
