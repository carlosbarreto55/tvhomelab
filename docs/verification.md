# Verification against the real TV

TV: Samsung UN50BU8000GXZD (2022, Tizen), Wi-Fi, 192.168.1.6. Mac: Apple
silicon, macOS 26.6, same /24 network.

## 2.5 Spike: the app's `TVSocket` against the TV (2026-10-18)

Run from a temporary launch-argument hook in `AppDelegate` (instead of a debug
button, so it could run without clicking), removed in the same commit. To test
TLS, ATS and sending without a new prompt on the TV, the spike reused the
pairing made by `tv.py` (app name "CarlosRemote" and its token). Pairing under
the app's own name "TVRemote Mac" is checked in 7.2.

| Check | Result |
| --- | --- |
| `wss://192.168.1.6:8002` with the TV's self-signed certificate | Connected. The per-session trust override for the TV's host was enough. |
| App Transport Security | No ATS error with `NSAllowsLocalNetworking` set; not tried without it. |
| Greeting with a saved token | `ms.channel.connect`, no prompt on the TV. |
| Token in the reply when reconnecting with a token | **None.** The TV only sends a token when it hands out a new one, so the app must keep the saved token and not expect it back on every connection (the model only replaces it when a new one arrives). |
| `KEY_VOLUP`, then `KEY_VOLDOWN` 1 s later, close 0.5 s after the last send | Both sent; the whole run took about 5 s including launch. |

Nothing beyond the design was needed.

The spike was launched from the shell, so macOS attributed its local network
access to the shell; the app's own Local Network prompt is checked in 7.2.
