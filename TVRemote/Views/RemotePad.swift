import SwiftUI

/// The remote's buttons.
struct RemotePad: View {
    let model: RemoteModel

    var body: some View {
        let keysEnabled = model.canSendKeys
        VStack(spacing: 22) {
            HStack {
                Button { model.press(.power) } label: {
                    Image(systemName: "power")
                }
                .buttonStyle(KeyStyle(tint: .red))
                .help(model.power == .on ? "Desligar" : "Ligar")
                .disabled(!model.canTogglePower)
                Spacer()
                Button { model.press(.source) } label: {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                }
                .buttonStyle(KeyStyle())
                .help("Fonte")
                .disabled(!keysEnabled)
            }

            DirectionalPad(press: model.press)
                .disabled(!keysEnabled)

            HStack(spacing: 12) {
                Button { model.press(.back) } label: {
                    Label("Voltar", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(KeyStyle(shape: .capsule, size: 36))
                .help("Voltar (Esc)")
                Button { model.press(.home) } label: {
                    Label("Início", systemImage: "house")
                }
                .buttonStyle(KeyStyle(shape: .capsule, size: 36))
                .help("Início (H)")
            }
            .disabled(!keysEnabled)

            HStack {
                Rocker(label: "VOL",
                       up: ("plus", "Aumentar volume (+)", { model.press(.volumeUp) }),
                       down: ("minus", "Diminuir volume (−)", { model.press(.volumeDown) }))
                Spacer()
                Button { model.press(.mute) } label: {
                    Image(systemName: "speaker.slash")
                }
                .buttonStyle(KeyStyle())
                .help("Mudo (M)")
                Spacer()
                Rocker(label: "CH",
                       up: ("chevron.up", "Próximo canal (Page Up)", { model.press(.channelUp) }),
                       down: ("chevron.down", "Canal anterior (Page Down)", { model.press(.channelDown) }))
            }
            .padding(.horizontal, 8)
            .disabled(!keysEnabled)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
    }
}

/// The round pad: four arrows around OK.
struct DirectionalPad: View {
    let press: (RemoteKey) -> Void

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.primary.opacity(0.06))
            Circle()
                .strokeBorder(Color.primary.opacity(0.08))
            arrow("chevron.up", .up, help: "Para cima").offset(y: -62)
            arrow("chevron.down", .down, help: "Para baixo").offset(y: 62)
            arrow("chevron.left", .left, help: "Para a esquerda").offset(x: -62)
            arrow("chevron.right", .right, help: "Para a direita").offset(x: 62)
            Button { press(.enter) } label: {
                Text("OK")
                    .font(.system(size: 15, weight: .semibold))
            }
            .buttonStyle(KeyStyle(size: 68))
            .help("OK (Return)")
        }
        .frame(width: 180, height: 180)
    }

    private func arrow(_ symbol: String, _ key: RemoteKey, help: String) -> some View {
        Button { press(key) } label: {
            Image(systemName: symbol)
        }
        .buttonStyle(ArrowKeyStyle())
        .buttonRepeatBehavior(.enabled)
        .help("\(help) (setas)")
    }
}

/// A vertical rocker like VOL and CH on the TV's remote; both ends repeat while held.
struct Rocker: View {
    typealias End = (symbol: String, help: String, action: () -> Void)

    let label: String
    let up: End
    let down: End
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        VStack(spacing: 0) {
            end(up)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .opacity(isEnabled ? 1 : 0.35)
            end(down)
        }
        .padding(.vertical, 4)
        .frame(width: 52)
        .background(Capsule().fill(Color.primary.opacity(0.06)))
    }

    private func end(_ end: End) -> some View {
        Button(action: end.action) {
            Image(systemName: end.symbol)
        }
        .buttonStyle(ArrowKeyStyle(size: 44))
        .buttonRepeatBehavior(.enabled)
        .help(end.help)
    }
}
