import Foundation

/// The JSON the TV's remote control channel speaks.
enum TVMessage {
    /// The first message the TV sends after the WebSocket opens.
    enum Greeting: Equatable {
        /// Access allowed. `token` is set when the TV hands out a token.
        case connected(token: String?)
        /// The person chose "Negar" on the TV, or the app is blocked there.
        case unauthorized
        /// Nobody answered the TV's "Allow this device?" prompt in time.
        case timedOut
        case other(String)
    }

    static func greeting(from text: String) -> Greeting {
        guard let bytes = text.data(using: .utf8),
              let json = (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any],
              let event = json["event"] as? String
        else { return .other("") }
        switch event {
        case "ms.channel.connect":
            let payload = json["data"] as? [String: Any]
            let token = (payload?["token"] as? String) ?? (payload?["token"] as? NSNumber)?.stringValue
            return .connected(token: token?.isEmpty == false ? token : nil)
        case "ms.channel.unauthorized":
            return .unauthorized
        case "ms.channel.timeOut":
            return .timedOut
        default:
            return .other(event)
        }
    }

    /// One key press, as the official remote apps send it.
    static func keyPress(_ key: RemoteKey) -> String {
        let message: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "Click",
                "DataOfCmd": key.rawValue,
                "Option": "false",
                "TypeOfRemote": "SendRemoteKey",
            ],
        ]
        let data = try! JSONSerialization.data(withJSONObject: message, options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }

    /// The TLS remote control channel. The TV shows `appName` in its prompt
    /// and in its device list; a token only works with the same name.
    static func channelURL(host: String, appName: String, token: String?) -> URL? {
        let name = Data(appName.utf8).base64EncodedString()
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        var text = "wss://\(host):8002/api/v2/channels/samsung.remote.control?name=\(name)"
        if let token, let encoded = token.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
            text += "&token=\(encoded)"
        }
        return URL(string: text)
    }
}
