## ADDED Requirements

### Requirement: Menu bar app
The app SHALL live in the menu bar only (`LSUIElement`): no Dock icon, no entry in the Cmd+Tab app switcher, and no window at launch. Its menu bar icon SHALL show a TV.

#### Scenario: Launching the app
- **WHEN** the person opens the app from Finder
- **THEN** a TV icon appears in the menu bar, no icon appears in the Dock, and no window opens

### Requirement: Remote panel
The remote SHALL be a fixed-width panel below the menu bar icon, laid out like HomeView's: a header with the title and a "…" menu button, the content, and, on the remote, a footer with a colored status dot and status text. The header title SHALL be the TV's name ("TV Cadu") on the remote and "Configurar TV" on the setup form. The panel's top-left corner SHALL be at the icon's bottom-right corner, moved left only as much as needed to stay on screen.

#### Scenario: Remote layout
- **WHEN** a TV is paired and the panel is open
- **THEN** the panel shows the header with "TV Cadu" and the "…" button, the remote's buttons, and the footer with the status

#### Scenario: Icon near the right edge
- **WHEN** the menu bar icon is too close to the screen's right edge for the panel to fit to its right
- **THEN** the panel moves left just enough to stay on screen

### Requirement: Opening and closing the panel
Clicking the menu bar icon SHALL open the panel, and clicking it again SHALL close it. Clicking anywhere outside the panel SHALL close it. Esc SHALL close it except on the remote, where Esc is the "Voltar" key, and while a text field is being edited.

#### Scenario: Opening the remote
- **WHEN** the person clicks the TV icon in the menu bar
- **THEN** the panel opens below the icon on the remote, or on the setup form when no TV is paired

#### Scenario: Closing with a click elsewhere
- **WHEN** the panel is open and the person clicks another app's window
- **THEN** the panel closes and the app keeps running in the menu bar

### Requirement: Panel menu
The "…" button SHALL open a menu with, in order: "Configurações da TV" and "Sair". "Sair" SHALL close the connection to the TV and quit the app.

#### Scenario: Quitting
- **WHEN** the person chooses "Sair" from the "…" menu
- **THEN** the app's process ends and its icon leaves the menu bar

### Requirement: Text editing
The setup form's address field SHALL support the standard text editing shortcuts (Cmd+X, Cmd+C, Cmd+V, Cmd+A, Cmd+Z).

#### Scenario: Pasting the address
- **WHEN** the setup form is open and the person presses Cmd+V in the address field
- **THEN** the clipboard text is pasted into the field
