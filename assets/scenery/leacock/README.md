# Leacock Shoe Store and Black Horse Road

[Assets.json](Assets.json) lists the ten permanent mesh assets in Studio, including their final world transforms and SurfaceAppearance maps. The place is 5690559708 and the asset group is 445190.

| Build | Blender source | Generator |
| --- | --- | --- |
| Store, residence, garden and fences | Leacock.blend | Build.py |
| Black Horse Corn | rows/Leacock Rows.blend | rows/Build.py |
| Grove West Straw | Grove Ridge Wheat.blend | GroveRidge.py |
| MeadowLink | Outer Meadow.blend | Meadow.py |

The Grove Ridge version supersedes Grove Straw.blend. The packed wheat meshes use a horizontal scale of 1/8. For these two parts use `size` from the manifest for their placed dimensions and `meshSize` for the imported mesh dimensions.

The [Rows folder](rows/README.md) records the later lengthwise wheat and corn pair and the smoothed Black Horse Corn. Its asset manifest covers all six current crop meshes in that revision.

## Studio edits

The Luau edits are a record of work in stages. Replaying them on top of the current scene could apply changes twice. [Place.luau](../../../tools/studio/scenery/leacock/Place.luau) and [Frontage.luau](../../../tools/studio/scenery/leacock/Frontage.luau) reflect the initial layout. The final site is 10 studs lower, the roadside sign faces the intersection, and the crossing stays at its original elevation. [FitRidge.luau](../../../tools/studio/scenery/leacock/FitRidge.luau) records the last wheat swap and [SeatCorn.luau](../../../tools/studio/scenery/leacock/SeatCorn.luau) the final soil adjustment.

## Verification

[ValidateCropFit.luau](../../../tools/studio/scenery/leacock/ValidateCropFit.luau) checks both canopy surfaces and follows the lower edges of the field meshes against terrain. [VerifyRoads.luau](../../../tools/studio/scenery/leacock/VerifyRoads.luau) checks the road surface and terrain. [VerifyMeadow.luau](../../../tools/studio/scenery/leacock/VerifyMeadow.luau) checks the adjacent panels. The crop check results are in [CropFit.json](CropFit.json).

[Street view](RidgeRoad.jpg) · [Store and residence](FinalStore.jpg) · [Yard](BackGarden.jpg) · [Wheat edge](WheatEdge.jpg) · [Field overview](FinalAerial.jpg) · [Meadow](MeadowEnd.jpg)
