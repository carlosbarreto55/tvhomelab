<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Controle TV app icon">
</p>

<h1 align="center">TV Home Lab</h1>

<p align="center">
  A native macOS menu bar remote for a Samsung Smart TV, over the local network.<br>
  Swift · SwiftUI · AppKit · WebSocket (TLS) · Wake-on-LAN · Keychain · XCTest
</p>

<p align="center">
  <img src="docs/images/remote.png" width="300" alt="The Controle TV remote panel, connected to the TV">
</p>

A personal study project: controlling my own Samsung TV from the Mac over the
home network, using the same local interface the official Samsung apps use.
It is not commercial, it never leaves the local network, and it changes
nothing on the TV (no firmware changes, no bypassing security, no cloud).

It has two parts:

- **`tv.py` and `wol.py`**, the Python proof of concept: pair and send one key,
  and turn the TV on with Wake-on-LAN.
- **Controle TV** (`TVRemote/`), a small native macOS remote that lives in
  the menu bar.

The app's interface is in Brazilian Portuguese.

## Controle TV

Click the TV icon in the menu bar and the remote opens in a panel below it;
click elsewhere, press Esc or click the icon again and it closes.

### Features

- **Lives in the menu bar only.** No Dock icon, no Cmd+Tab entry, no window
  at launch. The panel opens to the right of the menu bar icon and closes
  when you click elsewhere, like HomeView's.
- **A full remote.** Power, input source, a directional pad with OK, "Voltar",
  "Início", volume and channel rockers, and mute. Arrows, volume and channel
  repeat while held.
- **The keyboard works too.** Arrow keys, Return (OK), Esc or Delete
  ("Voltar"), H ("Início"), + and − (volume), M (mute), Page Up and Page Down
  (channel). On the setup form, Esc closes the panel.
- **One power button.** It turns the TV on with Wake-on-LAN when it is off or
  in standby, and sends the power key when it is on.
- **Clear status.** The footer says "Conectada", "Conectando…", "Permita o
  acesso na TV", "Em espera", "Desligada", "Ligando…" or "A TV não permitiu o
  acesso" (with a "Tentar de novo" button), next to the TV's model.
- **Pairs once.** The TV asks "Allow this device?" the first time; the token it
  hands out is kept in the macOS Keychain, so it never asks again.

Out of scope for now: a phone remote, opening at login, typing text on the
TV, launching TV apps, more than one TV, and network discovery.

### Requirements

- macOS 14 (Sonoma) or later. Developed and tested on an Apple silicon Mac
  with macOS 26.
- A 2016-or-later Samsung TV with Tizen on the same network. Developed and
  tested with a **UN50BU8000GXZD** (2022, Crystal UHD BU8000) on Wi-Fi.
- To build: **full Xcode** at `/Applications/Xcode.app` (tested with Xcode
  27) and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
  (`brew install xcodegen`). The Makefile sets `DEVELOPER_DIR` itself, so
  `xcode-select` can keep pointing at the Command Line Tools.

### Build and run

```sh
make generate   # create TVRemote.xcodeproj from project.yml
make build      # build the app into DerivedData/
make test       # run the unit tests
make run        # build and open the app
```

The built app is `DerivedData/Build/Products/Debug/TVRemote.app`; copy it to
`/Applications` and open it; its icon appears in the menu bar. The Xcode project is generated and
not committed; edit `project.yml` and run `make generate` again.

The app is signed to run locally (ad-hoc) and is not sandboxed. It is meant
for personal use and is not notarized.

### First launch

1. Turn the TV on, open the app and click the TV icon in the menu bar. The
   panel shows **Configurar TV**.
2. Check the TV's address (default `192.168.1.6`; on the TV: Configurações ›
   Geral › Rede › Status da rede) and press **Conectar**.
3. macOS asks whether the app may find devices on the local network. Allow it,
   or the app cannot reach the TV (you can change it later in System Settings
   › Privacy & Security › Local Network).
4. The TV asks whether to allow **TVRemote Mac**. Choose **Permitir**. The
   remote appears and the footer says "Conectada".

After a rebuild, macOS may ask whether the new build may use its Keychain
item. Choose **Always Allow**: every ad-hoc build has a new signature.

### Using it

| To | Do |
| --- | --- |
| Show or hide the remote | Click the TV icon in the menu bar; Esc or a click elsewhere closes it. |
| Turn the TV on or off | The red power button. |
| Navigate menus | The directional pad, or the arrow keys and Return. |
| Go back or home | "Voltar" / "Início", or Esc / H. |
| Change the TV's address | "…" › **Configurações da TV**. |
| Unpair | "…" › **Configurações da TV** › **Esquecer TV**. |
| Quit | "…" › **Sair**. |

### How it works

- **Device info.** `http://TV:8001/api/v2/` (no authentication) gives the
  TV's name, model, Wi-Fi MAC address and `PowerState` ("on" or "standby").
  The app reads the MAC address from here instead of asking for it, and polls
  this endpoint for the TV's state: every 3 s while the remote is on screen,
  every 15 s while it is hidden, every second while the TV is turning on. A TV
  that was on counts as off only after two missed answers in a row.
- **Remote control channel.** A WebSocket over TLS at
  `wss://TV:8002/api/v2/channels/samsung.remote.control?name=<base64 name>`.
  The TV's certificate is self-signed; the app accepts it for the TV's address
  only. The first connection makes the TV ask; its reply carries a token, and
  later connections add `&token=…` and get no prompt (the TV does not send the
  token back on those). Each key is one JSON message
  (`ms.remote.control`, `Click`, `KEY_…`). The channel stays open while the
  remote is on screen and closes a minute after it hides.
