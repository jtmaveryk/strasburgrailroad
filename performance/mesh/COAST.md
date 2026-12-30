# Rolling after uncoupling

The weight adjustments changed how some cars coast. The powered stopping tests hold the train together throughout the stop. These tests let the car roll alone on level track. Tests use the leading car by original X coordinate, matched within 0.01 stud between libraries. Each distance is the greatest forward displacement in studs after release.

## Released from a moving locomotive

No. 90 coupled by contact at Station 2, accelerated, held its notch for 2.25 seconds and kept moving after both ropes were reset to their own attachment. The release tests the physical effect of uncoupling. It bypasses the actual click. The car had to remain below 0.35 studs/s for half a second to count as stopped. The observation window ends at eight seconds. Settling time includes the final half second. The table shows averages for matched pairs. Speeds are in studs/s and distances in studs.

| Set | Notch | Pairs | Release speed | Travel | Difference | Settling time, s |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly | 1 | 2/2 | 7.16 → 7.16 | 0.28 → 0.32 | +0.04 | 0.57 → 0.59 |
| Hoppers | 1 | 2/2 | 7.16 → 7.17 | 0.51 → 0.56 | +0.05 | 0.67 → 0.65 |
| Hourly | 1 | 2/2 | 7.13 → 7.16 | 2.05 → 3.49 | +1.44 | 1.07 → 1.43 |
| Pennsylvania | 1 | 2/2 | 7.15 → 7.16 | 0.30 → 0.33 | +0.03 | 0.58 → 0.58 |
| Santa Fe | 1 | 2/2 | 7.16 → 7.16 | 0.30 → 0.31 | +0.01 | 0.58 → 0.58 |
| Half Hourly | 3 | 2/3 | 21.67 → 21.43 | 10.48 → 12.74 | +2.26 | 1.21 → 1.41 |
| Hoppers | 3 | 2/2 | 21.44 → 21.38 | 4.84 → 4.95 | +0.11 | 0.98 → 0.98 |
| Hourly | 3 | 2/2 | 21.71 → 21.46 | 18.53 → 26.61 | +8.08 | 2.18 → 2.86 |
| Pennsylvania | 3 | 3/3 | 21.58 → 21.61 | 11.26 → 12.62 | +1.37 | 1.27 → 1.44 |
| Santa Fe | 3 | 2/2 | 21.50 → 21.48 | 5.23 → 5.30 | +0.07 | 1.01 → 1.00 |

All 44 releases ended with a disconnected car at rest on the rails. Speed pairs must reach at least 80% of the target and agree within 3%.
Half Hourly at notch 3 had 1 pair outside the speed tolerance.

## Standardized initial speed

On a separate section of the main line, a one-time forward impulse set the initial speed to 20 studs/s. Free axles received matching rotation. This screens sensitivity to weight distribution using a controlled initial state. It cannot establish the distance a powered train requires to stop. Santa Fe used the detached candidate that was then installed.

| Set | Wheels | Travel | Difference |
|---|---:|---:|---:|
| Half Hourly | 12 | 4.77 → 8.12 | +3.35 |
| Hourly | 8 | 27.02 → 27.22 | +0.20 |
| Pennsylvania | 12 | 5.25 → 12.20 | +6.94 |
| Hoppers | 8 | 4.87 → 4.89 | +0.02 |
| Santa Fe | 12 | 4.88 → 4.98 | +0.10 |

The tests do not model unattended stock on a slope, impacts with stationary cars or a player driving another train into the same track. Small changes across single attempts may be simulation variation.

[Powered stops](RIDES.md) · [Raw attempts](../../benchmarks/mesh/coast.json) · [Release fixture](../../benchmarks/mesh/PoweredRelease.luau) · [Impulse fixture](../../benchmarks/mesh/FreeRoll.luau)
