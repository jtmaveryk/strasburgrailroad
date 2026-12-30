# Development notes

The entries below cover different Studio saves. Use the version on each entry when comparing results.

## Exterior wind and coach clacks · unpublished 6318

The exterior camera keeps speed-dependent wind while the player sits or stands aboard a moving Rail Drive train. The camera determines whether walls muffle the sound. Inside an enclosed coach, the rail joints receive an additional 2 dB of bass reduction, 8 dB in the mids and 14 dB in the highs. The bell, whistle, flange squeal and couplers bypass this extra filter.

[Rider wind check](../benchmarks/engineer/RiderWind.luau) · [Ambience](../src/CoachAmbience.client.luau) · [Rail contact](../src/RailContact.client.luau) · [Audio routing](../src/EngineerAudio.luau)

## Sprint controls · unpublished 6316

Click the left stick (L3) or tap **Sprint** just above the right edge of Jump to run at 32 studs/s. Click again or tap **Walk** to return to your previous speed. On keyboard, hold Left Shift. Sitting down, entering freecam, opening the Roblox menu or losing window focus cancels sprint.

[Sprint controller](../src/Sprint.client.luau) · Studio checks covered the gamepad emulator, iPhone 17 Pro and iPad Pro M5 landscape layouts, keyboard, controller disconnect and respawn.

## Rail Drive and Legacy Physics · development save 6303

Lead+ can switch physics on the existing engine, passenger and freight boards. The choice carries across boards for the current server session. [Fleet guide, historical ratings and test coverage](../RAIL-FLEET.md) · [Menu preview](../previews/rail-drive-menu.jpg)

## Softer rail wear · unpublished 6302

The worn band is narrower and fades more gradually into the weathered steel. Running rail tops are 10 RGB levels darker (132118465664824) and guard rail tops are 7 levels darker (103982203164725). The rail sides and reflectivity maps are unchanged. To restore only the version 6300 colors, set RESTORE to true in [ReduceRailWear](../tools/studio/ReduceRailWear.luau) and run it in Studio Edit.

## Rail finish · unpublished 6300

[Guard rails at the station](../previews/guard-steel.jpg) · [Guard material setup](../tools/studio/GuardSteel.luau)

The 198 guard rails and flared ends match the running rails along the sides. Their tops use a warmer color and higher roughness for a softer reflection. The shared guard maps are 101972724124772 and 120351820313770. Version 6299 softened the running rail tops by 16 RGB levels per channel (127287546362039). ServerStorage.TrackMeshAssets retains the earlier map as OriginalSteel (101553929821727).

## Outdoor and Rail Drive audio · unpublished 6295

[CoachAmbience](../src/CoachAmbience.client.luau), [EngineerAudio](../src/EngineerAudio.luau) and [EngineerEffects](../src/EngineerEffects.client.luau) belong together in StarterPlayerScripts. Each listener hears one countryside mix, even with no trains spawned. MoveSun still controls local time. Morning birds give way to crickets at dusk. After dark the field wind drops, a lower gust rises and one of two distant owl calls plays occasionally.

The camera samples overhead cover and 32 directions through nearby walls about four times a second. A roof with open sides lets sound through. Closing the last opening fades out the outdoor recordings. The probes ignore characters, Rail Drive stock, tagged foliage and invisible helpers. They rely on streamed, queryable geometry, so a very small or distant opening can fall between rays.

The cab, tender, running boards, coach saloon and end platforms follow the displayed train. Both 765 windows affect the mix individually. Closed coaches soften outside train sounds and wind while retaining low wheel rumble. Open cars and exposed decks get stronger wind as speed rises in either direction. A listener beside the track hears one passing rush regardless of the number of cars.

Studio client checks cover [doors and roofs](../benchmarks/engineer/BuildingAmbience.luau), [day and night](../benchmarks/engineer/NightAmbience.luau), [engine and tender](../benchmarks/engineer/OutdoorAmbience.luau) and [coach transitions](../benchmarks/engineer/CoachAmbience.luau). Run them individually in solo Play. The engine check needs one parked Rail Drive locomotive and simulates speed locally.

## Weathered oak and rail steel · unpublished 6292

[Main line](../previews/oak-main.jpg) · [Switch stand](../previews/oak-switch.jpg) · [Studio audit and group asset IDs](../benchmarks/track-6292.json)

All 35,161 ties use the Strasburg Weathered Oak material with grain, knots, surface relief and roughness. Straight sections reuse meshes of 8, 16, 32 or 64 ties. Short panels follow changes in direction and grade. The 64 stand timbers remain individually adjustable. The spikes and plates share the panel material and use darker vertex colors.

| Track detail | 6289 | 6292 |
| --- | ---: | ---: |
| Tie parts and unions, including MeshParts | 6,706 | 2,391 |
| Tie triangles at full detail | 3,440,172 | 2,371,404 |
| Separate railhead strips | 4,625 | 0 |
| Rail SurfaceAppearance instances | 0 | 4,954 |

The counts exclude the existing ballast and rail geometry. The rail meshes share three maps for the worn steel tops and oxidized sides. This includes the switch blades, short closure pieces and turntable. Check rails retain their darker finish. These counts measure geometry in Studio. Frame rate and loading times depend on the client and streaming.

