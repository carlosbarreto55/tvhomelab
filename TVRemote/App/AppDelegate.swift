import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model: RemoteModel
    private var window: NSWindow!
    private var keyMonitor: Any?

    init(model: RemoteModel? = nil) {
        self.model = model ?? RemoteModel()
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make()
        model.start()
        window = makeWindow()
        model.onKeepsOnTopChange = { [weak self] on in self?.applyKeepsOnTop(on) }
        applyKeepsOnTop(model.keepsOnTop)
        watchKeys()
        showWindow()
    }

    /// The keyboard works as the remote in the remote window, except for
    /// menu shortcuts and while a text field is being edited.
    private func watchKeys() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, event.window === self.window, self.model.route == .remote,
                      event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                      !(self.window.firstResponder is NSText),
                      let key = KeyboardShortcuts.key(keyCode: event.keyCode,
                                                      characters: event.charactersIgnoringModifiers)
                else { return event }
                self.model.press(key)
                return nil
            }
        }
    }

    /// The app keeps running in the Dock when the window closes.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    private func showWindow() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    private func applyKeepsOnTop(_ on: Bool) {
        window?.level = on ? .floating : .normal
    }

    /// A small window whose title bar holds the SwiftUI header: transparent,
    /// no title, and an empty unified toolbar so it is as tall as the header
    /// with the window buttons centered in it.
    private func makeWindow() -> NSWindow {
        let hosting = NSHostingController(rootView: RemoteView(model: model))
        hosting.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: hosting)
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.title = "Controle TV"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbar = NSToolbar(identifier: "remote")
        window.toolbarStyle = .unified
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("RemoteWindow")
        if !window.setFrameUsingName("RemoteWindow") {
            window.center()
        }
        return window
    }
}
