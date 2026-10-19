## ADDED Requirements

### Requirement: Power state
The app SHALL tell whether the TV is on, in standby or off by reading `http://ADDRESS:8001/api/v2/`: `device.PowerState` "on" (or no PowerState) means on, "standby" means standby, and no answer means off. It SHALL check every 3 seconds while the remote window is shown, every 15 seconds while it is hidden, and every second while waiting for the TV to turn on. Because the TV can be slow to answer, a TV that was on SHALL be considered off only after two checks in a row get no answer.

#### Scenario: TV turned off with its own remote
- **WHEN** the window is shown and the person turns the TV off with the TV's physical remote
- **THEN** within about 10 seconds the footer says "Em espera" or "Desligada" and only the power button is enabled

#### Scenario: One slow answer
- **WHEN** the TV is on and one check gets no answer but the next one does
- **THEN** the footer keeps saying "Conectada"

### Requirement: Turning the TV on
When the TV is in standby or off, the power button and "Ligar TV" SHALL send a Wake-on-LAN magic packet (6 bytes of 0xFF followed by the saved MAC address 16 times) three times to UDP port 9 at the broadcast address of the Mac's network interface that is on the TV's subnet (falling back to 255.255.255.255 when none is). Until the TV reports it is on, or for at most 40 seconds, the app SHALL send the packet again after every check that finds the TV not on, since for about 20 seconds after it is turned off the TV reports standby and ignores the packet, and the footer SHALL say "Ligando…". When no MAC address is saved, turning on SHALL be unavailable.

#### Scenario: Turning on with the power button
- **WHEN** the TV is off and the person clicks the power button
- **THEN** the footer says "Ligando…", the TV turns on, and the footer then says "Conectada" without a prompt on the TV

#### Scenario: Turning on right after turning off
- **WHEN** the TV was turned off a few seconds ago, still reports standby, and the person clicks the power button
- **THEN** the footer says "Ligando…" and the TV turns on once its standby period ends, within 40 seconds

#### Scenario: TV does not wake
- **WHEN** the person clicks the power button but the TV does not answer within 40 seconds
- **THEN** the footer goes back to "Desligada"

### Requirement: Turning the TV off
When the TV is on, the power button and "Desligar TV" SHALL send `KEY_POWER`, then show the TV as in standby, close the channel, and ignore "on" reports for the next 8 seconds while the TV shuts down.

#### Scenario: Turning off with the power button
- **WHEN** the TV is on and the person clicks the power button
- **THEN** the TV turns off and the footer says "Em espera" right away, without flipping back to "Conectada"