ServerStorage.TrackPerformanceBackup holds the previous tie assembly and strips. To reverse this pass, run [RestoreOptimizedTrack](../tools/studio/RestoreOptimizedTrack.luau) in Studio Edit. Review the dry run before setting APPLY to true. For older layouts, continue with RestoreTrackFinish and then RestoreRailTies in that order. The shared assets remain in group 445190. ServerStorage.TrackMeshAssets records their IDs.

[Panel assembly and rail materials](../tools/studio/OptimizeTrack.luau) · [Asset generators](../tools/studio/TrackMeshAssets.luau) · [Edit audit](../benchmarks/AuditRailTies.luau)

## Track finish and switch stands

Studio version 6289 is saved and unpublished. The [main line](../previews/weathered-line.jpg) has dark iron rail sides, narrow steel running surfaces and weathered brown-gray ties. The yard ballast has a darker tint. Each of the [32 switch stands](../previews/stand-timbers.jpg) sits on two full-length timbers. They replace 71 overlapping ties, bringing the total to 35,161. Six stands have extra sloped ballast and five have small terrain adjustments. The steel strips are visual only and omit the moving blades.

[FinishTrack](../tools/studio/FinishTrack.luau) is the one-time conversion from version 6286. ServerStorage.TrackFinishBackup holds the previous timber assembly and the terrain data. Original colors are stored on affected parts. The original switch support unions remain hidden in place. To return to the 6286 layout, run [RestoreTrackFinish](../tools/studio/RestoreTrackFinish.luau) in Studio Edit with APPLY set to false to verify the backup, then true to restore. Only use the older restoration below if you also want the textured layout back.

## Timber rail ties

Studio version 6286 is saved and unpublished. Workspace.RailTies contains 33,427 standard and 1,741 narrow-gauge ties in 6,627 non-colliding parts and unions. The models are grouped by area and 512-stud grid square. Straight and curved sections reuse short panels. Long switch timbers span both routes. The original ballast remains, lowered where needed to expose the wood. Eight welded or walkable beds use a separate visual mesh to preserve their original positions.

ServerStorage.RailTieBackup holds the 2,145 original textured beds. Each OriginalBed reference points to the matching Workspace mesh. To restore, run [RestoreRailTies](../tools/studio/RestoreRailTies.luau) in Studio Edit with its default dry run first. Set APPLY to true to restore the textures and bed positions and remove Workspace.RailTies. The backup remains available.

[Backup](../tools/studio/BackupRailTies.luau) · [Build from the backed-up layout](../tools/studio/BuildRailTies.luau) · [Edit audit](../benchmarks/AuditRailTies.luau)

## Nickel Plate 765 · Cab, pilot and tender · development save 6396

[100 matched views](../previews/NKP765-detail.html) · [Full-size pairs](../previews/NKP765-detail-pairs.zip) · [Changes and checks](../previews/765-detail/README.md) · [Studio measurements](../benchmarks/engineer/765-graphite.json)

The Rail Drive 765 has a weathered graphite smokebox, two steps on each front ladder, a swept pilot, wired lamps, open space below the ashpan and a revised cab. Each side of the cab has a narrower crew seat and a backless passenger cushion. The forward shift of the backhead leaves room for the crew and the brake controls. The outside window frames are black and the wooden inside faces remain brown.

On the tender deck, click or tap one of the three filler covers to open or close it. The water surface follows the current tender reserve. The opening requires the 765 crew rank and a distance of 13 studs or less. The lid moves independently of the refill controls.

[Model installer](../tools/studio/Graphite765.luau) · [Rig and openings](../benchmarks/engineer/Graphite765.luau) · [Seats and clearances](../benchmarks/engineer/CabClearance765.luau) · [Lid travel](../benchmarks/engineer/WaterHatches765.luau) · [Surface checks](../benchmarks/engineer/MeshFinish765.luau)

## Nickel Plate 765 · Rail Drive body collisions

The active 765 uses 31 collidable blocks in total. The body pass added 12 invisible blocks and reshaped the cab floor, gangway and tender deck. The upper boiler, roof, pilot, bunker and decks support standing passengers. The chassis, firebox, cab sills, drawbar and tank block walk-throughs. Both cab entrances, sliding windows, couplers and moving gear retain their original controls. The existing Rail Drive rig attaches the blocks to the engine and tender separately.

[Studio setup](../tools/studio/BodyBoxes765.luau) · [Play Solo standing and walking checks](../benchmarks/engineer/Walk765.luau)

## Rerail · Lead+ test tool

Stop the train, leave all seats and deselect the Train Remote. Equip **Rerail** and click the engine, tender or a car. Aim at a rail or the ties. The selected vehicle's midpoint follows the cursor and the arrow shows its front. Use **Flip** to reverse the placement or **Cancel** to clear the selection. Click the desired section to move the existing train and its coupled cars together. [Studio preview](../previews/rerail.jpg)

Choose a clear, mostly straight section long enough for the whole train. The server checks rank 250 or higher, the equipped tool, occupancy, couplings and both running rails before placement. Tight curves, narrow gauge, static display models and unsupported couplings are outside this test. The preview uses streamed track and the server makes the final clearance check.

StockFactory records the original assembly positions through ServerScriptService.RerailService. ReplicatedStorage.RerailTrack fits the rail pair for both the preview and the server. StarterPlayerScripts.RerailClient handles selection and cleanup. ServerScriptService.Rerail holds the handleless Rerail tool and its Link RemoteEvent.

## Engineer V2 operations review · unpublished 6214

