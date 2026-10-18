## Why

The proof of concept (`tv.py`, `wol.py`) showed that the Samsung TV in the living room (UN50BU8000GXZD, 2022, Tizen) can be paired, controlled and turned on from the Mac over the local network, without the official apps or any cloud. Running Python scripts from a terminal is not a remote control, though. A small native Mac app turns the same protocol into something usable: one click on the Dock, press the buttons.

## What Changes

- New macOS app, built with SwiftUI, that lives in the Dock (a regular app with a Dock icon, not a menu bar app). Clicking the Dock icon shows the remote window, and clicking it again while the window is in front hides it.
- Right-clicking the Dock icon gives quick actions without opening the window: the TV's status, "Ligar TV" or "Desligar TV", "Volume +", "Volume −" and "Mudo".
- The remote window follows HomeView's panel look: a header with the TV's name and a "…" menu, the remote in the middle, and a footer with a colored status dot and text.
- The remote has power, input source, a directional pad with OK, back, home, volume up and down, mute, and channel up and down. Volume, channel and arrow buttons repeat while held. The keyboard works too: arrows, Return, Esc or Delete for back, and keys for home, volume and mute.
- One power button: it turns the TV on with Wake-on-LAN when it is off or in standby, and sends the power key when it is on.
- The app knows whether the TV is on, in standby or off, and keeps the footer and the Dock menu up to date.
- First-run setup inside the window: the TV's IP address. The app reads the TV's name, model and MAC address from the TV itself, then pairs. The TV shows "Allow this device?", and the token it hands out is stored in the macOS Keychain. Settings can be changed later from the "…" menu, and the TV can be forgotten.
- A "Manter na frente" option keeps the remote window above other windows.
- New Xcode project (generated from a XcodeGen spec) with unit tests, and a Makefile, like HomeView.

Out of scope for this change: the phone remote, opening at login, text input to the TV, launching TV apps, more than one TV, network discovery (SSDP), and any access from outside the home network.

## Capabilities

### New Capabilities
- `dock-app`: the app's presence in the Dock, the remote window and how the Dock icon shows and hides it, the Dock icon's quick action menu, keeping the window in front, and quitting.
- `tv-pairing`: first-run setup with the TV's address, reading the TV's identity, pairing with the TV's prompt, keeping the token in the Keychain, changing settings and forgetting the TV.
- `remote-control`: the remote's buttons and keyboard shortcuts, sending keys over the TV's remote control channel, the connection's lifecycle, and the status shown in the footer.
- `tv-power`: telling whether the TV is on, in standby or off, turning it on with Wake-on-LAN and turning it off with the power key.

### Modified Capabilities
<!-- None: this is the first change in the project. -->

## Impact

- New code: a SwiftUI macOS app target and a unit test target in `tvhomelab/`, plus `project.yml` for XcodeGen and a `Makefile`. The Python scripts stay as the reference proof of concept.
- No third-party dependencies: URLSession WebSocket for the remote channel, BSD sockets for the magic packet, Security for the Keychain.
- System integration: the macOS Keychain, the Local Network privacy prompt (the app talks to the TV at 192.168.1.6 and broadcasts to the local network), and the Dock.
- TV: uses only the documented local interfaces the official apps use (ports 8001 and 8002, and Wake-on-LAN). No TV settings are changed. The TV lists the app as "TVRemote Mac" among its connected devices.
- Build: full Xcode at `/Applications/Xcode.app` and XcodeGen, as for HomeView.
