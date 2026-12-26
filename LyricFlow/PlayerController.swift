import Foundation
import AVFoundation
import CoreImage
import MediaPlayer
import UIKit

/// The playback clock, split off the controller: the periodic
/// observer ticks it twenty times a second, and only
/// the views that truly need the live time — the seek
/// bar, the lyrics follow — observe it. While the time
/// was published on the controller itself, every tick
/// re-rendered every screen observing the controller,
/// and any open menu anywhere in the app (the player's
/// ellipsis, Settings' pull-downs) stopped taking taps
/// for as long as playback ran.
@MainActor
final class PlaybackClock: ObservableObject {
    @Published private(set) var currentTime: Double = 0
    /// Smoothed playback level (0...1) from an audio
    /// tap, for the background's small pulse with the
    /// music. Lives on the clock so only the
    /// background view re-renders on its ticks.
    @Published var audioLevel: Double = 0
    /// Wall-clock time of the last update; the lyrics
    /// sweep interpolates between the ticks with it.
    private(set) var updatedAt: Date = Date()

    func update(_ time: Double) {
        currentTime = time
        updatedAt = Date()
    }
}

/// Live EQ settings for the realtime tap. The tap
/// used to re-read UserDefaults only every 256
/// buffers, so a slider/preset change took seconds
/// to become audible (256 x ~1024 frames at 44.1 kHz
/// is about 6 s). Now any defaults change refreshes
/// this snapshot immediately and the tap picks it up
/// on the very next buffer, recomputing coefficients
/// only when the version actually changed.
enum EQShared {
    private static let lock = NSLock()
    private static var gains = [Double](repeating: 0, count: 10)
    private static var preampDb = 0.0
    private static var spatial = false
    private static var version = 0

    static func refreshFromDefaults() {
        let defaults = UserDefaults.standard
        var newGains = (0..<10).map { defaults.double(forKey: "eqBand\($0)") }
        let bassBoost = defaults.double(forKey: "bassBoost")
        newGains[0] += bassBoost
        newGains[1] += bassBoost * 0.5
        if defaults.bool(forKey: "hiResAudio") {
            newGains[8] += 2; newGains[9] += 4
        }
        let newPreamp = defaults.double(forKey: "eqPreamp")
        let newSpatial = defaults.bool(forKey: "spatialAudio")
        lock.lock(); defer { lock.unlock() }
        guard newGains != gains || newPreamp != preampDb
                || newSpatial != spatial else { return }
        gains = newGains
        preampDb = newPreamp
        spatial = newSpatial
        version += 1
    }

    /// Snapshot only when newer than `knownVersion`;
    /// nil (keep cached coefficients) otherwise. Uses
    /// try-lock so the audio thread never waits.
    static func snapshot(after knownVersion: Int)
        -> (version: Int, gains: [Double], preampDb: Double, spatial: Bool)? {
        guard lock.try() else { return nil }
        defer { lock.unlock() }
        guard version != knownVersion else { return nil }
        return (version, gains, preampDb, spatial)
    }
}

/// Shared cell the audio tap writes RMS into and the
/// periodic observer reads.
final class AudioLevelBox {
    /// AVPlayerItem generation this tap belongs to.
    /// A fresh box per tap: sharing one box meant a
    /// stale tap and the new item's tap shared DSP
    /// state and Sing generation.
    let generation: Int
    init(generation: Int = -1) { self.generation = generation }
    private static let levelLock = NSLock()
    private static var sharedValue: Double = 0
    /// Set by the tap's prepare callback; read on the
    /// audio thread only.
    var sampleRate: Double = 44100
    /// The tap DSP assumes Float32 samples; set in
    /// prepare from the processing format so a
    /// stream in another format is passed through
    /// untouched instead of being reinterpreted.
    var isFloat32: Bool = true
    /// One-pole lowpass state per channel, audio
    /// thread only.
    var lowpassState: [Double] = [0, 0]
    var slowEnvelope: Double = 0
    var limiterEnvelope: Double = 0
    /// Biquad state, flat [channel][band][x1,x2,y1,y2].
    /// The nested-array version copied a [Double] out
    /// and back per sample per band (copy-on-write
    /// allocation on the realtime thread).
    var eqState: [Double] = [Double](repeating: 0, count: 2 * 10 * 4)
    /// Sing tap state, audio thread only. The level is
    /// smoothed per sample toward the UI target: the
    /// button animation/drag steps it every ~16 ms and
    /// applying those steps raw is zipper noise on top
    /// of the subtraction. aiBlend crossfades between
    /// the simple mode and AI subtraction per sample so
    /// the separation frontier / stem publish does not
    /// click between two very different mids.
    var singSmoothedLevel: Double = 1
    var singAIBlend: Double = 0
    var lastSingCorrectionL: Double = 0
    var lastSingCorrectionR: Double = 0
    /// Centre-channel fallback lowpass state (mid and
    /// side). Per tap, not a global: a stale tap and
    /// the new item's tap used to share one state.
    var fallbackMidLowpass: Double = 0
    var fallbackSideLowpass: Double = 0
    /// Same lowpass pair for the AI-subtracted signal,
    /// used to mop up residual centre vocal the stem
    /// subtraction leaves behind.
    var aiMidLowpass: Double = 0
    var aiSideLowpass: Double = 0
    /// Envelope of the separated stem itself, used
    /// to gate how hard the residual mop-up below
    /// works: full strength only while the stem says
    /// someone is actually singing.
    var singStemEnvelope: Double = 0
    /// Reusable stem-read scratch (grown once, then
    /// allocation-free per buffer).
    var stemScratchL: [Float] = []
    var stemScratchR: [Float] = []
    var stemCovered: [Bool] = []
    /// Tap diagnostics are recorded at most every 16
    /// buffers (or on a mode change): recordTap locks
    /// and reads the clock, per buffer, on the audio
    /// thread.
    var lastTapMode: SingShared.TapMode = .none
    var buffersSinceTapRecord = 0
    /// Trust in the published stem, measured on the
    /// tap itself: 1 while subtracting it actually
    /// reduces the buffer energy, decaying to 0 when
    /// it does not (misaligned / wrong-position stem
    /// layered over the original, 2026-12-19 video).
    /// Below 0.5 the tap treats frames as uncovered
    /// and the audible simple mode takes over.
    var singStemTrust: Double = 1
    /// Stem read offset in tap frames, found by
    /// cross-correlating the stem against the tap's
    /// own audio. Calibration aligns the stem to the
    /// DECODED file, but the playback timeline is
    /// not the decoded file: AVPlayer trims AAC
    /// priming/edit-list samples the decoder kept,
    /// and the decode resampler adds its own delay,
    /// so reading the stem at the tap time could be
    /// tens of ms off — subtraction then cancels
    /// nothing and layers a delayed vocal. The tap
    /// searches +-200 ms for the offset that actually
    /// correlates and locks it for the item.
    var singStemOffsetFrames: Int = 0
    var singAlignLocked = false
    var singAlignCooldown = 0
    var stemSearchL: [Float] = []
    var stemSearchR: [Float] = []
    var stemSearchCovered: [Bool] = []
    /// Previous stem samples for slew limiting.
    var singPrevStemL: Double = 0
    var singPrevStemR: Double = 0
    /// Subtraction gain adapted on the tap itself
    /// (0 = not yet seeded from the calibration
    /// gain). The calibration fits one gain to one
    /// chunk; stem quality varies between verse and
    /// chorus, so a fixed gain under-subtracts
    /// wherever the stem comes out quieter than the
    /// chunk it was fitted on.
    var singAdaptedGain: Double = 0
    /// Cached EQ chain for the realtime tap,
    /// rebuilt only when EQShared's version changes
    /// (checked every buffer, so changes are audible
    /// within one buffer instead of after 256).
    var tapBufferCount = 0
    var cachedEQVersion = -1
    var cachedCoeffs: [[Double]] = Array(
        repeating: [1, 0, 0, 0, 0], count: 10)
    var cachedOutputGain = 1.0
    var cachedSpatial = false
    func store(_ rms: Double) {
        Self.levelLock.lock(); Self.sharedValue = rms; Self.levelLock.unlock()
    }
    func read() -> Double {
        Self.levelLock.lock(); defer { Self.levelLock.unlock() }
        return Self.sharedValue
    }
}

