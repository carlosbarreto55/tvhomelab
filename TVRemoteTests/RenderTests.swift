import SwiftUI
import XCTest
@testable import TVRemote

/// Renders the window's screens to PNG files when `RENDER_DIR` is set (to
/// check layouts without opening the app); otherwise only checks they render.
/// AppKit controls (menus, text fields, buttons with system styles) can
/// appear as placeholders in these renders.
final class RenderTests: RemoteModelTestCase {
    private func render(_ name: String, _ model: RemoteModel, scheme: ColorScheme = .dark) throws {
        let view = RemoteView(model: model)
            .padding(.top, 0)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, scheme)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.nsImage, "\(name) did not render")
        XCTAssertGreaterThan(image.size.width, 0)
        guard let directory = ProcessInfo.processInfo.environment["RENDER_DIR"] else { return }
        let tiff = try XCTUnwrap(image.tiffRepresentation)
        let png = try XCTUnwrap(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
        try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(name).png"))
    }

    func testSetup() throws {
        try render("setup", try makeModel())
    }

    func testSetupError() async throws {
        let model = try makeModel()
        info.current = .failure(URLError(.timedOut))
        await model.pair(host: "192.168.1.250")
        try render("setup-error", model)
    }

    func testSettings() throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        try render("settings", model)
    }

    func testRemoteConnected() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.connect()
        try render("remote-connected", model)
        try render("remote-connected-light", model, scheme: .light)
    }

    func testRemoteOff() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        try render("remote-off", model)
    }

    func testRemoteDenied() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openResults = [.failure(RemoteConnectionError.unauthorized)]
        await model.connect()
        try render("remote-denied", model)
    }
}
