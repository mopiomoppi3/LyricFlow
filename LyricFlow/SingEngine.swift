import Foundation
import AVFoundation
import Accelerate
import CoreML

/// Apple Music Sing-style vocal control by ML stem
/// separation (the user's request, 2026-12-18).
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
    private var written: [Bool]
    private let lock = NSLock()

    init(sampleCount: Int) {
        self.sampleCount = max(sampleCount, 0)
        left = [Int16](repeating: 0, count: self.sampleCount)
        right = [Int16](repeating: 0, count: self.sampleCount)
        written = [Bool](repeating: false, count: self.sampleCount)
    }

    /// Write one separated chunk, crossfading over any
    /// already-written overlap so chunk seams do not
    /// click or double up.
    func write(start: Int, left chunkL: [Float], right chunkR: [Float], overlap: Int) {
        lock.lock()
        defer { lock.unlock() }
        let n = min(chunkL.count, chunkR.count)
        for i in 0..<n {
            let pos = start + i
            guard pos >= 0, pos < sampleCount else { continue }
            let l = max(-1, min(1, chunkL[i]))
            let r = max(-1, min(1, chunkR[i]))
            if written[pos], overlap > 0 {
                // Raised-cosine blend across the overlap
                // band at either edge of the chunk.
                let edge = min(i, n - 1 - i)
                if edge < overlap {
                    let w = 0.5 - 0.5 * cos(Double.pi * Double(edge) / Double(overlap))
                    let oldL = Double(left[pos]) / 32767.0
                    let oldR = Double(right[pos]) / 32767.0
                    left[pos] = Int16(max(-1, min(1, oldL * (1 - w) + Double(l) * w)) * 32767)
                    right[pos] = Int16(max(-1, min(1, oldR * (1 - w) + Double(r) * w)) * 32767)
                    continue
                }
            }
            left[pos] = Int16(l * 32767)
            right[pos] = Int16(r * 32767)
            written[pos] = true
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
                written[i] = true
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

    /// Vocal sample at a fractional 44.1 kHz position,
    /// linearly interpolated. Unwritten regions read as
    /// silence, so playback ahead of the separation
    /// frontier simply keeps the original vocals.
    func sample(at position: Double, channel: Int) -> Float {
        guard sampleCount > 0 else { return 0 }
        let i = Int(position.rounded(.down))
        guard i >= 0, i < sampleCount else { return 0 }
        let frac = Float(position - Double(i))
        // Never block the audio thread behind a chunk
        // write; a skipped sample is inaudible.
        guard lock.try() else { return 0 }
        defer { lock.unlock() }
        guard written[i] else { return 0 }
        let a = Float(channel == 0 ? left[i] : right[i]) / 32767.0
        if frac <= 0 || i + 1 >= sampleCount || !written[i + 1] { return a }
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
    /// One-pole lowpass state for the centre-channel
    /// fallback; audio thread only.
    static var fallbackLowpass: Double = 0

    static var level: Float {
        get { lock.lock(); defer { lock.unlock() }; return _level }
        set { lock.lock(); _level = newValue; lock.unlock() }
    }
    static var stem: VocalStemBuffer? {
        get { lock.lock(); defer { lock.unlock() }; return _stem }
        set { lock.lock(); _stem = newValue; lock.unlock() }
    }
    static var fallback: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _fallback }
        set { lock.lock(); _fallback = newValue; lock.unlock() }
    }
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
    /// 1 = original vocals, 0 = vocals removed.
    @Published var vocalLevel: Double {
        didSet {
            SingShared.level = Float(vocalLevel)
            UserDefaults.standard.set(vocalLevel, forKey: "singVocalLevel")
            if vocalLevel < 0.999 { ensureSeparation() }
        }
    }

    private var videoId: String?
    private var localFileURL: URL?
    private var playheadSeconds: Double = 0
    private var workTask: Task<Void, Never>?
    private var generation = 0
    /// Sample position the rolling separation should
    /// prioritise; updated on seek. Read by the worker.
    private let priorityLock = NSLock()
    private var prioritySample = 0

    private init() {
        let saved = UserDefaults.standard.object(forKey: "singVocalLevel") as? Double
        vocalLevel = saved ?? 1
        SingShared.level = Float(vocalLevel)
    }

    var isEnabled: Bool { vocalLevel < 0.999 }

    /// Settings: back to the original vocal level.
    func resetVocalLevel() {
        vocalLevel = 1
    }

    /// Settings deleted the model: stop any in-flight
    /// separation so it cannot recreate it mid-delete.
    func modelDeleted() {
        generation += 1
        workTask?.cancel()
        workTask = nil
        if case .downloadingModel = status { status = .idle }
        if case .separating = status { status = .idle }
    }

    var statusText: String? {
        switch status {
        case .idle, .ready: return nil
        case .downloadingModel(let p): return "モデルをダウンロード中 \(Int(p * 100))%"
        case .separating(let p): return "ボーカルを分離中 \(Int(p * 100))%"
        case .fallback: return "この曲は簡易モードでボーカルを下げています"
        case .failed(let message): return message
        }
    }

    /// Called by the player whenever a track is
    /// installed. `localURL` is nil for HLS/remote
    /// playback, which uses the centre-channel fallback.
    func trackInstalled(videoId: String, localURL: URL?, playhead: Double) {
        if self.videoId != videoId {
            generation += 1
            workTask?.cancel()
            workTask = nil
            SingShared.stem = nil
            SingShared.fallback = false
            status = .idle
        }
        self.videoId = videoId
        localFileURL = localURL
        playheadSeconds = playhead
        setPriority(seconds: playhead)
        if isEnabled { ensureSeparation() }
    }

    func seeked(to seconds: Double) {
        playheadSeconds = seconds
        setPriority(seconds: seconds)
    }

    private func setPriority(seconds: Double) {
        priorityLock.lock()
        prioritySample = Int(max(0, seconds) * 44100)
        priorityLock.unlock()
    }

    private func currentPriority() -> Int {
        priorityLock.lock()
        defer { priorityLock.unlock() }
        return prioritySample
    }

    private func ensureSeparation() {
        guard let videoId else { return }
        guard workTask == nil, status != .ready else { return }
        guard let localFileURL else {
            SingShared.fallback = true
            status = .fallback
            return
        }
        SingShared.fallback = false
        let gen = generation
        let priority = { [weak self] in self?.currentPriority() ?? 0 }
        workTask = Task { [weak self] in
            await SingEngine.run(
                videoId: videoId,
                fileURL: localFileURL,
                prioritySample: priority,
                isCurrent: { [weak self] in
                    guard let self else { return false }
                    return self.generation == gen && !Task.isCancelled
                },
                onStatus: { [weak self] status in
                    Task { @MainActor in
                        guard let self, self.generation == gen else { return }
                        self.status = status
                        if status == .ready || status == .fallback {
                            self.workTask = nil
                        }
                        if case .failed = status { self.workTask = nil }
                    }
                })
        }
    }
}

