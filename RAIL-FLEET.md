# Rail Drive and Legacy Physics

Open any engine, coach or freight board as a Development Team Lead or higher (rank 250+). Pick **Rail Drive** or **Legacy Physics**, then choose the train and press **Spawn**. You can also switch after picking a train. The same choice applies across boards until you leave the server. Lead+ starts in Rail Drive. Other players retain the legacy menu and physics. Select matching modes for the locomotive and cars. Each system moves coupled cars differently.

The spawner keeps one entry for each original train and one Lead+ entry for NKP 765. Selecting 765 locks the menu to Rail Drive for that engine and preserves the preferred mode for other trains. The original 90 and coaches remain on their original pages. The server checks the board, rank, entitlement, range and berth before registration. Previews use the board model. Rail Drive names show only the equipment and livery in the cab and Train Remote. Legacy trains keep the (Legacy Physics) label.

### NKP 765 exterior

Development save 6396 updates the Rail Drive engine, tender and four-seat cab. [View 100 comparisons](previews/NKP765-detail.html) or see the [changes and measurements](previews/765-detail/README.md) for the lamp controls, tank lids, installation and tests.

#### Earlier exterior work

[Studio views](previews/NKP765-views.html) · [Mesh source](tools/mesh/Exterior765.luau) · [One-time installer](tools/studio/Exterior765.luau) · [Edit checks](benchmarks/engineer/Exterior765.luau)

Team Create 6330 uses the group meshes pinned in the installer. The journal covers travel with the trailing truck. The rear hose loop travels with the tender. The Mars reflector retains its motor and the two headlights sit inside the lower barrel. The installer expects the original Rail Drive template. Run the Edit checks alone on the finished model.

## Fleet review

See the [test procedures and evidence requirements](benchmarks/engineer/fleet/README.md). The written review, raw fleet results and interactive fleet report are missing from this import.

## Controls

- On steam engines use J to light the fire, K for the blower and P for the air pump. Wait for the indicated steam pressure and air charge. Conventional converted tender engines have a fireman's seat mirrored across the cab. The compact tank and Camelback profiles use the engineer's firing controls.
- On switchers use J to start the engine and charge the reservoir. The left gauge displays the power notch. T opens the brake controls, motor load, rpm, fuel in US gallons and current gallons per hour. Load is a percentage of modeled continuous pull. H sounds the horn. To refuel, stop, set the train brake and select **Refuel** on the T panel. If the tank runs dry, the engine shuts down. At a standstill with brakes set use J to refuel, then J again to restart.
- **Strasburg Thomas** is the working steam tank. **Dummy Thomas** and **Percy** need a powered Rail Drive engine. Drive from the helper, approach at coupling speed, and allow the line to charge. The replicas have air gauges and signals, with no propulsion, firing or brake controls of their own. The combined limit is 20 mph. After a cut the signal supply drops out.
- On the converted steam fleet the fireman panel shows coal in pounds and water in US gallons. Stop and set the train brake before refilling. The injector still has to feed the boiler.
- On either type use E or Q to choose direction. W releases the train brake before increasing power. S reduces power and applies the brake. Z gives an emergency application. B toggles the bell and G initiates a crossing call.

## Running multiple engines in Rail Drive

Approach a stopped Rail Drive locomotive slowly until the couplers latch. Engines can face either way and can have cars between them. Keep driving from your cab or Train Remote. The cab shows how many engines are ready. A cold helper starts warming up and charging air automatically while the controlling engine is running.

Throttle, direction, train and independent brakes, emergency braking and sanding follow the controlling cab. Steam engines also share cutoff commands. Bells, whistles and firing controls stay local. To change cabs, stop and set the brakes first. After uncoupling, pull clear before approaching again.

Each engine adds its own weight and only contributes pull once ready. Pressure, power rating, speed, grip and wheel slip affect its contribution. Extra power helps most with heavy trains. The slowest engine sets the upper speed limit.

The [multi-engine Play Solo check](benchmarks/engineer/MultiEngine.luau) uses disposable engines on the Hourly siding. It checks two three-engine combinations, a reversed pusher behind a car, independent slip, cab changes, separation and performance with nine cars.

## Tuning one locomotive in F9

With edit access, open **F9 → Log → Server**. Run this line to list the current server's locomotive IDs and names.

```lua
for _,t in require(game.ServerScriptService.StockControls).directory() do print(t.id,t.name) end
```

Replace `L0003` with the ID of the individual locomotive. Run one line at a time. The first doubles pull, the second restores normal pull.

```lua
require(game.ServerScriptService.StockControls).resolve("L0003"):SetAttribute("PowerMultiplier", 2)
require(game.ServerScriptService.StockControls).resolve("L0003"):SetAttribute("PowerMultiplier", nil)
```

To restore all eight settings on a single locomotive, run the following command.

```lua
require(game.ServerScriptService.StockControls).resetTuning("L0003")
```

