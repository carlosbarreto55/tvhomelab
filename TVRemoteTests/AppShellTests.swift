import XCTest
@testable import TVRemote

final class AppShellTests: XCTestCase {
    func testAppKeepsRunningWhenTheWindowCloses() {
        let delegate = MainActor.assumeIsolated { AppDelegate() }
        let keepsRunning = MainActor.assumeIsolated {
            !delegate.applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared)
        }
        XCTAssertTrue(keepsRunning)
    }
}
