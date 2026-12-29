//
//  NowPlayingUpdate.swift
//  boringNotch
//

import Foundation

struct NowPlayingUpdate: Codable {
    let payload: NowPlayingPayload
    let diff: Bool?
}

struct NowPlayingPayload: Codable {
    let title: String?
    let artist: String?
    let album: String?
    let duration: Double?
    let elapsedTime: Double?
    let shuffleMode: Int?
    let repeatMode: Int?
    let artworkData: String?
    let timestamp: String?
    let playbackRate: Double?
    let playing: Bool?
    let parentApplicationBundleIdentifier: String?
    let bundleIdentifier: String?
    let volume: Double?
}

extension NowPlayingUpdate {
    /// The playback state after this update. A diff keeps the previous value of anything it leaves out.
    func applied(to previous: PlaybackState, now: Date = Date()) -> PlaybackState {
        let diff = self.diff ?? false

        var newPlaybackState = PlaybackState(bundleIdentifier: previous.bundleIdentifier)
        
        newPlaybackState.title = payload.title ?? (diff ? previous.title : "")
        newPlaybackState.artist = payload.artist ?? (diff ? previous.artist : "")
        newPlaybackState.album = payload.album ?? (diff ? previous.album : "")
        newPlaybackState.duration = payload.duration ?? (diff ? previous.duration : 0)
        
        if let elapsedTime = payload.elapsedTime {
            newPlaybackState.currentTime = elapsedTime
        } else if diff {
            if payload.playing == false {
                let timeSinceLastUpdate = now.timeIntervalSince(previous.lastUpdated)
                newPlaybackState.currentTime = previous.currentTime + (previous.playbackRate * timeSinceLastUpdate)
            } else {
                newPlaybackState.currentTime = previous.currentTime
            }
        } else {
            newPlaybackState.currentTime = 0
        }

        
        if let shuffleMode = payload.shuffleMode {
            newPlaybackState.isShuffled = shuffleMode != 1
        } else if !diff {
            newPlaybackState.isShuffled = false
        } else {
            newPlaybackState.isShuffled = previous.isShuffled
        }
        if let repeatModeValue = payload.repeatMode {
            newPlaybackState.repeatMode = RepeatMode(rawValue: repeatModeValue) ?? .off
        } else if !diff {
            newPlaybackState.repeatMode = .off
        } else {
            newPlaybackState.repeatMode = previous.repeatMode
        }

        if let artworkDataString = payload.artworkData {
            newPlaybackState.artwork = Data(
                base64Encoded: artworkDataString.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        } else if !diff {
            newPlaybackState.artwork = nil
        }

        if let dateString = payload.timestamp,
           let date = ISO8601DateFormatter().date(from: dateString) {
            newPlaybackState.lastUpdated = date
        } else if !diff {
            newPlaybackState.lastUpdated = now
        } else {
            newPlaybackState.lastUpdated = previous.lastUpdated
        }

        newPlaybackState.playbackRate = payload.playbackRate ?? (diff ? previous.playbackRate : 1.0)
        newPlaybackState.isPlaying = payload.playing ?? (diff ? previous.isPlaying : false)
        newPlaybackState.bundleIdentifier = (
            payload.parentApplicationBundleIdentifier ??
            payload.bundleIdentifier ??
            (diff ? previous.bundleIdentifier : "")
        )
        
        newPlaybackState.volume = payload.volume ?? (diff ? previous.volume : 0.5)

        return newPlaybackState
    }
}
