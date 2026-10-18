import XCTest
@testable import TVRemote

final class TVSettingsStoreTests: XCTestCase {
    private var suiteName: String!
    private var store: TVSettingsStore!

    private let tv = TVSettings(host: "192.168.1.6", mac: "02:00:00:AA:BB:CC", name: "TV Cadu",
                                model: "UN50BU8000GXZD", token: "12345678")

    override func setUp() {
        super.setUp()
        suiteName = "com.carloseduardo.TVRemote.tests.\(UUID().uuidString)"
        store = TVSettingsStore(defaults: UserDefaults(suiteName: suiteName)!,
                                keychain: KeychainStore(service: suiteName))
    }

    override func tearDown() {
        try? store.forget()
        UserDefaults().removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testNothingSaved() {
        XCTAssertNil(store.load())
    }

    func testSaveThenLoad() throws {
        try store.save(tv)
        XCTAssertEqual(store.load(), tv)
    }

    func testTokenStaysOutOfPreferences() throws {
        try store.save(tv)
        let saved = store.defaults.dictionaryRepresentation().values.compactMap { $0 as? String }
        XCTAssertFalse(saved.contains("12345678"))
        XCTAssertEqual(try store.keychain.read(), "12345678")
    }

    func testSavingWithoutTokenRemovesIt() throws {
        try store.save(tv)
        var noToken = tv
        noToken.token = nil
        try store.save(noToken)
        XCTAssertNil(store.load()?.token)
    }

    func testSaveIdentityKeepsTheToken() throws {
        try store.save(tv)
        var renamed = tv
        renamed.name = "Sala"
        renamed.token = nil
        store.saveIdentity(renamed)
        XCTAssertEqual(store.load()?.name, "Sala")
        XCTAssertEqual(store.load()?.token, "12345678")
    }

    func testSaveToken() throws {
        try store.save(tv)
        try store.saveToken("87654321")
        XCTAssertEqual(store.load()?.token, "87654321")
    }

    func testForget() throws {
        try store.save(tv)
        try store.forget()
        XCTAssertNil(store.load())
        XCTAssertNil(try store.keychain.read())
    }

    func testKeepsOnTop() {
        XCTAssertFalse(store.keepsOnTop)
        store.keepsOnTop = true
        XCTAssertTrue(store.keepsOnTop)
    }
}
