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
            if player.isFullPlayerPresented {
                Color.black.opacity(0.18)
                    .ignoresSafeArea()
                    .transition(.opacity)
                PlayerView()
                    .preferredColorScheme(.dark)
                    .transition(.asymmetric(
                        insertion: .modifier(
                            active: PlayerCardModifier(cornerRadius: 42, scale: 0.9, yOffset: 46),
                            identity: PlayerCardModifier(cornerRadius: 0, scale: 1, yOffset: 0)),
                        removal: .modifier(
                            active: PlayerCardModifier(cornerRadius: 42, scale: 0.9, yOffset: 46),
                            identity: PlayerCardModifier(cornerRadius: 0, scale: 1, yOffset: 0))))
                    .zIndex(1)
            }
        }
        .tint(accent)
        .animation(.spring(response: 0.52, dampingFraction: 0.86), value: player.isFullPlayerPresented)
        .preferredColorScheme(AppSettings.colorScheme(for: appearanceMode))
    }

    // iOS 26: use the system tab bar, which IS the floating Liquid Glass
    // bar Apple Music uses, plus the system bottom accessory for the mini
    // player. Hand-rolled glass imitations looked off next to the real one.
    @available(iOS 26.0, *)
    private var nativeChrome: some View {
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
        .tabViewBottomAccessory {
            MiniPlayerAccessory()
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

/// The full player's open/close morph, modelled on the real app:
/// the player rises as a rounded card floating over the (dimmed)
/// home screen and expands to full bleed; closing reverses it.
private struct PlayerCardModifier: ViewModifier, Animatable {
    var cornerRadius: CGFloat
    var scale: CGFloat
    var yOffset: CGFloat

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(cornerRadius, AnimatablePair(scale, yOffset)) }
        set {
            cornerRadius = newValue.first
            scale = newValue.second.first
            yOffset = newValue.second.second
        }
    }

    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .scaleEffect(scale, anchor: .bottom)
            .offset(y: yOffset)
            .shadow(color: Color.black.opacity(cornerRadius > 0.5 ? 0.28 : 0), radius: 26, x: 0, y: 10)
    }
}

// MARK: - Mini player content for the iOS 26 tab bar bottom accessory
// The system supplies the glass background; this is only the content row.

@available(iOS 26.0, *)
struct MiniPlayerAccessory: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        if player.currentTrack == nil {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 30, height: 30)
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
            .padding(.horizontal, 8)
        } else if let track = player.currentTrack {
            HStack(spacing: 10) {
                Group {
                    if let url = track.thumbnailURL {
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
                .frame(width: 30, height: 30)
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
                Button {
                    player.playPrevious()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.body)
                        .frame(width: 32, height: 36)
                }
                .buttonStyle(.plain)
                PlayPauseMorphButton(isPlaying: player.isPlaying, color: .primary, glyphWidth: 13, glyphHeight: 15, hitSize: 36) {
                    player.togglePlayPause()
                }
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
            .padding(.horizontal, 8)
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
        if let url = track.thumbnailURL {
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
