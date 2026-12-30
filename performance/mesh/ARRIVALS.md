# Frame delays when trains arrive

I placed the camera above the yard and recorded the time between frames while the server spawned ten trains. Then I removed the trains and repeated the same sequence. The original fleet ran first and last, with two converted fleets in the middle. All four runs used the same Studio session, map, spawn code and camera.

The viewport was 1296 × 764 at Level21, with a 70° field of view and streaming enabled. Each reading spans 3.5 seconds from the start of the factory call. Calls were at least 4.25 seconds apart. The client used its estimate of server time. Frames are assigned by their end time, so a frame at either boundary can move into or out of the reading.

## All arrivals

Each column combines 20 windows. FPS uses frame count divided by elapsed frame time. Counts include only frames strictly over the threshold. Time in slow frames includes their full duration. Percentiles use the nearest rank in the combined sample.

| Measurement | Part-built | Converted | Change |
|---|---:|---:|---:|
| Client frames | 3,832 | 4,070 | +6.2% |
| Client duration, s | 69.97 | 69.96 | -0.0% |
| Client FPS | 54.77 | 58.17 | +6.2% |
| Client p95, ms | 19.91 | 18.47 | -7.2% |
| Client p99, ms | 28.52 | 21.53 | -24.5% |
| Longest client frame, ms | 89.81 | 87.63 | -2.4% |
| Client frames over 32 ms | 33 | 11 | -66.7% |
| Client frames over 50 ms | 6 | 3 | -50.0% |
| Client frames over 100 ms | 0 | 0 | — |
| Time in client frames over 32 ms, ms | 1,566.8 | 519.5 | -66.8% |
| Server interval p95, ms | 20.05 | 18.98 | -5.3% |
| Server interval p99, ms | 30.95 | 22.07 | -28.7% |
| Longest server interval, ms | 110.56 | 92.67 | -16.2% |
| Server intervals over 32 ms | 35 | 16 | -54.3% |
| Server intervals over 50 ms | 12 | 3 | -75.0% |
| Server intervals over 100 ms | 1 | 0 | -100.0% |
| Mean factory time, ms | 496.1 | 355.0 | -28.4% |

## Test order and individual arrivals

Each order row covers ten calls per version. Each named row pools that step from two sequences per version. Conditions change along the row order because previously spawned trains remain in the yard. An individual row includes the work of the rest of the scene. The last column counts the trials where the client received the model root. A root can arrive even while the train’s geometry is outside the streamed area.

| Spawn | FPS | p99, ms | Worst, ms | Over 32 ms | Over 50 ms | Server over 32 ms | Root seen |
|---|---:|---:|---:|---:|---:|---:|---:|
| Original first | 54.70 → 58.31 | 27.27 → 21.27 | 86.58 → 87.63 | 14 → 5 | 3 → 1 | 15 → 9 | — |
| Converted first | 54.84 → 58.04 | 30.13 → 21.93 | 89.81 → 61.18 | 19 → 6 | 3 → 2 | 20 → 7 | — |
| N&W Class J #611 | 54.72 → 58.57 | 49.57 → 23.96 | 89.81 → 61.18 | 8 → 2 | 3 → 1 | 9 → 4 | 2 → 2 |
| SRC 90 Present Day | 54.13 → 58.62 | 33.10 → 23.24 | 49.83 → 29.39 | 5 → 0 | 0 → 0 | 5 → 1 | 2 → 2 |
| Hourly Coaches | 51.14 → 56.72 | 43.18 → 42.18 | 86.58 → 87.63 | 16 → 6 | 2 → 2 | 13 → 7 | 2 → 2 |
| Half Hourly Coaches | 55.01 → 57.84 | 26.27 → 21.93 | 49.60 → 40.45 | 3 → 2 | 0 → 0 | 5 → 2 | 2 → 2 |
| Santa Fe Coaches | 54.55 → 57.53 | 22.91 → 21.13 | 53.95 → 32.86 | 1 → 1 | 1 → 0 | 3 → 2 | 2 → 2 |
| BoxCar Freight Set | 55.68 → 58.51 | 19.80 → 18.84 | 19.90 → 19.72 | 0 → 0 | 0 → 0 | 0 → 0 | 2 → 2 |
| Mixed Freight Set | 55.09 → 58.17 | 25.03 → 20.49 | 27.73 → 22.63 | 0 → 0 | 0 → 0 | 0 → 0 | 2 → 2 |
| Empty FlatCar Freight Set Paradise | 56.18 → 58.21 | 19.90 → 18.43 | 20.47 → 20.15 | 0 → 0 | 0 → 0 | 0 → 0 | 2 → 2 |
| Mixed Freight Set Paradise | 55.71 → 58.42 | 20.78 → 19.64 | 21.65 → 21.21 | 0 → 0 | 0 → 0 | 0 → 0 | 2 → 2 |
| FlatCar Freight Set Paradise | 55.49 → 59.14 | 21.13 → 18.91 | 24.91 → 19.14 | 0 → 0 | 0 → 0 | 0 → 0 | 2 → 2 |

## Same yard with all ten trains spawned

After each sequence the camera checked the engine house, then the yard. The table uses the yard readings. The server measures physics separately over four seconds. Streaming determines which of the ten models the player receives. Resident counts refer to model roots on the client at the end of the arrival sequence. In a separate [client inventory](../../benchmarks/mesh/finish-geometry.json) with these ten converted trains, the client had all ten roots. Only the seven local trains had BaseParts. The three at Paradise had none.

| Run | Models | Resident | Server parts | FPS | p95, ms | Worst, ms | Triangles | Draws | Physics, ms |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Part-built | 10 | 14,619 | 53.94 | 19.63 | 22.67 | 4,959,145 | 4,842 | 0.739 |
| 2 | Converted | 10 | 7,862 | 56.72 | 18.64 | 19.87 | 4,185,050 | 4,517 | 0.648 |
| 3 | Converted | 10 | 7,862 | 56.74 | 18.69 | 21.68 | 4,184,961 | 4,521 | 0.653 |
| 4 | Part-built | 10 | 14,619 | 53.99 | 19.37 | 20.87 | 4,958,504 | 4,844 | 0.757 |

These runs isolate the two libraries while the converted scenery and both sets of templates remain loaded. They do not measure first-time asset downloads, the menu, permissions or public network latency. Compare with the [clean place comparison](REPORT.md) and [whole catalog spawn checks](SPAWNS.md).

[Per-window CSV](arrivals.csv) · [Raw frame intervals in microseconds](../../benchmarks/mesh/arrivals.json) · [Client fixture](../../benchmarks/mesh/ArrivalClient.luau) · [Server fixture](../../benchmarks/mesh/ArrivalServer.luau) · [Cleanup](../../benchmarks/mesh/ArrivalCleanup.luau)
