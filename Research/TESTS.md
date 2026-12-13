# Parked capability protocol

Record head unit model/software, iOS version and connection type. Use owned local audio and modest volume. Pair through ordinary Ford/iOS settings first.

| Test | Procedure | Pass criterion |
|---|---|---|
| T01 | Start playback with ASCII title | Exact text visible |
| T02 | Change artist field | Receiver updates artist |
| T03 | Publish 10 distinct titles without changing file, at least 5 seconds apart | Record visible successes and latency |
| T04 | Try left/right/up arrows, then ASCII fallback | Record glyph support |
| T05 | Publish length test | Record maximum visible length and truncation |
| T06 | Toggle artwork and publish | Observe any image; no assumption |
| T07 | Change artwork/title without track change | Observe actual refresh |
| T08 | Lock iPhone during playback | Record behavior; no live GPS in this release |
| T09 | Disconnect/reconnect using normal controls | Record audio and metadata recovery |
| T10 | Stop and clear | Normal media use returns |

The app log confirms local publication only, not reception. Photograph the screen while parked if desired. No raw vehicle traffic, video injection or camera manipulation. Do not use this build as driving guidance.

## Future research, not implemented
- Official iOS MediaPlayer and MapKit documentation.
- Bluetooth AVRCP optional cover art.
- SmartDeviceLink support depends on exact SYNC model, transport, policy and application registration.
- Full map and parked video require a separately validated display path and safety controls.