@MainActor
final class PlayerController: ObservableObject {
    @Published var currentTrack: Track?
    @Published var isPlaying: Bool = false
    @Published var isLoading: Bool = false
    /// The live playback time lives on its own clock
    /// object (see PlaybackClock); this is a read-only
    /// passthrough for the readers that just need the
    /// value and must not subscribe to its ticks.
    let clock = PlaybackClock()
    var currentTime: Double { clock.currentTime }
    var currentTimeUpdatedAt: Date { clock.updatedAt }
    @Published var outputVolume: Double = Double(AVAudioSession.sharedInstance().outputVolume)
    private var volumeObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?
    private var currentLoudnessDb: Double?
    /// The player's own clock, read directly. The published
    /// currentTime arrives through a periodic observer whose
    /// main-queue delivery can bunch up under render load, which
    /// made the lyrics sweep freeze and then jump; this query is
    /// always current and is what the sweep reads at display rate.
    /// Sets the system output volume (the custom volume
    /// bar in the player drives this). There is no public
    /// API; the route every player app uses is the slider
    /// inside an MPVolumeView in the window — the player
    /// keeps a hidden one in its hierarchy for this.
    func setOutputVolume(_ value: Double) {
        let clamped = Float(min(max(value, 0), 1))
        DispatchQueue.main.async {
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow }),
                  let slider = Self.findVolumeSlider(in: window) else { return }
            slider.value = clamped
            slider.sendActions(for: .valueChanged)
        }
    }

    private static func findVolumeSlider(in view: UIView) -> UISlider? {
        if let volumeView = view as? MPVolumeView {
            return volumeView.subviews.compactMap { $0 as? UISlider }.first
        }
        for subview in view.subviews {
            if let slider = findVolumeSlider(in: subview) { return slider }
        }
        return nil
    }

    /// Sound Check (the 音量を自動調整 setting): applies
    /// YouTube's loudnessDb for the current track as the
    /// player gain, levelling loud and quiet tracks the way
    /// Apple Music's Sound Check does. Attenuation only —
    /// AVPlayer cannot boost past 1.0, so quiet tracks stay
    /// where they are. Off (or no data) means unity gain.
    func applyPlaybackVolume() {
        let base: Double
        // Sound Check defaults ON (an unset key means
        // on): YouTube Music and Apple Music normalise
        // loudness out of the box, and without it this
        // app played noticeably louder than them.
        let soundCheckOn = (UserDefaults.standard.object(forKey: AppSettings.soundCheckKey) as? Bool) ?? true
        if soundCheckOn,
           let db = currentLoudnessDb {
            // Retain loudness matching with a 2 dB higher target, capped at unity.
            base = min(max(pow(10.0, (db + 2.0) / 20.0), 0.0), 1.0)
        } else {
            base = 1.0
        }
        player.volume = Float(base * fadeFactor)
    }

    /// Drives the crossfade gain from the playback clock:
    /// the last four seconds of a track with a successor
    /// fade out, and a track that follows a fade-out
    /// fades in over its first four seconds.
    /// The crossfade length in seconds, from
    /// Settings (default 4).
    private var crossfadeSeconds: Double {
        (UserDefaults.standard.object(forKey: AppSettings.crossfadeSecondsKey) as? Double) ?? 4
    }

    private func updateCrossfade() {
        guard crossfadeEnabled else {
            if fadeFactor != 1 {
                fadeFactor = 1
                applyPlaybackVolume()
            }
            return
        }
        var factor = 1.0
        if isPlaying {
            if fadeInPending {
                if currentTime < crossfadeSeconds {
                    factor = min(max(currentTime / crossfadeSeconds, 0), 1)
                } else {
                    fadeInPending = false
                }
            }
            let remaining = duration - currentTime
            if duration > 10, remaining > 0, remaining < crossfadeSeconds, hasNextTrackComing {
                factor = min(factor, max(remaining / crossfadeSeconds, 0))
            }
        }
        if abs(factor - fadeFactor) > 0.005 {
            fadeFactor = factor
            applyPlaybackVolume()
        }
    }

    /// Whether another track starts when this one ends:
    /// a queue successor, a repeat-all wrap, or the
    /// automix. Repeat-one restarts the same track, so
    /// it never fades.
    private var hasNextTrackComing: Bool {
        if repeatMode == .one { return false }
        if hasNext { return true }
        if repeatMode == .all, !queue.isEmpty { return true }
        return autoplayEnabled && currentTrack != nil
    }

    func livePlaybackTime() -> Double {
        let t = player.currentTime().seconds
        return t.isFinite ? t : currentTime
    }
    @Published var duration: Double = 0
    @Published var errorMessage: String?
    @Published var isFullPlayerPresented: Bool = false
    @Published var queue: [Track] = []

    enum RepeatMode {
        case off, all, one
    }

    /// The history panel's four pills ( modelled on the stock app's panel):
    /// shuffle, repeat, autoplay (the infinity pill) and
    /// crossfade. All four are real modes — no decorative
    /// controls.
    @Published var shuffleEnabled: Bool = false
    @Published var repeatMode: RepeatMode = .off
    /// The infinity pill: whether the automix keeps
    /// playing similar songs when the queue runs out.
    /// Default on — the behaviour the app has always had.
    @Published var autoplayEnabled: Bool = true
    /// The crossfade pill: the outgoing track fades out
    /// over its last seconds and the incoming one fades
    /// in. A fade-through, not an overlap: the streams
    /// resolve and download one at a time, so the two
    /// tracks cannot genuinely overlap yet.
    @Published var crossfadeEnabled: Bool = false
    /// The queue's order before shuffling, so turning
    /// shuffle off restores it.
    private var originalQueue: [Track] = []
    /// The next track, resolved and downloaded ahead
    /// of time while the current one plays, so the
    /// switch does not wait on stream resolution plus
    /// a whole-song download (the minutes of silence
    /// between songs). Keyed by the track's videoId;
    /// the record carries the playback videoId (an MV
    /// or Premium substitution may differ) and the
    /// resolved length/loudness, so start() can
    /// install the cached file without resolving
    /// anything again.
    private struct PrefetchedTrack {
        let playId: String
        let localURL: URL
        let loudnessDb: Double?
        let lengthSeconds: Double
    }
    private var prefetchedTracks: [String: PrefetchedTrack] = [:]
    private var prefetchTask: Task<Void, Never>?
    private var prefetchingVideoId: String?
    /// The installed track's downloaded file, when it
    /// has one. Cache clearing preserves this file
    /// so playback and seeking cannot break; every
    /// older downloaded song is clearable.
    private var currentLocalURL: URL?
    /// The crossfade's current gain multiplier (1 = full).
    private var fadeFactor: Double = 1
    /// Set when a track ended in a fade-out: the next
    /// track fades in from silence.
    private var fadeInPending: Bool = false
    @Published var dominantColor: UIColor = .black

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var statusObservation: NSKeyValueObservation?
    private var usedDownloadFallback = false
    private var streamRetryCount = 0
    /// Set once a substituted album-audio id has
    /// failed; the substitution is then re-resolved
    /// excluding that id instead of falling back to
    /// the track's own video, which is the MV edit
    /// the substitution exists to avoid.
    private var substitutionFallbackTried = false
    private var excludedSubstitutionId: String?
    private var pendingRemoteURL: URL?
    /// Length of the stream actually playing, from
    /// the player response (see ResolvedStream).
    /// 0 until a stream resolves.
    private var streamLengthSeconds: Double = 0
    private var pendingMediaUA: String?
    /// The downloaded cover itself. The player's
    /// artwork view shows this copy when it has
    /// arrived instead of loading the same URL a
    /// second time through AsyncImage, whose one
    /// transient failure left the lyrics header on
    /// the music-note placeholder even though the
    /// cover was already in hand for the background.
    @Published private(set) var artworkImage: UIImage?
    /// A small copy of the artwork for the player's
    /// blurred background (Apple Music style: the
    /// cover blown up and blurred until only its
    /// colour pools remain). Small on purpose: the
    /// blur is cheaper and smoother upscaled.
    @Published private(set) var backgroundImage: UIImage?
    /// The artwork's colour palette for the generated
    /// player background: the real app does not just
    /// blur the cover, it rearranges its colours into
    /// soft pools (the blue sits at the bottom, not where the
    /// artwork has it). Vivid colours first.
    @Published private(set) var backgroundPalette: [UIColor] = []
    /// The artwork URL views should show for the current track:
    /// the album cover when the track's own image is an MV still.
    @Published private(set) var displayArtworkURL: URL?

    /// The artwork to display for any track: for the playing
    /// track, the resolved display URL; otherwise the track's
    /// own -- unless that is a video still, which is never
    /// shown as the jacket.
    func artworkURL(for track: Track) -> URL? {
        if track.videoId == currentTrack?.videoId, let displayArtworkURL {
            return displayArtworkURL
        }
        if track.thumbnailURLString.contains("ytimg.com") {
            return nil
        }
        return track.thumbnailURL
    }
    private var endObserver: NSObjectProtocol?
    /// Guards repeat-one against the end notification
    /// and the near-end clock check firing together.
    private var lastRepeatRestartAt: Date?
    private weak var library: LibraryStore?
    // Listening-log accumulation for Replay: heard
    // seconds are batched and flushed to the library
    // every few seconds (and on pause / track end).
    private var logVideoId: String?
    private var logAccumulator: Double = 0
    private var lastTickSeconds: Double?

    init() {
        EQShared.refreshFromDefaults()
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil, queue: nil) { _ in
            EQShared.refreshFromDefaults()
        }
        setupAudioSession()
        // The periodic time observer only fires while
        // time advances, so a pause imposed by the
        // system (interruption, another app taking
        // audio, headphones unplugged) never reached
        // isPlaying and the icon stayed on pause.
        // Observe the player's own state instead.
        timeControlObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in self?.syncPlayingState() }
        }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
            Task { @MainActor in self?.syncPlayingState() }
        }
        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
            Task { @MainActor in self?.syncPlayingState() }
        }
        volumeObservation = AVAudioSession.sharedInstance().observe(\.outputVolume, options: [.new]) { [weak self] session, _ in
            Task { @MainActor in self?.outputVolume = Double(session.outputVolume) }
        }
        setupRemoteCommands()
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.05, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            guard let self = self else { return }
            Task { @MainActor in
                self.clock.update(time.seconds.isFinite ? time.seconds : 0)
                // duration / isPlaying live on the
                // controller: republish only on a real
                // change, so the controller's observers
                // are not churned twenty times a second.
                // The longest reliable duration wins.
                // The player response's length for the
                // video actually playing is ground
                // truth; the track's list metadata can
                // be missing or describe another
                // version (MV vs album audio). The
                // AVPlayerItem length is only a last
                // resort and is taken as-is: halving it
                // on the assumption of a doubled
                // HE-AAC report is what made a 3:40
                // song show -1:49. An item length near
                // double a known length is the doubled
                // report and is ignored; playback
                // running past the shown duration
                // extends it, so the bar never ends
                // before the song does.
                let trackDuration = Double(self.currentTrack?.durationSeconds ?? 0)
                var best = max(self.streamLengthSeconds, trackDuration)
                if let itemDuration = self.player.currentItem?.duration.seconds,
                   itemDuration.isFinite, itemDuration > 0 {
                    let doubledReport = best > 0 && abs(itemDuration - best * 2) < best * 0.1
                    if !doubledReport {
                        best = max(best, itemDuration)
                    }
                }
                let live = time.seconds.isFinite ? time.seconds : 0
                if live > best, live < best + 600 {
                    best = live
                }
                if best > 0, abs(best - self.duration) > 0.5 {
                    self.duration = best
                }
                let playingNow = self.player.timeControlStatus != .paused
                if playingNow != self.isPlaying {
                    self.isPlaying = playingNow
                }
                self.updateNowPlayingElapsed()
                self.updateAudioLevel()
                self.updateCrossfade()
                SingController.shared.playheadUpdated(
                    seconds: time.seconds.isFinite ? time.seconds : 0)
                self.accumulateListenedTime(currentSeconds: time.seconds)
                self.checkRepeatOneNearEnd(currentSeconds: time.seconds)
            }
        }
    }

    deinit {
        if let observer = timeObserver {
            player.removeTimeObserver(observer)
        }
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            AppLog.log("オーディオセッション初期化失敗: \(error.localizedDescription)")
            errorMessage = "オーディオの初期化に失敗しました。"
        }
    }

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in self.play() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in self.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in self.togglePlayPause() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self = self,
                  let positionEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self.seek(to: positionEvent.positionTime) }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in self.playNext() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in self.playPrevious() }
            return .success
        }
        center.likeCommand.isEnabled = true
        center.likeCommand.localizedTitle = "お気に入り"
        center.likeCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            Task { @MainActor in
                if let track = self.currentTrack, let library = self.library {
                    library.toggleFavorite(track)
                    MPRemoteCommandCenter.shared().likeCommand.isActive = library.isFavorite(track)
                }
            }
            return .success
        }
    }

    func select(_ track: Track, library: LibraryStore, queue: [Track] = []) {
        self.library = library
        if !queue.isEmpty, queue.contains(where: { $0.videoId == track.videoId }) {
            self.queue = queue
            if shuffleEnabled {
                originalQueue = queue
                shuffleUpcoming()
            }
        }
        library.recordPlay(track)
        Task { await start(track: track) }
        // Re-selecting the playing track only changes
        // the queue, so the successor may have moved;
        // a fresh start schedules its own prefetch at
        // install time instead.
        if currentTrack?.videoId == track.videoId {
            schedulePrefetch()
        }
    }

    // MARK: - Queue navigation

    private var currentQueueIndex: Int? {
        guard let track = currentTrack else { return nil }
        return queue.firstIndex { $0.videoId == track.videoId }
    }

    var hasNext: Bool {
        guard let index = currentQueueIndex else { return false }
        return index + 1 < queue.count
    }

    /// Whether the next button can do anything: a
    /// queue successor, a repeat-all wrap, or the
    /// automix the autoplay setting gates. The
    /// button used to grey out on `hasNext` alone
    /// even when playNext would have worked through
    /// the automix.
    var canPlayNext: Bool {
        if hasNext { return true }
        if repeatMode == .all, !queue.isEmpty { return true }
        return autoplayEnabled && currentTrack != nil
    }

    var hasPrevious: Bool {
        guard let index = currentQueueIndex else { return false }
        return index > 0
    }

    func playNext() {
        guard let index = currentQueueIndex, index + 1 < queue.count else {
            if repeatMode == .all, let first = queue.first {
                playFromQueue(first)
            } else if autoplayEnabled {
                startRadio()
            }
            return
        }
        playFromQueue(queue[index + 1])
    }

    /// "Play next" from a song row's menu: the track
    /// goes right after the current one. A track
    /// already in the queue is moved there instead of
    /// duplicated (currentQueueIndex finds a track by
    /// videoId, so a second copy would confuse every
    /// queue lookup). The track that is already
    /// playing is left alone. With nothing playing,
    /// the track simply starts, as its own queue.
    /// While shuffling, originalQueue gets the same
    /// move, so turning shuffle off keeps the track
    /// next instead of dropping it to the end.
    func playNextAfterCurrent(_ track: Track, library: LibraryStore) {
        self.library = library
        guard let current = currentTrack else {
            select(track, library: library, queue: [track])
            return
        }
        guard track.videoId != current.videoId else { return }
        queue.removeAll { $0.videoId == track.videoId }
        if let index = currentQueueIndex {
            queue.insert(track, at: index + 1)
        } else {
            queue = [current, track]
        }
        if shuffleEnabled {
            originalQueue.removeAll { $0.videoId == track.videoId }
            if let index = originalQueue.firstIndex(where: { $0.videoId == current.videoId }) {
                originalQueue.insert(track, at: index + 1)
            } else {
                originalQueue.append(track)
            }
        }
        schedulePrefetch()
    }

    /// "Add to queue" from a song row's menu: the
    /// track goes to the end of the queue. A track
    /// already queued is moved to the end rather
    /// than duplicated, for the same videoId-lookup
    /// reason as above; the playing track is left
    /// alone. With nothing playing the track becomes
    /// a one-song queue without starting playback,
    /// and with a current track missing from the
    /// queue the queue is rebuilt as [current, track]
    /// so the added song really does follow.
    func addToQueue(_ track: Track, library: LibraryStore) {
        self.library = library
        guard let current = currentTrack else {
            queue = [track]
            if shuffleEnabled { originalQueue = [track] }
            return
        }
        guard track.videoId != current.videoId else { return }
        if currentQueueIndex == nil {
            queue = [current, track]
        } else {
            queue.removeAll { $0.videoId == track.videoId }
            queue.append(track)
        }
        if shuffleEnabled {
            originalQueue.removeAll { $0.videoId == track.videoId }
            originalQueue.append(track)
        }
        schedulePrefetch()
    }

    /// Removes one upcoming track from the queue (the
    /// queue panel's row menu). The playing track is
    /// never removed this way. While shuffling,
    /// originalQueue loses it too, so turning shuffle
    /// off does not bring it back.
    func removeFromQueue(_ track: Track) {
        guard track.videoId != currentTrack?.videoId else { return }
        queue.removeAll { $0.videoId == track.videoId }
        originalQueue.removeAll { $0.videoId == track.videoId }
        schedulePrefetch()
    }

    /// Clears everything after the current track (the
    /// queue panel's 次に再生 消去). History and the
    /// playing track are untouched; autoplay, when on,
    /// refills from the recommendations as before.
    func clearUpcoming() {
        guard let index = currentQueueIndex else { return }
        queue = Array(queue[...index])
        if shuffleEnabled {
            originalQueue.removeAll { original in
                !queue.contains { $0.videoId == original.videoId }
            }
        }
        schedulePrefetch()
    }

    /// Moves one upcoming track a step earlier or
    /// later in the queue (the queue panel's row
    /// menu). It never crosses the playing track.
    func moveUpcoming(_ track: Track, earlier: Bool) {
        guard let currentIndex = currentQueueIndex,
              let index = queue.firstIndex(where: { $0.videoId == track.videoId })
        else { return }
        let target = earlier ? index - 1 : index + 1
        guard target > currentIndex, target < queue.count else { return }
        queue.swapAt(index, target)
        schedulePrefetch()
    }

    /// The artists the listener actually plays, most
    /// played first: history counts double-weighted by
    /// recency of appearance, favourites count too.
    /// Feeds the recommendation engine's taste seeds.
    private func tasteArtists() -> [String] {
        var scores: [String: Double] = [:]
        var names: [String: String] = [:]
        func add(_ track: Track, _ weight: Double) {
            let name = track.artist.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { return }
            let key = LyricsClient.normalizedForMatch(name)
            guard !key.isEmpty else { return }
            scores[key, default: 0] += weight
            names[key] = name
        }
        let history = library?.history ?? []
        for (index, track) in history.enumerated() {
            // Newest first in the store, so earlier
            // entries weigh more.
            add(track, index < 20 ? 2 : 1)
        }
        for track in library?.favorites ?? [] { add(track, 3) }
        return scores.sorted { $0.value > $1.value }
            .prefix(6)
            .compactMap { names[$0.key] }
    }

    /// Recommendations for the current track from the
    /// catalog engine (see
    /// InnertubeClient.recommendedTracks), excluding
    /// everything already queued. The queue panel's
    /// おすすめの曲 section shows these; autoplay and
    /// stations draw from the same engine.
    func recommendations(limit: Int = 15) async -> [Track] {
        guard let current = currentTrack else { return [] }
        return await InnertubeClient.shared.recommendedTracks(
            seed: current,
            tasteArtists: tasteArtists(),
            excludingIds: Set(queue.map { $0.videoId }),
            limit: limit
        )
    }

    /// Plays a recommended track now, keeping the rest
    /// of the queue after it: the track is inserted
    /// right after the current one (or moved there)
    /// and started, without reshuffling a shuffled
    /// queue around it.
    func playRecommended(_ track: Track, library: LibraryStore) {
        self.library = library
        guard let current = currentTrack else {
            select(track, library: library, queue: [track])
            return
        }
        if track.videoId != current.videoId {
            queue.removeAll { $0.videoId == track.videoId }
            if let index = currentQueueIndex {
                queue.insert(track, at: index + 1)
            } else {
                queue = [current, track]
            }
            if shuffleEnabled {
                originalQueue.removeAll { $0.videoId == track.videoId }
                if let index = originalQueue.firstIndex(where: { $0.videoId == current.videoId }) {
                    originalQueue.insert(track, at: index + 1)
                } else {
                    originalQueue.append(track)
                }
            }
        }
        playFromQueue(track)
    }

    // MARK: - Shuffle / repeat (the history panel's pills)

    func toggleShuffle() {
        shuffleEnabled.toggle()
        if shuffleEnabled {
            originalQueue = queue
            shuffleUpcoming()
        } else {
            restoreOriginalQueue()
        }
        schedulePrefetch()
    }

    /// Shuffles everything after the current track; the
    /// tracks up to and including it stay where they are.
    private func shuffleUpcoming() {
        guard let index = currentQueueIndex, index + 1 < queue.count else { return }
        let head = Array(queue[...index])
        var tail = Array(queue[(index + 1)...])
        tail.shuffle()
        queue = head + tail
    }

    private func restoreOriginalQueue() {
        guard !originalQueue.isEmpty else { return }
        let originalIds = Set(originalQueue.map { $0.videoId })
        // Tracks appended after shuffling (the automix)
        // stay at the end — nothing visible vanishes.
        let extras = queue.filter { !originalIds.contains($0.videoId) }
        queue = originalQueue + extras
    }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
        schedulePrefetch()
    }

    /// The end-of-item flow: repeat-one restarts the
    /// track; otherwise the queue advances, wraps on
    /// repeat-all, or hands over to the automix when
    /// autoplay is on. With all of those off, playback
    /// simply stops.
    /// Repeat-one, checked from the clock as well as
    /// the end notification: some streams never post
    /// AVPlayerItemDidPlayToEndTime (the item just sits
    /// at its end, paused), which is how repeat-one
    /// kept failing. Restarting seeks the SAME item to
    /// zero instead of resolving/downloading the track
    /// again, so there is no network step to fail.
    private func checkRepeatOneNearEnd(currentSeconds: Double) {
        guard repeatMode == .one, duration > 10,
              player.currentItem != nil,
              currentSeconds.isFinite,
              currentSeconds >= duration - 0.4 else { return }
        restartForRepeatOne()
    }

    private func restartForRepeatOne() {
        if let last = lastRepeatRestartAt, Date().timeIntervalSince(last) < 3 { return }
        lastRepeatRestartAt = Date()
        flushListenedTime()
        lastTickSeconds = nil
        if let currentTrack { library?.recordPlay(currentTrack) }
        guard player.currentItem != nil else {
            if let currentTrack { Task { await start(track: currentTrack, forceRestart: true) } }
            return
        }
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
            Task { @MainActor in
                guard let self else { return }
                if finished {
                    self.clock.update(0)
                    self.player.play()
                    self.isPlaying = true
                    self.updateNowPlayingInfo()
                } else if let track = self.currentTrack {
                    await self.start(track: track, forceRestart: true)
                }
            }
        }
        // Play immediately too: a paused-at-end item
        // sometimes reports the seek finished only
        // after playback resumes.
        player.play()
        isPlaying = true
    }

    private func handleTrackEnd() {
        if repeatMode == .one {
            restartForRepeatOne()
            return
        }
        if crossfadeEnabled { fadeInPending = true }
        if hasNext {
            playNext()
        } else if repeatMode == .all, let first = queue.first {
            playFromQueue(first)
        } else if autoplayEnabled {
            startRadio()
        } else {
            flushListenedTime()
            isPlaying = false
        }
    }

    /// Counts actually-heard seconds for the Replay
    /// listening log from the clock observer's ticks.
    /// Seeks and track changes jump the clock; only
    /// smooth forward playback counts.
    private func accumulateListenedTime(currentSeconds: Double) {
        defer { lastTickSeconds = currentSeconds }
        guard player.timeControlStatus == .playing,
              let track = currentTrack,
              let last = lastTickSeconds else { return }
        let delta = currentSeconds - last
        guard delta > 0, delta < 1 else { return }
        if logVideoId != track.videoId {
            flushListenedTime()
            logVideoId = track.videoId
        }
        logAccumulator += delta
        if logAccumulator >= 15 {
            flushListenedTime()
        }
    }

    private func flushListenedTime() {
        guard let logVideoId, logAccumulator > 0 else {
            logAccumulator = 0
            return
        }
        library?.addListenedSeconds(logAccumulator, forVideoId: logVideoId)
        logAccumulator = 0
    }

    // MARK: - Autoplay (similar songs when the queue runs out)

    private var radioLoading = false

    /// Continues playback with recommended songs:
    /// the catalog engine's picks for the current
    /// track (see InnertubeClient.recommendedTracks)
    /// are appended to the queue and playback
    /// advances into them. YouTube Music's automix
    /// is only the engine's emergency fallback now
    /// (おすすめは
    /// 違うエンジン使った方が良さそう).
    /// The player menu's ステーションを作成: the
    /// queue becomes this song followed by its
    /// recommendations from the catalog engine, and
    /// autoplay stays on so the station keeps
    /// going when those run out. The playing song
    /// itself is not restarted.
    func createStation(_ track: Track, library: LibraryStore) {
        self.library = library
        autoplayEnabled = true
        Task {
            let fresh = await InnertubeClient.shared.recommendedTracks(
                seed: track,
                tasteArtists: tasteArtists(),
                excludingIds: [track.videoId],
                limit: 25
            )
            let station = [track] + fresh
            if currentTrack?.videoId == track.videoId {
                queue = station
                if shuffleEnabled { originalQueue = station }
                schedulePrefetch()
            } else {
                select(track, library: library, queue: station)
            }
        }
    }

    private func startRadio() {
        guard let current = currentTrack, !radioLoading else { return }
        radioLoading = true
        Task {
            let ordered = await InnertubeClient.shared.recommendedTracks(
                seed: current,
                tasteArtists: tasteArtists(),
                excludingIds: Set(queue.map { $0.videoId }),
                limit: 25
            )
            radioLoading = false
            guard currentTrack?.videoId == current.videoId else { return }
            guard !ordered.isEmpty else { return }
            if currentQueueIndex == nil { queue = [current] }
            queue.append(contentsOf: ordered)
            if let index = currentQueueIndex, index + 1 < queue.count {
                playFromQueue(queue[index + 1])
            }
        }
    }

    func playPrevious() {
        let now = player.currentTime().seconds
        if now.isFinite && now > 3 {
            seek(to: 0)
            return
        }
        guard let index = currentQueueIndex, index > 0 else {
            seek(to: 0)
            return
        }
        playFromQueue(queue[index - 1])
    }

    private func playFromQueue(_ track: Track) {
        library?.recordPlay(track)
        Task { await start(track: track) }
    }

    func start(track: Track, forceRestart: Bool = false) async {
        if !forceRestart, currentTrack?.videoId == track.videoId, player.currentItem != nil {
            return
        }
        if currentTrack?.videoId != track.videoId {
            streamRetryCount = 0
            substitutionFallbackTried = false
            excludedSubstitutionId = nil
        }
        currentTrack = track
        errorMessage = nil
        isLoading = true
        clock.update(0)
        duration = Double(track.durationSeconds)
        artworkImage = nil
        displayArtworkURL = nil
        dominantColor = .black
        usedDownloadFallback = false
        pendingRemoteURL = nil
        streamLengthSeconds = 0
        pendingMediaUA = nil
        // Artwork (and with it the player's background colour) loads
        // independently of the stream, so the player never sits on black
        // just because playback failed.
        Task { await loadArtwork(for: track) }
        // A track added from a file on the device
        // plays straight from its imported copy:
        // no stream resolution, no substitution,
        // no download. The same install path as a
        // downloaded stream, so the queue, Sing,
        // EQ and the background pulse all behave
        // as usual.
        if track.isLocal {
            guard let fileURL = track.localFileURL,
                  FileManager.default.fileExists(atPath: fileURL.path) else {
                isLoading = false
                isPlaying = false
                errorMessage = "この曲のファイルが見つかりませんでした。ライブラリから削除して、もう一度追加してください。"
                return
            }
            usedDownloadFallback = true
            install(AVPlayerItem(url: fileURL), localURL: fileURL, videoId: track.videoId)
            return
        }
        // Prefetched while the previous track played:
        // the file is already on disk with its length
        // and loudness, so install it directly instead
        // of resolving and downloading again. A retry
        // (streamRetryCount > 0) or a forced restart
        // bypasses the record and resolves afresh.
        if !forceRestart, streamRetryCount == 0 {
            if prefetchingVideoId == track.videoId, let prefetchTask {
                // The prefetch for this very track is
                // still running (skipped to early):
                // waiting for it beats resolving and
                // downloading the same file twice.
                await prefetchTask.value
            }
            // A prefetch that resolved while the
            // album-audio substitution missed holds
            // the MV edit itself; using it would skip
            // the substitution entirely at switch
            // time. Drop that record and resolve
            // afresh below.
            if let prefetched = prefetchedTracks[track.videoId],
               prefetched.playId == track.videoId,
               let ownType = await InnertubeClient.shared
                   .musicVideoType(videoId: track.videoId),
               ownType != "MUSIC_VIDEO_TYPE_ATV" {
                prefetchedTracks[track.videoId] = nil
                AppLog.log("先読みがMV音源のため破棄して差し替えを再解決")
            }
            if currentTrack?.videoId == track.videoId,
               let prefetched = prefetchedTracks[track.videoId],
               FileManager.default.fileExists(atPath: prefetched.localURL.path) {
                currentLoudnessDb = prefetched.loudnessDb
                if prefetched.lengthSeconds > 0 {
                    streamLengthSeconds = prefetched.lengthSeconds
                    if abs(prefetched.lengthSeconds - duration) > 0.5 {
                        AppLog.log("曲長: ストリーム実長 \(Int(prefetched.lengthSeconds))s (メタデータ \(track.durationSeconds)s)")
                        duration = prefetched.lengthSeconds
                    }
                }
                usedDownloadFallback = true
                AppLog.log("先読み済みのため即再生")
                install(AVPlayerItem(url: prefetched.localURL), localURL: prefetched.localURL, videoId: prefetched.playId)
                return
            }
        }
        do {
            // An MV-sourced track plays its album audio
            // version instead when one exists, so the
            // synced lyrics line up (see InnertubeClient).
            var playId = await InnertubeClient.shared.playbackVideoId(
                for: track, excluding: excludedSubstitutionId)
            var resolved: ResolvedStream
            do {
                resolved = try await InnertubeClient.shared.streamURL(videoId: playId, avoidHLS: streamRetryCount >= 1)
            } catch {
                // A substituted album-audio id that
                // cannot resolve must not strand the
                // track, and must not fall back to the
                // track's own video either: that is the
                // MV edit. Drop the cached substitution
                // and resolve another album-audio id,
                // excluding the one that just failed.
                if playId != track.videoId, !substitutionFallbackTried {
                    substitutionFallbackTried = true
                    excludedSubstitutionId = playId
                    InnertubeClient.shared.forgetSubstitution(for: track)
                    playId = await InnertubeClient.shared.playbackVideoId(
                        for: track, excluding: excludedSubstitutionId)
                    AppLog.log("差し替え音源で失敗したため別のアルバム音源で再試行: \(excludedSubstitutionId ?? "-") -> \(playId)")
                    resolved = try await InnertubeClient.shared.streamURL(videoId: playId, avoidHLS: streamRetryCount >= 1)
                } else {
                    // A Premium-only track that was not
                    // flagged as such (saved before the flag
                    // existed): retry once from a matching
                    // ordinary upload.
                    guard error.localizedDescription.contains("Music Premium"),
                          let substitute = await InnertubeClient.shared.premiumSubstitute(for: track),
                          substitute != playId
                    else { throw error }
                    playId = substitute
                    resolved = try await InnertubeClient.shared.streamURL(videoId: playId, avoidHLS: streamRetryCount >= 1)
                }
            }
            currentLoudnessDb = resolved.loudnessDb
            if resolved.lengthSeconds > 0 {
                streamLengthSeconds = resolved.lengthSeconds
                if abs(resolved.lengthSeconds - duration) > 0.5 {
                    AppLog.log("曲長: ストリーム実長 \(Int(resolved.lengthSeconds))s (メタデータ \(track.durationSeconds)s)")
                    duration = resolved.lengthSeconds
                }
            }
            pendingRemoteURL = resolved.url
            pendingMediaUA = InnertubeClient.mediaUserAgent(forClientLabel: resolved.clientLabel)
            // Download-first with the minting client's user agent:
            // googlevideo compares the media request's headers against the
            // client baked into the URL, and AVPlayer cannot present as
            // that client, so the bytes are fetched with URLSession and
            // played from the local file.
            await Self.preflight(resolved)
            usedDownloadFallback = true
            // A download that dies at the 1 MiB range cap must not
            // be retried the same way, and handing the capped URL
            // to AVPlayer fails the same way. Resolve once more
            // excluding the client that just failed, so another
            // client mints the URL, and download that instead.
            var clientFallbackTried = false
            while true {
                if resolved.isHLS {
                    AppLog.log("HLS マニフェストのため AVPlayer で直接再生")
                    install(AVPlayerItem(url: resolved.url), localURL: nil, videoId: playId)
                    return
                }
                do {
                    let localURL = try await Self.localPlaybackURL(remoteURL: resolved.url, videoId: playId, userAgent: pendingMediaUA ?? InnertubeClient.iosUserAgent)
                    guard currentTrack?.videoId == track.videoId else { return }
                    AppLog.log("ダウンロード成功 (\(resolved.clientLabel))")
                    install(AVPlayerItem(url: localURL), localURL: localURL, videoId: playId)
                    return
                } catch {
                    AppLog.log("ダウンロード失敗 (\(resolved.clientLabel)): \(error.localizedDescription)")
                    guard currentTrack?.videoId == track.videoId else { return }
                    if !clientFallbackTried,
                       let retry = try? await InnertubeClient.shared.streamURL(
                           videoId: playId, avoidHLS: streamRetryCount >= 1,
                           excludingClientLabel: resolved.clientLabel) {
                        clientFallbackTried = true
                        let failedClient = resolved.clientLabel
                        resolved = retry
                        currentLoudnessDb = retry.loudnessDb
                        pendingRemoteURL = retry.url
                        pendingMediaUA = InnertubeClient.mediaUserAgent(forClientLabel: retry.clientLabel)
                        AppLog.log("ダウンロード失敗のため別クライアントで再解決: \(failedClient) -> \(retry.clientLabel)")
                        await Self.preflight(retry)
                        continue
                    }
                    install(AVPlayerItem(url: resolved.url), localURL: nil, videoId: playId)
                    return
                }
            }
        } catch {
            AppLog.log("ストリーム取得失敗: \(error.localizedDescription)")
            isLoading = false
            isPlaying = false
            AppLog.log("再生できる音源を取得できなかった: \(error.localizedDescription) [\(InnertubeClient.shared.lastStreamDiagnostic)]")
            errorMessage = "再生できる音源を取得できませんでした。もう一度お試しください。"
        }
    }

    private let audioLevelBox = AudioLevelBox()
    private var smoothedLevel: Double = 0

    private func updateAudioLevel() {
        let target = player.timeControlStatus == .playing
            ? min(1, audioLevelBox.read() * 14.0) : 0
        smoothedLevel += (target - smoothedLevel) * (target > smoothedLevel ? 0.55 : 0.14)
        if abs(smoothedLevel - clock.audioLevel) > 0.008 {
            clock.audioLevel = smoothedLevel
        }
    }

    /// An audio tap measuring RMS for the background
    /// pulse. It only observes; the audio passes
    /// through untouched.
    private func makeAudioTap(generation: Int) -> MTAudioProcessingTap? {
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0,
            // Retained: the tap can outlive the
            // controller/item; finalize balances it.
            // passUnretained + finalize nil dereferenced
            // a dead box on teardown.
            clientInfo: Unmanaged.passRetained(AudioLevelBox(generation: generation)).toOpaque(),
            init: { _, clientInfo, tapStorageOut in
                tapStorageOut.pointee = clientInfo
            },
            finalize: { tap in
                Unmanaged<AudioLevelBox>
                    .fromOpaque(MTAudioProcessingTapGetStorage(tap))
                    .release()
            },
            prepare: { tap, _, processingFormat in
                let box = Unmanaged<AudioLevelBox>
                    .fromOpaque(MTAudioProcessingTapGetStorage(tap))
                    .takeUnretainedValue()
                let format = processingFormat.pointee
                if format.mSampleRate.isFinite, format.mSampleRate > 0 {
                    box.sampleRate = format.mSampleRate
                }
                box.isFloat32 = format.mFormatID == kAudioFormatLinearPCM
                    && format.mBitsPerChannel == 32
                    && format.mFormatFlags & kAudioFormatFlagIsFloat != 0
                // Fresh DSP state per item: a poisoned
                // biquad/limiter persisted across tracks.
                box.eqState = [Double](repeating: 0, count: 2 * 10 * 4)
                box.lowpassState = [0, 0]
                box.limiterEnvelope = 0
                box.tapBufferCount = 0
                box.cachedEQVersion = -1
                box.singSmoothedLevel = Double(SingShared.level)
                box.singAIBlend = 0
                box.lastSingCorrectionL = 0
                box.lastSingCorrectionR = 0
                box.fallbackMidLowpass = 0
                box.fallbackSideLowpass = 0
                box.aiMidLowpass = 0
                box.aiSideLowpass = 0
                box.singStemEnvelope = 0
                box.lastTapMode = .none
                box.buffersSinceTapRecord = 0
                box.singStemTrust = 1
                box.singStemOffsetFrames = 0
                box.singAlignLocked = false
                box.singAlignCooldown = 0
                box.singPrevStemL = 0
                box.singPrevStemR = 0
                box.singAdaptedGain = 0
            },
            unprepare: nil,
            process: { tap, numberFrames, _, bufferListInOut, numberFramesOut, flagsOut in
                var timeRange = CMTimeRange()
                let status = MTAudioProcessingTapGetSourceAudio(
                    tap, numberFrames, bufferListInOut,
                    flagsOut, &timeRange, numberFramesOut)
                guard status == noErr else { return }
                let box = Unmanaged<AudioLevelBox>
                    .fromOpaque(MTAudioProcessingTapGetStorage(tap))
                    .takeUnretainedValue()
                guard box.isFloat32, box.sampleRate.isFinite,
                      box.sampleRate > 0 else {
                    SingShared.recordTap(mode: .none,
                                         positionSeconds: 0,
                                         stemRMS: 0,
                                         level: SingShared.level,
                                         generation: box.generation)
                    return
                }
                // UnsafeMutableAudioBufferListPointer is
                // not in scope on Mac Catalyst; walk the
                // AudioBufferList by hand instead (same
                // layout on iOS and Catalyst).
                let bufferCount = max(0, Int(bufferListInOut.pointee.mNumberBuffers))
                let buffersPtr = UnsafeMutableRawPointer(bufferListInOut)
                    .advanced(by: MemoryLayout<AudioBufferList>.offset(of: \.mBuffers) ?? 8)
                    .assumingMemoryBound(to: AudioBuffer.self)
                let buffers = UnsafeBufferPointer(start: buffersPtr,
                                                  count: bufferCount)
                // Sing: subtract the ML-separated vocal
                // stem scaled by (1 - level) before the
                // EQ chain, aligned by the tap's time
                // range. HLS/remote tracks have no stem
                // and use centre-channel attenuation of
                // the vocal band instead (bass preserved
                // by keeping the lowpassed mid intact).
                let singLevel = SingShared.level
                // Keep processing while the smoothed level
                // is still fading back to full, so turning
                // Sing off does not step either.
                if singLevel < 0.999 || box.singSmoothedLevel < 0.999 {
                    // Channel pointers for both layouts:
                    // non-interleaved (one buffer per
                    // channel) and interleaved stereo
                    // (one buffer, L/R alternating).
                    var leftPtr: UnsafeMutablePointer<Float>? = nil
                    var rightPtr: UnsafeMutablePointer<Float>? = nil
                    var frameStride = 1
                    var frameCount = 0
                    if buffers.count >= 2,
                       let d0 = buffers[0].mData, let d1 = buffers[1].mData {
                        leftPtr = d0.assumingMemoryBound(to: Float.self)
                        rightPtr = d1.assumingMemoryBound(to: Float.self)
                        frameCount = min(Int(buffers[0].mDataByteSize),
                                         Int(buffers[1].mDataByteSize))
                            / MemoryLayout<Float>.size
                    } else if buffers.count == 1,
                              buffers[0].mNumberChannels >= 2,
                              let d0 = buffers[0].mData {
                        let base = d0.assumingMemoryBound(to: Float.self)
                        leftPtr = base
                        rightPtr = base + 1
                        frameStride = 2
                        frameCount = Int(buffers[0].mDataByteSize)
                            / MemoryLayout<Float>.size / 2
                    }
                    // Only the frames the tap actually
                    // provided; the buffer list can be
                    // larger than numberFramesOut.
                    if numberFramesOut.pointee > 0 {
                        frameCount = min(frameCount,
                                         Int(numberFramesOut.pointee))
                    }
                    if let l = leftPtr, let r = rightPtr, frameCount > 0 {
                        // Grow the stem scratch once; after
                        // that this block allocates nothing.
                        if box.stemScratchL.count < frameCount {
                            box.stemScratchL = [Float](repeating: 0, count: frameCount)
                            box.stemScratchR = [Float](repeating: 0, count: frameCount)
                            box.stemCovered = [Bool](repeating: false, count: frameCount)
                        }
                        // Stem+gain snapshot for THIS
                        // item's generation only; a stale
                        // tap gets no stem and falls back.
                        let snapshot = SingShared.tapSnapshot(
                            generation: box.generation)
                        var stemRMS: Double? = nil
                        if let stem = snapshot.stem, timeRange.start.isValid {
                            let startSeconds = timeRange.start.seconds
                            if startSeconds.isFinite {
                                // Find the stem offset that
                                // aligns with THIS playback
                                // timeline (AAC priming /
                                // edit-list trim and decode
                                // resampler delay shift the
                                // decoded file against the
                                // tap time by up to tens of
                                // ms; calibration only aligns
                                // stem to decoded mix).
                                // Coarse-to-fine correlation
                                // over +-200 ms, at most every
                                // 32 buffers until locked. The
                                // old +-50 ms window was barely
                                // wider than AAC priming alone
                                // (~48 ms at 44.1 kHz), so the
                                // true offset could sit outside
                                // it and the search locked onto
                                // a pitch-period alias instead
                                // (2026-12-22 recording: Sing on,
                                // vocal still fully present).
                                if !box.singAlignLocked {
                                    if box.singAlignCooldown > 0 {
                                        box.singAlignCooldown -= 1
                                    } else if Double(singLevel) < 0.9 {
                                        box.singAlignCooldown = 8
                                        let margin = Int(0.20 * box.sampleRate)
                                        let searchCount = frameCount + margin * 2
                                        if box.stemSearchL.count < searchCount {
                                            box.stemSearchL = [Float](repeating: 0, count: searchCount)
                                            box.stemSearchR = [Float](repeating: 0, count: searchCount)
                                            box.stemSearchCovered = [Bool](repeating: false, count: searchCount)
                                        }
                                        let searchRMS = stem.readBlock(
                                            startSeconds: max(0, startSeconds - Double(margin) / box.sampleRate),
                                            frameCount: searchCount,
                                            sampleRate: box.sampleRate,
                                            leftOut: &box.stemSearchL,
                                            rightOut: &box.stemSearchR,
                                            covered: &box.stemSearchCovered)
                                        if searchRMS != nil {
                                            let seg = min(frameCount, 2048)
                                            var origE = 0.0
                                            for i in 0..<seg {
                                                let li = i * frameStride
                                                let o = (Double(l[li]) + Double(r[li])) / 2
                                                origE += o * o
                                            }
                                            if origE > 1e-6 {
                                                func corrAt(_ shift: Int) -> Double {
                                                    var dot = 0.0, stemE = 0.0, covOrigE = 0.0, cov = 0
                                                    for i in 0..<seg {
                                                        let idx = i + margin + shift
                                                        guard idx >= 0, idx < searchCount,
                                                              box.stemSearchCovered[idx] else { continue }
                                                        let li = i * frameStride
                                                        let o = (Double(l[li]) + Double(r[li])) / 2
                                                        let v = (Double(box.stemSearchL[idx])
                                                            + Double(box.stemSearchR[idx])) / 2
                                                        dot += o * v
                                                        stemE += v * v
                                                        covOrigE += o * o
                                                        cov += 1
                                                    }
                                                    guard cov > seg / 2, stemE > 0.04 * origE else { return -1 }
                                                    // Normalise by the covered
                                                    // frames' own energy, not the
                                                    // whole segment's: uncovered
                                                    // frames deflated the score
                                                    // and the lock often never
                                                    // happened.
                                                    // Slight bias to small
                                                    // offsets: periodic music
                                                    // correlates at pitch
                                                    // multiples too.
                                                    return dot / (covOrigE * stemE).squareRoot()
                                                        - Double(abs(shift)) / Double(margin) * 0.02
                                                }
                                                var bestShift = 0
                                                var bestCorr = -1.0
                                                var shift = -margin
                                                while shift <= margin {
                                                    let c = corrAt(shift)
                                                    if c > bestCorr { bestCorr = c; bestShift = shift }
                                                    shift += 64
                                                }
                                                if bestCorr > 0 {
                                                    let lo = max(-margin, bestShift - 64)
                                                    let hi = min(margin, bestShift + 64)
                                                    for cand in lo...hi {
                                                        let c = corrAt(cand)
                                                        if c > bestCorr { bestCorr = c; bestShift = cand }
                                                    }
                                                }
                                                // Lock only when subtracting at
                                                // this shift demonstrably
                                                // reduces energy; a bare
                                                // correlation peak on periodic
                                                // music can be a pitch-period
                                                // alias whose subtraction layers
                                                // a delayed vocal (the weird,
                                                // overlapping sound reported
                                                // 2026-12-20).
                                                if bestCorr > 0.22 {
                                                    var resE = 0.0, baseE = 0.0, covN = 0
                                                    let g = min(max(Double(snapshot.gain), 0.5), 1.3)
                                                    for i in 0..<seg {
                                                        let idx = i + margin + bestShift
                                                        guard idx >= 0, idx < searchCount,
                                                              box.stemSearchCovered[idx] else { continue }
                                                        let li = i * frameStride
                                                        let oL = Double(l[li]), oR = Double(r[li])
                                                        let aL = oL - g * Double(box.stemSearchL[idx])
                                                        let aR = oR - g * Double(box.stemSearchR[idx])
                                                        baseE += oL * oL + oR * oR
                                                        resE += aL * aL + aR * aR
                                                        covN += 1
                                                    }
                                                    if covN > seg / 2, baseE > 0, resE < baseE * 0.95 {
                                                        box.singStemOffsetFrames = bestShift
                                                        box.singAlignLocked = true
                                                        box.singStemTrust = 1
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                                stemRMS = stem.readBlock(
                                    startSeconds: max(0, startSeconds
                                        + Double(box.singStemOffsetFrames) / box.sampleRate),
                                    frameCount: frameCount,
                                    sampleRate: box.sampleRate,
                                    leftOut: &box.stemScratchL,
                                    rightOut: &box.stemScratchR,
                                    covered: &box.stemCovered)
                            }
                        }
                        let alpha = 1.0 - exp(-2.0 * Double.pi * 150.0 / box.sampleRate)
                        // ~30 ms level smoothing, ~15 ms
                        // AI/simple crossfade, per sample.
                        // Raw 16 ms UI steps were zipper
                        // crackle; the hard per-frame switch
                        // at the separation frontier (and
                        // the instant switch when the stem
                        // published) clicked between two
                        // very different mids.
                        let levelCoeff = 1.0 - exp(-1.0 / (0.03 * box.sampleRate))
                        let blendCoeff = 1.0 - exp(-1.0 / (0.015 * box.sampleRate))
                        let targetLevel = Double(singLevel)
                        // Stem trust, measured on the tap
                        // but NOT re-litigating calibration
                        // every buffer. The old check
                        // demanded >3% total-energy
                        // reduction on every ~10-90 ms
                        // buffer and decayed 0.25/buffer:
                        // any instrumental or quiet-vocal
                        // passage (stem = leakage, nothing
                        // to cancel) collapsed trust in
                        // 3 buffers and AI never came back
                        // (2026-12-19: separation finished,
                        // status stuck on simple mode).
                        // Now: only judge buffers where the
                        // stem is actually loud (vocal
                        // present), any real residual drop
                        // counts, and trust moves slowly
                        // (~seconds), so a genuinely wrong
                        // stem still falls back but a
                        // normal song stays on AI.
                        // Effective subtraction gain: the
                        // tap-adapted value once seeded,
                        // otherwise the calibration gain.
                        if box.singAdaptedGain <= 0, snapshot.stem != nil {
                            box.singAdaptedGain = min(
                                max(Double(snapshot.gain), 0.5), 1.3)
                        }
                        if let stemRMS, targetLevel < 0.9 {
                            var origE = 0.0, aiE = 0.0, stemE = 0.0, cov = 0
                            var dot = 0.0
                            let remove0 = (1 - targetLevel)
                                * box.singAdaptedGain
                            for i in 0..<frameCount where box.stemCovered[i] {
                                let li = i * frameStride
                                let oL = Double(l[li]), oR = Double(r[li])
                                let sL = Double(box.stemScratchL[i])
                                let sR = Double(box.stemScratchR[i])
                                let aL = oL - remove0 * sL
                                let aR = oR - remove0 * sR
                                origE += oL * oL + oR * oR
                                aiE += aL * aL + aR * aR
                                stemE += sL * sL + sR * sR
                                dot += oL * sL + oR * sR
                                cov += 1
                            }
                            _ = stemRMS
                            if cov > frameCount / 2, origE > 1e-6,
                               stemE > 0.04 * origE {
                                // A vocal stem cannot be
                                // louder than the mix it came
                                // from. KARA_2 fed the full
                                // mix produced exactly that
                                // (stem RMS 0.334, 2026-12-21)
                                // and subtracting it layered a
                                // shifted vocal (chorus) while
                                // Settings claimed AI was
                                // applying. Treat it as a bad
                                // stem so trust collapses and
                                // the simple mode takes over.
                                let good = aiE < origE * 0.995
                                    && stemE < 1.44 * origE
                                box.singStemTrust += 0.01
                                    * ((good ? 1.0 : 0.0) - box.singStemTrust)
                                // A locked offset that stops
                                // cancelling (seek into a
                                // differently-trimmed region,
                                // wrong alias) re-opens the
                                // alignment search instead of
                                // sitting on simple mode.
                                if box.singStemTrust < 0.20, box.singAlignLocked {
                                    box.singAlignLocked = false
                                    box.singAlignCooldown = 0
                                    box.singStemTrust = 0.5
                                }
                                // Adapt the subtraction gain
                                // toward this buffer's
                                // least-squares optimum
                                // (dot / stemE is the total
                                // coefficient that minimises
                                // the residual energy), so
                                // passages where the stem
                                // comes out quieter than the
                                // calibration chunk still get
                                // subtracted at full strength
                                // instead of leaving the lead
                                // clearly audible. Only on a
                                // locked alignment: adapting
                                // against a guessed offset
                                // fits noise. ~0.5 s time
                                // constant, independent of
                                // the tap buffer size.
                                if box.singAlignLocked, dot > 0 {
                                    let optimal = dot / stemE
                                        / max(1 - targetLevel, 0.5)
                                    let targetGain = min(
                                        max(optimal, 0.5), 2.2)
                                    let coeff = 1.0 - exp(
                                        -Double(frameCount)
                                        / (0.5 * box.sampleRate))
                                    box.singAdaptedGain += coeff
                                        * (targetGain
                                           - box.singAdaptedGain)
                                }
                            }
                        }
                        // Until the alignment search locks, the stem's
                        // position against the playback timeline is
                        // unverified; subtracting it at a guessed
                        // offset layers a delayed vocal over the
                        // original. The simple mode covers the
                        // playhead until the lock lands.
                        let stemTrusted = box.singAlignLocked
                            && box.singStemTrust > 0.20
                        var coveredFrames = 0
                        for i in 0..<frameCount {
                            let li = i * frameStride
                            let originalL = Double(l[li])
                            let originalR = Double(r[li])
                            box.singSmoothedLevel += levelCoeff
                                * (targetLevel - box.singSmoothedLevel)
                            if abs(box.singSmoothedLevel - targetLevel) < 0.0005 {
                                box.singSmoothedLevel = targetLevel
                            }
                            let level = box.singSmoothedLevel
                            let covered = stemTrusted && stemRMS != nil && box.stemCovered[i]
                            if covered { coveredFrames += 1 }
                            box.singAIBlend += blendCoeff
                                * ((covered ? 1.0 : 0.0) - box.singAIBlend)
                            if box.singAIBlend < 0.0005 { box.singAIBlend = 0 }
                            if box.singAIBlend > 0.9995 { box.singAIBlend = 1 }
                            let mid = (originalL + originalR) / 2
                            let side = (originalL - originalR) / 2
                            // Track the fallback lowpasses on
                            // every frame (state only) so
                            // simple-mode frames after AI
                            // frames do not start stale.
                            box.fallbackMidLowpass += alpha
                                * (mid - box.fallbackMidLowpass)
                            box.fallbackSideLowpass += alpha
                                * (side - box.fallbackSideLowpass)
                            // Simple mode: attenuate the mid
                            // vocal band, and the side vocal
                            // band too (to 4% at level 0;
                            // 25% left the stereo reverb and
                            // panned harmony clearly audible
                            // over the removed dry vocal).
                            let newMid = box.fallbackMidLowpass
                                + level * (mid - box.fallbackMidLowpass)
                            let sideFactor = 0.04 + 0.96 * level
                            let newSide = box.fallbackSideLowpass
                                + sideFactor * (side - box.fallbackSideLowpass)
                            let simpleL = newMid + newSide
                            let simpleR = newMid - newSide
                            // Slew-limit the stem: chunk
                            // seams / fp16 artefacts put
                            // single-sample steps in it
                            // that subtraction turns into
                            // crackle. A real vocal sample
                            // never moves this fast.
                            // No slew limiting: clipping the
                            // stem's slope is a nonlinear
                            // distortion, so subtraction left a
                            // residue of every loud/high vocal
                            // sample. Chunk seams are already
                            // crossfaded in the stem write.
                            // A missed read leaves scratch samples from the previous block.
                            // Fade the last correction out without replaying that block.
                            if !covered {
                                box.aiMidLowpass = box.fallbackMidLowpass
                                box.aiSideLowpass = box.fallbackSideLowpass
                                // ~350 ms release at 44.1 kHz,
                                // matching the gate envelope
                                // below, so a stale singing
                                // gate does not greet the next
                                // covered frame after a long
                                // frontier gap.
                                box.singStemEnvelope *= 0.999935
                                l[li] = Float(simpleL + box.singAIBlend * box.lastSingCorrectionL)
                                r[li] = Float(simpleR + box.singAIBlend * box.lastSingCorrectionR)
                                continue
                            }
                            let stemL = Double(box.stemScratchL[i])
                            let stemR = Double(box.stemScratchR[i])
                            let remove = (1 - level)
                                * (box.singAdaptedGain > 0
                                   ? box.singAdaptedGain
                                   : min(max(Double(snapshot.gain), 0.5), 1.3))
                            let rawAiL = originalL - remove * stemL
                            let rawAiR = originalR - remove * stemR
                            // Mop up what subtraction leaves:
                            // a lightweight stem correlates
                            // only ~0.6 with the mix, so the
                            // lead survives subtraction at a
                            // clearly audible level. The AI
                            // result therefore also gets a
                            // vocal-band attenuation, gated
                            // by the stem's own envelope:
                            // while the stem says someone is
                            // singing, the mid band goes to
                            // 2% and the side band to 4% at
                            // level 0 (the side band at 20%
                            // left stereo reverb and panned
                            // harmony plainly audible), and
                            // between phrases it relaxes to
                            // 8% / 15% so the
                            // accompaniment's centre does
                            // not stay thinned through
                            // intros and breaks. The gate
                            // reaches full strength at a
                            // stem envelope of ~0.033 and
                            // holds ~350 ms, so quiet verses
                            // and the gaps between syllables
                            // no longer let the residual
                            // pump back up. Bass below the
                            // lowpass is preserved either
                            // way, and level 1 is untouched.
                            let stemMid = abs((stemL + stemR) / 2)
                            let envCoeff = stemMid > box.singStemEnvelope
                                ? 1.0 - exp(-1.0 / (0.003 * box.sampleRate))
                                : 1.0 - exp(-1.0 / (0.35 * box.sampleRate))
                            box.singStemEnvelope += envCoeff
                                * (stemMid - box.singStemEnvelope)
                            let singGate = min(1, box.singStemEnvelope * 30)
                            let aiMid = (rawAiL + rawAiR) / 2
                            let aiSide = (rawAiL - rawAiR) / 2
                            box.aiMidLowpass += alpha
                                * (aiMid - box.aiMidLowpass)
                            box.aiSideLowpass += alpha
                                * (aiSide - box.aiSideLowpass)
                            let mopMid = 1 - (0.92 + 0.06 * singGate) * (1 - level)
                            let mopSide = 1 - (0.85 + 0.11 * singGate) * (1 - level)
                            let newAiMid = box.aiMidLowpass
                                + mopMid * (aiMid - box.aiMidLowpass)
                            let newAiSide = box.aiSideLowpass
                                + mopSide * (aiSide - box.aiSideLowpass)
                            let aiL = newAiMid + newAiSide
                            let aiR = newAiMid - newAiSide
                            let blend = box.singAIBlend
                            box.lastSingCorrectionL = aiL - simpleL
                            box.lastSingCorrectionR = aiR - simpleR
                            l[li] = Float(simpleL + blend * box.lastSingCorrectionL)
                            r[li] = Float(simpleR + blend * box.lastSingCorrectionR)
                        }
                        // Diagnostics every 16 buffers
                        // only (immediate mode-change
                        // records made Settings flicker
                        // at the separation frontier).
                        // "AI" requires the subtraction
                        // to actually be audible: most
                        // frames covered, blend ramped
                        // up, level actually lowered and
                        // a non-silent stem — covered
                        // frames alone flashed AI while
                        // the blend/stem did nothing.
                        let coverage = frameCount > 0
                            ? Double(coveredFrames) / Double(frameCount) : 0
                        let mode: SingShared.TapMode =
                            (coverage > 0.9 && box.singAIBlend > 0.9
                             && singLevel < 0.9 && (stemRMS ?? 0) > 0.0005)
                            ? .ai
                            : (coverage > 0.1 && box.singAIBlend > 0.1
                               && singLevel < 0.9 && (stemRMS ?? 0) > 0.0005)
                            ? .mixed : .fallback
                        box.buffersSinceTapRecord += 1
                        if box.buffersSinceTapRecord >= 16 {
                            box.lastTapMode = mode
                            box.buffersSinceTapRecord = 0
                            SingShared.recordTap(
                                mode: mode,
                                positionSeconds: timeRange.start.isValid
                                    && timeRange.start.seconds.isFinite
                                    ? timeRange.start.seconds : 0,
                                stemRMS: stemRMS ?? 0,
                                level: singLevel,
                                generation: box.generation,
                                alignOffsetMs: box.singAlignLocked
                                    ? Double(box.singStemOffsetFrames)
                                        / box.sampleRate * 1000 : nil,
                                stemTrust: box.singStemTrust)
                        }
                    }
                }
                // React mainly to low frequencies — kick
                // drum and bass: a one-pole lowpass around
                // 150 Hz per channel before measuring.
                // 5-band peaking EQ from Settings
                // (gains in dB, keys eqBand0...eqBand4).
                box.tapBufferCount += 1
                if let eq = EQShared.snapshot(after: box.cachedEQVersion) {
                    box.cachedEQVersion = eq.version
                    let gains = eq.gains
                    let preampDb = eq.preampDb
                    let maxBoost = max(0, gains.max() ?? 0)
                    var overlap = 0.0
                    for band in 0..<9 {
                        overlap = max(overlap, min(max(0, gains[band]), max(0, gains[band + 1])) * 0.35)
                    }
                    let headroom = maxBoost * 0.5 + overlap
                    box.cachedOutputGain = pow(10.0, (preampDb - headroom) / 20.0)
                    box.cachedSpatial = eq.spatial
                    let freqs = [32.0, 64.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0, 16000.0]
                    var coeffs: [[Double]] = []
                    for band in 0..<10 {
                        let gain = gains[band]
                        if abs(gain) < 0.1 {
                            coeffs.append([1, 0, 0, 0, 0])
                            continue
                        }
                        let a = pow(10.0, gain / 40.0)
                        let w = 2.0 * Double.pi * freqs[band] / box.sampleRate
                        let alphaQ = sin(w) / (2.0 * 1.4)
                        let cosW = cos(w)
                        let b0 = 1 + alphaQ * a
                        let b1 = -2 * cosW
                        let b2 = 1 - alphaQ * a
                        let a0 = 1 + alphaQ / a
                        let a1 = -2 * cosW
                        let a2 = 1 - alphaQ / a
                        coeffs.append([b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0])
                    }
                    box.cachedCoeffs = coeffs
                }
                let coeffs = box.cachedCoeffs
                let outputGain = box.cachedOutputGain
                let alpha = 1.0 - exp(-2.0 * Double.pi * 120.0 / box.sampleRate)
                var sum = 0.0
                var count = 0
                // Only frames the tap actually provided,
                // in both layouts. The old EQ/spatial
                // loops ran over full buffer capacity and
                // treated interleaved stereo as planar
                // mono (channel-0 state alternating L/R).
                let validFrames = numberFramesOut.pointee > 0
                    ? Int(numberFramesOut.pointee) : Int.max
                var channels: [(ptr: UnsafeMutablePointer<Float>,
                                stride: Int, channel: Int, frames: Int)] = []
                if buffers.count >= 2 {
                    for channel in 0..<min(buffers.count, 2) {
                        if let data = buffers[channel].mData {
                            let frames = min(
                                Int(buffers[channel].mDataByteSize)
                                    / MemoryLayout<Float>.size,
                                validFrames)
                            channels.append((
                                data.assumingMemoryBound(to: Float.self),
                                1, channel, frames))
                        }
                    }
                } else if buffers.count == 1, let data = buffers[0].mData {
                    let base = data.assumingMemoryBound(to: Float.self)
                    let total = Int(buffers[0].mDataByteSize)
                        / MemoryLayout<Float>.size
                    if buffers[0].mNumberChannels >= 2 {
                        let frames = min(total / 2, validFrames)
                        channels.append((base, 2, 0, frames))
                        channels.append((base + 1, 2, 1, frames))
                    } else {
                        channels.append((base, 1, 0, min(total, validFrames)))
                    }
                }
                for entry in channels {
                    let samples = entry.ptr
                    let channel = entry.channel
                    var state = channel < box.lowpassState.count
                        ? box.lowpassState[channel] : 0
                    for i in 0..<entry.frames {
                        let idx = i * entry.stride
                        var x = Double(samples[idx])
                        if channel < 2 {
                            for band in 0..<10 {
                                let c = coeffs[band]
                                if c[1] == 0 && c[2] == 0 { continue }
                                let s = (channel * 10 + band) * 4
                                let y = c[0] * x + c[1] * box.eqState[s]
                                    + c[2] * box.eqState[s + 1]
                                    - c[3] * box.eqState[s + 2]
                                    - c[4] * box.eqState[s + 3]
                                box.eqState[s + 1] = box.eqState[s]
                                box.eqState[s] = x
                                box.eqState[s + 3] = box.eqState[s + 2]
                                box.eqState[s + 2] = y
                                x = y
                            }
                            var v = x * outputGain
                            let attack = 1.0 - exp(-1.0 / (0.001 * box.sampleRate))
                            let release = 1.0 - exp(-1.0 / (0.065 * box.sampleRate))
                            let a = abs(v)
                            let coeff = a > box.limiterEnvelope ? attack : release
                            box.limiterEnvelope += coeff * (a - box.limiterEnvelope)
                            let ceiling = 0.891
                            if box.limiterEnvelope > ceiling {
                                v *= ceiling / box.limiterEnvelope
                            }
                            let av = abs(v)
                            samples[idx] = Float(av <= 0.7 ? v : (v > 0 ? 1 : -1) * (0.7 + 0.191 * tanh((av - 0.7) / 0.191)))
                        }
                        state += alpha * (Double(samples[idx]) - state)
                        sum += state * state
                    }
                    if channel < box.lowpassState.count {
                        box.lowpassState[channel] = state
                    }
                    count += entry.frames
                }
                if box.cachedSpatial, channels.count >= 2 {
                    let l = channels[0], r = channels[1]
                    let n = min(l.frames, r.frames)
                    for i in 0..<n {
                        let li = i * l.stride, ri = i * r.stride
                        let mid = (Double(l.ptr[li]) + Double(r.ptr[ri])) / 2
                        let side = (Double(l.ptr[li]) - Double(r.ptr[ri])) / 2 * 1.5
                        l.ptr[li] = Float(max(-1, min(1, mid + side)))
                        r.ptr[ri] = Float(max(-1, min(1, mid - side)))
                    }
                }
                if count > 0 {
                    let rms = (sum / Double(count)).squareRoot()
                    // Kick onset only: how far the low end jumps
                    // above its recent average, so sustained bass
                    // does not keep the background swollen.
                    let onset = max(0, rms - box.slowEnvelope * 1.15)
                    box.slowEnvelope += 0.04 * (rms - box.slowEnvelope)
                    box.store(onset * 2.2)
                }
            }
        )
        var tap: MTAudioProcessingTap?
        let status = MTAudioProcessingTapCreate(
            kCFAllocatorDefault, &callbacks,
            kMTAudioProcessingTapCreationFlag_PostEffects, &tap)
        return status == noErr ? tap : nil
    }

    private func install(_ item: AVPlayerItem, localURL: URL?, videoId: String) {
        currentLocalURL = localURL
        pruneAudioCache()
        // Detach the old item's tap before the new
        // item exists, so old/new taps never coexist.
        player.currentItem?.audioMix = nil
        let itemGeneration = SingController.shared.trackInstalled(videoId: videoId, localURL: localURL, playhead: 0)
        // Observe the audio level for the background
        // pulse. The
        // same tap carries EQ and Sing, so if the
        // audio track is not loadable yet (HLS items
        // in particular) it must be retried: giving up
        // silently left EQ and Sing dead for the whole
        // song, intermittently.
        Task { @MainActor [weak self] in
            for attempt in 0..<20 {
                guard let self, self.player.currentItem === item else { return }
                if let track = try? await item.asset.loadTracks(withMediaType: .audio).first,
                   let tap = self.makeAudioTap(generation: itemGeneration) {
                    let params = AVMutableAudioMixInputParameters(track: track)
                    params.audioTapProcessor = tap
                    let mix = AVMutableAudioMix()
                    mix.inputParameters = [params]
                    item.audioMix = mix
                    if attempt > 0 {
                        AppLog.log("オーディオタップを\(attempt + 1)回目で設置")
                    }
                    return
                }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            AppLog.log("オーディオタップを設置できなかった（EQ/Sing無効）")
        }
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            if item.status == .failed {
                let nsError = item.error as NSError?
                let reason = item.error?.localizedDescription ?? "Unknown playback error"
                let detail = nsError.map { " (\($0.domain) \($0.code))" } ?? ""
                Task { @MainActor in
                    guard let self else { return }
                    // One retry through the URLSession download path; with a
                    // PO token on the URL the full file is served.
                    if let track = self.currentTrack {
                        // A prefetched file that fails to
                        // play must not be offered again.
                        self.prefetchedTracks[track.videoId] = nil
                    }
                    if self.streamRetryCount < 2, let track = self.currentTrack {
                        // The manifest answered but a segment
                        // 404s: the minted URL went stale.
                        // Fetch a fresh stream and try again.
                        self.streamRetryCount += 1
                        AppLog.log("プレイヤー失敗のため新しいストリームで再試行 (\(self.streamRetryCount))")
                        self.player.replaceCurrentItem(with: nil)
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        await self.start(track: track)
                    } else if let track = self.currentTrack,
                              videoId != track.videoId,
                              !self.substitutionFallbackTried {
                        // The substituted id resolved but
                        // the player cannot play it, and
                        // the stream retries kept handing
                        // back the same cached substitution.
                        // Drop it and re-resolve excluding
                        // it, rather than playing the
                        // track's own MV edit.
                        self.substitutionFallbackTried = true
                        self.excludedSubstitutionId = videoId
                        self.streamRetryCount = 0
                        InnertubeClient.shared.forgetSubstitution(for: track)
                        AppLog.log("差し替え音源が再生できないため別のアルバム音源で再試行: \(videoId)")
                        self.player.replaceCurrentItem(with: nil)
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        await self.start(track: track)
                    } else if !self.usedDownloadFallback, let track = self.currentTrack, let remote = self.pendingRemoteURL {
                        self.usedDownloadFallback = true
                        await self.startDownloadFallback(track: track, remoteURL: remote)
                    } else {
                        AppLog.log("プレイヤー失敗: \(reason)\(detail) [\(InnertubeClient.shared.lastStreamDiagnostic)]")
                        self.errorMessage = "再生に失敗しました。もう一度お試しください。"
                        self.isLoading = false
                        self.isPlaying = false
                    }
                }
            }
        }
        switch AppSettings.currentAudioQuality() {
        case "low":
            item.preferredPeakBitRate = 64_000
        case "standard":
            item.preferredPeakBitRate = 128_000
        default:
            item.preferredPeakBitRate = 0
        }
        player.replaceCurrentItem(with: item)
        if crossfadeEnabled, fadeInPending {
            // Start silent; the clock observer ramps the
            // gain up over the first seconds.
            fadeFactor = 0
        }
        applyPlaybackVolume()
        if let endObserver = endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                self.handleTrackEnd()
            }
        }
        player.play()
        isPlaying = true
        isLoading = false
        updateNowPlayingInfo()
        // The current track is installed and playing;
        // only now start fetching the next one, so the
        // prefetch never competes with this track's own
        // resolution/download.
        schedulePrefetch()
    }

    /// Settings is about to clear every cache: stop
    /// the prefetch so it cannot recreate a deleted
    /// file, drop prefetch records, and hand back
    /// the installed track's file to preserve.
    func prepareForCacheClear() -> URL? {
        prefetchTask?.cancel()
        prefetchTask = nil
        prefetchingVideoId = nil
        prefetchedTracks.removeAll()
        return currentLocalURL
    }

    /// Keeps downloaded songs within the Settings
    /// track-cache limit, preserving the installed
    /// track and the next prefetched track.
    private func pruneAudioCache() {
        let nextURL = nextTrackForPrefetch.flatMap {
            prefetchedTracks[$0.videoId]?.localURL
        }
        let deleted = AppSettings.pruneAudioCache(
            preserving: [currentLocalURL, nextURL])
        if !deleted.isEmpty {
            prefetchedTracks = prefetchedTracks.filter {
                !deleted.contains($0.value.localURL)
            }
        }
    }

    // MARK: - Next-track prefetch

    /// The track that starts when the current one
    /// ends, as far as the queue knows: the queue
    /// successor, or the repeat-all wrap to the head.
    /// Repeat-one restarts the same item, and the
    /// automix's pick is not known until the queue
    /// runs out, so neither prefetches.
    private var nextTrackForPrefetch: Track? {
        guard let current = currentTrack, repeatMode != .one else { return nil }
        if let index = currentQueueIndex, index + 1 < queue.count {
            return queue[index + 1]
        }
        if repeatMode == .all, let first = queue.first,
           first.videoId != current.videoId {
            return first
        }
        return nil
    }

    /// Resolves and downloads the next track in the
    /// background while the current one plays. Called
    /// after every install and whenever the queue,
    /// shuffle, or repeat mode changes the successor.
    /// While the current track is still loading this
    /// does nothing — install() calls it again once
    /// playback is under way, so the prefetch never
    /// slows the current track's start. A prefetch
    /// for a track that is no longer next is
    /// cancelled; a finished cache file simply stays.
    /// Failures are silent: the ordinary start flow
    /// resolves and downloads as before.
    private func schedulePrefetch() {
        guard currentTrack != nil, !isLoading, player.currentItem != nil else { return }
        // A local file needs no prefetch; start()
        // installs it directly at switch time.
        guard let next = nextTrackForPrefetch, !next.isLocal else {
            prefetchTask?.cancel()
            prefetchTask = nil
            prefetchingVideoId = nil
            return
        }
        if prefetchingVideoId == next.videoId { return }
        if let done = prefetchedTracks[next.videoId],
           FileManager.default.fileExists(atPath: done.localURL.path) {
            prefetchTask?.cancel()
            prefetchTask = nil
            prefetchingVideoId = nil
            return
        }
        prefetchTask?.cancel()
        prefetchingVideoId = next.videoId
        prefetchTask = Task { [weak self] in
            await self?.prefetch(next)
        }
    }

    private func prefetch(_ track: Track) async {
        defer {
            if prefetchingVideoId == track.videoId {
                prefetchingVideoId = nil
                prefetchTask = nil
            }
        }
        do {
            // The same resolution path as start(),
            // Premium substitution included, but with
            // avoidHLS pinned off for this call only:
            // the retry state belongs to the playing
            // track and must not leak into (or be
            // overwritten by) the prefetch.
            var playId = await InnertubeClient.shared.playbackVideoId(for: track)
            let resolved: ResolvedStream
            do {
                resolved = try await InnertubeClient.shared.streamURL(videoId: playId, avoidHLS: false)
            } catch {
                guard error.localizedDescription.contains("Music Premium"),
                      let substitute = await InnertubeClient.shared.premiumSubstitute(for: track),
                      substitute != playId
                else { throw error }
                playId = substitute
                resolved = try await InnertubeClient.shared.streamURL(videoId: playId, avoidHLS: false)
            }
            if resolved.isHLS {
                // An HLS manifest has no file to cache;
                // start() resolves it again at switch
                // time, as before.
                AppLog.log("先読み: HLSのためキャッシュなし")
                return
            }
            let localURL = try await Self.localPlaybackURL(
                remoteURL: resolved.url, videoId: playId,
                userAgent: InnertubeClient.mediaUserAgent(forClientLabel: resolved.clientLabel))
            try Task.checkCancellation()
            prefetchedTracks[track.videoId] = PrefetchedTrack(
                playId: playId, localURL: localURL,
                loudnessDb: resolved.loudnessDb,
                lengthSeconds: resolved.lengthSeconds)
            pruneAudioCache()
            AppLog.log("先読み完了: \(track.title)")
        } catch {
            // Silent by design — no error surface; the
            // switch falls back to resolving then.
            AppLog.log("先読み失敗（通常再生に影響なし）: \(error.localizedDescription)")
        }
    }

    private func startDownloadFallback(track: Track, remoteURL: URL) async {
        do {
            let localURL = try await Self.localPlaybackURL(remoteURL: remoteURL, videoId: track.videoId, userAgent: pendingMediaUA ?? InnertubeClient.iosUserAgent)
            guard currentTrack?.videoId == track.videoId else { return }
            install(AVPlayerItem(url: localURL), localURL: localURL, videoId: track.videoId)
        } catch {
            isLoading = false
            isPlaying = false
            AppLog.log("ダウンロード再試行後も再生失敗: \(error.localizedDescription) [\(InnertubeClient.shared.lastStreamDiagnostic)]")
            errorMessage = "再生に失敗しました。もう一度お試しください。"
        }
    }

    /// Preflight: probe the resolved URL from the same URLSession stack
    /// (a 2-byte range request, presenting as the minting client) and log
    /// what was chosen and what the server actually answers, before
    /// AVPlayer is involved. Diagnostic only; playback proceeds either way.
    private static func preflight(_ stream: ResolvedStream) async {
        var request = URLRequest(url: stream.url)
        request.setValue(InnertubeClient.mediaUserAgent(forClientLabel: stream.clientLabel), forHTTPHeaderField: "User-Agent")
        request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
        let query = URLComponents(url: stream.url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let mimeParam = query.first { $0.name == "mime" }?.value ?? "-"
        let expireParam = query.first { $0.name == "expire" }?.value ?? "-"
        let head = "プリフライト: client=\(stream.clientLabel) itag=\(stream.itag.map(String.init) ?? "-") mimeType=\(stream.mimeType ?? "-") host=\(stream.url.host ?? "-") mime=\(mimeParam) expire=\(expireParam) hls=\(stream.isHLS)"
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                let contentType = http.value(forHTTPHeaderField: "Content-Type") ?? "-"
                let length = http.value(forHTTPHeaderField: "Content-Length") ?? "-"
                AppLog.log("\(head) -> HTTP \(http.statusCode), Content-Type \(contentType), Content-Length \(length)")
            } else {
                AppLog.log("\(head) -> non-HTTP response")
            }
        } catch {
            AppLog.log("\(head) -> 失敗: \(error.localizedDescription)")
        }
    }

    // The audio is downloaded with URLSession (presenting as the client
    // that minted the URL) and played from the local file. Files are
    // cached per video in the temp directory.
    private static func localPlaybackURL(remoteURL: URL, videoId: String, userAgent: String) async throws -> URL {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("lyricflow-\(videoId).m4a")
        if FileManager.default.fileExists(atPath: fileURL.path) {
            // A leftover partial file (kill mid-write
            // in an older build) must not be trusted:
            // playback and Sing separation would both
            // work from a truncated song.
            let attributes = try? FileManager.default.attributesOfItem(
                atPath: fileURL.path)
            let size = (attributes?[.size] as? NSNumber)?.intValue ?? 0
            if size >= 50_000 { return fileURL }
            try? FileManager.default.removeItem(at: fileURL)
        }
        // googlevideo answers range requests but 403s a plain full GET
        // and also 403s a 1 MB range (measured on device, v2.2 log:
        // a 2-byte range answers 206 while bytes=0-1048575 answers
        // 403), so fetch in 256 KB ranges and assemble. If a range is
        // still refused, halve it and retry the same offset.
        var chunk = 262_144
        var data = Data()
        var total: Int? = nil
        while total == nil || data.count < total! {
            // A cancelled prefetch stops between ranges
            // instead of finishing a download nobody
            // is waiting for.
            try Task.checkCancellation()
            var request = URLRequest(url: remoteURL)
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("bytes=\(data.count)-\(data.count + chunk - 1)", forHTTPHeaderField: "Range")
            let (part, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 206 || http.statusCode == 200 else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                // Shrinking only helps a refused first range. A
                // 403 after bytes already arrived is the 1 MiB cap
                // on a tokenless URL; smaller ranges past it are
                // refused too (the 2026-12-24 log), so fail at once
                // and let the caller re-resolve through the
                // PO-token clients instead of shrinking in vain.
                if code == 403, data.isEmpty, chunk > 65_536 {
                    chunk /= 2
                    AppLog.log("ダウンロード: offset \(data.count) で403、範囲を\(chunk) bytesに縮めて再試行")
                    continue
                }
                throw InnertubeError.badResponse("Audio download returned HTTP \(code) at offset \(data.count)")
            }
            if total == nil, let range = http.value(forHTTPHeaderField: "Content-Range"),
               let slash = range.lastIndex(of: "/"), let n = Int(range[range.index(after: slash)...]) {
                total = n
            }
            if part.isEmpty { break }
            data.append(part)
            if http.statusCode == 200 { break }
        }
        AppLog.log("ダウンロード本体: \(data.count) bytes")
        if data.count < 50_000 {
            throw InnertubeError.badResponse("Audio download suspiciously small (\(data.count) bytes)")
        }
        try Task.checkCancellation()
        try? FileManager.default.removeItem(at: fileURL)
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    private func loadArtwork(for track: Track) async {
        // An imported track's jacket is the file
        // beside its audio; there is no remote
        // cover to resolve or upgrade.
        if track.isLocal {
            displayArtworkURL = track.thumbnailURL
            if let url = track.thumbnailURL,
               let data = try? Data(contentsOf: url),
               let image = UIImage(data: data),
               currentTrack?.videoId == track.videoId {
                artworkImage = image
                backgroundImage = Self.downscaled(image, to: 160)
                backgroundPalette = Self.palette(of: image)
                if let average = Self.averageColor(of: image) {
                    dominantColor = average
                }
                updateNowPlayingInfo()
            }
            return
        }
        // The player's artwork is shown at up to ~330pt
        // wide (nearly 1000 device pixels), so the shared
        // 540px thumbnail renders soft (ジャケ写の画質が悪い). The display copy
        // is fetched at 1080 instead; list rows keep 540.
        // Album artwork lives on googleusercontent; anything else
        // (an i.ytimg.com frame) is a video still, not the cover.
        // A video still is never put on screen, not even while
        // the album's cover art resolves: the placeholder stands
        // until the resolved cover lands.
        let isVideoStill = track.thumbnailURLString.contains("ytimg.com")
        var url: URL?
        if isVideoStill {
            if let resolved = await InnertubeClient.shared.albumArtworkURL(for: track),
               let resolvedURL = URL(string: InnertubeClient.upgradedThumbnailURL(resolved, size: 1080)) {
                guard currentTrack?.videoId == track.videoId else { return }
                displayArtworkURL = resolvedURL
                url = resolvedURL
            }
        } else {
            displayArtworkURL = URL(string: InnertubeClient.upgradedThumbnailURL(track.thumbnailURLString, size: 1080))
            url = displayArtworkURL
        }
        // The upgraded or resolved cover can fail to
        // load where the track's own thumbnail would
        // have worked; fall back to that rather than
        // leaving the header on its placeholder --
        // unless the track's own image is the video
        // still, which stays off screen.
        var candidates: [URL] = []
        if let url { candidates.append(url) }
        if !isVideoStill, let own = track.thumbnailURL,
           !candidates.contains(own) {
            candidates.append(own)
        }
        for candidate in candidates {
            guard currentTrack?.videoId == track.videoId else { return }
            if let (data, _) = try? await URLSession.shared.data(from: candidate),
               let image = UIImage(data: data) {
                if currentTrack?.videoId == track.videoId {
                    artworkImage = image
                    displayArtworkURL = candidate
                    backgroundImage = Self.downscaled(image, to: 160)
                    backgroundPalette = Self.palette(of: image)
                    if let average = Self.averageColor(of: image) {
                        dominantColor = average
                    }
                    updateNowPlayingInfo()
                }
                return
            }
        }
    }

    static func downscaled(_ image: UIImage, to side: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side), format: format
        ).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }

    /// Up to five colours from the artwork: pixels of
    /// a small copy are bucketed, the fullest buckets
    /// win with a minimum separation so near-duplicates
    /// do not crowd out the accent colours, and the
    /// result is ordered vivid-first for the
    /// background pools.
    static func palette(of image: UIImage) -> [UIColor] {
        let side = 48
        let small = downscaled(image, to: CGFloat(side))
        guard let cg = small.cgImage else { return [] }
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let context = CGContext(
            data: &pixels, width: side, height: side,
            bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return [] }
        context.draw(cg, in: CGRect(x: 0, y: 0, width: side, height: side))
        struct Bucket {
            var r = 0.0; var g = 0.0; var b = 0.0
            var weight = 0.0; var count = 0
        }
        var buckets: [Int: Bucket] = [:]
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]), g = Double(pixels[i + 1]), b = Double(pixels[i + 2])
            let key = (Int(r) >> 5) << 6 | (Int(g) >> 5) << 3 | (Int(b) >> 5)
            // Vivid pixels weigh more in their bucket's
            // average, so thin neon lines are not
            // averaged away into the dark room around
            // them.
            let vivid = max(r, g, b) - min(r, g, b)
            let w = 1.0 + vivid / 32.0
            var bucket = buckets[key] ?? Bucket()
            bucket.r += r * w; bucket.g += g * w; bucket.b += b * w
            bucket.weight += w; bucket.count += 1
            buckets[key] = bucket
        }
        // Rank by area, but a vivid colour counts for
        // more than its area.
        let sorted = buckets.values.sorted { lhs, rhs in
            func score(_ bucket: Bucket) -> Double {
                let r = bucket.r / bucket.weight
                let g = bucket.g / bucket.weight
                let b = bucket.b / bucket.weight
                let vivid = max(r, g, b) - min(r, g, b)
                return Double(bucket.count) * (1.0 + vivid / 48.0)
            }
            return score(lhs) > score(rhs)
        }
        // One dominant colour covering most of the
        // artwork: small accents stay out. A colourful
        // artwork with no dominant colour: keep them.
        let dominantShare = Double(sorted.first?.count ?? 0) / Double(side * side)
        let minShare = dominantShare > 0.35 ? side * side / 40 : side * side / 400
        var picked: [(r: Double, g: Double, b: Double)] = []
        for bucket in sorted {
            if !picked.isEmpty && bucket.count < minShare { continue }
            let color = (bucket.r / bucket.weight,
                         bucket.g / bucket.weight,
                         bucket.b / bucket.weight)
            // Pale washed-out colours never become pools
            // when a vivid colour exists.
            if !picked.isEmpty {
                let maxC = max(color.0, color.1, color.2)
                let minC = min(color.0, color.1, color.2)
                let saturation = maxC > 0 ? (maxC - minC) / maxC : 0
                if maxC > 170 && saturation < 0.35 { continue }
            }
            let separated = picked.allSatisfy { other in
                let dr = color.0 - other.r, dg = color.1 - other.g, db = color.2 - other.b
                guard dr * dr + dg * dg + db * db > 3600 else { return false }
                func hueSat(_ r: Double, _ g: Double, _ b: Double) -> (Double, Double) {
                    let maxC = max(r, g, b), minC = min(r, g, b)
                    let d = maxC - minC
                    guard d > 0 else { return (0, 0) }
                    var h: Double
                    if maxC == r { h = ((g - b) / d).truncatingRemainder(dividingBy: 6) }
                    else if maxC == g { h = (b - r) / d + 2 }
                    else { h = (r - g) / d + 4 }
                    h /= 6
                    if h < 0 { h += 1 }
                    return (h, maxC == 0 ? 0 : d / maxC)
                }
                let (h1, s1) = hueSat(color.0, color.1, color.2)
                let (h2, s2) = hueSat(other.r, other.g, other.b)
                if s1 > 0.15 && s2 > 0.15 {
                    var dh = abs(h1 - h2)
                    if dh > 0.5 { dh = 1 - dh }
                    if dh < 0.07 { return false }
                }
                return true
            }
            if separated {
                picked.append(color)
                if picked.count >= 5 { break }
            }
        }
        func vividness(_ c: (r: Double, g: Double, b: Double)) -> Double {
            let maxC = max(c.r, c.g, c.b), minC = min(c.r, c.g, c.b)
            return maxC - minC
        }
        return picked
            .sorted { vividness($0) > vividness($1) }
            .map { UIColor(red: $0.r / 255, green: $0.g / 255, blue: $0.b / 255, alpha: 1) }
    }

    // Average color of the whole image via CIAreaAverage, rendered to a 1x1 bitmap.
    private static func averageColor(of image: UIImage) -> UIColor? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let extent = ciImage.extent
        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: ciImage,
            kCIInputExtentKey: CIVector(cgRect: extent)
        ]), let outputImage = filter.outputImage else { return nil }
        var bitmap = [UInt8](repeating: 0, count: 4)
        let context = CIContext()
        context.render(
            outputImage,
            toBitmap: &bitmap,
            rowBytes: 4,
            bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
            format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        )
        let base = UIColor(
            red: CGFloat(bitmap[0]) / 255,
            green: CGFloat(bitmap[1]) / 255,
            blue: CGFloat(bitmap[2]) / 255,
            alpha: 1
        )
        // Boost saturation so the player gradient reads as a rich artwork
        // colour (like Apple Music) instead of a washed-out average.
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        if base.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) {
            return UIColor(
                hue: hue,
                saturation: min(1, saturation * 1.25),
                brightness: min(brightness * 0.62, 0.55),
                alpha: 1
            )
        }
        return base
    }

    /// Reconciles isPlaying with the player's actual
    /// state after the system stops playback behind
    /// the app's back, and pushes the corrected rate
    /// to Now Playing.
    private func syncPlayingState() {
        let playingNow = player.timeControlStatus != .paused
        if playingNow != isPlaying {
            if !playingNow { flushListenedTime() }
            isPlaying = playingNow
            updateNowPlayingElapsed()
        }
    }

    func play() {
        player.play()
        isPlaying = true
        updateNowPlayingElapsed()
    }

    func pause() {
        flushListenedTime()
        player.pause()
        isPlaying = false
        updateNowPlayingElapsed()
    }

    func togglePlayPause() {
        if isPlaying { pause() } else { play() }
    }

    func seek(to seconds: Double) {
        let target = CMTime(seconds: max(0, seconds), preferredTimescale: 600)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
        SingController.shared.seeked(to: seconds)
        clock.update(seconds)
        updateNowPlayingElapsed()
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else { return }
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = track.title
        info[MPMediaItemPropertyArtist] = track.shownArtist
        if !track.album.isEmpty { info[MPMediaItemPropertyAlbumTitle] = track.album }
        info[MPMediaItemPropertyPlaybackDuration] = duration
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if let library {
            MPRemoteCommandCenter.shared().likeCommand.isActive = library.isFavorite(track)
        }
        if let image = artworkImage {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private var lastNowPlayingPush: Double = -10
    private var lastNowPlayingPlaying: Bool = false

    private func updateNowPlayingElapsed() {
        // Throttled to about once a second (and to
        // play/pause changes): this runs off the 20Hz
        // time observer, and pushing the whole Now
        // Playing dictionary to the media server twenty
        // times a second, forever, was a standing
        // background cost while music played (the phone gets heavy during
        // background playback, 2026-12-08). The lock
        // screen interpolates from elapsed + rate, so
        // 1Hz pushes keep it accurate.
        let elapsed = currentTime
        guard abs(elapsed - lastNowPlayingPush) >= 1.0 || isPlaying != lastNowPlayingPlaying else { return }
        lastNowPlayingPush = elapsed
        lastNowPlayingPlaying = isPlaying
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
