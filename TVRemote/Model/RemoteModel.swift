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
}
