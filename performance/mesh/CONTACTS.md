# Train contact checks

Across all 101 catalog templates, the original and converted fleets have **2,321** named wheels, wheel colliders and guides with collision enabled. For each model the check compared the count of each part type and name, shape, dimensions, both stored collision fields, massless flag, touch setting, friction and friction weight. Dimensions and friction are rounded to four decimal places. No entry changed in that comparison.

| Template property | Original | Converted |
| --- | ---: | ---: |
| Collidable parts | 19,966 | 19,573 |
| Parts with touch enabled | 51,664 | 42,709 |
| Collidable parts with queries enabled | 19,961 | 19,568 |
| Named wheels, colliders and guides | 2,321 | 2,321 |

The difference of 393 collidable parts is entirely on the N&W heavy coal hopper in Mixed Freight. All 393 are small surface fittings measuring 0.15 stud on each axis. They weigh 5.45 units together. Their visual mesh and the replacement mass are separate from the rails and running gear. The other 88 collidable parts named Part in those hopper bodies still match their original positions, rotations and sizes. Many decorative parts used to have touch enabled even when they could not collide. A lower touch count does not imply the same reduction in events.

The contact check covers dimensions and grip. The 32 contacts in [the alignment log](axle-alignment.json) moved sideways by 0.417 stud without changing size or orientation. The [handling tests](HANDLING.md) measure pickup and high-speed behavior.

The guide survey does not compare density or rebound. The ride tuning deliberately changes those values for selected models. The [ride tests](RIDES.md) and [other train runs](ADDITIONAL.md) measure the assembled vehicles.

## Road near the bend

The original 1,778 × 7 × 28.25 stud slab near X = −10,014 is 0.081 stud below the rail. In Edit its legacy numeric collision group is 2 and the group name reads Default. Checking actual interactions with `CanCollideWith` shows the slab excludes train guides and accepts ordinary contacts. The rails still accept the guides.

A temporary server-only experiment assigned the default group by name. This forced the numeric ID to 0 in a subsequent trial. No. 90's leading guide then hit the slab and stalled. Restoring the original numeric group via obstacle let the same seven-car train pass with no physical guide impacts. The slab in the edit model was left untouched. A touch event by itself was insufficient evidence of a collision.

[Contact counts](contact-comparison.json) · [Small fitting measurements](hopper-fittings.json) · [Road observations](../../benchmarks/mesh/road-clearance.json) · [Contact fixture](../../benchmarks/mesh/CheckTrainContacts.luau) · [Road fixture](../../benchmarks/mesh/RoadClearance.luau)
