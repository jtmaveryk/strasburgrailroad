# Powered ride checks

Studio Play Server on 19 December 2026, place 5690559708. These runs used disposable copies of the original active catalog before mesh conversion. The side displays were excluded.

## Powered runs with No. 90

No. 90 backed onto one car on the Station 2 straight. The existing touch handlers closed the tender coupler. The engine pulled the car for about 93 studs, reaching approximately 21.5 studs/s in notch 3. All 16 runs stayed linked through stopping and cleaned up their copies.

Each cell compares original → adjusted. Vibration is the root mean square (RMS) of the sideways and vertical speeds measured together, in studs/s. The 95th percentile (P95) uses the same reference points. Roll is in degrees/s. Stops are the peak forward distances traveled in studs after the zero-speed command. Multiple runs are averaged by condition.

| Train and sampled car | Runs | Vibration | Change | P95 | Roll | Engine stop | Car stop |
|---|---:|---:|---:|---:|---:|---:|---:|
| Half Hourly · Cherry Crest | 2 + 2 | 0.322 → 0.146 | -55% | 0.676 → 0.171 | 1.24 → 0.62 | 4.24 → 4.20 | 6.24 → 6.12 |
| Hourly · Walnut Hollow | 1 + 1 | 0.295 → 0.164 | -44% | 0.669 → 0.282 | 1.16 → 0.63 | 4.19 → 4.23 | 6.19 → 6.19 |
| Pennsylvania · 3701 | 1 + 1 | 0.253 → 0.096 | -62% | 0.539 → 0.163 | 1.31 → 0.63 | 4.32 → 4.17 | 6.30 → 6.14 |
| Hopper · CEFX | 2 + 2 | 0.692 → 0.620 | -10% | 1.057 → 0.973 | 2.86 → 0.37 | 4.00 → 4.11 | 5.77 → 5.73 |

### Half Hourly comparison

| Adjustment | Runs | Speed | Vibration | P95 | Engine stop | Car stop |
|---|---:|---:|---:|---:|---:|---:|
| Original | 2 | 21.50 | 0.322 | 0.676 | 4.24 | 6.24 |
| Lower rebound only | 2 | 21.50 | 0.253 | 0.546 | 4.21 | 6.15 |
| 1% transfer and lower rebound | 2 | 21.51 | 0.255 | 0.599 | 4.21 | 6.18 |
| 3% transfer and lower rebound | 2 | 21.50 | 0.146 | 0.171 | 4.20 | 6.12 |

## Recommendation

Use [RideBalance.luau](RideBalance.luau) once on fresh, unparented copies of the three tested coach sets. It transfers up to 3% of each truck’s hidden ballast to that truck’s rotating wheel cylinders and suppresses wheel rebound. Friction, rail-guiding surfaces, part dimensions, motor settings and coupler links remain as authored. The adjustment preserves mass within floating-point rounding and adds no runtime loops or constraints.

The larger transfer changed the way uncoupled cars roll. In one [unpowered screening test](coach-ride.json), a Half Hourly reference car coasted 7.77 studs with the 3% change and 3.32 studs originally during a three-second window after the first quarter-second. Lowering rebound alone retained 3.30 studs of coast. Its powered ride benefit was smaller and one of its two stops took 4.15 seconds to settle below the motion threshold. The original and 3% setups both reached the threshold within 0.71 seconds in the powered Half Hourly tests.

For the Hopper Freight set, move 35% of the elevated, hidden block’s mass to the two truck holders. The coupled CEFX car’s RMS roll rate fell 87% and its total cruise vibration fell 10% across two runs per condition. Vibration rose 15% during the first second of acceleration. The engine stopped 0.11 studs farther on average, while the hopper itself stopped 0.04 studs earlier. The two samples cannot establish how it will behave through a turnout.

Keep the FlatCar set unchanged. Its trial gave worse vertical motion at 30 studs/s. Recheck the installed models after mesh conversion, especially coupling through a switch and braking a long consist.

## How to repeat

1. Start a single-player Studio Play session with the player outside the Station 2 lane. Clear active spawned stock.
2. Run [CoupledRide.luau](CoupledRide.luau) on the server. Its default cases reproduce the four Half Hourly variants. The other sampled IDs are stock-029, stock-056 and stock-028. Use the control and balanced cases for each of them. Repeat Half Hourly and Hopper with the variants in reverse order. The installed option measures the currently stored setup.
3. Check the coupler remained linked, approach speeds agree and the chosen car completed the pull. Compare the cruise and stop fields in [coupled-ride.json](coupled-ride.json).

The test mirrors the cab output at the GOING seat and Locotrol relay. The existing motors provide all traction and the stop. No. 90 has no separate listener for the brake slider in this catalog. The server holds physics ownership only during the test.

The cruise sample spans 2.5 seconds. Points above two seats represent passenger motion where seats exist. A frame point represents cars without seats. These short trials do not cover player-owned physics, full-length coupled trains, curves, multiplayer, camera motion or device frame rates.
