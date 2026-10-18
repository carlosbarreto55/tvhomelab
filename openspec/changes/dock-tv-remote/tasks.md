Each subtask is exactly one commit, using Conventional Commits with the message shown after it. The commit holds the subtask's code, its tests, and this file with the subtask's box ticked. Commits must build and pass the unit tests (from 1.3 on). A problem found later is fixed in its own `fix(...)` commit, not by amending an earlier one.

## 1. Project setup

- [x] 1.1 Write `project.yml` (XcodeGen): app target `TVRemote` (macOS 14, bundle id `com.carloseduardo.TVRemote`, display name "Controle TV", `NSLocalNetworkUsageDescription` in pt-BR, `NSPrincipalClass`, partial `Info.plist` with `NSAllowsLocalNetworking`, no sandbox, no hardened runtime, ad-hoc signing), test target `TVRemoteTests` hosted in the app — commit: `build: add XcodeGen project spec`
- [x] 1.2 Add a `Makefile` with `generate`, `build`, `test`, `run` and `clean` using `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` — commit: `build: add Makefile for command-line builds`
- [x] 1.3 Minimal AppKit-lifecycle app (`@main` + `AppDelegate`) that shows one placeholder SwiftUI window, has a Dock icon, does not quit when the window closes, and an empty test that passes — commit: `feat(app): add Dock app shell with placeholder window`

## 2. TV protocol core (unit tested)

- [x] 2.1 `RemoteKey` and `TVMessage`: key press JSON, channel URL with base64 app name and token, greeting parsing (connect with and without token, unauthorized, timeOut, other); tests — commit: `feat(tv): encode keys and parse the TV's greeting`
- [x] 2.2 `DeviceInfo` parsing (name, model, wifiMac, PowerState on/standby/missing) and `HTTPDeviceInfoFetcher`; tests with a recorded response from the real TV (MAC replaced by a fake one) — commit: `feat(tv): read the TV's device information`
- [x] 2.3 `MACAddress` parsing, `WakeOnLAN` magic packet, subnet broadcast choice from interfaces, and the UDP sender; tests for the packet bytes and the broadcast choice — commit: `feat(tv): turn the TV on with Wake-on-LAN`
- [x] 2.4 `RemoteConnection` protocol and `TVSocket` (URLSession WebSocket, trust for the TV's host only, 45 s watchdog, greeting outcome, receive loop, close) — commit: `feat(tv): open the TV's remote control channel`
- [ ] 2.5 Spike: pair the app's `TVSocket` with the real TV and send `KEY_VOLUP`/`KEY_VOLDOWN` from a temporary debug button; record in `docs/verification.md` whether ATS or TLS needed anything beyond the design, then remove the debug button — commit: `test(tv): verify pairing and keys against the real TV`

## 3. Settings storage (unit tested)

- [ ] 3.1 `KeychainStore` for the token (save, read, delete) with tests on a test-only service name — commit: `feat(storage): keep the pairing token in the Keychain`
- [ ] 3.2 `TVSettings` and `TVSettingsStore` (UserDefaults for host, MAC, name, model and "Manter na frente"; Keychain for the token; save identity without touching the token; forget); tests with an isolated defaults suite — commit: `feat(storage): persist the TV settings`

## 4. Remote model (unit tested with fakes)

- [ ] 4.1 `RemoteModel` skeleton with injectable fetcher, connection factory, waker, store and `Timing`; routes (`loading`, `setup`, `remote`) on start; `RemoteStatus` derived from power, link and waking; tests — commit: `feat(model): add remote model with routes and status`
- [ ] 4.2 Pairing: `pair(host:)` reads device info, handles standby/unreachable, opens the channel, saves settings and token only on success, maps outcomes to the spec's messages; change settings, cancel, forget; tests for every scenario — commit: `feat(model): pair with the TV from the setup form`
- [ ] 4.3 Power state polling (1/3/15 s, two misses before off, identity updates) and connection lifecycle (auto-connect while visible and on, shared connect task, 10 s backoff, sticky denied with retry, 2 s approval hint, idle close 60 s after hiding); tests — commit: `feat(model): follow the TV's power state and connection`
- [ ] 4.4 Keys and power: `press(key)` with reconnect-and-retry once, `turnOn` (Wake-on-LAN, waking up to 40 s), `turnOff` (`KEY_POWER`, standby, 8 s grace); tests — commit: `feat(model): send keys and turn the TV on and off`

## 5. Interface

- [ ] 5.1 Window chrome: hidden title bar, unified empty toolbar, 52 pt header with the title and the "…" menu ("Configurações da TV", "Manter na frente", "Sair"), footer with status dot, text, "Tentar de novo" and model; frame autosave; floating level — commit: `feat(ui): add remote window header, menu and footer`
- [ ] 5.2 Setup form ("Configurar TV", address prefilled, hint, progress while pairing, error messages, "Conectar"/"Cancelar"/"Esquecer TV") — commit: `feat(ui): add the TV setup form`
- [ ] 5.3 Remote pad: key styles, power and source, directional pad with OK, "Voltar"/"Início", VOL and CH rockers, mute; repeat while held; tooltips; disabled states — commit: `feat(ui): add the remote control pad`
- [ ] 5.4 `KeyboardShortcuts` mapping with tests, and the key monitor in the delegate (only in the remote route, no Cmd/Ctrl/Option, not while editing text) — commit: `feat(ui): control the TV from the keyboard`
- [ ] 5.5 Standard menus (app, "Editar", "Janela") — commit: `feat(app): add the standard app menus`

## 6. Dock integration

- [ ] 6.1 Dock icon click: show and bring forward, or hide when already active and in front (activation-time check); closing hides; window visibility reported to the model through occlusion changes — commit: `feat(dock): show and hide the remote from the Dock icon`
- [ ] 6.2 Dock icon menu: status line, "Ligar TV"/"Desligar TV", "Volume +", "Volume −", "Mudo", or "Configurar TV…" when nothing is paired — commit: `feat(dock): add quick actions to the Dock icon menu`
- [ ] 6.3 App icon: `Scripts/make-icon.swift` draws the icon, and the generated `AppIcon` asset catalog is committed — commit: `feat(app): add the app icon`

## 7. Docs and verification

- [ ] 7.1 `README.md`: what it is, ground rules, requirements, build and run, first launch (Local Network and Keychain prompts), using it (table), how it works, privacy, uninstalling — commit: `docs: add README`
- [ ] 7.2 Manual verification against the real TV following every spec scenario that needs the TV or the Dock; results written to `docs/verification.md` — commit: `test: record manual verification against the TV`
