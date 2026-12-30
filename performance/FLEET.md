# Strasburg Railroad · Performance report

[Interactive dashboard](fleet.html) · [Fleet CSV](fleet-comparison.csv) · [Route CSV](map-comparison.csv) · [Matched replay CSV](fleet-replay.csv) · [Source and settings](../README.md)

**Development place 5690559708.** Pre-fleet rollback **6058**. Tested version **6085**. Both saves are unpublished.

## What changed for a player

- **The busy yard saw the largest reduction in rendered geometry.** With ten trains spawned on the server, the yard went from 38.26 to 48.25 FPS and rendered 1.70 million fewer triangles per frame. A second reading with the trains settled was 38.84 → 46.11 FPS. The earlier updated run also improved on the baseline at 43.23 FPS.
- **The engine-house view ran faster despite a small increase in draw calls.** At ten trains the view rose from 43.35 to 54.72 FPS. Draw calls increased 1.2% and triangles decreased 7.0%. Both main cameras still fell short of a steady 60 FPS at high load.
- **The whole train library no longer arrives with each player.** ReplicatedStorage in Play went from 168,525 descendants to 64. The number of enabled server scripts embedded in the ten spawned sets fell from 417 to 40. The server also runs shared controllers.
- **Spawn stalls became less frequent, with some severe outliers.** Across the 83-model paired sweep there were 136 → 81 gaps longer than 32 ms. The worst individual gap grew from 282 to 296 ms. Large locomotives still warrant attention.
- **Automatic parking reduced simulation work.** The truck stopped keeping 348 physics parts awake when idle and far from players. The isolated test cut median empty-server physics time by about 52%. The benefit disappears close to the vehicle.

These are single-player Studio measurements. A populated server, a phone and a moving consist can behave differently. Use the range of runs to judge the improvement.

## Fleet measurements

### How to read these figures

