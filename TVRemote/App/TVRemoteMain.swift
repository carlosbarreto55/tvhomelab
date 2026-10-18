import AppKit

/// Runs the app with an AppKit delegate, which owns the remote window and
/// the Dock icon's behavior (see design.md, decision 1).
@main
enum TVRemoteMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}
