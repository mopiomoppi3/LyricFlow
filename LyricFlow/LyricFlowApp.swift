import SwiftUI
import UserNotifications
#if os(iOS) && !targetEnvironment(macCatalyst)
import BackgroundTasks
#endif

@main
struct LyricFlowApp: App {
    @StateObject private var player = PlayerController()
    @StateObject private var library = LibraryStore()
    @State private var pendingBackup: LyricFlowBackup?
    @State private var importMessage: String?
    @State private var availableUpdate: UpdateChecker.Release?
    @State private var lastAlertedUpdateVersion: String?
    @State private var seasonalGreeting: SeasonalGreeting?
    @AppStorage(SeasonalGreeting.enabledKey) private var seasonalEnabled: Bool = true
    @AppStorage(SeasonalGreeting.snowEnabledKey) private var snowEnabled: Bool = true
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        // Artwork is all AsyncImage over the shared
        // URLCache, whose default capacity evicts
        // thumbnails almost immediately in a long list;
        // every scroll back then refetched (and any
        // transient failure stuck as a grey box).
        URLCache.shared = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .onOpenURL { url in
                    // Only file URLs are backup imports.
                    // SideStore/AltStore's Open button
                    // launches the app through the
                    // sidestore-<bundle-id>:// (or
                    // altstore-…) scheme they embed at
                    // resign time; treating that scheme
                    // URL as a backup file made every
                    // Open from SideStore show the
                    // "couldn't read this file" alert.
                    guard url.isFileURL else { return }
                    // A backup file shared to the app:
                    // decode it and ask before replacing
                    // the current data, same as the
                    // Settings import.
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let data = try? Data(contentsOf: url)
                    // The copy iOS put in the app's Inbox
                    // contains login credentials; don't
                    // leave it lying around.
                    try? FileManager.default.removeItem(at: url)
                    if let data, let backup = BackupManager.decodeBackup(data) {
                        pendingBackup = backup
                    } else {
                        importMessage = "このファイルは読み込めませんでした。LyricFlowの書き出しファイルを選んでください。"
                    }
                }
                .confirmationDialog("現在のデータを置き換えますか？",
                                    isPresented: Binding(get: { pendingBackup != nil },
                                                         set: { if !$0 { pendingBackup = nil } }),
                                    titleVisibility: .visible) {
                    Button("置き換える", role: .destructive) {
                        if let backup = pendingBackup {
                            BackupManager.apply(backup, library: library)
                            importMessage = "読み込みが完了しました。反映されない設定がある場合は、アプリを再起動してください。"
                        }
                        pendingBackup = nil
                    }
                    Button("キャンセル", role: .cancel) { pendingBackup = nil }
                } message: {
                    Text("ライブラリ、設定、YouTubeログインがファイルの内容に置き換わります。")
                }
                .alert("データ", isPresented: Binding(get: { importMessage != nil },
                                                     set: { if !$0 { importMessage = nil } })) {
                    Button("OK", role: .cancel) { importMessage = nil }
                } message: {
                    Text(importMessage ?? "")
                }
                // On a background view so it cannot clash
                // with the data alert above (SwiftUI only
                // honours one alert per view).
                .background {
                    Color.clear.alert("アップデートがあります",
                       isPresented: Binding(get: { availableUpdate != nil },
                                            set: { if !$0 { availableUpdate = nil } })) {
                    Button("アップデート") {
                        if let url = availableUpdate?.url { openURL(url) }
                        availableUpdate = nil
                    }
                    Button("あとで", role: .cancel) { availableUpdate = nil }
                    Button("このバージョンをスキップ") {
                        if let version = availableUpdate?.version {
                            UserDefaults.standard.set(version, forKey: UpdateChecker.skippedVersionKey)
                        }
                        availableUpdate = nil
                    }
                } message: {
                    Text(availableUpdate.map {
                        "LyricFlow v\($0.version) が公開されています。SideStoreでアップデートするか、リリースページからIPAをダウンロードしてください。"
                    } ?? "")
                    }
                }
                .overlay(alignment: .top) {
                    if let greeting = seasonalGreeting {
                        SeasonalGreetingCard(greeting: greeting) {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                seasonalGreeting = nil
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .task(id: greeting.id) {
                            // Fades on its own after a few
                            // seconds; a tap dismisses it
                            // sooner. Either way it is
                            // marked shown for the day, so
                            // it never nags twice.
                            try? await Task.sleep(for: .seconds(5))
                            guard !Task.isCancelled else { return }
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                seasonalGreeting = nil
                            }
                        }
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: seasonalGreeting)
                .overlay {
                    if seasonalEnabled, snowEnabled, SeasonalGreeting.isChristmas {
                        ChristmasDecorationView(active: scenePhase == .active,
                                                playerPresented: player.isFullPlayerPresented)
                            .allowsHitTesting(false)
                            .ignoresSafeArea()
                    }
                }
                .onChange(of: availableUpdate == nil) { _, cleared in
                    // The greeting waits behind the
                    // update alert instead of stacking
                    // on top of it.
                    if cleared { maybeShowSeasonalGreeting() }
                }
                .task {
                    // On 24-25 December the default
                    // icon becomes the Christmas icon
                    // by itself; after the season it
                    // goes back. Custom icons are
                    // never touched.
                    ChristmasIconAutoSwitch.applyIfNeeded()
                    // Refresh the account name/avatar
                    // on every launch: the one fetch
                    // right after login can fail, and
                    // without a retry the tab icons
                    // stay on the grey default forever
                    await InnertubeClient.shared.fetchYouTubeAccount()
                    // First launch with the notification
                    // toggle on (its default) asks for
                    // permission once; after that the
                    // system remembers the answer.
                    await UpdateChecker.requestNotificationAuthorizationIfNeeded()
                    UpdateChecker.scheduleBackgroundCheck()
                    if let update = await UpdateChecker.checkForUpdate() {
                        lastAlertedUpdateVersion = update.version
                        availableUpdate = update
                    } else {
                        // A short beat so the card slides
                        // in over a settled first screen
                        // rather than during launch.
                        try? await Task.sleep(for: .seconds(0.6))
                        maybeShowSeasonalGreeting()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        // The date may have rolled into
                        // or out of Christmas while the
                        // app sat in the background.
                        ChristmasIconAutoSwitch.applyIfNeeded()
                        // Returning to the app re-checks
                        // (throttled inside), so a release
                        // published while the app sat in
                        // the background is noticed without
                        // a relaunch. The same version is
                        // not alerted twice in one session:
                        // "あとで" means later, not every
                        // time the app comes forward.
                        Task {
                            if let update = await UpdateChecker.checkForUpdateOnForegroundReturn(),
                               update.version != lastAlertedUpdateVersion {
                                lastAlertedUpdateVersion = update.version
                                availableUpdate = update
                            } else if availableUpdate == nil {
                                // Coming back on a greeting
                                // day (the app sat in the
                                // background overnight)
                                // still gets the card.
                                maybeShowSeasonalGreeting()
                            }
                        }
                    } else if phase == .background {
                        UpdateChecker.scheduleBackgroundCheck()
                    }
                }
        }

    }

    /// Shows today's seasonal greeting card, once per
    /// day, when the date calls for one and nothing
    /// modal is already up. The shown date is stored
    /// so relaunching the same day stays quiet.
    private func maybeShowSeasonalGreeting() {
        guard SeasonalGreeting.enabled,
              availableUpdate == nil,
              pendingBackup == nil,
              importMessage == nil,
              seasonalGreeting == nil,
              let greeting = SeasonalGreeting.forToday()
        else { return }
        let today = SeasonalGreeting.todayKey()
        guard UserDefaults.standard.string(forKey: SeasonalGreeting.lastShownDayKey) != today
        else { return }
        UserDefaults.standard.set(today, forKey: SeasonalGreeting.lastShownDayKey)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            seasonalGreeting = greeting
        }
    }
}

