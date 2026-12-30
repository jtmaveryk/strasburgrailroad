# Checking the slower yard run

The main [before and after](REPORT.md) shows three readings of the same ten spawned trains. Here I also cleared and respawned the fleet. The comparison keeps the first capture from each load stage so the order and count stay the same. Repeating inside the same session can keep a different set of scenery in memory, particularly after visiting distant displays.

All four series used streaming, the same spawn order, a 1296 × 764 viewport, graphics level 21, 70° field of view and the same time of day. Five and ten are the total numbers of trains on the server. The last three remote spawns take place at Paradise.

## Ten trains in two separate Studio sessions

These numbers use all three readings of the populated yard in each session. I kept the first converted session as the primary result. Each session uses the same original baseline. The second Studio session repeated the same checks on the same code.

| Median of three | Original | First session | Second session |
|---|---:|---:|---:|
| Yard FPS | 49.78 | 46.74 | 51.98 |
| Frame p95, ms | 21.21 | 22.48 | 20.20 |
| Triangles | 7,357,807 | 4,184,985 | 4,185,211 |
| Draw calls | 4,986 | 4,518 | 4,524 |
| Render CPU, ms | 17.70 | 18.60 | 16.50 |
| GPU, ms | 6.46 | 5.93 | 5.92 |
| Engine house FPS | 56.67 | 53.33 | 59.97 |
| Server physics, ms | 1.490 | 0.568 | 0.621 |

Session timing varied more than the geometry. Both sessions had nearly the same triangle and draw counts with ten trains loaded. Render CPU was higher in the first session. Even the unchanged Metroliner camera used more render CPU there than in the original test. The separate library comparison with both fleets in one session is a better way to estimate the effect of the moving stock alone.

## Loading the yard

## Yard

| Trains | Series | FPS | p95, ms | Render CPU, ms | GPU, ms | Draw calls | Triangles | Moving parts on client |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
| 0 | Original | 59.98 | 17.43 | 11.06 | 1.33 | 2,112 | 5,352,024 | 28 |
| 0 | Converted | 60.14 | 17.46 | 13.45 | 0.94 | 2,036 | 2,994,640 | 28 |
| 0 | Same session again | 60.00 | 17.37 | 13.25 | 0.93 | 1,928 | 2,895,854 | 28 |
| 0 | New session | 60.01 | 17.64 | 11.37 | 0.90 | 2,040 | 2,994,640 | 28 |
| 1 | Original | 59.99 | 17.64 | 12.34 | 3.60 | 2,558 | 6,070,147 | 28 |
| 1 | Converted | 58.80 | 18.16 | 14.36 | 3.15 | 2,318 | 3,282,704 | 28 |
| 1 | Same session again | 59.38 | 17.79 | 14.15 | 2.96 | 2,201 | 3,183,910 | 28 |
| 1 | New session | 59.99 | 17.59 | 12.18 | 3.03 | 2,316 | 3,283,124 | 28 |
| 5 | Original | 49.77 | 21.90 | 17.57 | 6.70 | 4,984 | 7,354,503 | 2,101 |
| 5 | Converted | 45.80 | 24.04 | 18.86 | 6.03 | 4,514 | 4,185,108 | 996 |
| 5 | Same session again | 46.01 | 23.02 | 18.75 | 6.02 | 4,424 | 4,090,493 | 996 |
| 5 | New session | 51.25 | 21.49 | 16.49 | 5.89 | 4,520 | 4,184,781 | 844 |
| 10 | Original | 49.46 | 21.30 | 17.84 | 6.54 | 4,983 | 7,354,367 | 2,450 |
| 10 | Converted | 46.74 | 22.48 | 18.67 | 5.98 | 4,514 | 4,184,879 | 994 |
| 10 | Same session again | 46.14 | 22.73 | 18.81 | 5.91 | 4,425 | 4,090,743 | 1,387 |
| 10 | New session | 51.36 | 20.51 | 16.52 | 6.06 | 4,521 | 4,185,211 | 1,405 |

## Engine house exterior

