import Foundation
import Observation
import os

/// Everything the window, the Dock menu and the keyboard act on: the saved
/// TV, its power state, the remote control channel and the window's state.
@MainActor
@Observable
final class RemoteModel {
    enum Route: Equatable {
        case loading
        case setup
        case remote
    }

    enum Power: Equatable {
        case unknown
        case on
        case standby
        case off
    }

    enum Link: Equatable {
        case idle
        case connecting
        case awaitingApproval
        case connected
        case denied
    }

    /// Intervals and delays, shortened in tests.
    struct Timing {
        var visiblePoll: Duration = .seconds(3)
        var hiddenPoll: Duration = .seconds(15)
        var wakingPoll: Duration = .seconds(1)
        var wakeTimeout: TimeInterval = 40
        var powerOffGrace: TimeInterval = 8
        var retryAfterFailure: TimeInterval = 10
        var approvalHint: Duration = .seconds(2)
        var idleClose: Duration = .seconds(60)
        /// Time the TV needs to act on a key before the channel closes.
        var closeDelay: Duration = .milliseconds(500)
        /// Tests turn the polling loop off and call `refreshPower()` themselves.
        var polls = true
    }

    private(set) var route: Route = .loading
    private(set) var settings: TVSettings?
    private(set) var power: Power = .unknown
    private(set) var link: Link = .idle
    private(set) var isWaking = false
    private(set) var isPairing = false
    private(set) var setupError: String?
    private(set) var isWindowVisible = false
    private(set) var keepsOnTop = false

    /// The delegate applies "Manter na frente" to the window.
    @ObservationIgnored var onKeepsOnTopChange: ((Bool) -> Void)?

    @ObservationIgnored private let store: TVSettingsStore
    @ObservationIgnored private let deviceInfo: DeviceInfoFetching
    @ObservationIgnored private let waker: TVWaking
    @ObservationIgnored private let makeConnection: @MainActor () -> RemoteConnection
    @ObservationIgnored let timing: Timing
    @ObservationIgnored private var connection: RemoteConnection?

    init(store: TVSettingsStore = TVSettingsStore(),
         deviceInfo: DeviceInfoFetching = HTTPDeviceInfoFetcher(),
         waker: TVWaking = WakeOnLAN(),
         makeConnection: @escaping @MainActor () -> RemoteConnection = { TVSocket() },
         timing: Timing = Timing()) {
        self.store = store
        self.deviceInfo = deviceInfo
        self.waker = waker
        self.makeConnection = makeConnection
        self.timing = timing
    }

    /// Loads the saved TV and shows the remote, or setup when there is none.
    func start() {
        settings = store.load()
        keepsOnTop = store.keepsOnTop
        route = settings == nil ? .setup : .remote
    }

    var status: RemoteStatus {
        Self.status(power: power, link: link, isWaking: isWaking)
    }

    nonisolated static func status(power: Power, link: Link, isWaking: Bool) -> RemoteStatus {
        if isWaking && power != .on { return .waking }
        switch power {
        case .unknown: return .checking
        case .off: return .off
        case .standby: return .standby
        case .on:
            switch link {
            case .idle, .connecting: return .connecting
            case .awaitingApproval: return .awaitingApproval
            case .connected: return .connected
            case .denied: return .denied
            }
        }
    }

    /// The address the setup form starts with.
    var setupHost: String {
        settings?.host ?? TVSettings.defaultHost
    }

    func setKeepsOnTop(_ on: Bool) {
        keepsOnTop = on
        store.keepsOnTop = on
        onKeepsOnTopChange?(on)
    }

    // MARK: - Setup

    enum SetupMessage {
        static let emptyHost = "Digite o endereço da TV."
        static func notFound(_ host: String) -> String {
            "Nenhuma TV respondeu em \(host). Confira o endereço e se a TV está ligada."
        }
        static let standby = "A TV está em espera. Ligue a TV e tente de novo."
        static let timedOut = "Ninguém respondeu ao pedido na TV a tempo. Tente de novo e escolha Permitir na TV."
        static let refused = "A TV recusou o acesso. Tente de novo e escolha Permitir na TV."
        static let channelFailed = "Não foi possível conectar ao controle da TV. Se o macOS perguntou sobre a rede local, permita o acesso em Ajustes do Sistema › Privacidade e Segurança › Rede Local."
        static let saveFailed = "Não foi possível guardar o acesso à TV no Keychain."
    }

    /// Reads the TV's identity, pairs (the TV may ask "Allow this device?"),
    /// and saves the TV only when pairing succeeds.
    func pair(host rawHost: String) async {
        let host = rawHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !host.isEmpty else {
            setupError = SetupMessage.emptyHost
            return
        }
        guard !isPairing else { return }
        isPairing = true
        setupError = nil
        defer { isPairing = false }

        let info: DeviceInfo
        do {
            info = try await deviceInfo.fetch(host: host)
        } catch {
            setupError = SetupMessage.notFound(host)
            return
        }
        guard info.power == .on else {
            setupError = SetupMessage.standby
            return
        }

        dropConnection()
        let savedToken = settings?.host == host ? settings?.token : nil
        let connection = makeConnection()
        let newToken: String?
        do {
            newToken = try await connection.open(host: host, token: savedToken)
        } catch RemoteConnectionError.unauthorized {
            setupError = SetupMessage.refused
            return
        } catch RemoteConnectionError.timedOut {
            setupError = SetupMessage.timedOut
            return
        } catch {
            setupError = SetupMessage.channelFailed
            return
        }

        let paired = TVSettings(host: host, mac: info.mac, name: info.name, model: info.model,
                                token: newToken ?? savedToken)
        do {
            try store.save(paired)
        } catch {
            connection.close()
            setupError = SetupMessage.saveFailed
            return
        }
        Logger.model.info("paired, token saved: \(paired.token != nil)")
        settings = paired
        adopt(connection)
        power = .on
        link = .connected
        route = .remote
    }

    /// "Configurações da TV".
    func openSettings() {
        guard settings != nil, !isPairing else { return }
        setupError = nil
        route = .setup
    }

    func cancelSetup() {
        guard settings != nil, !isPairing else { return }
        setupError = nil
        route = .remote
    }

    /// "Esquecer TV".
    func forget() {
        dropConnection()
        do {
            try store.forget()
        } catch {
            Logger.model.error("forget failed: \(String(describing: error), privacy: .public)")
        }
        settings = nil
        power = .unknown
        link = .idle
        isWaking = false
        setupError = nil
        route = .setup
    }

    // MARK: - Connection

    private func adopt(_ connection: RemoteConnection) {
        self.connection = connection
    }

    private func dropConnection() {
        connection?.close()
        connection = nil
        if link != .denied { link = .idle }
    }
}
