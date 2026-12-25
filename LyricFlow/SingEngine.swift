import Foundation
import AVFoundation
import Accelerate
import CoreML
import Compression
import UIKit

/// Apple Music Sing-style vocal control by ML stem
/// separation.
///
/// Pipeline: the downloaded local audio file is decoded
/// to 44.1 kHz stereo, split into overlapping chunks,
/// each chunk goes STFT -> UVR MDX-Net 9482 (CoreML,
/// fp16, vocals) -> iSTFT, and the vocal stem is kept
/// in a shared buffer. The player's audio tap subtracts
/// (1 - level) * vocals at the tap's CMTimeRange, so
/// seeking follows automatically and the existing
/// EQ/limiter chain still applies after it.
///
/// Separation is rolling: chunks nearest the playhead
/// (then forward) are done first, so the effect starts
/// around the current position while the rest of the
/// song catches up. Finished stems are cached on disk
/// (Int16 interleaved, LRU-capped). The model itself
/// (~15 MB) downloads on first use and is compiled to
/// .mlmodelc in Application Support; it is not bundled
/// in the IPA. HLS/remote-only tracks (no local file)
/// fall back to centre-channel vocal-band attenuation
/// in the tap.

/// Thread-safe vocal stem the audio tap reads.
final class VocalStemBuffer {
    let sampleCount: Int
    private var left: [Int16]
    private var right: [Int16]
    /// Coverage as a bitset: [Bool] cost a byte per
    /// sample (~11.6 MB for Magic) beside the stem.
    private var writtenBits: [UInt8]
    private let lock = NSLock()

    init(sampleCount: Int) {
        self.sampleCount = max(sampleCount, 0)
        left = [Int16](repeating: 0, count: self.sampleCount)
        right = [Int16](repeating: 0, count: self.sampleCount)
        writtenBits = [UInt8](repeating: 0,
                              count: (self.sampleCount + 7) / 8)
    }

    private func isWrittenBit(_ pos: Int) -> Bool {
        writtenBits[pos >> 3] & (1 << UInt8(pos & 7)) != 0
    }
    private func setWrittenBit(_ pos: Int) {
        writtenBits[pos >> 3] |= 1 << UInt8(pos & 7)
    }

    /// Write one separated chunk. Where it overlaps an
    /// already-written neighbour, keep the old estimate
    /// up to the middle of the overlap, crossfade over
    /// ~8192 samples there, then take the new estimate.
    /// The old code crossfaded across the WHOLE 65536
    /// overlap (1.5 s): two chunk estimates that differ
    /// in phase were summed for a second and a half,
    /// which smeared the stem into a reverb-like,
    /// comb-filtered vocal that subtraction could not
    /// cancel — the vocal-only stem layered over the
    /// original (2026-12-18).
    func write(start: Int, left chunkL: [Float], right chunkR: [Float], overlap: Int) {
        let n = min(chunkL.count, chunkR.count)
        let blend = 8192
        // Write in slices, releasing the lock between
        // them: holding it for a whole 261k-sample chunk
        // starved the audio tap. Yield periodically too:
        // a tight unlock/relock loop can keep reacquiring
        // the mutex ahead of the audio thread, whose
        // blocked read then misses its deadline (crackle).
        var sliceStart = 0
        var slices = 0
        while sliceStart < n {
            let sliceEnd = min(sliceStart + 1024, n)
            lock.lock()
            for i in sliceStart..<sliceEnd {
            let pos = start + i
            guard pos >= 0, pos < sampleCount else { continue }
            let l = max(-1, min(1, chunkL[i]))
            let r = max(-1, min(1, chunkR[i]))
            if isWrittenBit(pos), overlap > 0 {
                // Weight of the new chunk near a seam at
                // the centre of either overlap band; nil
                // means plain overwrite, 0 means keep old.
                var w: Double? = nil
                if i < overlap {
                    let centre = overlap / 2
                    if i <= centre - blend / 2 { w = 0 }
                    else if i < centre + blend / 2 {
                        let t = Double(i - (centre - blend / 2)) / Double(blend)
                        w = 0.5 - 0.5 * cos(Double.pi * t)
                    }
                } else if i >= n - overlap {
                    let centre = n - overlap / 2
                    if i >= centre + blend / 2 { w = 0 }
                    else if i > centre - blend / 2 {
                        let t = Double(i - (centre - blend / 2)) / Double(blend)
                        w = 0.5 - 0.5 * cos(Double.pi * t)
                    }
                }
                if let w {
                    if w > 0 {
                        let oldL = Double(left[pos]) / 32767.0
                        let oldR = Double(right[pos]) / 32767.0
                        left[pos] = Int16(max(-1, min(1, oldL * (1 - w) + Double(l) * w)) * 32767)
                        right[pos] = Int16(max(-1, min(1, oldR * (1 - w) + Double(r) * w)) * 32767)
                    }
                    continue
                }
            }
            left[pos] = Int16(l * 32767)
            right[pos] = Int16(r * 32767)
            setWrittenBit(pos)
            }
            lock.unlock()
            sliceStart = sliceEnd
            slices += 1
            if slices % 8 == 0, sliceStart < n {
                Thread.sleep(forTimeInterval: 0.0003)
            }
        }
    }

    func write(start: Int, left16 chunkL: [Int16], right16 chunkR: [Int16], overlap: Int) {
        write(start: start,
              left: chunkL.map { Float($0) / 32767 },
              right: chunkR.map { Float($0) / 32767 },
              overlap: overlap)
    }

    /// Stream the interleaved stem to a file in
    /// slices instead of building it as one Data
    /// (~45 MB for a normal song) beside the stem.
    func writeInterleaved(to handle: FileHandle) {
        // Copy each slice under the lock, write it
        // outside: holding the lock for the whole
        // ~46 MB file write starved the audio tap.
        var offset = 0
        while offset < sampleCount {
            let n = min(65536, sampleCount - offset)
            var data = Data(count: n * 4)
            lock.lock()
            data.withUnsafeMutableBytes { raw in
                let samples = raw.bindMemory(to: Int16.self)
                for i in 0..<n {
                    samples[i * 2] = left[offset + i]
                    samples[i * 2 + 1] = right[offset + i]
                }
            }
            lock.unlock()
            handle.write(data)
            offset += n
        }
    }

    /// Stream an interleaved stem file in slices:
    /// loading the whole cache as Data first put
    /// ~46 MB beside the ~46 MB stem at cache-hit
    /// time, inside LiveContainer's shared budget.
    func loadInterleaved(from handle: FileHandle, byteCount: Int) {
        var offset = 0
        var remaining = byteCount
        while remaining >= 4, offset < sampleCount {
            let want = min(65536 * 4, remaining)
            guard let data = try? handle.read(upToCount: want),
                  data.count >= 4 else { break }
            let frames = min(data.count / 4, sampleCount - offset)
            lock.lock()
            data.withUnsafeBytes { raw in
                let samples = raw.bindMemory(to: Int16.self)
                for i in 0..<frames {
                    left[offset + i] = samples[i * 2]
                    right[offset + i] = samples[i * 2 + 1]
                    setWrittenBit(offset + i)
                }
            }
            lock.unlock()
            offset += frames
            remaining -= data.count
            if data.count < want { break }
        }
    }

    func loadInterleaved(_ data: Data) {
        lock.lock()
        defer { lock.unlock() }
        let count = min(sampleCount, data.count / 4)
        data.withUnsafeBytes { raw in
            let samples = raw.bindMemory(to: Int16.self)
            for i in 0..<count {
                left[i] = samples[i * 2]
                right[i] = samples[i * 2 + 1]
                setWrittenBit(i)
            }
        }
    }

    func interleavedData() -> Data {
        lock.lock()
        defer { lock.unlock() }
        var data = Data(count: sampleCount * 4)
        data.withUnsafeMutableBytes { raw in
            let samples = raw.bindMemory(to: Int16.self)
            for i in 0..<sampleCount {
                samples[i * 2] = left[i]
                samples[i * 2 + 1] = right[i]
            }
        }
        return data
    }

    /// Whether separation has reached this position.
    /// Lock contention reads as unwritten so the tap
    /// applies the centre-channel fallback for that
    /// buffer instead of subtracting silence (which
    /// left the vocal fully audible for the buffer).
    func isWritten(at position: Double) -> Bool {
        // Int() traps on NaN/infinity/huge values, which
        // a tap time range can produce on some streams.
        guard position.isFinite, position >= 0,
              position < Double(sampleCount) else { return false }
        let i = Int(position.rounded(.down))
        guard i >= 0, i < sampleCount else { return false }
        guard lock.try() else { return false }
        defer { lock.unlock() }
        return isWrittenBit(i)
    }

    func rms() -> Double {
        lock.lock()
        defer { lock.unlock() }
        guard sampleCount > 0 else { return 0 }
        var sum = 0.0
        var count = 0
        var i = 0
        while i < sampleCount {
            if isWrittenBit(i) {
                let l = Double(left[i]) / 32767.0
                let r = Double(right[i]) / 32767.0
                sum += l * l + r * r
                count += 2
            }
            i += 16
        }
        return count > 0 ? (sum / Double(count)).squareRoot() : 0
    }

    /// Bulk-read one tap buffer under a single lock
    /// acquisition, into caller-owned scratch buffers.
    /// The old version allocated three arrays per audio
    /// buffer (inside the lock): allocation on the
    /// realtime thread, worst exactly while separation
    /// saturated the CPU after Sing was switched on,
    /// dropped buffers as crackle (2026-12-18). The
    /// coverage mask says exactly which frames the stem
    /// covers; uncovered frames read as silence so the
    /// tap's AI/simple crossfade can decay through them.
    /// Returns the stem RMS, or nil when no frame in
    /// the span is written yet.
    func readBlock(startSeconds: Double, frameCount: Int,
                   sampleRate: Double,
                   leftOut: inout [Float], rightOut: inout [Float],
                   covered: inout [Bool]) -> Double? {
        guard frameCount > 0, sampleRate > 0,
              startSeconds.isFinite, startSeconds >= 0,
              leftOut.count >= frameCount,
              rightOut.count >= frameCount,
              covered.count >= frameCount else { return nil }
        // Never block the realtime audio thread on a
        // utility-priority writer (priority inversion
        // = crackle exactly while separation runs).
        // On contention return nil: the tap's per-
        // sample AI/simple crossfade decays to the
        // simple mode for that buffer instead of the
        // hard whole-buffer flip this used to cause.
        guard lock.try() else { return nil }
        defer { lock.unlock() }
        var writtenCount = 0
        var energy = 0.0
        for i in 0..<frameCount {
            leftOut[i] = 0
            rightOut[i] = 0
            covered[i] = false
            let position = (startSeconds + Double(i) / sampleRate) * 44100.0
            guard position.isFinite, position >= 0,
                  position < Double(sampleCount) else { continue }
            let index = Int(position.rounded(.down))
            guard index >= 0, index < sampleCount, isWrittenBit(index) else { continue }
            let frac = Float(position - Double(index))
            var l = Float(left[index]) / 32767.0
            var r = Float(right[index]) / 32767.0
            if frac > 0, index + 1 < sampleCount, isWrittenBit(index + 1) {
                l += (Float(left[index + 1]) / 32767.0 - l) * frac
                r += (Float(right[index + 1]) / 32767.0 - r) * frac
            }
            leftOut[i] = l
            rightOut[i] = r
            covered[i] = true
            energy += Double(l * l + r * r)
            writtenCount += 1
        }
        guard writtenCount > 0 else { return nil }
        return (energy / Double(frameCount * 2)).squareRoot()
    }

