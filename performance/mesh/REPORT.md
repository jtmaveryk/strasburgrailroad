# Strasburg Railroad train conversion

**[Unpublished Studio version 6158](save-receipt.json)** uses the new trains. Version **6105** and the [original train files](../../archive/studio/6105/README.md) preserve the previous fleet. These changes have not been published.

[Explore the performance dashboard](index.html) · [Compare the train images](visuals/index.html) · [See the four-version history](HISTORY.md) · [Find a locomotive’s controls](keyboard.csv) · [Review the nine legacy mesh failures](MESH-REPAIRS.md)

Hold **H** to sound the main whistle or horn while driving. Tap **B** to start or stop an equipped bell. All 69 selectable locomotives passed the [occupied controls test](KEYS-FLEET.md). See the [passenger camera results](PASSENGERS-AUTO.md) and [uncoupled rolling distances](COAST.md) for ride changes.

## Results at a glance

The strongest improvements were lighter train models, fewer long frames while trains spawned and less camera shake when riding. Ten trains in the yard used **14,619 → 7,862 parts** including the invisible running gear. Both clean sessions showed **43.1% fewer yard triangles** and **9.3–9.4% fewer draw calls**.

Frame rate varied. The original ten-train yard median was **49.78 FPS**. The first clean test gave **46.74 FPS** and the repeat in a fresh Play session gave **51.98 FPS**. Render CPU went up in the first session and down in the next. I kept both results. The [standing-player comparison](STANDING.md) and [other within-session trials](ARRIVALS.md) use the same map for both fleets to help separate the effects of train geometry and Studio conditions.

Across two groups of occupied passenger tests, camera shake fell 34–65% while both builds ran at 60 FPS. All 14 car sets completed the physical coupling tests. A detached Hourly coach rolled farther after release. Allow more room if switching cars at speed.

With the player standing near the tracks, the converted trains improved average yard FPS by **5.3%** and reduced frames over 32 ms during spawning by **63.8%**. In the earlier test with the character anchored, the client recorded 33 → 11 frames over 32 ms during arrivals. Its slowest frame on converted trains was about 88 ms on Hourly. These measurements come from one PC and private Studio playtests. They do not predict the frame rate on another player’s device.

## Standing by the tracks

I repeated the comparison with a player standing on the ground. Both libraries ran under the final scripts on the converted map. I tested each twice in each location, reversing the order. The server had all ten trains. The player received train parts for seven, with the three at Paradise outside the streamed area. The yard camera was fixed. The standing camera looked toward the tracks from each location.

| Player location | Yard FPS | Change | Standing view FPS | Yard p95, ms | Frames over 32 ms during spawns |
|---|---:|---:|---:|---:|---:|
| Engine house | 49.25 → 52.35 | +6.3% | 57.38 → 59.74 | 21.94 → 20.48 | 28 → 10 |
| Station | 52.09 → 54.38 | +4.4% | 59.99 → 59.99 | 20.67 → 19.73 | 30 → 11 |

Across 40 arrivals per fleet, frame rate went from **50.76 to 53.99 FPS**. Frames longer than 32 ms fell from **58 to 21** (−63.8%). The 99th percentile frame time went from 30.00 to 23.90 ms and the longest frame from 91.53 to 53.01 ms. The server recorded 68 → 22 intervals over 32 ms. Mean factory time was 501.8 → 351.7 ms.

With all ten spawned, the yard averaged 50.67 → 53.36 FPS (+5.3%), 4.96 → 4.18 million triangles and 4,843.5 → 4,509.8 draw calls. The static displays and scenery stayed fixed so this comparison measures the change in spawned trains. GPU timing varied between repeats. For example, the original yard at the station showed 4.99 and 1.36 ms at almost the same triangle count. [All eight standing runs](STANDING.md) · [Frame times by spawn](standing-spawns.csv) · [All 24 camera readings](standing-views.csv)

## What changed on the trains

| Scope | Parts before | Parts after | Change |
|---|---:|---:|---:|
| Entire 101-model catalog | 113,403 | 51,375 | −54.7% |
| 83 selectable models within that catalog | 105,903 | 46,911 | −55.7% |
| 66 display models in the world | 7,932 | 4,140 | −47.8% |
| 76 converted displays and stored models | 12,331 | 7,630 | −38.1% |

