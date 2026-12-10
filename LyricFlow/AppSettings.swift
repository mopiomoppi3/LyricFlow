import SwiftUI
import Combine

enum AppSettings {
    static let fontSizeKey = "lyricsFontSize"
    static let fontWeightKey = "lyricsFontWeight"
    static let showProviderKey = "showLyricsProvider"
    static let offsetKey = "lyricsOffset"
    static let accentKey = "accentColorName"
    static let appearanceKey = "appearanceMode"
    static let soundCheckKey = "soundCheckEnabled"
    static let providerKey = "lyricsProvider"
    static let airPodsNameKey = "airPodsName"
    static let routeNameVisibleKey = "routeNameVisible"
    static let crossfadeSecondsKey = "crossfadeSeconds"
    static let showDotsKey = "showInterludeDots"

    /// Clears the disposable caches: the URL cache
    /// (artwork and page downloads) and the scraped
    /// info caches (artist info, composer lookups,
    /// MV-type / album-version lookups). Library,
    /// favourites and per-track lyrics settings are
    /// user data and are NOT touched.
    static func clearCaches() {
        URLCache.shared.removeAllCachedResponses()
        let defaults = UserDefaults.standard
        let prefixes = ["amArtistInfo5:", "amComposer1:", "jlComposer2:", "mbComposer2:", "mvType:", "atvVersion:"]
        for key in defaults.dictionaryRepresentation().keys
        where prefixes.contains(where: { key.hasPrefix($0) }) {
            defaults.removeObject(forKey: key)
        }
        defaults.removeObject(forKey: "lyricsPlusLastGoodMirror")
    }

    /// Current size of the disposable caches, for
    /// the Settings row (the user's request,
    /// 2026-12-10). The URL cache is the bulk of
    /// it; the scraped-info entries in UserDefaults
    /// are a few KB and not counted.
    static func formattedCacheSize() -> String {
        let bytes = URLCache.shared.currentDiskUsage + URLCache.shared.currentMemoryUsage
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
    static let airpodsIconKey = "airpodsIconChoice"

    /// The AirPods icon choices for the player's
    /// route button (the user's request, 2026-12-10):
    /// stored id, settings label, SF Symbol name.
    static let airpodsIconOptions: [(id: String, label: String, symbol: String)] = [
        ("pro1", "AirPods Pro（第1世代）", "airpods.pro.gen1"),
        ("pro2", "AirPods Pro（第2世代）", "airpods.pro.gen2"),
        ("pro3", "AirPods Pro（第3世代）", "airpods.pro.gen3"),
        ("gen12", "AirPods（第1・2世代）", "airpods"),
        ("gen3", "AirPods（第3世代）", "airpods.gen3"),
        ("gen4", "AirPods（第4世代）", "airpods.gen4")
    ]

    static func airpodsSymbol(for id: String) -> String {
        airpodsIconOptions.first { $0.id == id }?.symbol ?? "airpods.pro.gen1"
    }

    static let accentNames: [String] = ["red", "orange", "pink", "purple", "blue", "green", "monochrome"]

    static func accentColor(for name: String) -> Color {
        switch name {
        case "orange": return .orange
        case "pink": return .pink
        case "purple": return .purple
        case "blue": return .blue
        case "green": return .green
        case "monochrome": return .primary
        default: return .red
        }
    }

    static func accentLabel(for name: String) -> String {
        switch name {
        case "orange": return "オレンジ"
        case "pink": return "ピンク"
        case "purple": return "パープル"
        case "blue": return "ブルー"
        case "green": return "グリーン"
        case "monochrome": return "モノクロ"
        default: return "レッド"
        }
    }

    static func colorScheme(for mode: String) -> ColorScheme? {
        switch mode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    static func fontWeight(for name: String) -> Font.Weight {
        switch name {
        case "regular": return .semibold // legacy tag: the old picker's 標準 stored "regular"; the standard IS semibold
        case "medium": return .medium
        case "bold": return .bold
        case "heavy": return .heavy
        default: return .semibold
        }
    }
}

/// In-app error log: stream attempts, download results and playback
/// failures are recorded with timestamps so a failure on device can be
/// read back in full from Settings (and copied out).
enum AppLog {
    private static let key = "appErrorLog"

    static func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm:ss"
        var entries = UserDefaults.standard.stringArray(forKey: key) ?? []
        entries.append("[\(formatter.string(from: Date()))] \(message)")
        if entries.count > 300 { entries.removeFirst(entries.count - 300) }
        UserDefaults.standard.set(entries, forKey: key)
    }

    static var text: String {
        let entries = UserDefaults.standard.stringArray(forKey: key) ?? []
        return entries.isEmpty ? "ログはまだありません" : entries.joined(separator: "\n")
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// Per-track lyrics preferences (the user's request,
/// 2026-12-09): the best provider differs by song, and
/// some songs need their own timing nudge, so a track
/// can carry its own provider choice and timing offset,
/// saved across launches. Anything unset falls back to
/// the global Settings values.
final class LyricsPrefsStore: ObservableObject {
    static let shared = LyricsPrefsStore()

    struct Entry: Codable {
        var provider: String?
        var offset: Double?
    }

    @Published private(set) var entries: [String: Entry] = [:]

    private static let defaultsKey = "lyricTrackPrefs.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) {
            entries = decoded
        }
    }

    func provider(for videoId: String) -> String? {
        entries[videoId]?.provider
    }

    func offset(for videoId: String) -> Double? {
        entries[videoId]?.offset
    }

    func setProvider(_ provider: String?, for videoId: String) {
        var entry = entries[videoId] ?? Entry()
        entry.provider = provider
        store(entry, for: videoId)
    }

    func setOffset(_ offset: Double?, for videoId: String) {
        var entry = entries[videoId] ?? Entry()
        entry.offset = offset
        store(entry, for: videoId)
    }

    func clear(for videoId: String) {
        entries.removeValue(forKey: videoId)
        persist()
    }

    func clearAll() {
        entries = [:]
        persist()
    }

    private func store(_ entry: Entry, for videoId: String) {
        if entry.provider == nil && entry.offset == nil {
            entries.removeValue(forKey: videoId)
        } else {
            entries[videoId] = entry
        }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}
