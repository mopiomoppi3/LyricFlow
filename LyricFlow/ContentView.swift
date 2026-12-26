import SwiftUI
import UIKit
import Combine

enum AppTab: Int, CaseIterable {
    case home
    case newReleases
    case radio
    case library
    case search

    var title: String {
        switch self {
        case .home: return "ホーム"
        case .newReleases: return "新着"
        case .radio: return "ラジオ"
        case .library: return "ライブラリ"
        case .search: return "検索"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .newReleases: return "square.grid.2x2.fill"
        case .radio: return "dot.radiowaves.left.and.right"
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


/// Tab glyphs rendered once to template images at a
/// shared size, so the native tab bar lines them up.
enum TabGlyphs {
    static func symbol(_ name: String) -> UIImage {
        let config = UIImage.SymbolConfiguration(pointSize: 21, weight: .semibold)
        let symbol = UIImage(systemName: name, withConfiguration: config) ?? UIImage()
        let size = CGSize(width: 31, height: 25)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 8
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            let target: CGFloat = name.contains("music.note.square.stack") ? 27 : 23
            let scale = target / symbol.size.height
            let w = symbol.size.width * scale
            let h = symbol.size.height * scale
            let rect = CGRect(x: (size.width - w) / 2,
                              y: (size.height - h) / 2,
                              width: w, height: h)
            symbol.withTintColor(.black, renderingMode: .alwaysOriginal).draw(in: rect)
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// The official home glyph is a private symbol, so
    /// it ships as the HomeIcon template asset instead.
    /// It is trimmed of any transparent margin and drawn
    /// at the same 23pt glyph height as the other tab
    /// symbols (in their 31x25 canvas) so the row lines
    /// up. The vector path below stays as a fallback if
    /// the asset ever goes missing.
    static let home: UIImage = {
        guard let asset = UIImage(named: "HomeIcon"),
              let cgImage = asset.cgImage else {
            return vectorHome
        }
        let glyph = trimmed(cgImage) ?? cgImage
        let size = CGSize(width: 31, height: 25)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            let aspect = CGFloat(glyph.width) / CGFloat(glyph.height)
            var height: CGFloat = 23
            var width = height * aspect
            if width > 27 {
                width = 27
                height = width / aspect
            }
            let rect = CGRect(x: (size.width - width) / 2,
                              y: (size.height - height) / 2,
                              width: width, height: height)
            UIImage(cgImage: glyph).draw(in: rect)
        }
        return image.withRenderingMode(.alwaysTemplate)
    }()

    private static var vectorHome: UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 8
        let size = CGSize(width: 25, height: 25)
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            UIColor.black.setFill()
            housePath(in: CGRect(x: 1, y: 1, width: 23, height: 23)).fill()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Crops a template glyph to its non-transparent
    /// bounds, so padding baked into the asset does not
    /// shrink it next to the other tab icons.
    private static func trimmed(_ image: CGImage) -> CGImage? {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            for x in 0..<width where pixels[(y * width + x) * 4 + 3] > 10 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }
        // CGContext rows run bottom-up relative to the
        // image, so flip the vertical bounds back.
        let crop = CGRect(x: minX,
                          y: height - 1 - maxY,
                          width: maxX - minX + 1,
                          height: maxY - minY + 1)
        return image.cropping(to: crop)
    }

    /// The house outline in a 100x100 unit space,
    /// traced clockwise from the bottom-left corner:
    /// peak, eaves and bottom corners rounded, and
    /// the door a notch open at the bottom.
    static func housePath(in rect: CGRect) -> UIBezierPath {
        let sx = rect.width / 100
        let sy = rect.height / 100
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        // v2.01 proportions (the tweaks,
        //): the legs about 2pt longer
        // (eaves raised, bottom lowered), and the
        // two bottom corners — only those — rounded
        // a little more strongly.
        let path = UIBezierPath()
        path.move(to: p(16, 98))
        path.addQuadCurve(to: p(5, 87), controlPoint: p(5, 98))
        path.addLine(to: p(5, 41))
        path.addQuadCurve(to: p(10, 31.7), controlPoint: p(5, 35))
        path.addLine(to: p(44.1, 9.8))
        path.addQuadCurve(to: p(55.9, 9.8), controlPoint: p(50, 6))
        path.addLine(to: p(90, 31.7))
        path.addQuadCurve(to: p(95, 41), controlPoint: p(95, 35))
        path.addLine(to: p(95, 87))
        path.addQuadCurve(to: p(84, 98), controlPoint: p(95, 98))
        path.addLine(to: p(63, 98))
        path.addLine(to: p(63, 63))
        path.addQuadCurve(to: p(59, 59), controlPoint: p(63, 59))
        path.addLine(to: p(41, 59))
        path.addQuadCurve(to: p(37, 63), controlPoint: p(37, 59))
        path.addLine(to: p(37, 98))
        path.close()
        return path
    }
}

/// A routed album push, wrapped so it cannot clash
/// with the ReleaseItem destinations some tabs
/// register for their own cards.
struct AlbumRoute: Identifiable, Hashable {
    let item: ReleaseItem
    var id: String { item.id }
}

/// Routes the player's artist / album taps to a
/// real page push in the tab that is selected at
/// the time, instead of a cover inside the player:
/// one asked for the same independent page
/// the search results open, tab bar and all
/// . Each tab has its own slot, so a
/// page pushed in one tab never appears in another.
final class AppRouter: ObservableObject {
    @Published private(set) var artistByTab: [AppTab: ArtistRef] = [:]
    @Published private(set) var albumByTab: [AppTab: AlbumRoute] = [:]
    var currentTab: AppTab = .home

    func openArtist(_ ref: ArtistRef) {
        artistByTab[currentTab] = ref
    }

    func openAlbum(_ item: ReleaseItem) {
        albumByTab[currentTab] = AlbumRoute(item: item)
    }

    func artistBinding(for tab: AppTab) -> Binding<ArtistRef?> {
        Binding(
            get: { self.artistByTab[tab] },
            set: { self.artistByTab[tab] = $0 }
        )
    }

    func albumBinding(for tab: AppTab) -> Binding<AlbumRoute?> {
        Binding(
            get: { self.albumByTab[tab] },
            set: { self.albumByTab[tab] = $0 }
        )
    }
}

extension View {
    /// Push targets for the pages the player asks
    /// to open as real pages in this tab's stack.
    func routedDestinations(tab: AppTab, router: AppRouter) -> some View {
        self
            .navigationDestination(item: router.artistBinding(for: tab)) { ref in
                ArtistPageView(ref: ref, showsDoneButton: false)
            }
            .navigationDestination(item: router.albumBinding(for: tab)) { route in
                AlbumPageView(item: route.item, showsDoneButton: false)
            }
    }
}

struct ContentView: View {
    @EnvironmentObject private var player: PlayerController
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    /// How the search tab separates from the bar:
    /// "compactOnly" (the default -- an ordinary tab
    /// in the expanded bar, the separate round
    /// button only in the minimized compact row),
    /// "always", or "never". A fresh key, so the
    /// old pair of toggles (separate on/off, unify
    /// when expanded) no longer decides this: an
    /// install where separating was switched off
    /// migrates to the default compact-only shape
    /// instead of staying unseparated in compact
    /// mode too (the request: make not separated
    /// normally, separated in compact mode, the
    /// default).
    @AppStorage("searchTabSeparation") private var searchTabSeparation = "compactOnly"
    /// Whether the bottom accessory is merged into
    /// the minimized tab bar row right now, as
    /// reported by the accessory itself.
    @State private var accessoryInline = false
    @State private var selection: AppTab = .home
    @StateObject private var router = AppRouter()
    @State private var windowSize: CGSize = .zero
    @State private var showMacLyrics = false

    /// Mac (Catalyst or Designed for iPad on Apple
    /// Silicon) in a wide landscape window gets a
    /// left sidebar instead of the bottom tab bar.
    /// iPhone/iPad layout is unchanged.
    private var useSidebar: Bool {
        let isMac = ProcessInfo.processInfo.isMacCatalystApp
            || ProcessInfo.processInfo.isiOSAppOnMac
        return isMac
            && windowSize.width >= 820
            && windowSize.width > windowSize.height
    }

    private var accent: Color { AppSettings.accentColor(for: accentName) }

    var body: some View {
        ZStack {
            Group {
                if useSidebar {
                    sidebarChrome
                } else if #available(iOS 26.0, *) {
                    nativeChrome
                } else {
                    legacyChrome
                }
            }
            .background {
                GeometryReader { geo in
                    Color.clear
                        .onAppear { windowSize = geo.size }
                        .onChange(of: geo.size) { _, size in
                            windowSize = size
                        }
                }
            }
            // The full player is an OVERLAY over the tab
            // interface, not a full-screen cover: a cover
            // removes the presenting view, so while the
            // player was dragged down (or closing) the
            // background was a black void — one wants
            // the tab screen visible behind the closing
            // player. The overlay slides up over the tabs
            // and reveals them again on the way down.
            if player.isFullPlayerPresented {
                FullPlayerOverlay()
                    // The whole screen is the player's hit
                    // area: the overlay's transparent gaps
                    // (around the artwork, below the
                    // controls) used to let taps fall
                    // through to the tab chrome underneath,
                    // so tapping near the minimized search
                    // button in the search tab activated
                    // search and raised the keyboard over
                    // the player (the report,
                    //).
                    .contentShape(Rectangle())
                    .preferredColorScheme(.dark)
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
                    .zIndex(1)
            }
        }
        .tint(accent)
        .environmentObject(router)
        .onChange(of: selection) { _, newValue in
            router.currentTab = newValue
        }
        .preferredColorScheme(AppSettings.colorScheme(for: appearanceMode))
        .animation(.timingCurve(0.3, 0.85, 0.25, 1.0, duration: 0.38), value: player.isFullPlayerPresented)
    }

    // iOS 26: use the system tab bar, which IS the floating Liquid Glass
    // bar Apple Music uses, plus the system bottom accessory for the mini
    // player. Hand-rolled glass imitations looked off next to the real one.
    @available(iOS 26.0, *)
    private var nativeChrome: some View {
        TabView(selection: $selection) {
            Tab(value: AppTab.home) {
                NavigationStack {
                    HomeView().routedDestinations(tab: .home, router: router)
                }
            } label: {
                Label {
                    Text(AppTab.home.title)
                } icon: {
                    Image(uiImage: TabGlyphs.home)
                }
            }

            Tab(value: AppTab.newReleases) {
                NavigationStack {
                    NewReleasesView().routedDestinations(tab: .newReleases, router: router)
                }
            } label: {
                Label { Text(AppTab.newReleases.title) } icon: { Image(uiImage: TabGlyphs.symbol(AppTab.newReleases.icon)) }
            }

            Tab(value: AppTab.radio) {
                NavigationStack {
                    RadioView().routedDestinations(tab: .radio, router: router)
                }
            } label: {
                Label { Text(AppTab.radio.title) } icon: { Image(uiImage: TabGlyphs.symbol(AppTab.radio.icon)) }
            }

            Tab(value: AppTab.library) {
                NavigationStack {
                    LibraryView().routedDestinations(tab: .library, router: router)
                }
            } label: {
                Label { Text(AppTab.library.title) } icon: { Image(uiImage: TabGlyphs.symbol(AppTab.library.icon)) }
            }

            // The search role: when the tab bar
            // minimizes on scroll-down, this tab becomes
            // the separate round search button. By
            // default ("compactOnly") the role is only
            // given while the accessory reports the
            // minimized inline placement, so the
            // expanded bar keeps search inside it as an
            // ordinary tab and the compact row keeps
            // the separate round button; "always" and
            // "never" are the other two choices in
            // Settings.
            // One declaration whose role value
            // changes, never two conditional tabs:
            // swapping between a role tab and a
            // plain tab as the bar minimized on
            // scroll rebuilt the search tab's
            // navigation stack, so scrolling an
            // artist page opened from search popped
            // straight back to the previous page
            // (the report). With a single tab the
            // role updates in place and the stack
            // -- and the page on it -- survives
            // the minimize / expand switch.
            Tab(value: AppTab.search,
                role: searchTabSeparation == "always"
                    || (searchTabSeparation != "never" && accessoryInline)
                    ? .search : nil) {
                NavigationStack {
                    SearchView().routedDestinations(tab: .search, router: router)
                }
            } label: {
                Label { Text(AppTab.search.title) } icon: { Image(uiImage: TabGlyphs.symbol(AppTab.search.icon)) }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .background { TabBarSelectionPillTint(accent: accent) }
        .tabViewBottomAccessory {
            MiniPlayerAccessory { inline in
                if accessoryInline != inline {
                    // No animation on the role switch:
                    // giving or taking the search role
                    // as the bar minimizes and expands
                    // made the search tab swell larger
                    // for a moment before settling into
                    // the round button (or back into
                    // the bar), so the state change
                    // that swaps the role runs with
                    // animations disabled and the tab
                    // simply is its new shape.
                    // Synchronous, never dispatched to
                    // the next run loop: the async hop
                    // let one frame render with the bar
                    // already minimized but the search
                    // role not yet given, so the search
                    // tab showed as a big rounded
                    // square beside the round home
                    // button before snapping into its
                    // circle (the screenshot report,
                    // 2026-12-24). Updating in the same
                    // cycle as the placement change
                    // means that intermediate shape is
                    // never drawn.
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        accessoryInline = inline
                    }
                }
            }
        }
    }


    // Mac landscape: left sidebar navigation, detail
    // on the right, mini player along the bottom.
    // On macOS 15 (and older Catalyst) there is no
    // system Liquid Glass, so the sidebar, detail and
    // mini player are drawn as separate floating
    // rounded panels inset from the window edges,
    // macOS 26 style, with material + hairline +
    // shadow as the glass fallback. The window's own
    // corners stay the system's.
    private var sidebarChrome: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("LyricFlow")
                        .font(.title2.weight(.bold))
                        .padding(.horizontal, 16)
                        .padding(.top, 20)
                        .padding(.bottom, 12)
                    ForEach(AppTab.allCases, id: \.self) { tab in
                        Button {
                            selection = tab
                        } label: {
                            HStack(spacing: 12) {
                                Group {
                                    if tab == .home {
                                        Image(uiImage: TabGlyphs.home)
                                            .renderingMode(.template)
                                    } else {
                                        Image(systemName: tab.icon)
                                    }
                                }
                                .font(.system(size: 19, weight: .semibold))
                                .frame(width: 28)
                                Text(tab.title)
                                    .font(.system(size: 16, weight: selection == tab ? .semibold : .regular))
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(selection == tab ? accent : Color.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(selection == tab
                                          ? accent.opacity(0.14)
                                          : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 10)
                    }
                    Spacer(minLength: 0)
                    if ProcessInfo.processInfo.isMacCatalystApp {
                    Button {
                        MiniPlayerWindow.open(player: player)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "rectangle.on.rectangle")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(width: 26)
                            Text("ミニプレイヤー")
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 12)
                    }
                }
                .frame(width: 264)
                .background(.ultraThinMaterial,
                            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                }
                .shadow(color: Color.black.opacity(0.14), radius: 18, x: 0, y: 6)


                Group {
                    switch selection {
                    case .home:
                        NavigationStack {
                            HomeView().routedDestinations(tab: .home, router: router)
                        }
                    case .newReleases:
                        NavigationStack {
                            NewReleasesView().routedDestinations(tab: .newReleases, router: router)
                        }
                    case .radio:
                        NavigationStack {
                            RadioView().routedDestinations(tab: .radio, router: router)
                        }
                    case .library:
                        NavigationStack {
                            LibraryView().routedDestinations(tab: .library, router: router)
                        }
                    case .search:
                        NavigationStack {
                            SearchView().routedDestinations(tab: .search, router: router)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .dynamicTypeSize(.xLarge)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                }
                .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 6)

                if showMacLyrics {
                    MacLyricsPanel { showMacLyrics = false }
                        .frame(width: 360)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: showMacLyrics)

            MacPlaybackBar(showLyrics: $showMacLyrics)
        }
        .padding(12)
        .background(
            LinearGradient(
                colors: [Color(.secondarySystemBackground).opacity(0.65),
                         Color(.systemBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing)
            .ignoresSafeArea()
        )
    }

    // iOS 17–25 fallback: hidden native bar + hand-rolled floating chrome.
    private var legacyChrome: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selection) {
                NavigationStack {
                    HomeView().routedDestinations(tab: .home, router: router)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.home)

                NavigationStack {
                    NewReleasesView().routedDestinations(tab: .newReleases, router: router)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.newReleases)

                NavigationStack {
                    RadioView().routedDestinations(tab: .radio, router: router)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.radio)

                NavigationStack {
                    LibraryView().routedDestinations(tab: .library, router: router)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.library)

                NavigationStack {
                    SearchView().routedDestinations(tab: .search, router: router)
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

// MARK: - Mini player content for the iOS 26 tab bar bottom accessory
// The system supplies the glass background; this is only the content row.

@available(iOS 26.0, *)
@available(iOS 26.0, *)
struct MiniPlayerAccessory: View {
    /// Reports the inline (minimized) placement so
    /// the tab bar can give the search tab its
    /// separate role only in the compact row.
    var onInlineChange: (Bool) -> Void = { _ in }
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    /// Inline: the accessory has merged into one row
    /// with the minimized tab bar, so only the artwork,
    /// the title (one line) and play/pause fit.
    private var isInline: Bool { placement == .inline }

    /// The shared marquee cycle for the title and
    /// artist lines: the 1.6s rest plus the longer
    /// line's scroll, so both lines start scrolling
    /// at the same moment on every loop instead of
    /// drifting apart on their own cycles (the
    /// request, 2026-12-25: align the title and
    /// artist scroll start timing). A line that
    /// fits does not scroll and does not hold the
    /// other line back.
    private func marqueeCycleDuration(track: Track, width: CGFloat) -> Double? {
        var lines: [(String, UIFont)] = [
            (track.title, .systemFont(ofSize: 12.5, weight: .semibold))
        ]
        if !track.artist.isEmpty {
            lines.append((track.shownArtist, .systemFont(ofSize: 10)))
        }
        let durations = lines.compactMap { text, font -> Double? in
            let textWidth = (text as NSString).size(withAttributes: [.font: font]).width
            guard textWidth - width > 4 else { return nil }
            return Double(textWidth + 40) / 30.0
        }
        guard let longest = durations.max() else { return nil }
        return 1.6 + longest
    }

    var body: some View {
        content
            .onAppear { onInlineChange(isInline) }
            .onChange(of: placement) { _, _ in onInlineChange(isInline) }
    }

    @ViewBuilder
    private var content: some View {
        if player.currentTrack == nil {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 30.5, height: 30.5)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 16))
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
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)
                .disabled(library.history.isEmpty)
                if !isInline {
                    Image(systemName: "forward.fill")
                        .font(.body)
                        .foregroundStyle(Color.secondary.opacity(0.4))
                        .frame(width: 36, height: 36)
                }
            }
            .padding(.horizontal, 16)
        } else if let track = player.currentTrack {
            HStack(spacing: 10) {
                Group {
                    if let url = player.artworkURL(for: track) {
                        ArtworkImage(url: url) {
                                Color(.secondarySystemBackground)
                        }
                    } else {
                        Color(.secondarySystemBackground)
                            .overlay {
                                Image(systemName: "music.note")
                                    .foregroundStyle(.secondary)
                            }
                    }
                }
                .frame(width: 30.5, height: 30.5)
                .clipShape(RoundedRectangle(cornerRadius: 7))

                // One GeometryReader for both lines,
                // so the title and artist share one
                // viewport width and one marquee
                // cycle and start scrolling together.
                // The title scrolls when it is long
                // instead of truncating with an
                // ellipsis; the artist scrolls the
                // same way when it does not fit, and
                // stands still when it fits.
                GeometryReader { geo in
                    // In the inline placement the
                    // viewport also uses the empty
                    // space before the play glyph
                    // (the row spacing and the button
                    // frame's empty half): without it
                    // "Mrs. GREEN APPLE" was treated
                    // as overflowing even though the
                    // remaining "PLE" had room to sit
                    // in that space (the report,
                    // 2026-12-25). The extended
                    // viewport still ends clear of
                    // the glyph itself.
                    let viewportWidth = geo.size.width + (isInline ? 12 : 0)
                    let cycle = marqueeCycleDuration(track: track, width: viewportWidth)
                    VStack(alignment: .leading, spacing: 0) {
                        MarqueeText(
                            text: track.title,
                            uiFont: .systemFont(ofSize: 12.5, weight: .semibold),
                            color: .primary,
                            height: 15,
                            width: viewportWidth,
                            cycleDuration: cycle
                        )
                        .equatable()
                        if !track.artist.isEmpty {
                            MarqueeText(
                                text: track.shownArtist,
                                uiFont: .systemFont(ofSize: 10),
                                color: .primary,
                                height: 12,
                                width: viewportWidth,
                                cycleDuration: cycle
                            )
                            .equatable()
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: track.artist.isEmpty ? 15 : 27)
                // No Spacer here: the flexible text
                // area already pushes the transport
                // cluster to the right edge, and a
                // Spacer only stole width from the
                // text viewport, making lines that
                // had room scroll anyway.
                // The transport cluster is its own tight
                // HStack: inside the row's spacing-10 stack
                // the three buttons spread too wide (the
                // screenshot: ここちょっと広い).
                HStack(spacing: 2) {
                    if !isInline {
                        Button {
                            player.playPrevious()
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.body)
                                .frame(width: 32, height: 36)
                        }
                        .buttonStyle(.plain)
                    }
                    PlayPauseMorphButton(isPlaying: player.isPlaying, color: colorScheme == .dark ? .white : .black, glyphSize: 20, hitSize: 40) {
                        player.togglePlayPause()
                    }
                    if !isInline {
                        Button {
                            player.playNext()
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.body)
                                .foregroundStyle(player.canPlayNext ? Color.primary : Color.secondary.opacity(0.4))
                                .frame(width: 32, height: 36)
                        }
                        .buttonStyle(.plain)
                        .disabled(!player.canPlayNext)
                    }
                }
            }
            .padding(.horizontal, 16)
            .contentShape(Rectangle())
            .onTapGesture {
                player.isFullPlayerPresented = true
            }
        }
    }
}

// MARK: - Selected tab pill tint

/// Colours the native tab bar's selection pill
/// with the accent colour. Only the indicator
/// behind the selected tab is tinted: the
/// selected glyph and label keep the colour the
/// system gives them, and the unselected tabs
/// are untouched. The appearance is copied from
/// the bar itself so its glass background and
/// item colours stay exactly as they were.
private struct TabBarSelectionPillTint: UIViewRepresentable {
    var accent: Color

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let color = UIColor(accent)
        let coordinator = context.coordinator
        DispatchQueue.main.async { [weak uiView] in
            guard let uiView, let window = uiView.window,
                  let tabBar = Self.tabBar(in: window) else { return }
            coordinator.apply(color, to: tabBar)
        }
    }

