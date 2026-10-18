## ADDED Requirements

### Requirement: Remote buttons
The remote SHALL show, from top to bottom: a power button (left, in red) and an input source button (right); a round directional pad with up, down, left and right arrows and an "OK" button in the middle; "Voltar" and "Início" buttons; and a row with a "VOL" rocker (+ and −), a mute button, and a "CH" rocker (up and down). Each button SHALL send its key once per click: power `KEY_POWER` (see tv-power), source `KEY_SOURCE`, arrows `KEY_UP`/`KEY_DOWN`/`KEY_LEFT`/`KEY_RIGHT`, OK `KEY_ENTER`, "Voltar" `KEY_RETURN`, "Início" `KEY_HOME`, volume `KEY_VOLUP`/`KEY_VOLDOWN`, mute `KEY_MUTE`, channel `KEY_CHUP`/`KEY_CHDOWN`. The arrows, volume and channel buttons SHALL repeat while held. Every button SHALL have a tooltip in Portuguese.

#### Scenario: Volume up
- **WHEN** the TV is on and connected and the person clicks "+" on the VOL rocker
- **THEN** the TV's volume goes up one step

#### Scenario: Holding an arrow
- **WHEN** the person holds the down arrow for two seconds
- **THEN** the TV's selection keeps moving down until the button is released

#### Scenario: Opening the TV's home screen
- **WHEN** the person clicks "Início"
- **THEN** the TV shows its home screen

### Requirement: Buttons follow the TV's state
Every button except power SHALL be disabled (dimmed) while the TV is not on, or while the TV has not allowed access. The power button SHALL be enabled whenever the app can turn the TV on or off.

#### Scenario: TV off
- **WHEN** the TV is off
- **THEN** only the power button is enabled

### Requirement: Keyboard shortcuts
While the remote window is in front, shows the remote, and no text field is being edited, the keyboard SHALL work as the remote: arrow keys send the arrows, Return and Enter send OK, Esc and Delete send "Voltar", H sends "Início", + or = sends volume up, − sends volume down, M sends mute, Page Up and Page Down send channel up and down. Keys held down SHALL repeat. Shortcuts with Cmd, Ctrl or Option SHALL be left to the menus.

#### Scenario: Navigating with the keyboard
- **WHEN** the remote window is in front and the person presses the right arrow key and then Return
- **THEN** the TV moves its selection right and then selects it

#### Scenario: Menu shortcuts still work
- **WHEN** the remote window is in front and the person presses Cmd+H
- **THEN** the app hides and no key is sent to the TV

### Requirement: Remote control channel
The app SHALL send keys over the TV's TLS remote control channel `wss://ADDRESS:8002/api/v2/channels/samsung.remote.control` with the app name and the saved token, accepting the TV's self-signed certificate for the TV's address only. The app SHALL open the channel when the TV is on and the window is shown, keep it open while the window is shown, and close it when the TV leaves the "on" state, and one minute after the window is hidden. A key pressed while the channel is closed SHALL open it first. When sending fails, the app SHALL reopen the channel and send the key once more.

#### Scenario: First key after a while
- **WHEN** the window was hidden for over a minute and the person chooses "Mudo" from the Dock icon's menu
- **THEN** the app opens the channel without the TV asking for permission and the TV mutes

#### Scenario: Channel dropped by the TV
- **WHEN** the TV closed the channel and the person clicks "+" on the VOL rocker
- **THEN** the app reopens the channel and the volume goes up

### Requirement: Status footer
The footer SHALL show a dot and a text for the TV's state: "Procurando a TV…" (yellow) before the first check, "Desligada" (gray), "Em espera" (gray), "Ligando…" (yellow) after a power-on request, "Conectando…" (yellow), "Permita o acesso na TV" (yellow) while the TV shows its prompt, "Conectada" (green), and "A TV não permitiu o acesso" (red) with a "Tentar de novo" button after the TV refused or nobody answered. "Tentar de novo" SHALL open the channel again, which shows the TV's prompt again. The footer SHALL also show the TV's model in small secondary text.

#### Scenario: Connected
- **WHEN** the TV is on and the channel is open
- **THEN** the footer shows a green dot and "Conectada"

#### Scenario: Retrying after a refusal
- **WHEN** the footer says "A TV não permitiu o acesso" and the person presses "Tentar de novo" and then "Permitir" on the TV
- **THEN** the footer says "Conectada" and the buttons are enabled