    /// Vocal sample at a fractional 44.1 kHz position,
    /// linearly interpolated. Unwritten regions read as
    /// silence, so playback ahead of the separation
    /// frontier simply keeps the original vocals.
    func sample(at position: Double, channel: Int) -> Float {
        guard sampleCount > 0, position.isFinite,
              position >= 0, position < Double(sampleCount) else { return 0 }
        let i = Int(position.rounded(.down))
        guard i >= 0, i < sampleCount else { return 0 }
        let frac = Float(position - Double(i))
        // Never block the audio thread behind a chunk
        // write; a skipped sample is inaudible.
        guard lock.try() else { return 0 }
        defer { lock.unlock() }
        guard isWrittenBit(i) else { return 0 }
        let a = Float(channel == 0 ? left[i] : right[i]) / 32767.0
        if frac <= 0 || i + 1 >= sampleCount || !isWrittenBit(i + 1) { return a }
        let b = Float(channel == 0 ? left[i + 1] : right[i + 1]) / 32767.0
        return a + (b - a) * frac
    }
}

/// State shared with the audio tap (audio thread).
enum SingShared {
    private static let lock = NSLock()
    private static var _level: Float = 1
    private static var _stem: VocalStemBuffer?
    private static var _fallback = false
    private static var _stemGain: Float = 1
    /// AVPlayerItem generation. Every install bumps
    /// it and clears the stem, even for the same
    /// videoId (fallback reinstall, repeat): a stem
    /// or tap from the previous item must never
    /// subtract from the new item's audio.
    private static var _generation = 0
    private static var _stemGeneration = -1
    static var generation: Int {
        lock.lock(); defer { lock.unlock() }; return _generation
    }
    @discardableResult
    static func beginGeneration() -> Int {
        lock.lock()
        _generation += 1
        _stem = nil
        _stemGeneration = -1
        _stemGain = 1
        _fallback = false
        _tapMode = .none
        _tapCandidate = .none
        _tapCandidateCount = 0
        _tapUpdatedAt = 0
        let g = _generation
        lock.unlock()
        return g
    }
    /// Publish stem+gain atomically for one
    /// generation; a late attempt for an old item
    /// cannot publish over the new item.
    @discardableResult
    static func publishStem(_ stem: VocalStemBuffer?,
                            generation: Int, gain: Float) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard generation == _generation else { return false }
        _stem = stem
        _stemGeneration = stem == nil ? -1 : generation
        _stemGain = gain.isFinite ? gain : 1
        return true
    }
    static func setStemGain(_ gain: Float, generation: Int) {
        lock.lock(); defer { lock.unlock() }
        guard generation == _generation,
              _stemGeneration == generation else { return }
        _stemGain = gain.isFinite ? gain : 1
    }
    /// Atomic tap snapshot: stem and gain always
    /// belong to the same generation, and only the
    /// tap created for that generation may use it.
    static func tapSnapshot(generation: Int)
        -> (stem: VocalStemBuffer?, gain: Float, current: Bool) {
        lock.lock(); defer { lock.unlock() }
        let current = generation == _generation
        return (current && _stemGeneration == generation ? _stem : nil,
                _stemGain, current)
    }
    static var level: Float {
        get { lock.lock(); defer { lock.unlock() }; return _level }
        set {
            lock.lock()
            _level = newValue.isFinite ? min(max(newValue, 0), 1) : 1
            lock.unlock()
        }
    }

    /// What the audio tap actually did on its most
    /// recent buffer. Settings used to report the
    /// separation state alone, so it could say
    /// "AI分離で動作中" while the tap subtracted
    /// nothing (2026-12-18). The tap records its real
    /// mode here; Settings reads it.
    enum TapMode: Equatable {
        case none       // tap not running / level full
        case ai         // stem subtracted
        case fallback   // centre-channel simple mode
        case mixed      // boundary buffer: AI on the
                        // covered frames, simple mode
                        // only on the uncovered ones
    }
    private static var _tapMode: TapMode = .none
    private static var _tapUpdatedAt: TimeInterval = 0
    private static var _tapPositionSeconds: Double = 0
    private static var _tapStemRMS: Double = 0
    private static var _tapLevel: Float = 1
    private static var _tapGeneration = -1
    private static var _tapCandidate: TapMode = .none
    private static var _tapCandidateCount = 0
    private static var _tapAlignOffsetMs: Double? = nil
    private static var _tapStemTrust: Double = 1
    static func recordTap(mode: TapMode, positionSeconds: Double,
                          stemRMS: Double, level: Float,
                          generation: Int = -1,
                          alignOffsetMs: Double? = nil,
                          stemTrust: Double = 1) {
        lock.lock()
        // A stale tap from the previous item must not
        // overwrite the current item's diagnostics.
        if generation >= 0, generation != _generation {
            lock.unlock(); return
        }
        _tapGeneration = generation
        // Debounce: at the separation frontier (and on
        // stem-lock contention) single buffers flip
        // ai/mixed/fallback, and Settings flickered
        // "AI" while the audible result was simple
        // mode (2026-12-19). A mode must repeat for
        // 3 records (~0.5 s of buffers) before it is
        // reported; .none applies immediately.
        if mode == .none || mode == _tapMode {
            _tapMode = mode
            _tapCandidate = mode
            _tapCandidateCount = 0
        } else if mode == _tapCandidate {
            _tapCandidateCount += 1
            if _tapCandidateCount >= 3 {
                _tapMode = mode
                _tapCandidateCount = 0
            }
        } else {
            _tapCandidate = mode
            _tapCandidateCount = 1
        }
        _tapUpdatedAt = Date().timeIntervalSince1970
        _tapPositionSeconds = positionSeconds
        _tapStemRMS = stemRMS
        _tapLevel = level
        _tapAlignOffsetMs = alignOffsetMs
        _tapStemTrust = stemTrust
        lock.unlock()
    }
    static var tapDiagnostic: (mode: TapMode, ageSeconds: Double,
                               positionSeconds: Double,
                               stemRMS: Double, level: Float,
                               alignOffsetMs: Double?,
                               stemTrust: Double) {
        lock.lock(); defer { lock.unlock() }
        // Diagnostics from a previous item generation
        // read as stale, never as current AI activity.
        let stale = _tapGeneration >= 0 && _tapGeneration != _generation
        return (stale ? .none : _tapMode,
                stale ? .infinity
                    : Date().timeIntervalSince1970 - _tapUpdatedAt,
                _tapPositionSeconds, _tapStemRMS, _tapLevel,
                stale ? nil : _tapAlignOffsetMs, _tapStemTrust)
    }
    static var stem: VocalStemBuffer? {
        get { lock.lock(); defer { lock.unlock() }; return _stem }
        set { lock.lock(); _stem = newValue; lock.unlock() }
    }
    static var fallback: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _fallback }
        set { lock.lock(); _fallback = newValue; lock.unlock() }
    }
    /// Self-calibrated subtraction gain (see
    /// SingEngine.calibrate): 1 when the separated
    /// stem is already at mix level.
    static var stemGain: Float {
        get { lock.lock(); defer { lock.unlock() }; return _stemGain }
        set { lock.lock(); _stemGain = newValue; lock.unlock() }
    }
}

/// Selectable separation models (user, 2026-12-18).
/// 9482/Voc_FT remove all vocals; KARA_2 predicts
/// the instrumental with harmony/chorus kept, so the
/// lead stem is mix - output. KARA_2 has no public
/// CoreML build, so CI converts the ONNX and hosts it
/// as a GitHub release asset (convert-sing-model.yml).
enum SingModel: String, CaseIterable, Identifiable {
    case mdx9703
    case mdx9482
    case kimVocal2
    case vocFT
    case instHQ4
    case kara2

    var id: String { rawValue }
    var title: String {
        switch self {
        case .mdx9703: return "軽量（9703）"
        case .mdx9482: return "軽量（9482）"
        case .kimVocal2: return "標準（Kim_Vocal_2）"
        case .vocFT: return "高音質（Voc_FT）"
        case .instHQ4: return "伴奏重視（Inst_HQ_4）"
        case .kara2: return "ハモリ残し（KARA_2）"
        }
    }
    var detail: String {
        switch self {
        case .mdx9703: return "約15MB・最速。ボーカルを全部消します"
        case .mdx9482: return "約15MB・速い。ボーカルを全部消します"
        case .kimVocal2: return "約34MB・標準バランス。ボーカルを全部消します"
        case .vocFT: return "約32MB・きれいに消えます。ボーカルを全部消します"
        case .instHQ4: return "約30MB・伴奏の痩せが少ない。ボーカルを全部消します"
        case .kara2: return "約25MB。リードだけ消してハモリ・コーラスを残します"
        }
    }
    var packageName: String {
        switch self {
        case .mdx9703: return "UVR_MDXNET_1_9703.mlpackage"
        case .mdx9482: return "UVR_MDXNET_9482.mlpackage"
        case .kimVocal2: return "Kim_Vocal_2.mlpackage"
        case .vocFT: return "UVR-MDX-NET-Voc_FT.mlpackage"
        case .instHQ4: return "UVR-MDX-NET-Inst_HQ_4.mlpackage"
        case .kara2: return "UVR_MDXNET_KARA_2.mlpackage"
        }
    }
    /// STFT parameters each model was trained with
    /// (UVR model data). dimF can be below nFFT/2:
    /// only the first dimF bins go to the model.
    var nFFT: Int {
        switch self {
        case .mdx9703, .mdx9482: return 4096
        case .kimVocal2: return 7680
        case .vocFT: return 6144
        // KARA_2 was trained at n_fft 5120 keeping the
        // first 2048 bins; feeding it a 4096 STFT gave
        // it the wrong frequency resolution entirely.
        case .kara2, .instHQ4: return 5120
        }
    }
    var dimF: Int {
        switch self {
        case .mdx9703, .mdx9482, .kara2: return 2048
        case .kimVocal2, .vocFT: return 3072
        case .instHQ4: return 2560
        }
    }
    /// Inst_HQ_4 predicts the accompaniment, so the
    /// stem to subtract is mix - output. KARA_2 is
    /// different: it takes an isolated VOCAL stem as
    /// input and predicts the backing vocals, so the
    /// lead is vocal - compensate * output, with the
    /// vocal stem coming from a first separation
    /// stage (9482). Feeding KARA_2 the full mix and
    /// treating its output as accompaniment produced
    /// a stem louder than the mix (RMS 0.334 on
    /// Variety) whose subtraction layered a shifted
    /// vocal over the original -- the chorus effect
    /// reported 2026-12-21.
    var predictsInstrumental: Bool { self == .instHQ4 }
    /// UVR compensation applied before deriving the
    /// secondary stem. Inst_HQ_4: mix - 1.019 *
    /// instrumental. KARA_2: vocal - 1.065 * backing.
    /// The other models' primary stem is the vocal
    /// itself, so no derivation applies.
    var compensate: Float {
        switch self {
        case .kara2: return 1.065
        case .instHQ4: return 1.019
        default: return 1
        }
    }
    /// Models without a public CoreML build are
    /// converted by CI and hosted as release zips.
    var usesReleaseZip: Bool {
        switch self {
        case .mdx9482, .vocFT: return false
        case .mdx9703, .kimVocal2, .instHQ4, .kara2: return true
        }
    }
    static var selected: SingModel {
        SingModel(rawValue: UserDefaults.standard.string(forKey: "singModel") ?? "") ?? .mdx9482
    }
}

