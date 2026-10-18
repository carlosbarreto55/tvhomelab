import XCTest
@testable import TVRemote

final class DockMenuTests: RemoteModelTestCase {
    func testNothingPaired() throws {
        let model = try makeModel()
        XCTAssertEqual(DockMenu.entries(for: model), [.action("Configurar TV…", .setup)])
    }

    func testTVOn() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.connect()
        XCTAssertEqual(DockMenu.entries(for: model), [
            .info("TV Cadu — Conectada"),
            .separator,
            .action("Desligar TV", .turnOff),
            .action("Volume +", .key(.volumeUp)),
            .action("Volume −", .key(.volumeDown)),
            .action("Mudo", .key(.mute)),
        ])
    }

    func testTVOff() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        XCTAssertEqual(DockMenu.entries(for: model), [
            .info("TV Cadu — Desligada"),
            .separator,
            .action("Ligar TV", .turnOn),
        ])
    }

    func testTVOnButRefused() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openResults = [.failure(RemoteConnectionError.unauthorized)]
        await model.connect()
        XCTAssertEqual(DockMenu.entries(for: model), [.info("TV Cadu — A TV não permitiu o acesso")])
    }

    func testMenuItemsRunTheirAction() throws {
        var performed: [DockMenu.Action] = []
        let menu = DockMenu.make([.info("TV"), .separator, .action("Mudo", .key(.mute))]) { performed.append($0) }
        XCTAssertEqual(menu.items.count, 3)
        XCTAssertFalse(menu.items[0].isEnabled)
        let mute = menu.items[2]
        XCTAssertTrue(mute.isEnabled)
        _ = (mute.target as AnyObject).perform(mute.action)
        XCTAssertEqual(performed, [.key(.mute)])
    }

    func testVolumeFromTheDockWithTheWindowHidden() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        XCTAssertFalse(model.isWindowVisible)
        await model.send(.volumeUp)
        XCTAssertEqual(connection.sent, [.volumeUp])
    }
}
