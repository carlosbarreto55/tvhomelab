import Foundation

/// What a click on the Dock icon does to the remote window.
enum DockClick: Equatable {
    case show
    case hide

    /// A click that activated the app arrives shortly after activation; it
    /// must bring the window forward, never hide it. Only a click while the
    /// app was already active, with the window on screen, hides it.
    static func action(windowOnScreen: Bool, secondsSinceActivation: TimeInterval?) -> DockClick {
        let clickActivatedTheApp = secondsSinceActivation.map { $0 < 0.5 } ?? false
        return windowOnScreen && !clickActivatedTheApp ? .hide : .show
    }
}
