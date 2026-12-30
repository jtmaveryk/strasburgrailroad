# No. 90 Engineer V2

## Train UI · unpublished 6185

Keycaps fit their button height with a three-pixel inset before scaling. [Studio measurements](keycaps.json) cover the pilot and standard remote. Version 6184 is the rollback before the inset change.

The Train Remote shows only a gold outline and the engine name on hover. Selecting opens the shared instruments. Deselecting clears the controls. The remote shows nothing over empty track.

[UI review](ui-review.md) · [Play results](ui-review.json) · [Studio inventory check](AuditUI.luau)

## Shared controls · unpublished 6182

[Play checks](hud.json) · [Installed sources](AuditHUD.luau) · [Simulated crew test](SharedTest.luau) · [Prior scripts](sources-6178/)

Run SharedTest.luau from Studio Edit against the matching place. It uses detached vehicle clones and simulated player identities and inputs. The test exercises the installed server controls for both No. 90 versions. The private Play runs used a single connected player. Multiple physical clients and device audio quality remain unverified.

Seat attributes hold the shared lever and crew state. Controller packets supply an Action and optional Value for one control. Service braking closes the regulator. The V2 emergency remains latched until release. Each participant holds the whistle independently. The last operator leaving resets power. Leads can deselect without interrupting another engineer. Keep the server, tool and all cab clients together when deploying or restoring.

The audio trial used the same sound and physics code as the final release during HUD iteration, with 60 ms inbound and outbound simulated delay. Voice samples use the startup.json units described below. HUD coverage measures the visible panel rectangles divided by the 1296 by 764 viewport. It excludes the existing hotbar and map buttons. The initial monolithic panel measured about 1069 by 251 pixels.

## Cold start and remote · unpublished 6178

[Cab guide](../../performance/engineer-90.html) · [Trial data](startup.json) · [Source audit](Audit6178.luau) · [Pop-valve baseline](valves.json)