The server restores the model's original ratings and removes keys absent at spawn. Clearing a single key with `nil` restores its original value. The ID belongs to this spawn in this server only. Despawning removes all overrides.

Resetting leaves position, brake handles, direction, boiler state and track protection alone. NKP 765 normally has an 80 mph rating and a 245 psi working pressure. From its spawn it faces about 100 studs of usable track. If the cab reports a blocked track ahead there, back out using Q through neutral into reverse and W to release the brakes and add power. Stop before changing direction again.

Values are numeric and clamped to the listed ranges.

| Attribute | Range | Effect |
| --- | --- | --- |
| `PowerMultiplier` | 0.1–10 | Scales pulling force on Rail Drive and powered motor torque on Legacy Physics. Keeps the speed limit unchanged. |
| `SpeedMultiplier` | 0.1–3 | Scales the speed rating on both systems. Rail Drive caps the result at 150 mph. |
| `BrakeMultiplier` | 0.25–5 | Scales braking force. Emergency and parking applications retain at least normal force. |
| `RailAdhesion` | 0.45–1.3 | Higher values reduce wheel slip and brake lock. Default is 1. |
| `LightEngineMPH` | 1–150 | Sets the speed ceiling before the multiplier. Converted O-9-a locomotives have a lower reverse ceiling. |
| `TractiveEffort` | 1–500,000 | Sets rated pull in pounds-force. The converted fleet also limits usable pull by grip and available horsepower. The older model scales steam pull by its square root. |
| `WorkingPSI` | 165–300 | Sets the steam boiler rating. Pressure stays at the same percentage of that rating. |
| `Horsepower` | 1–50,000 | Sets diesel horsepower. Starting current still limits low-speed pull. |

Power and speed multipliers work on powered locomotives. Tuning a display replica cannot give it power or raise its towing limit. The remaining keys require the Engineer V2 controller used by Rail Drive. All multipliers default to 1. A coupled train combines the individual engines' efforts and observes the slowest engine's speed ceiling. Changing a rating keeps the engine's original steam or diesel controls.

[Studio checks for locomotive overrides](benchmarks/engineer/LiveTuning.luau) use detached models and a simulated flat track. The [765 Play Solo check](benchmarks/engineer/Tuning765.luau) uses the spawn track to test both reset methods, the track stop, reversing and a second forward start.

## Adding a livery

1. Add its stable stock ID to the appropriate family in [RailProfiles](src/RailProfiles.luau). Each entry receives its own settings so overrides can follow the family definitions. The speed limit is a gameplay parameter. The profile also selects crew provision and any exceptional axle or coupler handling.
2. The server resolves the original button through [RailFleet](src/RailFleet.luau). It makes the conversion on a detached clone. The authored Rail Drive 90, 765 and six coach sets retain their specialized models. The original V1 models remain available for Legacy Physics.
3. [RailRig](src/RailRig.luau) expects the current engine shed orientation, wheel contact cylinders, a Drive seat with GOING and the stock cab, and two Connect ports. Steam chassis use the original powered wheel group markers or a profile override. [RailCoaches](src/RailCoaches.luau) projects freight onto a longitudinal axis before measuring the trucks and ports. This also covers the angled Paradise sidings.
4. For a truck with combined meshes, check [RailWheelsets](src/RailWheelsets.luau) and `ServerStorage.RailTruckParts`. The restored parts are positioned in the coordinates of the combined mesh. See the [library build](tools/studio/RecoverWheelsets.luau) for the archive and required part counts. Check both wheelsets and fixed sideframes before adding an alternate mesh.
5. For a new motion layout, measure the pins and regenerate the appropriate [valve curves](tools/valves/bake.py). Check the [fleet test instructions](benchmarks/engineer/fleet/README.md) for current tests and roster counts. Check both modes on the board, cab seating, rod alignment, berth clearance, sound locations and a full route under load before public release.

## Rating references

See [RailProfiles](src/RailProfiles.luau) for the class settings and the [fleet tests](benchmarks/engineer/fleet/README.md) for how to measure performance. Wheel animation and exhaust timing follow the actual rolling radius on the model. Converted consists use estimated gross weights and adhesive weight in pounds. Native 90, 765 and mixed consists retain the original mass model. These figures describe the simulation only.