/// A small seasonal hello on the days that call for
/// one: Christmas Eve and Christmas Day, and the
/// first three days of the new year, by the device's
/// local calendar. Shown as a card that slides in at
/// the top of the screen once a day and leaves on a
/// tap or after a few seconds.
enum SeasonalGreeting: Identifiable, Equatable {
    case christmasEve
    case christmas
    case newYear

    var id: String {
        switch self {
        case .christmasEve: return "christmasEve"
        case .christmas: return "christmas"
        case .newYear: return "newYear"
        }
    }

    var title: String {
        switch self {
        case .christmasEve, .christmas: return "メリークリスマス"
        case .newYear: return "あけましておめでとうございます"
        }
    }

    var message: String {
        switch self {
        case .christmasEve: return "素敵なクリスマスイブをお過ごしください。"
        case .christmas: return "素敵なクリスマスをお過ごしください。"
        case .newYear: return "今年もLyricFlowをよろしくお願いします。"
        }
    }

    var iconName: String {
        switch self {
        case .christmasEve, .christmas: return "tree.fill"
        case .newYear: return "sunrise.fill"
        }
    }

    static let enabledKey = "seasonalGreetingEnabled"
    /// The Christmas snow has its own switch, so it
    /// can be turned off without losing the greeting.
    static let snowEnabledKey = "christmasSnowEnabled"
    static let lastShownDayKey = "seasonalGreetingLastShownDay"

