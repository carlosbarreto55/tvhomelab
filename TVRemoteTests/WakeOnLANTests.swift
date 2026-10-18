import XCTest
@testable import TVRemote

final class WakeOnLANTests: XCTestCase {
    func testMACFormats() {
        let expected: [UInt8] = [0x02, 0x00, 0x00, 0xAA, 0xBB, 0xCC]
        XCTAssertEqual(MACAddress("02:00:00:aa:bb:cc")?.bytes, expected)
        XCTAssertEqual(MACAddress("02-00-00-AA-BB-CC")?.bytes, expected)
        XCTAssertEqual(MACAddress("020000aabbcc")?.bytes, expected)
    }

    func testInvalidMACs() {
        XCTAssertNil(MACAddress(""))
        XCTAssertNil(MACAddress("02:00:00:aa:bb"))
        XCTAssertNil(MACAddress("02:00:00:aa:bb:cc:dd"))
        XCTAssertNil(MACAddress("02:00:00:aa:bb:zz"))
    }

    func testMagicPacket() throws {
        let mac = try XCTUnwrap(MACAddress("02:00:00:aa:bb:cc"))
        let packet = WakeOnLAN.packet(for: mac)
        XCTAssertEqual(packet.count, 102)
        XCTAssertEqual(Array(packet.prefix(6)), Array(repeating: 0xFF, count: 6))
        for copy in 0..<16 {
            let start = 6 + copy * 6
            XCTAssertEqual(Array(packet[start..<start + 6]), mac.bytes, "copy \(copy)")
        }
    }

    func testBroadcastOfTheTVsSubnet() {
        let interfaces = [
            WakeOnLAN.IPv4Interface(address: WakeOnLAN.ipv4("10.0.0.5")!, netmask: WakeOnLAN.ipv4("255.0.0.0")!),
            WakeOnLAN.IPv4Interface(address: WakeOnLAN.ipv4("192.168.1.12")!, netmask: WakeOnLAN.ipv4("255.255.255.0")!),
        ]
        XCTAssertEqual(WakeOnLAN.broadcastAddress(near: "192.168.1.6", interfaces: interfaces), "192.168.1.255")
    }

    func testBroadcastWithAWiderNetmask() {
        let interfaces = [
            WakeOnLAN.IPv4Interface(address: WakeOnLAN.ipv4("172.16.4.20")!, netmask: WakeOnLAN.ipv4("255.255.252.0")!),
        ]
        XCTAssertEqual(WakeOnLAN.broadcastAddress(near: "172.16.5.9", interfaces: interfaces), "172.16.7.255")
    }

    func testBroadcastFallsBackWhenNoInterfaceMatches() {
        let interfaces = [
            WakeOnLAN.IPv4Interface(address: WakeOnLAN.ipv4("10.0.0.5")!, netmask: WakeOnLAN.ipv4("255.255.255.0")!),
        ]
        XCTAssertEqual(WakeOnLAN.broadcastAddress(near: "192.168.1.6", interfaces: interfaces), "255.255.255.255")
        XCTAssertEqual(WakeOnLAN.broadcastAddress(near: "tv.local", interfaces: interfaces), "255.255.255.255")
    }

    func testAddressConversion() {
        XCTAssertEqual(WakeOnLAN.string(WakeOnLAN.ipv4("192.168.1.255")!), "192.168.1.255")
    }
}