enum SingEngine {
    static let sampleRate = 44100.0
    static let nFFT = 4096
    static let hop = 1024
    static let dimF = 2048
    static let dimT = 256
    /// Samples per chunk: hop * (dimT - 1), so the
    /// centre-padded STFT yields exactly dimT frames.
    static let chunkSize = hop * (dimT - 1)
    static let overlap = 65536
    static let stemCacheCapBytes = 300 * 1024 * 1024

    static func run(videoId: String,
                    fileURL: URL,
                    prioritySample: @escaping () -> Int,
                    isCurrent: @escaping () -> Bool,
                    onStatus: @escaping (SingController.Status) -> Void) async {
        do {
            // Cached stem from an earlier play.
            if let cached = loadCachedStem(videoId: videoId) {
                guard isCurrent() else { return }
                SingShared.stem = cached
                onStatus(.ready)
                return
            }
            onStatus(.separating(0))
            let mix = try decodeStereo44100(fileURL: fileURL)
            guard isCurrent(), !mix.left.isEmpty else { return }
            let stem = VocalStemBuffer(sampleCount: mix.left.count)
            SingShared.stem = stem

            let model = try await loadModel(onStatus: onStatus)
            guard isCurrent() else { return }

            let starts = chunkStarts(sampleCount: mix.left.count)
            var done = Set<Int>()
            let separator = ChunkSeparator(model: model)
            while done.count < starts.count {
                guard isCurrent() else { return }
                let priority = prioritySample()
                // Nearest unfinished chunk to the playhead,
                // preferring forward so separation runs
                // ahead of playback.
                let next = starts.enumerated()
                    .filter { !done.contains($0.offset) }
                    .min { a, b in
                        let da = a.element - priority
                        let db = b.element - priority
                        let ka = da >= -chunkSize ? abs(da) : abs(da) + chunkSize * 4
                        let kb = db >= -chunkSize ? abs(db) : abs(db) + chunkSize * 4
                        return ka < kb
                    }
                guard let next else { break }
                let separated = try separator.separate(mix: mix, start: next.element)
                stem.write(start: next.element,
                           left: separated.left, right: separated.right,
                           overlap: overlap)
                done.insert(next.offset)
                onStatus(.separating(Double(done.count) / Double(starts.count)))
                await Task.yield()
            }
            guard isCurrent() else { return }
            saveCachedStem(videoId: videoId, stem: stem)
            onStatus(.ready)
        } catch {
            guard isCurrent() else { return }
            AppLog.log("Sing 分離失敗: \(error.localizedDescription)")
            SingShared.fallback = true
            onStatus(.failed("ボーカル分離に失敗したため簡易モードにしました"))
        }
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

    struct StereoMix {
        var left: [Float]
        var right: [Float]
    }

    static func decodeStereo44100(fileURL: URL) throws -> StereoMix {
        let file = try AVAudioFile(forReading: fileURL)
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate, channels: 2, interleaved: false) else {
            throw SingError.decode
        }
        guard let converter = AVAudioConverter(from: file.processingFormat, to: targetFormat) else {
            throw SingError.decode
        }
        var left: [Float] = []
        var right: [Float] = []
        let capacity: AVAudioFrameCount = 44100
        while true {
            guard let input = AVAudioPCMBuffer(
                pcmFormat: file.processingFormat, frameCapacity: capacity) else {
                throw SingError.decode
            }
            try file.read(into: input, frameCount: capacity)
            let isLast = input.frameLength == 0
            guard let output = AVAudioPCMBuffer(
                pcmFormat: targetFormat, frameCapacity: capacity * 2) else {
                throw SingError.decode
            }
            var fed = false
            var conversionError: NSError?
            let status = converter.convert(to: output, error: &conversionError) { _, outStatus in
                if fed || isLast {
                    outStatus.pointee = .endOfStream
                    return nil
                }
                fed = true
                outStatus.pointee = .haveData
                return input
            }
            if status == .error { throw conversionError ?? SingError.decode }
            if output.frameLength > 0, let channels = output.floatChannelData {
                let n = Int(output.frameLength)
                left.append(contentsOf: UnsafeBufferPointer(start: channels[0], count: n))
                right.append(contentsOf: UnsafeBufferPointer(start: channels[1], count: n))
            }
            if isLast || status == .endOfStream { break }
        }
        if left.isEmpty { throw SingError.decode }
        return StereoMix(left: left, right: right)
    }