The rows overlap. The conversion covers all 101 templates, 54 displays, 22 other stored models and 61 loose wheelsets. Twelve displays already using meshes and three stored references retain their earlier geometry. Individual models use a mix of visual meshes, working parts and invisible contact or weight parts. The catalog still contains all 984 seats and 2,626 hinges. It went from 30,215 unions to 14,006 without making any new unions.

[The Last Spike asset ledger](assets.csv) lists 1,316 uniquely named group uploads under creator 445190. There are 964 unique assets in use across 1,989 placements, including 238 in Workspace. The other 352 are earlier revisions. The biggest installed mesh has 15,660 triangles. Summing every placement across all models, including library copies, gives 13,100,284 faces. The render comparisons measure what the camera actually drew.

[Model counts and source IDs](models.csv) · [Before and after images](visuals/index.html) · [Originals and restoration](../../archive/studio/6105/README.md) · [Maintenance notes](../../tools/mesh/README.md)

## Display trains

Nine of ten static camera positions showed fewer scene triangles and fewer draw calls. The Metroliner view matched exactly on both counts. Summing the ten separate views gives 17,811,847 → 9,826,865 triangles (−44.8%) and 7,742 → 6,851 calls (−11.5%). All ten views stayed near 60 FPS. The same scenery can appear from more than one position. These are camera readings, so the totals count it each time.

## Ten trains in the yard

Each column shows the median of three captures. Each session reused the same ten trains across those three captures. The last two columns both compare with version 6105. The time columns are in milliseconds.

| Measurement | Original | First session | Second session | First change | Second change |
|---|---:|---:|---:|---:|---:|
| Yard FPS | 49.78 | 46.74 | 51.98 | -6.1% | +4.4% |
| Yard frame time, 95th percentile | 21.21 | 22.48 | 20.20 | +6.0% | -4.8% |
| Yard longest frame | 22.77 | 23.89 | 22.89 | +4.9% | +0.5% |
| Yard triangles | 7,357,807 | 4,184,985 | 4,185,211 | -43.1% | -43.1% |
| Yard draw calls | 4,986 | 4,518 | 4,524 | -9.4% | -9.3% |
| Yard render CPU | 17.70 | 18.60 | 16.50 | +5.1% | -6.7% |
| Yard GPU | 6.46 | 5.93 | 5.92 | -8.2% | -8.3% |
| Engine house exterior FPS | 56.67 | 53.33 | 59.97 | -5.9% | +5.8% |
| Engine house frame time, 95th percentile | 18.72 | 19.83 | 17.80 | +5.9% | -4.9% |
| Engine house triangles | 3,040,529 | 1,864,298 | 1,865,490 | -38.7% | -38.6% |
| Engine house draw calls | 2,329 | 2,008 | 2,007 | -13.8% | -13.8% |
| Server physics | 1.490 | 0.568 | 0.621 | -61.9% | -58.3% |
| Server physics, 95th percentile | 1.633 | 0.691 | 0.754 | -57.7% | -53.8% |
| Server Heartbeat, 95th percentile | 1.689 | 1.741 | 1.671 | +3.1% | -1.1% |
| Server instances | 352,710 | 270,145 | 270,143 | -23.4% | -23.4% |
| Moving primitives | 570 | 28 | 28 | -95.1% | -95.1% |
| Active contacts | 4,043 | 3,022 | 3,022 | -25.3% | -25.3% |
| Client memory reading, MB | 8,757.6 | 6,675.2 | 6,644.4 | -23.8% | -24.1% |
| Server memory reading, MB | 8,760.1 | 6,680.6 | 6,645.1 | -23.7% | -24.1% |

The original and new runs use the same cameras and the same order of server spawns. Moving primitive and contact counts depend on when assemblies go to sleep. The idle physics improvement is much larger than the reduction measured with moving trains. Studio memory figures include other work in the process, including cached content. Network activity in local Play is unlike a public server.

## Other views

These pairs show the first session using the same camera as the original. The dashboard’s Session check tab shows the second. The 0, 1 and 5 rows show one capture per count. The additional shed, platform and yard views use ten trains. The display cameras follow removal of the test fleet. Read each row as original → converted.

