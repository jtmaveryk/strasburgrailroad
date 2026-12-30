# Strasburg Railroad: The Last Spike
## 1/4 | December 2026 development update

**Performance and loading**

Previously, every player downloaded the entire train library when joining. The server now stores the full collection and assembles trains as they spawn. Only the player browsing a spawn board receives the selected preview.

- Converted all **101 original train models** to use meshes. The fleet went from 113,403 parts to 51,375, a **55% reduction**.
- Across 40 spawns per fleet in Studio, average assembly time fell from 502 to 352 milliseconds. That’s **30% less time** to assemble a train.
- With ten trains spawned, the same yard view rendered **51% fewer triangles** after the fleet and mesh updates. Passenger tests also recorded **34–65% less camera shake**.
- Doubled the map’s streaming distance target to 2,048 studs so more of the line can load ahead of a moving train.

**Lighting**

Updated the summer sky, sunlight, clouds and atmospheric haze. Outdoor lamps switch on at dusk and off at sunrise using each player’s MoveSun setting. All 102 indoor lights stay on throughout the day, including those in the spawn room and engine house.

**Buildings and scenery**

Added the **Brick Farmhouse** and **Cape House** with a shared curved driveway, a graded connection to the road and a parking area.

Rebuilt roughly **94 million square studs** of distant terrain across the Meadow Hills, West Meadow Hills, North Meadow Hills and Outer Meadow Hills. The four areas now use 180 hillside meshes with 39,126 triangles in total. Flatter areas use fewer triangles, and the distant hills no longer need collision or shadow calculations. The impact on rendering hasn’t been measured yet.

---

## 2/4 | Track, switches and other changes

**Rail wear and wooden ties**
- Replaced tie decals with **35,161 modeled wooden ties** across the main line, yards and narrow-gauge track. The new ties have weathered oak grain, raised plates and spikes.
- Extended the timbers beneath all 32 switch stands and darkened the ballast in the yard.
- Added oxidized rail sides and a narrow polished band where wheels contact the steel. Guard rails have a duller finish to reflect the difference in wear.
- Combined straight runs into panels of up to 64 ties. This reduced the new tie assembly from 6,706 parts to 2,391.

**Switches and grade crossings**
- Rebuilt all **31 switches**, including the three-way turnout. Added tapered points, frogs, guard rails and wing rails. The points, rods and indicators move together.
- Route arrows show the current alignment. When a train occupies a switch, the switch locks and the display highlights the train blocking it.
- Corrected misplaced rails at the bridge and several switches that caused trains to stop unexpectedly.
- Updated all four grade crossings and repaired two stuck gate arms. Faster trains trigger earlier warnings, and the gates stay down until the last train clears.

**Other fixes**
- Fixed a reverse lockup affecting all nine variants of No. 90. Corrected wheel clearance on two No. 611 variants and PRR 7002.
- Fixed overlapping spawn menus and incorrect track assignments at Paradise. Fast Travel waits for solid ground, and Freecam can load scenery away from the player.
- Fixed coaches disappearing immediately after uncoupling. Uncoupling resets active 15-minute cleanup timers on both ends. Riders, motion, active remote control and connections to other trains protect equipment from removal.
- Reviewed 2,784 scripts for restrictions tied to a specific Roblox place or experience. The review found no active locks.

---

## 3/4 | Coming soon — Rail Drive

**Rail Drive is in beta testing** across 70 locomotive entries and 65 passenger and freight cars.

**How driving changes**

In Legacy Physics, the throttle sets a target wheel speed. In Rail Drive, it controls pulling effort. No. 90 running alone accelerates more quickly than it does with nine coaches, and the engineer needs to allow more stopping distance with a loaded train.

- The locomotive, tender and cars follow the same path through curves and switches. In one Studio test with No. 90 and nine coaches, Rail Drive used **90% less server physics time per step** than the earlier physics-based version of No. 90.
- Engineers can brake the locomotive independently or apply the brakes along the train. Longer trains take more time to respond as air pressure changes.
- Opening the throttle too quickly can spin the drivers. Heavy braking can cause a slide. Sand helps restore traction.
- Steam engines support cold starts, adjustable cutoff and automatic or manual firing. Sixty locomotive entries have a separate fireman’s seat so a second player can manage the fire and boiler water. Diesel switchers have eight power notches.

**Nickel Plate Road No. 765**

The new locomotive and tender represent No. 765 in its modern configuration. The model uses 106 original meshes, 322,670 triangles and 2048 × 2048 PBR textures. We used Lima erection drawings, photographs and CAD references to match the proportions.

- The cab has working gauges, throttle, reverser, brake handles, a spring-loaded whistle lever and two sliding rear windows.
- Exterior details include animated Baker valve gear, rotating bearing caps, a Mars light, classification flags, diamond-plate running boards and white-rimmed wheels.
- Revised tender suspension and wheel alignment corrected a derailment when reversing through a crossover at 18 mph. The revised tender also cleared it at 23 mph without coaches.

---

## 4/4 | Rail Drive beta — Coupling, passengers and sound

**Coupling and switching**

Animated knuckle couplers lock on contact. Click either end to uncouple, pull clear and back up to reconnect. Old connections clear when a train despawns. Coupled cars count toward the train’s weight.

In a Studio test, No. 90 picked up nine Hourly coaches, left eight on the siding, pulled away with one and backed up to collect the rest. Both No. 90 and No. 765 also completed accelerated round trips with nine coaches each.

**Passengers and crew tools**

Passengers can stand, walk between coaches and jump while a train is moving. The Train Remote remembers the selected engine between uses. Track Switch lets crews line clear switches remotely. The Rerail tool can return an empty Legacy Physics train and its coupled cars to the track.

**Dynamic audio and steam effects**
- Open cars pick up more wind as speed increases. Enclosed coaches soften outside sounds while retaining the low rumble of the wheels. Opening either cab window on No. 765 changes the sound inside.
- Wheel clacks follow speed. Curves add flange squeal, switches add wheel impacts, and couplers make a heavier sound when cars meet at higher speeds.
- Steam exhaust responds to speed and effort. No. 765 uses recordings of its own whistle, bell and steam compressor. The whistle keeps its original pitch, and the release changes with the length of the pull.
- The bell clapper moves with the sound. Cylinder drains alternate between sides with a separate hiss. No. 765’s dynamo gives off longer bursts of steam.
- Birds are most active in the morning. Crickets, quieter wind and occasional owls take over at night. Outdoor sounds fade inside buildings based on open doors and windows.