The fleet baseline is the development place at version 6058, after the initial spawner, streaming and scenery work. The final run used the updated edit model with the temporary copies of the original trains removed. The final work was saved after the tests. The [earlier review](RESULTS.md) covers the original streaming change. The [matched replay](#matched-yard-replay) and [individual spawns](#all-83-spawnable-templates) answer different questions. Their percentages cannot be summed.

- **Setup.** Single-player Studio Play, 1,296 × 764, quality 21, approximately 60 FPS limit. The admin loader was isolated for the timed tests and restored in Edit. Both runs used the same fixed cameras, anchored character location and spawn order. The order was #611, SRC 90, Hourly Coaches, Half Hourly Coaches, Santa Fe Coaches, two freight sets and three Paradise sets. The number is the total on the server. Some stock, particularly at Paradise, was outside the camera or streaming radius.
- **Samples.** Each main camera settled for one second and recorded at least 3.5 seconds. FPS is total frames divided by elapsed time. P95 is the time at or below which 95% of the frames finished. Draw calls, triangles, CPU and GPU are medians. Server samples ran for at least four seconds separately at each count. Server physics time measures simulation work per step. A 50% drop there does not double FPS.
- **Variation.** Some Play sessions stopped updating render counters. The reported runs had distinct geometry readings across the camera changes. The tests used short windows across separate sessions. Cache state, scene contents, nearby traffic, model settling and other work on the computer may change results. Team Create edits were occurring during this work. A change in total map geometry or timing cannot be credited to one edit without an isolation test.
- **Records.** Open the [before](raw/fleet-before.json) and [after](raw/fleet-after.json) captures for exact values. The [first clean run](raw/fleet-clean-initial.json) includes the coach alignment and predates automatic truck parking and the contact-script cleanup. The extra shed, platform and yard detail angles use a separate original-template replay after server migration. The main fleet cameras use the original pre-migration baseline.

### Main cameras

Each cell shows baseline → final.

| Trains | View | FPS | P95 frame, ms | Draw calls | Triangles | Render CPU, ms | Render GPU, ms |
|---:|---|---:|---:|---:|---:|---:|---:|
| 0 | Engine house | 59.00 → 60.30 | 17.68 → 17.54 | 1,214 → 1,251 | 1,140,828 → 1,157,325 | 12.99 → 10.94 | 1.98 → 1.86 |
| 0 | Yard | 59.50 → 60.01 | 18.26 → 17.33 | 2,125 → 2,040 | 5,009,816 → 4,797,498 | 14.22 → 11.86 | 1.60 → 1.62 |
| 1 | Engine house | 48.11 → 59.99 | 23.18 → 17.35 | 1,622 → 1,628 | 1,931,305 → 1,879,303 | 18.08 → 11.99 | 4.36 → 2.58 |
| 1 | Yard | 45.78 → 60.01 | 24.01 → 17.56 | 2,623 → 2,467 | 5,891,837 → 5,479,626 | 18.86 → 12.82 | 5.49 → 3.45 |
| 5 | Engine house | 39.91 → 56.93 | 26.40 → 18.58 | 1,852 → 1,854 | 2,259,430 → 2,188,799 | 22.49 → 14.93 | 6.25 → 4.44 |
| 5 | Yard | 37.07 → 47.76 | 29.19 → 23.57 | 5,103 → 4,919 | 8,464,740 → 6,768,589 | 24.36 → 18.01 | 9.04 → 6.94 |
| 10 | Engine house | 43.35 → 54.72 | 24.42 → 19.46 | 2,158 → 2,184 | 2,633,498 → 2,448,959 | 20.48 → 15.80 | 6.59 → 4.87 |
| 10 | Yard | 38.26 → 48.25 | 27.87 → 22.18 | 5,103 → 4,918 | 8,464,974 → 6,768,120 | 23.40 → 18.04 | 9.12 → 6.91 |

Five and ten trains give similar yard triangle counts because the extra trains are largely out of view. FPS varied even when geometry changed very little. With no spawned trains, the engine view added 37 draws and 16,497 triangles.

### Ten trains · Yard

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Frames per second | 38.26 | 48.25 | +26.1% |
| P95 frame time, ms | 27.87 | 22.18 | -20.4% |
| Slowest frame, ms | 32.51 | 27.02 | -16.9% |
| Triangles | 8,464,974 | 6,768,120 | -20.0% |
| Draw calls | 5,103 | 4,918 | -3.6% |
| Render CPU, ms | 23.40 | 18.04 | -22.9% |
| Render GPU, ms | 9.12 | 6.91 | -24.2% |
| Receive rate, KB/s | 1.00 | 0.47 | -53.2% |

### Ten trains · Engine house

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Frames per second | 43.35 | 54.72 | +26.2% |
| P95 frame time, ms | 24.42 | 19.46 | -20.3% |
| Slowest frame, ms | 27.61 | 22.33 | -19.1% |
| Triangles | 2,633,498 | 2,448,959 | -7.0% |
| Draw calls | 2,158 | 2,184 | +1.2% |
| Render CPU, ms | 20.48 | 15.80 | -22.9% |
| Render GPU, ms | 6.59 | 4.87 | -26.2% |
| Receive rate, KB/s | 1.12 | 0.42 | -62.4% |

### Server at each load

The first updated run was slower than the original in three of four physics samples. The truck was still simulating. Separate repeats also showed substantial variation in empty-server cost. The final test included parking and captured more sleeping assemblies. The middle and final columns are separate Studio sessions. The isolated parking tests below are the better measure of that change alone.

| Trains | Original, ms | Before truck parking, ms | Final, ms | Original to final | Moving primitives | Contacts |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 1.220 | 2.164 | 0.541 | -55.6% | 376 → 28 | 225 → 187 |
| 1 | 2.126 | 2.505 | 0.741 | -65.1% | 5,368 → 25 | 651 → 561 |
| 5 | 3.471 | 3.062 | 0.715 | -79.4% | 6,847 → 22 | 4,373 → 2,911 |
| 10 | 2.343 | 2.924 | 0.738 | -68.5% | 970 → 25 | 5,631 → 4,173 |

### Ten trains · Server

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Physics step, ms | 2.343 | 0.738 | -68.5% |
| P95 physics step, ms | 2.787 | 0.838 | -69.9% |
| Heartbeat, ms | 1.632 | 1.561 | -4.3% |
| P95 Heartbeat, ms | 1.794 | 1.734 | -3.4% |
| Moving primitives | 970 | 25 | -97.4% |
| Contacts | 5,631 | 4,173 | -25.9% |
| Send rate, KB/s | 0.97 | 0.46 | -52.5% |

When sampled again after the detail views, median physics step was 2.247 → 0.806 ms. These are largely stationary trains. Server moving primitives can vary with sleep state even on the same vehicle.

At ten trains the yard client reported 314,958 → 138,640 total instances and 63,449 → 59,739 Workspace descendants. Studio’s reported total memory was 7,777 → 7,763 MB in this sample. Its first updated reading was higher at 7,911 MB. A lower count of replicated objects does not establish a reduction in total process memory. The [matched replay](#memory-and-loading) breaks down individual memory categories.

### Variation between runs

| Trains | View | Before FPS | First run FPS | Final FPS | First run draws | Final draws | First run triangles | Final triangles |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
| 0 | Engine house | 59.00 | 59.16 | 60.30 | 1,167 | 1,251 | 1,054,979 | 1,157,325 |
| 0 | Yard | 59.50 | 58.42 | 60.01 | 2,040 | 2,040 | 4,793,179 | 4,797,498 |
| 1 | Engine house | 48.11 | 59.14 | 59.99 | 1,626 | 1,628 | 1,876,845 | 1,879,303 |
| 1 | Yard | 45.78 | 56.99 | 60.01 | 2,469 | 2,467 | 5,475,345 | 5,479,626 |
| 5 | Engine house | 39.91 | 49.50 | 56.93 | 1,853 | 1,854 | 2,184,796 | 2,188,799 |
| 5 | Yard | 37.07 | 42.81 | 47.76 | 4,916 | 4,919 | 6,761,598 | 6,768,589 |
| 10 | Engine house | 43.35 | 48.75 | 54.72 | 2,185 | 2,184 | 2,446,809 | 2,448,959 |
| 10 | Yard | 38.26 | 43.23 | 48.25 | 4,916 | 4,918 | 6,761,660 | 6,768,120 |

The first updated run reached 42.43 FPS at the yard and 46.94 FPS at the engine house on its settled repeat. The final settled readings were 46.11 and 53.40 FPS. This spread is why the report retains both sets of results.

## Matched yard replay

To separate changes to the trains from edits to the scenery, I also spawned the original set of ten trains, cleared it, then spawned the same updated set in one Studio session. Both sets used server-only templates on the same revision of the map. This replay preceded the final Half Hourly Coaches positioning and automatic truck parking. The original scripts on the first set ran as saved. Caches could be warmer on the second run. This comparison excludes the effect of moving the library out of ReplicatedStorage.

### Yard with ten trains

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Frames per second | 40.74 | 45.76 | +12.3% |
| P95 frame time, ms | 26.41 | 23.34 | -11.6% |
| Slowest frame, ms | 28.81 | 25.44 | -11.7% |
| Triangles | 8,220,088 | 6,744,751 | -17.9% |
| Draw calls | 4,985 | 4,894 | -1.8% |
| Render CPU, ms | 22.32 | 18.87 | -15.5% |
| Render GPU, ms | 8.20 | 7.13 | -13.1% |
| Receive rate, KB/s | 3.58 | 2.41 | -32.7% |

### Engine house with ten trains

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Frames per second | 46.67 | 50.32 | +7.8% |
| P95 frame time, ms | 23.08 | 21.23 | -8.0% |
| Slowest frame, ms | 24.05 | 23.52 | -2.2% |
| Triangles | 2,805,889 | 2,637,774 | -6.0% |
| Draw calls | 2,231 | 2,260 | +1.3% |
| Render CPU, ms | 19.23 | 16.49 | -14.2% |
| Render GPU, ms | 5.55 | 4.93 | -11.2% |
| Receive rate, KB/s | 3.87 | 2.55 | -34.0% |

The yard showed the larger improvement. The engine house needed 29 additional draw calls even though the engine view rendered fewer triangles and its CPU and GPU times fell.

### Server with ten trains

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Physics step, ms | 3.644 | 1.557 | -57.3% |
| P95 physics step, ms | 4.071 | 1.718 | -57.8% |
| Heartbeat, ms | 1.663 | 1.465 | -11.9% |
| P95 Heartbeat, ms | 1.768 | 1.708 | -3.4% |
| Moving primitives | 7,027 | 373 | -94.7% |
| Contacts | 5,637 | 4,154 | -26.3% |
| Send rate, KB/s | 4.44 | 2.41 | -45.7% |

The models contained 417 enabled server scripts before and 40 after. The newer count excludes shared server controllers. Moving primitives depend on which assemblies are awake when sampled. These short samples cannot establish sustained network throughput or performance on a populated server.

### Memory and loading

- The Play client saw 168,525 descendants under ReplicatedStorage before the migration and 64 afterward. Studio Edit had 168,524 and 63. This counts replicated objects. The test did not capture all join traffic or the time for a real player to load the game.
- In the matched replay, server Luau memory fell from 2,024,612 to 1,189,863 bytes. Client Luau memory rose from 1,367,174 to 2,437,736 bytes. The updated client tracks nearby effects and trim. Prior scripts, cached assets and test order can also affect the reading.
- Client audio memory stayed at 27,109,668 bytes. The process-wide GraphicsTexture counter changed by less than 0.05 MB. Each set referenced 16,808 texture instances with 281 distinct texture IDs, and 7,704 mesh references with 250 distinct mesh IDs. Removing repeated references would not necessarily reduce the number of unique assets loaded.
- Studio reports editor, Play session and cached data together for total memory. Refer to individual counters in the [matched replay CSV](fleet-replay.csv) and [asset inventory](raw/asset-reuse.json). No device RAM saving is inferred.

## Changes to the stock library

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Descendants in all stored models | 168,461 | 164,514 | -2.3% |
| Enabled server scripts | 3,084 | 509 | -83.5% |
| Enabled client scripts | 354 | 119 | -66.4% |
| Modules in templates | 126 | 12 | -90.5% |
| Physical parts | 114,880 | 113,403 | -1.3% |
| Seats | 984 | 984 | 0% |
| Collision-enabled parts | 23,054 | 19,966 | -13.4% |
| Touch-enabled parts | 113,175 | 51,664 | -54.4% |
| Query-enabled parts | 114,503 | 76,051 | -33.6% |
| Shadow-casting parts | 108,149 | 48,094 | -55.5% |
| Precise rendering | 35,628 | 3,814 | -89.3% |
| Light objects | 749 | 749 | 0% |
| Lights set to cast shadows in template | 734 | 140 | -80.9% |
| Emitters above 400 particles per second | 261 | 0 | -100.0% |

All 101 templates are included here. Eighty-three were rebuilt. Eighteen unlisted models kept their contents and received identifiers in server storage. All 86 connected menu choices still resolve to the intended templates. The editor’s stored joint counts differ because some joints now exist before spawning. Use the per-train comparisons for live assemblies.

I combined 57 groups of plain rigid trim as solid-model unions and retained the original collision geometry on the wheels. The builder tests mass and triangle cost before accepting a merge. More aggressive geometry trials were rejected. The client adjusts fine trim with distance and field of view, reduces far steam, and turns down distant lights and their shadows. Near lights can regain shadows dynamically. New code shares bell, cylinder, coupler, driver, whistle, rolling sound, animated flag and ticket-door behavior across vehicles.

## All 83 spawnable templates

Each original was spawned by itself, sampled, then removed before its replacement appeared. Measurements continued for 3.25 seconds after each call returned. The before call cloned and inserted the model. Its legacy scripts continued to set up the train afterward. The new call also waits through assembly. Median call times were 25.8 ms and 453.3 ms respectively. They measure different work. Server Heartbeat gaps capture the pauses a player could experience during setup. The Play renderer intermittently paused in this long server test, so the graphics figures come from separate runs.

| Across 83 separate spawn windows | Original | Updated |
|---|---:|---:|
| Median of each model’s worst server gap | 38.99 ms | 26.08 ms |
| P95 of each model’s worst gap | 114.48 ms | 110.17 ms |
| Single worst gap | 282.25 ms | 296.36 ms |
| Gaps longer than 32 ms | 136 | 81 |
| Models with matching log messages | 60 | 0 |
| Matching messages, repeats included | 386 | 0 |
| Enabled server scripts after setup | 3,183 | 377 |
| Loose assembly roots | 0 | 0 |

Forty-eight models had fewer slow frames, nine had more and 26 tied. The worst gap increased for 17 models. The log filter included errors and infinite-yield messages naming the active train, stock code or ServerScriptService. It excludes unrelated console messages. Each side had 928 seats, 234 powered hinges, 839 surface axles, 2,425 total hinges and 2,322 assembly roots. Both had 266 hinge objects missing at least one attachment. Some drive scripts may supply attachments later. I left those objects intact.

- The original PRR 7002 1902 reached 108.27 studs/s while unoccupied. The new version and both #611 variants were stationary at the paired sample.
- PRR 3730 K4 retained an extra 10,400 mass units because its noncolliding front truck part is held during assembly. The archived original starts with that part unanchored.
- The [per-model raw records](raw/catalog-pairs.json) include motion, dimensions of the wheel-marker range, assembly mass, setup time, log matches, drive-seat settings and actual joint counts. The [comparison order and outliers](raw/catalog-summary.json) are preserved.

### Outlier checks

I repeated the four highest updated spikes three times per model, alternating which version spawned first. These are additional observations. The original sweep retains the 296 ms maximum. A Heartbeat gap can start before the measured call. Asset loading, Studio and other processes can also contribute.

| Model | Median worst gap, ms | Maximum gap, ms | Total gaps over 32 ms |
|---|---:|---:|---:|
| SRC 90 Present Day | 89.9 → 54.6 | 242.0 → 59.0 | 19 → 7 |
| N&W Class J #611 Snow | 158.2 → 101.7 | 180.9 → 141.7 | 26 → 19 |
| SRC 90 1980s | 53.5 → 52.0 | 56.8 → 60.0 | 10 → 5 |
| SRC 90 Christmas Lights | 66.9 → 39.0 | 69.3 → 58.0 | 12 → 6 |

For each of these four models the number of long gaps declined across the repeats. Individual spikes still occur, especially on the two #611 variants. See the [alternating repeats and spike times](raw/catalog-repeats.json).

### Coach alignment

I extended five coach tests to ten seconds. Hourly Coaches, Santa Fe, Pennsylvania and Powhatan Arrow settled. Half Hourly Coaches still had seven active assemblies at ten seconds. The fastest was moving at 4.11 studs/s and the maximum horizontal movement of any wheel or guide was 1.59 studs.

I tested six single-car and six whole-consist adjustments. The chosen setting centers each of the seven complete cars on the two Station 2 rails and places their wheel bottoms at the rail heads. It preserves original spacing along the track, friction, mass and couplers. All four repeat tests settled by 3.25 seconds. A fresh Play session then measured maximum horizontal wheel movement of 0.012 studs at ten seconds, with all 90 wheel and guide markers present. The new paired run measured 4.69 → 0 studs/s at the 3.25-second check, with seven → two gaps over 32 ms. The [full measurements](raw/coach-alignment.json) accompany the earlier stock sweep. The final fleet run includes this correction.

## Controls and lifecycle

- All 83 [preview models](raw/preview-slices.json) passed the object and part checks. Six of the earlier 83 [uninterrupted builds](raw/previews.json) took longer than 16.67 ms. New builds yield in batches. Their peak measured active slice was 10.47 ms and their median elapsed latency was 9.73 ms. Eight took over 16.67 ms from request to completion, including waits. A simulated multi-user queue coalesced 50 superseded requests, skipped a disconnected user and kept jobs from overlapping. A real menu test rapidly selected 90, 8618 and 90, ending with a single SRC 90 preview.
- The 86 [berth checks](raw/controls-final.json) blocked only the 40 left-side choices with PRR 7002 present and only the 32 right-side choices with SRC 90 present. The remaining choices use station, yard and Paradise tracks. The SRC 90 cab drove forward, stopped, reversed and stopped through the visible controls. Five motor readings changed signs together.
- The 15-minute timer uses seat exits and also checks for a rider standing on a car. Reboarding resets the effective expiry after the next exit. A never-boarded train starts its timer when its owner leaves the server. Movement or an external connection holds the train for another check. The sweep processes at most one eligible train per frame.
- The [3,900-second virtual clock test](raw/retirement-stress.json) passed 18 checks. The first driven SRC 90 stayed past the nominal deadline while its assemblies jittered. The motion threshold was exceeded in 59 of 100 subsequent idle samples. A fresh reboard and exit test expired at the expected time. Real cleanup can take longer than 15 minutes when motion persists. No static display trains are registered.
- All nine [travel buttons](raw/travel-final.json) landed on a collidable surface. An intentionally missing landing kept the player in place and presented a retry. The tree toggle stayed consistent across streamed destinations. Two Shift+P cycles restored the prior menu state, including an initially disabled panel.
- The existing passes issue named, non-droppable ticket tools. The [ticket and stock control fixtures](raw/mechanism-fixtures.json) used simulated events. No purchase or badge grant was submitted. One legacy Vintage option at Paradise remains unavailable because it has no model.
- Confirmed missing, inaccessible or archived audio was silenced on 205 active-stock and 12 station or truck references. Each has OriginalSoundId, OriginalPlaying and SoundFailure attributes. See [audio verification](raw/audio-verification.json), [results](raw/audio-result.json) and the [restore helper](../tools/studio/RestoreSound.luau). Static and unlisted stock was excluded.

## Automatic truck parking

The empty Amish truck kept 348 additional physics parts awake in the original tests. To isolate it, I alternated the same vehicle between normal physics and a temporary parked state in one Play session. No trains were spawned.

| Pass | Moving primitives | Median physics step, ms | P95 physics step, ms |
|---|---:|---:|---:|
| 1 · Awake | 376 | 1.219 | 1.341 |
| 2 · Parked | 28 | 0.594 | 0.730 |
| 3 · Awake | 376 | 1.218 | 1.335 |
| 4 · Parked | 28 | 0.568 | 0.671 |
| 5 · Awake | 376 | 1.107 | 1.229 |

The median of the three awake readings was 1.218 ms. The two parked readings averaged 0.581 ms. This cut the measured empty-server physics cost by about 52%. Overall frame time remained near 17 ms. The saving ends whenever the truck wakes.

The controller checks every 0.4 seconds. It waits for eight quiet seconds, no rider or seat weld, no player within 320 studs, and no other unanchored part returned by a 200 × 72 × 200 stud overlap query. It checks the chassis for movement and verifies each assembly root is slow and inside the truck before parking. It anchors only the roots it will release later. Occupant events and a new driver weld also trigger a wake. Set the `AutoPark` attribute to false on `Workspace.Roads.Amish Truck.2018 Kenworth W900.Body.VehicleSeat.ATSGiver` to disable it.

All nine release checks passed in Play. The truck parked at its initial position, woke after a 14-stud move and parked at its new position. It woke when the player approached, parked again after departure, stayed awake with only a passenger for over nine seconds, parked after exit and woke for a moving object. Sixteen roots were locked while parked and zero while awake. See the [parking measurements and tests](raw/parking-final.json).

The seat still enforces its original driver list. Its per-contact print calls were removed. Three decorative shovel scripts referencing missing dependencies were disabled. A separate eight-second contact check produced no matching lines and also observed zero touches, so it cannot quantify a frame-time benefit from removing the prints.

### Parking under fleet load

After the map sweep, the same Play session loaded all ten models. The truck controller alternated on and off while the trains stayed in place. This separate run had a different streaming history from the clean fleet tests. The parked count excludes Button1, the permanently anchored roadside control. Each row uses a four-second server sample followed by separate camera samples.

| Pass | Parked roots | Moving primitives | Median physics, ms | P95 physics, ms | Heartbeat, ms | Yard FPS |
|---|---:|---:|---:|---:|---:|---:|
| 1 · Parked | 16 | 228 | 0.685 | 0.829 | 1.476 | 51.73 |
| 2 · Awake | 0 | 576 | 1.361 | 1.505 | 1.519 | 50.78 |
| 3 · Parked | 16 | 228 | 0.704 | 0.785 | 1.482 | — |
| 4 · Awake | 0 | 576 | 1.398 | 1.560 | 1.421 | — |
| 5 · Parked | 16 | 228 | 0.682 | 0.822 | 1.451 | — |

Averaging the median step times for each condition, the physics cost changed from 1.380 ms awake to 0.690 ms parked (-50.0%). The difference in mean moving primitives was 348. The renderer stopped updating during the third pass. Dashes exclude that sample and the subsequent camera measurements. Server counters continued to update. One visible pair is too little evidence to claim an FPS benefit from parking.

## Route and scenery

Eleven locations were measured in four directions per location, with no spawned trains. Both sessions used the same 1,024-stud target, 256-stud minimum, 70° field of view and viewport. The first map sweep here was taken after moving the library into server storage and before the later scenery changes. Each position had a streaming request and 1.4 seconds to settle. Each direction had 0.45 seconds of warm-up and at least 1.05 seconds of frame samples. The tables average the per-view results. The [44-view CSV](map-comparison.csv) includes individual shots and render passes.

The later map pass changed 6,003 rail and tie meshes, 2,310 tree meshes and 1,525 other decorative objects from precise to automatic detail. It disabled touch processing on 2,028 visual ties and 1,184 tree parts. The running surfaces were preserved. Distance rules cover 156 lights, including 56 with adaptive shadows. The earlier foliage, crossing and streaming work is described in the [project summary](../README.md).

Averages combine visible game geometry, dynamic shadows, UI and streaming differences under the conditions of each shot. The scene and shadow counters are reported separately. Memory covers the running Studio process. Both the open place and caches can change during a long measurement session.

### Averages across 44 directions

| Measure | Before | After | Change |
|---|---:|---:|---:|
| Triangles | 1,067,103 | 1,029,770 | -3.5% |
| Draw calls | 735.6 | 715.3 | -2.8% |
| FPS | 60.06 | 60.12 | +0.1% |
| P95 frame, ms | 17.35 | 17.58 | +1.3% |
| Render CPU, ms | 9.82 | 11.74 | +19.5% |
| Render GPU, ms | 1.02 | 1.01 | -1.8% |
| Loaded primitives | 7,956 | 7,113 | -10.6% |
| Shadow draws | 1,072.5 | 990.3 | -7.7% |
| Shadow triangles | 3,349,141 | 3,135,488 | -6.4% |
| Grass triangles | 135,270 | 134,658 | -0.5% |
| Terrain triangles | 172,567 | 171,297 | -0.7% |
| Receive rate, KB/s | 3.62 | 2.39 | -34.2% |
| Studio memory, MB | 6,343.7 | 7,720.7 | +21.7% |

The final sweep averaged 3.5% fewer triangles and 2.8% fewer draw calls. FPS stayed near the display cap. P95 frame time was up 0.23 ms and the render CPU counter rose 19.5%. The [first updated sweep](raw/map-clean-initial.json) averaged 1,038,881 triangles, 719.1 draws, 60.05 FPS and 9.73 ms render CPU. The two updated runs agree about the direction of the geometry change. The CPU readings differ too much to claim a general improvement. Studio memory was higher in both updated map sweeps. A clean standalone client test is needed to measure player memory.

### Four-direction means by location

| Location | Triangles | Change | Draws | Change | FPS | P95 frame, ms |
|---|---:|---:|---:|---:|---:|---:|
| Spawn | 1,593,090 → 1,525,333 | -4.3% | 883.0 → 858.5 | -2.8% | 60.00 → 60.33 | 17.28 → 17.53 |
| Station | 1,739,325 → 1,617,528 | -7.0% | 990.5 → 891.3 | -10.0% | 60.12 → 59.99 | 17.28 → 17.46 |
| Gift shop | 1,303,142 → 1,256,090 | -3.6% | 732.5 → 713.3 | -2.6% | 60.17 → 60.29 | 17.41 → 17.44 |
| Engines | 1,534,371 → 1,485,362 | -3.2% | 879.0 → 864.3 | -1.7% | 60.00 → 59.81 | 17.30 → 17.49 |
| Freight | 1,719,181 → 1,667,770 | -3.0% | 1,073.8 → 1,056.0 | -1.7% | 59.99 → 60.15 | 17.30 → 17.43 |
| Hoppers | 536,270 → 619,113 | +15.4% | 519.5 → 542.5 | +4.4% | 60.20 → 60.23 | 17.50 → 17.53 |
| Red caboose | 705,324 → 618,298 | -12.3% | 521.8 → 476.8 | -8.6% | 60.04 → 60.09 | 17.41 → 17.59 |
| Esbenshade | 415,055 → 412,648 | -0.6% | 607.8 → 603.5 | -0.7% | 60.03 → 60.15 | 17.30 → 17.46 |
| Leamans | 791,540 → 783,857 | -1.0% | 758.3 → 761.0 | +0.4% | 60.04 → 60.06 | 17.37 → 17.95 |
| Paradise | 389,462 → 389,088 | -0.1% | 383.5 → 384.0 | +0.1% | 60.00 → 60.03 | 17.26 → 17.55 |
| Turntable | 1,011,379 → 952,380 | -5.8% | 742.5 → 717.3 | -3.4% | 60.03 → 60.18 | 17.42 → 17.94 |

Ten of 44 directions rendered more triangles and 14 used more draw calls. No direction lost more than 1 FPS in the final run. At the station, average draw calls fell by about 99. At the hoppers, geometry rose 15.4% in both updated sweeps. The Red Caboose decrease only appeared in the last sweep. These areas should be checked after independent scenery work is complete. Static trains at the sides of the map were left alone.

### Streaming distance

The [earlier streaming experiment](RESULTS.md) compared streaming off and on without spawned trains. It averaged 57.24 → 60.03 FPS, 1,258 → 731 draws and 1.85M → 1.04M triangles. Those differences should not be added to the results above.

I then varied the target while keeping the minimum at 256 studs and stream-out opportunistic. The [44-view sweeps](streaming-targets.csv) were in separate Studio Play sessions. The table averages the medians for each view, except FPS and P95, which are means of those view results.

| Target, studs | Draws | Triangles | Primitives | Shadow triangles | FPS | Render CPU, ms | Frame P95, ms |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,024 | 731.9 | 1,042,382 | 7,200 | 3,430,987 | 60.00 | 9.74 | 17.53 |
| 896 | 691.8 | 993,142 | 6,385 | 3,125,373 | 60.04 | 9.65 | 17.59 |
| 768 | 655.0 | 936,549 | 5,607 | 2,614,956 | 60.10 | 11.64 | 17.51 |

**Retained 1,024 studs.** A 768-stud target drew 10.1% fewer triangles and 10.5% fewer draw calls. It also showed a higher render CPU reading, shorter sightlines, and essentially the same capped FPS. At 896 studs, triangle and draw-call reductions were 4.7% and 5.5%.

The [motion test](raw/streaming-motion.json) moved an avatar 5,400 studs out and back at 150 studs/s, including a reversal. The 1,024-stud configuration detected both rails at 1,024 studs ahead in 334 of 334 checks. At 896, it detected both rails at the requested distance every time but missed 44 of 333 checks at 1,024. The 768-stud trial had no misses through 768 and did not probe farther. These were straight-track checks in Studio. They do not prove a multiplayer train can cross a switch, curve or unloaded region at that speed.

### Changes tested separately

- **Lighting.** The [map isolation test](raw/map-isolation.json) compared settings with the camera held still. At the gift shop the distance-based lights saved 477 shadow draw calls and 808,117 shadow triangles. At the engine house the reduction was 206 and 155,844. These are shadow pass counts. Do not add them to the scene counters.
- **Track and trees.** At high graphics quality the isolated changes to automatic detail did not show a consistent improvement in triangles. They remain adaptive. The [map changes](raw/map-actions.json) also include touch exclusions on noncolliding decorative ties and leaves.
- **Terrain.** The [grass toggle](raw/streaming-grids.json) removed roughly 403,000 and 173,000 triangles in two views. Frame timings did not show a consistent gain. Grass remains enabled.
- **Metal textures.** A single tiling texture accounts for 10,146 references. A [reversible test](raw/texture-ab.json) hiding its translucent overlays beyond 175 studs saved about 124 draws and 56,000 triangles in the ten-train yard. Neither repeat produced a consistent FPS gain. Both engine-house tests had long stalls in the first 175-stud sample. The trial does not establish their cause. All 2,000 loaded overlays were restored.

## Verification and remaining work

- The [release checks](raw/release-final.json) cover menu references, stock inventory, script fingerprints, tickets, the loader and empty staging areas. All 30 local runtime source files matched Studio after normalization. Cab, whistle and menu copies were also checked as groups. All 86 connected options resolve. The temporary build folder and 83 comparison copies were removed.
- The [first phase report](RESULTS.md) records the streaming baseline. No single capture exists of the completely untouched game with every later test condition. In particular, the additional early improvements to scripting, spawning and player interfaces have no isolated FPS estimate.
- The actual Adonis loader is enabled in the saved edit model. Timed tests ran without that external startup path. Its external code and live network activity were outside the review. Team Create saves include the entire place at the time of saving, including any concurrent changes by other editors.
- Before publishing, verify a multiplayer consist under load with a driver and passengers, coupling and uncoupling, all switch positions, occupied crossings, streamed curves, respawn and cleanup. Test lower-end mobile memory and frame time, real ticket ownership and the normal admin startup path separately. No production publication or real transaction was made.
- **Deferred by request.** The static trains off to the side still need a separate review once other editing is complete. A dedicated conversion of train bodies to MeshParts was deferred. The limited rigid trim merges used Roblox solid-model unions. Existing meshes, movable sections, seats and running gear remain separate.

[Project guide](../README.md) · [Studio migration and test notes](../tools/studio/README.md) · [Raw measurements](raw/)