    /// The Settings toggle, on unless turned off.
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    static func forToday(now: Date = Date()) -> SeasonalGreeting? {
        let parts = Calendar.current.dateComponents([.month, .day], from: now)
        switch (parts.month, parts.day) {
        case (12, 24): return .christmasEve
        case (12, 25): return .christmas
        case (1, 1), (1, 2), (1, 3): return .newYear
        default: return nil
        }
    }

    /// Christmas Eve / Day, for the decorations.
    static var isChristmas: Bool {
        let parts = Calendar.current.dateComponents([.month, .day], from: Date())
        return parts.month == 12 && (parts.day == 24 || parts.day == 25)
    }

    /// Local yyyy-MM-dd, for the once-a-day record.
    static func todayKey(now: Date = Date()) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d",
                      parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// The default icon becomes the Christmas icon by
/// itself on 24-25 December, and goes back to the
/// default when the season ends. iOS shows its own
/// confirmation alert for every alternate-icon
/// change, so this cannot be silent; it happens
/// once per season each way. Anyone who picked a
/// custom icon is left alone, picking an icon by
/// hand clears the auto-applied mark (so a
/// hand-picked Christmas icon stays after the
/// season), and picking the default during the
/// season opts out for that year.
enum ChristmasIconAutoSwitch {
    static let christmasIconName = "AppIcon-Christmas"
    private static let autoAppliedYearKey = "christmasIconAutoAppliedYear"
    private static let optOutYearKey = "christmasIconOptOutYear"

    static func applyIfNeeded(now: Date = Date()) {
        #if os(iOS) && !targetEnvironment(macCatalyst)
        let app = UIApplication.shared
        guard app.supportsAlternateIcons else { return }
        let defaults = UserDefaults.standard
        let year = Calendar.current.component(.year, from: now)
        if SeasonalGreeting.isChristmas {
            guard app.alternateIconName == nil,
                  defaults.integer(forKey: optOutYearKey) != year
            else { return }
            app.setAlternateIconName(christmasIconName) { error in
                if error == nil {
                    defaults.set(year, forKey: autoAppliedYearKey)
                }
            }
        } else {
            guard app.alternateIconName == christmasIconName,
                  defaults.integer(forKey: autoAppliedYearKey) != 0
            else { return }
            app.setAlternateIconName(nil) { error in
                if error == nil {
                    defaults.removeObject(forKey: autoAppliedYearKey)
                }
            }
        }
        #endif
    }

    /// Called from the icon picker whenever the
    /// user picks an icon by hand.
    static func noteManualSelection(_ alternateName: String?) {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: autoAppliedYearKey)
        if alternateName == nil, SeasonalGreeting.isChristmas {
            let year = Calendar.current.component(.year, from: Date())
            defaults.set(year, forKey: optOutYearKey)
        }
    }
}

/// Christmas Eve / Day decoration: falling snow
/// only, nothing else (the user rejected the garland
/// version: it looked like flat shapes stuck on, and
/// asked for snow alone). Flakes sit at different
/// depths -- far ones small, faint and slow, near
/// ones larger, softer-edged and a little faster --
/// each drawn as a radial gradient so the edge
/// dissolves instead of reading as a flat disc.
/// Non-interactive, and it pauses while the app is
/// inactive. It falls only for the first few
/// seconds after launch, fading out, and never
/// over the full player.
private struct ChristmasDecorationView: View {
    let active: Bool
    let playerPresented: Bool
    @State private var startedAt = Date()
    @State private var finished = false

    /// Snow falls at full strength, then fades.
    private static let fullSeconds: Double = 8
    private static let fadeSeconds: Double = 2

    private struct Flake {
        let x: Double
        let phase: Double
        /// 0 = far, 1 = near.
        let depth: Double
        let swayPhase: Double
    }

