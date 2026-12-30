# Strasburg train conversion notes

The converted models are in the unpublished Studio place 5690559708, group 445190. These files document an edit-time conversion. The game runs with the installed MeshParts and normal Roblox physics. It needs no uploader, local scratch place, editable mesh objects or second train library.

Start with the [archive guide](../../archive/studio/6105/README.md) to retrieve the old trains. Use [models.csv](../../performance/mesh/models.csv) to find models by StockId or display ID. Use [assets.csv](../../performance/mesh/assets.csv) to look up mesh ownership, triangle counts, references and revisions. The [geometry report](../../performance/mesh/GEOMETRY.md) shows how many unions remain for each reason. See the [four-version history](../../performance/mesh/HISTORY.md) for the longer comparison.

## Editing or restoring a train

1. Work on an unpublished copy. When editing a catalog template, keep its root, StockId, pivot, Track, tags and external references. Several names repeat. Preserve any existing StockSpawnFrame, StockSpawnSize, StockPreviewFrame and StockPreviewSize that describe the original clearance and framing. Recalculate those attributes if the actual dimensions change.
2. Keep rotating and sliding pieces in their original dynamic assemblies. Follow the current support references on controls, trim and effects. StockRig reads each StockRigSupport ObjectValue, welds its parent to its Value while the handles are anchored, then releases the train. Never connect a wheel, valve link, working bell or a truck to the body with this marker.
3. The installed visual meshes are massless. Hidden contact shapes, independent wheels and rectangular DetailMass parts still serve a purpose. Changing a visual mesh alone cannot restore a missing contact or redistribute the weight. Check contact geometry, total mass and motion after any substantial shape edit.
4. Reuse the original group asset ID for repeated geometry. An asset may appear on several models. A new shape should have a new descriptive group-owned asset, so changing one model does not silently alter the others. For a full rollback, use the pre-mesh place version. An isolated RBXM import cannot reconstruct references from outside the saved tree.
5. FreightOffsets mirrors 22 reversed Attachment offsets on Mixed Freight, Mixed Freight at Paradise and Vintage Freight. The OriginalCouplerPosition Vector3 on each affected attachment stores the local position before repair. Its opposite end must still carry the original rope, connector and touch behavior. Compare the [offset ledger](../../performance/mesh/coupler-offsets.json) before editing a connector.
6. The legacy door and coupler switch scripts retain their original audio reference. Once permission to the sound has been repaired, check each script's SoundFailure and OriginalEnableSound attributes. Test the source's enableSound flag on a copy before restoring it. The [sound restoration helper](../studio/RestoreSound.luau) handles Sound objects. It does not edit script text.
7. The 24 invisible RBOX wheel contacts and eight on Cinder Catcher store their prior CFrame in OriginalAxleContact. They were translated 0.417 stud to center them on the guides. They keep the same size, orientation, friction and density. Work from [the list](../../performance/mesh/axle-alignment.json). The referenced CFrame is in the original template coordinates. If the whole model has moved since conversion, apply the same transform to the stored CFrame before restoring it.
8. The six templates with RideBalance use tested physical properties. Consult [the handling checks](../../performance/mesh/HANDLING.md), [passenger results](../../performance/mesh/PASSENGERS.md) and [full-train trials](../../performance/mesh/RIDES.md). The attribute marks a change already applied to template parts. Deleting the attribute alone would leave the tuning in place.

The [factory timing report](../../performance/mesh/ASSEMBLY.md) explains the staggered registration on three independent coach sets. Keep runtime changes to StockFactory and StockRig together. Their normal public spawn method and its return values are unchanged. The optional registration timestamp tells StockRig how much of the initial registration wait has elapsed. Train release still happens in one pass. If a car has a powered seat or an unanchored part, the factory skips grouping. [Seat event checks](../../performance/mesh/SEATS.md) cover all three cancellation paths and the scoped passenger listener.

## PC cab controls

[StockKeys](../../src/StockKeys.client.luau) runs once per player from StarterPlayerScripts. It listens for H and B when a living character occupies a driver seat. The server binds the instruments in [StockControls](../../src/StockControls.luau) when the factory registers the train. It sets StockKeyH and StockKeyB on the cab according to its available equipment. Existing throttle, reverser and brake packets retain their fields.

A true or false Down value on the H command operates the main whistle or the available horn. The on-screen button and the key keep independent hold states. Starting to type, switching window focus and opening the menu release the key. B toggles the same mechanism as the manual bell switch. When there is no switch, the controller uses the existing bell sounds on Drive. The server ignores commands from anyone outside the driver seat. Keyboard-started sounds stop on dismount. See [the coverage and key tests](../../performance/mesh/KEYBOARD.md).

## What the tools contain

