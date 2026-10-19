import XCTest
@testable import TVRemote

final class RemoteModelKeysTests: RemoteModelTestCase {
    func testKeyOpensTheChannelAndSends() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.send(.volumeUp)
        XCTAssertEqual(connection.opens.count, 1)
        XCTAssertEqual(connection.sent, [.volumeUp])
    }

    func testKeysWaitForTheTV() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .success(.tvStandby)
        await model.refreshPower()
        XCTAssertFalse(model.canSendKeys)
        await model.send(.mute)
        XCTAssertTrue(connection.sent.isEmpty)
        XCTAssertTrue(connection.opens.isEmpty)
    }

    func testFailedSendRetriesOnAFreshChannel() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.connect()
        connection.failingSends = 1
        await model.send(.volumeUp)
        XCTAssertEqual(connection.sent, [.volumeUp])
        XCTAssertEqual(connection.opens.count, 2)
        XCTAssertEqual(connection.closes, 1)
    }

    func testNoKeysAfterARefusal() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openResults = [.failure(RemoteConnectionError.unauthorized)]
        await model.send(.home)
        await model.send(.home)
        XCTAssertEqual(connection.opens.count, 1)
        XCTAssertFalse(model.canSendKeys)
    }

    // MARK: Power

    func testTurningOff() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.send(.power)
        XCTAssertEqual(connection.sent, [.power])
        XCTAssertEqual(model.status, .standby)
        XCTAssertEqual(connection.closes, 1)

        await model.refreshPower()
        XCTAssertEqual(model.status, .standby, "\"on\" reports are ignored while the TV shuts down")
    }

    func testOnAgainAfterTheGrace() async throws {
        var timing = RemoteModel.Timing.fast
        timing.powerOffGrace = 0
        let model = try makeModel(saved: .paired, timing: timing)
        await model.refreshPower()
        await model.turnOff()
        await model.refreshPower()
        XCTAssertEqual(model.power, .on)
    }

    func testTurningOn() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        XCTAssertTrue(model.canTogglePower)

        await model.send(.power)
        XCTAssertEqual(waker.wakes.count, 1)
        XCTAssertEqual(waker.wakes.first?.mac, MACAddress("02:00:00:AA:BB:CC"))
        XCTAssertEqual(waker.wakes.first?.host, "192.168.1.6")
        XCTAssertEqual(model.status, .waking)

        await model.refreshPower()
        XCTAssertEqual(model.status, .waking, "still waiting")

        info.current = .success(.tvOn)
        await model.refreshPower()
        XCTAssertFalse(model.isWaking)
        XCTAssertEqual(model.power, .on)
    }

    /// Right after it is turned off the TV reports standby and ignores the
    /// magic packet, so it is sent again on every check until the TV is on.
    func testWakeIsResentUntilTheTVIsOn() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .success(.tvStandby)
        await model.refreshPower()

        model.turnOn()
        await model.refreshPower()
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        XCTAssertEqual(waker.wakes.count, 3)
        XCTAssertEqual(model.status, .waking)

        info.current = .success(.tvOn)
        await model.refreshPower()
        await model.refreshPower()
        XCTAssertEqual(waker.wakes.count, 3, "no more once the TV is on")
        XCTAssertEqual(model.power, .on)
    }

    func testTVDoesNotWake() async throws {
        var timing = RemoteModel.Timing.fast
        timing.wakeTimeout = 0
        let model = try makeModel(saved: .paired, timing: timing)
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        model.turnOn()
        XCTAssertEqual(model.status, .waking)
        await model.refreshPower()
        XCTAssertEqual(model.status, .off)
    }

    func testCannotTurnOnWithoutAMAC() async throws {
        var noMAC = TVSettings.paired
        noMAC.mac = nil
        let model = try makeModel(saved: noMAC)
        var tvWithoutMAC = DeviceInfo.tvStandby
        tvWithoutMAC.mac = nil
        info.current = .success(tvWithoutMAC)
        await model.refreshPower()
        XCTAssertFalse(model.canTogglePower)
        model.turnOn()
        XCTAssertTrue(waker.wakes.isEmpty)
        XCTAssertFalse(model.isWaking)
    }

    func testWakeFailure() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .success(.tvStandby)
        await model.refreshPower()
        waker.error = WakeOnLAN.SendError(code: 65)
        model.turnOn()
        XCTAssertFalse(model.isWaking)
    }
}
