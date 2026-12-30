# Driver controls and warning signals

A single Studio player boarded a cab. Each run requested one notch in forward, cut power, requested one notch in reverse and cut power again. The driver then left the seat. The control method is listed for each run. Speeds are single server observations in studs/s about 1.7 seconds after the command. Forward and reverse are signed world X speeds. The two stop columns give total speed. The measurements include network ownership handoff.

| Cab | Model | Input | Owner | Forward | Cut | Reverse | Idle | Reset on exit |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| SRC 90 Present Day | Converted | buttons | driver | 7.18 | 0.01 | -7.18 | 0.01 | Yes |
| SRC 90 Present Day | Original | buttons | driver | 7.16 | 0.01 | -7.17 | 0.01 | Yes |
| PRR 3730 K4 | Original | buttons | driver | 4.99 | 0.10 | -4.99 | 0.01 | Yes |
| PRR 3730 K4 | Converted | buttons | driver | 4.99 | 0.14 | -4.99 | 0.00 | Yes |
| N&W Class J #611 | Converted | buttons | driver | 8.69 | 0.00 | -8.71 | 0.00 | Yes |
| N&W Class J #611 | Original | buttons | driver | 8.70 | 0.02 | -8.71 | 0.00 | Yes |
| Black Livery 89 | Original | buttons | driver | 8.71 | 0.04 | -8.71 | 0.01 | Yes |
| Black Livery 89 | Converted | buttons | driver | 8.73 | 0.03 | -8.69 | 0.01 | Yes |
| PRR 9331 | Converted | buttons | driver | 5.53 | 0.01 | -5.36 | 0.02 | Yes |
| PRR 9331 | Original | buttons | driver | 5.35 | 0.01 | -5.41 | 0.02 | Yes |

Reset means that the panel was cleared, the player left the seat, proxy speed and direction returned to zero, and the test train was removed from the registry. The view returned to the player's humanoid and the speedometer during travel matched the speed reading within four degrees in every run. [Keyboard tests](KEYBOARD.md) cover H and B. The powered survey of all 69 locomotives used server commands. Only the rows above represent occupied cabs.

## Grade crossing

No. 90 reversed along the main line across the eastern approach sensor near X = −8,854. The sensor responded to actual train parts. The test observed the crossing controller through the pass and removed the train after stopping. Each controller changed state exactly twice.

| No. 90 | Touch events | Warning active through pass | Release after removal |
| --- | ---: | --- | ---: |
| Original | 10 | Yes | 9.98 s |
| Converted | 10 | Yes | 9.95 s |

This checks one crossing controller and its clearance delay. The test did not measure the gate arm angle or simulate simultaneous traffic on multiple tracks.

[Cab runs](../../benchmarks/mesh/cab-runs.json) · [Crossing runs](../../benchmarks/mesh/crossing-pass.json) · [All locomotive tests](TRACTION.md) · [Project guide](../../benchmarks/mesh/README.md)
