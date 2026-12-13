# FIESTATECH — R01.6 PATHFINDER

GPS-only native iPhone research app for a legacy Ford SYNC display. Replaces the previous media laboratory per owner direction. No song import, audio playback, Now Playing metadata, album artwork, or background audio.

## Implemented
- Foreground Core Location GPS with permission, accuracy and freshness checks.
- Destination search and automotive route calculation using MapKit.
- Route map, distance, estimated travel time and ordered maneuver preview.
- Factory-sized text preview with manual step selection (parked only).
- Explicit navigation display status: transmission not implemented. No receiver compatibility claimed.

This is a route-planning and display-research prototype, not a turn-by-turn guidance replacement. The preview is manual, not matched to live route progress. Internet is required for destination search and route calculation. Use established navigation for actual driving.

## Native accessory discovery
R01.2 adds a user-triggered, read-only ExternalAccessory snapshot of the connected iAP accessories, model, firmware and advertised protocol strings. No accessory session is opened. No VIN, serial number or location is included in the shared discovery report. A listed protocol is not evidence of authorization, registration, or screen rendering. Empty results may reflect access restrictions or authentication, not absence of SYNC.

## Factory display research
The prior EtherPlayer observation established media metadata only. It did not establish a GPS interface. No media transport will be used in this revision. Investigate Ford AppLink/SmartDeviceLink native navigation capabilities once the exact head unit and authorization requirements are verified; no firmware edits, raw vehicle commands, or camera/interlock overrides.

## Build
Install Xcode and XcodeGen, run `xcodegen generate`, open FiestaTech.xcodeproj and configure signing. CI produces an unsigned device IPA for the existing sideload workflow.

## AUTOLINK
AUTOLINK originates from the verified R01.2 base. R01.5 combines it with REGISTER. In Shortcuts create a shortcut that receives URLs from the share sheet; pass Shortcut Input (as text) into FiestaTech's Import Maps Destination action. Share a place or directions link from Maps and select the shortcut. Alternatively Copy Link and use the system Paste button in FiestaTech. Short links expand only through recognized provider hosts; some opaque links may still be unsupported. Imported coordinate destinations route automatically after parked confirmation and fresh GPS; place names require selecting the correct result. No address retyping. No mirroring an active route, no live maneuver progress, no Ford display transmission. Routes may differ from the source app.

## R01.5 integration
Combines the independently compiled AUTOLINK and REGISTER experiments. Official SDL 7.6.1, TCP emulator and authorized iAP registration modes, GPS destination handoff via App Intent or paste, and the existing manual route preview. Neither module has been device-validated; no Ford app ID has been issued. No navigation RPCs or media are transmitted. The integrated build corrects the artifact filename mismatch and fails if the IPA is missing, includes a SHA-256 checksum, and checks the IPA archive and version. Main and R01.2 remain unchanged.

## PATHFINDER replay laboratory
A separate pure Swift route-progress engine projects synthetic fixes onto ordered MapKit step geometry. It reports remaining segment and route distance, monotonic progress, uncertainty, stale data, off-route after three consecutive misses, and simulated arrival. An ambiguous branch or implausible jump suppresses output. Replay is parked only, uses no actual motion, and preserves manual preview. Local planar approximation, geometry continuity thresholds and matching heuristics are provisional. No automatic rerouting, real-world navigation, or SYNC guidance is enabled. 17 new regression checks plus 12 AUTOLINK checks are required in CI. R01.5 successful build 49057715085 remains unchanged.
