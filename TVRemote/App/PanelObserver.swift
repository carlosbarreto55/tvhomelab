import AppKit
import SwiftUI

/// Reports when the panel hosting this view becomes visible or hidden,
/// keeps it under the menu bar icon, and hands key presses in it to
/// `onKey` while no text field is being edited.
///
/// `MenuBarExtra(.window)` keeps its SwiftUI view alive between openings, so
/// `onAppear`/`onDisappear` do not mark each open and close. The window's
/// occlusion state does.
struct PanelObserver: NSViewRepresentable {
    let onChange: (Bool) -> Void
    /// Returns whether it handled the key.
    let onKey: (_ keyCode: UInt16, _ characters: String?) -> Bool

    func makeNSView(context: Context) -> ObservingView {
        ObservingView(onChange: onChange, onKey: onKey)
    }

    func updateNSView(_ view: ObservingView, context: Context) {
        view.onChange = onChange
        view.onKey = onKey
    }

    final class ObservingView: NSView {
        var onChange: (Bool) -> Void
        var onKey: (UInt16, String?) -> Bool
        private var observations: [NSObjectProtocol] = []
        private var keyMonitor: Any?
        private var isVisible: Bool?

        init(onChange: @escaping (Bool) -> Void, onKey: @escaping (UInt16, String?) -> Bool) {
            self.onChange = onChange
            self.onKey = onKey
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            observations.forEach(NotificationCenter.default.removeObserver)
            observations = []
            guard let window else { return }
            let center = NotificationCenter.default
            observations.append(center.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            })
            // MenuBarExtra centers the panel under the icon each time it opens
            // or changes size; put it back where it belongs.
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
                observations.append(center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.placeWindow() }
                })
            }
            report()
        }

        override func removeFromSuperview() {
            stopWatchingKeys()
            super.removeFromSuperview()
        }

        private func watchKeys() {
            guard keyMonitor == nil else { return }
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                let keyCode = event.keyCode
                let characters = event.charactersIgnoringModifiers
                let plain = event.modifierFlags.intersection([.command, .control, .option]).isEmpty
                let handled = MainActor.assumeIsolated { () -> Bool in
                    guard let self, let window = self.window, event.window === window, plain,
                          !(window.firstResponder is NSText)
                    else { return false }
                    return self.onKey(keyCode, characters)
                }
                return handled ? nil : event
            }
        }

        private func stopWatchingKeys() {
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
            keyMonitor = nil
        }

        /// Top-left corner at the menu bar icon's bottom-right corner.
        private func placeWindow() {
            guard let window, let icon = MenuBarPanel.iconFrame(),
                  let screen = window.screen ?? NSScreen.main
            else { return }
            let origin = MenuBarPanel.panelOrigin(panelSize: window.frame.size, iconFrame: icon,
                                                  screenFrame: screen.visibleFrame)
            if window.frame.origin != origin {
                window.setFrameOrigin(origin)
            }
        }

        private func report() {
            guard let window else { return }
            placeWindow()
            let visible = window.occlusionState.contains(.visible)
            guard visible != isVisible else { return }
            isVisible = visible
            if visible { watchKeys() } else { stopWatchingKeys() }
            onChange(visible)
        }
    }
}