/// Thread-safe validity token for one separation
/// generation. Separation runs detached (below), so
/// isCurrent cannot read MainActor state.
final class SingAttemptToken {
    private let lock = NSLock()
    private var valid = true
    func invalidate() { lock.lock(); valid = false; lock.unlock() }
    var isValid: Bool { lock.lock(); defer { lock.unlock() }; return valid }
}

@MainActor
final class SingController: ObservableObject {
    static let shared = SingController()

    enum Status: Equatable {
        case idle
        case downloadingModel(Double)
        case separating(Double)
        case ready
        case fallback
        case failed(String)
    }

    @Published private(set) var status: Status = .idle
    @Published var selectedModel: SingModel {
        didSet {
            guard selectedModel != oldValue else { return }
            UserDefaults.standard.set(selectedModel.rawValue, forKey: "singModel")
            generation += 1
            invalidateAttempt()
            workTask?.cancel()
            workTask = nil
            SingShared.stem = nil
            SingShared.stemGain = 1
            SingShared.fallback = false
            status = .idle
            lastFailureKey = nil
            if isEnabled { ensureSeparation(force: true) }
        }
    }
    private var saveLevelTask: Task<Void, Never>?
    /// 1 = original vocals, 0 = vocals removed.
    @Published var vocalLevel: Double {
        didSet {
            SingShared.level = Float(vocalLevel)
            // Debounce the save: the on/off animation and
            // capsule drags set this ~60 times a second,
            // and a UserDefaults write per step (plus an
            // ensureSeparation entry per step) piled main-
            // thread work onto the separation start —
            // crackle right when Sing was switched on.
            saveLevelTask?.cancel()
            let level = vocalLevel
            saveLevelTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled else { return }
                UserDefaults.standard.set(level, forKey: "singVocalLevel")
            }
            // Only the off->on crossing starts separation
            // (an explicit retry). Animation/drag steps
            // while already on must not re-enter: after a
            // failure each step restarted decode + model
            // load + calibration (retry storm).
            if vocalLevel < 0.999, oldValue >= 0.999 {
                ensureSeparation(force: true)
            }
        }
    }

    private var videoId: String?
    private var localFileURL: URL?
    private var playheadSeconds: Double = 0
    private var workTask: Task<Void, Never>?
    private var generation = 0
    /// Monotonic attempt id: a stale attempt's status
    /// must never overwrite a newer attempt's (the
    /// false "failed/simple mode" display while the
    /// model was actually working, 2026-12-18).
    private var attempt = 0
    private var currentToken = SingAttemptToken()
    private func invalidateAttempt() {
        currentToken.invalidate()
        currentToken = SingAttemptToken()
    }
    private var lastFailureKey: String?
    private var lastFailureAt: Date = .distantPast
    /// Sample position the rolling separation should
    /// prioritise; updated on seek. Read by the worker.
    private let priorityLock = NSLock()
    // Guarded by priorityLock; read from the
    // detached separation task.
    nonisolated(unsafe) private var prioritySample = 0

    private init() {
        let saved = UserDefaults.standard.object(forKey: "singVocalLevel") as? Double
        vocalLevel = (saved?.isFinite == true)
            ? min(max(saved ?? 1, 0), 1) : 1
        selectedModel = SingModel.selected
        SingShared.level = Float(vocalLevel)
        // Memory pressure inside LiveContainer's
        // shared budget: shed the stem (~46 MB on
        // Magic) and stop separating rather than be
        // jetsam-killed. Simple mode keeps working.
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in
            guard let self else { return }
            AppLog.log("Sing メモリ警告のためステムを解放し簡易モードへ")
            self.generation += 1
            self.invalidateAttempt()
            self.workTask?.cancel()
            self.workTask = nil
            SingShared.stem = nil
            SingShared.stemGain = 1
            SingShared.fallback = true
            if self.isEnabled {
                self.status = .failed("メモリ不足のため簡易モードにしました")
                self.lastFailureKey = (self.videoId ?? "") + "|" + self.selectedModel.rawValue
                self.lastFailureAt = Date()
            }
            }
        }
    }

    var isEnabled: Bool { vocalLevel < 0.999 }

    static func percent(_ p: Double) -> Int {
        guard p.isFinite else { return 0 }
        return Int(min(max(p, 0), 1) * 100)
    }

    /// Settings: back to the original vocal level.
    func resetVocalLevel() {
        vocalLevel = 1
    }

    /// Settings deleted the model: stop any in-flight
    /// separation so it cannot recreate it mid-delete.
    func modelDeleted() {
        generation += 1
        invalidateAttempt()
        workTask?.cancel()
        workTask = nil
        if case .downloadingModel = status { status = .idle }
        if case .separating = status { status = .idle }
    }

    /// Settings is clearing every cache, models and
    /// stems included: stop separation/download work
    /// first so it cannot recreate files mid-delete.
    /// A stem already in memory keeps applying to
    /// the installed track.
    func cacheWillClear() {
        modelDeleted()
    }

    /// The tap is ground truth for what is audible:
    /// if it recently subtracted the stem, never
    /// display a failure/simple-mode claim over it.
    private var tapIsApplyingAI: Bool {
        let tap = SingShared.tapDiagnostic
        return isEnabled && tap.ageSeconds < 2
            && (tap.mode == .ai || tap.mode == .mixed)
    }

    var statusText: String? {
        if tapIsApplyingAI { return nil }
        switch status {
        case .idle, .ready: return nil
        case .downloadingModel(let p): return "モデルをダウンロード中 \(Self.percent(p))%"
        case .separating(let p): return "ボーカルを分離中 \(Self.percent(p))%"
        case .fallback: return "この曲は簡易モードでボーカルを下げています"
        case .failed(let message): return message
        }
    }

    /// Settings > Sing "current state" (user,
    /// 2026-12-18): whether the AI separation is
    /// actually applying right now or the
    /// centre-channel simple mode is, with progress.
    /// Mirrors the tap: wherever no separated stem
    /// covers the playhead yet, the simple mode is
    /// what is audible.
    var modeTitle: String {
        // While separation is still running, say so:
        // a covered frontier buffer used to flip the
        // title to "AI分離で動作中" and back every
        // second even though most of the song was
        // not separated yet (2026-12-19).
        if case .separating = status {
            return tapIsApplyingAI
                ? "AI分離中（再生位置はAI）" : "AI分離中"
        }
        if tapIsApplyingAI {
            return SingShared.tapDiagnostic.mode == .mixed
                ? "AI分離＋簡易モード" : "AI分離で動作中"
        }
        switch status {
        case .ready:
            if !isEnabled { return "AI分離済み" }
            // Separation being ready is not proof the
            // tap is subtracting: only claim AI is
            // applying when the tap recently did so.
            let tap = SingShared.tapDiagnostic
            if tap.ageSeconds < 2, tap.mode == .ai {
                return "AI分離で動作中"
            }
            if tap.ageSeconds < 2, tap.mode == .mixed {
                return "AI分離＋簡易モード"
            }
            if tap.ageSeconds < 2, tap.mode == .fallback {
                return "簡易モード"
            }
            return "AI分離済み（再生側未確認）"
        case .separating:
            return "AI分離中"
        case .downloadingModel, .fallback, .failed:
            return "簡易モード"
        case .idle:
            return isEnabled ? "待機中" : "オフ"
        }
    }

    var modeDetail: String {
        if case .separating(let p) = status {
            return tapIsApplyingAI
                ? "\(selectedModel.title)で分離中です（\(Self.percent(p))%）。今の再生位置は分離済みでAIが効いていますが、曲全体はまだ分離中です。"
                : "\(selectedModel.title)で分離中です（\(Self.percent(p))%）。今の再生位置はまだ分離できていないため簡易モードで下げています。"
        }
        if tapIsApplyingAI {
            let tap = SingShared.tapDiagnostic
            return tap.mode == .mixed
                ? "分離の境界です。分離済みの部分はAI、まだの部分だけ簡易モードで下げています（同じ所に両方は重ねていません）。"
                : "\(selectedModel.title)で分離したボーカルを実際に引いています（ステム音量 \(String(format: "%.3f", tap.stemRMS))、位置合わせ \(tap.alignOffsetMs.map { String(format: "%+.0fms", $0) } ?? "未確定")、信頼度 \(String(format: "%.2f", tap.stemTrust))）。"
        }
        switch status {
        case .ready:
            if !isEnabled {
                return "ボーカルの音量が100%のため、今は適用されていません。下げる（\(selectedModel.title)）とすぐ効きます。"
            }
            let tap = SingShared.tapDiagnostic
            if tap.ageSeconds < 2, tap.mode == .ai {
                return "\(selectedModel.title)で分離したボーカルを実際に引いています（ステム音量 \(String(format: "%.3f", tap.stemRMS))、位置合わせ \(tap.alignOffsetMs.map { String(format: "%+.0fms", $0) } ?? "未確定")、信頼度 \(String(format: "%.2f", tap.stemTrust))）。"
            }
            if tap.ageSeconds < 2, tap.mode == .mixed {
                return "分離の境界です。分離済みの部分はAI、まだの部分だけ簡易モードで下げています（同じ所に両方は重ねていません）。"
            }
            if tap.ageSeconds < 2, tap.mode == .fallback {
                return "分離は終わっていますが、今の再生位置では簡易モードが効いています。"
            }
            return "分離は終わっていますが、再生側で引けているか確認できていません。曲を再生するとここに実際の状態が出ます。"
        case .separating(let p):
            return "\(selectedModel.title)で分離中です（\(Self.percent(p))%）。分離済みの所はAI、まだの所は簡易モードで下げています。"
        case .downloadingModel(let p):
            return "AIモデル（\(selectedModel.title)）をダウンロード中です（\(Self.percent(p))%）。終わるまでは簡易モードで下げています。"
        case .fallback:
            return isEnabled
                ? "この曲はAI分離できないため、真ん中のボーカル帯域を下げる簡易モードで下げています。"
                : "この曲はAI分離できないため、下げると簡易モードになります。"
        case .failed(let message):
            return message
        case .idle:
            return isEnabled
                ? "曲を再生すると\(selectedModel.title)で分離が始まります。始まるまでは簡易モードです。"
                : "歌詞モードのSingボタンでボーカルの音量を下げると、\(selectedModel.title)で分離が始まります。"
        }
    }

    var modeProgress: Double? {
        switch status {
        case .downloadingModel(let p), .separating(let p): return p
        case .idle, .ready, .fallback, .failed: return nil
        }
    }

    /// Called by the player whenever a track is
    /// installed. `localURL` is nil for HLS/remote
    /// playback, which uses the centre-channel fallback.
    /// Returns the item generation the player's tap
    /// must carry. EVERY install is a new generation
    /// and drops the stem, even when the videoId is
    /// unchanged (download-fallback reinstall,
    /// repeat-one, stream retry): the old item's
    /// stem/gain/tap must never process the new
    /// item's audio (external review 2026-12-18).
    /// A cached stem makes re-separation cheap.
    @discardableResult
    func trackInstalled(videoId: String, localURL: URL?, playhead: Double) -> Int {
        generation += 1
        invalidateAttempt()
        workTask?.cancel()
        workTask = nil
        let itemGeneration = SingShared.beginGeneration()
        status = .idle
        lastFailureKey = nil
        self.videoId = videoId
        localFileURL = localURL
        playheadSeconds = playhead
        setPriority(seconds: playhead)
        if isEnabled { ensureSeparation() }
        return itemGeneration
    }

    /// Playback position feed (periodic observer).
    /// Separation priority used to be set only at
    /// install/seek — and install passed the PREVIOUS
    /// track's currentTime — so chunks were separated
    /// around a stale position while the playhead sat
    /// in uncovered audio (2026-12-19). Follow the
    /// playhead, throttled to real moves.
    func playheadUpdated(seconds: Double) {
        guard seconds.isFinite, seconds >= 0 else { return }
        if abs(seconds - playheadSeconds) > 2 {
            playheadSeconds = seconds
            setPriority(seconds: seconds)
        }
    }

    func seeked(to seconds: Double) {
        playheadSeconds = seconds
        setPriority(seconds: seconds)
        // A seek is also a recovery point: if an
        // earlier attempt failed (or ran before the
        // local file existed) and nothing is running,
        // try again instead of staying in the simple
        // mode for the rest of the song.
        if isEnabled { ensureSeparation() }
    }

    private func setPriority(seconds: Double) {
        priorityLock.lock()
        prioritySample = seconds.isFinite
            ? Int(min(max(seconds, 0), 86400) * 44100) : 0
        priorityLock.unlock()
    }

    nonisolated private func currentPriority() -> Int {
        priorityLock.lock()
        defer { priorityLock.unlock() }
        return prioritySample
    }

    private func ensureSeparation(force: Bool = false) {
        guard let videoId else { return }
        guard workTask == nil else { return }
        // Failure cooldown: seek/drag/animation steps
        // re-entering here after a failure restarted
        // the whole decode+load+calibration each
        // time. Explicit on/model/track changes pass
        // force and retry immediately.
        let failureKey = videoId + "|" + selectedModel.rawValue
        if !force, lastFailureKey == failureKey,
           Date().timeIntervalSince(lastFailureAt) < 30 {
            return
        }
        // Ready only counts while the stem is actually
        // published; if it was cleared (model deleted,
        // silent result) a ready status must not block
        // separating again.
        if status == .ready, SingShared.stem != nil { return }
        guard let localFileURL else {
            SingShared.fallback = true
            status = .fallback
            return
        }
        SingShared.fallback = false
        // Show work starting NOW: while this attempt
        // waited on the separation gate / cache /
        // decode, the previous failure text stayed on
        // screen over a model that was working.
        status = SingEngine.isModelDownloaded(selectedModel)
            ? .separating(0) : .downloadingModel(0)
        attempt += 1
        let attemptId = attempt
        let gen = generation
        // Capture the model/file for this attempt:
        // reading the properties inside the task could
        // pick up a model switched after the task was
        // created but before it ran, pairing the new
        // model with this attempt's generation.
        let model = selectedModel
        let itemGeneration = SingShared.generation
        let priority = { [weak self] in self?.currentPriority() ?? 0 }
        let token = currentToken
        // Detached: a plain Task here inherited the
        // MainActor, so decode, STFT, synchronous
        // CoreML prediction and calibration blocked
        // the main thread per chunk — opening lyrics
        // or tapping Sing on froze/killed the app
        // while chunks ran (2026-12-18).
        workTask = Task.detached(priority: .utility) { [weak self] in
            await SingEngine.run(
                generation: itemGeneration,
                model: model,
                videoId: videoId,
                fileURL: localFileURL,
                prioritySample: priority,
                isCurrent: {
                    token.isValid && !Task.isCancelled
                },
                // Awaited on the main actor so status
                // updates land in the order the engine
                // sent them. Fire-and-forget tasks could
                // reorder (ready, then a stale
                // separating overwriting it with no work
                // task behind it).
                onStatus: { [weak self] status in
                    guard let self, self.generation == gen,
                          self.attempt == attemptId else { return }
                    self.status = status
                    if status == .ready || status == .fallback {
                        self.workTask = nil
                    }
                    if case .failed = status {
                        self.workTask = nil
                        self.lastFailureKey = failureKey
                        self.lastFailureAt = Date()
                    }
                })
        }
    }
}