| Camera | FPS | Frame p95, ms | Triangles | Change | Draw calls | Change |
|---|---:|---:|---:|---:|---:|---:|
| Yard · 0 | 59.98 → 60.14 | 17.43 → 17.46 | 5,352,024 → 2,994,640 | -44.0% | 2,112 → 2,036 | -3.6% |
| Engine house · 0 | 60.01 → 60.02 | 17.46 → 17.56 | 1,470,147 → 1,136,262 | -22.7% | 1,080 → 1,258 | +16.5% |
| Yard · 1 | 59.99 → 58.80 | 17.64 → 18.16 | 6,070,147 → 3,282,704 | -45.9% | 2,558 → 2,318 | -9.4% |
| Engine house · 1 | 59.99 → 59.98 | 17.26 → 17.42 | 2,471,533 → 1,468,638 | -40.6% | 1,813 → 1,537 | -15.2% |
| Yard · 5 | 49.77 → 45.80 | 21.90 → 24.04 | 7,354,503 → 4,185,108 | -43.1% | 4,984 → 4,514 | -9.4% |
| Engine house · 5 | 59.41 → 53.43 | 17.73 → 19.97 | 2,779,219 → 1,698,995 | -38.9% | 2,025 → 1,722 | -15.0% |
| No. 611 in shed | 56.24 → 49.53 | 18.77 → 21.52 | 2,014,916 → 1,610,635 | -20.1% | 2,034 → 2,092 | +2.9% |
| Platform | 60.25 → 53.75 | 17.86 → 19.61 | 3,411,707 → 2,294,050 | -32.8% | 3,491 → 3,325 | -4.8% |
| Additional yard view | 48.30 → 47.11 | 22.25 → 22.25 | 7,341,726 → 4,171,284 | -43.2% | 4,976 → 4,506 | -9.4% |
| Display · PRR | 59.98 → 59.99 | 17.35 → 17.39 | 627,409 → 617,352 | -1.6% | 710 → 689 | -3.0% |
| Display · Metroliner | 60.00 → 59.99 | 17.44 → 17.32 | 570,539 → 570,539 | 0.0% | 352 → 352 | 0.0% |
| Display · Vintage | 60.00 → 59.99 | 17.35 → 17.55 | 4,893,739 → 2,222,541 | -54.6% | 993 → 884 | -11.0% |
| Display · Coach | 60.02 → 59.98 | 17.33 → 17.69 | 1,570,503 → 988,987 | -37.0% | 409 → 374 | -8.6% |
| Display · SW9 | 60.01 → 60.14 | 17.67 → 17.36 | 5,367,220 → 2,782,010 | -48.2% | 2,755 → 2,098 | -23.8% |
| Display · Hoppers | 60.01 → 60.00 | 17.18 → 17.33 | 1,411,509 → 769,484 | -45.5% | 704 → 697 | -1.0% |
| Display · Hoppers, broadside | 60.02 → 60.01 | 17.48 → 17.24 | 1,572,130 → 771,407 | -50.9% | 641 → 638 | -0.5% |
| Display · Cabooses | 59.97 → 60.01 | 17.34 → 17.41 | 1,027,919 → 620,764 | -39.6% | 573 → 538 | -6.1% |
| Display · Wagons | 60.00 → 60.04 | 17.68 → 17.41 | 327,371 → 207,701 | -36.6% | 286 → 267 | -6.6% |
| Display · NW | 59.98 → 60.02 | 17.23 → 17.42 | 443,508 → 276,080 | -37.8% | 319 → 314 | -1.6% |

[Dashboard](index.html) · [All metrics in CSV](comparison.csv) · [Original captures](before.json) · [New captures](after.json) · [Original displays](static-before.json) · [New displays](static-after.json)

## Why the FPS measurements differ

In the slower session, removing the fleet and spawning it again gave 46.14 FPS at ten trains. A second Play session changed the timing even on the unchanged Metroliner camera. That view had 570,539 triangles and 352 draw calls in every capture. Render CPU was 8.72 ms on the original build, 10.42 ms in the first converted session and 8.37 ms in the second. The timing difference persisted even where the geometry counters matched.

The original benchmark positions the player locally. The server can still have the character at spawn, which affects physics ownership. In a separate check I matched both positions and the moving-part count fell sharply. Returning the server to the start left the frame rate high. Time to settle, ownership and position can all affect this reading. [Session and ownership checks](RECHECKS.md).

