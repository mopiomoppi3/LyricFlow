import Foundation
import AVFoundation
import MediaPlayer
import UIKit

@MainActor
final class PlayerController: ObservableObject {
    @Published var currentTrack: Track?
    @Published var isPlaying: Bool = false
    @Published var isLoading: Bool = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var errorMessage: String?
    @Published var isFullPlayerPresented: Bool = false

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var statusObservation: NSKeyValueObservation?
    private var artworkImage: UIImage?

    init() {
        setupAudioSession()
        setupRemoteCommands()
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            guard let self = self else { return }
            Task { @MainActor in
                self.currentTime = time.seconds.isFinite ? time.seconds : 0
                if let itemDuration = self.player.currentItem?.duration.seconds, itemDuration.isFinite {
                    self.duration = itemDuration
                }
                self.isPlaying = self.player.timeControlStatus == .playing
                self.updateNowPlayingElapsed()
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
            errorMessage = "Audio session setup failed: \(error.localizedDescription)"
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
    }

    func select(_ track: Track, library: LibraryStore) {
        library.recordPlay(track)
        isFullPlayerPresented = true
        Task { await start(track: track) }
    }

    func start(track: Track) async {
        if currentTrack?.videoId == track.videoId, player.currentItem != nil {
            return
        }
        currentTrack = track
        errorMessage = nil
        isLoading = true
        currentTime = 0
        duration = Double(track.durationSeconds)
        artworkImage = nil
        do {
            let url = try await InnertubeClient.shared.streamURL(videoId: track.videoId)
            let item = AVPlayerItem(url: url)
            statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                if item.status == .failed {
                    let reason = item.error?.localizedDescription ?? "Unknown playback error"
                    Task { @MainActor in
                        self?.errorMessage = "Playback failed: \(reason)"
                        self?.isLoading = false
                    }
                }
            }
            player.replaceCurrentItem(with: item)
            player.play()
            isPlaying = true
            isLoading = false
            updateNowPlayingInfo()
            Task { await loadArtwork(for: track) }
        } catch {
            isLoading = false
            isPlaying = false
            errorMessage = "Could not get a playable stream. \(error.localizedDescription)"
        }
    }

    private func loadArtwork(for track: Track) async {
        guard let url = track.thumbnailURL else { return }
        if let (data, _) = try? await URLSession.shared.data(from: url),
           let image = UIImage(data: data) {
            if currentTrack?.videoId == track.videoId {
                artworkImage = image
                updateNowPlayingInfo()
            }
        }
    }

    func play() {
        player.play()
        isPlaying = true
        updateNowPlayingElapsed()
    }

    func pause() {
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
        currentTime = seconds
        updateNowPlayingElapsed()
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else { return }
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = track.title
        info[MPMediaItemPropertyArtist] = track.artist
        if !track.album.isEmpty { info[MPMediaItemPropertyAlbumTitle] = track.album }
        info[MPMediaItemPropertyPlaybackDuration] = duration
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if let image = artworkImage {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func updateNowPlayingElapsed() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
