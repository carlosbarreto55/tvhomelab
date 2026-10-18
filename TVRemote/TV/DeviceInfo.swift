import Foundation

/// What the TV reports about itself at `http://HOST:8001/api/v2/`. The
/// endpoint answers while the TV is on and, for a while, in network standby.
struct DeviceInfo: Equatable {
    enum Power: Equatable {
        case on
        case standby
    }

    var name: String
    var model: String
    var mac: String?
    var power: Power

    enum ParseError: Error {
        case invalid
    }

    static func parse(_ data: Data) throws -> DeviceInfo {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let device = root["device"] as? [String: Any]
        else { throw ParseError.invalid }
        let name = (device["name"] as? String) ?? (root["name"] as? String) ?? "TV"
        let model = (device["modelName"] as? String) ?? ""
        let mac = (device["wifiMac"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        // Older models leave PowerState out; they only answer while on.
        let power: Power = (device["PowerState"] as? String)?.lowercased() == "standby" ? .standby : .on
        return DeviceInfo(name: name, model: model, mac: mac, power: power)
    }
}

protocol DeviceInfoFetching {
    func fetch(host: String) async throws -> DeviceInfo
}

final class HTTPDeviceInfoFetcher: DeviceInfoFetching {
    enum FetchError: Error {
        case invalidHost
        case badResponse
    }

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 3
        configuration.timeoutIntervalForResource = 4
        return URLSession(configuration: configuration)
    }()

    func fetch(host: String) async throws -> DeviceInfo {
        guard let url = URL(string: "http://\(host):8001/api/v2/") else { throw FetchError.invalidHost }
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw FetchError.badResponse }
        return try DeviceInfo.parse(data)
    }
}
