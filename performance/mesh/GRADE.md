# Passenger trains on the downhill straight

No. 90 collected the cars one by one, then pulled through the same bend at notch four. The server commanded zero speed after the rear cleared the curve. It selected neutral after all car bodies and the engine remained below 0.4 studs/s along the track for 0.4 seconds, or after the 12-second limit. Both versions ran on the same 0.25° descent without occupants.

## Higher approach speed

Each row is one original → converted pair. Motion combines vertical and sideways speed at the car probes in studs/s RMS. The stop columns show maximum forward travel in studs from the zero command. Motion requires speeds within 3% of each other, reaching at least 85% of the 28.8 studs/s target. Engine and rear speeds for the stopping comparison use 3% and 80%. A dash indicates unmatched speeds.

| Train | Speed on bend | Motion | Change | Engine stop | Rear stop | Settled in 12 s |
|---|---:|---:|---:|---:|---:|---:|
| Half Hourly × 7 | 28.64 → 28.65 | 3.412 → 0.739 | -78.3% | 7.87 → 8.17 | 21.18 → 21.70 | No → Yes |
| Hourly × 9 | 28.59 → 28.66 | 3.260 → 0.723 | -77.8% | 8.06 → 8.11 | 25.39 → 25.58 | Yes → Yes |
| Pennsylvania × 5 | 28.55 → 28.57 | 2.196 → 0.786 | -64.2% | 7.97 → 8.13 | 18.00 → 18.31 | Yes → Yes |

## Fifteen more seconds in neutral

Observation begins 0.6 seconds after selecting neutral. The engine and rear columns use the largest absolute movement along the track from that point, in studs. Late speed uses the fastest car body or engine along the rails in the last five seconds. Quiet time is the uninterrupted time below 0.4 studs/s at the end of the sample. All links remained in place.

| Train | Engine movement | Rear movement | Late speed, studs/s | Quiet time at end, s |
|---|---:|---:|---:|---:|
| Half Hourly | 0.000 → 0.000 | 0.935 → 0.000 | 1.162 → 0.002 | 0.00 → 15.00 |
| Hourly | 0.002 → 0.002 | 0.000 → 0.001 | 0.092 → 0.023 | 15.00 → 15.00 |
| Pennsylvania | 0.000 → 0.000 | 0.005 → 0.000 | 0.041 → 0.001 | 15.00 → 15.00 |

These observations include slack and any continued settling. A short test of a coupled train under zero power on one grade cannot establish how a detached car would behave or whether a parked train stays still indefinitely.

[Raw observations](../../benchmarks/mesh/grade.json) · [Fixture](../../benchmarks/mesh/LongConsistRide.luau) · [Normal speed](CONTACT-RIDES.md) · [Uncoupled cars](COAST.md)
