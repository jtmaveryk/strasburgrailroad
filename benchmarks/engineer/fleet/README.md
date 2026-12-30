# Rail Drive verification

[Fleet setup](../../../RAIL-FLEET.md)

The initial import lacks `RAIL-DRIVE-REVIEW.md`, `benchmarks/engineer/fleet/results.json` and `previews/rail-drive/review.html`. Recover the matching review and measurements before rebuilding the report or running the fleet verifier. Keep new measurements tied to their own Studio save.

These tests cover the 60 engine variants with a weight in [RailProfiles](../../../src/RailProfiles.luau) and the 14 sets referenced by the boards. Nine 90 liveries including Present Day and the separate 765 are outside this suite. Stock ID 090 is a **coach set**. The spawner references and the original Drive seats determine coverage. Changes to the roster should be reflected in the expected counts.

## Studio Edit

Use the installed game and source in the same revision. The in-game class settings apply to Rail Drive conversions only. Run [Geometry](Geometry.luau), [Performance](Performance.luau) and [LiveTuning](../LiveTuning.luau) individually with Studio's Edit execution tools. Each returns JSON. These use disposable modules and clones.

* Geometry exercises the actual client pose functions in both directions. It measures the distance between linked pins, removes the allowed travel along sliding joints and checks the length of rods. The limit is 0.010 studs. Variable linkages use 17 signed gear settings at 2° intervals over −360° to +360°. A frame count alone cannot verify alignment. The constant term of Davis resistance is checked against each model’s measured axle count and working weight.
* Performance replaces the path and clock. Both light and loaded trials include cold lockout, charging, release, reverse and 180 seconds at full power. Field `top` is the speed at 180 seconds. `t15` is elapsed time to 15 mph. `checks.envelope` starts a separate pair of braking runs at the rated ceiling, then runs ten minutes with seven coaches. Its maximum-speed stops include initial speeds that an engine may never reach under that load. `checks.recovery` measures reservoir recovery from a service application followed by emergency and release. `checks.air` covers four service steps, early reapplication, recharge, emergency peak, blowdown and slide recovery. `checks.motors` applies synthetic constant loads to the diesel heating model. `checks.fuel` starts each diesel with only 0.28 gallons to exercise depletion, automatic braking, motion and brake interlocks, refueling and restart.
* LiveTuning is a compatibility check of the existing override API with detached fixtures. Use the fleet tests for calibrated pull and stopping performance.

### Checking every load

Run Performance a second time to check all 812 powered combinations. Supply the vararg `"consists"` to the file by wrapping its full source in the following code in Studio Edit.

```lua
return (function(...)
    -- Insert Performance.luau here.
end)("consists")
```

The second mode assembles copies of the real cars up to the point where the rig would snap to the berth. It measures each engine's rear overhang and the actual car lengths, moving axle counts, orientation and cargo markers. In this mode the engine starts after charging and settling, with no prior stops. Record the time to 15 mph, let power fall, then normalize both braking trials to 15 mph. Stops in `matrix` use the measured train length. The standard `performance` comparison uses a nominal 60 ft per trailing car for both variants of the test and accelerates after the brake and direction tests. Expect small differences between modes. The corresponding live pickup and route checks keep the original rail geometry.

### Consumption and exhaustion

Use the same wrapper with `"duty"` to reproduce the 15 class-level consumption tests. Each begins in steam or idling, waits ten minutes for the separate idle reading and then runs a fixed 45-minute duty. The 001 outbound grade readings are normalized to 4½ miles and reversed on return. This time the virtual driver makes a four-minute stop before returning and uses the remaining time at rest. Water and coal usage accounts for changes in the boiler glass and firebed. The attributes are rounded, so expect small measurement errors.

Use `"exhaustion"` for the 26 dry supply tests. The fixture changes the starting fraction of one steam reserve on a detached copy. Check that the alert, shutdown and brake apply after the remaining firebed or boiler reserve is consumed. Test the moving and unbraked refill interlocks before the final braked refill. Require a successful recovery and restart. The diesel equivalent is included in the normal Performance run.

### Rebuilding the wheelsets

[RailWheelsets](../../../src/RailWheelsets.luau) needs `ServerStorage.RailTruckParts`. The installed library contains 103 geometry pieces in 12 kits. It uses the project's original mesh IDs and contains no scripts. For a clean project, deserialize [the 6105 backup](../../../archive/studio/6105/RailroadStock.rbxm) in Studio Edit and keep the returned RailroadStock folder detached. The current stock folder and the archive need to be distinct. Call the function returned by [RecoverWheelsets](../../../tools/studio/RecoverWheelsets.luau) with the archive folder. Check the counts and place only the returned library in ServerStorage. Avoid duplicate libraries. Never replace the current stock templates with the old versions.

Call the function returned by [Recovery](Recovery.luau) with the same detached archive. It checks mesh identity, color, positioning and orientation against the archive for 526 pieces in 41 catalog entries before adjusting the wheels to the rail. Release the detached archive after the check. Run Geometry, Render and Car after changing the library or truck handling. Missing kits can leave fixed wheels even when the car itself moves.

### Reproducing a valve layout