    private static func tabBar(in view: UIView) -> UITabBar? {
        if let tabBar = view as? UITabBar { return tabBar }
        for subview in view.subviews {
            if let found = tabBar(in: subview) { return found }
        }
        return nil
    }

    final class Coordinator {
        func apply(_ color: UIColor, to tabBar: UITabBar) {
            guard tabBar.standardAppearance.selectionIndicatorTintColor != color else { return }
            let image = Self.capsuleImage()
            let standard = (tabBar.standardAppearance.copy() as? UITabBarAppearance)
                ?? UITabBarAppearance()
            standard.selectionIndicatorTintColor = color
            standard.selectionIndicatorImage = image
            tabBar.standardAppearance = standard
            if let scrollEdge = tabBar.scrollEdgeAppearance?.copy() as? UITabBarAppearance {
                scrollEdge.selectionIndicatorTintColor = color
                scrollEdge.selectionIndicatorImage = image
                tabBar.scrollEdgeAppearance = scrollEdge
            }
        }

        private static func capsuleImage() -> UIImage {
            let size = CGSize(width: 56, height: 36)
            let renderer = UIGraphicsImageRenderer(size: size)
            let image = renderer.image { _ in
                UIColor.black.setFill()
                UIBezierPath(roundedRect: CGRect(origin: .zero, size: size),
                             cornerRadius: size.height / 2).fill()
            }
            return image.resizableImage(
                withCapInsets: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18),
                resizingMode: .stretch
            ).withRenderingMode(.alwaysTemplate)
        }
    }
}

