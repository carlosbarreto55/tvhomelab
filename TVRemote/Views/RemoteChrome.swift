import AppKit
import SwiftUI

struct RemoteHeader: View {
    let model: RemoteModel

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.headline)
                .lineLimit(1)
            Spacer(minLength: 8)
            RemoteMenu(model: model)
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 12)
        .frame(height: 40)
    }

    private var title: String {
        switch model.route {
        case .setup: "Configurar TV"
        case .remote: model.settings?.name ?? "TV"
        case .loading: "Controle TV"
        }
    }
}

/// The "…" menu.
struct RemoteMenu: View {
    let model: RemoteModel

    var body: some View {
        Menu {
            Button("Configurações da TV") { model.openSettings() }
                .disabled(model.settings == nil || model.route == .setup)
            Divider()
            Button("Sair") { NSApp.terminate(nil) }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Mais opções")
    }
}

struct RemoteFooter: View {
    let model: RemoteModel

    var body: some View {
        HStack(spacing: 8) {
            let status = model.status
            Circle()
                .fill(color(for: status))
                .frame(width: 8, height: 8)
            Text(status.text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            if status.offersRetry {
                Button("Tentar de novo") { model.retryAccess() }
                    .controlSize(.small)
            }
            Spacer(minLength: 8)
            if let tvModel = model.settings?.model, !tvModel.isEmpty, !status.offersRetry {
                Text(tvModel)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(minHeight: 36)
    }

    private func color(for status: RemoteStatus) -> Color {
        switch status {
        case .connected: .green
        case .checking, .waking, .connecting, .awaitingApproval: .yellow
        case .off, .standby: .gray
        case .denied: .red
        }
    }
}
