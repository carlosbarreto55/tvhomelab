import XCTest
@testable import TVRemote

final class TVMessageTests: XCTestCase {
    func testKeyPressMatchesTheOfficialApps() throws {
        let json = TVMessage.keyPress(.volumeUp)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        XCTAssertEqual(object["method"] as? String, "ms.remote.control")
        let params = try XCTUnwrap(object["params"] as? [String: String])
        XCTAssertEqual(params, [
            "Cmd": "Click",
            "DataOfCmd": "KEY_VOLUP",
            "Option": "false",
            "TypeOfRemote": "SendRemoteKey",
        ])
    }

    func testKeyCodes() {
        XCTAssertEqual(RemoteKey.back.rawValue, "KEY_RETURN")
        XCTAssertEqual(RemoteKey.enter.rawValue, "KEY_ENTER")
        XCTAssertEqual(RemoteKey.channelDown.rawValue, "KEY_CHDOWN")
    }

    func testChannelURLWithoutToken() {
        let url = TVMessage.channelURL(host: "192.168.1.6", appName: "TVRemote Mac", token: nil)
        XCTAssertEqual(url?.absoluteString,
                       "wss://192.168.1.6:8002/api/v2/channels/samsung.remote.control?name=VFZSZW1vdGUgTWFj")
    }

    func testChannelURLWithToken() {
        let url = TVMessage.channelURL(host: "192.168.1.6", appName: "TVRemote Mac", token: "12345678")
        XCTAssertEqual(url?.absoluteString,
                       "wss://192.168.1.6:8002/api/v2/channels/samsung.remote.control?name=VFZSZW1vdGUgTWFj&token=12345678")
    }

    func testBase64PaddingIsEscaped() {
        let url = TVMessage.channelURL(host: "tv", appName: "ab", token: nil)
        XCTAssertEqual(url?.query, "name=YWI%3D")
    }

    func testGreetingWithNewToken() {
        let text = #"{"data":{"clients":[],"id":"x","token":"87654321"},"event":"ms.channel.connect"}"#
        XCTAssertEqual(TVMessage.greeting(from: text), .connected(token: "87654321"))
    }

    func testGreetingWithNumericToken() {
        let text = #"{"data":{"token":87654321},"event":"ms.channel.connect"}"#
        XCTAssertEqual(TVMessage.greeting(from: text), .connected(token: "87654321"))
    }

    func testGreetingWithoutToken() {
        let text = #"{"data":{"clients":[],"id":"x"},"event":"ms.channel.connect"}"#
        XCTAssertEqual(TVMessage.greeting(from: text), .connected(token: nil))
    }

    func testGreetingUnauthorized() {
        XCTAssertEqual(TVMessage.greeting(from: #"{"event":"ms.channel.unauthorized"}"#), .unauthorized)
    }

    func testGreetingTimedOut() {
        XCTAssertEqual(TVMessage.greeting(from: #"{"data":{},"event":"ms.channel.timeOut"}"#), .timedOut)
    }

    func testGreetingOther() {
        XCTAssertEqual(TVMessage.greeting(from: #"{"event":"ed.installedApp.get"}"#), .other("ed.installedApp.get"))
        XCTAssertEqual(TVMessage.greeting(from: "not json"), .other(""))
    }
}