// MARK: - Floating glass tab bar

struct FloatingTabBar: View {
    @Binding var selection: AppTab
    var accent: Color
    @Environment(\.colorScheme) private var colorScheme

    private var selectedFill: Color {
        accent.opacity(colorScheme == .dark ? 0.30 : 0.18)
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
                        if tab == .home {
                            Image(uiImage: TabGlyphs.home)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 27.3, height: 22)
                        } else {
                            Image(systemName: tab.icon)
                                .font(.system(size: 20))
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(selection == tab ? accent : (colorScheme == .dark ? Color.white : Color.secondary))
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

    private var canOpenStandalone: Bool {
        // The standalone mini player is a second
        // UIWindow, which only becomes a separate
        // window on Mac Catalyst; on iOS/iPad and
        // Designed for iPad on Mac don't offer it.
        ProcessInfo.processInfo.isMacCatalystApp
    }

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
                        Text(track.shownArtist)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 4)
                if canOpenStandalone {
                    Button {
                        MiniPlayerWindow.open(player: player)
                    } label: {
                        Image(systemName: "rectangle.on.rectangle")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .frame(width: 32, height: 36)
                    }
                    .buttonStyle(.plain)
                    .help("ミニプレイヤーを開く")
                }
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
                        .foregroundStyle(player.canPlayNext ? Color.primary : Color.secondary.opacity(0.4))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(!player.canPlayNext)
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
            ArtworkImage(url: url) {
                    Color(.secondarySystemBackground)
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


// MARK: - Mac playback bar

/// Full-width playback bar for the Mac sidebar layout,
/// Apple Music style: artwork/title on the left,
/// transport + seek in the centre, shuffle/repeat/
/// volume/window on the right. The iPhone mini player
/// (MiniPlayerBar) is unchanged. Always visible on
/// Mac, with controls disabled when nothing is loaded.
private struct MacPlaybackBar: View {
    @Binding var showLyrics: Bool
    @EnvironmentObject private var player: PlayerController
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @State private var scrubTime: Double?

    private var accent: Color { AppSettings.accentColor(for: accentName) }
    private var hasTrack: Bool { player.currentTrack != nil }

    var body: some View {
        HStack(spacing: 18) {
            leftGroup
                .frame(width: 280, alignment: .leading)
            centreGroup
                .frame(maxWidth: 620)
            rightGroup
                .frame(width: 320, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.14), radius: 18, x: 0, y: 6)
    }

    private var leftGroup: some View {
        HStack(spacing: 12) {
            artwork
            VStack(alignment: .leading, spacing: 2) {
                Text(player.currentTrack?.title ?? "再生停止中")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(player.currentTrack?.shownArtist ?? "LyricFlow")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if hasTrack { player.isFullPlayerPresented = true }
        }
        .help("プレイヤーを開く")
    }

    @ViewBuilder
    private var artwork: some View {
        Group {
            if let track = player.currentTrack,
               let url = player.artworkURL(for: track) {
                ArtworkImage(url: url) {
                    Color(.secondarySystemBackground)
                }
            } else {
                Color(.secondarySystemBackground)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 20))
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(width: 54, height: 54)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var centreGroup: some View {
        VStack(spacing: 2) {
            HStack(spacing: 26) {
                Button { player.playPrevious() } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 20))
                        .frame(width: 40, height: 36)
                }
                .disabled(!hasTrack)
                .help("前の曲")
                Button { player.togglePlayPause() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 30))
                        .frame(width: 48, height: 40)
                }
                .disabled(!hasTrack)
                .help(player.isPlaying ? "一時停止" : "再生")
                Button { player.playNext() } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(player.canPlayNext ? Color.primary : Color.secondary.opacity(0.4))
                        .frame(width: 40, height: 36)
                }
                .disabled(!player.canPlayNext)
                .help("次の曲")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
            StandaloneSeekBar(clock: player.clock,
                              duration: player.duration,
                              scrubTime: $scrubTime) { target in
                player.seek(to: target)
            }
        }
    }

    private var rightGroup: some View {
        HStack(spacing: 14) {
            Button { player.toggleShuffle() } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(player.shuffleEnabled ? accent : Color.secondary)
                    .frame(width: 34, height: 34)
            }
            .help("シャッフル")
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { showLyrics.toggle() }
            } label: {
                Image(systemName: showLyrics ? "quote.bubble.fill" : "quote.bubble")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(showLyrics ? accent : Color.secondary)
                    .frame(width: 34, height: 34)
            }
            .disabled(!hasTrack)
            .help("歌詞")
            Button { player.cycleRepeat() } label: {
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(player.repeatMode != .off ? accent : Color.secondary)
                    .frame(width: 34, height: 34)
            }
            .help("リピート")
            HStack(spacing: 6) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Slider(value: Binding(get: { player.outputVolume },
                                      set: { player.setOutputVolume($0) }),
                       in: 0...1)
                    .frame(width: 96)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            if ProcessInfo.processInfo.isMacCatalystApp {
                Button { MiniPlayerWindow.open(player: player) } label: {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 34, height: 34)
                }
                .help("ミニプレイヤーを開く")
            }
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Mac lyrics side panel