The [recording](../../audio/90/Strasburg%20No%2090%20-%20Steam%20Locomotive%20Sound%20Set.wav) is The Last Spike audio 125639236332936. The owner uploaded the edited set. The driver uses eleven [regions](../../audio/90/regions.json), with a fallback pump from the [S160 recording](https://create.roblox.com/store/asset/99319115779794). The original whistle and sustained bell remain in the model. A local sound group adds light reverb, compression and distance filtering. Playback cursors and nonzero signal levels confirm playback. Real-world timbre and loudness are subjective.

The [50 mph reference](https://trainfanatics.com/christmas-season-strasburg-railroad/) is a locomotive maximum. The cab uses the wheel scale of 6.4 studs per 56 inches. Pressure, fireman behavior, air usage, load compensation and adhesion are game simulations. The 200 psi scale is a tuning choice. References differ, with [American Rails](https://www.american-rails.com/90.html) listing 190 psi. Valves lift at high pressure and close after blowdown, following the [general operating principle](https://www.clan-line.org.uk/tech/safety-valves/).

Measurements were made in separate private Studio runs, with the management loader temporarily disabled in Play only. The first speed and Cherry Crest tests preceded the fireman and final brake tuning. Run Line.luau in a fresh solo Play server for the test straight. Run ColdStart.luau and DrivingTrial.luau in the client after the cab loads. Use the normal engine board for Train Remote tests so the spawner and remote use the same server module state. The remote range is 350 studs. In version 6178 a seated driver took priority. Shared controls supersede that behavior. The original group permission is checked on the server.

In startup.json, finalRun rows store seconds, track X, mph, wheel mph, slip, slide, brake step, boiler psi, water glass percent, heat percent, number of valves open and track height. Its voice rows store minimum and maximum playback time, peak meter and sample count. The 22 mph serviceFirst and emergencyFinal rows use seconds, track X, mph, wheel mph, slip, slide, emergency, pipe level, brake step, open valves, plume and height. Distances are approximate, using the first sample after the brake command through the stop threshold. The final straight run reached 49.9 mph and stopped in about 366 m. Crossings were triggered in private Play at all four sites. The two sounders per crossing played with 40 to 360 stud tapered attenuation. The level comparison used equal source volume before choosing individual gains. No hardware-calibrated measurements were made.

The forward shed trial contacted the concrete floor under the wheel guides, followed by the parked SRC 7312 tender. No changes to the shed, floor or parked stock were saved. Take a clear route from the berth.

## Original pilot · 6169

[Driving guide and Studio screenshot](../../performance/engineer-90.html) · [Recorded evidence](results.json)

Studio confirmed unpublished Team Create save 6169. The rollback for the whole pilot is 6158. Version 6169 has 102 templates, 84 selectable models and 87 board references. The Free page’s new stock-102 uses stock-083’s track, preview bounds, five physical driver axles, seats and couplers. The original remains available. Only the new template has EngineerV2, an EngineerCab tag on Drive, the DriverAxle object link, and the stack offset on the seat. The menu follows the standard entitlement and clearance path. All 70 cab copies use the updated [input script](../../src/stock/Cab.client.luau).

## How it works

[StockControls](../../src/StockControls.luau) removed the steering listener for bell and horn. Its signal envelopes on the two No. 90 options retain whistle 6436711573 and bell 6391405059. The whistle loops the sustained section from 0.72 to 2.45 seconds. Its pitch dips slightly at attack and release. The bell audio decays for 1.05 seconds while the existing mechanism resets. Other stock retains its earlier signal behavior on H and B.

[RailroadEffects](../../src/RailroadEffects.client.luau) checks actual playback while the train moves, limits retries, pauses distant or stationary sounds and raises quiet exhaust curves. StockControls creates a replacement loop at spawn for whistle-equipped cabs without playable rolling audio. Original failure records stay in the stored templates.

[StockEngineer](../../src/StockEngineer.luau) runs only with a driver in V2. It sends angular targets through the original GOING proxy and five VS2 motors. A hard start can request excess rim speed. The controller detects spin relative to the body and reduces torque. Sand suppresses the extra request for four seconds with a six-second cooldown. The brake applies on the locomotive. Coupled cars respond through their existing physical links. The pressure display is a simulated reserve, with consumption under load and recovery while drifting. There is no separate train-wide air pipe or fireman simulation.

[EngineerEffects](../../src/EngineerEffects.client.luau) uses a local pool of six voices, four exhaust beats per driver revolution and distance limits. The speed indication scales the model’s 6.4-stud tire to the [listed 56-inch driving wheel](https://www.steamlocomotive.info/vlocomotive.cfm?display=1112). The sounds and handling are a prototype. Audio playback was checked using the Studio client and level measurements. Historical pitch accuracy has not been verified.

## Sound credits

All added samples were free Creator Store references. No assets were uploaded. The last entry is for missing legacy loops.

| Use | Recording | Creator |
|---|---|---|
| Beat A | [chuff2](https://create.roblox.com/store/asset/80009158006313) | Mavin_K |
| Beat B | [chuff3](https://create.roblox.com/store/asset/83016977291270) | Mavin_K |
| Beat C | [chuff4](https://create.roblox.com/store/asset/86490768657063) | Mavin_K |
| Idle | [TS 60 Idle Loop Tram Steam Locomotive Train](https://create.roblox.com/store/asset/123067080560750) | Cursed_Osvvald |
| Steam | [steam hiss loop temp](https://create.roblox.com/store/asset/130730262452898) | silk2n_000 |
| Wheel noise | [train wheels loop](https://create.roblox.com/store/asset/8280825027) | Sandisgamer24 |
| Brake squeal | [Train brake screech loop sound sfx](https://create.roblox.com/store/asset/115235942061332) | Cursed_Osvvald |
| Wheel slip | [Train Brake Squeal (loopable)](https://create.roblox.com/store/asset/3277777247) | Eskel08 |
| Release | [Train Brake Release](https://create.roblox.com/store/asset/7918847904) | ThatHLScientist |
| Legacy fallback | [Steam Engine Chuff smooth loop](https://create.roblox.com/store/asset/6450329524) | hills_ofhappyness |

## Test coverage

- In private Studio Play, selected the new entry through the Free board, confirmed a 340-part preview, spawned it and occupied the cab. The board uses RightSensor. Tested the panel controls and verified automatic camera restoration after dismount.
- [Line](Line.luau) positions a disposable copy on the straight for a single test driver. [Chuff](Chuff.luau) was run separately on stock-083 and stock-047. Each row records notch, speed, volume, pitch multiplier, playing state, start and end playhead, minimum and maximum loudness, and X. The third row deliberately stops playback after reaching speed. The first pre-fix trace was in the shed, so speeds are not directly comparable to the later straight-line runs. The stopped loop also stayed silent after driving back out. The new controller resumed playback at speed and paused at rest.
- [Trace](Trace.luau) captures an occupied client trial until the local Trace90 function is invoked. In driveC the power reached notch eight. F cut power while W was still down, the brake sound played, and both signals faded. The W input was held into the brake test, so the second key-down without a release did not accelerate again. Reverse motion was checked independently during the physical pickup. The trace records speed in studs per second. For finalArgs90, numbers are waits in milliseconds, plus and minus mark key-down and key-up.
- [Pickup](Pickup.luau) places Cherry Crest on clear track behind the stationary test locomotive. [Coupling](Coupling.luau) reads the physical links. The player backed up using Q and W, stopped using F, then used E twice, X and three W taps. The coach went 21.30 studs/s while the engine went 21.49. Both were below 0.01 studs/s at the end and still linked. Tests used private Play copies. Stop Play to discard the fixtures.
- [Inventory](PlaceCheck.luau) and [fingerprints](Audit.luau) were checked in the open edit before and after saving. Run `python -B tools/verify-engineer.py` from the project root for the offline checks. The previous [mesh report](../../performance/mesh/REPORT.md) measures 6158. The fleet-wide benchmarks were not rerun for 6169. Live multiplayer, mobile touch handling and subjective listening still need review.