    private static let flakes: [Flake] = (0..<70).map { i in
        let seed = Double(i) * 0.6180339887
        return Flake(x: seed.truncatingRemainder(dividingBy: 1),
                     phase: (seed * 7).truncatingRemainder(dividingBy: 1),
                     depth: (seed * 13).truncatingRemainder(dividingBy: 1),
                     swayPhase: (seed * 19).truncatingRemainder(dividingBy: 1) * 6.283)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0,
                                paused: !active || playerPresented || finished)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(startedAt)
                let fade = min(max((elapsed - Self.fullSeconds) / Self.fadeSeconds, 0), 1)
                let strength = 1 - fade
                guard strength > 0, !playerPresented else { return }
                let t = timeline.date.timeIntervalSinceReferenceDate
                for flake in Self.flakes {
                    let depth = flake.depth
                    // Near flakes fall a little faster and
                    // sway wider; far ones barely drift.
                    let speed = 0.012 + depth * 0.026
                    let fall = (flake.phase + t * speed)
                        .truncatingRemainder(dividingBy: 1)
                    let sway = 4 + depth * 12
                    let x = flake.x * size.width
                        + sin(t * (0.4 + depth * 0.5) + flake.swayPhase) * sway
                    let y = fall * (size.height + 30) - 15
                    // Soft disc: bright core dissolving to
                    // nothing at the rim, wider and fainter
                    // the nearer the flake is.
                    let radius = 1.6 + depth * 4.6
                    let core = 0.35 + (1 - depth) * 0.45
                    let rect = CGRect(x: x - radius, y: y - radius,
                                      width: radius * 2, height: radius * 2)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: .white.opacity(core * strength), location: 0),
                                .init(color: .white.opacity(core * 0.55 * strength), location: 0.55),
                                .init(color: .white.opacity(0), location: 1),
                            ]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0,
                            endRadius: radius))
                }
            }
        }
        // Pausing the timeline alone would leave its
        // last frame on screen, so hiding is opacity.
        .opacity(playerPresented || finished ? 0 : 1)
        .task {
            try? await Task.sleep(for: .seconds(Self.fullSeconds + Self.fadeSeconds))
            finished = true
        }
    }
}

/// The greeting card itself: icon, title and one
/// line, on a material card at the top of the
/// screen. Tapping it dismisses it.
private struct SeasonalGreetingCard: View {
    let greeting: SeasonalGreeting
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: greeting.iconName)
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting.title)
                    .font(.headline)
                Text(greeting.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onTapGesture { onTap() }
    }
}

/// Checks the newest GitHub Release on launch (no server of
/// our own needed) and reports it when it is newer than the
/// running build and the user has not skipped that version.
/// Installing still happens in SideStore/AltStore (via the
/// altstore.json source in the repo) or by hand from the
/// release page; iOS does not let a sideloaded app replace
/// itself.
enum UpdateChecker {
    struct Release {
        let version: String
        let url: URL
    }

    static let skippedVersionKey = "skippedUpdateVersion"
    static let notificationsEnabledKey = "updateNotificationsEnabled"
    private static let lastNotifiedVersionKey = "lastNotifiedUpdateVersion"
    private static let lastForegroundCheckKey = "lastForegroundUpdateCheckAt"
    /// Must match BGTaskSchedulerPermittedIdentifiers
    /// in Info.plist.
    static let backgroundTaskIdentifier = "com.lyricflow.app.update-check"
    private static let latestReleaseAPI =
        URL(string: "https://api.github.com/repos/nununununununununununununu/LyricFlow/releases/latest")!

