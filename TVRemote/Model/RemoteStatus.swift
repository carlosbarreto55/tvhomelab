/// The footer's status line.
enum RemoteStatus: Equatable {
    case checking
    case off
    case standby
    case waking
    case connecting
    case awaitingApproval
    case connected
    case denied

    var text: String {
        switch self {
        case .checking: "Procurando a TV…"
        case .off: "Desligada"
        case .standby: "Em espera"
        case .waking: "Ligando…"
        case .connecting: "Conectando…"
        case .awaitingApproval: "Permita o acesso na TV"
        case .connected: "Conectada"
        case .denied: "A TV não permitiu o acesso"
        }
    }

    var offersRetry: Bool {
        self == .denied
    }
}