Two views still used more draw calls. Without a train in the engine house, the exterior camera rose from 1,080 to 1,258 calls in the first session and 1,263 in the second, while staying near 60 FPS. With ten spawns the same exterior camera used 13.8% fewer calls. The close view of No. 611 in the shed went from 2,034 calls to 2,092 and 2,090. Its triangle count fell about 20%, but it ran below the original 56.24 FPS in both sessions (49.53 and 55.07).

## Looking back to the earlier fleet work

The [four-version history](HISTORY.md) starts after the initial map work. The first ten-train yard reading changed from 38.26 FPS at rollback 6058 to 46.74 FPS at 6158, up 22.2%. The same reading went from 8.46 million to 4.18 million triangles and 5,103 to 4,514 calls. Server physics in that sample changed from 2.343 to 0.568 ms. This spans the earlier fleet migration, map changes and train conversion. The [earlier fleet dashboard](../fleet.html) keeps the original comparisons.

## What players see while trains spawn

In a separate Studio session I recorded the client as ten trains arrived. I ran the original library first and last, with the converted trains in the middle two runs. The camera, converted scenery and factory scripts stayed the same. Each library contributed 20 windows of 3.5 seconds. The client received all ten model roots. In the subsequent yard check only seven contained physical train parts on the client. The three distant sets at Paradise had no local geometry.

| Measurement during arrivals | Original | Converted | Change |
|---|---:|---:|---:|
| Average FPS | 54.77 | 58.17 | +6.2% |
| Frame time at the 99th percentile | 28.52 ms | 21.53 ms | −24.5% |
| Client frames over 32 ms | 33 | 11 | −66.7% |
| Client frames over 50 ms | 6 | 3 | −50.0% |
| Slowest client frame | 89.81 ms | 87.63 ms | −2.4% |
| Server intervals over 32 ms | 35 | 16 | −54.3% |
| Slowest server interval | 110.56 ms | 92.67 ms | −16.2% |

The Hourly coaches still produced the longest delay on the converted fleet. Their slowest frame was 87.63 ms, up from 86.58 ms. The number of slow frames during their two arrivals fell from 16 to six at the 32 ms threshold.

With all ten on the server, the average of the two settled yard readings improved from 53.96 to 56.73 FPS, with 4.96 million → 4.19 million triangles and 4,843 → 4,519 draw calls. Both libraries were in memory. This helps separate the effect of the train templates from other changes between the saved builds. [Frame timings and all four orders](ARRIVALS.md) · [Individual arrivals](arrivals.csv)

## Rendering each model

All 101 models used fewer triangles in the matched isolated camera views. Draw calls fell on 100. The FlatCar Freight Set went from 110 to 111 calls while its triangle count fell from 157,588 to 88,129. The table adds the measurements for each model viewed by itself. No camera showed all 101 trains together.

| Group | Models | Triangles | Change | Draw calls | Change |
|---|---:|---:|---:|---:|---:|
| Locomotives | 69 | 30,014,357 → 16,142,831 | −46.2% | 19,726 → 12,674 | −35.7% |
| Selectable car sets | 14 | 4,623,200 → 2,302,254 | −50.2% | 3,987 → 3,596 | −9.8% |
| Unlisted templates | 18 | 29,991,356 → 15,069,989 | −49.8% | 2,701 → 1,950 | −27.8% |
| All | 101 | 64,628,913 → 33,515,074 | −48.1% | 26,414 → 18,220 | −31.0% |

Across 22,534 frames in isolated views, the median frame rate stayed at 60.0 FPS. Median GPU time per view fell from 0.271 to 0.237 ms. The isolated train camera used 48° to frame each model and a new empty background sample before every reading. [Per-model results](RENDERING.md) · [Render CSV](render-pairs.csv).

## Startup and running gear

The first full pass included 166 factory spawns. Median time fell from 462.50 to 160.13 ms. The median change within individual models was −126.39 ms. Intervals over 32 ms fell from 106 of 13,182 to 55 of 12,323. Every test copy was released from the registry.

The second pass reversed the order on every model. Median spawn fell from 480.60 to 125.95 ms. Intervals over 32 ms fell from 138 to 68. Seventy-seven of 83 models appeared faster. Across six pairs each, the nine-car Hourly set improved from 928 to 656 ms. Percy took about 3 ms longer and Mixed Freight at Paradise took about 7 ms longer. Both were slower on all six attempts, though their median worst frame was shorter. The [repeat report](SPAWNS.md) lists all 214 pairs.

