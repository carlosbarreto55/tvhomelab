import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model: RemoteModel
    private var window: NSWindow!
    private var keyMonitor: Any?
    private var visibilityObserver: NSObjectProtocol?
    private var activatedAt: Date?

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
        watchVisibility()
        showWindow()
    }

    /// The model checks the TV more often, and keeps the channel open, while
    /// the window is on screen. Occlusion covers showing, hiding, closing,
    /// minimizing and being completely covered.
    private func watchVisibility() {
        visibilityObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.model.windowVisibilityChanged(self.window.occlusionState.contains(.visible))
            }
        }
    }

    func applicationWillBecomeActive(_ notification: Notification) {
        activatedAt = Date()
    }

    /// Right-click on the Dock icon. Built from the last known state; the
    /// TV is asked again so the next opening is current.
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = DockMenu.make(DockMenu.entries(for: model)) { [weak self] action in
            self?.perform(action)
        }
        Task { await model.refreshPower() }
        return menu
    }

    private func perform(_ action: DockMenu.Action) {
        switch action {
        case .setup: showWindow()
        case .turnOn: model.turnOn()
        case .turnOff: Task { await model.turnOff() }
        case .key(let key): model.press(key)
        }
    }

    /// The keyboard works as the remote in the remote window, except for
    /// menu shortcuts and while a text field is being edited.
    private func watchKeys() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let eventWindow = event.window
            let keyCode = event.keyCode
            let characters = event.charactersIgnoringModifiers
            let plain = event.modifierFlags.intersection([.command, .control, .option]).isEmpty
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let self, plain, eventWindow === self.window, self.model.route == .remote,
                      !(self.window.firstResponder is NSText),
                      let key = KeyboardShortcuts.key(keyCode: keyCode, characters: characters)
                else { return false }
                self.model.press(key)
                return true
            }
            return handled ? nil : event
        }
    }

    /// The app keeps running in the Dock when the window closes.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// A click on the Dock icon: show and bring the window forward, or hide
    /// it when it is already in front.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let onScreen = window.isVisible && !window.isMiniaturized
        switch DockClick.action(windowOnScreen: onScreen,
                                secondsSinceActivation: activatedAt.map { Date().timeIntervalSince($0) }) {
        case .show: showWindow()
        case .hide: window.orderOut(nil)
        }
        return false
    }

    private func showWindow() {
        if window.isMiniaturized { window.deminiaturize(nil) }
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
