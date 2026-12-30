# Strasburg Railroad streaming test

This page covers the first pass, before the stock migration. See the [fleet report](FLEET.md) and [fleet dashboard](fleet.html) for the later measurements with trains.

[Interactive comparison](index.html) · [44 playtest views](route-comparison.csv) · [Five longer samples](first-five.csv) · [Editor measurements](editor-views.csv)

## What the numbers measure

The first comparison uses a pair of Studio playtests with the updated non-train code. Both use the same two replacement scenery displays present at the time of testing. The streamed run had 58,974 Workspace descendants in Edit, the unstreamed run had 58,975. Other editors were active, so there is a one-instance difference. No train was spawned during the timed sweeps. The separate admin loader stayed disabled in both runs. The comparison primarily measures streaming. An original runtime baseline for the entire code change does not exist.

The viewport was 1296 × 764, field of view 70°, Roblox Studio play quality 21, single player. Each location used four fixed directions. After requesting streaming and moving the character, the test waited 1.4 seconds at each location and 0.45 seconds per direction before sampling RenderStepped for at least 1.05 seconds. FPS uses frames divided by elapsed time, near a 60 FPS cap. Stats scene counts are medians across frames. CPU, GPU, physics and heartbeat are separate timing counters and must not be summed. P95 and worst in the table average the 44 individual view statistics. Short windows are useful for comparisons and sensitive to noise.

| Per-view metric | Off | On | Change |
|---|---:|---:|---:|
| FPS | 57.24 | 60.03 | +4.86% |
| Median frame ms | 17.59 | 16.62 | -5.5% |
| P95 frame ms | 18.83 | 17.44 | -7.38% |
| Worst frame ms | 20.25 | 19.87 | -1.86% |
| Draw calls | 1,257.55 | 731.48 | -41.83% |
| Triangles | 1,847,419.36 | 1,042,569.8 | -43.57% |
| Render CPU ms | 13.11 | 10.17 | -22.42% |
| Render GPU ms | 1.77 | 1.09 | -38.4% |
| Physics ms | 0.39 | 0.31 | -20.36% |
| Heartbeat ms | 0.22 | 0.18 | -18.94% |
| Workspace count | 59,572.52 | 20,164.5 | -66.15% |
| Studio memory MB | 8,325.24 | 7,860.13 | -5.59% |
| Instance count | 310,740.7 | 271,191.59 | -12.73% |
| Primitives | 151,128 | 122,644.7 | -18.85% |
| Moving primitives | 325.11 | 65.98 | -79.71% |
| Received KB/s | 11.97 | 4.44 | -62.92% |
| Sent KB/s | 0.48 | 1.29 | +166.12% |

### Eight slowest original directions in the matched playtest

| Location | Direction | FPS off → on | Draw calls off → on | Triangles off → on |
|---|---|---:|---:|---:|
| spawn | -X | 40.74 → 59.36 | 4,792 → 1,464 | 7,469,202 → 2,261,336 |
| station | -X | 44.26 → 59.98 | 4,419 → 1,524 | 7,268,580 → 4,083,304 |
| Leamans | +X | 44.48 → 60.06 | 1,898 → 1,114 | 1,555,979 → 739,150 |
| turntable | -X | 45.14 → 60.04 | 3,765 → 1,490 | 6,610,586 → 1,602,595 |
| Esbenshade | +X | 48.31 → 60.12 | 2,926 → 1,272 | 4,037,236 → 582,438 |
| engines | -X | 49.31 → 59.96 | 3,374 → 1,102 | 3,671,463 → 1,016,037 |
| freight | -X | 52.15 → 59.99 | 3,228 → 1,061 | 3,586,907 → 1,070,920 |
| gift shop | -X | 52.26 → 60.02 | 489 → 376 | 1,544,076 → 1,285,699 |

14 directions gained more than 1 FPS. 0 lost more than 1 FPS. 6 had more draw calls with streaming, and 0 rendered more triangles. The slowest individual sampled frame was 57.91 ms off and 51.93 ms on.

### Server and network

The two 120-heartbeat server samples showed median physics time of 1.14 → 1.16 ms and heartbeat time of 1.68 → 1.58 ms. These readings include only one player. They provide no evidence of how a populated server with moving trains will perform.

Memory is total Studio-reported usage. It includes the development environment and is sensitive to other processes inside Studio and caching. The network rates are short snapshots in settled views. Streaming sends data during travel and returns, which the settled-view samples exclude. Do not infer total bandwidth, time to join or mobile memory savings from these counters.

### Cross-checks and caveats

- In the earlier five-view pair, measured for 2.5 seconds per view, average FPS rose from 50.59 to 59.99. Draw calls fell from 2,950 to 1,488. Average triangles fell from 5.32M to 3.31M. Spawn facing −X was 40.59 → 60 FPS. Location order and warm caches affect how much scenery remains loaded, especially at spawn.
- In the original unstreamed editor sweep and its repeat, average non-UI, non-shadow draw calls increased from 766.8 to 807.4 and triangles from 953,556 to 1,000,646. Editor quality was automatic. Terrain and visibility shifted. These editor results do not establish a geometry improvement. A discarded repeat returned identical counters for all directions. The separate shadow-only approximation re-enabled 3,395 bush shadow flags and 72 active light shadows in one playtest. It did not restore the exact old scene, and there was no consistent isolated FPS benefit.
- An SRC 90 spawn during a separate gameplay test produced a 48.71 ms maximum frame in the interval containing the click before the model appeared. Over the following 326 frames the median was 16.50 ms and P95 was 18.55 ms. This was one observation with a test client and the unchanged engine. It has no corresponding original-spawner baseline.
- The raw directory includes earlier runs with different map revisions. The dashboard uses gridOff2 and gridOn2. The first five use noStream and streamOn. The editor samples use views and afterViews. Every sweep preserves the camera position on completion.
