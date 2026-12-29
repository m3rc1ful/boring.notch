import XCTest
@testable import NotchCore

final class LyricsTests: XCTestCase {
    private func result(_ duration: Double?, plain: String? = nil, synced: String? = nil) -> LRCLibResult {
        LRCLibResult(duration: duration, plainLyrics: plain, syncedLyrics: synced)
    }

    func testTimestampFractions() {
        let lines = LRCParser.parse("[00:12]a\n[00:12.5]b\n[00:12.75]c\n[00:12.875]d\n[1:02.00] e")
        XCTAssertEqual(lines.map(\.time), [12, 12.5, 12.75, 12.875, 62])
        XCTAssertEqual(lines.map(\.text), ["a", "b", "c", "d", "e"])
    }

    func testRepeatedTimestampsAreSorted() {
        let lines = LRCParser.parse("[00:10.00][00:30.00]chorus\r\n[00:20.00]verse\r\n")
        XCTAssertEqual(lines.map(\.text), ["chorus", "verse", "chorus"])
        XCTAssertEqual(lines.map(\.time), [10, 20, 30])
    }

    func testMetadataAndEmptyLinesAreSkipped() {
        XCTAssertEqual(LRCParser.parse("[ar:Someone]\n[00:01.00]\nno time\n[00:02.00]שלום").map(\.text), ["שלום"])
    }

    func testSearchURLEscapesReservedCharacters() throws {
        let url = try XCTUnwrap(LRCLibResult.searchURL(title: "1+1=2?", artist: "Simon & Garfunkel"))
        XCTAssertEqual(
            url.absoluteString,
            "https://lrclib.net/api/search?track_name=1%2B1%3D2?&artist_name=Simon%20%26%20Garfunkel")
    }

    func testPrefersSyncedLyricsOfTheRightLength() {
        let best = LRCLibResult.bestLyrics(in: [
            result(400, plain: "live", synced: "[00:01.00]live"),
            result(201, plain: "plain"),
            result(202, plain: "synced", synced: "[00:01.00]synced"),
        ], songDuration: 200)
        XCTAssertEqual(best, Lyrics(plain: "synced", synced: [.init(time: 1, text: "synced")]))
    }

    func testRightLengthBeatsSynced() {
        let best = LRCLibResult.bestLyrics(in: [
            result(400, plain: "live", synced: "[00:01.00]live"), result(200, plain: "studio"),
        ], songDuration: 200)
        XCTAssertEqual(best?.plain, "studio")
    }

    func testUnknownLengthKeepsSearchOrder() {
        let best = LRCLibResult.bestLyrics(in: [
            result(1, plain: "first"), result(2, synced: "[00:01.00]second"), result(3, synced: "[00:01.00]third"),
        ], songDuration: 0)
        XCTAssertEqual(best?.synced.map(\.text), ["second"])
    }

    func testResultsWithoutLyricsAreSkipped() {
        XCTAssertEqual(LRCLibResult.bestLyrics(in: [result(200), result(500, plain: "x")], songDuration: 200)?.plain, "x")
        XCTAssertNil(LRCLibResult.bestLyrics(in: [result(200, plain: " ")], songDuration: 200))
    }

    func testDecodesServiceResponse() throws {
        let json = #"[{"id":1,"trackName":"x","duration":233.0,"instrumental":true,"plainLyrics":null,"syncedLyrics":null}]"#
        let results = try JSONDecoder().decode([LRCLibResult].self, from: Data(json.utf8))
        XCTAssertEqual(results.first?.duration, 233)
        XCTAssertNil(results.first?.lyrics)
    }
}
