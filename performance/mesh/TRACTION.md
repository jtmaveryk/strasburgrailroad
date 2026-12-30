# Locomotive movement checks

Each model ran on the same level track in Studio using the factory rig, the engine's own wheel contacts and one throttle notch. A zero-speed request followed each direction. Empty engines ran under server ownership. Test order alternated by stock ID. No forces or position changes were applied once a locomotive was in Workspace.

Measured 69 paired locomotives. 69 returned all four phases in both forms. Each test allowed 1.8 seconds for movement in each direction and 1.5 seconds for each stop.

| Observation | Original | Converted |
|---|---:|---:|
| Completed checks | 69/69 | 69/69 |
| Moved in opposite directions | 69/69 | 69/69 |
| Both stops below 0.65 studs/s | 69/69 | 69/69 |
| All powered hinges responded | 68/68 | 68/68 |
| Cleanup confirmed | 69/69 | 69/69 |
| Forward median speed magnitude in studs/s | 8.666 | 8.666 |
| First stop median speed magnitude in studs/s | 0.000 | 0.000 |
| Reverse median speed magnitude in studs/s | 8.670 | 8.670 |
| Second stop median speed magnitude in studs/s | 0.000 | 0.000 |

Speed medians use the pairs that passed in both forms. The direction check requires opposite signs and speeds over 0.65 studs/s. The PRR 3730 K4 uses a different drive design and has no powered HingeConstraints. Its movement is evaluated directly.

## Follow-up

All tested engines moved and stopped in both forms.

The [per-engine CSV](traction.csv) retains signed world X velocity, displacement, motion at the control seat, end speed and sample counts. A moving train can face either direction. These short empty runs do not test passenger loads, high-speed operation, all driver inputs or multiplayer handoff.

[Raw captures](../../benchmarks/mesh/traction.json) · [Test fixture](../../benchmarks/mesh/EngineTraction.luau)
