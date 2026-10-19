import SwiftUI

/// The panel under the menu bar icon: header, the setup form or the remote,
/// and the footer.
struct RemoteView: View {
    let model: RemoteModel

    var body: some View {
        VStack(spacing: 0) {
            RemoteHeader(model: model)
            Divider()
            content
            if model.route == .remote {
                Divider()
                RemoteFooter(model: model)
            }
        }
        .frame(width: 300)
        .background {
            PanelObserver(onChange: model.windowVisibilityChanged, onKey: handleKey)
        }
    }

    /// The keyboard works as the remote; Esc closes the panel elsewhere.
    private func handleKey(_ keyCode: UInt16, _ characters: String?) -> Bool {
        if model.route == .remote, let key = KeyboardShortcuts.key(keyCode: keyCode, characters: characters) {
            model.press(key)
            return true
        }
        if keyCode == 53 { // Esc
            MenuBarPanel.close()
            return true
        }
        return false
    }

    @ViewBuilder
    private var content: some View {
        switch model.route {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 200)
        case .setup:
            SetupView(model: model)
        case .remote:
            RemotePad(model: model)
        }
    }
}
