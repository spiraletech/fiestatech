# R01.1 GPS-only acceptance criteria

Parked testing only. No media, external display claims or live guidance in this revision.

- G01: location permission allowed, denied and revoked.
- G02: valid fix and weak/stale signal status.
- G03: search for destination and select correct result.
- G04: calculate automotive route and display polyline, total distance and estimated time.
- G05: preview ordered route steps and their planned lengths. No live countdown claim.
- G06: no route, offline network and search errors.
- G07: stop GPS, leave app, or disable parked confirmation; location updates stop and route clears.
- G08: inspect generated app for no background audio entitlement, no MediaPlayer and no music UI.
- G09: verify display transport explicitly disconnected; do not claim car integration.
- G10: build on CI and install signed app on test iPhone.

No tests marked passed until observed. Ford native transport research requires exact head unit and documented capability/registration support. No vehicle bus transmission, safety interlock bypass or firmware changes.

## R01.2 discovery tests
- D01: Inspect with no accessories; expect explicit empty result.
- D02: Pair using normal Bluetooth settings while parked, inspect and record snapshot.
- D03: Connect a data-capable USB cable, inspect again. Compare results.
- D04: Disconnect and rescan; verify snapshot updates.
- D05: Share report; no VIN, serial number, GPS coordinates or destination included.
- D06: No sessions opened, no commands sent, no music transport.

## R01.3 registration gates
- R01: dependency resolves and iOS build passes.
- R02: connect to owned SDL Core emulator with development ID; record ready and HMI.
- R03: stop and reconnect; no duplicate sessions.
- R04: unavailable emulator times out; no false success.
- R05: physical iAP only with authorized FiestaTech ID; observe registration and menu independently.
- R06: background or unpark confirmation stops the session. No media or guidance transmission.
