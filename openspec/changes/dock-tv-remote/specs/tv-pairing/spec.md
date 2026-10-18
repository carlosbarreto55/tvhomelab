## ADDED Requirements

### Requirement: First-run setup
When no TV is saved, the window SHALL show a "Configurar TV" form instead of the remote, with the text "Digite o endereço IP da TV. Ela precisa estar ligada e na mesma rede deste Mac.", an "Endereço" field prefilled with 192.168.1.6, the hint "Na TV: Configurações › Geral › Rede › Status da rede", and a "Conectar" button that is the default action (Return). "Conectar" SHALL first read the TV's identity from `http://ADDRESS:8001/api/v2/` and then pair. Only when pairing succeeds SHALL the app save the TV and show the remote.

#### Scenario: Pairing for the first time
- **WHEN** the TV is on, the person presses "Conectar" with 192.168.1.6, and chooses "Permitir" on the TV
- **THEN** the TV is saved, the window shows the remote with "TV Cadu" in the header, and the footer says "Conectada"

#### Scenario: Waiting for the TV's prompt
- **WHEN** the person presses "Conectar" and the TV is showing its "Allow this device?" prompt
- **THEN** the form shows a progress indicator with "Se a TV perguntar, escolha Permitir.", and the field and "Conectar" are disabled

#### Scenario: Nobody answers the prompt
- **WHEN** the person presses "Conectar" and nobody answers the TV's prompt before the TV gives up
- **THEN** the form shows "Ninguém respondeu ao pedido na TV a tempo. Tente de novo e escolha Permitir na TV.", and nothing is saved

#### Scenario: Access refused on the TV
- **WHEN** the person chooses "Negar" on the TV's prompt
- **THEN** the form shows "A TV recusou o acesso. Tente de novo e escolha Permitir na TV.", and nothing is saved

#### Scenario: No TV at that address
- **WHEN** the person enters 192.168.1.250, where no device answers, and presses "Conectar"
- **THEN** within 5 seconds the form shows "Nenhuma TV respondeu em 192.168.1.250. Confira o endereço e se a TV está ligada.", and nothing is saved

#### Scenario: TV in standby
- **WHEN** the TV at the address reports that it is in standby
- **THEN** the form shows "A TV está em espera. Ligue a TV e tente de novo.", and nothing is saved

#### Scenario: Remote channel fails
- **WHEN** the TV's identity was read but its remote control channel cannot be opened (for example macOS denied local network access)
- **THEN** the form shows "Não foi possível conectar ao controle da TV. Se o macOS perguntou sobre a rede local, permita o acesso em Ajustes do Sistema › Privacidade e Segurança › Rede Local.", and nothing is saved

### Requirement: TV identity
The app SHALL take the TV's name, model and MAC address from the TV's device information (`device.name`, `device.modelName`, `device.wifiMac`) and SHALL NOT ask the person for them. When later device information reports a different name, model or MAC address, the app SHALL update the saved ones.

#### Scenario: Name from the TV
- **WHEN** pairing succeeds with the TV named "TV Cadu"
- **THEN** the header shows "TV Cadu" and the saved settings hold its model and MAC address

### Requirement: Token storage
The app SHALL pair under the name "TVRemote Mac", so the TV lists it under that name. The token the TV hands out SHALL be stored only in the macOS Keychain; the address, name, model and MAC address SHALL be stored in the app's preferences. The token SHALL NOT be written to any file, preference or log. When the TV hands out a new token on a later connection, the app SHALL replace the saved one.

#### Scenario: Restarting the app
- **WHEN** the TV is paired, the person quits the app and opens it again while the TV is on
- **THEN** the remote connects without the TV asking for permission again

#### Scenario: Token stays out of preferences
- **WHEN** the TV is paired
- **THEN** the token is in the Keychain under the app's entry, and is not in the app's preferences file or in the system log

### Requirement: Changing or forgetting the TV
"Configurações da TV" SHALL show the same form with the saved address, plus a "Cancelar" button (Esc) that returns to the remote without changes, and an "Esquecer TV" button. "Conectar" SHALL pair again the same way, reusing the saved token when the address is unchanged. "Esquecer TV" SHALL close the connection, remove the token from the Keychain and the TV from preferences, and leave the setup form open with no "Cancelar" button.

#### Scenario: Cancelling
- **WHEN** the person opens "Configurações da TV" and presses "Cancelar"
- **THEN** the window shows the remote again and nothing changed

#### Scenario: Forgetting the TV
- **WHEN** the person presses "Esquecer TV"
- **THEN** the Keychain entry and the saved TV are removed, and the window shows the first-run form

#### Scenario: Revoked on the TV
- **WHEN** the person removed "TVRemote Mac" from the TV's device list and the app connects with its old token
- **THEN** the TV asks for permission again, and the footer says "Permita o acesso na TV" until the person answers