/// Apple Music style lyrics panel for the Mac
/// layout: toggled from the lyrics button in the
/// bottom playback bar, it slides in at the right
/// edge instead of opening the full player.
/// Monochrome only — white background in light
/// mode, matching dark background in dark mode,
/// primary/secondary text, no artwork colours.
private struct MacLyricsPanel: View {
    var onClose: () -> Void
    @EnvironmentObject private var player: PlayerController
    @ObservedObject private var customLyrics = CustomLyricsStore.shared
    @State private var state: LyricsLoadState = .loading

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("歌詞")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
                Button { onClose() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 30)
                        .background(Color.primary.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .help("歌詞を閉じる")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 10)

            content
        }
        .frame(maxHeight: .infinity)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 6)
        .task(id: player.currentTrack?.videoId) {
            await load()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            VStack(spacing: 12) {
                ProgressView()
                Text("歌詞を読み込んでいます")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            Text("歌詞が見つかりませんでした")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let result):
            if let lines = result.syncedLines, !lines.isEmpty {
                // The same hand-made corrections as the
                // full player: deleted lines gone,
                // corrected text in place.
                VStack(spacing: 0) {
                    MacSyncedLyrics(lines: customLyrics.applied(
                        lines: lines,
                        videoId: player.currentTrack?.videoId ?? "").lines)
                    if result.hasLrcRedParts {
                        HStack(spacing: 6) {
                            Text("パート情報:")
                            Link("lrc.red", destination: URL(string: "https://lrc.red")!)
                                .underline()
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                    }
                }
            } else if let plain = result.plainLines, !plain.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(Array(plain.enumerated()), id: \.offset) { _, line in
                            Text(line.isEmpty ? " " : line)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.primary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
            } else {
                Text("歌詞が見つかりませんでした")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func load() async {
        guard let track = player.currentTrack else {
            state = .failed("no track")
            return
        }
        state = .loading
        do {
            let result = try await LyricsClient.shared.fetchLyrics(for: track)
            if player.currentTrack?.videoId == track.videoId {
                state = .loaded(result)
            }
            // Part data lands after the lyrics are
            // shown, exactly as in the full player.
            if let merged = await LyricsClient.shared.applyLrcRedParts(to: result, track: track) {
                LyricsClient.shared.storeInCache(merged, for: track)
                if player.currentTrack?.videoId == track.videoId {
                    state = .loaded(merged)
                }
            }
        } catch {
            if player.currentTrack?.videoId == track.videoId {
                state = .failed(error.localizedDescription)
            }
        }
    }
}

/// Synced lines for the Mac panel: current line in
/// full primary, the rest dimmed, auto-scrolling
/// to keep the current line near the top third.
/// Tapping a line seeks to it.
private struct MacSyncedLyrics: View {
    var lines: [LyricLine]
    @EnvironmentObject private var player: PlayerController
    @ObservedObject private var clockHolder = MacClockHolder.shared

    private var currentIndex: Int {
        let t = player.clock.currentTime
        var idx = 0
        for (i, line) in lines.enumerated() where line.time <= t {
            idx = i
        }
        return idx
    }

    /// Lines still singing while a later line has
    /// started (overlapping lines): lit alongside
    /// the current line until their measured sung
    /// end -- a hand-set end or the syllable
    /// timing's end -- passes, matching the phone
    /// scroller.
    private var overlappingIndices: Set<Int> {
        let t = player.clock.currentTime
        var result: Set<Int> = []
        for (i, line) in lines.enumerated() {
            let end = line.endTime
                ?? line.syllables?.last.map { $0.time + $0.duration }
            guard let end, line.time <= t, end > t else { continue }
            if lines.indices.contains(where: {
                $0 > i && lines[$0].time < end && lines[$0].time <= t
            }) {
                result.insert(i)
            }
        }
        return result
    }

    /// Where the panel scrolls to: while an
    /// overlap runs it stays on the earliest
    /// overlapping line -- no scroll for the
    /// whole overlap, matching the phone -- and
    /// only travels on to the current line once
    /// that line's sung end passes and the
    /// overlap clears. A chain of overlaps steps
    /// one line at a time as each clears.
    private var scrollIndex: Int {
        if let earliest = overlappingIndices.min(),
           earliest < currentIndex {
            return earliest
        }
        return currentIndex
    }

    /// Same part alignment as the phone scroller,
    /// left or right only and never centre: first
    /// singer left, second right, further singers
    /// in turn, a group or other part (the chorus)
    /// opposite the singer before it, no part data
    /// left. The sides come from the shared
    /// `partSides` over the whole song.
    private func partAlignment(at position: Int,
                               sides: [LyricPartSide]) -> HorizontalAlignment {
        guard sides.indices.contains(position) else { return .leading }
        return sides[position] == .trailing ? .trailing : .leading
    }

    var body: some View {
        let overlapping = overlappingIndices
        let sides = lines.partSides
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        Text(line.text.isEmpty ? "…" : line.text)
                            .font(.system(size: line.isBackground ? 18 : 22, weight: .bold))
                            .multilineTextAlignment(partAlignment(at: i, sides: sides) == .trailing ? .trailing : .leading)
                            .foregroundStyle(i == currentIndex
                                             || overlapping.contains(i)
                                             ? Color.primary
                                             : Color.primary.opacity(0.32))
                            .opacity(line.isBackground ? 0.72 : 1)
                            .frame(maxWidth: .infinity,
                                   alignment: partAlignment(at: i, sides: sides) == .trailing ? .trailing : .leading)
                            .contentShape(Rectangle())
                            .onTapGesture { player.seek(to: line.time) }
                            .id(i)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
            }
            .onChange(of: scrollIndex) { _, idx in
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo(idx, anchor: UnitPoint(x: 0.5, y: 0.3))
                }
            }
            .onAppear {
                proxy.scrollTo(scrollIndex, anchor: UnitPoint(x: 0.5, y: 0.3))
            }
        }
        .onAppear { clockHolder.attach(player.clock) }
    }
}

