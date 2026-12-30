# No. 765 casing and fittings

## Release

Roblox Studio confirmed that Strasburg Railroad: The Last Spike was saved and published as version 6476. The spawn button still references `ServerStorage.RailroadStock.765`. The [asset catalog](../../tools/studio/Casing765.assets.json) records all 16 meshes and four material maps uploaded to group 445190.

Studio reloaded the uploaded assets and checked the installed template. The road name remained intact in broadside and steep oblique views. All 15 control joints aligned. The three water hatches passed 150 pivot samples and checks for independent opening, water level, range and crew access. Existing servers were left running.

[Open the self-contained comparison](../NKP765-casing.html). Each pair shows the Rail Drive 765 template at place version 6473 and an edited Studio test copy. The cameras use the same eye, target and vertical field of view. The positional reference for cameras.json is the train origin at (-600, 0, -23.34495), translated to (75, 550, 0) for the isolated views.

## Model changes

- Removed the canister, pipe unions and block housings beside the stack. Trimmed the transverse fitting support and joined the two outlet pipes to the remaining lines.
- Removed the 18 components of the fireman’s running-board bin. The matching engineer’s bin keeps its 18 components.
- Recessed the firebox casting, removed the intersecting braces, and placed the fasteners along the slope on both sides. The blowdown pipe stays.
- Lightened the boiler hoops and sampled the clean area below the cab window for the jacket and tank sides. Matched roughness and metalness and retained the tank rivet relief. The deck and hatch finish stays together.
- Traced the existing gold artwork into opaque triangles, including the class marks, road name, cab numbers and rear lettering. The former transparent rectangles are gone.
- Retracted the front tender sill by 0.994 studs and moved the steps and fasteners with it. Removed four projecting stubs and seated the Delete control on the end beam.
- Moved the whistle lever, grip and pivot 0.465 studs back to the overhead shaft. Removed both overhead three-bolt boxes and blackened the exposed front window stops. Extended the awnings inward to close the eave gaps.
- Placed rear riders facing forward over the cushions. Adjusted the seat boxes, front backs and inner wall returns to leave legroom. Driver and fireman control seat anchors are unchanged.

## Checks

Studio Edit checked all 16 replacement meshes, stock bounds, button contact, bin counts and whistle pivot through 21 poses. CabClearance765 checked 52,440 samples across the four seats with nominal R6 and R15 poses. The rider view uses a posed R15 mannequin. Live passenger seating and multiplayer behavior remain untested.

Pack765Service.cjs casing checked all 15 pairs at 1296 × 764, with a modal displacement of zero pixels in each. The packer also checks the narrow layout and keyboard slider.

## Reproduction

Run tools/mesh/Casing765.luau and CasingPaint765.luau as Studio Edit chunks against the source template. Their return values are the items and paint fields of the temporary _G.Casing765 staging table. Keep the template in ServerStorage.RailroadStock. The upload chunk is for the owning group only and needs approval. Pass its resulting JSON to tools/studio/InstallCasing765.luau. The installer validates the assets and fits a clone before touching the template. Saving the place is separate from publishing.
