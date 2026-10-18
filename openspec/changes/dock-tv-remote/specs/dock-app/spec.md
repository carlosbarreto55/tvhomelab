## ADDED Requirements

### Requirement: Dock app
The app SHALL be a regular macOS app with an icon in the Dock and an entry in the Cmd+Tab app switcher. Its Dock icon SHALL show a remote control. On launch it SHALL open the remote window.

#### Scenario: Launching the app
- **WHEN** the person opens the app from Finder
- **THEN** the app's icon appears in the Dock and the remote window opens

### Requirement: Remote window
The remote window SHALL be a small fixed-size window with the standard close and minimize buttons, no visible title bar, and HomeView's panel layout: a header with the title and a "…" menu button, the content, and, on the remote, a footer with a colored status dot and status text. The header title SHALL be the TV's name ("TV Cadu") on the remote and "Configurar TV" on the setup form. The window SHALL be movable by dragging its background, and SHALL reopen where it was last placed.

#### Scenario: Remote layout
- **WHEN** a TV is paired and the window is open
- **THEN** the window shows the header with "TV Cadu" and the "…" button, the remote's buttons, and the footer with the status

#### Scenario: Window position is remembered
- **WHEN** the person moves the window, quits the app and opens it again
- **THEN** the window opens where it was

### Requirement: Showing and hiding from the Dock
Clicking the Dock icon SHALL show the remote window and bring it to the front when the window is hidden, closed, minimized or behind other apps' windows. Clicking the Dock icon while the app is already active and the remote window is in front SHALL hide the window. Closing the window SHALL hide it without quitting the app.

#### Scenario: Bringing the remote forward
- **WHEN** the remote window is open behind another app's window and the person clicks the Dock icon
- **THEN** the remote window comes to the front and is not hidden

#### Scenario: Hiding with a second click
- **WHEN** the remote window is in front and the person clicks the Dock icon
- **THEN** the remote window hides and the app keeps running with its Dock icon

#### Scenario: Reopening after closing
- **WHEN** the person closes the remote window with its close button or Cmd+W, then clicks the Dock icon
- **THEN** the remote window opens again

### Requirement: Dock quick actions
Right-clicking (or long-pressing) the Dock icon SHALL show, above macOS's own items, a disabled line with the TV's name and status (for example "TV Cadu — Conectada"), then the actions that fit the TV's state: "Desligar TV", "Volume +", "Volume −" and "Mudo" when the TV is on, and "Ligar TV" when it is in standby or off. The actions SHALL work without opening the remote window. When no TV is paired, the menu SHALL offer only "Configurar TV…", which opens the window on the setup form.

#### Scenario: Volume from the Dock
- **WHEN** the TV is on and the person chooses "Volume +" from the Dock icon's menu while the remote window is hidden
- **THEN** the TV's volume goes up one step and the remote window stays hidden

#### Scenario: Turning on from the Dock
- **WHEN** the TV is off and the person opens the Dock icon's menu
- **THEN** the menu shows "TV Cadu — Desligada" and "Ligar TV", and no volume or mute items

#### Scenario: Nothing paired yet
- **WHEN** no TV is paired and the person opens the Dock icon's menu
- **THEN** the menu shows "Configurar TV…", and choosing it opens the window on the setup form

### Requirement: Window menu
The "…" button SHALL open a menu with, in order: "Configurações da TV", a "Manter na frente" item with a checkmark when it is on, and "Sair". "Manter na frente" SHALL keep the remote window above other apps' windows, and SHALL be remembered across launches. "Sair" SHALL close the connection to the TV and quit the app.

#### Scenario: Keeping the remote in front
- **WHEN** the person turns on "Manter na frente" and then clicks another app's window
- **THEN** the remote window stays visible above that window

#### Scenario: Quitting
- **WHEN** the person chooses "Sair" from the "…" menu
- **THEN** the app's process ends and its icon leaves the Dock (unless the person keeps it in the Dock)

### Requirement: Standard menus
The app's menu bar SHALL have the app menu ("Sobre", "Ocultar", "Sair" with Cmd+Q), an "Editar" menu with the standard text editing commands so the address field supports copy and paste, and a "Janela" menu with "Fechar" (Cmd+W) and "Minimizar" (Cmd+M).

#### Scenario: Pasting the address
- **WHEN** the setup form is open and the person presses Cmd+V in the address field
- **THEN** the clipboard text is pasted into the field
