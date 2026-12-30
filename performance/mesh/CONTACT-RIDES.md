# Pickup by contact across all 14 car sets

No. 90 backed onto separate cars on the approach to the bend. The existing touch events and ropes made the connections. The train then pulled away at notch three. The fixture checked the links, wheel positions and motion of each car until the train stopped or the 12-second stop window expired.

48 of 48 runs completed the bend and retained all connections through the stop check. That covers 212 car pickups. 47 runs also settled within the stop window.

The Half Hourly, Hourly, Pennsylvania and hopper sets each have one new pair here. The cars in [their earlier tests](RIDES.md) began linked. The other ten sets each have two contact pairs. One runs the converted train first and the other runs the original first. The [earlier ten comparisons](ADDITIONAL.md) form half of those trials.

## Motion on the bend

Within a pair both trains must reach 85% of 21.6 studs/s and match speeds within 3%. The table averages qualifying runs for each build. Motion is combined sideways and vertical velocity in studs/s RMS at the car probes. The two order columns let you see whether the motion change repeated. A dash means a run was absent or outside tolerance.

| Set | Pairs used | Speed | Motion | Change | Converted first | Original first | Physics, ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| Half Hourly | 1/1 | 21.46 → 21.48 | 2.678 → 0.646 | -75.9% | — | -75.9% | 5.233 → 4.571 |
| Hourly | 1/1 | 21.44 → 21.49 | 2.245 → 0.643 | -71.3% | — | -71.3% | 5.775 → 5.145 |
| Pennsylvania | 1/1 | 21.38 → 21.39 | 1.804 → 0.689 | -61.8% | — | -61.8% | 5.015 → 4.215 |
| Hoppers | 1/1 | 21.40 → 21.43 | 0.940 → 0.739 | -21.3% | — | -21.3% | 3.944 → 3.197 |
| Boxcars | 2/2 | 21.09 → 21.14 | 2.742 → 2.015 | -26.5% | -26.9% | -26.1% | 3.727 → 3.032 |
| Empty flatcars, Paradise | 2/2 | 21.46 → 21.47 | 0.753 → 0.751 | -0.3% | -0.6% | +0.0% | 3.776 → 3.113 |
| Flatcars | 2/2 | 21.20 → 21.20 | 0.857 → 0.870 | +1.4% | +1.1% | +1.8% | 4.024 → 3.316 |
| Flatcars, Paradise | 2/2 | 21.31 → 21.32 | 0.828 → 0.839 | +1.3% | +0.4% | +2.3% | 3.918 → 3.251 |
| Mixed freight | 2/2 | 21.43 → 21.43 | 0.660 → 0.665 | +0.8% | +1.9% | -0.3% | 4.745 → 3.895 |
| Mixed freight, Paradise | 2/2 | 21.39 → 21.39 | 0.708 → 0.709 | +0.1% | -0.2% | +0.4% | 4.917 → 4.149 |
| Powhatan Arrow | 2/2 | 21.49 → 21.49 | 0.690 → 0.696 | +0.9% | +0.8% | +0.9% | 4.187 → 3.406 |
| Cinder Catcher | 2/2 | 21.50 → 21.52 | 0.912 → 0.931 | +2.1% | +3.4% | +0.9% | 3.560 → 2.820 |
| Santa Fe | 2/2 | 21.30 → 21.29 | 1.489 → 0.972 | -34.7% | -34.8% | -34.6% | 4.838 → 4.083 |
| Vintage Freight | 2/2 | 20.61 → 20.62 | 1.067 → 1.076 | +0.9% | +0.3% | +1.4% | 5.016 → 4.393 |

Across all 14 sets with equal weight, mean server physics time was 4.477 → 3.756 ms (-16.1%). This averages the trial medians within each set before comparing the two fleets.

## Connection and braking

The gap is the greatest separation of paired attachment points recorded on a run, averaged across complete pairs. Stopping distance is the greatest forward travel in studs after commanding zero. At the instant of that command, engine and rear speeds must each reach 80% of target and agree within 3% between builds. Only the two distance columns use that filter.

| Set | Cars | Max gap | Matched stops | Engine | Rear | Settled |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly | 7 | 1.056 → 1.078 | 0/1 | — | — | 0/1 → 1/1 |
| Hourly | 9 | 1.062 → 1.062 | 1/1 | 4.21 → 4.22 | 20.77 → 20.55 | 1/1 → 1/1 |
| Pennsylvania | 5 | 1.050 → 1.050 | 1/1 | 4.20 → 4.21 | 14.02 → 14.22 | 1/1 → 1/1 |
| Hoppers | 3 | 1.049 → 1.049 | 1/1 | 4.04 → 4.06 | 6.15 → 5.88 | 1/1 → 1/1 |
| Boxcars | 4 | 1.057 → 1.056 | 2/2 | 3.83 → 3.83 | 3.83 → 3.85 | 2/2 → 2/2 |
| Empty flatcars, Paradise | 3 | 1.047 → 1.047 | 2/2 | 4.12 → 4.15 | 9.98 → 9.95 | 2/2 → 2/2 |
| Flatcars | 5 | 1.050 → 1.049 | 2/2 | 4.13 → 4.16 | 10.79 → 10.72 | 2/2 → 2/2 |
| Flatcars, Paradise | 4 | 1.049 → 1.049 | 2/2 | 4.24 → 4.23 | 10.77 → 10.73 | 2/2 → 2/2 |
| Mixed freight | 4 | 1.268 → 1.049 | 2/2 | 4.00 → 4.01 | 4.36 → 4.42 | 2/2 → 2/2 |
| Mixed freight, Paradise | 5 | 1.206 → 1.050 | 2/2 | 4.00 → 3.99 | 4.29 → 4.46 | 2/2 → 2/2 |
| Powhatan Arrow | 4 | 1.049 → 1.049 | 2/2 | 4.08 → 4.10 | 12.25 → 12.25 | 2/2 → 2/2 |
| Cinder Catcher | 1 | 1.026 → 1.011 | 2/2 | 4.05 → 4.05 | 4.05 → 4.05 | 2/2 → 2/2 |
| Santa Fe | 4 | 1.051 → 1.049 | 2/2 | 4.04 → 4.05 | 7.46 → 6.51 | 2/2 → 2/2 |
| Vintage Freight | 7 | 1.221 → 1.070 | 2/2 | 3.93 → 4.01 | 8.53 → 8.21 | 2/2 → 2/2 |

## Exceptions

- stock-026 · original first · RideOriginals · brake · AssistantCommand:601: Car or locomotive still moving after 12 s

These are small samples from one bend and one approach speed. Pickup slack, wheel position and timing change from run to run. The server owned the empty stock. The Paradise sets were leveled on test copies only. The [occupied tests](PASSENGERS-FINAL.md) use the local player.

[All runs](contact-rides.csv) · [Original first](../../benchmarks/mesh/contact-rides.json) · [Converted first](../../benchmarks/mesh/extended-rides.json) · [Test script](../../benchmarks/mesh/LongConsistRide.luau)