The raw comparison flagged 11 differences. Each mapped to a documented repair on that specific train. PRR 9331 and SRC 33 regained touch on both coupler ends. The 24 new support welds on ten templates kept covers, switches, lights, flags, markings and effects in place. The originals lost 87 parts during startup in that pass. The converted fleet lost none. Maximum support displacement was under 0.0001 stud. [Spawn checks and all raw flags](ROADWORTHY.md) · [Repeat trials](SPAWNS.md).

The two full startup passes retained all 234 powered hinges, 928 seats and 267 couplers on the selectable models. The largest measured difference in finite assembly mass for any one train was 0.0017%. That check excludes infinite mass. The distribution of the mass changed deliberately on selected cars.

The archive contains 266 incomplete hinges on 51 templates, including 186 with both references empty. The checks compare them to the original records. Guessing which assemblies to join could lock an axle or a valve mechanism, so those references remain unchanged. [Original hinge survey](original-hinges.json).

## Earlier ride tests and handling

The ride tests use No. 90, physical couplers and the original drive system. The car probes measure vertical and sideways speed. The occupied runs also measure short-term displacement of the actual first-person camera. These are separate measurements.

| Occupied coach | Camera motion in studs RMS | Change | FPS | Scene triangles | Draw calls | Server physics |
|---|---:|---:|---:|---:|---:|---:|
| Cherry Crest | 0.02684 → 0.01394 | −48.0% | 58.05 → 59.84 | −20.8% | −1.9% | −15.0% |
| Walnut Hollow | 0.04505 → 0.01446 | −67.9% | 55.61 → 58.42 | −17.3% | unchanged | −14.4% |

The first series used the same geometry before the seating and registration changes. It covered 10,849 frames in eight rides. The passenger and all coupler links stayed in place. Walnut Hollow's typical frame time improved, though the median worst frame rose from 25.0 to 27.4 ms. [Read the occupied tests](PASSENGERS.md).

- On the bend, empty Half Hourly, Hourly and Pennsylvania coach sets showed 67–75% less vertical and lateral motion at matched speed. The hoppers improved 23%. Rear travel under braking increased by 1.3–2.9% on those coach sets. The original Half Hourly missed the 12-second settling window twice. [Repeated train and individual car tests](RIDES.md).
- Centering 32 hidden wheel contacts and reducing rebound on four N5b guides reduced peak sideways speed at boxcar pickup by 81%. The front coupler's peak offset increased by 0.028 stud. At the higher test speed, motion fell 30% on the boxcar set and 6% on Cinder Catcher. The three freight sets also received 22 corrected coupler mounts. [Pickup and faster running](HANDLING.md).
- The contact survey matched the dimensions, shapes and grip of the 2,321 named running parts. Of the original 19,966 collidable parts, 393 small surface fittings on a hopper became part of the visual shell. The comparison excludes density, rebound and position, which changed on selected trains. [Contact checks and road clearance](CONTACTS.md).
- The updated passenger script watches the occupied seat. Removing a neighboring nine-car train now triggers zero seat checks, down from 5,369 per seated test player. Registering long coach sets in pairs reduced server intervals above 32 ms from 43 to 25 in the scheduling experiment. All six cancellation checks succeeded. [Seat and registration tests](SEATS.md) · [Assembly trials](ASSEMBLY.md).

## Riding after the script changes

These comparisons used the same two passenger seats with the final registration and seat scripts. The first group kept the physics on the server. For the second, Roblox could assign the moving train to the player at boarding. Each row summarizes two pairs with the order reversed. Camera movement is a short-term vertical and sideways displacement in studs RMS. Lower readings mean less movement.

