# Passenger recheck with automatic ownership

A Studio player occupied the same ordinary seat in the two passenger sets. No. 90 picked up the linked cars and ran at notch three through the bend. At boarding, Roblox resumed automatic physics ownership of the engine and cars. The client used the regular first-person camera, a 70° field of view and quality level 21. The measurements include scenery, the train and the avatar.

This series ran with the revised passenger script and staged coach registration. [Earlier passenger tests](PASSENGERS.md) used the same geometry and weight distribution.

## View from the seat

Each number is the median of the runs for the named coach. Triangle counts, draw calls and speed use each run’s median. FPS divides recorded frames by elapsed frame time. The frame-time columns summarize the 95th percentile and worst frame within each run. The before and after views must agree within five degrees. The two train speeds must match within 3%.

### Cherry Crest

Car 4 of 7. 2 paired comparisons, 5,620 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.09°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.48 | 21.49 | +0.1% |
| FPS | 60.00 | 60.00 | 0.0% |
| 95th percentile frame (ms) | 18.61 | 18.69 | +0.4% |
| Worst frame (ms) | 21.53 | 21.57 | +0.2% |
| Frames over 32 ms | 0.0 | 0.0 | — |
| Scene triangles | 827,240 | 640,272 | -22.6% |
| Draw calls | 924 | 876 | -5.1% |
| Seat movement (studs RMS) | 0.03236 | 0.01391 | -57.0% |
| Avatar movement (studs RMS) | 0.03397 | 0.01416 | -58.3% |
| Camera movement (studs RMS) | 0.03590 | 0.01436 | -60.0% |
| Server car motion (studs/s RMS) | 1.910 | 0.548 | -71.3% |
| Server physics (ms) | 2.059 | 1.522 | -26.1% |

### Walnut Hollow

Car 5 of 9. 2 paired comparisons, 5,609 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.02°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.50 | 21.53 | +0.2% |
| FPS | 60.00 | 60.00 | 0.0% |
| 95th percentile frame (ms) | 18.91 | 18.70 | -1.1% |
| Worst frame (ms) | 22.88 | 22.85 | -0.1% |
| Frames over 32 ms | 0.0 | 0.0 | — |
| Scene triangles | 894,184 | 679,620 | -24.0% |
| Draw calls | 994 | 939 | -5.5% |
| Seat movement (studs RMS) | 0.03900 | 0.01400 | -64.1% |
| Avatar movement (studs RMS) | 0.03998 | 0.01420 | -64.5% |
| Camera movement (studs RMS) | 0.04114 | 0.01440 | -65.0% |
| Server car motion (studs/s RMS) | 2.066 | 0.557 | -73.1% |
| Server physics (ms) | 2.627 | 2.042 | -22.2% |

## Who simulated the train

The fractions show how often the player owned the listed assemblies during server checks on the trip. All cars counts a sample only when every car body belonged to that player. The last column counts changes to the engine or car ownership pattern. One local player rode the train. There was no competing driver on another device.

| Pair | Coach | Build | Checks | Engine | Seat | All cars | Changes |
|---|---|---|---:|---:|---:|---:|---:|
| 1 | Cherry Crest | Original | 594 | 100.0% | 100.0% | 100.0% | 0 |
| 1 | Cherry Crest | Converted | 581 | 100.0% | 100.0% | 100.0% | 0 |
| 2 | Walnut Hollow | Converted | 684 | 100.0% | 100.0% | 100.0% | 0 |
| 2 | Walnut Hollow | Original | 687 | 100.0% | 100.0% | 100.0% | 0 |
| 3 | Cherry Crest | Converted | 582 | 100.0% | 100.0% | 100.0% | 0 |
| 3 | Cherry Crest | Original | 594 | 100.0% | 100.0% | 100.0% | 0 |
| 4 | Walnut Hollow | Original | 685 | 100.0% | 100.0% | 100.0% | 0 |
| 4 | Walnut Hollow | Converted | 687 | 100.0% | 100.0% | 100.0% | 0 |

The server sees updates from client-owned assemblies. Its reported velocities, physics time and sampling frequency can differ from the local simulation. Compare the client's seat and camera motion within this group.

## Occupied stop checks

Each row keeps the original in the left column even when the converted train ran first. Travel is the greatest displacement in studs after commanding zero speed, up to the end of the stop window. Travel comparisons require both ends to start within 3% between builds and at least 80% of target speed. A dash means the speeds did not match.

| Pair | Seat | First run | Engine travel | Rear travel | Rear change | Settled |
|---|---|---|---:|---:|---:|---:|
| 1 | Cherry Crest | Original | — | — | — | No → Yes |
| 2 | Walnut Hollow | Converted | 8.240 → 7.974 | 22.737 → 25.022 | +2.284 | Yes → Yes |
| 3 | Cherry Crest | Converted | 8.396 → 8.364 | 21.527 → 21.628 | +0.100 | No → Yes |
| 4 | Walnut Hollow | Original | 8.269 → 8.175 | 25.287 → 24.109 | -1.178 | Yes → Yes |

## Reading the results

For every client frame, the fixture measures the lateral and vertical offset from the local track center. It compares that offset with the midpoint between samples 125 milliseconds before and after it. The table gives the time-weighted root mean square of that difference. It is a short-term displacement in studs. Camera motion is influenced by camera behavior, avatar animation, network interpolation and frame timing. It cannot measure comfort directly.

The server motion metric instead measures the combined sideways and vertical velocity at the car probes. Both measures exclude normal forward movement. Server physics includes other activity in the private Studio run. Results can differ with other drivers, passengers, devices or graphics settings.

All 8 occupied rides retained the passenger and all couplers through the bend. 2 runs did not settle inside the 12-second stop check. The rows include those runs because the motion window had already ended.

[Every ride](passengers-auto.csv) · [Raw runs](../../benchmarks/mesh/passengers-auto.json) · [Camera sampler](../../benchmarks/mesh/PassengerView.luau) · [Server fixture](../../benchmarks/mesh/PassengerRide.luau) · [Unoccupied rides](RIDES.md)
