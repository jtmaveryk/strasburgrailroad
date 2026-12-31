# Museum exhibits and scenery

Use a [full checkout](../CONTRIBUTING.md) to open these files. Save 6105 and the runtime sources have their own history. The records here describe static exhibits and scenery for place `5690559708`, group `445190`. The three files named `studio-6782.json` record selected properties observed in Edit mode. They cannot restore a complete place.

## Static exhibits

The [equipment folders](rolling-stock/) separate editable Blender files, exports, textures and placement data. The [museum capture](rolling-stock/studio-6782.json) records pivots, mesh IDs, surface maps and coupler transforms for nine Workspace exhibits. The three optimized PRR models use a separate list of mesh names, IDs, anchoring and sizes. The exported body and Studio assembly can have different part counts.

| Equipment | Source and Studio evidence |
| --- | --- |
| DD1, LV40, MP81 and PRR4800 | [DD1](rolling-stock/DD1/), [LV40](rolling-stock/LV40/), [MP81](rolling-stock/MP81/) and [PRR4800](rolling-stock/PRR4800/). Keep the coupler-ready and lightweight variants distinct. |
| MCRR701, P53, Reading1 and TowerView | [MCRR701](rolling-stock/MCRR701/MCRR701-assets.json), [P53](rolling-stock/P53/P53-assets.json), [Reading1](rolling-stock/Reading1/Reading1-assets.json) and [TowerView](rolling-stock/TowerView/TowerView-assets.json) list hosted dependencies. |
| Wreck train | [Manifest and mesh order](rolling-stock/WreckTrain/WreckTrain-assets.json) and [original fit procedure](../tools/studio/rolling-stock/FitWreckTrain.luau). Use only with an unfitted model in an isolated test place. |
| Pennsylvania Railroad | [1361](rolling-stock/PRR-1361/), [5711 and 5809](rolling-stock/PRR-5711-5809/) and [6755](rolling-stock/PRR-6755/) include the Roblox glTF inputs, Blender sources, FBX and GLB exports. [PRR tools](../tools/mesh/prr/) write to `build/prr/`. Several scripts are intermediate steps that require an existing scene. |

See the [coupler guide](rolling-stock/couplers.md) and [exhibit views](../previews/rolling-stock/). The nine exhibits have 26 anchored couplers at local Y 2.712 studs, including ten on the wreck train. Measure rail height and shank clearance again after a move. The [chassis export](rolling-stock/StrasburgChassis/exports/) has no confirmed live placement.

## Scenery locations

| Area | Files and revision notes |
| --- | --- |
| Cherry Crest | [Models](scenery/cherry-crest/blender/), [exports](scenery/cherry-crest/exports/), [textures](scenery/cherry-crest/textures/), [geometry](scenery/cherry-crest/geometry/), [hillside](scenery/cherry-crest/hillside/) and [40 Studio views](../previews/cherry-crest/west/index.html). The [wagon sign](scenery/cherry-crest/wagon-sign/red/RobloxAssets.md) shares the Barnyard design. The three sign builders use [corn.py](scenery/cherry-crest/corn.py). |
| Discovery Barn and Farm Experience Center | The [assembly record](scenery/cherry-crest/experience/AssetRecord.md) includes 62 placements. The [Edit capture](scenery/cherry-crest/experience/studio-6782.json) matches 56 by ID and position. Keep the six extra flower beds recoverable. Recheck with the designer before any restoration. |
| West Crossing and rail fields | [Studies](scenery/fields/studies/Readme.txt), [terrain fit](scenery/fields/WestCrossingAssets.json) and [134 observed parts](scenery/fields/studio-6782.json). Search by full path because South Corn1 occurs in several folders. |
| Farms and meadows | [Bridge Lane](scenery/bridge-lane/fields/README.md), [crossing dairy](scenery/crossing-dairy/), [Red Roof](scenery/red-roof/), [Leacock](scenery/leacock/README.md), [yard fields](scenery/yard-fields/) and [meadow contours](scenery/meadow-trim/). The Leacock rows supersede the corner layout. |

Field surveys use studs. Some generators compress the horizontal axes by eight. Follow the site's recorded placed size and transform. The field capture stores position followed by the nine rotation components in Roblox CFrame order. Each `.id` is an upload record. Some earlier IDs were replaced. In particular, the Farm Bend soft canopy uses the original geometry with revised normals. The switch straw revision reuses the original canopy payload. Keep the terrain measurements and the different captures separate.

## Rebuild a working copy

Some generators reset Blender, replace objects or write beside their inputs. Run them in a new background process against a disposable folder. The following example uses PowerShell from the repository root with Blender on PATH.

```powershell
$sandbox = Join-Path (Get-Location) ("build/scenery-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $sandbox | Out-Null
Copy-Item -LiteralPath assets/scenery -Destination $sandbox -Recurse
Push-Location (Join-Path $sandbox 'scenery/cherry-crest/experience')
try {
    blender -b --factory-startup --disable-autoexec "Farm Experience Center.blend" --python-exit-code 1 -P Assemble.py
} finally {
    Pop-Location
}
```

The assembly reads the revised lean-to from `bay-revision/`, the saved placement list and the corresponding asset catalog. The original kit contains the older lean-to. Running `Build.py` generates the revised geometry. Use `Assemble.py` with the saved inputs to reproduce the archived layout.

Run the Cherry Crest top-level generators from that site's directory in the copy. The field generators use the [closed-edge study](scenery/fields/studies/West%20Crossing%20-%20Closed%20Edges.blend) or a named Style D file. For the two rail repairs, open the Crossing Nine Final file with `RailEdgeFix.py -- 1` or South Rail with `RailEdgeFix.py -- 5`. Preserve spaces in these Blender filenames and the generator source fragments read by the repair and study scripts. Run `node Plan.js` inside the disposable meadow folder to redraw its plan.

Blender 5.3.1 opened the library. Some older builders target earlier Blender APIs. Generators that typeset signs use locally licensed fonts from `STRASBURG_FONTS` or the Windows Fonts directory. Saved Blender text looks for a sibling `fonts/` folder. Relink fonts locally if needed. Keep font binaries outside Git. Firepit materials use packed maps. The two PRR body files and the 1361 source may open as Blender libraries. Choose the named Pennsylvania scene before exporting.

Use these project sources within the private project. External reference photography, downloaded font files, tool caches, and unversioned place backups stay outside this checkout. Confirm rights and group access before any distribution or upload. Review the [Studio procedures](../tools/studio/scenery/README.md) before touching a place.