Both **90 V2 and 765** use the shared drive and cab. In the engineer seat or on the Train Remote, **W** releases the train brake, waits for pressure to recover and adds power. **S** removes power, then applies the train brake. The independent brake on **T** closes the regulator. Releasing it leaves power at zero. After a **Z** stop, tap **W** at a standstill to reset, then use W again for power. The on-screen train brake can also be moved fully to release at a stop. If the last engineer leaves while moving, full service brings the train to a stop before neutral. A fireman can keep tending the boiler throughout.

The cab shows train brake step and pipe pressure together, live startup targets and the sand timer. Boiler markings follow the locomotive's working pressure. The fireman sees water, grate and pressure even when folded, along with injector flow and refill feedback on the open panel. Choosing the same firing mode from two stations leaves the shared boiler in that mode.

**Yard exit.** Back out slowly, tender first. The shed, yard and main trailing switches can line for an uncoupled V2 tender. If a switch is occupied or locked, the cab names the blocked route and applies full service. Once clear, check the alignment and release manually. This is a short approach aid with a maximum detection range of 68 studs. Faster or heavier trains may need more distance. The facing crossover and movements with cars ahead of the tender still require manual routing.

[Blocked route in Studio](../previews/765-blocked.jpg) · [Studio results](../benchmarks/engineer/operations-review.json) · [Brake checks](../benchmarks/engineer/Interlocks.luau) · [Crew handoff simulation](../benchmarks/engineer/CrewHandoff.luau) · [Occupied and coupled approaches](../benchmarks/engineer/ApproachGuard.luau)

## Engineer V2 crew and yard operation · unpublished 6212

**The Train Remote and engineer seat share W/S.** Select a V2 train and W releases the train brakes before opening the regulator. S closes the regulator before setting the brakes. F and R are unbound. Putting the remote away releases control and returns W/S to walking. If you are sitting in a cab, its seat controls resume. Equip the remote again to reconnect to the same locomotive. The selection lasts until you press **Deselect** on the tool or cab, the locomotive is deleted, or you leave the server. The last engineer leaving closes the regulator and sets the train brakes, even if a fireman remains aboard.

**Fireman seat.** Sit opposite the engineer on 765 or 90 V2. The fireman starts in cab view. Use C to toggle the camera, U to fold the panels and J, K and P for startup. Select **Set manual** for coal feed, damper and injector. Refill while stopped with brakes set. The two crew members share the same boiler and tender supplies. The server checks the fireman seat separately and allows only firing and startup commands. [765 fireman view](../previews/765-fireman.jpg)

**Engine house.** Walk into a timber door from inside to push it outward. Each half of the east bay and stores doors swings independently. You can also click the leaf or use **E** to open or close it. Step clear of its swing before closing. The two crew doors also have brass handles and swing shut after passage.

Only the two west roll-up shutters use hand chains. Hold **E** to raise or **F** to lower, use **X** or **Y** on a gamepad, or hold the on-screen prompt. Release or walk away to stop at any height.

Use the timber crossings over the inspection pits. A closing door reopens if a person enters the path. The west shutters open for moving stock on approach, and both ends protect trains crossing the sill. The shop switch controls the pendants, work lights and bench lamps.

**Leaving the engine house.** Check that the door is fully open and line the facing crossover for the main. As an uncoupled V2 tender backs onto each merging track, the shed, yard and main switches can line to accept it if clear. The prompts lock during passage and the previous alignment returns once the train clears. The automatic approach covers the V2 tender leading in the direction out of the yard. A blocked switch, a different movement or coaches leading still require the crew to check the route. The earlier 935-stud test followed the siding.

**Studio setup.** Install [EngineHouseChain](../src/EngineHouseChain.luau) as a ModuleScript in ReplicatedStorage before running [EngineHouse](../tools/studio/EngineHouse.luau) in Edit. The builder keeps the original parts and east apron positions under ServerStorage.EngineHouseOriginal and installs the client animation on the two west shutters. Install [EngineHouseDoors](../src/EngineHouseDoors.luau) as a ModuleScript and [EngineHouseService](../src/EngineHouseService.server.luau) as a Script in ServerScriptService. The [Edit check](../benchmarks/engineer/EngineHouse.luau) exercises the links, controls, door motion and No. 765 clearance on copies. [RestoreEngineHouse](../tools/studio/RestoreEngineHouse.luau) reverses the retrofit using the archive.

The shared scripts live in ServerScriptService (StockControls, TrainRemote, YardTrailingPoints), the Train Remote tool (RemoteCab), StarterPlayerScripts (EngineerEffects) and ServerStorage (EngineerV2Cab). The train templates carry a FiremanSeat and a V2TenderEnd tag on the rear coupler. The three turnout references live under YardTrailingPoints.

[Fireman seats](../tools/studio/EngineerCrewSeats.luau) · [Turnout setup](../tools/studio/YardTrailingPoints.luau) · [Driving test](../benchmarks/engineer/CrewDrive765.luau) · [Occupancy check](../benchmarks/engineer/YardOccupied.luau) · [Play results](../benchmarks/engineer/crew-and-yard.json)

## Engineer V2 audio, cab controls and switch clearance · unpublished 6211

