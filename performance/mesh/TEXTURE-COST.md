# Fine texture detail at a distance

This experiment used the converted train in each view. I recorded the normal view, faded selected details on a disposable client copy and restored them for a third reading. The camera and model stayed in place during each group of three readings.

The test considers just three repeating texture IDs, 319943116, 10371675 and 321649430. The texture must be at least 74% transparent, on an opaque surface at most 15 by 5 studs, outside Glass and Neon. The test does not touch decals, lettering, windows or the underlying paint. In the 83 selectable models 3,147 textures on 619 parts meet these limits.

At 764 pixels tall and a 70° field of view the test keeps every qualifying surface within 200 studs. The threshold increases on larger faces, taller viewports and narrower fields of view. Fading happens in four steps. The trial uses distance and face dimensions to estimate the size a surface would have when facing the camera. Edge-on details appear smaller.

Full framing uses the same 48° camera as the original [render comparison](RENDERING.md). The distant and close views look toward the center of the train from 800 and 65 studs at 70°. A car at one end of a long train can be far from the camera even in the close view. Counts subtract a fresh empty background. The last column checks that the scene came back.

| Train | View | Faded in part | Fully hidden | Calls | Trial | Restored |
|---|---|---:|---:|---:|---:|---:|
| Hourly Coaches | Full | 12 | 286 | 1,042 | 974 | 1,045 |
| Hourly Coaches | Distant | 0 | 302 | 1,040 | 960 | 1,039 |
| Hourly Coaches | Close | 27 | 143 | 432 | 432 | 432 |
| Half Hourly Coaches | Full | 34 | 104 | 773 | 757 | 775 |
| Half Hourly Coaches | Distant | 0 | 213 | 771 | 682 | 771 |
| Half Hourly Coaches | Close | 8 | 28 | 394 | 394 | 394 |
| Pennsylvania Coach Set | Full | 182 | 150 | 478 | 468 | 478 |
| Pennsylvania Coach Set | Distant | 0 | 418 | 405 | 328 | 405 |
| Pennsylvania Coach Set | Close | 21 | 6 | 268 | 268 | 268 |
| N&amp;W Class J #611 Snow | Full | 0 | 0 | 297 | 297 | 297 |
| N&amp;W Class J #611 Snow | Distant | 0 | 80 | 170 | 162 | 170 |
| N&amp;W Class J #611 Snow | Close | 0 | 0 | 274 | 274 | 274 |
| N&amp;W Class J #611 | Full | 0 | 0 | 295 | 295 | 295 |
| N&amp;W Class J #611 | Distant | 0 | 80 | 168 | 160 | 168 |
| N&amp;W Class J #611 | Close | 0 | 0 | 272 | 272 | 272 |
| Santa Fe Coaches | Full | 20 | 16 | 299 | 299 | 299 |
| Santa Fe Coaches | Distant | 0 | 152 | 300 | 230 | 299 |
| Santa Fe Coaches | Close | 0 | 0 | 240 | 240 | 240 |

At 800 studs those six views totalled 2,854 → 2,522 draw calls (-11.6%). The six close views each had the same triangle and draw counts with and without the trial. All the near finishes stayed visible. The close cameras saw 862 candidate layers inside the protected distance, counting all six sets.

## The full scene

The server spawned ten converted trains on the map. All ten roots reached the client, seven with local geometry. The three trains at Paradise had no local parts. Each camera measured two 3.5-second samples per setting. The order was normal, faded twice, then normal. These are the averages of the two captures for each setting. Render CPU and GPU figures are frame times. The last view zooms in from the yard position.

| View | FPS | p95, ms | Draw calls | Triangles | CPU, ms | GPU, ms |
|---|---:|---:|---:|---:|---:|---:|
| Yard | 57.54 → 57.86 | 18.38 → 18.07 | 4,509.5 → 4,347.5 | 4,180,071.0 → 4,155,241.5 | 14.71 → 14.41 | 5.00 → 3.26 |
| Platform | 60.01 → 60.02 | 17.38 → 17.43 | 3,323.5 → 3,220.0 | 2,293,557.0 → 2,258,783.5 | 12.90 → 12.83 | 1.25 → 1.05 |
| Engine house | 59.99 → 60.02 | 17.47 → 17.50 | 1,952.0 → 1,894.5 | 1,777,717.0 → 1,750,252.0 | 12.06 → 11.87 | 2.65 → 2.50 |
| Yard at 20° | 60.01 → 60.02 | 17.56 → 17.57 | 3,711.5 → 3,677.0 | 4,175,214.5 → 4,148,514.0 | 12.72 → 12.68 | 0.99 → 0.97 |

The timings use a local prototype. Testing both extremes in one frame changed the transparency of hundreds of layers at once. Normal stationary passes often needed no property writes. The GPU counter varied from 1.67 to 4.85 ms in the two yard trials with fading, so these short readings give a poor estimate of GPU speed.

## Moving the camera

Each flyby moved in and out over the same stock in 14 seconds and briefly zoomed to 20°. I reversed the order in the second group of four. The control keeps all images visible. With fading enabled, the local prototype checked the distances every 0.18 seconds. The sample starts after the camera resets and the scene has a second to settle.

| Run | Fade | FPS | p95, ms | p99, ms | Worst, ms | Over 32 ms | Mean calls | Mean triangles |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | Off | 56.36 | 20.58 | 24.60 | 30.09 | 0 | 3,571 | 3,073,173 |
| 2 | On | 56.66 | 20.29 | 24.00 | 28.30 | 0 | 3,463 | 3,055,686 |
| 3 | On | 56.20 | 20.72 | 24.43 | 28.24 | 0 | 3,460 | 3,050,641 |
| 4 | Off | 56.04 | 20.50 | 24.96 | 34.10 | 1 | 3,567 | 3,067,122 |
| 5 | On | 56.31 | 21.06 | 24.46 | 27.54 | 0 | 3,459 | 3,049,750 |
| 6 | Off | 56.30 | 20.61 | 24.16 | 31.01 | 0 | 3,569 | 3,071,828 |
| 7 | Off | 55.99 | 20.62 | 24.39 | 27.78 | 0 | 3,569 | 3,072,752 |
| 8 | On | 56.25 | 20.79 | 24.42 | 31.25 | 0 | 3,459 | 3,049,709 |

I kept the original finish at all distances. The moving camera averaged 56.18 → 56.35 FPS. Mean draw calls were 3,569 → 3,460 (−3.0%). Averaging the four runs per setting, p95 frame time was 20.58 → 20.72 ms and p99 was 24.53 → 24.33 ms. Across roughly 56 seconds per setting, there was one frame above 32 ms in the control and none with fading. This is too little evidence of a pacing improvement to justify adding another client update or changing the appearance. No texture tags or runtime changes from this experiment are in the saved edit.

[Camera path](../../benchmarks/mesh/FinishMotion.luau) · [Per-run measurements](../../benchmarks/mesh/finish-motion.json) · [Surface placement on stock](../../benchmarks/mesh/finish-geometry.json)

[Inventory scan](../../benchmarks/mesh/TextureInventory.luau) · [Yard trial](../../benchmarks/mesh/FinishYard.luau) · [Raw yard trial](../../benchmarks/mesh/finish-yard.json)

[Counters and per-view distances](texture-cost.csv) · [Raw data](../../benchmarks/mesh/texture-cost.json) · [Client test](../../benchmarks/mesh/TextureCost.luau) · [Draw costs](DRAW-COSTS.md) · [Train report](REPORT.md)