    static func checkForUpdate() async -> Release? {
        guard let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            return nil
        }
        var request = URLRequest(url: latestReleaseAPI)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String,
              let htmlURL = (json["html_url"] as? String).flatMap(URL.init(string:))
        else { return nil }
        let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard isNewer(latest, than: current),
              UserDefaults.standard.string(forKey: skippedVersionKey) != latest
        else { return nil }
        return Release(version: latest, url: htmlURL)
    }

    /// Numeric dotted-version compare ("16.76" > "16.9").
    static func isNewer(_ lhs: String, than rhs: String) -> Bool {
        let a = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let b = rhs.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    // MARK: - Update notifications

    /// The Settings toggle, on unless turned off.
    static var notificationsEnabled: Bool {
        UserDefaults.standard.object(forKey: notificationsEnabledKey) as? Bool ?? true
    }

    /// Asks for notification permission when the toggle
    /// is on and the system has not been asked yet.
    /// Called on first launch and when the toggle is
    /// turned on in Settings; a no-op after the user
    /// has answered either way.
    static func requestNotificationAuthorizationIfNeeded() async {
        guard notificationsEnabled else { return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    /// Foreground-return check, throttled so flipping
    /// between apps does not hit the GitHub API every
    /// time. Launch and background checks are not
    /// throttled.
    static func checkForUpdateOnForegroundReturn() async -> Release? {
        let now = Date().timeIntervalSince1970
        let last = UserDefaults.standard.double(forKey: lastForegroundCheckKey)
        guard now - last >= 30 * 60 else { return nil }
        UserDefaults.standard.set(now, forKey: lastForegroundCheckKey)
        return await checkForUpdate()
    }

    /// Posts a local notification for a newly found
    /// release, once per version. Skipped versions
    /// never reach here (checkForUpdate filters them).
    /// While the app is in the foreground the existing
    /// alert is what the user sees, so no notification
    /// is stacked on top of it; the notification is
    /// for when the check ran in the background (or
    /// the app is inactive). Tapping it opens the
    /// release page (AppDelegate handles the tap).
    static func notifyIfNeeded(for release: Release) async {
        guard notificationsEnabled,
              UserDefaults.standard.string(forKey: lastNotifiedVersionKey) != release.version
        else { return }
        let state = await MainActor.run { UIApplication.shared.applicationState }
        guard state != .active else { return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral
        else { return }
        let content = UNMutableNotificationContent()
        content.title = "LyricFlow v\(release.version)が公開されています"
        content.body = "タップしてリリースページを開き、アップデートしてください。"
        content.sound = .default
        content.userInfo = ["releaseURL": release.url.absoluteString]
        let request = UNNotificationRequest(
            identifier: "lyricflow-update-\(release.version)",
            content: content,
            trigger: nil)
        do {
            try await center.add(request)
            UserDefaults.standard.set(release.version, forKey: lastNotifiedVersionKey)
        } catch {
            // Not recorded as notified, so a later check
            // can try again.
        }
    }

    // MARK: - Background refresh

    /// Registers the BGAppRefreshTask handler. Called
    /// from AppDelegate before launch finishes, as
    /// BGTaskScheduler requires. iOS only: Catalyst
    /// has no BackgroundTasks, and its foreground
    /// checks still apply.
    static func registerBackgroundCheck() {
        #if os(iOS) && !targetEnvironment(macCatalyst)
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: backgroundTaskIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            // Always queue the next run first, so the
            // chain survives even if this run expires.
            scheduleBackgroundCheck()
            let completion = BackgroundTaskCompletion(task: refreshTask)
            let work = Task {
                if let update = await checkForUpdate() {
                    await notifyIfNeeded(for: update)
                }
                completion.finish(success: true)
            }
            refreshTask.expirationHandler = {
                work.cancel()
                completion.finish(success: false)
            }
        }
        #endif
    }

    /// Queues the next background check. The earliest
    /// begin date is a request, not a promise: iOS
    /// decides when (or whether) the task actually
    /// runs, based on how the app is used, battery,
    /// and system load, so the notification can lag
    /// well behind the release. That is inherent to
    /// BGAppRefreshTask; the launch/foreground checks
    /// are the prompt path.
    static func scheduleBackgroundCheck() {
        #if os(iOS) && !targetEnvironment(macCatalyst)
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
        #endif
    }
}

#if os(iOS) && !targetEnvironment(macCatalyst)
/// setTaskCompleted must be called exactly once even
/// when the expiration handler races the work task.
private final class BackgroundTaskCompletion: @unchecked Sendable {
    private let task: BGAppRefreshTask
    private let lock = NSLock()
    private var finished = false

    init(task: BGAppRefreshTask) {
        self.task = task
    }

    func finish(success: Bool) {
        lock.lock()
        let alreadyFinished = finished
        finished = true
        lock.unlock()
        guard !alreadyFinished else { return }
        task.setTaskCompleted(success: success)
    }
}
#endif

/// Owns the two things SwiftUI's App lifecycle does
/// not cover: registering the background refresh task
/// before launch finishes, and opening the release
/// page when an update notification is tapped.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        UpdateChecker.registerBackgroundCheck()
        UpdateChecker.scheduleBackgroundCheck()
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let urlString = response.notification.request.content.userInfo["releaseURL"] as? String,
           let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
        completionHandler()
    }

    /// A notification that lands while the app is in
    /// the foreground is not presented as a banner:
    /// the in-app update alert covers that case.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([])
    }
}
