# Riding in the passenger cars

A Studio player occupied the same ordinary seat in the two passenger sets. No. 90 picked up the linked cars and ran at notch three through the bend. The server retained network ownership. The client used the regular first-person camera, a 70° field of view and quality level 21. The measurements include scenery, the train and the avatar.

## View from the seat

Each number is the median of the runs for the named coach. Triangle counts, draw calls and speed use each run’s median. FPS divides recorded frames by elapsed frame time. The frame-time columns summarize the 95th percentile and worst frame within each run. The before and after views must agree within five degrees. The two train speeds must match within 3%.

### Cherry Crest

Car 4 of 7. 2 paired comparisons, 5,519 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.09°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.46 | 21.51 | +0.2% |
| FPS | 58.05 | 59.84 | +3.1% |
| 95th percentile frame (ms) | 19.15 | 18.66 | -2.5% |
| Worst frame (ms) | 27.31 | 27.09 | -0.8% |
| Frames over 32 ms | 0.0 | 0.0 | — |
| Scene triangles | 1,011,768 | 801,169 | -20.8% |
| Draw calls | 1,038 | 1,019 | -1.9% |
| Seat movement (studs RMS) | 0.02535 | 0.01358 | -46.4% |
| Avatar movement (studs RMS) | 0.02605 | 0.01383 | -46.9% |
| Camera movement (studs RMS) | 0.02684 | 0.01394 | -48.0% |
| Server car motion (studs/s RMS) | 2.241 | 0.628 | -72.0% |
| Server physics (ms) | 5.511 | 4.687 | -15.0% |

### Walnut Hollow

Car 5 of 9. 2 paired comparisons, 5,330 frames. Viewport 1296 × 764. Largest mean camera direction difference 0.03°.

| Measurement | Original | Mesh build | Change |
| --- | ---: | ---: | ---: |
| Client speed (studs/s) | 21.52 | 21.54 | +0.1% |
| FPS | 55.61 | 58.42 | +5.1% |
| 95th percentile frame (ms) | 19.97 | 19.06 | -4.5% |
| Worst frame (ms) | 24.95 | 27.42 | +9.9% |
| Frames over 32 ms | 0.0 | 0.5 | — |
| Scene triangles | 1,032,944 | 853,862 | -17.3% |
| Draw calls | 1,136 | 1,136 | 0.0% |
| Seat movement (studs RMS) | 0.04281 | 0.01411 | -67.1% |
| Avatar movement (studs RMS) | 0.04385 | 0.01431 | -67.4% |
| Camera movement (studs RMS) | 0.04505 | 0.01446 | -67.9% |
| Server car motion (studs/s RMS) | 2.348 | 0.634 | -73.0% |
| Server physics (ms) | 6.198 | 5.307 | -14.4% |

## Occupied stop checks

Each row keeps the original in the left column even when the converted train ran first. Travel is the greatest displacement in studs after commanding zero speed, up to the end of the stop window. Travel comparisons require both ends to start within 3% between builds and at least 80% of target speed. A dash means the speeds did not match.

| Pair | Seat | First run | Engine travel | Rear travel | Rear change | Settled |
|---|---|---|---:|---:|---:|---:|
| 1 | Cherry Crest | Original | 4.218 → 4.273 | 17.071 → 17.163 | +0.092 | No → Yes |
| 2 | Walnut Hollow | Converted | 4.188 → 4.214 | 21.273 → 19.680 | -1.592 | Yes → Yes |
| 3 | Cherry Crest | Converted | — | — | — | No → Yes |
| 4 | Walnut Hollow | Original | 4.155 → 4.272 | 21.292 → 19.887 | -1.405 | Yes → Yes |

## Reading the results

For every client frame, the fixture measures the lateral and vertical offset from the local track center. It compares that offset with the midpoint between samples 125 milliseconds before and after it. The table gives the time-weighted root mean square of that difference. It is a short-term displacement in studs. Camera motion is influenced by camera behavior, avatar animation, network interpolation and frame timing. It cannot measure comfort directly.

The server motion metric instead measures the combined sideways and vertical velocity at the car probes. Both measures exclude normal forward movement. Server physics includes other activity in the private Studio run. Results can differ with other drivers, passengers, devices or graphics settings.

All 8 occupied rides retained the passenger and all couplers through the bend. 2 runs did not settle inside the 12-second stop check. The rows include those runs because the motion window had already ended.

[Every ride](passengers.csv) · [Raw runs](../../benchmarks/mesh/passengers.json) · [Camera sampler](../../benchmarks/mesh/PassengerView.luau) · [Server fixture](../../benchmarks/mesh/PassengerRide.luau) · [Unoccupied rides](RIDES.md)