| Reference | Boiler psi | Driver inches | Starting effort, lbf |
| --- | ---: | ---: | ---: |
| [Strasburg 475](https://www.rgusrail.com/pasrc.html) | 200 | 56 | 40,163 |
| [Strasburg 89](https://www.rgusrail.com/pasrc.html) | 170 | 63 | 26,300 |
| [Great Western 90](https://trainfanatics.com/strasburg-railroad-triple-play/) | 200 | 56 | 48,960 |
| [Canadian National 7312 and SRC 31](https://en.wikipedia.org/wiki/Canadian_National_7312) | 165 | 56 | 31,000 |
| [Norfolk & Western 611](https://www.dhr.virginia.gov/pdf_files/128-6479_N%26W_611_Locomotive_2023_PIF_with_maps_photos.pdf) | 300 | 70 | 80,000 |
| [PRR 1223](https://jbritton.pennsyrr.com/downloads/Form%20109%20-%20Classification%20and%20Description%20of%20Locomotives%20and%20Tenders/form_109j.pdf#page=7) | 175 | 68 | 23,902 |
| [PRR K4s](https://jbritton.pennsyrr.com/downloads/Form%20109%20-%20Classification%20and%20Description%20of%20Locomotives%20and%20Tenders/form_109j.pdf#page=13) | 205 | 80 | 44,460 |
| [PRR 7002, 1902 E2](https://loco-info.com/view.aspx?id=14735&t=Type) | 185 | 80 | 21,477 |
| [PRR 8063 as E2a](https://loco-info.com/view.aspx?id=14735&t=Type) | 205 | 80 | 23,799 |
| [PRR 7002, 1939 E7s](https://rgusrail.com/parmpshed.html) | 205 | 80 | 28,670 |
| [PRR 94](https://jbritton.pennsyrr.com/downloads/Form%20109%20-%20Classification%20and%20Description%20of%20Locomotives%20and%20Tenders/form_109j.pdf#page=6) | 185 | 50 | 30,192 |
| [Reading 1187 / SRC 4](https://ageofsteamroundhouse.org/collections/reading-0-4-0-camelback-no-1187/) | 200 | 50 | 20,890 |
| [Strasburg Thomas, BEDT 15 donor](https://en.wikipedia.org/wiki/Brooklyn_Eastern_District_Terminal_15) | 180 | 46 | 25,817 |
| Lady, estimated | 175 | 43 | 16,500 |

The [PRR GS-4](https://jbritton.pennsyrr.com/downloads/Form%20109%20-%20Classification%20and%20Description%20of%20Locomotives%20and%20Tenders/form_109m.pdf#page=20) pair uses the 380 hp version, 22,137 lbf starting, 13,000 lbf continuous at 7.2 mph, a 250 US gal tank and a 30 mph ceiling. NYC 9618 became 8618. Its [DES-18C equipment sheets](https://www.canadasouthern.com/caso/images/nyc-diesel-1954.pdf#page=255) give 800 hp for traction, 57,650 lbf starting, 31,200 lbf continuous at 7 mph, a 600 US gal tank, 62/15 gears and a 65 mph ceiling. Both starting forces use 25% adhesion. Rail Drive divides each throttle into eight control steps. The original NYC SW8 had a continuously adjustable air throttle. Each type has diesel audio and load-dependent exhaust.

Reading 1187 is stored under the old RDG 1887 name. The two 7002 entries represent the original E2 and renumbered E7s. The separate 8063 entry models the earlier E2a configuration. The existing specialized [765](https://fortwaynerailroad.org/nickel-plate-road-no-765/) retains its original calibration.

## Studio checks

The [current fleet checks](benchmarks/engineer/fleet/README.md) cover the converted fleet and the rolling stock. The following older records describe earlier builds.

Development save 6314 includes the [rod alignment check](benchmarks/engineer/RodAlignment.luau) and [results](benchmarks/engineer/rod-alignment.json). Run it in Studio Edit. It uses detached copies and samples full turns in both directions. All 720 Legacy and 704 converted Rail Drive pin pairs stayed within 0.067 studs. No. 90 Present Day uses its own Rail Drive rig and No. 765 uses its Baker gear in Rail Drive. Those rigs had separate motion checks in Play Solo.

[Saved development version 6303 results](benchmarks/engineer/rail-fleet-results.json) cover 70 engine spawns and 14 sets with 65 individual cars. All 70 passed the short motion check. All 14 sets passed the siding pickup check. Of the 70 engines, 60 had a fireman seat. Studio loaded all 35 primary signal asset IDs tested. These were single-player checks.

[Spawner preview](previews/rail-drive-menu.jpg)

- [Fleet assembly](benchmarks/engineer/RailFleetAudit.luau) verifies legacy resolution, Rail Drive registration, seat roots, labels and cleanup.
- [Motion](benchmarks/engineer/RailFleetMotion.luau) directly commands 40 studs in reverse and a return to origin on detached rigs. This isolates movement from cab input.
- [Siding pickup](benchmarks/engineer/RailFleetPickup.luau) starts a disposable copy of the drive near the cars, checks contact and pulls away. It uses the shorter 33 at Half Hourly because the original switch alignment left insufficient starting track for 475. It does not drive from the engine house to the pickup.

The converted engines use their source whistle or horn and bell where available. Where no bell was present the shared bell plays. Shared steam recordings, wheel sounds and brake effects supplement these. RailRig reads the original crank pins and crosshead guides before conversion. Legacy Physics keeps its hinges and motors. Nearby clients draw the visible drivers, rods and crossheads from one physical axle angle to keep them aligned between network updates. The converted engines use measured valve linkages where available. The two original Rail Drive rigs keep their specialized motion and cab handles.
