# Standing near the yard

I used one unanchored test player standing on asphalt at the engine house and then on the station side. The server loaded ten original templates from the checked version 6105 model file into temporary storage for this test. The test used the converted map, the same factory scripts and the same cameras for both fleets. It compares the train models under the same conditions. The player and server agreed on the player's position within a tenth of a stud at each check.

## While trains were arriving

The yard camera recorded the first 3.5 seconds of each spawn. Each build has 40 windows across both player positions. FPS uses the combined frame count and combined duration. The slow-frame counts use strict thresholds. Server times are Heartbeat intervals.

| Metric | Original | Converted | Change |
|---|---:|---:|---:|
| Client frames | 7,096 | 7,550 | +6.4% |
| Client seconds | 139.78 | 139.84 | +0.0% |
| Client FPS | 50.76 | 53.99 | +6.4% |
| p95, ms | 21.81 | 20.28 | -7.0% |
| p99, ms | 30.00 | 23.90 | -20.4% |
| Longest frame, ms | 91.53 | 53.01 | -42.1% |
| Frames over 32 ms | 58 | 21 | -63.8% |
| Frames over 50 ms | 15 | 2 | -86.7% |
| Frames over 100 ms | 0 | 0 | — |
| Server intervals | 7,131 | 7,584 | +6.4% |
| Server p95, ms | 22.02 | 20.74 | -5.8% |
| Server p99, ms | 30.98 | 24.56 | -20.7% |
| Longest server interval, ms | 105.19 | 61.23 | -41.8% |
| Server intervals over 32 ms | 68 | 22 | -67.6% |
| Server intervals over 50 ms | 20 | 2 | -90.0% |
| Mean factory time, ms | 501.8 | 351.7 | -29.9% |

## With all ten spawned

For each player position the readings below average the two tests of each fleet. Each row shows the original and then the converted value. The yard and engine cameras use the same settings as the clean build comparison. The third is a fixed view from a standing player's height, aimed toward the tracks. That view differs by location. The server measured physics separately for four seconds.

| Position | Camera | FPS | p95, ms | Draw calls | Triangles | CPU, ms | GPU, ms |
|---|---|---:|---:|---:|---:|---:|---:|
| Both positions | Yard | 50.67 → 53.36 | 21.30 → 20.11 | 4,843.5 → 4,509.8 | 4,958,592.0 → 4,177,272.8 | 17.30 → 16.25 | 4.39 → 3.10 |
| By the engine house | Yard | 49.25 → 52.35 | 21.94 → 20.48 | 4,843.5 → 4,507.5 | 4,958,417.5 → 4,176,181.5 | 17.86 → 16.72 | 5.60 → 4.98 |
| By the engine house | Engine house | 58.99 → 60.30 | 18.33 → 17.65 | 2,166.5 → 1,976.5 | 2,430,166.5 → 1,856,614.0 | 14.79 → 13.89 | 3.30 → 2.76 |
| By the engine house | Standing view | 57.38 → 59.74 | 18.75 → 18.07 | 1,645.5 → 1,484.0 | 3,105,396.5 → 2,645,699.0 | 15.18 → 14.41 | 3.40 → 2.93 |
| By the station | Yard | 52.09 → 54.38 | 20.67 → 19.73 | 4,843.5 → 4,512.0 | 4,958,766.5 → 4,178,364.0 | 16.75 → 15.77 | 3.17 → 1.23 |
| By the station | Engine house | 60.02 → 60.00 | 17.61 → 17.50 | 2,164.5 → 1,970.0 | 2,431,733.5 → 1,849,836.5 | 13.40 → 12.55 | 0.77 → 0.69 |
| By the station | Standing view | 59.99 → 59.99 | 17.46 → 17.45 | 1,410.0 → 1,334.0 | 1,555,651.0 → 1,143,056.5 | 13.61 → 12.96 | 2.11 → 0.77 |

## Every run

These are the yard camera readings. The player stood in both locations with Roblox’s default physics ownership. The ownership count includes distinct assembly roots assigned to the player at the end of the observation. The moving count is the client’s during the yard view. The client received geometry for seven of ten trains. The three at Paradise had no local parts.

