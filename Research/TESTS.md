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