| Physics setting | Seat | Camera movement | Change | FPS | Frame p95, ms | Triangles | Draw calls |
|---|---|---:|---:|---:|---:|---:|---:|
| Server | Cherry Crest | 0.02063 → 0.01352 | -34.4% | 60.00 → 60.00 | 18.81 → 18.54 | 831,999 → 641,530 | 923 → 876 |
| Server | Walnut Hollow | 0.03957 → 0.01590 | -59.8% | 60.00 → 60.00 | 18.88 → 18.66 | 900,424 → 680,638 | 994 → 940 |
| Automatic | Cherry Crest | 0.03590 → 0.01436 | -60.0% | 60.00 → 60.00 | 18.61 → 18.69 | 827,240 → 640,272 | 924 → 876 |
| Automatic | Walnut Hollow | 0.04114 → 0.01440 | -65.0% | 60.00 → 60.00 | 18.91 → 18.70 | 894,184 → 679,620 | 994 → 939 |

The two rechecks captured 22,458 client frames. Server processing times can change with ownership. Compare the client’s motion within each group. [Server recheck](PASSENGERS-FINAL.md) · [Automatic recheck and owner samples](PASSENGERS-AUTO.md).

In all eight automatic runs the player owned the complete train at every sampled point during travel. Across both series all 16 rides retained the rider and couplers. All eight converted runs settled within the 12-second window. The original Half Hourly train missed that window twice under automatic ownership. One of those pairs began braking outside the speed tolerance, so its stopping distance is omitted. Under server ownership the average rear travel for that set was 17.43 studs on both builds.

Under automatic ownership the rear of the nine-car Hourly set traveled 2.28 studs farther in one run and 1.18 studs less in the repeat. The server measures from the moment it issues the command. Network delay and slack can affect those distances. Camera shake improved in every pair, while frame rate reached the 60 FPS cap on both builds.

## Connecting complete trains

No. 90 backed into the separate cars of all 14 selectable sets. I ran the four principal sets once per build and the other ten twice per build in opposite orders. All 48 runs kept their links through the stop check. That covers 212 individual pickups. The original Half Hourly was the one train still moving after the 12-second limit. Its rear speed at the brake command differed by 3.1% between builds, so the stopping distance comparison for that pair is excluded.

| Train | Bend motion | Change | Server physics, ms |
|---|---:|---:|---:|
| Half Hourly | 2.678 → 0.646 | −75.9% | 5.233 → 4.571 |
| Hourly | 2.245 → 0.643 | −71.3% | 5.775 → 5.145 |
| Pennsylvania | 1.804 → 0.689 | −61.8% | 5.015 → 4.215 |
| Santa Fe | 1.489 → 0.972 | −34.7% | 4.838 → 4.083 |
| Boxcars | 2.742 → 2.015 | −26.5% | 3.727 → 3.032 |
| Hoppers | 0.940 → 0.739 | −21.3% | 3.944 → 3.197 |
| Cinder Catcher | 0.912 → 0.931 | +2.1% | 3.560 → 2.820 |

Each set used less server physics time. Giving each set equal weight, mean physics time fell from 4.477 to 3.756 ms, a 16.1% reduction. This averages the trial medians within each set. Bend motion measures vertical and lateral speed at the car probes in studs/s RMS. All runs reached matched speeds on the bend.

The other seven sets changed between −0.3% and +1.4% in bend motion. Cinder Catcher rose 2.1% in these trials, despite better tracking and less motion in the higher-speed check. I kept its centered wheel contacts. The maximum attachment gap fell from 1.268 to 1.049 studs on Mixed Freight, 1.206 to 1.050 on the Paradise variant and 1.221 to 1.070 on Vintage Freight.

[All 14 sets, with each order and stopping distance](CONTACT-RIDES.md) · [Earlier comparisons on ten sets](ADDITIONAL.md) · [Per-run CSV](contact-rides.csv)

## Rolling after uncoupling

All 44 powered releases stopped on level track. At notch three, the detached leading car on the Hourly set traveled 18.53 → 26.61 studs, an extra 8.08 studs on average across two matched pairs. It took 0.68 seconds longer to settle. Half Hourly coasted 2.26 studs farther and Pennsylvania 1.37 studs farther. At notch one the largest change was 1.44 studs on Hourly.

The complete nine-car train remained coupled for the ordinary braking check. Its rear traveled 20.77 → 20.55 studs in the contact test and 20.14 → 20.61 in the earlier trials. At the measured speeds, the extra rolling distance of a detached car did not repeat when the locomotive was braking the full train. The [uncoupling tests](COAST.md) list the different results for single released cars and for a separate controlled impulse.

## Higher speed and a downhill stop

