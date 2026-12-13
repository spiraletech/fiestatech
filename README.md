# FIESTATECH — R01 GENESIS

Experimental native iOS communication laboratory for a legacy Ford SYNC display. The observed starting point is EtherPlayer's successful song metadata display on the owner's 2019 Fiesta. Exact head unit and supported profiles are not yet confirmed.

## R01
- Import and play an audio file selected by the user.
- Publish custom title, artist and optional test artwork via public Now Playing APIs.
- Test repeated updates during the same track, character limits and Unicode.
- Simulated navigation only; no live navigation or video in R01.
- Inspect the iOS audio route and record observations locally.

All tests are parked-only. No vehicle firmware changes, CAN traffic, camera override, interlock bypass or private iOS APIs. Stop playback and restore normal media operation when finished.

## Build
Install Xcode and XcodeGen, run `xcodegen generate`, open FiestaTech.xcodeproj, select your iPhone and configure your own signing team. CI builds an unsigned device app packaged as an IPA; it must be signed with your existing sideload workflow. No Apple credentials are stored here.

## Status
Experimental branch; source is not a verified build or a vehicle-compatibility claim. See [test protocol](Research/TESTS.md).
