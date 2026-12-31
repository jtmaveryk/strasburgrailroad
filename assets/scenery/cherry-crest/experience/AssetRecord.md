# Cherry Crest and the south rail fields

The original capture recorded changes in the Studio edit session for place 5690559708. That session did not publish the game. All 32 new mesh assets belong to group 445190. No new texture uploads were needed. The capture records 28 assets in use across the two fields and the Farm Experience Center.

> Edit-mode comparison at version 6782 found 56 of the 62 recorded placements by mesh and position. Only three of the nine flower beds were present under this model. Preserve the six other placements in the Blender assembly until the site design is confirmed.

## Farm Experience Center

`Workspace.Scenery.Cherry Crest | Farm Experience Center` measured 215.03 × 48.09 × 342.74 studs at the final placement capture. Its layout uses the existing Farm Tour Wagon Ride sign as the anchor. The building scale, path spacing and positions were estimated from the supplied photographs, the aerial view and the available ground in Studio. The [Discovery Barn](https://cherrycrestfarm.com/attractions/discovery-barn/) and [Farm Animal Center](https://cherrycrestfarm.com/attractions/farm-animal-center/) pages provided additional references.

[Site overview](Farmyard.jpg) · [Repaired barn bay](BayDetail.jpg) · [Visitor-side bin](Recycling.jpg) · [Footbridge and pens](RailCheck.jpg)

The overview was captured before the final lean-to and bin repairs. The detail views show those repairs. The bin beside the pony pasture faces the path on a small concrete footing. All five stations cleared the split rails in the final overlap check. The last fence check found the rail endpoints within the post widths. The smallest measured post embedment was 0.179 studs.

[Discovery Barn and Farmyard.blend](Discovery%20Barn%20and%20Farmyard.blend) contains the 62 custom mesh placements from the final capture. The location of each mesh uses the Wagon Ride entrance as a local reference. The original Studio fence assets, three floodlights and their six light tags, terrain, plantings, bins, extra parts and in-game sign text stay in Studio. [CurrentAssets.json](CurrentAssets.json) and [PlacedFinal.json](PlacedFinal.json) record the mesh metadata and placements.

The table lists nominal Blender mesh dimensions in Roblox X, Y, Z order. Some copies are scaled in Studio.

| Mesh | Roblox ID | Triangles | Size in studs | Placed |
|---|---:|---:|---|---:|
| DiscoveryTimber | 102950713042469 | 7704 | 44.70 × 28.70 × 86.84 | 1 |
| TwinCupolas | 91507949078659 | 4772 | 47.41 × 37.81 × 87.72 | 1 |
| CoopAndLeanTo | 86696318401779 | 3360 | 11.44 × 13.13 × 48.14 | 1 |
| Hatchery | 91777945898971 | 4560 | 42.45 × 13.90 × 76.80 | 1 |
| AnimalLodge | 98623396762220 | 1624 | 15.63 × 14.45 × 15.60 | 3 |
| StockShed | 92524179489975 | 1640 | 14.44 × 14.78 × 17.86 | 4 |
| CornCrib | 139250196136941 | 1412 | 14.19 × 13.86 × 17.90 | 1 |
| GoatTrestle | 90306436884208 | 2088 | 37.88 × 15.33 × 53.00 | 1 |
| WalkWire | 135270416776100 | 4260 | 37.97 × 18.47 × 53.15 | 1 |
| PioneerWheels | 82482400530059 | 4552 | 10.74 × 6.51 × 25.12 | 2 |
| WagonCanvas | 129520651303192 | 2448 | 9.28 × 5.72 × 19.52 | 2 |
| FixinCover | 131684513874067 | 288 | 9.18 × 7.29 × 16.90 | 1 |
| PicnicGingham | 88288852100147 | 924 | 7.15 × 4.43 × 12.15 | 20 |
| SailclothPeaks | 128545516379609 | 6392 | 60.69 × 16.81 × 70.69 | 1 |
| MarqueeRig | 133188390374285 | 2360 | 68.19 × 28.52 × 78.17 | 1 |
| TimberBleachers | 83178557256121 | 2016 | 47.16 × 6.50 × 26.65 | 1 |
| ShadeSail | 107737350855463 | 1136 | 52.53 × 19.80 × 36.13 | 1 |
| FlowerBed | 102985994222613 | 2210 | 5.86 × 2.21 × 4.30 | 9 |
| WashStation | 98154033575618 | 864 | 15.74 × 7.07 × 2.98 | 1 |
| FeedWheel | 111968082584676 | 500 | 6.40 × 9.61 × 1.14 | 1 |
| ExperienceLetters | 97856375261984 | 8856 | 12.24 × 3.24 × 0.12 | 4 |
| LaneCrest | 101589988622400 | 764 | 19.76 × 17.29 × 2.00 | 1 |
| CrestLetters | 78268851028272 | 14832 | 15.31 × 8.33 × 0.47 | 2 |
| StoneBorder | 128987405735167 | 1596 | 35.76 × 2.69 × 13.92 | 1 |

### Unused uploads

The 30 animal figures were removed from the complex. The previous lean-to mesh was replaced with a revised asset. These four permanent assets remain in group storage.

| Mesh | Roblox ID | Triangles | Size in studs |
|---|---:|---:|---|
| CoopAndLeanTo | 71645016224788 | 3156 | 13.73 × 13.12 × 48.14 |
| PygmyGoat | 84516772954342 | 1768 | 5.36 × 5.09 × 2.09 |
| Hen | 99953680443550 | 784 | 2.69 × 2.36 × 1.27 |
| Piglet | 102824527327365 | 936 | 5.08 × 3.20 × 1.95 |

## South Corn1 and South Corn5

The two models are in `Workspace.Rail Mud Crops`. The repairs filled the trackside recesses and preserved the original corners outside the repaired stretches. Each revised segment was sampled over Mud in Studio. The Blender terrain checks covered 6,899 points on South Corn1 and 3,796 on South Corn5. Both meshes on each field retain their existing SurfaceAppearance objects, precise rendering, double-sided faces and collision settings. The track, ballast, terrain and neighboring crops were unchanged.

[South Corn1 preview](../../fields/studies/SouthCorn.jpg) · [Blender file](../../fields/studies/SouthCornOne.blend)

[South Corn5 preview](../../fields/studies/MotelCorn.jpg) · [Blender file](../../fields/studies/MotelCorn.blend)

| Field | Part | Current Roblox ID | Previous ID | Triangles | Size in studs |
|---|---|---:|---:|---:|---|
| South Corn1 | Canopy | 99735250978139 | 120905040338021 | 1902 | 769.49 × 28.45 × 659.25 |
| South Corn1 | Stalks | 121899367281591 | 80603385105585 | 6266 | 774.28 × 31.97 × 663.52 |
| South Corn5 | Canopy | 103186140278532 | 110820490282315 | 1082 | 544.00 × 16.02 × 647.00 |
| South Corn5 | Stalks | 83375956550832 | 74987712859954 | 7578 | 550.44 × 20.31 × 653.51 |

Checks were performed in Studio Edit mode. No live server test or publication was performed.
