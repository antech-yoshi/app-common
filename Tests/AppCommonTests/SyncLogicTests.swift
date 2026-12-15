import AppCommon
import XCTest

final class SyncLogicTests: XCTestCase {
    private let a = Data(#"{"a":1}"#.utf8)
    private let b = Data(#"{"a":2}"#.utf8)
    private let c = Data(#"{"a":3}"#.utf8)
    private let earlier = Date(timeIntervalSince1970: 1_000)
    private let later = Date(timeIntervalSince1970: 2_000)

    private func decide(local: Data, remote: Data?, base: Data?, remoteAt: Date? = nil, localAt: Date? = nil, pristine: Bool = false)
        -> SyncPlanner.Action
    {
        SyncPlanner.decide(local: local, remote: remote, base: base, remoteSavedAt: remoteAt, localChangedAt: localAt, localIsPristine: pristine)
    }

    func testNothingInICloudUploads() {
        XCTAssertEqual(decide(local: a, remote: nil, base: nil), .upload)
        XCTAssertEqual(decide(local: a, remote: nil, base: a), .upload)
    }

    /// 新しい Mac で iCloud のファイルが届く前に起動しても、初めのままの設定は書かない（ほかの Mac の設定を上書きしない）
    func testNothingInICloudAndPristineWaits() {
        XCTAssertEqual(decide(local: a, remote: nil, base: nil, pristine: true), .wait)
        XCTAssertEqual(decide(local: a, remote: nil, base: a, pristine: true), .wait)
        // 届いたら、聞かずに入れる
        XCTAssertEqual(decide(local: a, remote: b, base: nil, pristine: true), .download)
    }

    func testSameIsNothing() {
        XCTAssertEqual(decide(local: a, remote: a, base: nil), .none)
        XCTAssertEqual(decide(local: a, remote: a, base: b), .none)
    }

    func testFirstTime() {
        XCTAssertEqual(decide(local: a, remote: b, base: nil), .askFirstTime)
        XCTAssertEqual(decide(local: a, remote: b, base: nil, pristine: true), .download)
    }

    func testOneSideChanged() {
        XCTAssertEqual(decide(local: a, remote: b, base: a), .download)
        XCTAssertEqual(decide(local: b, remote: a, base: a, localAt: later), .upload)
    }

    func testBothChangedLaterWins() {
        XCTAssertEqual(decide(local: b, remote: c, base: a, remoteAt: later, localAt: earlier), .download)
        XCTAssertEqual(decide(local: b, remote: c, base: a, remoteAt: earlier, localAt: later), .upload)
        // この Mac で変えた時刻が分からなければ、iCloud の設定を使う
        XCTAssertEqual(decide(local: b, remote: c, base: a, remoteAt: earlier, localAt: nil), .download)
    }

    func testDocumentRoundTrip() throws {
        let settings = try SyncDocument.canonical(Data(#"{"z":[1,2],"a":{"y":true,"b":0.3},"s":"日本語/パス"}"#.utf8))
        XCTAssertEqual(String(decoding: settings, as: UTF8.self), #"{"a":{"b":0.3,"y":true},"s":"日本語/パス","z":[1,2]}"#)
        let document = SyncDocument(app: "Sample", savedAt: later, savedBy: "Mac mini", settings: settings)
        let decoded = try SyncDocument.decode(try document.encoded())
        XCTAssertEqual(decoded, document)
        // 書いたファイルから読んだ設定は、同じ形に並ぶ（比べたときに、同じものは同じと分かる）
        XCTAssertEqual(try SyncDocument.canonical(decoded.settings), settings)

        let newer = SyncDocument(app: "Sample", savedAt: later, savedBy: "", settings: settings, settingsVersion: 3)
        let newerData = try newer.encoded()
        XCTAssertTrue(String(decoding: newerData, as: UTF8.self).contains(#""settingsVersion" : 3"#))
        XCTAssertEqual(try SyncDocument.decode(newerData).settingsVersion, 3)
    }

    func testDocumentErrors() throws {
        XCTAssertThrowsError(try SyncDocument.decode(Data("not json".utf8))) { error in
            XCTAssertEqual(error as? SyncDocument.ReadError, .unreadable)
        }
        XCTAssertThrowsError(try SyncDocument.decode(Data(#"{"app":"Sample","format":2,"settings":{}}"#.utf8))) { error in
            XCTAssertEqual(error as? SyncDocument.ReadError, .newerFormat(2))
        }
        XCTAssertThrowsError(try SyncDocument.decode(Data(#"{"app":"Sample","format":1,"settings":[1]}"#.utf8))) { error in
            XCTAssertEqual(error as? SyncDocument.ReadError, .unreadable)
        }
        let old = try SyncDocument.decode(Data(#"{"app":"Sample","format":1,"settings":{"a":1}}"#.utf8))
        XCTAssertEqual(old.savedAt, .distantPast)
        XCTAssertEqual(old.savedBy, "")
        // 設定の形の版が書かれていなければ 1
        XCTAssertEqual(old.settingsVersion, 1)
        XCTAssertThrowsError(try SyncDocument.canonical(Data("[1,2]".utf8)))
    }
}