Both V2 engines use the same **W / S** control. W releases one train brake step at a time, waits for pressure to recover and then opens the throttle. S closes the throttle, coasts at zero and then applies the brakes. Hold either key to repeat. **Z** makes an emergency stop. After stopping, press **W** once to reset, then press again for power. **T** still opens the independent brake and cutoff. F and R have no V2 brake binding. The remote uses these same bindings while a V2 engine is selected.

Press **C** while seated and hover over a handle to see its name, purpose and live setting. Drag up or right to increase, down or left to decrease. A click pins the step buttons. Click the readout to dismiss them. On 765, use the moving throttle, reverser, train brake and independent brake. Look down for the independent. On 90, the throttle and reverser have interactive grips on the fixed cab mesh. Use the sliders for braking. The cab sliders show their own help on hover. [765 cab preview](../previews/765-cab-hover.jpg)

The shared client mix follows the camera, steam pressure, tractive effort, speed, cutoff, actual brake pressure, slip and sanding. Opening 765's windows reduces the high-frequency loss in cab view. The same 90 recordings serve both engines. The nominal outer limits are 2,000 studs for the whistle, 1,450 for exhaust, 950 for the bell, 680 for valves, 550 for wheels, 420 for steam and pumps, 275 for rail joints and 195 for fire. Audibility also depends on streaming. An isolated listener sends the fleet through one outdoor reverb, compressor and limiter. No global audio setting changes.

Steam whistles on Rail Drive and Legacy Physics return from the valley on the outbound train’s right after 1.35 seconds. The echo follows the actual whistle pattern and fades over successive repeats. For the Ghost of Old No. 6, play PA line 06e, have the engineer whistle, then leave time for the answer before 07a. The PA itself does not trigger a whistle. [Play Solo echo check](../benchmarks/engineer/WhistleEcho.luau)

The reverse test lined the shed exit toward the yard and the crossover toward the main. Stock 765 jammed at the crossover. After adjusting all eight guides, it cleared the 935-stud route at 11 studs/s. The slow crossover run at 6 studs/s peaked at 0.33° roll. All tests used server-driven motors in solo Studio. The audio checks measured levels and emitter response. They do not cover the subjective mix or multiplayer operation.

[Measurements](../benchmarks/engineer/v2-mix-and-yard.json) · [Audio trial](../benchmarks/engineer/AudioTrial.luau) · [Yard trial](../benchmarks/engineer/ReverseYard765.luau) · [Guide settings](../tools/studio/Guide765.luau) · [Grip registration](../tools/studio/SharedCabGrips.luau)

## 765 exterior and tender · unpublished 6206

Click either rear cab window to slide it open or closed. In seated cab view, **[** operates the left window and **]** the right. The Delete button is on the right side of the tender's rear sill, facing backwards like 90's. The engine board still uses the right track and the Lead+ restriction.

The 765 front number board uses a 1024 × 320 texture baked from the original gold lettering. All seven wheelsets retain their full mesh detail. On the current Rail Drive model, only the four driving axles have white rims. Whistle steam follows the angled barrel. The tender sits 2.096 studs farther back. The gangway, drawbar, chains, hose lengths and spawn bounds account for the extra distance.

Universal joints let the trucks steer and pitch while keeping the tender upright. In single-player Studio runs, peak moving roll on the straight fell from 3.02° to 0.026°. The finished tender peaked at 0.21° on the bend. These were direct motor tests. The Studio viewport stayed at 1 × 1, so the final appearance at distance and pointer interaction still need a rendered check.

[Installation and group assets](../tools/studio/Refine765.luau) · [Edit checks](../benchmarks/engineer/Check765Revision.luau) · [Drive trial](../benchmarks/engineer/Tender765.luau) · [Measurements](../benchmarks/engineer/765-revision.json)

## Nickel Plate Road 765 · unpublished 6204

Choose **Free → NKP 765 (Engineer V2)** at the engine board. The right track needs to be clear for the full engine and tender. Development Leads and above (rank 250+) can preview, spawn, sit at the controls or select 765 with the Train Remote. The standard 90 and the existing 90 V2 access rules are unchanged.

Start with J, K and P as prompted. Use E or Q for direction, W and S for blended power and braking, Z for emergency, H for whistle and B for bell. The remote shares the cab controls, including W/S. 765 uses the 90 sound bank for now.

While seated on 765, press **C** for cab view. Right-drag to look around. Drag a lever or click its brass ring and use **− / +** by the handle. Click the readout to dismiss it. Look down for the independent brake. **U** folds the side panels. Press **C** again to leave cab view.

### Shared V2 installation

- The single disabled LocalScript `ServerStorage.EngineerV2Cab` matches `src/stock/EngineerCab.client.luau`. StockControls clones it into the operator's Car.Frame for both seated and remote sessions. Leave out per-seat LocalScripts in V2 frames. Standard cabs keep theirs.
- StockEngineer reads PoweredAxles, DriverRadius, WorkingPSI and LightEngineMPH on each V2 model. The 90 defaults are 5, 3.2, 200 and 50. The authored 765 uses 4, 3.943, 245 and 80. Its Drive seat sets CabNameplate, CabRailroad, CabEye and MinimumEngineerRank. EngineerEffects supplies shared sound and camera behavior.
- `StarterPlayerScripts.BerkshireMotion` handles the tagged 765 running gear, levers and needles. The shared `ServerStorage.EngineerV2Cab.CabControls` ModuleScript matches `src/stock/BerkshireCab.luau`. It uses the shared handlers for the grips and draws seven scales during 765 cab view.
- Keep `EngineerAudio` as a ModuleScript beside `EngineerEffects` and `RailContact` in StarterPlayerScripts. Install the matching `StockControls` in ServerScriptService. It sends signal state, sample IDs, source offsets and coupling or cylinder onsets to each listener. The V2 client owns playback.
- The private buttons in ServerStorage are EngineerV2Button and BerkshireV2Button. Each Model reference has its own StockId. Keep these out of Workspace. RailroadSpawners validates them separately, and the four boards share SpawnerMenu.

