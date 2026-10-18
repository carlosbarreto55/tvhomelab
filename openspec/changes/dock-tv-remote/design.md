## Context

`tv.py` and `wol.py` proved the protocol against the real TV (Samsung UN50BU8000GXZD, 2022 Tizen, Wi-Fi, 192.168.1.6): pairing over `wss://…:8002` with a token, one JSON message per key, device info on `http://…:8001/api/v2/` (including `PowerState` and `wifiMac`), and Wake-on-LAN to the subnet broadcast turning the TV on in about 4 seconds. This change wraps that in a native macOS app that sits in the Dock. The user's HomeView project (`../home-view`) is the reference for project setup (XcodeGen, Makefile, ad-hoc signing, Keychain store, XCTest) and for the panel's look.

## Goals / Non-Goals

**Goals:**
- A Dock app whose icon toggles a small remote window, with quick actions in the Dock icon's menu.
- Pairing once, then never seeing the TV's prompt again, with the token only in the Keychain.
- Reliable on/off: Wake-on-LAN to turn on, `KEY_POWER` to turn off, and a status that follows the real TV.
- No third-party dependencies. Logic testable without the TV.

**Non-Goals:**
- Phone remote, network discovery (SSDP), multiple TVs, opening at login, text input, launching TV apps, notarization or distribution.

## Decisions

### 1. AppKit app lifecycle with SwiftUI views
The app starts from an `@main` type that runs `NSApplication` with an `AppDelegate`, and hosts SwiftUI views in one `NSWindow` through `NSHostingController` (`sizingOptions = .preferredContentSize`, so the window fits the content as it switches between setup and remote).
- Why: the Dock behaviors need `NSApplicationDelegate` hooks (`applicationShouldHandleReopen`, `applicationDockMenu`, `applicationShouldTerminateAfterLastWindowClosed`) and direct control of one window (show, `orderOut`, level). A SwiftUI `App` with a `Window` scene hides the `NSWindow` and adds scene behaviors (Settings menu item, window restoration) that would need working around.
- Alternative: SwiftUI `App` + `@NSApplicationDelegateAdaptor` + finding the window by identifier. Rejected as more fragile for the show/hide toggle.

### 2. Dock click toggles, but never hides on activation
`applicationShouldHandleReopen` shows the window unless the app was already active with the window visible and key before the click. The delegate records the time of `applicationWillBecomeActive`; a reopen within 0.5 s of activation means the click activated the app, so it shows the window instead of hiding it.
- Why: the macOS default only reopens closed windows. A pure toggle would hide the remote when the person clicks the Dock to bring it forward from behind other windows.

### 3. Window chrome: hidden title bar with a unified toolbar
The window is `.titled, .closable, .miniaturizable, .fullSizeContentView` with a transparent title bar, hidden title, and an empty `NSToolbar` in `.unified` style. That makes the title bar 52 pt tall with the traffic lights centered in it, so the SwiftUI header (52 pt, leading inset for the traffic lights) lines up like HomeView's header. `isMovableByWindowBackground`, `isReleasedWhenClosed = false`, and a frame autosave name keep the position. "Manter na frente" sets the window level to `.floating`.

### 4. The TV layer behind small protocols
- `DeviceInfoFetching` → `HTTPDeviceInfoFetcher` (ephemeral `URLSession`, 3 s request timeout) + `DeviceInfo.parse`.
- `RemoteConnection` → `TVSocket` (`URLSessionWebSocketTask`). A per-connection `URLSessionDelegate` accepts the server trust only when the challenge's host is the TV's address. The first message decides the outcome (`ms.channel.connect` with optional token, `ms.channel.unauthorized`, `ms.channel.timeOut`). A 45 s watchdog covers the TV not answering at all. After connecting, a receive loop discards messages and reports when the TV closes the channel.
- `TVWaking` → `WakeOnLAN` (BSD UDP socket with `SO_BROADCAST`). It picks the broadcast address from `getifaddrs` by matching the TV's address against each IPv4 interface's netmask.
- Pure helpers (`TVMessage`, `MACAddress`, the broadcast calculation, `KeyboardShortcuts`) are separate so they can be unit-tested.
- Why: the model can be tested with fakes, never touching the TV, like HomeView's `CameraPlayer` boundary.
- Alternative: Network.framework `NWConnection` for the WebSocket. It needs custom TLS verification blocks and more code than URLSession for the same result. Raw BSD sockets are the simplest way to send a broadcast datagram on macOS.

### 5. App name and token
The app pairs as "TVRemote Mac" (12 characters, so its base64 form has no `=` padding to escape in the URL). It doesn't reuse `tv.py`'s "CarlosRemote" token. The TV lists each client separately, and the app should own its own pairing. The token is stored in the Keychain (service `com.carloseduardo.TVRemote`, account `tv-token`). Address, name, model and MAC are stored in `UserDefaults` (`tv.*` keys). The store mirrors HomeView's `KeychainStore` / `DVRSettingsStore`.

