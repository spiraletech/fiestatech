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

## AUTOLINK
CI parser tests: explicit destinations, coordinates, Google places, malformed URLs, spoofed hosts, map center rejection. Device tests pending: Shortcut action discovery after sideload, Apple and Google share links (including short links), GPS permission, ambiguous results, network failure, parked gating. No active session interception.

## R01.5 integration gates
- I01: both source branches have independent successful compile runs (REGISTER 49055648604; AUTOLINK 49055744097). Neither emitted an artifact because of the upload filename mismatch.
- I02: integrated branch reruns all 12 parser tests, compiles and verifies IPA version/archive before upload; check artifact list.
- I03: sideload and test destination import and accessory panel on iPhone while parked.
- I04: test SDL registration with owned emulator. Physical iAP requires a manufacturer-authorized ID; no spoofing or policy bypass.
- I05: changing parked state or entering background stops GPS and the registration session. Confirm manual route preview unaffected by registration failure.
- I06: ensure no navigation display transmission or media path introduced.

## PATHFINDER gates
P01 synthetic segment projection, progression and remaining distance; P02 monotonic jitter handling; P03 duplicate, inaccurate and stale fixes; P04 three consecutive off-route misses; P05 recovery and arrival; P06 reject disconnected geometry, unexpected initial jump and loop ambiguity; P07 interpolation. CI executes 17 checks. Device replay on imported and manually selected routes is pending. No real driving validation or automatic rerouting in this revision.
