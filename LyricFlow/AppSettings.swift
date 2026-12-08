import SwiftUI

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
