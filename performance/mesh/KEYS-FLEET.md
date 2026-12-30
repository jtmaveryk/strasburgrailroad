# H and B in every occupied cab

I sat the Studio test player in all 69 selectable locomotives, one at a time. Each run used the production driver panel, controller and keyboard listener. I pressed H, tapped B, released H and tapped B again, with about 0.4 seconds between inputs. Both the driver and server recorded transitions independently.

- H started and stopped 65 whistles and 4 horns.
- B started and stopped 56 swinging bells and 9 audio bells. The 4 cabs with muted bell references ignored B.
- The client recorded 276 input events. The server received 268 signal commands and no throttle requests during the sequence. The missing B commands correspond to the muted bells.
- The client observed 143 loaded and playing signal sounds across 34 distinct asset IDs. The playhead advanced on 143 of those sounds.
- Four PRR engines have an extra bell loop beside the one connected to the switch. Only the connected loop played on both sides. The check rejects unexpected playback.
- All test copies released the seat, closed the panel, reset speed and left the registry.

## How to interpret the tests

The repeated tests routed just the local test copy’s signal sounds through a temporary muted group. The test used playback state, emitter activity, source volume and bell commands. It did not measure perceived loudness or sound quality on another player’s device. The observer removed the group when each run ended. No group or observer is needed in the game.

See the [per-engine CSV](keys-fleet.csv) for all readings and the [raw events](../../benchmarks/mesh/keys-fleet.json) for timestamps. The [five detailed checks](KEYBOARD.md) also cover dismount, typing and overlap with the existing button controls. The [six moving tests](KEYS-MOVING.md) checked power in forward and reverse.

[Observer](../../benchmarks/mesh/SignalSweep.luau) · [Setup](../../benchmarks/mesh/CabStart.luau) · [Cleanup](../../benchmarks/mesh/CabRead.luau) · [Train report](REPORT.md)