No. 90 repeated the pickups at notch four and stopped on a 0.25° descent. All six trains kept their connections. I measured any remaining motion over 15 seconds, starting 0.6 seconds after selecting neutral.

| Passenger set | Bend motion | Rear braking travel, studs | Extra rear movement in 15 seconds, studs |
|---|---:|---:|---:|
| Half Hourly | −78.3% | 21.18 → 21.70 | 0.935 → 0.000 |
| Hourly | −77.8% | 25.39 → 25.58 | 0.000 → 0.001 |
| Pennsylvania | −64.2% | 18.00 → 18.31 | 0.005 → 0.000 |

The three converted trains stayed under the 0.4 studs/s threshold throughout the added observation. The original Half Hourly missed the 12-second settling window and still showed movement in the final five seconds. These are [six runs on one grade](GRADE.md), with one pair per set.

## Driving and coupling

Hold **H** for the main whistle. PRR 9331, SRC 33, SRC 8618 and Strasburg Mavis use their horns. Tap **B** to start or stop an equipped bell. It operates the swinging bell on 56 engines and sound on nine. Dummy Thomas, Lady, Percy and Strasburg Thomas have muted bell references.

- The [key assignments](keyboard.csv) matched all 69 engines at spawn. Five [occupied driver tests](KEYBOARD.md) checked input, release and dismount. The whistle continued while the mouse or H was still held. Typing in a focused field sent no extra commands.
- I tested [the occupied cab on every selectable engine](KEYS-FLEET.md). All 69 passed. The client recorded 276 input events and the server received 268 signal commands. The two B taps in each of four engines with muted bells produced no command. All 143 selected sound instances loaded and advanced on the client. The automated sequence used a temporary muted test mix, so it checks playback timing and leaves loudness for a listening test.
- The [six driving checks](KEYS-MOVING.md) used the cab controls on No. 90, No. 611 and PRR 9331. Pressing and releasing H and B in forward and reverse sent no power requests or changes to the motor targets.
- All 69 engines moved in both directions and stopped twice in each build. Median forward and reverse speeds remained 8.666 and 8.670 studs/s. PRR 3730 K4 has a different drive arrangement. The other 68 all responded at their motor hinges. [Powered tests](TRACTION.md).
- A driver used the on-screen buttons in ten runs across No. 90, the K4, No. 611, Black Livery 89 and PRR 9331. All cabs reset on exit. Both versions of No. 90 also triggered and cleared the crossing controller on the test route. [Cab and crossing checks](CONTROLS.md).
- With both coupler ends tested twice on PRR 9331 and SRC 33, physical connections to a stationary coach went from 0 of 8 to 8 of 8. All converted pickups stayed connected through the pull and stop. [Diesel tests](DIESELS.md).
- The two repaired switch contacts follow the working parts. The switch tests cover 64 contact cases. The [road experiment](CONTACTS.md) also showed that resetting the legacy collision group by its displayed name could stall a train. The original slab remains in place.

## Where the work remains

These six selectable trains had the highest triangle counts or draw calls after conversion. The columns use the isolated views and the mean spawn time across the two complete passes. The [targeted repeat tests](SPAWNS.md) measure a different sample. The nine-car Hourly set still uses the most draw calls and has the longest factory time in the two full passes.

| Train | Triangles | Draw calls | Mean spawn, ms |
|---|---:|---:|---:|
| Hourly Coaches | 604,010 → 395,877 | 1,095 → 1,042 | 886.5 → 655.5 |
| N&amp;W Class J #611 Snow | 873,926 → 404,378 | 432 → 297 | 1253.0 → 628.9 |
| Pennsylvania Coach Set | 648,887 → 260,109 | 512 → 478 | 636.7 → 600.1 |
| N&amp;W Class J #611 | 848,462 → 378,915 | 430 → 295 | 1360.9 → 582.8 |
| Half Hourly Coaches | 514,100 → 323,099 | 844 → 773 | 639.2 → 525.8 |
| Santa Fe Coaches | 564,915 → 226,332 | 332 → 299 | 516.4 → 504.1 |

## How the remaining draw calls break down