enum SingEngine {
    static let sampleRate = 44100.0
    static let hop = 1024
    static let dimT = 256
    /// Samples per chunk: hop * (dimT - 1), so the
    /// centre-padded STFT yields exactly dimT frames.
    static let chunkSize = hop * (dimT - 1)
    static let overlap = 65536
    static let stemCacheCapBytes = 300 * 1024 * 1024

    /// Only one separation at a time, ever. A cancelled
    /// attempt (track/model switch) keeps its decoded
    /// mix and stem alive until it next checks
    /// isCurrent, so starting the next attempt
    /// immediately doubled the separation memory —
    /// inside LiveContainer's shared budget that is a
    /// jetsam kill, and it bites hardest on the song
    /// being retried (Magic, 2026-12-18).
    private actor SeparationGate {
        private var busy = false
        private var waiters: [CheckedContinuation<Void, Never>] = []
        func acquire() async {
            if !busy { busy = true; return }
            await withCheckedContinuation { waiters.append($0) }
        }
        func release() {
            if waiters.isEmpty { busy = false }
            else { waiters.removeFirst().resume() }
        }
    }
    private static let gate = SeparationGate()

    static func run(generation: Int, model: SingModel,
                    videoId: String,
                    fileURL: URL,
                    prioritySample: @escaping () -> Int,
                    isCurrent: @escaping () -> Bool,
                    onStatus: @escaping @MainActor (SingController.Status) -> Void) async {
        await gate.acquire()
        await runBody(generation: generation, model: model, videoId: videoId, fileURL: fileURL,
                      prioritySample: prioritySample,
                      isCurrent: isCurrent, onStatus: onStatus)
        await gate.release()
    }

    private static func runBody(generation: Int, model: SingModel,
                    videoId: String,
                    fileURL: URL,
                    prioritySample: @escaping () -> Int,
                    isCurrent: @escaping () -> Bool,
                    onStatus: @escaping @MainActor (SingController.Status) -> Void) async {
        guard isCurrent() else { return }
        AppLog.log("Sing 開始: model=\(model.rawValue) id=\(videoId) gen=\(generation) primary=\(model.predictsInstrumental ? "instrumental" : "vocal") compensate=\(model.compensate)")
        // Only clear the shared stem if it is OURS:
        // detached attempts finishing late must not
        // clobber a newer attempt's working stem
        // (false failure display / layered vocal).
        var publishedStem: VocalStemBuffer? = nil
        do {
            // Cached stem from an earlier play.
            if let cached = loadCachedStem(model: model, videoId: videoId, fileURL: fileURL) {
                guard isCurrent() else { return }
                guard SingShared.publishStem(cached.stem,
                                             generation: generation,
                                             gain: cached.gain) else { return }
                publishedStem = cached.stem
                await onStatus(.ready)
                return
            }
            await onStatus(.separating(0))
            // Load the model BEFORE decoding: a load
            // failure (Voc_FT, 2026-12-18) used to pay
            // and hold the whole-song decode first.
            // Publishing an empty stem first also meant
            // a failed download left the tap subtracting
            // silence and never reaching the fallback.
            let mlModel = try await loadModel(model, onStatus: onStatus)
            guard isCurrent() else { return }
            // KARA_2 needs a vocal stem to work on, so
            // the lightweight vocal model runs first.
            var stage1Model: MLModel? = nil
            if model == .kara2 {
                stage1Model = try await loadModel(.mdx9482, onStatus: onStatus)
                guard isCurrent() else { return }
                AppLog.log("Sing KARA_2 二段分離: 9482でボーカル分離後にハモリ分離")
            }
            await onStatus(.separating(0))
            let mix = try decodeStereo44100(fileURL: fileURL, maxSeconds: model == .kara2 ? 480 : maxSeparationSeconds)
            if mix.left.isEmpty { throw SingError.decode }
            guard isCurrent() else { return }
            let stem = VocalStemBuffer(sampleCount: mix.left.count)
            // Not published yet: the tap keeps using
            // the simple mode until calibration passes
            // and stem+gain publish atomically for
            // this item generation.

            let starts = chunkStarts(sampleCount: mix.left.count)
            var done = Set<Int>()
            var calibration: (lag: Int, gain: Float)? = nil
            var bestCalibration: (lag: Int, gain: Float, correlation: Float, stemRMS: Double)? = nil
            // Chunks separated before a trustworthy
            // calibration exists. Writing them with a
            // guessed lag would leave the whole song
            // misaligned (subtraction that does not
            // cancel, and no fallback because the stem
            // counts as written) — the intermittent
            // "Sing does nothing" when enabling during
            // an instrumental intro. Hold them, let the
            // fallback cover the playhead meanwhile, and
            // write them once calibrated.
            var pending: [(start: Int, left: [Int16], right: [Int16])] = []
            // Pending is capped at 2 chunks (~2 MB):
            // holding a dozen pre-calibration chunks
            // beside mix+stem was a jetsam risk. Extra
            // chunks are deferred and re-separated
            // after calibration instead of held.
            var deferred = Set<Int>()
            var calibrationAttempts = 0
            let separator = ChunkSeparator(model: mlModel, singModel: model, stage1Model: stage1Model)
            while done.count < starts.count {
                guard isCurrent() else { return }
                let priority = prioritySample()
                // Nearest unfinished chunk to the playhead,
                // preferring forward so separation runs
                // ahead of playback.
                let next = starts.enumerated()
                    .filter { !done.contains($0.offset)
                        && !deferred.contains($0.offset) }
                    .min { a, b in
                        // Distance to the chunk INTERVAL:
                        // the chunk containing the
                        // playhead (start up to ~6 s
                        // behind it) must win over the
                        // next chunk ahead, or the
                        // playhead stays uncovered while
                        // separation runs ahead of it.
                        func key(_ start: Int) -> Int {
                            if priority >= start,
                               priority < start + chunkSize { return 0 }
                            if start > priority { return start - priority }
                            return (priority - (start + chunkSize)) + chunkSize * 4
                        }
                        return key(a.element) < key(b.element)
                    }
                guard let next else {
                    // Only deferred chunks remain and
                    // calibration never passed.
                    if calibration == nil, !deferred.isEmpty {
                        SingShared.fallback = true
                        await onStatus(.failed("ボーカル分離の位置合わせに失敗したため簡易モードにしました"))
                    }
                    break
                }
                let separated = try autoreleasepool {
                    try separator.separate(mix: mix, start: next.element)
                }
                // Non-finite output (fp16 overflow) would
                // calibrate to corr 0 forever and poison
                // the stem; fail into simple mode.
                var finite = true
                var probe = 0
                while probe < separated.left.count {
                    if !separated.left[probe].isFinite
                        || !separated.right[probe].isFinite {
                        finite = false; break
                    }
                    probe += 997
                }
                if !finite {
                    AppLog.log("Sing 分離結果が非有限のため簡易モード")
                    if SingShared.stem === stem {
                        SingShared.publishStem(nil, generation: generation, gain: 1)
                    }
                    SingShared.fallback = true
                    await onStatus(.failed("ボーカル分離に失敗したため簡易モードにしました"))
                    return
                }
                if calibration == nil {
                    calibrationAttempts += 1
                    // Align and level-match the stem to
                    // the mix before anything is written:
                    // decode/resample latency shifts the
                    // stem by up to a few thousand samples
                    // and a shifted subtraction does not
                    // cancel the vocal at all. Only trust
                    // a calibration whose stem actually
                    // correlates with the mix; a quiet or
                    // instrumental chunk correlates with
                    // nothing and its lag is a guess.
                    let attempt = calibrate(mix: mix, separated: separated,
                                            chunkStart: next.element)
                    if bestCalibration == nil
                        || attempt.correlation > bestCalibration!.correlation {
                        bestCalibration = attempt
                    }
                    // Give up waiting after a dozen
                    // chunks (about a minute of audio) or
                    // when nothing is left: use the best
                    // attempt seen rather than never
                    // publishing the stem.
                    // Fail fast when the stem is loud but
                    // correlates with nothing (wrong
                    // decode/model): waiting 13 chunks
                    // burned CPU/ANE beside the lyrics
                    // render. A quiet intro stem keeps
                    // waiting — it may just be silent.
                    let loudUncorrelated = attempt.stemRMS > 0.01
                        && attempt.correlation < 0.05
                        && calibrationAttempts >= 3
                    if attempt.correlation >= 0.35
                        || loudUncorrelated
                        || calibrationAttempts >= 12
                        || done.count + deferred.count + 1 >= starts.count {
                        let chosen = attempt.correlation >= 0.35
                            ? attempt : (bestCalibration ?? attempt)
                        // A near-zero correlation means the
                        // stem does not line up with the mix
                        // at any lag: publishing it would
                        // claim AI while subtraction cancels
                        // nothing, and caching it made that
                        // permanent for the song/model. Fail
                        // into the audible simple mode.
                        // 0.15, not 0.25: a lightweight
                        // model's smeared stem correlates
                        // weakly even when subtraction
                        // audibly works, and the residual
                        // check in calibrate() already
                        // proved an energy drop. 0.25
                        // failed such songs into simple
                        // mode permanently.
                        if chosen.correlation < 0.15 {
                            AppLog.log("Sing 校正相関が低いため簡易モード: corr \(chosen.correlation)")
                            pending.removeAll()
                            deferred.removeAll()
                            SingShared.fallback = true
                            await onStatus(.failed("ボーカル分離の位置合わせに失敗したため簡易モードにしました"))
                            return
                        }
                        calibration = (chosen.lag, chosen.gain)
                        guard SingShared.publishStem(stem,
                                                     generation: generation,
                                                     gain: chosen.gain) else { return }
                        publishedStem = stem
                        // Deferred chunks re-separate now
                        // that calibration exists.
                        done.subtract(deferred)
                        deferred.removeAll()
                        AppLog.log("Sing 校正: lag \(chosen.lag) samples, gain \(chosen.gain), corr \(chosen.correlation)")
                        for held in pending {
                            stem.write(start: held.start + chosen.lag,
                                       left16: held.left, right16: held.right,
                                       overlap: overlap)
                        }
                        pending.removeAll()
                    }
                }
                if let calibration {
                    stem.write(start: next.element + calibration.lag,
                               left: separated.left, right: separated.right,
                               overlap: overlap)
                } else if pending.count < 2 {
                    pending.append((next.element,
                                        separated.left.map { Int16(max(-1, min(1, $0)) * 32767) },
                                        separated.right.map { Int16(max(-1, min(1, $0)) * 32767) }))
                } else {
                    deferred.insert(next.offset)
                }
                done.insert(next.offset)
                await onStatus(.separating(Double(done.count) / Double(starts.count)))
                await Task.yield()
            }
            guard isCurrent() else { return }
            if stem.rms() < 0.0001 {
                // A silent stem means separation produced
                // nothing usable; do not cache it and let
                // the centre-channel fallback take over.
                AppLog.log("Sing 分離結果が無音のため簡易モード")
                if SingShared.stem === stem {
                    SingShared.publishStem(nil, generation: generation, gain: 1)
                }
                SingShared.fallback = true
                await onStatus(.failed("ボーカル分離に失敗したため簡易モードにしました"))
                return
            }
            saveCachedStem(model: model, videoId: videoId, stem: stem,
                           gain: calibration?.gain ?? 1)
            await onStatus(.ready)
        } catch {
            guard isCurrent() else { return }
            AppLog.log("Sing 分離失敗: \(error.localizedDescription)")
            if let publishedStem, SingShared.stem === publishedStem {
                SingShared.publishStem(nil, generation: generation, gain: 1)
            }
            SingShared.fallback = true
            await onStatus(.failed("ボーカル分離に失敗したため簡易モードにしました"))
        }
    }