These Luau files are command-bar fragments for Studio inspection and preparation. Some expect references, source geometry and verification records from the original Edit session. Those references do not survive a Studio restart. Avoid replaying a migration or uploading the same assets a second time.

- Backup, StaticTargets, FleetCatalog and the inventory checks identify and serialize original objects. The display list includes world displays and inactive stored templates.
- ReadCopies, ReadGeometry, Surface, Reduce and Plan read source surfaces, retain visual seams and partition geometry by motion, material, visibility and size. Parts with controls, effects, contact duties or unresolved surface data need individual review. Eligible geometry uses a ceiling of 15,800 triangles per uploaded section. This project ceiling is a working limit for this conversion.
- GroupUpload and the verification fragments explicitly check group 445190. A receipt alone is insufficient. Each installed ID was checked for ownership, name, approval, decoded geometry and placement. The original group uploads that were replaced are marked in the asset manifest. Only the active references count toward installed triangle totals.
- Install, RoundRepair, CoachWoodwork, OffCenter and the model-specific corrections contain the staging and placement checks. The hidden geometry preserves authored contacts. The decorative rivets on six static hoppers and one mixed freight car account for 393 fewer small contact surfaces per car. All 61 yard wheelsets share a mesh. They retain their positions and raycast visibility with touch events off.
- [RideBalance](../../benchmarks/mesh/RideBalance.luau) and AdditionalBalance operate on unparented test copies. RideInstall checks the actual parts, friction, total mass and cloned results before applying selected values. Use a fresh part-based control when comparing with a tuned model. Repeating an adjustment on already balanced stock can compound the mass transfer.
- RestoreSupports, RestoreSwitches, ConfirmedSounds and DieselRepair address specific failures observed in Studio. The tests record the pre-existing failures and their outcomes separately. CheckLegacyRig counts incomplete joints. CheckAssemblies approximates the rigid links from the recipe and attachment graph. The Play tests are needed to check actual release and runtime behavior.

## Verifying changes

Run the local tools from the project root with Python 3.10 or newer. They read captured data. They do not change Studio or call the Roblox asset service. For one command that checks all of the saved reports, gallery, CSV exports, dashboard interactions and automated tests, run `python -B tools/mesh/verify_all.py --reports-only` with Node.js also installed. See [historical source comparisons](../../CONTRIBUTING.md#historical-source-comparisons) before checking a specific Studio build.

```powershell
python -B tools/mesh/verify_install.py --check
python -B tools/mesh/geometry.py --check
python -B tools/mesh/mesh_repairs.py --check
python -B tools/mesh/history.py --check
python -B tools/mesh/roadworthy.py --check
python -B tools/mesh/spawn_repeats.py --check
python -B tools/mesh/ride_results.py --check
python -B tools/mesh/additional.py --check
python -B tools/mesh/contact_rides.py --check
python -B tools/mesh/handling.py --check
python -B tools/mesh/passengers.py --check
python -B tools/mesh/passengers.py --phase passengers-final --check
python -B tools/mesh/passengers.py --phase passengers-auto --check
python -B tools/mesh/seat_events.py --check
python -B tools/mesh/controls.py --check
python -B tools/mesh/keyboard.py --check
python -B tools/mesh/moving_keys.py --check
python -B tools/mesh/fleet_keys.py --check
python -B tools/mesh/grade.py --check
python -B tools/mesh/diesels.py --check
python -B tools/mesh/verify_release.py
python -B tools/mesh/traction.py --check
python -B tools/mesh/render_pairs.py --check
python -B tools/mesh/draw_costs.py --check
python -B tools/mesh/texture_cost.py --check
python -B tools/mesh/rechecks.py --check
python -B tools/mesh/standing.py --check
python -B tools/mesh/coast.py --check
python -B tools/mesh/arrivals.py --check
python -B tools/mesh-dashboard.py --check
python -B -m unittest discover -s tools -p 'test_*.py'
```

[ReleaseAudit](../../benchmarks/mesh/ReleaseAudit.luau) is a read-only Edit inventory independent of the temporary workshop. [VerifyRuntime](../../benchmarks/VerifyRuntime.luau) checks normalized source fingerprints. The old fleet measurements under performance/raw predate this migration. The new comparisons and raw data live in [performance/mesh](../../performance/mesh/) and [benchmarks/mesh](../../benchmarks/mesh/).

The [Play fixtures](../../benchmarks/mesh/README.md) operate on disposable Studio copies. Only run them with one test player, clear tracks and no unrelated spawned vehicles. The cab and panel fixtures put the test player in the cab. CabRead with step set to remove dismounts the player and destroys the test train. The long, empty train tests keep network ownership on the server. PassengerRide adds a local passenger and measures actual camera movement. Inspect cleanup flags, console output, sample speeds, passengers, braking, coupling and link counts before interpreting any motion improvement.
