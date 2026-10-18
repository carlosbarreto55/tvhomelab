import XCTest
@testable import TVRemote

final class DeviceInfoTests: XCTestCase {
    /// Recorded from the real TV; its MAC addresses and ids are replaced with fake ones.
    private let recorded = #"""
    {"device":{"EdgeBlendingSupport":"false","EdgeBlendingSupportGroup":"0","FrameTVSupport":"false","GamePadSupport":"true","ImeSyncedSupport":"true","Language":"pt_BR","OS":"Tizen","PowerState":"on","TokenAuthSupport":"true","VoiceSupport":"true","WallScreenRatio":"-1","WallService":"false","countryCode":"BR","description":"Samsung DTV RCR","developerIP":"0.0.0.0","developerMode":"0","duid":"uuid:00000000-0000-0000-0000-000000000000","firmwareVersion":"Unknown","id":"uuid:00000000-0000-0000-0000-000000000000","ip":"192.168.1.6","model":"22_KANTSU2E_UB2","modelName":"UN50BU8000GXZD","name":"TV Cadu","networkType":"wireless","resolution":"3840x2160","smartHubAgreement":"true","ssid":"02:00:00:00:00:01","type":"Samsung SmartTV","udn":"uuid:00000000-0000-0000-0000-000000000000","wifiMac":"02:00:00:AA:BB:CC"},"id":"uuid:00000000-0000-0000-0000-000000000000","name":"TV Cadu","remote":"1.0","type":"Samsung SmartTV","uri":"http://192.168.1.6:8001/api/v2/","version":"2.0.25"}
    """#

    func testRecordedResponse() throws {
        let info = try DeviceInfo.parse(Data(recorded.utf8))
        XCTAssertEqual(info, DeviceInfo(name: "TV Cadu", model: "UN50BU8000GXZD",
                                        mac: "02:00:00:AA:BB:CC", power: .on))
    }

    func testStandby() throws {
        let info = try DeviceInfo.parse(Data(#"{"device":{"name":"TV","PowerState":"standby"}}"#.utf8))
        XCTAssertEqual(info.power, .standby)
    }

    func testMissingPowerStateMeansOn() throws {
        let info = try DeviceInfo.parse(Data(#"{"device":{"name":"TV"}}"#.utf8))
        XCTAssertEqual(info.power, .on)
        XCTAssertNil(info.mac)
        XCTAssertEqual(info.model, "")
    }

    func testNotADevice() {
        XCTAssertThrowsError(try DeviceInfo.parse(Data(#"{"error":"x"}"#.utf8)))
        XCTAssertThrowsError(try DeviceInfo.parse(Data("<html>".utf8)))
    }
}
