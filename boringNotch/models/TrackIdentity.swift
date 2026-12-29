//
//  TrackIdentity.swift
//  boringNotch
//

import Foundation

/// What makes one track different from another, regardless of its artwork.
struct TrackIdentity: Equatable {
    var title: String
    var artist: String
    var album: String
    var bundleIdentifier: String?
}

extension PlaybackState {
    var track: TrackIdentity {
        TrackIdentity(title: title, artist: artist, album: album, bundleIdentifier: bundleIdentifier)
    }
}