    // MARK: - Model download / compile

    private static var supportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Sing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static var compiledModelURL: URL {
        supportDirectory.appendingPathComponent("UVR_MDXNET_9482.mlmodelc", isDirectory: true)
    }

    static func loadModel(onStatus: @escaping (SingController.Status) -> Void) async throws -> MLModel {
        let config = MLModelConfiguration()
        config.computeUnits = .all
        if FileManager.default.fileExists(atPath: compiledModelURL.path) {
            return try MLModel(contentsOf: compiledModelURL, configuration: config)
        }
        onStatus(.downloadingModel(0))
        let packageURL = try await downloadModelPackage { progress in
            onStatus(.downloadingModel(progress))
        }
        let compiled = try await MLModel.compileModel(at: packageURL)
        try? FileManager.default.removeItem(at: compiledModelURL)
        try FileManager.default.moveItem(at: compiled, to: compiledModelURL)
        try? FileManager.default.removeItem(at: packageURL)
        return try MLModel(contentsOf: compiledModelURL, configuration: config)
    }

    /// The .mlpackage is a directory of files on
    /// Hugging Face; enumerate it through the tree API
    /// and fetch each file into place.
    private static func downloadModelPackage(progress: @escaping (Double) -> Void) async throws -> URL {
        let repo = "gyoom/UVR-MDX-CoreML"
        let packageName = "UVR_MDXNET_9482.mlpackage"
        guard let treeURL = URL(string:
            "https://huggingface.co/api/models/\(repo)/tree/main/\(packageName)?recursive=true") else {
            throw SingError.modelDownload
        }
        let (treeData, treeResponse) = try await URLSession.shared.data(from: treeURL)
        guard (treeResponse as? HTTPURLResponse)?.statusCode == 200,
              let entries = try JSONSerialization.jsonObject(with: treeData) as? [[String: Any]] else {
            throw SingError.modelDownload
        }
        let files = entries.filter { ($0["type"] as? String) == "file" }
            .compactMap { $0["path"] as? String }
        guard !files.isEmpty else { throw SingError.modelDownload }

        let packageURL = supportDirectory.appendingPathComponent(packageName, isDirectory: true)
        try? FileManager.default.removeItem(at: packageURL)
        for (index, path) in files.enumerated() {
            let relative = String(path.dropFirst(packageName.count + 1))
            guard let fileURL = URL(string:
                "https://huggingface.co/\(repo)/resolve/main/\(path)") else {
                throw SingError.modelDownload
            }
            let (data, response) = try await URLSession.shared.data(from: fileURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                throw SingError.modelDownload
            }
            let destination = packageURL.appendingPathComponent(relative)
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try data.write(to: destination)
            progress(Double(index + 1) / Double(files.count))
        }
        return packageURL
    }

