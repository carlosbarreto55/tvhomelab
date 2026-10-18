import SwiftUI

/// "Configurar TV": the TV's address, then pairing.
struct SetupView: View {
    let model: RemoteModel
    @State private var host = ""
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Digite o endereço IP da TV. Ela precisa estar ligada e na mesma rede deste Mac.")
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 4) {
                TextField("Endereço", text: $host, prompt: Text(TVSettings.defaultHost))
                    .textFieldStyle(.roundedBorder)
                    .focused($addressFocused)
                    .disabled(model.isPairing)
                    .onSubmit(connect)
                Text("Na TV: Configurações › Geral › Rede › Status da rede")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if model.isPairing {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Se a TV perguntar, escolha Permitir.")
                }
                .font(.callout)
            } else if let error = model.setupError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                if model.settings != nil {
                    Button("Esquecer TV", role: .destructive) { model.forget() }
                        .disabled(model.isPairing)
                }
                Spacer()
                if model.settings != nil {
                    Button("Cancelar") { model.cancelSetup() }
                        .keyboardShortcut(.cancelAction)
                        .disabled(model.isPairing)
                }
                Button("Conectar", action: connect)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.isPairing || host.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .onAppear {
            host = model.setupHost
            addressFocused = true
        }
    }

    private func connect() {
        Task { await model.pair(host: host) }
    }
}
