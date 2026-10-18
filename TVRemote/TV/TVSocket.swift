import Foundation
import os

enum RemoteConnectionError: Error, Equatable {
    case unauthorized
    case timedOut
    case unreachable
    case unexpected(String)
    case notConnected
}

/// The TV's remote control channel.
@MainActor
protocol RemoteConnection: AnyObject {
    /// Called when the TV closes the channel (not when `close()` does).
    var onClose: (() -> Void)? { get set }
    /// Opens the channel and waits for the TV to allow it. Returns the token
    /// the TV sent, if any.
    func open(host: String, token: String?) async throws -> String?
    func send(_ key: RemoteKey) async throws
    func close()
}

/// `RemoteConnection` over `wss://HOST:8002`, the TLS channel 2016+ Tizen
/// TVs use with token pairing.
@MainActor
final class TVSocket: RemoteConnection {
    /// 12 characters, so its base64 form has no padding.
    nonisolated static let appName = "TVRemote Mac"

    /// The TV gives up on its own prompt after about 30 s.
    private static let openTimeout: TimeInterval = 45

    var onClose: (() -> Void)?
    private let appName: String
    private var session: URLSession?
    private var task: URLSessionWebSocketTask?

    init(appName: String = TVSocket.appName) {
        self.appName = appName
    }

    func open(host: String, token: String?) async throws -> String? {
        close()
        guard let url = TVMessage.channelURL(host: host, appName: appName, token: token) else {
            throw RemoteConnectionError.unreachable
        }
        let session = URLSession(configuration: .ephemeral, delegate: TVCertificateTrust(host: host), delegateQueue: nil)
        let task = session.webSocketTask(with: url)
        self.session = session
        self.task = task
        task.resume()

        let started = Date()
        let watchdog = Task {
            try? await Task.sleep(for: .seconds(Self.openTimeout))
            if !Task.isCancelled { task.cancel(with: .goingAway, reason: nil) }
        }
        defer { watchdog.cancel() }

        let text: String
        do {
            switch try await task.receive() {
            case .string(let string): text = string
            case .data(let data): text = String(decoding: data, as: UTF8.self)
            @unknown default: text = ""
            }
        } catch {
            if self.task === task { close() }
            Logger.tv.error("open failed: \(error.localizedDescription, privacy: .public)")
            throw Date().timeIntervalSince(started) >= Self.openTimeout - 1
                ? RemoteConnectionError.timedOut : RemoteConnectionError.unreachable
        }

        switch TVMessage.greeting(from: text) {
        case .connected(let newToken):
            Logger.tv.info("connected, new token: \(newToken != nil)")
            listen(to: task)
            return newToken
        case .unauthorized:
            close()
            throw RemoteConnectionError.unauthorized
        case .timedOut:
            close()
            throw RemoteConnectionError.timedOut
        case .other(let event):
            close()
            throw RemoteConnectionError.unexpected(event)
        }
    }

    func send(_ key: RemoteKey) async throws {
        guard let task else { throw RemoteConnectionError.notConnected }
        try await task.send(.string(TVMessage.keyPress(key)))
        Logger.tv.debug("sent \(key.rawValue, privacy: .public)")
    }

    func close() {
        let task = self.task
        self.task = nil
        task?.cancel(with: .normalClosure, reason: nil)
        session?.invalidateAndCancel()
        session = nil
    }

    /// Reads (and ignores) what the TV sends, to notice when it closes the channel.
    private func listen(to task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self, self.task === task else { return }
                switch result {
                case .success:
                    self.listen(to: task)
                case .failure(let error):
                    Logger.tv.info("closed by the TV: \(error.localizedDescription, privacy: .public)")
                    self.close()
                    self.onClose?()
                }
            }
        }
    }
}

/// Accepts the TV's self-signed certificate, for the TV's address only.
private final class TVCertificateTrust: NSObject, URLSessionDelegate, @unchecked Sendable {
    let host: String

    init(host: String) {
        self.host = host
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        if space.authenticationMethod == NSURLAuthenticationMethodServerTrust, space.host == host,
           let trust = space.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
