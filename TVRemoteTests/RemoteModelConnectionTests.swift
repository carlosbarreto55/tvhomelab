import XCTest
@testable import TVRemote

final class RemoteModelConnectionTests: RemoteModelTestCase {
    // MARK: Power state

    func testTVOn() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        XCTAssertEqual(model.power, .on)
    }

    func testTVInStandby() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .success(.tvStandby)
        await model.refreshPower()
        XCTAssertEqual(model.status, .standby)
    }

    func testNoAnswerBeforeTheFirstCheckMeansOff() async throws {
        let model = try makeModel(saved: .paired)
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        XCTAssertEqual(model.status, .off)
    }

    func testOneSlowAnswerKeepsTheTVOn() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        info.next = [.failure(URLError(.timedOut))]
        await model.refreshPower()
        XCTAssertEqual(model.power, .on)
        await model.refreshPower()
        XCTAssertEqual(model.power, .on)
    }

    func testTwoMissesInARowMeanOff() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        info.current = .failure(URLError(.timedOut))
        await model.refreshPower()
        await model.refreshPower()
        XCTAssertEqual(model.power, .off)
    }

    func testIdentityFollowsTheTV() async throws {
        let model = try makeModel(saved: .paired)
        var renamed = DeviceInfo.tvOn
        renamed.name = "Sala"
        info.current = .success(renamed)
        await model.refreshPower()
        XCTAssertEqual(model.settings?.name, "Sala")
        XCTAssertEqual(store.load()?.name, "Sala")
        XCTAssertEqual(store.load()?.token, "12345678")
    }

    // MARK: Connection lifecycle

    func testConnectsWhileTheWindowIsShownAndTheTVIsOn() async throws {
        let model = try makeModel(saved: .paired)
        model.windowVisibilityChanged(true)
        await model.refreshPower()
        await settle()
        XCTAssertEqual(connection.opens.count, 1)
        XCTAssertEqual(connection.opens.first?.token, "12345678")
        XCTAssertEqual(model.status, .connected)
    }

    func testDoesNotConnectWhileHidden() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await settle()
        XCTAssertTrue(connection.opens.isEmpty)
    }

    func testDoesNotConnectOnTheSetupForm() async throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        model.windowVisibilityChanged(true)
        await model.refreshPower()
        await settle()
        XCTAssertTrue(connection.opens.isEmpty)
    }

    func testConcurrentConnectsShareOneAttempt() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openDelay = .milliseconds(50)
        async let first = model.connect()
        async let second = model.connect()
        let results = await [first, second]
        XCTAssertEqual(results, [true, true])
        XCTAssertEqual(connection.opens.count, 1)
    }

    func testAwaitingApprovalHintWithASavedToken() async throws {
        var timing = RemoteModel.Timing.fast
        timing.approvalHint = .milliseconds(10)
        let model = try makeModel(saved: .paired, timing: timing)
        await model.refreshPower()
        connection.openDelay = .milliseconds(200)
        let connecting = Task { await model.connect() }
        await settle()
        XCTAssertEqual(model.status, .awaitingApproval)
        _ = await connecting.value
        XCTAssertEqual(model.status, .connected)
    }

    func testRefusalIsStickyUntilRetry() async throws {
        let model = try makeModel(saved: .paired)
        model.windowVisibilityChanged(true)
        connection.openResults = [.failure(RemoteConnectionError.unauthorized)]
        await model.refreshPower()
        await settle()
        XCTAssertEqual(model.status, .denied)

        await model.refreshPower()
        await settle()
        XCTAssertEqual(connection.opens.count, 1, "the TV's prompt does not come back on its own")

        model.retryAccess()
        await settle()
        XCTAssertEqual(connection.opens.count, 2)
        XCTAssertEqual(model.status, .connected)
    }

    func testTimeoutCountsAsRefused() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openResults = [.failure(RemoteConnectionError.timedOut)]
        let connected = await model.connect()
        XCTAssertFalse(connected)
        XCTAssertEqual(model.status, .denied)
    }

    func testNetworkFailureWaitsBeforeTryingAgain() async throws {
        let model = try makeModel(saved: .paired)
        model.windowVisibilityChanged(true)
        connection.openResults = [.failure(RemoteConnectionError.unreachable)]
        await model.refreshPower()
        await settle()
        XCTAssertEqual(model.status, .connecting)
        await model.refreshPower()
        await settle()
        XCTAssertEqual(connection.opens.count, 1)
    }

    func testNewTokenIsSaved() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        connection.openResults = [.success("87654321")]
        await model.connect()
        XCTAssertEqual(model.settings?.token, "87654321")
        XCTAssertEqual(try store.keychain.read(), "87654321")
    }

    func testTVOffClosesTheChannel() async throws {
        let model = try makeModel(saved: .paired)
        await model.refreshPower()
        await model.connect()
        info.current = .success(.tvStandby)
        await model.refreshPower()
        XCTAssertEqual(connection.closes, 1)
        XCTAssertEqual(model.link, .idle)
    }

    func testChannelDroppedByTheTVReconnectsWhileShown() async throws {
        let model = try makeModel(saved: .paired)
        model.windowVisibilityChanged(true)
        await model.refreshPower()
        await settle()
        connection.dropByTV()
        await settle()
        XCTAssertEqual(connection.opens.count, 2)
        XCTAssertEqual(model.status, .connected)
    }

    func testIdleCloseAfterHiding() async throws {
        var timing = RemoteModel.Timing.fast
        timing.idleClose = .milliseconds(10)
        let model = try makeModel(saved: .paired, timing: timing)
        model.windowVisibilityChanged(true)
        await model.refreshPower()
        await settle()
        model.windowVisibilityChanged(false)
        await settle()
        XCTAssertEqual(connection.closes, 1)
        XCTAssertEqual(model.link, .idle)
    }

    func testShowingAgainCancelsTheIdleClose() async throws {
        var timing = RemoteModel.Timing.fast
        timing.idleClose = .milliseconds(30)
        let model = try makeModel(saved: .paired, timing: timing)
        model.windowVisibilityChanged(true)
        await model.refreshPower()
        await settle()
        model.windowVisibilityChanged(false)
        model.windowVisibilityChanged(true)
        await settle()
        XCTAssertEqual(connection.closes, 0)
    }

    func testPollingLoopChecksTheTV() async throws {
        var timing = RemoteModel.Timing.fast
        timing.polls = true
        timing.hiddenPoll = .milliseconds(10)
        let model = try makeModel(saved: .paired, timing: timing)
        await settle()
        XCTAssertGreaterThan(info.hosts.count, 1)
        XCTAssertEqual(model.power, .on)
        model.forget()
    }
}
