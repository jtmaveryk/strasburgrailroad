# Nine mesh references for repair

The two older assets below failed to load on both original and converted trains in Studio. The asset metadata was readable. It does not establish why the mesh content failed. All nine MeshPart objects still use their original IDs. No substitute assets were uploaded for them.

## Locate a part

In ServerStorage → RailroadStock, use the StockId to identify the model. Select the matching MeshPart by name and compare its Position with the world X, Y, Z below. The units are studs. Identically named siblings have different positions. The CSV also gives offsets in the train pivot's coordinate system for moved copies.

| No. | Train | StockId | Mesh ID | Object | Position in the template |
|---:|---|---|---:|---|---|
| 1 | Cagney #3 | stock-005 | 431446104 | Locomotive → MeshPart | -757.9402, 7.8112, -182.4293 |
| 2 | Cagney #3 | stock-005 | 431446104 | Locomotive → MeshPart | -757.7532, 8.0232, -182.4423 |
| 3 | Cagney #3 | stock-005 | 431446104 | Locomotive → MeshPart | -757.7532, 8.3287, -182.4423 |
| 4 | Cagney #3 | stock-005 | 431446104 | Locomotive → MeshPart | -757.7532, 9.2662, -182.4423 |
| 5 | Cagney #3 | stock-005 | 431446104 | Locomotive → MeshPart | -758.0150, 7.8112, -182.4240 |
| 6 | RDG 1887 | stock-059 | 7132769403 | SRC 4 Engine → D10 Safety Valves 536 | -637.4786, 6.1951, -18.8019 |
| 7 | RDG 1887 | stock-059 | 7132769403 | SRC 4 Engine → D10 Safety Valves 536 | -637.4780, 6.1945, -27.9454 |
| 8 | SRC 4 | stock-066 | 7132769403 | SRC 4 Engine → D10 Safety Valves 536 | -637.4786, 6.1955, -18.8017 |
| 9 | SRC 4 | stock-066 | 7132769403 | SRC 4 Engine → D10 Safety Valves 536 | -637.4780, 6.1949, -27.9452 |

Cagney #3 is an unlisted template. The two safety-valve pairs are on selectable engines. All nine are non-colliding, but they still have mass. Preserve their size and placement during any repair.

## Repair procedure

1. Check access to the existing assets with the original owner and The Last Spike. Retest each original ID in a private session. Keep a working original ID if the content becomes available.
2. If an original is unavailable, obtain its source and permission before replacing it. Any future upload for this project belongs under The Last Spike, group 445190.
3. Check Cagney fittings on the unlisted model and the two valves on each of RDG 1887 and SRC 4. Use a temporary copy for first-person, close exterior and normal running checks before replacing anything.

The [read-only location survey](../../benchmarks/mesh/LocateRepairs.luau) can be run in Studio Edit without the old templates. The stored comparison includes both original and current URIs. The Cagney lookup used the unlisted archive and the other two used the selectable archive.

[Repair CSV](mesh-repairs.csv) · [Original comparison](mesh-repairs.json) · [Saved edit](mesh-repairs-release.json) · [Preload records](legacy-meshes.json) · [Appearance and loading tests](RENDERING.md)
