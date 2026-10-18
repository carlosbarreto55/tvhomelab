import SwiftUI

/// The window's content: header, the setup form or the remote, and the footer.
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
        // The header sits in the (transparent) title bar, next to the window buttons.
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var content: some View {
        switch model.route {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 200)
        case .setup:
            Text("Configurar TV")
                .frame(maxWidth: .infinity, minHeight: 200)
        case .remote:
            Text("Controle")
                .frame(maxWidth: .infinity, minHeight: 420)
        }
    }
}
