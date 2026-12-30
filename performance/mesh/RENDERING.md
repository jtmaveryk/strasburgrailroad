# Isolated train rendering

Each original and conversion was viewed at the same angle and distance in Studio Play. The client used a copy anchored high above the map with scripts, joints, sounds and particle effects removed. The camera framed the whole original and stayed fixed for that pair. The order alternated by stock ID.

The viewport was 1296 × 764, quality Level21, vertical field of view 48°, clock 14.333 hours. Each view warmed for 0.85 seconds after preloading, then recorded at least 1.85 seconds. Each geometry reading subtracts the immediately preceding empty view. Frame timing covers the whole client. Instancing, shadows, distance, object motion and streaming change the cost in the actual yard.

Totals add individual views. They are comparisons across the roster and cannot predict a single scene with the entire catalog. Changes in each row use those sums. The FPS and time columns use the median across views.

| Group | Pairs | Triangles | Change | Draw calls | Change | FPS | Frame P95, ms | GPU, ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| All | 101 | 64,628,913 → 33,515,074 | -48.1% | 26,414 → 18,220 | -31.0% | 60.00 → 60.00 | 17.55 → 17.54 | 0.271 → 0.237 |
| Locomotives | 69 | 30,014,357 → 16,142,831 | -46.2% | 19,726 → 12,674 | -35.7% | 60.00 → 60.00 | 17.56 → 17.54 | 0.283 → 0.256 |
| Car sets | 14 | 4,623,200 → 2,302,254 | -50.2% | 3,987 → 3,596 | -9.8% | 60.00 → 59.99 | 17.55 → 17.54 | 0.203 → 0.194 |
| Unlisted | 18 | 29,991,356 → 15,069,989 | -49.8% | 2,701 → 1,950 | -27.8% | 60.00 → 59.99 | 17.52 → 17.51 | 0.346 → 0.268 |

## Triangles

101 decreased, 0 were equal and 0 increased.


## Draw calls

100 decreased, 0 were equal and 1 increased.

| Model | Before | After | Increase |
|---|---:|---:|---:|
| stock-019 · FlatCar Freight Set | 110 | 111 | +1 (+0.9%) |

## Preloading

These counts show how many models reported a failed fetch for a resource at least once. A preload callback alone cannot establish the cause. The verification rejects any failed fetch matching a replacement mesh in that train. Raw loadSec timings in the CSV include cached content, previously loaded assets and failed callbacks. They are unsuitable for estimating a new player's download time.

The original and converted callback lists matched, including duplicate counts, on 101 of 101 models. The original run had at least one miss on 20 models. No failed resource matched a new mesh ID.

| Resource | Original models | Converted models | Source in templates |
|---|---:|---:|---|
| Empty identifier | 2 | 2 | Unspecified |
| rbxasset://fonts/arialbd.ttf | 4 | 4 | Local font |
| rbxassetid://24295218 | 8 | 8 | Decal.Texture · 039, 040, 074, 075, 078, 079, 081, 084 |
| rbxassetid://2521816697 | 1 | 1 | Decal.Texture · 019 |
| rbxassetid://2521843860 | 1 | 1 | Texture.Texture · 019 |
| rbxassetid://283361523 | 1 | 1 | Decal.Texture · 093 |
| rbxassetid://416350030 | 1 | 1 | Decal.Texture · 029 |
| rbxassetid://431446104 | 1 | 1 | MeshPart.MeshId · 005 |
| rbxassetid://5764369133 | 1 | 1 | Decal.Texture · 026 |
| rbxassetid://7132769403 | 2 | 2 | MeshPart.MeshId · 059, 066 |
| rbxassetid://rbxassetid://8607056688 | 2 | 2 | Decal.Texture · 059, 066 |

After the full pass, a second check verified that image 8607056688 loaded under its proper name. RDG 1887 and SRC 4 had a repeated rbxassetid prefix. The installed decals now keep the previous value in OriginalTrainTexture. A second paired render of both trains cleared the two decal failures and returned the same triangle and draw counts. The original table retains the first pass.

[Decal repair check](../../benchmarks/mesh/decal-check.json) · [Source object paths](../../benchmarks/mesh/preload-paths.json) · [Reference lookup](../../benchmarks/mesh/TracePreloads.luau)

[All models](render-pairs.csv) · [Dashboard](index.html) · [Raw measurements](../../benchmarks/mesh/render-pairs.json) · [Camera fixture](../../benchmarks/mesh/RenderPairs.luau)
