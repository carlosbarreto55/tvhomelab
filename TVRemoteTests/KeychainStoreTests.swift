import XCTest
@testable import TVRemote

final class KeychainStoreTests: XCTestCase {
    private var store: KeychainStore!

    override func setUp() {
        super.setUp()
        store = KeychainStore(service: "com.carloseduardo.TVRemote.tests.\(UUID().uuidString)")
    }

    override func tearDown() {
        try? store.delete()
        super.tearDown()
    }

    func testNothingSavedReadsNil() throws {
        XCTAssertNil(try store.read())
    }

    func testSaveThenRead() throws {
        try store.save("12345678")
        XCTAssertEqual(try store.read(), "12345678")
    }

    func testSaveReplacesTheToken() throws {
        try store.save("old")
        try store.save("new")
        XCTAssertEqual(try store.read(), "new")
    }

    func testDelete() throws {
        try store.save("12345678")
        try store.delete()
        XCTAssertNil(try store.read())
        XCTAssertNoThrow(try store.delete(), "deleting nothing is fine")
    }

    func testStoresAreSeparatedByService() throws {
        let other = KeychainStore(service: store.service + ".other")
        defer { try? other.delete() }
        try store.save("mine")
        XCTAssertNil(try other.read())
    }
}
