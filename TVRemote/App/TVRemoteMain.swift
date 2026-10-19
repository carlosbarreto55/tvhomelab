import SwiftUI

/// Lives in the menu bar only (`LSUIElement`): the remote is a panel under
/// the menu bar icon, like HomeView's.
@main
struct TVRemoteApp: App {
    @State private var model: RemoteModel

    init() {
        let model = RemoteModel()
        model.start()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        MenuBarExtra("Controle TV", systemImage: "tv") {
            RemoteView(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}
