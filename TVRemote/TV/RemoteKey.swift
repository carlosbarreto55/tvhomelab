/// The remote control keys the app sends, with the codes the TV expects.
enum RemoteKey: String, CaseIterable {
    case power = "KEY_POWER"
    case home = "KEY_HOME"
    case back = "KEY_RETURN"
    case source = "KEY_SOURCE"
    case up = "KEY_UP"
    case down = "KEY_DOWN"
    case left = "KEY_LEFT"
    case right = "KEY_RIGHT"
    case enter = "KEY_ENTER"
    case volumeUp = "KEY_VOLUP"
    case volumeDown = "KEY_VOLDOWN"
    case mute = "KEY_MUTE"
    case channelUp = "KEY_CHUP"
    case channelDown = "KEY_CHDOWN"
}