| Site | Run | Fleet | FPS | p95, ms | Calls | Triangles | Moving | Owned roots | Physics, ms |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|
| By the engine house | 1 | Original | 48.91 | 22.25 | 4,849 | 4,958,038 | 379 | 181 | 0.650 |
| By the engine house | 2 | Converted | 52.01 | 20.46 | 4,508 | 4,175,975 | 29 | 181 | 0.673 |
| By the engine house | 3 | Converted | 52.69 | 20.51 | 4,507 | 4,176,388 | 29 | 181 | 0.657 |
| By the engine house | 4 | Original | 49.60 | 21.63 | 4,838 | 4,958,797 | 29 | 181 | 0.689 |
| By the station | 1 | Converted | 54.65 | 19.73 | 4,509 | 4,175,839 | 29 | 242 | 0.521 |
| By the station | 2 | Original | 50.59 | 21.30 | 4,845 | 4,959,184 | 411 | 242 | 0.629 |
| By the station | 3 | Original | 53.58 | 20.03 | 4,842 | 4,958,349 | 29 | 242 | 0.729 |
| By the station | 4 | Converted | 54.10 | 19.73 | 4,515 | 4,180,889 | 29 | 242 | 0.562 |

## Which spawns caused delays

Each row combines four 3.5-second intervals per build, two at each player position. The previous models remain loaded. The last three trains appear remotely at Paradise. A slow frame in a window can include other work done at the same time.

| Spawn | Mean factory, ms | FPS | Client p99, ms | Worst frame, ms | Frames over 32 ms | Server intervals over 32 ms |
|---|---:|---:|---:|---:|---:|---:|
| N&amp;W Class J #611 | 1,277.0 → 515.9 | 50.86 → 56.64 | 52.99 → 29.64 | 91.39 → 40.83 | 18 → 3 | 20 → 7 |
| SRC 90 Present Day | 640.9 → 444.2 | 49.70 → 53.08 | 32.96 → 24.02 | 46.64 → 29.88 | 7 → 0 | 9 → 0 |
| Hourly Coaches | 897.2 → 590.8 | 48.49 → 52.97 | 40.07 → 35.93 | 91.53 → 53.01 | 21 → 13 | 22 → 10 |
| Half Hourly Coaches | 573.7 → 499.9 | 50.50 → 54.20 | 25.95 → 23.53 | 56.30 → 35.48 | 4 → 3 | 8 → 3 |
| Santa Fe Coaches | 558.1 → 489.5 | 50.69 → 53.40 | 23.23 → 21.65 | 51.94 → 32.47 | 3 → 1 | 4 → 1 |
| BoxCar Freight Set | 39.0 → 37.9 | 51.56 → 53.54 | 21.80 → 21.46 | 26.94 → 22.42 | 0 → 0 | 0 → 0 |
| Mixed Freight Set | 503.2 → 434.3 | 50.93 → 53.75 | 24.46 → 23.45 | 33.61 → 27.67 | 1 → 0 | 1 → 0 |
| Empty FlatCar Freight Set Paradise | 40.4 → 38.0 | 51.29 → 54.04 | 22.73 → 21.18 | 36.37 → 33.64 | 3 → 1 | 3 → 1 |
| Mixed Freight Set Paradise | 449.1 → 428.7 | 51.68 → 54.12 | 21.83 → 20.76 | 25.46 → 23.53 | 0 → 0 | 0 → 0 |
| FlatCar Freight Set Paradise | 39.5 → 37.8 | 51.94 → 54.15 | 21.23 → 20.54 | 34.17 → 23.17 | 1 → 0 | 1 → 0 |

The three distant spawns still ran on the server. Their client frames include rendering the loaded yard. Factory time includes creation and registration spread over several frames.

This single-player Studio test used cached content. The converted static trains were present throughout. Results do not predict rates on a mobile client or on a public server.

[Per-spawn CSV](standing-spawns.csv) · [Per-view CSV](standing-views.csv) · [Raw samples](../../benchmarks/mesh/standing.json) · [Benchmark guide](../../benchmarks/mesh/README.md) · [Clean sessions](RECHECKS.md) · [Train report](REPORT.md)
