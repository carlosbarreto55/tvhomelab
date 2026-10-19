/// The keyboard as a remote, while the panel is open on the remote.
enum KeyboardShortcuts {
    /// The remote key for a key press, or `nil` to let the press through.
    static func key(keyCode: UInt16, characters: String?) -> RemoteKey? {
        switch keyCode {
        case 126: return .up
        case 125: return .down
        case 123: return .left
        case 124: return .right
        case 36, 76: return .enter          // Return, keypad Enter
        case 53, 51: return .back           // Esc, Delete
        case 116: return .channelUp         // Page Up
        case 121: return .channelDown       // Page Down
        default: break
        }
        switch characters?.lowercased() {
        case "h": return .home
        case "m": return .mute
        case "+", "=": return .volumeUp
        case "-", "−": return .volumeDown
        default: return nil
        }
    }
}
