# What still costs draw calls

I tested the four models with the most draw calls and the three with the most triangles among the 83 selectable models in the [isolated views](RENDERING.md). Each train uses its own original camera framing. The two lists overlap. These measurements show which categories cost the most in that framing.

For each test, I hid just one category on a fresh client copy of the converted train. I captured the complete train first and last, with the same background subtracted from all the trials. A positive difference means the complete train used more draw calls or triangles than the copy with that category hidden. All parts remained present on the saved trains.

| Train | Full draw calls | Largest difference | Calls removed | Share |
|---|---:|---|---:|---:|
| Hourly Coaches | 1,042 | Decals and textures | 875 | 84.0% |
| Half Hourly Coaches | 774 | Decals and textures | 650 | 84.0% |
| Pennsylvania Coach Set | 478 | Decals and textures | 394 | 82.4% |
| N&amp;W Class J #611 Snow | 297 | Decals and textures | 110 | 37.0% |
| N&amp;W Class J #611 | 295 | Decals and textures | 110 | 37.3% |
| Santa Fe Coaches | 299 | Decals and textures | 220 | 73.6% |

Do not add the differences. Hiding a part may also hide an image on it and change the occlusion of nearby details. Glass includes retained translucent parts. The new mesh group takes priority over material for converted sections. Seats precede both. Decals, textures and Surface GUIs use separate tests. Only categories found on each copy are listed. Removing all images or glass from a train would change its appearance.

The full views reported the same failed fetches as their original and converted controls. These were 416350030 on Hourly, 5764369133 on Half Hourly and an older Arial font on both No. 611 variants. The other two controls reported no failures. See [the paired views](RENDERING.md).

## Hourly Coaches

The two complete views measured 1,042 and 1,043 calls, 395,877 and 395,877 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 1,395 | +875 | +59,994 |
| New mesh sections | 47 | +27 | +41,041 |
| Glass and translucent parts | 60 | +7 | +6,604 |
| Seats | 102 | -1 | +0 |
| Other older mesh objects | 229 | -51 | +25,604 |
| Other visible unions | 285 | -102 | +242,630 |
| Other parts | 269 | -202 | +20,002 |

## Half Hourly Coaches

The two complete views measured 774 and 775 calls, 323,099 and 323,099 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 1,014 | +650 | +57,632 |
| New mesh sections | 38 | +19 | +35,209 |
| Glass and translucent parts | 31 | +8 | +2,056 |
| Seats | 46 | +1 | +0 |
| Other older mesh objects | 112 | -55 | +19,802 |
| Other parts | 166 | -58 | +6,924 |
| Other visible unions | 226 | -151 | +201,476 |

## Pennsylvania Coach Set

The two complete views measured 478 and 478 calls, 260,109 and 260,109 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 898 | +394 | +21,802 |
| New mesh sections | 31 | +20 | +45,808 |
| Glass and translucent parts | 17 | +4 | +204 |
| Other older mesh objects | 249 | -45 | +25,201 |
| Other visible unions | 140 | -71 | +153,002 |
| Other parts | 375 | -291 | +14,368 |

## N&amp;W Class J #611 Snow

The two complete views measured 297 and 297 calls, 404,378 and 404,378 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 1,375 | +110 | +31,990 |
| Other visible unions | 112 | +40 | +176,248 |
| New mesh sections | 51 | +31 | +78,888 |
| Glass and translucent parts | 18 | +6 | +27,026 |
| Other older mesh objects | 635 | +3 | +58,923 |
| Seats | 3 | +2 | +36 |
| Surface GUIs | 9 | +0 | +0 |
| Other parts | 311 | -1,161 | +24,602 |

## N&amp;W Class J #611

The two complete views measured 295 and 295 calls, 378,915 and 378,915 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 1,375 | +110 | +31,990 |
| Other visible unions | 112 | +40 | +176,248 |
| New mesh sections | 51 | +31 | +78,889 |
| Glass and translucent parts | 7 | +4 | +1,562 |
| Seats | 3 | +2 | +36 |
| Other older mesh objects | 635 | +1 | +58,923 |
| Surface GUIs | 9 | +0 | +0 |
| Other parts | 311 | -1,155 | +24,602 |

## Santa Fe Coaches

The two complete views measured 299 and 299 calls, 226,332 and 226,332 triangles.

| Hidden | Items | Fewer draw calls | Fewer triangles |
|---|---:|---:|---:|
| Decals and textures | 418 | +220 | +19,034 |
| New mesh sections | 23 | +18 | +41,129 |
| Glass and translucent parts | 17 | +3 | +204 |
| Other visible unions | 95 | -8 | +129,314 |
| Other older mesh objects | 258 | -30 | +23,999 |
| Other parts | 312 | -53 | +12,652 |

[Values in CSV](draw-costs.csv) · [Raw captures](../../benchmarks/mesh/draw-costs.json) · [Client test](../../benchmarks/mesh/DrawCosts.luau) · [Return to report](REPORT.md)
