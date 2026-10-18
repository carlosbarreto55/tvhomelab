import XCTest
@testable import TVRemote

@MainActor
class RemoteModelTestCase: XCTestCase {
    var suiteName: String!
    var store: TVSettingsStore!
    var info: FakeDeviceInfo!
    var connection: FakeConnection!
    var waker: FakeWaker!

    override func setUp() async throws {
        suiteName = "com.carloseduardo.TVRemote.tests.\(UUID().uuidString)"
        store = TVSettingsStore(defaults: UserDefaults(suiteName: suiteName)!,
                                keychain: KeychainStore(service: suiteName))
        info = FakeDeviceInfo(.success(.tvOn))
        connection = FakeConnection()
        waker = FakeWaker()
    }

    override func tearDown() async throws {
        try? store.forget()
        UserDefaults().removePersistentDomain(forName: suiteName)
    }

    /// A started model; `saved` is written to the store first.
    func makeModel(saved: TVSettings? = nil, timing: RemoteModel.Timing = .fast) throws -> RemoteModel {
        if let saved { try store.save(saved) }
        let connection = self.connection!
        let model = RemoteModel(store: store, deviceInfo: info, waker: waker,
                                makeConnection: { connection }, timing: timing)
        model.start()
        return model
    }

    /// Lets tasks the model started on the main actor run.
    func settle() async {
        try? await Task.sleep(for: .milliseconds(50))
    }
}

extension RemoteModel.Timing {
    static var fast: Self {
        var timing = Self()
        timing.polls = false
        timing.approvalHint = .seconds(5)
        timing.idleClose = .seconds(5)
        timing.closeDelay = .zero
        return timing
    }
}

final class RemoteModelTests: RemoteModelTestCase {
    func testStartsInSetupWithoutATV() throws {
        let model = try makeModel()
        XCTAssertEqual(model.route, .setup)
        XCTAssertNil(model.settings)
        XCTAssertEqual(model.setupHost, "192.168.1.6")
    }

    func testStartsOnTheRemoteWithASavedTV() throws {
        let model = try makeModel(saved: .paired)
        XCTAssertEqual(model.route, .remote)
        XCTAssertEqual(model.settings, .paired)
        XCTAssertEqual(model.status, .checking)
    }

    func testStatus() {
        typealias M = RemoteModel
        XCTAssertEqual(M.status(power: .unknown, link: .idle, isWaking: false), .checking)
        XCTAssertEqual(M.status(power: .off, link: .idle, isWaking: false), .off)
        XCTAssertEqual(M.status(power: .standby, link: .denied, isWaking: false), .standby)
        XCTAssertEqual(M.status(power: .off, link: .idle, isWaking: true), .waking)
        XCTAssertEqual(M.status(power: .on, link: .idle, isWaking: true), .connecting)
        XCTAssertEqual(M.status(power: .on, link: .connecting, isWaking: false), .connecting)
        XCTAssertEqual(M.status(power: .on, link: .awaitingApproval, isWaking: false), .awaitingApproval)
        XCTAssertEqual(M.status(power: .on, link: .connected, isWaking: false), .connected)
        XCTAssertEqual(M.status(power: .on, link: .denied, isWaking: false), .denied)
    }

    func testStatusTexts() {
        XCTAssertEqual(RemoteStatus.connected.text, "Conectada")
        XCTAssertEqual(RemoteStatus.awaitingApproval.text, "Permita o acesso na TV")
        XCTAssertTrue(RemoteStatus.denied.offersRetry)
        XCTAssertFalse(RemoteStatus.off.offersRetry)
    }

    func testKeepsOnTopIsSavedAndReported() throws {
        var reported: [Bool] = []
        let model = try makeModel()
        model.onKeepsOnTopChange = { reported.append($0) }
        model.setKeepsOnTop(true)
        XCTAssertTrue(model.keepsOnTop)
        XCTAssertTrue(store.keepsOnTop)
        XCTAssertEqual(reported, [true])
        XCTAssertTrue(try makeModel().keepsOnTop, "remembered across launches")
    }
}
