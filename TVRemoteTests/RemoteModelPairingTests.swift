import XCTest
@testable import TVRemote

final class RemoteModelPairingTests: RemoteModelTestCase {
    func testPairingForTheFirstTime() async throws {
        let model = try makeModel()
        connection.openResults = [.success("12345678")]
        await model.pair(host: " 192.168.1.6 ")

        XCTAssertEqual(info.hosts, ["192.168.1.6"])
        XCTAssertEqual(connection.opens.first?.host, "192.168.1.6")
        XCTAssertNil(connection.opens.first?.token)
        XCTAssertEqual(model.route, .remote)
        XCTAssertEqual(model.status, .connected)
        XCTAssertNil(model.setupError)
        XCTAssertEqual(model.settings, .paired)
        XCTAssertEqual(store.load(), .paired)
    }

    func testPairingShowsProgress() async throws {
        let model = try makeModel()
        connection.openDelay = .milliseconds(100)
        let pairing = Task { await model.pair(host: "192.168.1.6") }
        await settle()
        XCTAssertTrue(model.isPairing)
        await pairing.value
        XCTAssertFalse(model.isPairing)
    }

    func testNobodyAnswers() async throws {
        let model = try makeModel()
        connection.openResults = [.failure(RemoteConnectionError.timedOut)]
        await model.pair(host: "192.168.1.6")
        XCTAssertEqual(model.setupError, RemoteModel.SetupMessage.timedOut)
        XCTAssertEqual(model.route, .setup)
        XCTAssertNil(store.load())
    }

    func testRefusedOnTheTV() async throws {
        let model = try makeModel()
        connection.openResults = [.failure(RemoteConnectionError.unauthorized)]
        await model.pair(host: "192.168.1.6")
        XCTAssertEqual(model.setupError, "A TV recusou o acesso. Tente de novo e escolha Permitir na TV.")
        XCTAssertNil(store.load())
    }

    func testNoTVAtThatAddress() async throws {
        let model = try makeModel()
        info.current = .failure(URLError(.timedOut))
        await model.pair(host: "192.168.1.250")
        XCTAssertEqual(model.setupError,
                       "Nenhuma TV respondeu em 192.168.1.250. Confira o endereço e se a TV está ligada.")
        XCTAssertTrue(connection.opens.isEmpty)
        XCTAssertNil(store.load())
    }

    func testTVInStandby() async throws {
        let model = try makeModel()
        info.current = .success(.tvStandby)
        await model.pair(host: "192.168.1.6")
        XCTAssertEqual(model.setupError, RemoteModel.SetupMessage.standby)
        XCTAssertTrue(connection.opens.isEmpty)
    }

    func testRemoteChannelFails() async throws {
        let model = try makeModel()
        connection.openResults = [.failure(RemoteConnectionError.unreachable)]
        await model.pair(host: "192.168.1.6")
        XCTAssertEqual(model.setupError, RemoteModel.SetupMessage.channelFailed)
        XCTAssertNil(store.load())
    }

    func testEmptyAddress() async throws {
        let model = try makeModel()
        await model.pair(host: "  ")
        XCTAssertEqual(model.setupError, RemoteModel.SetupMessage.emptyHost)
        XCTAssertTrue(info.hosts.isEmpty)
    }

    func testRepairingTheSameTVReusesTheToken() async throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        XCTAssertEqual(model.route, .setup)
        await model.pair(host: "192.168.1.6")
        XCTAssertEqual(connection.opens.last?.token, "12345678")
        XCTAssertEqual(store.load()?.token, "12345678", "kept when the TV sends no new token")
        XCTAssertEqual(model.route, .remote)
    }

    func testPairingAnotherAddressStartsWithoutAToken() async throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        connection.openResults = [.success("99999999")]
        await model.pair(host: "192.168.1.7")
        XCTAssertNil(connection.opens.last?.token)
        XCTAssertEqual(store.load()?.host, "192.168.1.7")
        XCTAssertEqual(store.load()?.token, "99999999")
    }

    func testCancelling() throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        model.cancelSetup()
        XCTAssertEqual(model.route, .remote)
        XCTAssertEqual(store.load(), .paired)
    }

    func testNoCancelOnFirstRun() throws {
        let model = try makeModel()
        model.cancelSetup()
        XCTAssertEqual(model.route, .setup)
    }

    func testForgettingTheTV() async throws {
        let model = try makeModel(saved: .paired)
        model.openSettings()
        model.forget()
        XCTAssertEqual(model.route, .setup)
        XCTAssertNil(model.settings)
        XCTAssertNil(store.load())
        XCTAssertNil(try store.keychain.read())
    }
}