    /// Cross-correlate a separated chunk against the
    /// mix to find the stem's sample lag
    /// (AAC priming + resampler latency) and the gain
    /// that best cancels it. Without this, subtraction
    /// is misaligned by milliseconds and the vocal
    /// stays fully audible.
    static func calibrate(mix: StereoMix,
                          separated: (left: [Float], right: [Float]),
                          chunkStart: Int) -> (lag: Int, gain: Float, correlation: Float, stemRMS: Double) {
        // The stem is derived from this very decode and
        // the STFT/iSTFT pair is sample-aligned, so the
        // true lag is ~0; a wide search only finds
        // spurious pitch-period alignments on periodic
        // music, and subtracting at a wrong lag layers a
        // delayed vocal over the original (reverb-like).
        // ±1024 also cuts the search cost 8x: the old
        // 8193 lags x 32768 samples x 2 dot products
        // (~0.5 GMAC) ran right at switch-on and starved
        // the audio thread into crackle. Narrowed to
        // ±256 (2026-12-22): the stem is derived from
        // this very decode, so the true lag is ~0
        // (offline ONNX check: best lag exactly 0), and
        // a wider window only invites pitch-period
        // aliases that bake a shifted stem into the
        // cache. Playback-timeline offset is the tap's
        // alignment search, not this one's.
        let segmentLength = 16384
        let maxLag = 256
        // Pick the loudest stem segment in the chunk so
        // an instrumental intro does not calibrate on
        // silence.
        var bestOffset = 8192
        var bestEnergy: Float = -1
        for offset in [8192, 65536, 131072, 196608] {
            guard offset + segmentLength <= separated.left.count else { continue }
            var energy: Float = 0
            for i in offset..<(offset + segmentLength) {
                energy += separated.left[i] * separated.left[i]
                    + separated.right[i] * separated.right[i]
            }
            if energy > bestEnergy {
                bestEnergy = energy
                bestOffset = offset
            }
        }
        let stemRMS = (Double(bestEnergy) / Double(segmentLength * 2)).squareRoot()
        guard stemRMS > 0.001 else { return (0, 1, 0, stemRMS) }

        var stemMono = [Float](repeating: 0, count: segmentLength)
        for i in 0..<segmentLength {
            stemMono[i] = (separated.left[bestOffset + i]
                + separated.right[bestOffset + i]) / 2
        }
        // Mix mono covering every candidate lag, zero
        // padded past the song edges.
        let mixBase = chunkStart + bestOffset - maxLag
        var mixMono = [Float](repeating: 0, count: segmentLength + maxLag * 2)
        for i in 0..<mixMono.count {
            let index = mixBase + i
            if index >= 0, index < mix.left.count {
                mixMono[i] = (Float(mix.left[index]) + Float(mix.right[index])) / 65534
            }
        }
        var stemEnergy: Float = 0
        stemMono.withUnsafeBufferPointer { stemPtr in
            vDSP_dotpr(stemPtr.baseAddress!, 1, stemPtr.baseAddress!, 1,
                       &stemEnergy, vDSP_Length(segmentLength))
        }
        guard stemEnergy > 0 else { return (0, 1, 0, stemRMS) }
        // Mix energy per lag from a prefix sum instead
        // of a second dot product per lag.
        var mixPrefix = [Float](repeating: 0, count: mixMono.count + 1)
        for i in 0..<mixMono.count {
            mixPrefix[i + 1] = mixPrefix[i] + mixMono[i] * mixMono[i]
        }
        var bestLag = 0
        var bestScore: Float = -1
        var bestDot: Float = 0
        mixMono.withUnsafeBufferPointer { mixPtr in
            stemMono.withUnsafeBufferPointer { stemPtr in
                for lag in -maxLag...maxLag {
                    var dot: Float = 0
                    let start = mixPtr.baseAddress! + (lag + maxLag)
                    vDSP_dotpr(start, 1, stemPtr.baseAddress!, 1,
                               &dot, vDSP_Length(segmentLength))
                    let mixEnergy = mixPrefix[lag + maxLag + segmentLength]
                        - mixPrefix[lag + maxLag]
                    // Normalised correlation, so the
                    // caller can tell a real alignment
                    // from calibrating on an instrumental
                    // chunk (near-zero correlation, any
                    // lag) and retry on a later chunk.
                    let score = mixEnergy > 0
                        ? dot / (mixEnergy * stemEnergy).squareRoot() : 0
                    if score > bestScore {
                        bestScore = score
                        bestLag = lag
                        bestDot = dot
                    }
                }
            }
        }
        // A lag pinned at the search boundary is not
        // an alignment (the corr-0 signature); treat
        // it as uncorrelated so it cannot publish a
        // misaligned stem that leaves the main vocal
        // layered over the accompaniment.
        if abs(bestLag) >= maxLag {
            return (bestLag, 1, 0, stemRMS)
        }
        // Refine gain over the whole chunk (edges
        // excluded) at the chosen lag, not just the
        // loudest 32768 samples: a gain fitted to one
        // loud segment under-subtracts elsewhere and
        // leaves the main vocal layered. Also verify
        // subtraction actually reduces energy.
        var dotAll = 0.0, stemAll = 0.0, mixAll = 0.0
        let lo = 8192, hi = min(separated.left.count, separated.right.count) - 8192
        if hi > lo {
            var i = lo
            while i < hi {
                let pos = chunkStart + i + bestLag
                if pos >= 0, pos < mix.left.count {
                    let m = (Double(mix.left[pos]) + Double(mix.right[pos])) / 65534
                    let v = Double(separated.left[i] + separated.right[i]) / 2
                    dotAll += m * v; stemAll += v * v; mixAll += m * m
                }
                i += 4
            }
        }
        var gain = bestDot / stemEnergy
        if stemAll > 0, mixAll > 0 {
            let refined = Float(dotAll / stemAll)
            if refined.isFinite, refined > 0 { gain = refined }
            let residual = mixAll - 2 * Double(gain) * dotAll
                + Double(gain * gain) * stemAll
            AppLog.log("Sing 校正残差: lag \(bestLag) gain \(gain) corr \(bestScore) residualRatio \(residual / mixAll)")
            if residual >= mixAll * 0.98 {
                return (bestLag, 1, 0, stemRMS)
            }
        }
        // The STFT/iSTFT scaling is exact and UVR
        // compensation is already applied, so a sane
        // gain is near 1. The old 0.25...4 clamp let a
        // mis-fit subtract up to 4x the stem: an inverted
        // vocal layered over the original, heard as
        // reverb/crackle rather than removal.
        gain = min(max(gain, 0.5), 1.5)
        return (bestLag, gain, bestScore, stemRMS)
    }

    static func chunkStarts(sampleCount: Int) -> [Int] {
        guard sampleCount > 0 else { return [] }
        let step = chunkSize - overlap
        var starts: [Int] = []
        var start = 0
        while true {
            starts.append(start)
            if start + chunkSize >= sampleCount { break }
            start += step
        }
        return starts
    }

    // MARK: - Decode

    /// Decoded mix kept as Int16, not Float: a
    /// 4:23 song is ~90 MB as Float stereo and half
    /// that as Int16, and the stem buffer beside it
    /// is another ~45 MB. Inside LiveContainer's
    /// shared memory budget the Float copy was the
    /// difference between separating and a jetsam
    /// kill (Magic at high probability, 2026-12-18).
    struct StereoMix {
        var left: [Int16]
        var right: [Int16]
        func sample(channel: Int, at index: Int) -> Float {
            let values = channel == 0 ? left : right
            guard index >= 0, index < values.count else { return 0 }
            return Float(values[index]) / 32767
        }
    }

    /// Whole-song Float decode + stem buffers grow
    /// linearly with duration; past this the simple
    /// mode is used instead of risking a jetsam kill
    /// on long live/medley tracks.
    static let maxSeparationSeconds = 720.0

