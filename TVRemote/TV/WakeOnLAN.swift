import Darwin
import Foundation

struct MACAddress: Equatable {
    let bytes: [UInt8]

    /// Accepts `02:00:00:aa:bb:cc`, `02-00-00-AA-BB-CC` or `020000aabbcc`.
    init?(_ text: String) {
        let hex = text.filter(\.isHexDigit)
        guard hex.count == 12, text.allSatisfy({ $0.isHexDigit || ":-.".contains($0) }) else { return nil }
        var bytes: [UInt8] = []
        var index = hex.startIndex
        for _ in 0..<6 {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            bytes.append(byte)
            index = next
        }
        self.bytes = bytes
    }
}

protocol TVWaking {
    func wake(_ mac: MACAddress, near host: String) throws
}

/// Turns the TV on from standby with a magic packet: 6 bytes of 0xFF, then
/// the MAC address 16 times, broadcast to UDP port 9.
struct WakeOnLAN: TVWaking {
    struct SendError: Error, Equatable {
        let code: Int32
    }

    /// An IPv4 address and netmask, in host byte order.
    struct IPv4Interface: Equatable {
        var address: UInt32
        var netmask: UInt32
    }

    static func packet(for mac: MACAddress) -> Data {
        Data(repeating: 0xFF, count: 6) + Data(Array(repeating: mac.bytes, count: 16).joined())
    }

    /// The broadcast address of the Mac's network the TV is on. macOS
    /// delivers that more reliably than 255.255.255.255, which can leave on
    /// the wrong interface.
    static func broadcastAddress(near host: String, interfaces: [IPv4Interface]) -> String {
        guard let target = ipv4(host) else { return "255.255.255.255" }
        for interface in interfaces where interface.netmask != 0
            && interface.address & interface.netmask == target & interface.netmask {
            return string(interface.address | ~interface.netmask)
        }
        return "255.255.255.255"
    }

    static func ipv4(_ text: String) -> UInt32? {
        var address = in_addr()
        guard inet_pton(AF_INET, text, &address) == 1 else { return nil }
        return UInt32(bigEndian: address.s_addr)
    }

    static func string(_ address: UInt32) -> String {
        [24, 16, 8, 0].map { String((address >> UInt32($0)) & 0xFF) }.joined(separator: ".")
    }

    /// The Mac's active IPv4 interfaces, loopback excluded.
    static func localInterfaces() -> [IPv4Interface] {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return [] }
        defer { freeifaddrs(list) }
        var interfaces: [IPv4Interface] = []
        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let entry = pointer.pointee
            guard let address = entry.ifa_addr, let netmask = entry.ifa_netmask,
                  address.pointee.sa_family == UInt8(AF_INET),
                  entry.ifa_flags & UInt32(IFF_UP) != 0,
                  entry.ifa_flags & UInt32(IFF_LOOPBACK) == 0
            else { continue }
            interfaces.append(IPv4Interface(address: hostOrder(address), netmask: hostOrder(netmask)))
        }
        return interfaces
    }

    private static func hostOrder(_ address: UnsafeMutablePointer<sockaddr>) -> UInt32 {
        address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
    }

    func wake(_ mac: MACAddress, near host: String) throws {
        let broadcast = Self.broadcastAddress(near: host, interfaces: Self.localInterfaces())
        let socket = Darwin.socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard socket >= 0 else { throw SendError(code: errno) }
        defer { Darwin.close(socket) }

        var enabled: Int32 = 1
        setsockopt(socket, SOL_SOCKET, SO_BROADCAST, &enabled, socklen_t(MemoryLayout<Int32>.size))

        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = in_port_t(9).bigEndian
        inet_pton(AF_INET, broadcast, &address.sin_addr)

        let packet = Self.packet(for: mac)
        // A few copies: Wi-Fi drops broadcast frames more often than cable.
        for _ in 0..<3 {
            let sent = packet.withUnsafeBytes { bytes in
                withUnsafePointer(to: &address) {
                    $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                        sendto(socket, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                    }
                }
            }
            guard sent == packet.count else { throw SendError(code: errno) }
        }
    }
}
