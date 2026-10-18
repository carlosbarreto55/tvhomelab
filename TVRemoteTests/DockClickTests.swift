import XCTest
@testable import TVRemote

final class DockClickTests: XCTestCase {
    func testHiddenWindowShows() {
        XCTAssertEqual(DockClick.action(windowOnScreen: false, secondsSinceActivation: 30), .show)
    }

    func testWindowInFrontHides() {
        XCTAssertEqual(DockClick.action(windowOnScreen: true, secondsSinceActivation: 30), .hide)
    }

    func testClickThatActivatedTheAppShows() {
        XCTAssertEqual(DockClick.action(windowOnScreen: true, secondsSinceActivation: 0.1), .show)
    }

    func testNeverActivatedShows() {
        XCTAssertEqual(DockClick.action(windowOnScreen: true, secondsSinceActivation: nil), .hide)
        XCTAssertEqual(DockClick.action(windowOnScreen: false, secondsSinceActivation: nil), .show)
    }
}
