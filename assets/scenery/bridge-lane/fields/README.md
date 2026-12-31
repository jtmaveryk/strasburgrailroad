# Bridge Lane Fields

[Studio overview](NewTop.jpg) · [Rail-side split](RailRows.jpg) · [Pond](WheatByPond.jpg) · [Row detail](SplitClose.jpg)

In Workspace, West Crossing Fields contains Bridge Lane Fields. Lagoon Wheat follows the pond-side lot. The other lot has Lane Corn along the farm road and Rail Wheat along the railroad. The divide runs parallel to the farm road. There is a narrow soil margin between the two. The plots use the matching SurfaceAppearance instances from Leacock Corner.

The field source is [Bridge Lane Fields.blend](Bridge%20Lane%20Fields.blend). Build.py uses [West Crossing - Closed Edges.blend](../../fields/studies/West%20Crossing%20-%20Closed%20Edges.blend) and the terrain heights in Survey.b64. [Survey.luau](../../../../tools/studio/scenery/bridge-lane/fields/Survey.luau) shows the individual slice format. Crop outlines are in local farm coordinates in studs. Export coordinates use one-eighth scale in the horizontal axes to retain vertical precision. Assets.json records both encoded and placed dimensions and asset IDs.

[Fit.luau](../../../../tools/studio/scenery/bridge-lane/fields/Fit.luau) records the one-time placement in Studio. [Verify.luau](../../../../tools/studio/scenery/bridge-lane/fields/Verify.luau) checks the six mesh assets and materials. [ValidateCropFit.luau](../../../../tools/studio/scenery/bridge-lane/fields/ValidateCropFit.luau) compares the placed field outlines with the terrain and produced Checks.json. No terrain edits are required by the crop scripts.
