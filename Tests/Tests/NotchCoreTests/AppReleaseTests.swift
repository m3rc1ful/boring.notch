import XCTest
@testable import NotchCore

final class AppReleaseTests: XCTestCase {
    private func release(tag: String, assets: String = "[]") throws -> AppRelease {
        try JSONDecoder().decode(
            AppRelease.self,
            from: Data(#"{"tag_name":"\#(tag)","body":null,"assets":\#(assets)}"#.utf8)
        )
    }

    func testComparesVersionsAsNumbers() throws {
        XCTAssertTrue(try release(tag: "v1.10.0").isNewer(than: "1.9.9"))
        XCTAssertTrue(try release(tag: "v1.1").isNewer(than: "1.0.5"))
        XCTAssertFalse(try release(tag: "v1.0.0").isNewer(than: "1.0"))
        XCTAssertFalse(try release(tag: "v1.0.0").isNewer(than: "1.0.0"))
        XCTAssertFalse(try release(tag: "v1.0.0").isNewer(than: "2.0.0"))
    }

    func testUnreadableVersionsAreNeverNewer() throws {
        XCTAssertFalse(try release(tag: "nightly").isNewer(than: "1.0.0"))
        XCTAssertFalse(try release(tag: "v2.0-beta").isNewer(than: "1.0.0"))
        XCTAssertFalse(try release(tag: "v2.0.0").isNewer(than: ""))
    }

    func testFindsTheDigestOfTheDiskImage() throws {
        let assets = #"[{"name":"other.zip","digest":"sha256:aa"},{"name":"m3rc1ful-notch.dmg","digest":"sha256:bb"}]"#
        XCTAssertEqual(try release(tag: "v1.0.0", assets: assets).diskImageSHA256, "bb")
        XCTAssertNil(try release(tag: "v1.0.0").diskImageSHA256)
        XCTAssertNil(try release(tag: "v1.0.0", assets: #"[{"name":"m3rc1ful-notch.dmg","digest":null}]"#).diskImageSHA256)
    }
}