    static func decodeStereo44100(fileURL: URL,
                                  maxSeconds: Double = maxSeparationSeconds) throws -> StereoMix {
        let file = try AVAudioFile(forReading: fileURL)
        let sourceRate = file.processingFormat.sampleRate
        guard sourceRate > 0, file.length >= 0,
              Double(file.length) / sourceRate <= maxSeconds else {
            AppLog.log("Sing 長尺のため簡易モード")
            throw SingError.decode
        }
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate, channels: 2, interleaved: false) else {
            throw SingError.decode
        }
        guard let converter = AVAudioConverter(from: file.processingFormat, to: targetFormat) else {
            throw SingError.decode
        }
        converter.primeMethod = .none
        var left: [Int16] = []
        var right: [Int16] = []
        let expectedFrames = Int(Double(file.length) / sourceRate * sampleRate)
        left.reserveCapacity(expectedFrames)
        right.reserveCapacity(expectedFrames)
        // Stream properly: the old loop signalled
        // .endOfStream to the converter after the
        // FIRST 44100-frame chunk and then broke on
        // the .endOfStream status, so every song
        // decoded to exactly one second. Calibration
        // then correlated a reflected 1-second loop
        // against silence at the playhead (corr 0.0,
        // lag -4096, gain clamped 0.25, repeated),
        // the 44100-sample stem was cached and
        // discarded on next play for length mismatch
        // (44100 vs 11602880 on Magic), and Sing
        // never separated past the first second.
        // The input block now pulls chunks from the
        // file on demand and only signals end of
        // stream at real EOF.
        var reachedEOF = false
        var iterationsLeft = expectedFrames / 4096 + 4096
        while true {
            iterationsLeft -= 1
            guard iterationsLeft >= 0 else { throw SingError.decode }
            guard let output = AVAudioPCMBuffer(
                pcmFormat: targetFormat, frameCapacity: 16384) else {
                throw SingError.decode
            }
            var conversionError: NSError?
            let status = converter.convert(to: output, error: &conversionError) { _, outStatus in
                if reachedEOF {
                    outStatus.pointee = .endOfStream
                    return nil
                }
                guard let input = AVAudioPCMBuffer(
                    pcmFormat: file.processingFormat, frameCapacity: 16384) else {
                    reachedEOF = true
                    outStatus.pointee = .endOfStream
                    return nil
                }
                do {
                    try file.read(into: input, frameCount: 16384)
                } catch {
                    reachedEOF = true
                    outStatus.pointee = .endOfStream
                    return nil
                }
                if input.frameLength == 0 {
                    reachedEOF = true
                    outStatus.pointee = .endOfStream
                    return nil
                }
                outStatus.pointee = .haveData
                return input
            }
            if status == .error { throw conversionError ?? SingError.decode }
            if output.frameLength > 0, let channels = output.floatChannelData {
                let n = Int(output.frameLength)
                guard left.count + n <= Int(maxSeconds * sampleRate) + 88200 else {
                    throw SingError.decode
                }
                for i in 0..<n {
                    let l = channels[0][i], r = channels[1][i]
                    left.append(Int16(max(-1, min(1, l.isFinite ? l : 0)) * 32767))
                    right.append(Int16(max(-1, min(1, r.isFinite ? r : 0)) * 32767))
                }
            }
            if status == .endOfStream { break }
        }
        // Never publish/cache a truncated decode.
        if left.isEmpty
            || abs(left.count - expectedFrames) > Int(sampleRate) {
            AppLog.log("Sing デコード長不一致のため簡易モード: \(left.count) vs \(expectedFrames)")
            throw SingError.decode
        }
        AppLog.log("Sing デコード完了: \(left.count) samples")
        return StereoMix(left: left, right: right)
    }

    // MARK: - Model download / compile

    private static var supportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Sing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func compiledModelURL(_ model: SingModel) -> URL {
        let name = model.packageName.replacingOccurrences(of: ".mlpackage", with: ".mlmodelc")
        return supportDirectory.appendingPathComponent(name, isDirectory: true)
    }

    /// Serialises download+compile per model.
    /// Separation and the Settings download button
    /// could otherwise fetch the same model at once,
    /// deleting each other's package directory
    /// mid-download; one side then failed and Sing
    /// stayed in the simple mode for that song.
    private actor ModelLoadGate {
        private var inFlight: [SingModel: Task<Void, Error>] = [:]
        func run(_ model: SingModel,
                 operation: @escaping () async throws -> Void) async throws {
            if let existing = inFlight[model] {
                try await existing.value
                return
            }
            let task = Task { try await operation() }
            inFlight[model] = task
            do {
                try await task.value
                inFlight[model] = nil
            } catch {
                inFlight[model] = nil
                throw error
            }
        }
    }
    private static let modelLoadGate = ModelLoadGate()

    static func loadModel(_ model: SingModel,
                          onStatus: @escaping @MainActor (SingController.Status) -> Void) async throws -> MLModel {
        let config = MLModelConfiguration()
        // Low-power mode (battery 8% report): keep
        // inference off the GPU, whose buffers are
        // the expensive ones inside LiveContainer.
        config.computeUnits = ProcessInfo.processInfo.isLowPowerModeEnabled
            ? .cpuAndNeuralEngine : .all
        let compiledURL = compiledModelURL(model)
        if FileManager.default.fileExists(atPath: compiledURL.path) {
            do {
                return try MLModel(contentsOf: compiledURL, configuration: config)
            } catch {
                // A corrupt/incomplete compiled model
                // (kill mid-compile) failed every load
                // forever — Voc_FT never recovered.
                // Delete it and download afresh below.
                AppLog.log("Sing コンパイル済みモデル破損のため再取得: \(model.rawValue) \(error.localizedDescription)")
                try? FileManager.default.removeItem(at: compiledURL)
            }
        }
        await onStatus(.downloadingModel(0))
        try await modelLoadGate.run(model) {
            // Another caller may have finished while
            // this one waited on the gate.
            if FileManager.default.fileExists(atPath: compiledURL.path) {
                return
            }
            let packageURL = try await downloadModelPackage(model) { progress in
                await onStatus(.downloadingModel(progress))
            }
            let compiled = try await MLModel.compileModel(at: packageURL)
            try? FileManager.default.removeItem(at: compiledURL)
            try FileManager.default.moveItem(at: compiled, to: compiledURL)
            try? FileManager.default.removeItem(at: packageURL)
        }
        do {
            return try MLModel(contentsOf: compiledURL, configuration: config)
        } catch {
            AppLog.log("Sing モデル読み込み失敗: \(model.rawValue) \(error.localizedDescription)")
            try? FileManager.default.removeItem(at: compiledURL)
            throw error
        }
    }

    /// The .mlpackage is a directory of files on
    /// Hugging Face; enumerate it through the tree API
    /// and fetch each file into place.
    private static func downloadModelPackage(_ model: SingModel,
                                             progress: @escaping (Double) async -> Void) async throws -> URL {
        if model.usesReleaseZip {
            return try await downloadReleasePackage(model, progress: progress)
        }
        let repo = "gyoom/UVR-MDX-CoreML"
        let packageName = model.packageName
        guard let treeURL = URL(string:
            "https://huggingface.co/api/models/\(repo)/tree/main/\(packageName)?recursive=true") else {
            throw SingError.modelDownload
        }
        let (treeData, treeResponse) = try await URLSession.shared.data(from: treeURL)
        guard (treeResponse as? HTTPURLResponse)?.statusCode == 200,
              let entries = try JSONSerialization.jsonObject(with: treeData) as? [[String: Any]] else {
            throw SingError.modelDownload
        }
        let files: [(path: String, size: Int)] = entries
            .filter { ($0["type"] as? String) == "file" }
            .compactMap { entry in
                guard let path = entry["path"] as? String else { return nil }
                return (path, (entry["size"] as? NSNumber)?.intValue ?? 0)
            }
        guard !files.isEmpty else { throw SingError.modelDownload }

        let packageURL = supportDirectory.appendingPathComponent(packageName, isDirectory: true)
        try? FileManager.default.removeItem(at: packageURL)
        for (index, file) in files.enumerated() {
            let path = file.path
            let relative = String(path.dropFirst(packageName.count + 1))
            guard let fileURL = URL(string:
                "https://huggingface.co/\(repo)/resolve/main/\(path)") else {
                throw SingError.modelDownload
            }
            let (data, response) = try await URLSession.shared.data(from: fileURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  file.size == 0 || data.count == file.size else {
                throw SingError.modelDownload
            }
            let destination = packageURL.appendingPathComponent(relative)
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try data.write(to: destination)
            await progress(Double(index + 1) / Double(files.count))
        }
        return packageURL
    }

    /// Models without a public CoreML build are
    /// converted by CI from the UVR ONNX and hosted
    /// as release asset zips.
    private static func downloadReleasePackage(_ model: SingModel,
                                               progress: @escaping (Double) async -> Void) async throws -> URL {
        guard let zipURL = URL(string:
            "https://github.com/nununununununununununununu/LyricFlow/releases/download/sing-models/\(model.packageName).zip") else {
            throw SingError.modelDownload
        }
        let (data, response) = try await URLSession.shared.data(from: zipURL)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count > 1_000_000 else {
            throw SingError.modelDownload
        }
        await progress(0.9)
        let packageURL = supportDirectory.appendingPathComponent(
            model.packageName, isDirectory: true)
        try? FileManager.default.removeItem(at: packageURL)
        try unzip(data, to: supportDirectory)
        guard FileManager.default.fileExists(atPath: packageURL.path) else {
            throw SingError.modelDownload
        }
        await progress(1)
        return packageURL
    }

    /// Minimal ZIP reader (stored + deflate entries)
    /// for the release packages; no zip dependency.
    private static func unzip(_ data: Data, to directory: URL) throws {
        var offset = 0
        func u16(_ at: Int) -> Int {
            Int(data[at]) | Int(data[at + 1]) << 8
        }
        func u32(_ at: Int) -> Int {
            Int(data[at]) | Int(data[at + 1]) << 8
                | Int(data[at + 2]) << 16 | Int(data[at + 3]) << 24
        }
        while offset + 30 <= data.count, u32(offset) == 0x04034b50 {
            let method = u16(offset + 8)
            let compressedSize = u32(offset + 18)
            let uncompressedSize = u32(offset + 22)
            guard compressedSize <= 256 * 1024 * 1024,
                  uncompressedSize <= 256 * 1024 * 1024 else {
                throw SingError.modelDownload
            }
            let nameLength = u16(offset + 26)
            let extraLength = u16(offset + 28)
            let nameStart = offset + 30
            guard nameStart + nameLength <= data.count,
                  let name = String(data: data[nameStart..<(nameStart + nameLength)],
                                    encoding: .utf8),
                  !name.contains(".."), !name.hasPrefix("/") else {
                throw SingError.modelDownload
            }
            let bodyStart = nameStart + nameLength + extraLength
            let bodyEnd = bodyStart + compressedSize
            guard bodyEnd <= data.count else { throw SingError.modelDownload }
            if !name.hasSuffix("/") {
                let body = data[bodyStart..<bodyEnd]
                let plain: Data
                if method == 0 {
                    plain = Data(body)
                } else if method == 8 {
                    let capacity = max(uncompressedSize, 1)
                    var buffer = Data(count: capacity)
                    let written = buffer.withUnsafeMutableBytes { dst in
                        body.withUnsafeBytes { src in
                            compression_decode_buffer(
                                dst.baseAddress!.assumingMemoryBound(to: UInt8.self), capacity,
                                src.baseAddress!.assumingMemoryBound(to: UInt8.self), body.count,
                                nil, COMPRESSION_ZLIB)
                        }
                    }
                    guard written > 0,
                          uncompressedSize == 0 || written == uncompressedSize else {
                        throw SingError.modelDownload
                    }
                    plain = buffer.prefix(written)
                } else {
                    throw SingError.modelDownload
                }
                let destination = directory.appendingPathComponent(name)
                try FileManager.default.createDirectory(
                    at: destination.deletingLastPathComponent(),
                    withIntermediateDirectories: true)
                try plain.write(to: destination)
            }
            offset = bodyEnd
        }
    }

    // MARK: - Storage (Settings)

    static func isModelDownloaded(_ model: SingModel) -> Bool {
        FileManager.default.fileExists(atPath: compiledModelURL(model).path)
    }

    /// Compiled model plus any leftover download package.
    static func modelSizeBytes(_ model: SingModel) -> Int64 {
        directorySize(compiledModelURL(model))
            + directorySize(supportDirectory.appendingPathComponent(
                model.packageName, isDirectory: true))
    }

    static func downloadModel(_ model: SingModel,
                              progress: @escaping (Double) -> Void) async throws {
        _ = try await loadModel(model) { status in
            if case .downloadingModel(let p) = status { progress(p) }
        }
    }

    static func deleteModel(_ model: SingModel) {
        try? FileManager.default.removeItem(at: compiledModelURL(model))
        try? FileManager.default.removeItem(at: supportDirectory.appendingPathComponent(
            model.packageName, isDirectory: true))
    }

    /// Every downloaded model, not just the selected
    /// one: deleting the selected model used to leave
    /// the others behind with no total anywhere.
    static var allModelsSizeBytes: Int64 {
        SingModel.allCases.reduce(0) { $0 + modelSizeBytes($1) }
    }

    static func deleteAllModels() {
        for model in SingModel.allCases {
            deleteModel(model)
        }
    }

    static var stemCacheSizeBytes: Int64 {
        directorySize(stemCacheDirectory)
    }

    static var stemCacheCount: Int {
        (try? FileManager.default.contentsOfDirectory(
            at: stemCacheDirectory, includingPropertiesForKeys: nil).count) ?? 0
    }

    static func clearStemCache() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(
            at: stemCacheDirectory, includingPropertiesForKeys: nil) else { return }
        for file in files { try? fm.removeItem(at: file) }
    }

    private static func directorySize(_ url: URL) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: url, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) else {
            return 0
        }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            let values = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            if values?.isRegularFile == true {
                total += Int64(values?.fileSize ?? 0)
            }
        }
        return total
    }

    // MARK: - Stem cache

    private static var stemCacheDirectory: URL {
        let dir = supportDirectory.appendingPathComponent("Stems", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func stemCacheURL(model: SingModel, videoId: String) -> URL {
        let safe = videoId.unicodeScalars.map {
            CharacterSet.alphanumerics.contains($0) ? Character($0) : "_"
        }
        // 9482 keeps its pre-picker cache names.
        // stem3: stem2 caches could hold a calibration
        // guessed on an instrumental chunk, which made
        // that song permanently ineffective.
        let suffix = model == .mdx9482 ? "" : "-" + model.rawValue
        return stemCacheDirectory.appendingPathComponent(String(safe) + suffix + ".stem9")
    }

    private static func loadCachedStem(model: SingModel, videoId: String, fileURL: URL)
        -> (stem: VocalStemBuffer, gain: Float)? {
        let url = stemCacheURL(model: model, videoId: videoId)
        let maxCacheBytes = Int(maxSeparationSeconds * sampleRate) * 4 + 4
        guard let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize,
              size >= 8, size <= maxCacheBytes else {
            if let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize,
               size > maxCacheBytes {
                try? FileManager.default.removeItem(at: url)
            }
            return nil
        }
        let sampleCount = (size - 4) / 4
        // Validate length BEFORE allocating/loading:
        // the old order read the whole cache as Data
        // (~46 MB) beside the stem, then discarded it
        // for the 44100 vs 11602880 mismatch.
        if let file = try? AVAudioFile(forReading: fileURL),
           file.processingFormat.sampleRate > 0 {
            let expected = Double(file.length)
                / file.processingFormat.sampleRate * sampleRate
            if abs(Double(sampleCount) - expected) > sampleRate {
                AppLog.log("Sing キャッシュ長不一致のため破棄: \(sampleCount) vs \(Int(expected))")
                try? FileManager.default.removeItem(at: url)
                return nil
            }
        }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var gain: Float = 1
        if let head = try? handle.read(upToCount: 4), head.count == 4 {
            head.withUnsafeBytes { gain = $0.loadUnaligned(as: Float.self) }
        }
        gain = gain.isFinite ? min(max(gain, 0.5), 1.5) : 1
        let stem = VocalStemBuffer(sampleCount: sampleCount)
        stem.loadInterleaved(from: handle, byteCount: size - 4)
        // Touch for LRU.
        try? FileManager.default.setAttributes(
            [.modificationDate: Date()], ofItemAtPath: url.path)
        if stem.rms() < 0.0001 {
            AppLog.log("Sing キャッシュが無音のため破棄")
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        return (stem, gain)
    }

    private static func saveCachedStem(model: SingModel, videoId: String,
                                       stem: VocalStemBuffer, gain: Float) {
        let url = stemCacheURL(model: model, videoId: videoId)
        // Stream to a temp file then move into place:
        // building the whole cache as Data (twice, via
        // append) spiked memory on long songs, and a
        // kill mid-write must not leave a truncated
        // stem that later plays as ready.
        let tmp = url.appendingPathExtension("tmp")
        try? FileManager.default.removeItem(at: tmp)
        if FileManager.default.createFile(atPath: tmp.path, contents: nil),
           let handle = try? FileHandle(forWritingTo: tmp) {
            var gainValue = gain
            withUnsafeBytes(of: &gainValue) {
                handle.write(Data($0))
            }
            stem.writeInterleaved(to: handle)
            try? handle.close()
            try? FileManager.default.removeItem(at: url)
            try? FileManager.default.moveItem(at: tmp, to: url)
        }
        pruneStemCache()
    }

    private static func pruneStemCache() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(
            at: stemCacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey]) else { return }
        // Drop older caches: stem5 and earlier hold
        // stems blended across the whole chunk overlap
        // with gains up to 4x, which layered a smeared
        // vocal over the original (2026-12-18); stem7
        // KARA_2 caches hold stems made by feeding the
        // full mix to a vocal-stem model (2026-12-21);
        // stem8 caches may hold a calibration lag
        // picked as a pitch alias (2026-12-22).
        for file in files where ["stem2", "stem3", "stem4", "stem5", "stem6", "stem7", "stem8"]
            .contains(file.pathExtension) {
            try? fm.removeItem(at: file)
        }
        var entries: [(url: URL, size: Int, date: Date)] = files
            .filter { !["stem2", "stem3", "stem4", "stem5", "stem6", "stem7", "stem8"].contains($0.pathExtension) }
            .compactMap { url in
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
            return (url, values?.fileSize ?? 0, values?.contentModificationDate ?? .distantPast)
        }
        var total = entries.reduce(0) { $0 + $1.size }
        entries.sort { $0.date < $1.date }
        while total > stemCacheCapBytes, let oldest = entries.first {
            try? fm.removeItem(at: oldest.url)
            total -= oldest.size
            entries.removeFirst()
        }
    }
}

