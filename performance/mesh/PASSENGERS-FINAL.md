# Passenger recheck with server ownership

A Studio player occupied the same ordinary seat in the two passenger sets. No. 90 picked up the linked cars and ran at notch three through the bend. The server retained network ownership. The client used the regular first-person camera, a 70° field of view and quality level 21. The measurements include scenery, the train and the avatar.

This series ran with the revised passenger script and staged coach registration. [Earlier passenger tests](PASSENGERS.md) used the same geometry and weight distribution.

## View from the seat

Each number is the median of the runs for the named coach. Triangle counts, draw calls and speed use each run’s median. FPS divides recorded frames by elapsed frame time. The frame-time columns summarize the 95th percentile and worst frame within each run. The before and after views must agree within five degrees. The two train speeds must match within 3%.

### Cherry Crest

Car 4 of 7. 2 paired comparisons, 5,620 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.09°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.47 | 21.52 | +0.2% |
| FPS | 60.00 | 60.00 | 0.0% |
| 95th percentile frame (ms) | 18.81 | 18.54 | -1.4% |
| Worst frame (ms) | 22.40 | 22.37 | -0.2% |
| Frames over 32 ms | 0.0 | 0.0 | — |
| Scene triangles | 831,999 | 641,530 | -22.9% |
| Draw calls | 923 | 876 | -5.1% |
| Seat movement (studs RMS) | 0.01965 | 0.01331 | -32.3% |
| Avatar movement (studs RMS) | 0.02010 | 0.01348 | -32.9% |
| Camera movement (studs RMS) | 0.02063 | 0.01352 | -34.4% |
| Server car motion (studs/s RMS) | 2.305 | 0.639 | -72.3% |
| Server physics (ms) | 5.351 | 4.647 | -13.2% |

### Walnut Hollow

Car 5 of 9. 2 paired comparisons, 5,609 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.03°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.50 | 21.54 | +0.2% |
| FPS | 60.00 | 60.00 | 0.0% |
| 95th percentile frame (ms) | 18.88 | 18.66 | -1.2% |
| Worst frame (ms) | 27.35 | 21.47 | -21.5% |
| Frames over 32 ms | 0.5 | 0.0 | -100.0% |
| Scene triangles | 900,424 | 680,638 | -24.4% |
| Draw calls | 994 | 940 | -5.5% |
| Seat movement (studs RMS) | 0.03722 | 0.01538 | -58.7% |
| Avatar movement (studs RMS) | 0.03827 | 0.01565 | -59.1% |
| Camera movement (studs RMS) | 0.03957 | 0.01590 | -59.8% |
| Server car motion (studs/s RMS) | 2.340 | 0.644 | -72.5% |
| Server physics (ms) | 5.787 | 5.199 | -10.1% |

## Occupied stop checks

Each row keeps the original in the left column even when the converted train ran first. Travel is the greatest displacement in studs after commanding zero speed, up to the end of the stop window. Travel comparisons require both ends to start within 3% between builds and at least 80% of target speed. A dash means the speeds did not match.

| Pair | Seat | First run | Engine travel | Rear travel | Rear change | Settled |
|---|---|---|---:|---:|---:|---:|
| 1 | Cherry Crest | Original | 4.201 → 4.294 | 17.363 → 17.753 | +0.390 | Yes → Yes |
| 2 | Walnut Hollow | Converted | 4.206 → 4.222 | 21.217 → 20.838 | -0.379 | Yes → Yes |
| 3 | Cherry Crest | Converted | 4.201 → 4.282 | 17.497 → 17.112 | -0.385 | Yes → Yes |
| 4 | Walnut Hollow | Original | 4.234 → 4.229 | 19.647 → 20.460 | +0.813 | Yes → Yes |

## Reading the results

For every client frame, the fixture measures the lateral and vertical offset from the local track center. It compares that offset with the midpoint between samples 125 milliseconds before and after it. The table gives the time-weighted root mean square of that difference. It is a short-term displacement in studs. Camera motion is influenced by camera behavior, avatar animation, network interpolation and frame timing. It cannot measure comfort directly.

The server motion metric instead measures the combined sideways and vertical velocity at the car probes. Both measures exclude normal forward movement. Server physics includes other activity in the private Studio run. Results can differ with other drivers, passengers, devices or graphics settings.

All 8 occupied rides retained the passenger and all couplers through the bend. 0 runs did not settle inside the 12-second stop check. The rows include those runs because the motion window had already ended.

[Every ride](passengers-final.csv) · [Raw runs](../../benchmarks/mesh/passengers-final.json) · [Camera sampler](../../benchmarks/mesh/PassengerView.luau) · [Server fixture](../../benchmarks/mesh/PassengerRide.luau) · [Unoccupied rides](RIDES.md)
