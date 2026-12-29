import XCTest
@testable import NotchCore

final class NowPlayingTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000)

    private func update(_ json: String) throws -> NowPlayingUpdate {
        try JSONDecoder().decode(NowPlayingUpdate.self, from: Data(json.utf8))
    }

    func testCharactersSplitAtEveryPositionSurvive() {
        let text = #"{"title":"שיר 音楽 é 🎵"}"#
        let bytes = Data((text + "\n").utf8)
        for split in 0...bytes.count {
            var buffer = JSONLineBuffer()
            let lines = buffer.append(bytes.prefix(split)) + buffer.append(bytes.dropFirst(split))
            XCTAssertEqual(lines.map { String(decoding: $0, as: UTF8.self) }, [text], "split at \(split)")
        }
    }

    func testSeveralLinesInOneChunk() {
        var buffer = JSONLineBuffer()
        XCTAssertEqual(buffer.append(Data("a\n\nb\nc".utf8)), [Data("a".utf8), Data("b".utf8)])
        XCTAssertEqual(buffer.append(Data("d\n".utf8)), [Data("cd".utf8)])
    }

    func testDiffKeepsWhatItLeavesOut() throws {
        var previous = PlaybackState(bundleIdentifier: "com.apple.Music")
        previous.title = "Song"
        previous.artist = "Artist"
        previous.duration = 200
        previous.isPlaying = true
        previous.currentTime = 10
        previous.lastUpdated = now.addingTimeInterval(-5)

        let state = try update(#"{"diff":true,"payload":{"playing":false}}"#).applied(to: previous, now: now)
        XCTAssertFalse(state.isPlaying)
        XCTAssertEqual(state.track, previous.track)
        XCTAssertEqual(state.duration, 200)
        XCTAssertEqual(state.currentTime, 15)
    }

    func testFullUpdateReplacesEverything() throws {
        var previous = PlaybackState(bundleIdentifier: "com.apple.Music")
        previous.artist = "Old"
        let state = try update(#"{"diff":false,"payload":{"title":"New","bundleIdentifier":"com.spotify.client"}}"#)
            .applied(to: previous, now: now)
        XCTAssertEqual(state.track, TrackIdentity(title: "New", artist: "", album: "", bundleIdentifier: "com.spotify.client"))
        XCTAssertEqual(state.lastUpdated, now)
    }

    func testTrackIdentityIgnoresArtworkAndPlayback() {
        var first = PlaybackState(bundleIdentifier: "x")
        first.title = "One"
        var second = first
        second.isPlaying = true
        second.volume = 1
        second.artwork = Data([1])
        XCTAssertEqual(first.track, second.track)
        second.title = "Two"
        XCTAssertNotEqual(first.track, second.track)
    }
}