I measured the six trains above with one group of parts or images hidden at a time on a disposable copy. The largest remaining draw cost on all six came from decals and tiled textures. On Hourly, hiding all 1,395 image layers changed 1,042 calls to 167. That would remove lettering, windows and trim. The corresponding change on No. 611 was 295 to 185. Removing the remaining visible unions on the Hourly set cut 242,630 triangles in the same view, but also exposed details behind them and raised draw calls by 102. Removing a visual layer can change what the renderer can see. The differences cannot be added together. [All 42 tests](DRAW-COSTS.md).

The [fine texture trial](TEXTURE-COST.md) limited the test to three faint repeating finishes on small opaque parts. The six distant views summed to 2,854 → 2,522 calls (−11.6%) and 1,093,860 → 1,041,859 triangles (−4.8%). All six close views kept their triangle and draw counts. Resetting the camera field of view before each new train corrected a framing mismatch in an earlier discarded test. On the accepted run every full-view triangle count matched the corresponding control.

In the stationary yard the trial saved 162 draw calls, about 3.6%. The moving camera averaged 56.18 → 56.35 FPS, with p95 frame time at 20.58 → 20.72 ms. I kept the full textures because this gave little evidence of smoother gameplay.

## Remaining issues and scope

- All 101 paired render tests finished. Twenty models had at least one pre-existing content failure in the first capture. No new mesh ID appeared among those failures. Correcting the repeated asset prefix on two decals restored their image. [Decal recheck](../../benchmarks/mesh/decal-check.json).
- Two original mesh references still failed to load. ID 431446104 serves five small Cagney parts. ID 7132769403 serves four safety-valve details across RDG 1887 and SRC 4. I kept those objects and IDs so their original shapes can be restored. [Nine-part repair list](MESH-REPAIRS.md) · [Studio positions in CSV](mesh-repairs.csv).
- This pass silenced 25 more confirmed sound failures. In total, 242 Sound objects retain their original IDs for repair. Thirteen switch scripts retain the prior audio setting. [Changed sounds](legacy-sounds.json) · [Restoration notes](../../tools/mesh/README.md).
- Inspect close views in the [comparison gallery](visuals/index.html). Consolidated surfaces can differ at fine round edges, seams and wood shading. Six display or stored models gained 1–11 parts where new visuals sit over retained parts. [Parts, collisions and retained unions](GEOMETRY.md).
- The comparisons use Studio on one PC. They cannot establish mobile frame rates, network costs on a public server, ownership handoffs between multiple players, or behavior on every switch and grade. I would test a driver and a passenger on separate devices, a busy yard and a longer downhill stop with passengers before publishing.

## Reproducing the measurements

Use the [fixture guide](../../benchmarks/mesh/README.md) for the complete sequence. The yard and display captures use streaming, 1296 × 764, level 21 graphics, a 70° field of view and matching time of day. The same ten models entered in the same order. Yard timings use a 3.5-second capture and server timings cover about four seconds. Each static camera ran for 2.5 seconds with the test fleet removed. Single-model tests used a 48° camera, an empty background and identical framing for each pair. The external Adonis loader was disabled during Play checks and restored in the saved edit.

Original templates were present only during paired tests. The standing-player recheck was run after saving, in a temporary Play server. Original and converted templates ran under the same factory within each pair. Measurements from the earlier [map](../RESULTS.md) and [fleet](../FLEET.md) passes use separate baselines. Adding their percentages to these changes would be misleading.

## Save and verification

I saved the tested place once after removing the comparison models and conversion tools. The [Studio save response](save-receipt.json) confirms **Team Create version 6158**. The open edit session continued reporting the version it loaded, 6129. The inventory records that value in `version` and the save response in `savedVersion`. The benchmark comparison uses the saved version number. The post-save checks used the open edit and the save response. They do not represent a new download of the place.

During preparation, a preview job exhausted Studio memory and I reopened the edit. I recovered the earlier upload receipts. The complete group inventory now reconciles with the installed meshes. Before and after saving, I checked 964 active mesh IDs and 1,989 placements, all 86 live menu references, all 33 runtime source fingerprints, the two ticket tools and the truck’s parking script. The nine objects still needing mesh repair kept their source IDs and coordinates. The external loader is enabled in Edit. The final clean Play captures recorded no script or sound failures in the checked log categories.

[Release inventory](release.json) · [Edit checks](release-check.json) · [Runtime sources](runtime-current.json) · [Clean logs](clean-logs.json) · [Original models](../../archive/studio/6105/README.md)
