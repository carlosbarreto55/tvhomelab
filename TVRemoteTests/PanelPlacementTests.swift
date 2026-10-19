import XCTest
@testable import TVRemote

final class PanelPlacementTests: XCTestCase {
    private let screen = NSRect(x: 0, y: 0, width: 1470, height: 923)
    private let panel = NSSize(width: 300, height: 560)

    func testTopLeftTouchesTheIconsBottomRight() {
        let icon = NSRect(x: 700, y: 923, width: 30, height: 24)
        let origin = MenuBarPanel.panelOrigin(panelSize: panel, iconFrame: icon, screenFrame: screen)
        XCTAssertEqual(origin.x, 730)
        XCTAssertEqual(origin.y + panel.height, 923, "top edge at the bottom of the icon")
    }

    func testStaysOnScreenNearTheRightEdge() {
        let icon = NSRect(x: 1300, y: 923, width: 30, height: 24)
        let origin = MenuBarPanel.panelOrigin(panelSize: panel, iconFrame: icon, screenFrame: screen)
        XCTAssertEqual(origin.x + panel.width, screen.maxX)
    }
}