enum SingError: Error {
    case decode
    case modelDownload
    case inference
}

/// One chunk: STFT both channels, pack
/// [L_re, L_im, R_re, R_im] fp16, run the model,
/// iSTFT the predicted spectrogram. Voc_FT uses
/// n_fft 6144 (not a power of two), so it goes
/// through vDSP's general DFT; the others use the
/// packed real FFT. KARA_2 predicts the instrumental
/// (harmony kept), so its lead stem is mix - output.
final class ChunkSeparator {
    private let model: MLModel
    private let singModel: SingModel
    /// KARA_2 only: first-stage vocal separator
    /// (9482) whose output feeds KARA_2.
    private let stage1: ChunkSeparator?
    private let fftSetup: FFTSetup?
    private let dftForward: OpaquePointer?
    private let dftInverse: OpaquePointer?
    private let window: [Float]
    private var nFFT: Int { singModel.nFFT }
    private var dimF: Int { singModel.dimF }

    init(model: MLModel, singModel: SingModel, stage1Model: MLModel? = nil) {
        self.model = model
        self.singModel = singModel
        self.stage1 = stage1Model.map {
            ChunkSeparator(model: $0, singModel: .mdx9482)
        }
        if singModel.nFFT & (singModel.nFFT - 1) == 0 {
            fftSetup = vDSP_create_fftsetup(
                vDSP_Length(log2(Double(singModel.nFFT))),
                FFTRadix(kFFTRadix2))
            dftForward = nil
            dftInverse = nil
        } else {
            fftSetup = nil
            dftForward = vDSP_DFT_zop_CreateSetup(
                nil, vDSP_Length(singModel.nFFT), .FORWARD)
            dftInverse = vDSP_DFT_zop_CreateSetup(
                nil, vDSP_Length(singModel.nFFT), .INVERSE)
        }
        window = (0..<singModel.nFFT).map {
            0.5 - 0.5 * cos(2 * Float.pi * Float($0) / Float(singModel.nFFT))
        }
    }

    deinit {
        if let fftSetup { vDSP_destroy_fftsetup(fftSetup) }
        if let dftForward { vDSP_DFT_DestroySetup(dftForward) }
        if let dftInverse { vDSP_DFT_DestroySetup(dftInverse) }
    }

    func separate(mix: SingEngine.StereoMix, start: Int) throws -> (left: [Float], right: [Float]) {
        if singModel == .kara2 {
            guard let stage1 else { throw SingError.inference }
            // Stage 1: isolate the vocals from the mix.
            let vocal = try stage1.separate(mix: mix, start: start)
            // Stage 2: KARA_2 predicts the backing
            // vocals from the vocal stem; the lead to
            // subtract is what remains. The host
            // contract peak-normalises the vocal stem
            // before the STFT and scales the output
            // back by the same peak.
            var peak: Float = 0
            for i in 0..<vocal.left.count {
                peak = max(peak, abs(vocal.left[i]), abs(vocal.right[i]))
            }
            let norm = peak > 0.01 ? peak : 1
            let backingRaw = try separateSamples(
                left: vocal.left.map { $0 / norm },
                right: vocal.right.map { $0 / norm })
            let backing = (left: backingRaw.left.map { $0 * norm },
                           right: backingRaw.right.map { $0 * norm })
            var leadL = [Float](repeating: 0, count: vocal.left.count)
            var leadR = [Float](repeating: 0, count: vocal.right.count)
            for i in 0..<leadL.count {
                leadL[i] = vocal.left[i] - backing.left[i] * singModel.compensate
                leadR[i] = vocal.right[i] - backing.right[i] * singModel.compensate
            }
            return (leadL, leadR)
        }
        return try separateChunk(mix: mix, start: start)
    }

    /// Run the model on already-separated stereo
    /// samples (one chunk, chunkSize long).
    private func separateSamples(left: [Float], right: [Float])
        throws -> (left: [Float], right: [Float]) {
        func reflected(_ values: [Float], _ index: Int) -> Float {
            let n = values.count
            guard n > 1 else { return values.first ?? 0 }
            let period = 2 * (n - 1)
            var i = index % period
            if i < 0 { i += period }
            if i >= n { i = period - i }
            return values[i]
        }
        return try runModel { channel, index in
            reflected(channel == 0 ? left : right, index)
        }
    }