    // MARK: - Storage (Settings)

    static var isModelDownloaded: Bool {
        FileManager.default.fileExists(atPath: compiledModelURL.path)
    }

    /// Compiled model plus any leftover download package.
    static var modelSizeBytes: Int64 {
        directorySize(compiledModelURL)
            + directorySize(supportDirectory.appendingPathComponent(
                "UVR_MDXNET_9482.mlpackage", isDirectory: true))
    }

    static func downloadModel(progress: @escaping (Double) -> Void) async throws {
        _ = try await loadModel { status in
            if case .downloadingModel(let p) = status { progress(p) }
        }
    }

    static func deleteModel() {
        try? FileManager.default.removeItem(at: compiledModelURL)
        try? FileManager.default.removeItem(at: supportDirectory.appendingPathComponent(
            "UVR_MDXNET_9482.mlpackage", isDirectory: true))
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

    private static func stemCacheURL(videoId: String) -> URL {
        let safe = videoId.unicodeScalars.map {
            CharacterSet.alphanumerics.contains($0) ? Character($0) : "_"
        }
        return stemCacheDirectory.appendingPathComponent(String(safe) + ".stem")
    }

    private static func loadCachedStem(videoId: String) -> VocalStemBuffer? {
        let url = stemCacheURL(videoId: videoId)
        guard let data = try? Data(contentsOf: url), data.count >= 4 else { return nil }
        // Touch for LRU.
        try? FileManager.default.setAttributes(
            [.modificationDate: Date()], ofItemAtPath: url.path)
        let stem = VocalStemBuffer(sampleCount: data.count / 4)
        stem.loadInterleaved(data)
        return stem
    }

    private static func saveCachedStem(videoId: String, stem: VocalStemBuffer) {
        let url = stemCacheURL(videoId: videoId)
        try? stem.interleavedData().write(to: url)
        pruneStemCache()
    }

    private static func pruneStemCache() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(
            at: stemCacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey]) else { return }
        var entries: [(url: URL, size: Int, date: Date)] = files.compactMap { url in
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
/// iSTFT the predicted vocal spectrogram.
final class ChunkSeparator {
    private let model: MLModel
    private let fftSetup: FFTSetup
    private let window: [Float]

    init(model: MLModel) {
        self.model = model
        fftSetup = vDSP_create_fftsetup(vDSP_Length(log2(Double(SingEngine.nFFT))), FFTRadix(kFFTRadix2))!
        window = (0..<SingEngine.nFFT).map {
            0.5 - 0.5 * cos(2 * Float.pi * Float($0) / Float(SingEngine.nFFT))
        }
    }

    deinit { vDSP_destroy_fftsetup(fftSetup) }

    func separate(mix: SingEngine.StereoMix, start: Int) throws -> (left: [Float], right: [Float]) {
        let input = try MLMultiArray(
            shape: [1, 4, NSNumber(value: SingEngine.dimF), NSNumber(value: SingEngine.dimT)],
            dataType: .float16)
        let pointer = input.dataPointer.bindMemory(to: Float16.self, capacity: input.count)
        pack(channel: mix.left, start: start, plane: 0, into: pointer)
        pack(channel: mix.right, start: start, plane: 2, into: pointer)
        let provider = try MLDictionaryFeatureProvider(dictionary: ["input": input])
        let output = try model.prediction(from: provider)
        guard let stem = output.featureValue(for: "output")?.multiArrayValue else {
            throw SingError.inference
        }
        let outPointer = stem.dataPointer.bindMemory(to: Float16.self, capacity: stem.count)
        return (unpack(plane: 0, from: outPointer),
                unpack(plane: 2, from: outPointer))
    }

    /// Reflect-indexed sample access, matching
    /// centre-padded STFT at the song edges.
    private func sample(_ channel: [Float], at index: Int) -> Float {
        let n = channel.count
        guard n > 1 else { return channel.first ?? 0 }
        var i = index
        while i < 0 || i >= n {
            if i < 0 { i = -i }
            if i >= n { i = 2 * (n - 1) - i }
        }
        return channel[i]
    }

    private func pack(channel: [Float], start: Int, plane: Int,
                      into pointer: UnsafeMutablePointer<Float16>) {
        let n = SingEngine.nFFT
        var real = [Float](repeating: 0, count: n / 2)
        var imag = [Float](repeating: 0, count: n / 2)
        var frame = [Float](repeating: 0, count: n)
        for f in 0..<SingEngine.dimT {
            let centre = start + f * SingEngine.hop
            for i in 0..<n {
                frame[i] = sample(channel, at: centre - n / 2 + i) * window[i]
            }
            real.withUnsafeMutableBufferPointer { realBuf in
                imag.withUnsafeMutableBufferPointer { imagBuf in
                    var split = DSPSplitComplex(realp: realBuf.baseAddress!,
                                                imagp: imagBuf.baseAddress!)
                    frame.withUnsafeBufferPointer { frameBuf in
                        frameBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) {
                            vDSP_ctoz($0, 2, &split, 1, vDSP_Length(n / 2))
                        }
                    }
                    vDSP_fft_zrip(fftSetup, &split, 1,
                                  vDSP_Length(log2(Double(n))), FFTDirection(FFT_FORWARD))
                }
            }
            // vDSP's real forward transform is scaled by
            // 2 against the plain DFT the model expects.
            for bin in 0..<SingEngine.dimF {
                let re = real[bin] / 2
                let im = bin == 0 ? Float(0) : imag[bin] / 2
                pointer[((plane * SingEngine.dimF) + bin) * SingEngine.dimT + f] = Float16(re)
                pointer[(((plane + 1) * SingEngine.dimF) + bin) * SingEngine.dimT + f] = Float16(im)
            }
        }
    }

    private func unpack(plane: Int, from pointer: UnsafePointer<Float16>) -> [Float] {
        let n = SingEngine.nFFT
        let chunk = SingEngine.chunkSize
        var output = [Float](repeating: 0, count: chunk + n)
        var envelope = [Float](repeating: 0, count: chunk + n)
        var real = [Float](repeating: 0, count: n / 2)
        var imag = [Float](repeating: 0, count: n / 2)
        var frame = [Float](repeating: 0, count: n)
        for f in 0..<SingEngine.dimT {
            for bin in 0..<SingEngine.dimF {
                real[bin] = Float(pointer[((plane * SingEngine.dimF) + bin) * SingEngine.dimT + f]) * 2
                imag[bin] = bin == 0 ? 0
                    : Float(pointer[(((plane + 1) * SingEngine.dimF) + bin) * SingEngine.dimT + f]) * 2
            }
            real.withUnsafeMutableBufferPointer { realBuf in
                imag.withUnsafeMutableBufferPointer { imagBuf in
                    var split = DSPSplitComplex(realp: realBuf.baseAddress!,
                                                imagp: imagBuf.baseAddress!)
                    vDSP_fft_zrip(fftSetup, &split, 1,
                                  vDSP_Length(log2(Double(n))), FFTDirection(FFT_INVERSE))
                    frame.withUnsafeMutableBufferPointer { frameBuf in
                        frameBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) {
                            vDSP_ztoc(&split, 1, $0, 2, vDSP_Length(n / 2))
                        }
                    }
                }
            }
            // Forward/inverse pair through vDSP scales by
            // 2N; the extra factor 2 above undoes the
            // forward scaling, leaving 2N to divide out.
            let scale = 1 / Float(2 * n)
            let offset = f * SingEngine.hop
            for i in 0..<n {
                let w = window[i]
                output[offset + i] += frame[i] * scale * w
                envelope[offset + i] += w * w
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
