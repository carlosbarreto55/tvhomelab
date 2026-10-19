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
    @ObservationIgnored private var connectTask: Task<Bool, Never>?
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var idleCloseTask: Task<Void, Never>?
    @ObservationIgnored private var missedChecks = 0
    @ObservationIgnored private var nextConnectAttempt = Date.distantPast
    @ObservationIgnored private var wakeDeadline: Date?
    @ObservationIgnored private var ignoreOnUntil: Date?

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
        restartPolling()
    }

    /// The window was shown or hidden (or covered completely).
    func windowVisibilityChanged(_ visible: Bool) {
        guard visible != isWindowVisible else { return }
        isWindowVisible = visible
        if visible {
            idleCloseTask?.cancel()
            idleCloseTask = nil
        } else {
            scheduleIdleClose()
        }
        // Check now, and at the new interval from then on.
        restartPolling()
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
        missedChecks = 0
        route = .remote
        restartPolling()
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
        pollTask?.cancel()
        pollTask = nil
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

    // MARK: - Keys and power

    /// Whether the power button can do something now.
    var canTogglePower: Bool {
        power == .on || canTurnOn
    }

    /// Turning on needs the MAC address the TV reported when it was paired.
    var canTurnOn: Bool {
        settings?.mac.flatMap(MACAddress.init) != nil
    }

    /// The other keys work only while the TV is on and allowed the app.
    var canSendKeys: Bool {
        power == .on && link != .denied
    }

    /// Fire-and-forget form of `send(_:)` for buttons, menus and keys.
    func press(_ key: RemoteKey) {
        Task { await send(key) }
    }

    func send(_ key: RemoteKey) async {
        if key == .power {
            await togglePower()
            return
        }
        guard canSendKeys else { return }
        if await deliver(key) { return }
        guard link != .denied else { return }
        // The channel may have gone stale: once more on a fresh one.
        dropConnection()
        await deliver(key)
    }

    func togglePower() async {
        if power == .on {
            await turnOff()
        } else {
            turnOn()
        }
    }

    /// Sends the Wake-on-LAN magic packet and waits for the TV to report it is on.
    func turnOn() {
        guard power != .on, sendWake() else { return }
        isWaking = true
        wakeDeadline = Date() + timing.wakeTimeout
        ignoreOnUntil = nil
        restartPolling()
    }

    @discardableResult
    private func sendWake() -> Bool {
        guard let settings, let mac = settings.mac.flatMap(MACAddress.init) else { return false }
        do {
            try waker.wake(mac, near: settings.host)
            return true
        } catch {
            Logger.model.error("wake failed: \(String(describing: error), privacy: .public)")
            return false
        }
    }

    func turnOff() async {
        guard power == .on, await deliver(.power) else { return }
        try? await Task.sleep(for: timing.closeDelay)
        ignoreOnUntil = Date() + timing.powerOffGrace
        isWaking = false
        power = .standby
        dropConnection()
    }

    @discardableResult
    private func deliver(_ key: RemoteKey) async -> Bool {
        guard await connect(), let connection else { return false }
        do {
            try await connection.send(key)
        } catch {
            Logger.model.error("send \(key.rawValue, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            return false
        }
        scheduleIdleClose()
        return true
    }

    // MARK: - Power state

    private var pollInterval: Duration {
        if isWaking { return timing.wakingPoll }
        return isWindowVisible ? timing.visiblePoll : timing.hiddenPoll
    }

    private func restartPolling() {
        pollTask?.cancel()
        pollTask = nil
        guard timing.polls, settings != nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.refreshPower()
                guard !Task.isCancelled else { return }
                try? await Task.sleep(for: self.pollInterval)
            }
        }
    }

    /// Asks the TV whether it is on. A TV that was on counts as off only
    /// after two checks in a row get no answer, since it can be slow.
    func refreshPower() async {
        guard let host = settings?.host else { return }
        let info = try? await deviceInfo.fetch(host: host)
        guard settings?.host == host else { return }
        if let info {
            missedChecks = 0
            updateIdentity(info)
            let reported: Power = info.power == .on ? .on : .standby
            // Just turned off: the TV still says "on" while it shuts down.
            if reported == .on, let until = ignoreOnUntil, Date() < until { return }
            apply(reported)
        } else {
            missedChecks += 1
            if power != .on || missedChecks >= 2 { apply(.off) }
        }
    }

    private func apply(_ new: Power) {
        power = new
        if new == .on {
            ignoreOnUntil = nil
            isWaking = false
            wakeDeadline = nil
            connectIfNeeded()
        } else {
            if isWaking, let wakeDeadline {
                if Date() >= wakeDeadline {
                    isWaking = false
                    self.wakeDeadline = nil
                } else {
                    // For about 20 s after it is turned off the TV reports
                    // standby and ignores the magic packet; keep sending it
                    // until the TV is fully off and wakes.
                    sendWake()
                }
            }
            dropConnection()
        }
    }

    /// Keeps the saved name, model and MAC address in step with the TV.
    private func updateIdentity(_ info: DeviceInfo) {
        guard var updated = settings else { return }
        updated.name = info.name
        updated.model = info.model
        updated.mac = info.mac ?? updated.mac
        guard updated != settings else { return }
        settings = updated
        store.saveIdentity(updated)
    }

    // MARK: - Connection

    /// Opens the channel on its own only while the remote is on screen.
    private func connectIfNeeded() {
        guard isWindowVisible, route == .remote, power == .on, link == .idle,
              connectTask == nil, Date() >= nextConnectAttempt
        else { return }
        Task { await connect() }
    }

    /// Opens the channel unless it is open; callers at the same time share one attempt.
    @discardableResult
    func connect() async -> Bool {
        if link == .connected, connection != nil { return true }
        if let connectTask { return await connectTask.value }
        guard let settings, link != .denied else { return false }
        let task = Task { await openConnection(settings) }
        connectTask = task
        let connected = await task.value
        connectTask = nil
        return connected
    }

    private func openConnection(_ settings: TVSettings) async -> Bool {
        // Without a token the TV is sure to ask; with one it asks only if it
        // forgot the app, which shows as no answer for a moment.
        link = settings.token == nil ? .awaitingApproval : .connecting
        let hint = Task { [timing] in
            try? await Task.sleep(for: timing.approvalHint)
            if !Task.isCancelled, link == .connecting { link = .awaitingApproval }
        }
        defer { hint.cancel() }

        let connection = makeConnection()
        do {
            let newToken = try await connection.open(host: settings.host, token: settings.token)
            guard self.settings?.host == settings.host else {
                connection.close()
                return false
            }
            adopt(connection)
            link = .connected
            if let newToken, newToken != self.settings?.token { save(token: newToken) }
            return true
        } catch RemoteConnectionError.unauthorized {
            link = .denied
        } catch RemoteConnectionError.timedOut {
            link = .denied
        } catch {
            Logger.model.error("connect failed: \(String(describing: error), privacy: .public)")
            link = .idle
            nextConnectAttempt = Date() + timing.retryAfterFailure
        }
        return false
    }

    /// "Tentar de novo": the TV shows its prompt again.
    func retryAccess() {
        guard link == .denied else { return }
        link = .idle
        nextConnectAttempt = .distantPast
        Task { await connect() }
    }

    private func adopt(_ connection: RemoteConnection) {
        self.connection = connection
        connection.onClose = { [weak self, weak connection] in
            guard let self, let connection, connection === self.connection else { return }
            self.connection = nil
            if self.link == .connected { self.link = .idle }
            self.connectIfNeeded()
        }
    }

    private func save(token: String) {
        settings?.token = token
        do {
            try store.saveToken(token)
        } catch {
            Logger.model.error("saving the token failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func dropConnection() {
        connection?.close()
        connection = nil
        if link != .denied { link = .idle }
    }

    /// Closes the channel a while after the window hides, unless it shows again.
    private func scheduleIdleClose() {
        idleCloseTask?.cancel()
        guard !isWindowVisible else { return }
        idleCloseTask = Task { [timing] in
            try? await Task.sleep(for: timing.idleClose)
            guard !Task.isCancelled, !isWindowVisible else { return }
            dropConnection()
        }
    }
}