    private func separateChunk(mix: SingEngine.StereoMix, start: Int)
        throws -> (left: [Float], right: [Float]) {
        let output = try runModel { channel, index in
            self.sample(mix, channel: channel, at: start + index)
        }
        if singModel.predictsInstrumental {
            // Output is the accompaniment; the stem to
            // subtract is the vocal.
            var left = output.left
            var right = output.right
            for i in 0..<left.count {
                let pos = start + i
                left[i] = mix.sample(channel: 0, at: pos)
                    - left[i] * singModel.compensate
                right[i] = mix.sample(channel: 1, at: pos)
                    - right[i] * singModel.compensate
            }
            return (left, right)
        }
        return output
    }

    /// STFT -> model -> iSTFT for one chunk.
    /// `sampleAt` gives chunk-relative samples
    /// (negative / past-end indices are context).
    private func runModel(sampleAt: (Int, Int) -> Float)
        throws -> (left: [Float], right: [Float]) {
        let input = try MLMultiArray(
            shape: [1, 4, NSNumber(value: dimF), NSNumber(value: SingEngine.dimT)],
            dataType: .float16)
        let pointer = input.dataPointer.bindMemory(to: UInt16.self, capacity: input.count)
        let inStrides = input.strides.map { $0.intValue }
        guard inStrides.count == 4,
              3 * inStrides[1] + (dimF - 1) * inStrides[2]
                + (SingEngine.dimT - 1) * inStrides[3] < input.count,
              fftSetup != nil || dftForward != nil else {
            throw SingError.inference
        }
        pack(channel: 0, plane: 0,
             strides: inStrides, into: pointer, sampleAt: sampleAt)
        pack(channel: 1, plane: 2,
             strides: inStrides, into: pointer, sampleAt: sampleAt)
        if singModel == .kara2 {
            // KARA_2's host contract zeroes bins 0-2.
            for plane in 0..<4 {
                for bin in 0..<3 {
                    for f in 0..<SingEngine.dimT {
                        pointer[plane * inStrides[1] + bin * inStrides[2]
                            + f * inStrides[3]] = 0
                    }
                }
            }
        }
        let provider = try MLDictionaryFeatureProvider(dictionary: ["input": input])
        let output = try model.prediction(from: provider)
        guard let stem = output.featureValue(for: "output")?.multiArrayValue,
              stem.dataType == .float16,
              stem.shape.map({ $0.intValue }) == [1, 4, dimF, SingEngine.dimT],
              stem.strides.count == 4,
              inStrides.count == 4 else {
            // A model whose output shape differs (wrong
            // dim_f for the selected model) would be
            // read out of bounds by unpack.
            AppLog.log("Sing モデル出力形状不一致のため簡易モード")
            throw SingError.inference
        }
        let outPointer = stem.dataPointer.bindMemory(to: UInt16.self, capacity: stem.count)
        let outStrides = stem.strides.map { $0.intValue }
        guard 3 * outStrides[1] + (dimF - 1) * outStrides[2]
                + (SingEngine.dimT - 1) * outStrides[3] < stem.count,
              fftSetup != nil || dftInverse != nil else {
            throw SingError.inference
        }
        let left = unpack(plane: 0, strides: outStrides, from: outPointer)
        let right = unpack(plane: 2, strides: outStrides, from: outPointer)
        return (left, right)
    }

    private func sample(_ mix: SingEngine.StereoMix, channel: Int, at index: Int) -> Float {
        let n = mix.left.count
        guard n > 1 else { return mix.sample(channel: channel, at: 0) }
        // Reflect with a modulo period. The old
        // bounce loop never converged when the index
        // was more than about twice the song length
        // (short interludes under one chunk), hanging
        // separation until the watchdog killed the app.
        let period = 2 * (n - 1)
        var i = index % period
        if i < 0 { i += period }
        if i >= n { i = period - i }
        return mix.sample(channel: channel, at: i)
    }

    // Float16 is unavailable on Mac Catalyst, so the
    // MLMultiArray fp16 storage is handled as raw
    // UInt16 bit patterns with manual conversion.
    private static func halfBits(_ value: Float) -> UInt16 {
        let bits = value.bitPattern
        let sign = UInt16((bits >> 16) & 0x8000)
        let exp = Int((bits >> 23) & 0xff) - 127 + 15
        let frac = bits & 0x7fffff
        if exp >= 31 { return sign | 0x7c00 | (frac != 0 ? 0x200 : 0) }
        if exp <= 0 {
            if exp < -10 { return sign }
            let m = frac | 0x800000
            let shift = 14 - exp
            var half = UInt16(m >> shift)
            if (m >> (shift - 1)) & 1 == 1 && (half & 1 == 1 || (m & ((1 << (shift - 1)) - 1)) != 0) { half += 1 }
            return sign | half
        }
        var half = sign | UInt16(exp << 10) | UInt16(frac >> 13)
        if frac & 0x1000 != 0 && (half & 1 == 1 || frac & 0xfff != 0) { half += 1 }
        return half
    }

    private static func floatFromHalf(_ half: UInt16) -> Float {
        let sign = UInt32(half & 0x8000) << 16
        let exp = Int((half >> 10) & 0x1f)
        let frac = UInt32(half & 0x3ff)
        if exp == 0 {
            if frac == 0 { return Float(bitPattern: sign) }
            var e = -14
            var f = frac
            while f & 0x400 == 0 { f <<= 1; e -= 1 }
            f &= 0x3ff
            return Float(bitPattern: sign | UInt32(e + 127) << 23 | f << 13)
        }
        if exp == 31 { return Float(bitPattern: sign | 0x7f800000 | frac << 13) }
        return Float(bitPattern: sign | UInt32(exp - 15 + 127) << 23 | frac << 13)
    }

    private func pack(channel: Int, plane: Int,
                      strides: [Int],
                      into pointer: UnsafeMutablePointer<UInt16>,
                      sampleAt: (Int, Int) -> Float) {
        let n = nFFT
        var real = [Float](repeating: 0, count: n)
        var imag = [Float](repeating: 0, count: n)
        var frame = [Float](repeating: 0, count: n)
        let zero = [Float](repeating: 0, count: n)
        // Materialise the chunk plus its STFT context
        // once. The old inner loop called sample() —
        // with an Int modulo reflection — for every one
        // of the dimT*nFFT frame samples (~1M divisions
        // per channel per chunk), burning CPU beside
        // playback exactly while separation ran after
        // switch-on.
        let contextCount = SingEngine.chunkSize + n
        var context = [Float](repeating: 0, count: contextCount)
        for i in 0..<contextCount {
            context[i] = sampleAt(channel, -n / 2 + i)
        }
        for f in 0..<SingEngine.dimT {
            let base = f * SingEngine.hop
            for i in 0..<n {
                frame[i] = context[base + i] * window[i]
            }
            if let fftSetup {
                var split = DSPSplitComplex(realp: &real, imagp: &imag)
                frame.withUnsafeBufferPointer { frameBuf in
                    frameBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) {
                        vDSP_ctoz($0, 2, &split, 1, vDSP_Length(n / 2))
                    }
                }
                vDSP_fft_zrip(fftSetup, &split, 1,
                              vDSP_Length(log2(Double(n))), FFTDirection(FFT_FORWARD))
                // vDSP's real forward transform is
                // scaled by 2 against the plain DFT.
                for bin in 0..<dimF {
                    pointer[plane * strides[1] + bin * strides[2] + f * strides[3]] =
                        Self.halfBits(real[bin] / 2)
                    pointer[(plane + 1) * strides[1] + bin * strides[2] + f * strides[3]] =
                        Self.halfBits(bin == 0 ? 0 : imag[bin] / 2)
                }
            } else if let dftForward {
                vDSP_DFT_Execute(dftForward, frame, zero, &real, &imag)
                for bin in 0..<dimF {
                    pointer[plane * strides[1] + bin * strides[2] + f * strides[3]] =
                        Self.halfBits(real[bin])
                    pointer[(plane + 1) * strides[1] + bin * strides[2] + f * strides[3]] =
                        Self.halfBits(bin == 0 ? 0 : imag[bin])
                }
            }
        }
    }

    private func unpack(plane: Int, strides: [Int],
                        from pointer: UnsafePointer<UInt16>) -> [Float] {
        let n = nFFT
        let chunk = SingEngine.chunkSize
        var output = [Float](repeating: 0, count: chunk + n)
        var envelope = [Float](repeating: 0, count: chunk + n)
        var real = [Float](repeating: 0, count: n)
        var imag = [Float](repeating: 0, count: n)
        var frame = [Float](repeating: 0, count: n)
        var frameImag = [Float](repeating: 0, count: n)
        for f in 0..<SingEngine.dimT {
            if let fftSetup {
                // Zero the truncated band (dimF < nFFT/2,
                // e.g. Kim_Vocal_2): bins past dimF kept
                // the previous frame's values otherwise.
                for bin in dimF..<(n / 2) { real[bin] = 0; imag[bin] = 0 }
                for bin in 0..<dimF {
                    real[bin] = Self.floatFromHalf(pointer[plane * strides[1] + bin * strides[2] + f * strides[3]]) * 2
                    imag[bin] = bin == 0 ? 0
                        : Self.floatFromHalf(pointer[(plane + 1) * strides[1] + bin * strides[2] + f * strides[3]]) * 2
                }
                var split = DSPSplitComplex(realp: &real, imagp: &imag)
                vDSP_fft_zrip(fftSetup, &split, 1,
                              vDSP_Length(log2(Double(n))), FFTDirection(FFT_INVERSE))
                frame.withUnsafeMutableBufferPointer { frameBuf in
                    frameBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) {
                        vDSP_ztoc(&split, 1, $0, 2, vDSP_Length(n / 2))
                    }
                }
                // Forward/inverse pair scales by 2N;
                // the factor 2 above undoes the forward
                // scaling, leaving 2N to divide out.
                let scale = 1 / Float(2 * n)
                let offset = f * SingEngine.hop
                for i in 0..<n {
                    let w = window[i]
                    output[offset + i] += frame[i] * scale * w
                    envelope[offset + i] += w * w
                }
            } else if let dftInverse {
                // Hermitian spectrum: bin n-k is the
                // conjugate of bin k; Nyquist dropped.
                for bin in 0..<n {
                    if bin < dimF {
                        real[bin] = Self.floatFromHalf(pointer[plane * strides[1] + bin * strides[2] + f * strides[3]])
                        imag[bin] = bin == 0 ? 0
                            : Self.floatFromHalf(pointer[(plane + 1) * strides[1] + bin * strides[2] + f * strides[3]])
                    } else if bin <= n - dimF {
                        // Truncated band above dimF
                        // (dimF can be below nFFT/2).
                        real[bin] = 0
                        imag[bin] = 0
                    } else {
                        real[bin] = real[n - bin]
                        imag[bin] = -imag[n - bin]
                    }
                }
                vDSP_DFT_Execute(dftInverse, real, imag, &frame, &frameImag)
                // vDSP inverse DFT is unnormalised
                // (pair scales by N); the calibration
                // gain absorbs any residual scale error.
                let scale = 1 / Float(n)
                let offset = f * SingEngine.hop
                for i in 0..<n {
                    let w = window[i]
                    output[offset + i] += frame[i] * scale * w
                    envelope[offset + i] += w * w
                }
            }
        }
        var result = [Float](repeating: 0, count: chunk)
        for i in 0..<chunk {
            let env = envelope[i + n / 2]
            result[i] = env > 1e-8 ? output[i + n / 2] / env : 0
        }
        return result
    }
}
