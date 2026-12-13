# FIESTATECH — R01.1 GPS

GPS-only native iPhone research app for a legacy Ford SYNC display. Replaces the previous media laboratory per owner direction. No song import, audio playback, Now Playing metadata, album artwork, or background audio.

## Implemented
- Foreground Core Location GPS with permission, accuracy and freshness checks.
- Destination search and automotive route calculation using MapKit.
- Route map, distance, estimated travel time and ordered maneuver preview.
- Factory-sized text preview with manual step selection (parked only).
- Explicit dashboard transport status: not connected. No receiver compatibility claimed.

This is a route-planning and display-research prototype, not a turn-by-turn guidance replacement. The preview is manual, not matched to live route progress. Internet is required for destination search and route calculation. Use established navigation for actual driving.

## Factory display research
The prior EtherPlayer observation established media metadata only. It did not establish a GPS interface. No media transport will be used in this revision. Investigate Ford AppLink/SmartDeviceLink native navigation capabilities once the exact head unit and authorization requirements are verified; no firmware edits, raw vehicle commands, or camera/interlock overrides.

## Build
Install Xcode and XcodeGen, run `xcodegen generate`, open FiestaTech.xcodeproj and configure signing. CI produces an unsigned device IPA for the existing sideload workflow.
