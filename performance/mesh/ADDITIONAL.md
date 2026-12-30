# Remaining passenger and freight sets

These ten sets complete the 14 selectable non-powered templates alongside the four in [the repeated ride tests](RIDES.md). No. 90 backs onto the cars, pulls them through the same bend, then commands zero speed. Each entry is one original → installed comparison. Results are sensitive to the exact point where the couplers take up slack.

Motion combines vertical and lateral speed at the car probes, in studs/s RMS. Speed is the mean along the train. The physics column shows median server milliseconds per frame during travel. Each comparison uses the same probe count and pickup mode. Dashes omit unmatched or incomplete results.

| Set | Cars | Speed | Motion | Change | P95 motion | Physics | Change |
|---|---:|---:|---:|---:|---:|---:|---:|
| Boxcars | 4 | 21.08 → 21.15 | 2.728 → 1.993 | -26.9% | 6.790 → 4.668 | 3.67 → 3.03 | -17.3% |
| Empty flatcars, Paradise | 3 | 21.46 → 21.47 | 0.769 → 0.764 | -0.6% | 1.256 → 1.260 | 3.77 → 3.09 | -18.1% |
| Flatcars | 5 | 21.21 → 21.20 | 0.862 → 0.871 | +1.1% | 1.402 → 1.416 | 3.96 → 3.38 | -14.8% |
| Flatcars, Paradise | 4 | 21.31 → 21.32 | 0.835 → 0.839 | +0.4% | 1.391 → 1.392 | 3.92 → 3.26 | -16.9% |
| Mixed freight | 4 | 21.43 → 21.43 | 0.662 → 0.674 | +1.9% | 1.263 → 1.286 | 4.77 → 3.86 | -19.2% |
| Mixed freight, Paradise | 5 | 21.39 → 21.39 | 0.709 → 0.708 | -0.2% | 1.297 → 1.304 | 4.96 → 4.07 | -18.0% |
| Powhatan Arrow | 4 | 21.49 → 21.49 | 0.689 → 0.694 | +0.8% | 1.190 → 1.188 | 4.21 → 3.38 | -19.8% |
| Cinder Catcher | 1 | 21.52 → 21.52 | 0.900 → 0.931 | +3.4% | 1.709 → 1.752 | 3.51 → 2.85 | -18.8% |
| Santa Fe | 4 | 21.31 → 21.29 | 1.475 → 0.963 | -34.8% | 2.586 → 1.691 | 4.78 → 4.13 | -13.7% |
| Vintage Freight | 7 | 20.60 → 20.61 | 1.063 → 1.065 | +0.3% | 2.092 → 2.100 | 4.98 → 4.40 | -11.6% |

## Coupling and stopping

Pickup gap is the largest separation of the two rope endpoints at first contact. The engine and rear columns give maximum forward travel in studs after the stop command. Braking comparisons require matching start speeds at both ends. All motion comparisons require at least 85% of 21.6 studs/s and agreement within 3%. Stops require 80% and 3%.

| Set | Pickup method | Pickup gap | Links at stop | Engine | Rear | Settled |
|---|---|---:|---:|---:|---:|---|
| Boxcars | All by contact | 0.192 → 0.172 | 4 → 4 | 3.83 → 3.83 | 3.84 → 3.85 | Yes → Yes |
| Empty flatcars, Paradise | All by contact | 0.510 → 0.498 | 3 → 3 | 4.11 → 4.17 | 9.96 → 9.97 | Yes → Yes |
| Flatcars | All by contact | 0.475 → 0.481 | 5 → 5 | 4.12 → 4.15 | 10.79 → 10.65 | Yes → Yes |
| Flatcars, Paradise | All by contact | 0.490 → 0.487 | 4 → 4 | 4.22 → 4.23 | 10.73 → 10.71 | Yes → Yes |
| Mixed freight | All by contact | 1.304 → 0.502 | 4 → 4 | 3.99 → 4.01 | 4.34 → 4.44 | Yes → Yes |
| Mixed freight, Paradise | All by contact | 1.214 → 0.223 | 5 → 5 | 3.99 → 4.00 | 4.39 → 4.71 | Yes → Yes |
| Powhatan Arrow | All by contact | 0.239 → 0.280 | 4 → 4 | 4.10 → 4.10 | 12.23 → 12.23 | Yes → Yes |
| Cinder Catcher | All by contact | 0.525 → 0.455 | 1 → 1 | 4.06 → 4.05 | 4.06 → 4.05 | Yes → Yes |
| Santa Fe | All by contact | 0.379 → 0.375 | 4 → 4 | 3.98 → 4.06 | 7.66 → 6.44 | Yes → Yes |
| Vintage Freight | All by contact | 1.263 → 0.537 | 7 → 7 | 3.93 → 4.06 | 8.66 → 8.31 | Yes → Yes |

## Test boundaries

- The server held physics ownership with the cars empty. The test controls drive the original motors. A low shake value on this route says little about a busy multiplayer server or a turnout.
- For the three freight sets with reversed attachments, only the installed rows include the final geometry without a temporary override. The comparison CSV also retains the earlier geometry and experiments on disposable clones. The extra rows do not contribute to the tables.
- The Paradise copies were aligned to the same approach track for this test. The spawner test uses the original locations.

[All runs](additional.csv) · [Raw results](../../benchmarks/mesh/extended-rides.json) · [Studio fixture](../../benchmarks/mesh/LongConsistRide.luau)
