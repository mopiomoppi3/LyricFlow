import SwiftUI
import UIKit
import Combine
import Network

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
    static let audioQualityKey = "audioQuality"
    static let audioQualityWifiKey = "audioQualityWifi"
    static let audioQualityCellularKey = "audioQualityCellular"
    static let geminiApiKeyKey = "geminiApiKey"
    static let lastfmApiKeyKey = "lastfmApiKey"
    static let geminiModelKey = "geminiModel"
    static let geminiDefaultModel = "gemini-3.5-flash-lite"

    private static var pathMonitor: NWPathMonitor?
    private static var isCellular = false

    /// Audio quality for the current connection:
    /// separate Wi-Fi and cellular settings.
    static func currentAudioQuality() -> String {
        if pathMonitor == nil {
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { path in
                isCellular = path.usesInterfaceType(.cellular)
            }
            monitor.start(queue: DispatchQueue(label: "lyricflow.path"))
            pathMonitor = monitor
        }
        let defaults = UserDefaults.standard
        if isCellular {
            return defaults.string(forKey: audioQualityCellularKey)
                ?? defaults.string(forKey: audioQualityKey) ?? "standard"
        }
        return defaults.string(forKey: audioQualityWifiKey)
            ?? defaults.string(forKey: audioQualityKey) ?? "high"
    }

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
    /// the Settings row (the request,
    ///). The URL cache is the bulk of
    /// it; the scraped-info entries in UserDefaults
    /// are a few KB and not counted.
    static func formattedCacheSize() -> String {
        let bytes = URLCache.shared.currentDiskUsage + URLCache.shared.currentMemoryUsage
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
    static let airpodsIconKey = "airpodsIconChoice"

    /// The AirPods icon choices for the player's
    /// route button:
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
    private static let lock = NSLock()

    static func log(_ message: String) {
        // Called from playback, lyrics, motion and
        // separation tasks at once; the read-modify-
        // write of the entries array must not race.
        lock.lock()
        defer { lock.unlock() }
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

/// Per-track lyrics preferences (the request,
///): the best provider differs by song, and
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

    func applyBackup(_ newEntries: [String: Entry]) {
        entries = newEntries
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


/// The user's own photo for the account icon at
/// the top right of every tab (the request,
/// 2026-12-22). The cropped square image lives in
/// Application Support so it survives updates and
/// relaunches; while one is set it wins over the
/// YouTube account photo and the grey default.
final class CustomAccountIconStore: ObservableObject {
    static let shared = CustomAccountIconStore()

    @Published private(set) var image: UIImage?

    private static var fileURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory,
                                 in: .userDomainMask).first?
            .appendingPathComponent("LyricFlow", isDirectory: true)
            .appendingPathComponent("custom-account-icon.jpg")
    }

    private init() {
        if let url = Self.fileURL,
           let data = try? Data(contentsOf: url) {
            image = UIImage(data: data)
        }
    }

    var jpegData: Data? {
        image?.jpegData(compressionQuality: 0.9)
    }

    func set(_ newImage: UIImage) {
        image = newImage
        guard let url = Self.fileURL,
              let data = newImage.jpegData(compressionQuality: 0.9) else { return }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    func setFromBackupData(_ data: Data) {
        guard let decoded = UIImage(data: data) else { return }
        set(decoded)
    }

    func clear() {
        image = nil
        if let url = Self.fileURL {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

// MARK: - Data backup (migration)

/// The library portion of a backup file.
struct LibraryBackup: Codable {
    var history: [Track]
    var favorites: [Track]
    var favoriteArtists: [FavoriteArtist]
    var favoriteAlbums: [ReleaseItem]
    var userPlaylists: [UserPlaylist]
    var playLog: [PlayRecord]
    /// Optional so backups written before pinned
    /// songs existed still import.
    var pinnedTracks: [Track]? = nil
}

/// The Settings values of a backup file. Every
/// field is optional so a backup written by a
/// version with fewer settings still imports.
struct SettingsBackup: Codable {
    var lyricsFontSize: Double?
    var lyricsFontWeight: String?
    var showLyricsProvider: Bool?
    var lyricsOffset: Double?
    var accentColorName: String?
    var appearanceMode: String?
    var soundCheckEnabled: Bool?
    var lyricsProvider: String?
    var airPodsName: String?
    var routeNameVisible: Bool?
    var crossfadeSeconds: Double?
    var showInterludeDots: Bool?
    var airpodsIconChoice: String?
}

/// One JSON file carrying everything needed to
/// move to a fresh install (the request,
///, ahead of the bundle-id change):
/// library, search history, settings, per-track
/// lyrics settings and the YouTube session. The
/// session cookies make the file a credential —
/// Settings warns not to share it.
struct LyricFlowBackup: Codable {
    var version: Int = 1
    var exportedAt: Date
    var library: LibraryBackup
    var searchHistory: [Track]
    var settings: SettingsBackup
    var lyricsPrefs: [String: LyricsPrefsStore.Entry]?
    /// Hand-written translations, keyed by videoId
    /// then line text. Optional so backups written
    /// before they existed still import.
    var manualTranslations: [String: [String: String]]?
    /// Hand-made synced-lyrics corrections, keyed by
    /// videoId then line key. Optional so backups
    /// written before they existed still import.
    var customLyrics: [String: [String: CustomLyricEdit]]?
    var youTubeCookies: [String: String]?
    var youTubeAccountName: String?
    var youTubeAvatarURL: String?
    /// The custom account-icon photo (JPEG, base64).
    /// Optional so backups written before it existed
    /// still import; a backup without one leaves the
    /// current photo untouched.
    var customAccountIconJPEGBase64: String?
}

enum BackupManager {
    static func makeBackupData(library: LibraryStore) -> Data? {
        let defaults = UserDefaults.standard
        func double(_ key: String) -> Double? {
            defaults.object(forKey: key) as? Double
        }
        func bool(_ key: String) -> Bool? {
            defaults.object(forKey: key) as? Bool
        }
        let backup = LyricFlowBackup(
            exportedAt: Date(),
            library: library.backupSnapshot,
            searchHistory: SearchHistoryStore.shared.tracks,
            settings: SettingsBackup(
                lyricsFontSize: double(AppSettings.fontSizeKey),
                lyricsFontWeight: defaults.string(forKey: AppSettings.fontWeightKey),
                showLyricsProvider: bool(AppSettings.showProviderKey),
                lyricsOffset: double(AppSettings.offsetKey),
                accentColorName: defaults.string(forKey: AppSettings.accentKey),
                appearanceMode: defaults.string(forKey: AppSettings.appearanceKey),
                soundCheckEnabled: bool(AppSettings.soundCheckKey),
                lyricsProvider: defaults.string(forKey: AppSettings.providerKey),
                airPodsName: defaults.string(forKey: AppSettings.airPodsNameKey),
                routeNameVisible: bool(AppSettings.routeNameVisibleKey),
                crossfadeSeconds: double(AppSettings.crossfadeSecondsKey),
                showInterludeDots: bool(AppSettings.showDotsKey),
                airpodsIconChoice: defaults.string(forKey: AppSettings.airpodsIconKey)
            ),
            lyricsPrefs: LyricsPrefsStore.shared.entries,
            manualTranslations: ManualTranslationStore.shared.entries,
            customLyrics: CustomLyricsStore.shared.entries,
            youTubeCookies: YouTubeAuth.shared.cookiesForBackup.isEmpty
                ? nil : YouTubeAuth.shared.cookiesForBackup,
            youTubeAccountName: YouTubeAuth.shared.accountName,
            youTubeAvatarURL: YouTubeAuth.shared.avatarURL?.absoluteString,
            customAccountIconJPEGBase64:
                CustomAccountIconStore.shared.jpegData?.base64EncodedString()
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(backup)
    }

    /// Writes the backup to a temporary file for
    /// the share sheet; returns its URL.
    static func makeBackupFile(library: LibraryStore) -> URL? {
        guard let data = makeBackupData(library: library) else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        let name = "LyricFlow-backup-\(formatter.string(from: Date())).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func decodeBackup(_ data: Data) -> LyricFlowBackup? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(LyricFlowBackup.self, from: data)
    }

    /// Replaces the current data with the backup's.
    static func apply(_ backup: LyricFlowBackup, library: LibraryStore) {
        library.applyBackup(backup.library)
        SearchHistoryStore.shared.applyBackup(backup.searchHistory)
        let defaults = UserDefaults.standard
        let s = backup.settings
        if let v = s.lyricsFontSize { defaults.set(v, forKey: AppSettings.fontSizeKey) }
        if let v = s.lyricsFontWeight { defaults.set(v, forKey: AppSettings.fontWeightKey) }
        if let v = s.showLyricsProvider { defaults.set(v, forKey: AppSettings.showProviderKey) }
        if let v = s.lyricsOffset { defaults.set(v, forKey: AppSettings.offsetKey) }
        if let v = s.accentColorName { defaults.set(v, forKey: AppSettings.accentKey) }
        if let v = s.appearanceMode { defaults.set(v, forKey: AppSettings.appearanceKey) }
        if let v = s.soundCheckEnabled { defaults.set(v, forKey: AppSettings.soundCheckKey) }
        if let v = s.lyricsProvider { defaults.set(v, forKey: AppSettings.providerKey) }
        if let v = s.airPodsName { defaults.set(v, forKey: AppSettings.airPodsNameKey) }
        if let v = s.routeNameVisible { defaults.set(v, forKey: AppSettings.routeNameVisibleKey) }
        if let v = s.crossfadeSeconds { defaults.set(v, forKey: AppSettings.crossfadeSecondsKey) }
        if let v = s.showInterludeDots { defaults.set(v, forKey: AppSettings.showDotsKey) }
        if let v = s.airpodsIconChoice { defaults.set(v, forKey: AppSettings.airpodsIconKey) }
        if let prefs = backup.lyricsPrefs {
            LyricsPrefsStore.shared.applyBackup(prefs)
        }
        if let manual = backup.manualTranslations {
            ManualTranslationStore.shared.applyBackup(manual)
        }
        if let custom = backup.customLyrics {
            CustomLyricsStore.shared.applyBackup(custom)
        }
        if let encoded = backup.customAccountIconJPEGBase64,
           let data = Data(base64Encoded: encoded) {
            CustomAccountIconStore.shared.setFromBackupData(data)
        }
        if let cookies = backup.youTubeCookies, !cookies.isEmpty {
            YouTubeAuth.shared.save(cookies: cookies)
            YouTubeAuth.shared.setAccount(
                name: backup.youTubeAccountName,
                avatar: backup.youTubeAvatarURL.flatMap(URL.init(string:)))
        }
    }
}
