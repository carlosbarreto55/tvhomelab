import XCTest
@testable import TVRemote

final class AppShellTests: XCTestCase {
    func testLivesInTheMenuBarOnly() {
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool, true)
    }
}