[Studio setup for the existing model](../tools/studio/Berkshire765.luau) · [Edit audit](../benchmarks/engineer/Audit765.luau) · [Play results and test limits](../benchmarks/engineer/765.json)

## Train UI · unpublished 6185

Keycaps fit their button height with a three-pixel inset before scaling. [Studio measurements](../benchmarks/engineer/keycaps.json) cover the pilot and standard remote. Version 6184 is the rollback before the inset change.

The Train Remote shows only a gold outline and the engine name on hover. Selecting opens the shared instruments. Deselecting clears the controls. The remote shows nothing over empty track.

[UI review](../benchmarks/engineer/ui-review.md) · [Play results](../benchmarks/engineer/ui-review.json) · [Studio inventory check](../benchmarks/engineer/AuditUI.luau)

## Shared cabs · unpublished 6182

[Cab guide and Play captures](../performance/engineer-90.html) · [Studio checks](../benchmarks/engineer/hud.json)

Press **U** to hide or restore the side panels. The left side controls motion, braking and signals. The center shows speed. No. 90 V2 has working pressure gauges and a Fireman panel on the right. The Train Remote shares the controls with seated engineers and other selected leads. W and S control the selected V2 engine. Put away the remote to walk.

## Earlier pilot · unpublished 6178

[Cab guide](../performance/engineer-90.html) · [Studio evidence](../benchmarks/engineer/startup.json) · [Recorded audio cuts](../audio/90/regions.json)

No. 90 Engineer V2 is a separate cold-start locomotive. Use J, K and P when prompted, then E or Q and W. Z applies the emergency brake. C toggles cab view with a free pointer. The automatic fireman can hand over to the driver. Only The Last Spike rank 250+ receives the Train Remote or sees the pilot in the menu. All players can see the result on the tracks.

The latest inventory covers 38 source files, including 69 standard cabs and one dedicated EngineerCab. The prior pop-valve build is 6171. The 6170 menu restriction and 6169 pilot remain archived for comparison.

## Earlier access build · unpublished 6170

[Drive 90 (Engineer V2)](../performance/engineer-90.html) · [Implementation and tests](../benchmarks/engineer/README.md) · [Earlier measured gains](../performance/measured-gains.html)

Under Free, everyone can select 90. The Last Spike’s Development Team Leads and above (rank 250+) can also select 90 (Engineer V2). Keep the pilot TextButton at ServerStorage.EngineerV2Button with its Model reference to stock-102. The server adds it to eligible engine menus and checks access on preview and spawn. [Studio access checks](../benchmarks/engineer/access.json) cover missing rank, 249, 250, 255 and rank loss. Use E and Q to change direction through neutral, W and S to change throttle, H for whistle or horn, and B for a working bell. A and D no longer signal. On V2 use W and S for blended power and braking and X for sand. StockEngineer is in ServerScriptService and EngineerEffects in StarterPlayerScripts. There are now 70 cab scripts, 102 stored templates and 83 public entries plus the pilot. Version 6169 is the pre-restriction rollback. Version 6158 is the pre-pilot rollback. The historical measurements below refer to that version or earlier.

## Mesh release · 6158

[Train mesh report](../performance/mesh/REPORT.md) · [Benchmarks](../performance/mesh/index.html) · [Four-version comparison](../performance/mesh/HISTORY.md) · [Visual comparison](../performance/mesh/visuals/index.html) · [Original trains](../archive/studio/6105/README.md)

[Earlier fleet review](../performance/FLEET.md) · [Earlier fleet dashboard](../performance/fleet.html) · [Streaming tests](../performance/RESULTS.md) · [Studio migration notes](../tools/studio/README.md)

The changes were applied to the open Studio edit model for place 5690559708. This folder contains source copies, diagnostics and the performance report. It contains train archives and relies on Studio for the complete place. Keep the existing Studio models, UI, values, and object references in place. The earlier fleet work used rollback 6058 and development save 6085. The train conversion starts at unpublished version **6105**. The tested mesh build is unpublished version **6158**, confirmed by the [Team Create save response](../performance/mesh/save-receipt.json). The open Studio session reported its starting version, 6129. See the [two clean-session comparisons](../performance/mesh/RECHECKS.md) for the variation in yard FPS. The [standing-player trials](../performance/mesh/STANDING.md) compare the two libraries at the same locations in one session.

## Driving a locomotive on PC

Hold **H** for the whistle or, on the four horn-only engines, the horn. Press **B** once to ring the bell and again to stop it. The original buttons and bell switch still work. Keys are limited to the driver and pause while typing. See [equipment by locomotive](../performance/mesh/keyboard.csv), [all 69 cabs](../performance/mesh/KEYS-FLEET.md), [key checks](../performance/mesh/KEYBOARD.md), [moving H and B tests](../performance/mesh/KEYS-MOVING.md) and [diesel connections](../performance/mesh/DIESELS.md).