Run [Measure.luau](../../../tools/valves/Measure.luau) in Edit and compare its decoded JSON with [pins.json](../../../tools/valves/pins.json). Group indices and array order matter. When changing a mechanism, review the selected groups, lever travel and guide limits against the new model before replacing the input. From the project root with Python and NumPy installed, run

```
python tools/valves/bake.py
python tools/valves/verify.py
```

The bake rewrites [RailValveCurves](../../../src/RailValveCurves.luau). The verifier reads the serialized coefficients, measures stroke and phase on both sides and tests travel through the slot across 65 settings and 720 wheel positions. After installing the generated module in ReplicatedStorage, rerun Geometry and the live client test. The coefficients approximate the supplied Roblox mechanisms. Several link lengths and clearances are model fits.

## Studio Play Solo

Use a fresh server in the project with one authorized test player, default routes, an empty stock directory and clear berths. Run one suite at a time. These scripts create temporary models, move the test character, request streaming near the train and may temporarily control the camera. End the play session if a test is interrupted. Keep all probes out of published services.

| Server checks | What to inspect |
| --- | --- |
| [Spawn](Spawn.luau) | Identity, converted vs legacy resolution, one named attachment and one working rope per coupler, seating heights, inactive sound and speed probes, no overlapping crew controls, missing parts, cold effects, assets and cleanup |
| [Motion](Motion.luau) | Direct signed displacement and return. Reject direct movement on both unpowered replicas |
| [Pickup](Pickup.luau) | Approach, latch and pull each set from its actual berth |
| [Track](Track.luau) | Reversed helpers, a pusher behind a car, three engines, parked cuts, towing with and without seven intervening coaches, momentum, loaded service and emergency stops |
| [Grades](Grades.luau) | A 475, 89 and Mavis on graded and curving track with seven coupled coaches |
| [Curve](Curve.luau) | Truck swing, pivot error, centerline offset and return to the starting point for all powered entries |

Use Studio execution with script-source access for the server checks. Track, Grades and Curve instrument only temporary copies of the drive modules. Their clock advances faster than real time. Record all returned rows, error arrays and counts.

### Original comparison

[Baseline](Baseline.luau) runs only in an isolated copy of the project from before the fleet review. It measures the original assembly masses including the seven Half Hourly cars, runs the old controls through the same level test and reports the maximum speed and the first loss of readiness. The engine and car masses in `before` use Roblox assembly units. The new `lb` figures use pounds. Compare motion, pressure and stop distances across revisions. The new replica results intentionally omit traction trials.

### Checks with a live client

Run each row left to right. First run the preparation file on Server, then the client file on Client, then the final file on Server. For long functions keep the returned JSON in a temporary StringValue in ServerStorage to avoid output truncation. Cab, Tow and Road must run in the same server scripting context as the game so they use the actual seat and Train Remote registration. Execute CabServer as the source of a temporary server Script. It writes CabResults and destroys itself. For Tow and Road, put the server file inside this wrapper in a temporary server Script after the client is ready. Start these probes during Play only. The long runs can exceed the execution window of a single command.

```lua
local result=Instance.new("StringValue")
result.Name=script.Name.."Results"
result.Parent=game.ServerStorage
local ok,value=xpcall(function()
    -- Insert TowServer or RoadServer here, including its return.
end,debug.traceback)
result.Value=tostring(value)
if not ok then warn(value) end
script:Destroy()
```

| Prepare | Client | Server | Checks |
| --- | --- | --- | --- |
| [Render](RenderPrepare.luau) | [Client](RenderClient.luau) | [Server](RenderServer.luau) | Inject known local odometer, pressure, signal, throttle and gear states. Read back actual motor and visible part poses, port coordinates, axes, particle stages and playing sounds. Separate cold audio loading from playback |
| [Car](CarPrepare.luau) | [Client](CarClient.luau) | [Server](CarServer.luau) | Simulate signed frame corrections and measure visible wheelset rotation for each of the 65 vehicles, including all 130 truck frames, 272 axles and separately attached details |
| [Cab](CabPrepare.luau) | [Client](CabClient.luau) | [Server](CabServer.luau) | Actual seated, remote and fireman interfaces, text fit, permissions, first-person view through each side, camera and avatar restoration, and departure cleanup |
| [Tow](TowPrepare.luau) | [Client](TowClient.luau) | [Server](TowServer.luau) | Pick up both replicas, tow in both directions, test brakes and parked air, use the remote and cut them loose |
| [Road](RoadPrepare.luau) | [Client](RoadClient.luau) | [Server](RoadServer.luau) | Real-time seat commands on all 58 powered entries, forward service stop and reverse emergency stop. Inspect `static` on every row. On diesels compare idle and loaded fuel flow, reject refueling in motion and refuel after the stop |
| [Line](LinePrepare.luau) | [Client](LineClient.luau) | [Server](LineServer.luau) | Simulated round trip on the actual main line with seven coaches. Pause at two curves and measure rendered jaw closure and shank alignment |

