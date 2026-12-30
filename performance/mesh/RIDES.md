# Powered ride results

No. 90 reversed into each train, pulled it at notch 3, then received the zero-speed command. The tests used the existing motor controls, physical contact and coupler ropes. All trials ran on a Studio server with no occupants. The station and bend runs use different track and loads.

Each pair reads original → converted. Motion is the root mean square of vertical and lateral velocity in studs/s. Lower values mean less shake at the probe. Roll is in degrees/s. P95 is the 95th percentile of the instantaneous motion samples. The values below average each condition's two trials, with the order reversed on the second pair. Only matched pairs contribute.

## Complete trains on the bend

| Cars or car | Pairs | Speed | Motion | Change | P95 | Roll | Vertical | Lateral |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Half Hourly × 7 | 2/2 | 21.47 → 21.48 | 2.486 → 0.634 | -74.5% | 5.840 → 1.346 | 12.887 → 2.991 | 2.109 → 0.412 | 1.315 → 0.482 |
| Hourly × 9 | 2/2 | 21.46 → 21.49 | 2.472 → 0.642 | -74.0% | 5.355 → 1.329 | 9.046 → 2.921 | 2.147 → 0.433 | 1.226 → 0.474 |
| Pennsylvania × 5 | 2/2 | 21.37 → 21.38 | 1.955 → 0.649 | -66.8% | 4.227 → 1.341 | 10.545 → 2.752 | 1.539 → 0.445 | 1.206 → 0.472 |
| Hoppers × 3 | 2/2 | 21.40 → 21.44 | 0.954 → 0.738 | -22.6% | 1.692 → 1.307 | 2.877 → 1.106 | 0.682 → 0.654 | 0.666 → 0.342 |

### Stopping and couplers

The distance is the maximum forward travel in studs after commanding zero speed. The rear measurement uses the last coupler on the full train or the sampled car body on the single. Settling counts use all attempts, including ones outside the speed match.

| Train | Speed-matched stops | Engine | Rear | Rear change | Linked at end | Settled |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly | 1/2 | 4.25 → 4.30 | 17.40 → 17.63 | +1.3% | 2/2 → 2/2 | 0/2 → 2/2 |
| Hourly | 2/2 | 4.18 → 4.21 | 20.14 → 20.61 | +2.3% | 2/2 → 2/2 | 2/2 → 2/2 |
| Pennsylvania | 2/2 | 4.20 → 4.24 | 13.94 → 14.35 | +2.9% | 2/2 → 2/2 | 2/2 → 2/2 |
| Hoppers | 2/2 | 4.04 → 4.05 | 5.94 → 5.95 | +0.0% | 2/2 → 2/2 | 2/2 → 2/2 |

### Server time and level approach

Each time is in milliseconds during travel. Physics is the average of the two trial medians. The approach includes different degrees of slack across cars.

| Train | Physics | Change | Physics P95 | Frame P95 | Approach motion | Change |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly | 5.15 → 4.53 | -12.2% | 5.39 → 4.92 | 18.62 → 18.06 | 0.437 → 0.362 | -17.1% |
| Hourly | 5.64 → 5.05 | -10.5% | 5.91 → 5.42 | 18.72 → 18.15 | 0.680 → 0.365 | -46.3% |
| Pennsylvania | 4.62 → 4.13 | -10.7% | 4.88 → 4.38 | 18.22 → 17.97 | 0.578 → 0.467 | -19.3% |
| Hoppers | 3.76 → 3.11 | -17.2% | 4.05 → 3.28 | 18.21 → 17.79 | 0.924 → 0.667 | -27.8% |

## One car on level track

| Cars or car | Pairs | Speed | Motion | Change | P95 | Roll | Vertical | Lateral |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Cherry Crest | 2/2 | 21.50 → 21.50 | 0.350 → 0.167 | -52.2% | 0.729 → 0.224 | 1.192 → 0.737 | 0.257 → 0.106 | 0.237 → 0.129 |
| Walnut Hollow | 2/2 | 21.50 → 21.50 | 0.343 → 0.166 | -51.7% | 0.730 → 0.229 | 1.284 → 0.783 | 0.242 → 0.096 | 0.243 → 0.136 |
| 3701 | 2/2 | 21.50 → 21.51 | 0.264 → 0.113 | -57.2% | 0.556 → 0.257 | 1.314 → 0.731 | 0.174 → 0.054 | 0.199 → 0.099 |
| CEFX | 2/2 | 21.51 → 21.48 | 0.974 → 0.579 | -40.5% | 1.602 → 0.976 | 3.300 → 0.655 | 0.604 → 0.574 | 0.742 → 0.081 |

### Stopping and couplers

The distance is the maximum forward travel in studs after commanding zero speed. The rear measurement uses the last coupler on the full train or the sampled car body on the single. Settling counts use all attempts, including ones outside the speed match.

| Train | Speed-matched stops | Engine | Rear | Rear change | Linked at end | Settled |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly | 2/2 | 4.19 → 4.21 | 6.18 → 6.21 | +0.5% | 2/2 → 2/2 | 2/2 → 2/2 |
| Hourly | 2/2 | 4.22 → 4.23 | 6.23 → 6.25 | +0.3% | 2/2 → 2/2 | 2/2 → 2/2 |
| Pennsylvania | 2/2 | 4.18 → 4.25 | 6.14 → 6.24 | +1.6% | 2/2 → 2/2 | 2/2 → 2/2 |
| Hoppers | 2/2 | 4.04 → 4.08 | 5.31 → 5.67 | +6.9% | 2/2 → 2/2 | 2/2 → 2/2 |

## Exceptions and interpretation

- stock-026 · consist · pair 1 · RideOriginals completed travel, then missed the 12-second settling limit. The motion window had already ended. The maximum stopping travel is bounded by the observation window. The CSV leaves its settling time blank.
- stock-026 · consist · pair 2 · RideOriginals completed travel, then missed the 12-second settling limit. The motion window had already ended. The maximum stopping travel is bounded by the observation window. The CSV leaves its settling time blank.
- stock-026 · consist · pair 2 had unmatched braking speeds. That comparison was omitted.

- Passenger probes sit 2.2 studs above the end seat rows where seats exist. The single 3701 has no passenger seats, so its probe uses the same floor in both versions. Full trains use two frame probes on each seatless vehicle. Empty seats and frame probes cannot establish how a networked human rider experiences motion.
- The full consists cross the same 510-stud, 24-segment bend. The axes follow the local rail tangent so normal turning contributes less to measured sway. The exit slopes down 0.25°. The station test uses 2.5 seconds of steady travel along a straight.
- Travel pairs must reach 85% of 21.6 studs/s and agree within 3%. Braking pairs must agree within 3% for both ends and reach 80% of target speed. A dash means there was no qualifying pair.
- Full-train settling requires the engine and all cars to stay below 0.4 studs/s along the rails for 0.4 seconds. The engine was commanded to zero speed with torque applied. The test does not simulate a separate brake system.
- Speed commands mirror the cab controller. These measurements combine the geometry and the ride adjustments. They do not isolate the effect of meshing. Two trials check repeatability. They cannot establish a confidence interval. Isolated stalls, track switches, other speeds and multiplayer remain separate questions.

[Per-run CSV](rides.csv) · [Raw results](../../benchmarks/mesh/paired-rides.json) · [Curve fixture](../../benchmarks/mesh/LongConsistRide.luau) · [Station fixture](../../benchmarks/mesh/MatchedSingle.luau)
