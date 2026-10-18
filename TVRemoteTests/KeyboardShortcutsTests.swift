import XCTest
@testable import TVRemote

final class KeyboardShortcutsTests: XCTestCase {
    private func key(_ code: UInt16, _ characters: String? = nil) -> RemoteKey? {
        KeyboardShortcuts.key(keyCode: code, characters: characters)
    }

    func testArrows() {
        XCTAssertEqual(key(126), .up)
        XCTAssertEqual(key(125), .down)
        XCTAssertEqual(key(123), .left)
        XCTAssertEqual(key(124), .right)
    }

    func testOKAndBack() {
        XCTAssertEqual(key(36, "\r"), .enter)
        XCTAssertEqual(key(76, "\u{3}"), .enter)
        XCTAssertEqual(key(53, "\u{1b}"), .back)
        XCTAssertEqual(key(51, "\u{7f}"), .back)
    }

    func testLetters() {
        XCTAssertEqual(key(4, "h"), .home)
        XCTAssertEqual(key(4, "H"), .home)
        XCTAssertEqual(key(46, "m"), .mute)
        XCTAssertEqual(key(24, "="), .volumeUp)
        XCTAssertEqual(key(24, "+"), .volumeUp)
        XCTAssertEqual(key(27, "-"), .volumeDown)
    }

    func testChannels() {
        XCTAssertEqual(key(116), .channelUp)
        XCTAssertEqual(key(121), .channelDown)
    }

    func testOtherKeysPassThrough() {
        XCTAssertNil(key(0, "a"))
        XCTAssertNil(key(49, " "))
        XCTAssertNil(key(35, "p"), "no shortcut turns the TV off by accident")
    }
}