Line's virtual driver targets 15 mph. The server checks both ends twice per simulated second. The client uses either link to find the mate during streaming. After settling, the sample must have both references. A `oneSided` reading fails the run. This catches the duplicate empty rope issue on Lady even if the visible jaws stay aligned. It returns with the same coupled train, without a runaround. Grade is in percent in Line. In Grades the raw readings are tenths of a percent. Distances include studs and converted feet at 6.4 studs per 56 inches, using the game's speed convention. These are simulation results. The historical references provide ratings and operating principles. The measured stops apply to this simulation.


CabClient also opens and closes the installed EngineerView event for both occupied positions. It checks that a point on the track 130 studs ahead is in the viewport, then verifies camera release. In each recorded driver or fireman row, `view` holds X, Y, Z relative to RailEngine, the three components of the forward vector, the projection result and the distance from the seat. A projection alone cannot detect a blocked window. Inspect views from both sides, including the boiler and the controls, on the actual client.

In Track, `event` reports two more train formations. A powered switcher couples to seven Half Hourly coaches and pushes them onto an unpowered replica. It pushes to 15 mph, makes a full service stop, recharges, pulls back at 15 mph, makes an emergency stop and cuts off the replica. The pipe delay is measured at the replica to 0.1 s.

### Actual wheel, valve and exhaust checks

In Road the client sets full gear, then uses light power for a little over three driver revolutions in each direction. The `cadence` and `backwards` records contain visible wheel travel, the first-to-last onset interval in turns, combined clip starts, missed sequence numbers, frame count, slowest frame time and the two stem strokes in prototype inches where fitted. Both banks playing a beat at the crossover count once. The last beat need not land on the last frame. Divide the number of **intervals** by their observed driver turns. Check for four beats per revolution, missed clips and an unexpectedly slow client. These counts measure AudioPlayer starts. They do not measure what a listener heard on their device. Keep the stem indices aligned with the group ordering in the valve baker and verifier.

Road and Tow also record `rollForward` and `rollReverse` on the straight. Each entry gives the signed distance of the displayed engine frame in studs, the number of samples, slip samples, largest observed angular step in radians and one array per axle. Each array contains the axle group (D for driver or replica wheel, W for an additional wheelset), modeled rolling radius in studs, unwrapped angle in radians and signed distance at the tire in studs. The calculation uses rendered parts and the engine frame, independent of the odometer. Require no slip, a clean angular step under a quarter turn and less than 2% discrepancy between tire and body travel.

For Render, read the emission axis corresponding to the emitter's local normal. Check the stack, whistle, cylinders, pump and safety jets at the actual attachments. Use the emitter's class as well as its name because a pump sound can share the emitter name.

To repeat the pressure test, sit in a freshly spawned, cold Strasburg Thomas (stock-094). Stay near the engine in exterior view. Run [PorterClient](PorterClient.luau) on the client and leave the controls alone until it returns. This uses the cab events to charge the boiler, sample idle and H separately, switch to manual firing, sample both safety valves at 180 psi and verify reseating under automatic firing. It records the local origin, axis and visibility of each plume. These steps apply to the simulation only.

### Route data

For [LineServer](LineServer.luau), create a temporary empty Folder called `LineProgress` in ServerStorage first. Each child named by stock ID then holds the two trace arrays as JSON. The server returns the trip summaries separately. Without that folder the traces stay in the returned JSON, which can exceed the Studio output window. A complete run has 58 keys. The review stores both traces under their respective legs in `line`.

Motion advances in 0.1 second steps. The driver checks the consist every 0.5 seconds and logs telemetry every 250 studs starting just after release. The service stop adds further distance beyond the final telemetry point. The stored columns, in order, are

1. X, Y and Z of the locomotive reference frame in studs
2. Speed along the run in mph, smoothed grade in percent and elapsed seconds
3. Main reservoir psi, boiler psi or diesel rpm, indicated force in lbf and engine cylinder psi
4. Distance in studs from departure and regulator position from 0 through 8

The outbound leg runs tender first. The reverse trip uses the same string of cars with no runaround. An engine can dwell, slow on the steep section or exceed the target briefly on a descent. `stopFeet` is the distance from the final service command. `returnError` is the distance between the start and the stopped reference point. It includes the distance left for stopping. Axial slack and bearing travel are measured separately on every connection.

### Local checks

From the project root use Python 3 to run `python tools/fleet_report.py` to rebuild the offline report and `python tools/verify_rail_fleet.py` to check the saved evidence, documentation, report and source hashes. A local pass covers only the recorded build. After a model, asset or controller change, collect fresh Studio measurements.

With Chrome and Playwright available, run `node tools/rail_fleet/test_report.cjs previews/rail-drive/review.html --all`. This opens only the local file in an offline browser context. It tests all engine and load choices, both helper tables, the chart controls and gallery navigation. It checks layout at widths of 390, 810 and 1,376 pixels.

The `meta.source` entries in the recorded `results.json` identify the Studio instances and SHA-256 digests of the sources normalized to LF line endings. When another project has a different local revision, `workspaceSha256` identifies that file. To recover the checked Studio text in memory, apply each `studioLines` replacement in reverse order. The three values are the zero-based first line, exclusive end line and replacement text. The verifier checks the full digests before and after. It never rewrites either project.