## Train conversion

All 101 catalog entries have mesh geometry, including 83 selectable models and 18 unlisted templates. The catalog fell from 113,403 to 51,375 parts and from 30,215 to 14,006 unions. The conversion made no new unions. It also covered 54 world displays, 22 stored models and 61 loose yard wheelsets. Twelve existing mesh displays and three stored reference originals kept their prior geometry.

The [repair list](../performance/mesh/MESH-REPAIRS.md) locates nine original parts whose two legacy asset IDs failed to load. The original references are preserved on Cagney #3, RDG 1887 and SRC 4.

The [asset manifest](../performance/mesh/assets.csv) records 1,316 group-owned assets. The place uses 964 of them across 1,989 placements. Earlier revisions stay in The Last Spike inventory. No personal uploads were used. The [model ledger](../performance/mesh/models.csv) maps IDs to parts, meshes, joints and masses. The [draw-call study](../performance/mesh/DRAW-COSTS.md) measures six high-cost trains. The [texture study](../performance/mesh/TEXTURE-COST.md) includes the yard and moving camera trials. The [geometry report](../performance/mesh/GEOMETRY.md) explains the retained unions and the exceptions to the part reductions.

The saved stock separates rendering from contact surfaces and ballast. The conversion keeps existing rolling mechanisms and support frames. It corrects diesel coupler touch settings, switch contacts, loose components and preview framing. The N5b caboose, three RBOX cars and the Cinder Catcher lounge car received additional ride checks. The 32 [recentered contacts](../performance/mesh/HANDLING.md) moved sideways by 0.417 stud. The visible wheels, contact dimensions and grip stayed the same. See [occupied rides](../performance/mesh/PASSENGERS-FINAL.md), [automatic ownership](../performance/mesh/PASSENGERS-AUTO.md), [coupling tests](../performance/mesh/HANDLING.md), [downhill holds](../performance/mesh/GRADE.md), [uncoupled coasting](../performance/mesh/COAST.md), [fleet checks](../performance/mesh/ROADWORTHY.md), [frame delays during spawning](../performance/mesh/ARRIVALS.md) and [maintenance notes](../tools/mesh/README.md).

For passenger script and scheduling changes, see [seats and registration](../performance/mesh/SEATS.md). For the new train measurements, see the [test sequence](../benchmarks/mesh/README.md), [full trains](../performance/mesh/RIDES.md), [coupling all 14 car sets by contact](../performance/mesh/CONTACT-RIDES.md), [remaining passenger and freight sets](../performance/mesh/ADDITIONAL.md), [rolling after uncoupling](../performance/mesh/COAST.md), [passenger and engine controls](../performance/mesh/CONTROLS.md), [powered locomotives](../performance/mesh/TRACTION.md) and [per-model graphics](../performance/mesh/RENDERING.md).

## Earlier changes