| Trains | Series | FPS | p95, ms | Render CPU, ms | GPU, ms | Draw calls | Triangles | Moving parts on client |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
| 0 | Original | 60.01 | 17.46 | 9.84 | 0.65 | 1,080 | 1,470,147 | 28 |
| 0 | Converted | 60.02 | 17.56 | 12.15 | 0.69 | 1,258 | 1,136,262 | 28 |
| 0 | Same session again | 60.00 | 17.57 | 12.12 | 0.69 | 1,363 | 1,181,499 | 28 |
| 0 | New session | 60.01 | 17.49 | 10.05 | 0.67 | 1,263 | 1,140,771 | 28 |
| 1 | Original | 59.99 | 17.26 | 10.94 | 2.32 | 1,813 | 2,471,533 | 28 |
| 1 | Converted | 59.98 | 17.42 | 13.05 | 2.17 | 1,537 | 1,468,638 | 28 |
| 1 | Same session again | 60.00 | 17.50 | 12.95 | 2.18 | 1,627 | 1,504,757 | 28 |
| 1 | New session | 60.00 | 17.53 | 10.91 | 2.07 | 1,537 | 1,469,406 | 28 |
| 5 | Original | 59.41 | 17.73 | 14.41 | 4.25 | 2,025 | 2,779,219 | 1,905 |
| 5 | Converted | 53.43 | 19.97 | 16.01 | 3.65 | 1,722 | 1,698,995 | 1,337 |
| 5 | Same session again | 52.84 | 20.03 | 16.15 | 3.76 | 1,809 | 1,735,077 | 1,337 |
| 5 | New session | 59.72 | 17.70 | 13.79 | 3.56 | 1,724 | 1,700,263 | 1,337 |
| 10 | Original | 56.67 | 18.72 | 15.24 | 4.54 | 2,329 | 3,040,427 | 2,450 |
| 10 | Converted | 53.33 | 19.83 | 15.92 | 3.91 | 2,008 | 1,864,190 | 994 |
| 10 | Same session again | 52.69 | 20.24 | 16.28 | 3.97 | 2,094 | 1,900,323 | 1,384 |
| 10 | New session | 59.97 | 17.80 | 13.52 | 3.75 | 2,007 | 1,865,490 | 1,405 |

## Position check

The original benchmark moves the simulated player on the client only. I kept the ten trains in place after the last series. I matched the server to the client for two readings, then returned the server to the original position. The camera positions stayed fixed. The blank view looks into the sky. The diagnostic also counts which moving assemblies the test player owned on the server. Each view ran for 3.5 seconds.

| Server position | Client moving | Client parts in fleet | Player-owned roots | Sky CPU, ms | Engine FPS | Yard FPS | Yard CPU, ms | Yard draws | Yard triangles |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| At spawn | 1,405 | 6,918 | 141 | 8.10 | 59.99 | 51.63 | 16.54 | 4,522 | 4,185,215 |
| Matched | 28 | 6,918 | 181 | 7.70 | 59.99 | 56.85 | 14.81 | 4,524 | 4,185,110 |
| Matched | 28 | 6,918 | 181 | 7.66 | 60.00 | 57.75 | 14.83 | 4,519 | 4,184,891 |
| At spawn | 201 | 6,918 | 148 | 7.84 | 60.00 | 56.52 | 14.94 | 4,526 | 4,182,427 |

The first two matched-position samples left 28 moving primitives on the client and showed 56.85 and 57.75 FPS in the yard. Returning the server to spawn left 201 moving primitives and 56.52 FPS. The first reading had 1,405 moving primitives and 51.63 FPS. Since the counter and timing did not return to their starting values, this does not isolate the effect of position. Roblox had time to settle the train physics and reassign ownership. No gameplay change came from this test.

[Raw repeat captures](../../benchmarks/mesh/clean-repeats.json) · [Position snapshot](../../benchmarks/mesh/IdleState.luau) · [Extra camera](../../benchmarks/mesh/FleetSky.luau) · [Same-session library comparison](ARRIVALS.md) · [Return to report](REPORT.md)
