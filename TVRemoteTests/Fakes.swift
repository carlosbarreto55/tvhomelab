import Foundation
@testable import TVRemote

struct FakeError: Error, Equatable {}

/// Answers device information requests from a script: `next` first, then `current`.
final class FakeDeviceInfo: DeviceInfoFetching, @unchecked Sendable {
    var current: Result<DeviceInfo, Error>
    var next: [Result<DeviceInfo, Error>] = []
    private(set) var hosts: [String] = []

    init(_ current: Result<DeviceInfo, Error>) {
        self.current = current
    }

    func fetch(host: String) async throws -> DeviceInfo {
        hosts.append(host)
        return try (next.isEmpty ? current : next.removeFirst()).get()
    }
}

/// One fake remote control channel, reused for every connection the model opens.
@MainActor
final class FakeConnection: RemoteConnection {
    var onClose: (() -> Void)?
    /// What `open` returns next: a token, nil, or an error.
    var openResults: [Result<String?, Error>] = []
    var openDelay: Duration?
    var failingSends = 0
    private(set) var opens: [(host: String, token: String?)] = []
    private(set) var sent: [RemoteKey] = []
    private(set) var closes = 0

    func open(host: String, token: String?) async throws -> String? {
        opens.append((host, token))
        if let openDelay { try? await Task.sleep(for: openDelay) }
        return try (openResults.isEmpty ? .success(nil) : openResults.removeFirst()).get()
    }

    func send(_ key: RemoteKey) async throws {
        if failingSends > 0 {
            failingSends -= 1
            throw FakeError()
        }
        sent.append(key)
    }

    func close() {
        closes += 1
    }

    /// The TV closing the channel on its own.
    func dropByTV() {
        onClose?()
    }
}

final class FakeWaker: TVWaking {
    var error: Error?
    private(set) var wakes: [(mac: MACAddress, host: String)] = []

    func wake(_ mac: MACAddress, near host: String) throws {
        if let error { throw error }
        wakes.append((mac, host))
    }
}

extension DeviceInfo {
    static let tvOn = DeviceInfo(name: "TV Cadu", model: "UN50BU8000GXZD", mac: "02:00:00:AA:BB:CC", power: .on)
    static let tvStandby = DeviceInfo(name: "TV Cadu", model: "UN50BU8000GXZD", mac: "02:00:00:AA:BB:CC", power: .standby)
}

extension TVSettings {
    static let paired = TVSettings(host: "192.168.1.6", mac: "02:00:00:AA:BB:CC", name: "TV Cadu",
                                   model: "UN50BU8000GXZD", token: "12345678")
}