- **Startup.** Neutralized two enabled scenery scripts that concealed external module calls, removed two obfuscated script bodies in the stored museum and replaced the separate ShiftSprint dependency with a local Left Shift controller. It uses the existing ShiftToRun speed of 32, restores the prior speed on release or focus loss and avoids stacking both implementations. The original Adonis loader was excluded during testing and restored afterward. Its downloaded code was not audited.
- **Scenery.** Coach audio still uses the RouteFoliage tags after removal of the Hide Trees button. Removed 3,343 bush shadow casts and turned off shadow generation for 136 decorative lights while preserving station lamps. Changed 251 precise foliage meshes to automatic detail. Six scenery flags animate near the viewer. The later map update switched 9,838 additional mesh and solid-model objects to automatic detail, removed 3,212 unnecessary touch checks and applied distance rules to 156 lights. Truck headlights and reverse sound follow material changes. The Amish truck’s wheels and suspension sleep only when the truck has been stationary, unoccupied and clear of players and moving traffic for eight seconds. A player within 320 studs, a passenger, or nearby moving traffic wakes it. Set AutoPark to false on its ATSGiver to opt out. Removed per-touch logging on the driver seat and disabled legacy scripts on three decorative shovel heads that lack their required team and audio. Moved 218 invisible TrackHandle helpers and their disabled scripts into ServerStorage.TrackEditorHandles, each with its OriginalTrack link. Disabled controllers on five empty ad packages whose ADpart was missing. Restore a complete package before re-enabling an ad.
- **Player systems.** The loading screen waits for game readiness, interface images and the character, with a 12-second fallback and a working skip. A single server group lookup supplies rank display, leaderboard and chat metadata. The server restores name tags after avatar appearance loads. Badge pads now debounce. The two existing pass IDs 12050469 and 12050582 issue non-droppable, handleless tools named Presidents_Car_Ticket and First_Class_Ticket. No new purchase products or seat privileges were introduced.
- **Map streaming.** Studio version 6101 uses a 256-stud minimum, 2,048-stud target and opportunistic stream-out. The [straight-track test](../performance/raw/streaming-2048.json) found both rails through 2,048 studs in all 335 checks while moving at 150 studs/s. This single-player Studio run used a 5,400-stud round trip starting at X = -3960. Actual visibility depends on client memory, bandwidth and scene complexity. All nine travel buttons share one handler. Fast travel requests the destination, waits for solid ground and rechecks the player’s character, health and seat. When the ground is missing, the player stays in place and the button offers a retry. Freecam requests distant scenery with a cooldown, refreshes stationary focus at 10 Hz and restores only the GUIs it hid in the current session.
- **Track controls.** Disabled the old client switch scan and local rail collision overrides. The existing server switch scripts and separate three-position implementation remain in control. Four grade crossings track approaching assemblies using the existing approach detectors. A shared clearance timer holds the gates for ten seconds after the last detected assembly leaves the monitored section. Manual lowering latches and manual release respects automatic occupancy. Gate motors are unchanged. The roadside traffic signal now deduplicates seat detection and releases stale entries. Its sensor folder was empty when inspected.
- **Menus and storage.** The four active boards use one server handler for entitlement, range, request rate, model selection and track occupancy. All 101 stored models are in ServerStorage.RailroadStock. Stable StockId values disambiguate repeated names. The 86 connected entries point to 83 spawnable models. Eighteen additional templates remain unlisted. The original unused Spawnsys handler stays disabled. Paradise uses track 1 for empty flatcars, 2 for mixed freight and 3 for flatcars. Four PRR menu references now check the correct left track. Vintage at Paradise and the four legacy boards still lack model references.
- **Previews.** Each board uses the same client code. The server sends only the current preview to that player. Each preview contains at most 340 anchored parts with no scripts, effects or collisions. The server caches up to six previews, merges repeat clicks and spreads new builds over multiple frames.
- **Spawned trains.** The selected templates contain prepared axles and hinges. The server assembles rigid sections in short batches and releases them once the train is ready. Two #611 variants and PRR 7002 1902 received wheel clearance fixes. Fine trim uses projected-size visibility. The earlier trim pass used 57 solid-model unions. The later mesh pass replaced eligible rigid shapes while maintaining the wheel and control assemblies. Shared code handles cab inputs, whistles, bells, cylinders, lights, flags, wheel audio and steam. Three coach ticket doors reuse the server’s pass cache.
- **Cleanup.** Private and reserved servers keep trains for the session even when players leave. Manual deletion still works. On public servers, only factory-spawned trains qualify for automatic cleanup. The 15-minute clock starts on exit. Reboarding protects the train and the next exit resets the clock. The server checks seats, riders standing on stock, movement and external links before deleting anything. A never-boarded train starts its timer when the spawning player leaves the server. Static display stock is never registered.
- **Sound.** 205 sound references in selected trains and 12 in station and truck scenery have been silenced after confirmed failures. Each preserves OriginalSoundId, OriginalPlaying and SoundFailure attributes. [RestoreSound](../tools/studio/RestoreSound.luau) can restore a selected Sound after its permissions or asset have been repaired. The train conversion identified another 25 confirmed failures across the catalog, displays and stored models. The saved edit has 242 silenced Sound objects with their original IDs. Thirteen legacy switch scripts also keep their sound IDs with playback disabled.

## Night lighting

[NightLighting](../src/NightLighting.client.luau) blends the summer lighting into a dark sky based on the sun's elevation in MoveSun. Each player has their own sky. The original light, cloud color, contrast and atmosphere return at dawn. Selected building panes tagged `RailWindow` have a numeric `Room` attribute from 0 to 1 for color and timing. Use `WindowBack` on panes that face inward. Nearby windows with the same Room follow the same schedule. [Midnight yard](../previews/Night-Midnight.jpg) · [Evening windows](../previews/Night-Windows.jpg)

[VehicleLighting](../src/VehicleLighting.client.luau) handles the tagged locomotive and truck projectors, warm spill and lens glow. Rail Drive follows readiness and direction. No. 765 retains its independent headlight and Mars light switches. The Kenworth uses local sunset for AUTO and retains its driver overrides. Crossing warnings and signals keep their separate controls. The [Studio installer](../tools/studio/InstallNightLighting.luau) has already run on the saved templates. It also updates the truck's DynDS script. [No. 90 headlight](../previews/Night-Headlight.jpg)

Version 6095 keeps 102 indoor lights on throughout the day, including all three spawn room lights. Leave interior fixtures enabled and untagged by the night controller. For new exterior fixtures, tag the Light or ParticleEmitter with `RailNightLight` and its glowing bulb part with `RailNightBulb`. Bulbs switch between SmoothPlastic and Neon. For a visible light cone, tag its part with `RailNightBeam` and set the numeric `NightTransparency` attribute. The [one-time tagging script](../tools/studio/TagNightLighting.luau) targets the original map. The saved place already includes these tags.

[Parking](../src/Parking.server.luau) picks up to three of the 32 station cars to idle at once, day or night. [RoadCars](../src/RoadCars.client.luau) fits fixed lenses, low beams and a quiet engine loop to running cars and the three regenerating traffic sedans. Lamp offsets are measured in each mesh's local space. The engine sound fades with distance and changes pitch with road speed.

The [coach and car installer](../tools/studio/InstallCoachAndCarLights.luau) tags those cars and fits night lights to 78 coach bodies across the stored sets, individual cars and display. [RailroadEffects](../src/RailroadEffects.client.luau) warms the existing fittings at dusk and fades distant lights. Covered coaches use soft ceiling light and uncovered cars get a smaller downward pool. [Walnut Hollow at midnight](../previews/Night-Coach.jpg)

[Flashlight](../src/Flashlight.server.luau) issues a flashlight to Lead+ at railroad rank 250 or higher. Equip to turn on, aim with the pointer or camera, and click or tap to toggle. The server shares the switch and aim. [FlashlightPose](../src/FlashlightPose.client.luau) moves the arm on each viewer's screen. The operator can turn into a wide reach while standing still. [Flashlight pose](../previews/Night-Torch.jpg)