### 6. One `@Observable` model on the main actor
`RemoteModel` owns: route (`loading`, `setup`, `remote`), saved settings, power (`unknown`, `on`, `standby`, `off`), link (`idle`, `connecting`, `awaitingApproval`, `connected`, `denied`), and the waking, pairing and window-visibility flags. The footer status is derived from these.
- Polling: one `Task` loop that calls `refreshPower()` and sleeps 1, 3 or 15 s. The interval is 1 s while waking, 3 s while the window is visible, and 15 s otherwise. Changing state restarts the loop so a new interval applies at once. Hidden-window polling keeps the Dock menu accurate.
- Connecting: while the window is visible and power is `on`, the model opens the channel. Concurrent requests share one in-flight connect `Task`. After a network failure it waits 10 s before trying again, so a TV whose port 8001 answers but 8002 doesn't isn't hammered. `denied` is sticky until "Tentar de novo", so the TV's prompt never reappears on its own.
- Status while connecting: with no saved token it's `awaitingApproval` from the start, since a prompt is certain. With a token it's `connecting`, then becomes `awaitingApproval` if there's no answer within 2 s (a revoked token makes the TV prompt again).
- Sending: `press(key)` ensures the connection, sends, and on failure drops the connection, reconnects and sends once more. When the window is hidden, an idle timer closes the channel after 60 s.
- Power: off after two missed checks if it was on (one miss is enough otherwise). `turnOff` sends `KEY_POWER`, sets `standby`, closes the channel, and ignores "on" reports for 8 s. `turnOn` sends the magic packet, sets `isWaking` with a 40 s deadline, and polls every second.
- Timings live in a `Timing` struct so tests can shrink them, and tests can turn polling off.

### 7. Keyboard
An `NSEvent` local monitor in the delegate handles key-down events in the remote window when the route is `remote`, no Cmd/Ctrl/Option is held, and the first responder is not a text field editor. `KeyboardShortcuts.key(keyCode:characters:)` maps the key to a `RemoteKey`. macOS key repeat gives held-key repeat for free. On-screen buttons use SwiftUI's `buttonRepeatBehavior(.enabled)` (macOS 14) for arrows, volume and channel.

### 8. Visual style
SwiftUI views follow HomeView: a 52 pt header with `.headline` title and `ellipsis.circle` menu (`.borderless`, `.menuIndicator(.hidden)`), dividers, and a 36 pt footer with an 8 pt status dot and `.callout` secondary text. The remote is 300 pt wide. Keys are circles and capsules filled with `Color.primary.opacity(0.09)` (0.22 when pressed), dimmed to 35% when disabled, so they read well in light and dark mode. The directional pad is a 180 pt circle with arrow hit areas and a 68 pt OK button. The app icon is an asset catalog generated once by a small Swift script (`Scripts/make-icon.swift`) that draws an SF Symbol remote on a dark rounded square.

### 9. Project setup
`project.yml` (XcodeGen) has an app target `TVRemote` (bundle id `com.carloseduardo.TVRemote`, display name "Controle TV", macOS 14, ad-hoc signed, not sandboxed, no hardened runtime) and a test target `TVRemoteTests` hosted in the app. `Info.plist` keys come from `INFOPLIST_KEY_*`: `NSLocalNetworkUsageDescription` and `NSPrincipalClass`. A small partial `Info.plist` adds `NSAppTransportSecurity › NSAllowsLocalNetworking` for the plain-HTTP device info and the self-signed WebSocket on the LAN. The Makefile mirrors HomeView's: `generate`, `build`, `test`, `run`, `clean`, with `DEVELOPER_DIR` pointing at the full Xcode.

## Risks / Trade-offs

- [The TV's 8001 endpoint is slow or briefly silent] → Two consecutive misses before "off". 3 s request timeout.
- [ATS or self-signed TLS blocks the WebSocket] → Trust is overridden only for the TV's host, and `NSAllowsLocalNetworking` is set. Verified on the real TV as part of the tasks.
- [Wake-on-LAN over Wi-Fi is unreliable after long deep standby] → Three copies to the subnet broadcast. The footer returns to "Desligada" after 40 s, so the person knows to try again or use the TV's remote.
- [The Dock reopen toggle mis-detects activation] → The 0.5 s window is conservative. Worst case, a click shows instead of hides. Manual check in the verification task.
- [Every ad-hoc rebuild changes the signature, so macOS asks again for Keychain access] → Same as HomeView: choose "Always Allow". Documented in the README.
- [The TV closes idle channels] → The receive loop notices, and the next key reconnects transparently with the token.
- [Token stored in Keychain but tv.py keeps a plain token.txt] → `token.txt` is git-ignored. The app never reads it.

## Open Questions

- None blocking. Whether `KEY_POWER` can also wake the TV from network standby over port 8002 is untested; the app uses Wake-on-LAN for every power-on.