- **Turning on.** While the TV is off its port 8002 is closed, so the app
  sends a Wake-on-LAN magic packet (6 × `0xFF`, then the MAC address 16 times)
  three times to UDP port 9 at the broadcast address of the Mac's network the
  TV is on. For about 20 s after it is turned off the TV still reports
  standby and ignores the packet (its port 8002 accepts connections but never
  greets), so the app sends the packet again after every check until the TV
  is on, for up to 40 s. If it does not wake, turn on Configurações › Geral › Rede ›
  Configurações avançadas › **Ligar com celular** on the TV.
- **Storage.** Address, name, model and MAC address in the app's
  preferences; the token in the Keychain (service `com.carloseduardo.TVRemote`).
- **Structure.** A SwiftUI `MenuBarExtra` (window style, `LSUIElement`) holds
  the panel, placed and watched the same way as HomeView's; one `@Observable` `RemoteModel` holds the state and
  talks to the TV through small protocols (`DeviceInfoFetching`,
  `RemoteConnection`, `TVWaking`), so it is unit-tested with fakes.

### Project layout

```
TVRemote/
  App/              main, menu bar panel placement and visibility, keyboard
  TV/               keys, messages, device info, WebSocket channel, Wake-on-LAN
  Storage/          Keychain and settings stores
  Model/            RemoteModel and the footer status
  Views/            panel header and footer, setup form, remote pad
  Assets.xcassets/  the app icon (drawn by Scripts/make-icon.swift)
TVRemoteTests/      unit tests (XCTest)
docs/               verification against the real TV
openspec/           the change proposal, design, specs and tasks
tv.py, wol.py       the Python proof of concept
project.yml         XcodeGen project spec
```

### Development

- `make test` runs the unit tests. They cover the message format, device info
  parsing, the magic packet and broadcast address, the Keychain and settings
  stores, pairing, power state, the connection's lifecycle, keys, the panel's
  placement under the menu bar icon and the keyboard. They never contact the TV.
- `TEST_RUNNER_RENDER_DIR=/tmp/render make test` also renders the panel's
  screens to PNG files, to check layouts without opening the app. Menus and
  text fields appear as placeholders in these renders.
- Logs: `/usr/bin/log stream --info --predicate 'subsystem == "com.carloseduardo.TVRemote"'`.
- Things that need the real TV or the menu bar are checked by hand; the results
  are in [`docs/verification.md`](docs/verification.md).
- The work is planned with [OpenSpec](https://github.com/Fission-AI/OpenSpec)
  (see [Planning artifacts](#planning-artifacts)). Commits follow Conventional
  Commits.

### Uninstalling

1. Quit the app ("…" › **Sair**) and delete it.
2. Remove the saved token and preferences:

   ```sh
   security delete-generic-password -s com.carloseduardo.TVRemote
   defaults delete com.carloseduardo.TVRemote
   ```

3. On the TV, remove **TVRemote Mac** from the list of connected devices
   (Configurações › Geral › Gerenciador de dispositivos externos ›
   Gerenciador de conexão de dispositivos).

## Planning artifacts

The app was planned spec-first with OpenSpec, in the change
[`openspec/changes/dock-tv-remote/`](openspec/changes/dock-tv-remote/):

| Artifact | What it holds |
| --- | --- |
| [`proposal.md`](openspec/changes/dock-tv-remote/proposal.md) | Why the app exists, what it changes and what is out of scope. |
| [`design.md`](openspec/changes/dock-tv-remote/design.md) | Technical decisions: lifecycle, the TV layer behind protocols, the model, keyboard, visual style, risks. |
| [`specs/`](openspec/changes/dock-tv-remote/specs/) | Requirements and scenarios for [the app shell](openspec/changes/dock-tv-remote/specs/dock-app/spec.md), [pairing](openspec/changes/dock-tv-remote/specs/tv-pairing/spec.md), [the remote](openspec/changes/dock-tv-remote/specs/remote-control/spec.md) and [power](openspec/changes/dock-tv-remote/specs/tv-power/spec.md). |
| [`tasks.md`](openspec/changes/dock-tv-remote/tasks.md) | The implementation checklist, one commit per task group. |
| [`docs/verification.md`](docs/verification.md) | What was checked by hand against the real TV, and the results. |

The app started out in the Dock and later moved to the menu bar. The specs
describe the menu bar app; the proposal, design and tasks still tell the
original Dock plan.

## The Python proof of concept

```sh
pip3 install websocket-client
python3 tv.py            # first run: choose Permitir on the TV; volume goes up
python3 tv.py KEY_MUTE   # later runs use the saved token.txt (git-ignored)
python3 wol.py           # turn the TV on from standby
```

Set `TV_IP` in `tv.py` and the MAC address in `wol.py` for your TV (`wol.py`
ships with a placeholder; `wifiMac` in `http://TV:8001/api/v2/` gives the
TV's Wi-Fi MAC address).

## Privacy

- Everything stays on the local network: no account, no cloud service, no
  analytics.
- The pairing token is kept in the Keychain by the app, and in the git-ignored
  `token.txt` by `tv.py`. Anyone with it on the network can control the TV.
- Don't publish the TV's MAC addresses or serial number; crop them out of
  screenshots.

## Disclaimer

Samsung, Tizen and SmartThings are trademarks of their owners. This project
is not affiliated with or endorsed by Samsung. Samsung does not publish
official documentation for this API; it was learned from the open-source
`samsungtvws` and `samsung-tv-ws-api` projects and Home Assistant's Samsung
integration, and checked against my own TV.