## No. 90 reverse running

Version 6095 also includes [two crosshead clearance constraints per No. 90 template](../tools/studio/Unit90Clearance.luau). Each pair prevents one moving crosshead from binding against its adjacent driving wheel. The wheel still collides with the rails. That repair left the cab controls and motor settings alone. The newer key bindings are described above.

For a [repeatable Studio check](../benchmarks/Reverse90.luau), open the engine shed door and sit in a freshly spawned SRC 90 Present Day. The test reverses through notch 4 and slows to 2 and 1. In the paired server runs the minimum reverse speed in notch 2 improved from a stop to 14.11 studs/s. Two seated Studio runs through notches 4 and 5 showed no sampled stalls. The other eight variants were checked for constraint placement only.

## Source locations

| Local source | Studio location |
|---|---|
| Sprint, RouteFlags, ChatTag, RailroadEffects, NightLighting, VehicleLighting, RoadCars, FlashlightPose, StockKeys | StarterPlayer.StarterPlayerScripts |
| Loading, Travel, FreecamScript | StarterGui → ScreenGui, Fast Travel Menu, Freecam |
| RankGUI, Badge | Workspace → Running Scripts and the two badge pads |
| RailroadTickets, RailroadSpawners, Parking, Flashlight | ServerScriptService |
| StockRig, StockFactory, StockControls, StockRetirement, StockPreview | ServerScriptService ModuleScripts |
| RemainSeated | 24 passenger control templates in ServerStorage.RailroadStock |
| Cab, Whistle | Seat GUIs in the spawnable models under ServerStorage.RailroadStock |
| SpawnerMenu | Each of the four Workspace.Spawners board templates under ClickDetector.Script.ScreenGui |
| CrossingOccupancy, MainController, FlasherCircuitControl, Lamps | Four grade crossings, their ControlBox and signal heads |
| SensorScript, BlinkScript | Workspace.Man Made Objects.Signal and its MasterScript |
| TruckLights, TruckReverse | Workspace.Roads.Amish Truck |
| TruckSeat, TruckParking | Workspace.Roads.Amish Truck → 2018 Kenworth W900 → Body → VehicleSeat → SeatPermission and ATSGiver |

## Checks and remaining risks

The earlier Studio checks covered rank display, the loading screen, foliage, travel to Engine House, repeated menu selections and a blocked spawn. A two-vehicle test confirmed that a crossing stays closed for following traffic and opens after clearance. The [fleet report](../performance/FLEET.md) describes the pre-mesh paired spawn, control, preview, travel, streaming and retirement tests.

Confirm multiplayer coupling, switches, occupied crossings, full-speed running with passengers, mobile behavior and live ownership flows in a controlled test before publishing. The real Adonis loader is enabled in the saved edit model. The performance playtests isolated it. Its external code and online services were outside the measurements. No real purchase or badge award was initiated.

## Verify the reports

Run with Python 3.11 or newer and Node.js from the repository root. All inputs are local. Run `python -B tools/mesh/verify_all.py --reports-only` to validate the saved reports, dashboard exports, links, train archives and test suite. The individual checks and rebuild commands follow.

```text
python -B tools/mesh/verify_install.py --check
python -B tools/mesh/geometry.py --check
python -B tools/mesh/mesh_repairs.py --check
python -B tools/mesh/history.py --check
python -B tools/mesh/roadworthy.py --check
python -B tools/mesh/spawn_repeats.py --check
python -B tools/mesh/arrivals.py --check
python -B tools/mesh/ride_results.py --check
python -B tools/mesh/additional.py --check
python -B tools/mesh/contact_rides.py --check
python -B tools/mesh/handling.py --check
python -B tools/mesh/passengers.py --check
python -B tools/mesh/passengers.py --phase passengers-final --check
python -B tools/mesh/passengers.py --phase passengers-auto --check
python -B tools/mesh/seat_events.py --check
python -B tools/mesh/traction.py --check
python -B tools/mesh/controls.py --check
python -B tools/mesh/keyboard.py --check
python -B tools/mesh/moving_keys.py --check
python -B tools/mesh/fleet_keys.py --check
python -B tools/mesh/grade.py --check
python -B tools/mesh/diesels.py --check
python -B tools/mesh/render_pairs.py --check
python -B tools/mesh/draw_costs.py --check
python -B tools/mesh/texture_cost.py --check
python -B tools/mesh/rechecks.py --check
python -B tools/mesh/standing.py --check
python -B tools/mesh/coast.py --check
python -B tools/mesh/verify_release.py
python -B tools/mesh-dashboard.py --check
node tools/mesh/test_dashboard.cjs
node tools/mesh/test_gallery.cjs
python -B tools/verify-captures.py
python -B tools/build-performance.py --check
python -B -m unittest discover -s tools -p "test_*.py"
python -B tools/mesh-dashboard.py
python -B tools/build-performance.py
python -B tools/compare-replay.py
```

The [raw data](../performance/raw/) includes development experiments, superseded captures and release comparisons. The report identifies the selected runs. The [benchmark scripts](../benchmarks/) target disposable Studio playtests and the named edit model. See the [Studio guide](../tools/studio/README.md) before rerunning any of them.