/// Bridges the player's clock into view updates for
/// the Mac lyrics panel without re-rendering the
/// whole sidebar layout on every tick.
@MainActor
private final class MacClockHolder: ObservableObject {
    static let shared = MacClockHolder()
    private var cancellable: AnyCancellable?
    private weak var clock: PlaybackClock?

    func attach(_ clock: PlaybackClock) {
        guard self.clock !== clock else { return }
        self.clock = clock
        cancellable = clock.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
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
/// finger. With the offset here, a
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


// MARK: - Standalone mini player window (Mac Catalyst)

/// SwiftUI's auxiliary `Window` scene is unavailable
/// in the iOS SDK even for Mac Catalyst targets, so
/// the standalone mini player is a plain second
/// UIWindow in the current scene instead. On Mac
/// Catalyst each UIWindow is its own window; the
/// window is kept alive here and re-focused on
/// repeat taps instead of stacking duplicates.
@MainActor
enum MiniPlayerWindow {
    private static var window: UIWindow?

    static func open(player: PlayerController) {
        guard ProcessInfo.processInfo.isMacCatalystApp else { return }
        if let window {
            window.makeKeyAndVisible()
            return
        }
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
                ?? scenes.first else { return }
        let hosting = UIHostingController(
            rootView: StandaloneMiniPlayerView()
                .environmentObject(player))
        hosting.preferredContentSize = CGSize(width: 320, height: 440)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = hosting
        window.windowLevel = .normal
        self.window = window
        window.makeKeyAndVisible()
    }
}

// MARK: - Standalone mini player window (Mac / iPad)

struct StandaloneMiniPlayerView: View {
    @EnvironmentObject private var player: PlayerController
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @State private var scrubTime: Double?

    private var accent: Color { AppSettings.accentColor(for: accentName) }

    var body: some View {
        VStack(spacing: 14) {
            artwork
            VStack(spacing: 3) {
                Text(player.currentTrack?.title ?? "再生停止中")
                    .font(.headline)
                    .lineLimit(1)
                Text(player.currentTrack?.shownArtist ?? "LyricFlow")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)

            StandaloneSeekBar(clock: player.clock,
                              duration: player.duration,
                              scrubTime: $scrubTime) { target in
                player.seek(to: target)
            }

            HStack(spacing: 28) {
                Button { player.playPrevious() } label: {
                    Image(systemName: "backward.fill").font(.title2)
                }
                .disabled(player.currentTrack == nil)
                Button { player.togglePlayPause() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 34))
                }
                .disabled(player.currentTrack == nil)
                Button { player.playNext() } label: {
                    Image(systemName: "forward.fill").font(.title2)
                }
                .disabled(!player.canPlayNext)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)

            HStack(spacing: 8) {
                Image(systemName: "speaker.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: Binding(get: { player.outputVolume },
                                      set: { player.setOutputVolume($0) }),
                       in: 0...1)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.16), radius: 18, x: 0, y: 6)
        .padding(10)
        .frame(width: 320)
        .tint(accent)
        .preferredColorScheme(AppSettings.colorScheme(for: appearanceMode))
    }

    @ViewBuilder
    private var artwork: some View {
        Group {
            if let track = player.currentTrack,
               let url = player.artworkURL(for: track) {
                ArtworkImage(url: url) {
                    Color(.secondarySystemBackground)
                }
            } else {
                Color(.secondarySystemBackground)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 44))
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(width: 240, height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 5)
    }
}

private struct StandaloneSeekBar: View {
    @ObservedObject var clock: PlaybackClock
    var duration: Double
    @Binding var scrubTime: Double?
    var onSeek: (Double) -> Void

    var body: some View {
        VStack(spacing: 2) {
            Slider(value: Binding(get: { scrubTime ?? clock.currentTime },
                                  set: { scrubTime = $0 }),
                   in: 0...max(duration, 1)) { editing in
                if !editing, let target = scrubTime {
                    onSeek(target)
                    scrubTime = nil
                }
            }
            .disabled(duration <= 0)
            HStack {
                Text(format(scrubTime ?? clock.currentTime))
                Spacer()
                Text("-" + format(max(duration - (scrubTime ?? clock.currentTime), 0)))
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private func format(_ seconds: Double) -> String {
        let total = max(Int(seconds.rounded()), 0)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
