import AppCommon
import XCTest

final class ReleaseFeedTests: XCTestCase {
    private let feed = ReleaseFeed(assetName: "Sample.zip", appBundleName: "Sample App.app")

    private func release(
        _ tag: String, asset: String = "Sample.zip", state: String = "uploaded", draft: Bool = false, prerelease: Bool = false
    ) -> [String: Any] {
        [
            "tag_name": tag, "name": "版 \(tag)", "body": "- 直したこと", "draft": draft, "prerelease": prerelease,
            "published_at": "2026-12-15T05:00:00Z", "html_url": "https://github.com/example/sample/releases/tag/\(tag)",
            "assets": [["name": asset, "size": 1234, "state": state, "url": "https://api.github.com/repos/example/sample/releases/assets/1"]],
        ]
    }

    private func data(_ releases: [[String: Any]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: releases)
    }

    func testBuildOrdering() throws {
        let older = try XCTUnwrap(AppBuild("20261214.063012"))
        let newer = try XCTUnwrap(AppBuild("20261215.000001"))
        XCTAssertLessThan(older, newer)
        XCTAssertEqual(AppBuild("1.0"), AppBuild("1"))
        XCTAssertLessThan(try XCTUnwrap(AppBuild("5")), older)
        XCTAssertNil(AppBuild(""))
        XCTAssertNil(AppBuild("1.2.3.4"))
        XCTAssertNil(AppBuild("abc"))
        XCTAssertNotNil(older.date)
        XCTAssertNil(AppBuild("5")?.date)
    }

    func testPicksNewestUsableRelease() throws {
        let response = try data([
            release("mac-20261214.000000"),
            release("mac-20261216.000000", draft: true),
            release("mac-20261217.000000", prerelease: true),
            release("mac-20261218.000000", asset: "Other.zip"),
            release("mac-20261219.000000", state: "starter"),
            release("v20261220.000000"),
            release("mac-20261215.120000"),
        ])
        let newest = try XCTUnwrap(try feed.newestRelease(inGitHubResponse: response))
        XCTAssertEqual(newest.tag, "mac-20261215.120000")
        XCTAssertEqual(newest.assetSize, 1234)
        XCTAssertEqual(newest.notes, "- 直したこと")
    }

    func testUpdateOnlyWhenNewer() throws {
        let response = try data([release("mac-20261215.120000")])
        XCTAssertNotNil(try feed.update(inGitHubResponse: response, current: AppBuild("20261215.000000")))
        XCTAssertNil(try feed.update(inGitHubResponse: response, current: AppBuild("20261215.120000")))
        XCTAssertNil(try feed.update(inGitHubResponse: response, current: AppBuild("20261216.000000")))
        XCTAssertNotNil(try feed.update(inGitHubResponse: response, current: nil))
    }

    func testRejectsBrokenResponse() {
        XCTAssertThrowsError(try feed.newestRelease(inGitHubResponse: Data("{\"message\":\"Not Found\"}".utf8)))
    }

    func testArchiveEntries() {
        XCTAssertTrue(feed.isAcceptableArchiveEntry("Sample App.app/"))
        XCTAssertTrue(feed.isAcceptableArchiveEntry("Sample App.app/Contents/MacOS/Sample"))
        XCTAssertFalse(feed.isAcceptableArchiveEntry("Other.app/Contents/Info.plist"))
        XCTAssertFalse(feed.isAcceptableArchiveEntry("/Sample App.app/Contents"))
        XCTAssertFalse(feed.isAcceptableArchiveEntry("Sample App.app/../../evil"))
        XCTAssertFalse(feed.isAcceptableArchiveEntry("__MACOSX/Sample App.app/._Info.plist"))
        XCTAssertFalse(feed.isAcceptableArchiveEntry(""))
    }

    func testRepositoryNames() {
        XCTAssertTrue(ReleaseFeed.isValidRepository("example/sample-app"))
        XCTAssertFalse(ReleaseFeed.isValidRepository("example"))
        XCTAssertFalse(ReleaseFeed.isValidRepository("example/../x"))
        XCTAssertFalse(ReleaseFeed.isValidRepository("a/b/c"))
        XCTAssertEqual(
            ReleaseFeed.releasesURL(repository: "example/sample")?.absoluteString,
            "https://api.github.com/repos/example/sample/releases?per_page=30"
        )
    }
}
