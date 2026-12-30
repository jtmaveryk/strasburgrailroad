# Wheel alignment and pickup tests

A 0.417 stud sideways offset separated the middle of the hidden wheel pairs from the guides on the three RBOX cars and Cinder Catcher. Centering those contacts leaves their width, mass, friction, orientation and visible wheels intact. The boxcar set also uses low rebound on the four N5b caboose cylinders. These tests measure the combined change against the original.

## Boxcar pickup

No. 90 reversed into the caboose and took up three RBOX boxcars in sequence on a level straight. All four links were made by contact. Each entry gives the median of the peaks in one group of runs. Velocity is in studs/s. Sideways measurements use the caboose body during pickup. The first series kept a single total velocity peak per car. The second measured each axis every step.

| Series | Metric | Pairs | Original | Aligned | Change |
| --- | --- | ---: | ---: | ---: | ---: |
| First | Fastest car | 4 | 13.518 | 7.631 | -43.5% |
| Second | Fastest car | 4 | 13.514 | 7.633 | -43.5% |
| Second | Peak sideways | 4 | 11.041 | 2.152 | -80.5% |
| Second | Peak vertical | 4 | 0.993 | 0.868 | -12.6% |
| Second | Peak angular (rad/s) | 4 | 0.626 | 0.247 | -60.6% |
| Second | Peak front offset (studs) | 4 | 0.117 | 0.145 | +24.7% |
| Second | Side and vertical RMS | 4 | 1.747 | 0.590 | -66.2% |

RMS is the square root of the combined squared vertical and lateral speed, weighted by simulation time. It includes the backing approach. The impact timing varies with the physics step, so this does not predict every coupling or guarantee a smooth ride.

## Higher speed

No. 90 pulled each train through the bend at notch four, nominally 28.8 studs/s. The axle offset measures the distance of a hidden wheel pair’s midpoint from the track centerline. It includes the wheel geometry itself. The motion and roll columns use car probes through the bend. Rear stop is distance in studs from the brake request. Entries show original → converted.

| Car set | Speed | Max axle offset | Motion RMS | Roll (°/s) | Rear stop |
| --- | ---: | ---: | ---: | ---: | ---: |
| N5b and RBOX | 28.245 → 28.294 | 0.745 → 0.319 | 2.869 → 2.010 | 15.861 → 8.395 | 6.926 → 6.920 |
| Cinder Catcher | 28.696 → 28.725 | 0.662 → 0.266 | 1.118 → 1.048 | 5.053 → 4.830 | 7.241 → 7.270 |

For these runs, the fixture centers each car by the wheel contacts on a detached copy before spawning. That placement also changes the initial position of the guides relative to the track. The regular shed spawn keeps its authored position.

Lower grip on the caboose did not give consistent additional gains. The installed wheels retain their original friction. The catalog includes the original CFrame on every adjusted contact. For the normal-speed tests from the installed train library, see [the ten extra sets](ADDITIONAL.md).

[Raw trials](../../benchmarks/mesh/wheel-trials.json) · [Original wheel offsets](../../benchmarks/mesh/axle-measurements.json) · [Changed contacts](axle-alignment.json) · [Contact audit](CONTACTS.md)
