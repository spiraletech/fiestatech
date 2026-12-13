# Ford LINK research — 2026-12-12
Ford's base 2019 Fiesta originally offered AppLink but Ford now states that SYNC AppLink is discontinued. Local transport behavior remains unknown.
- https://www.ford.com/support/how-tos/sync/applink/why-can-i-no-longer-use-sync-applink
- https://smartdevicelink.com/en/guides/iOS/getting-started/sdk-configuration/ — published iAP protocol identifiers, declared in project.yml for discovery; no actual SDL SDK session.
- https://developer.apple.com/documentation/externalaccessory/eaaccessorymanager/connectedaccessories — OS-provided accessory enumeration.
- https://developer.apple.com/documentation/externalaccessory/eaaccessory/protocolstrings — protocol list may be empty before authentication.
- https://developer.ford.com/infotainment/in-vehicle-apps — manufacturer registration and approval.
Decision gate: record exact head unit and protocol observations. If supported, evaluate documented non-media SDL registration and display capabilities on emulator before any vehicle session. If unavailable, evaluate supported hardware retrofit. No spoofed app IDs, policy bypass, vehicle bus writes, or media metadata bridge.
