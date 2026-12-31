# Scenery procedures

These are historical command-bar procedures, validation scripts and six captured ModuleScripts. They have no automatic entry point. Keep them outside the runtime and the offline pilot. Review the exact group, place, names, duplicates and current values for each target before use.

| Work | Dependencies and effects |
| --- | --- |
| [Crop modules](crops/) | Each filename matches a direct child of `ServerStorage` in Edit at version 6782. The source is preserved as observed. `RestoreCropMeshes` calls `TrackViewFields`, `WestCrossingBuilder` and `YardCropBuilder`. It can apply meshes and destroy temporary models. `BuildRailCrops` and `CrossingRowBuilder` are separate builders. |
| [Fields](fields/) and [yard](yard-fields/) | Read the matching [surveys and asset records](../../../assets/scenery/fields/). Upload procedures expect caller-provided geometry, counts or labels. A successful call can create permanent group assets. |
| [Cherry Crest](cherry-crest/) | The [site sources](../../../assets/scenery/cherry-crest/) include mesh payloads, sign art, terrain samples and revisions. Several procedures require injected data such as `DATA`. Inspect the original and revised models before applying a placement or grade change. |
| [Bridge Lane](bridge-lane/), [dairy](crossing-dairy/), [Red Roof](red-roof/), [Leacock](leacock/) and [meadow](meadow-trim/) | Each directory corresponds to a site under [scenery](../../../assets/scenery/). Sequential edits assume specific earlier geometry and elevations. |

Do not replay these scripts in sequence on a finished map. Test changes in a disposable copy with uploads disabled. Keep the original place guards intact. Check all calls that change terrain, replace meshes, move objects, clone instances or create assets. Record any new placement and save separately from the historical captures.
