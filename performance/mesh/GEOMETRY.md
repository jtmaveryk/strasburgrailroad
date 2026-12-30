# Where the parts and unions went

Every catalog template uses fewer parts and fewer unions. No new unions were created. The visible sections use mesh assets. Wheels, guides, controls, seats, joints, ballast and contact surfaces can still be independent objects.

| Converted models | Count | Parts | Unions | New mesh placements |
|---|---:|---:|---:|---:|
| Catalog | 101 | 113,403 → 51,375 | 30,215 → 14,006 | 1,650 |
| World | 54 | 7,648 → 3,856 | 2,463 → 1,195 | 177 |
| Storage | 22 | 4,683 → 3,774 | 1,493 → 937 | 101 |

World and storage rows here include only the 76 changed models. The 12 world displays that already used meshes, three stored reference originals and 61 separately converted yard axles are outside this table. The catalog lives in ServerStorage and has its own row.

## Unions still in use

The inspection assigns each retained union to the first matching row, in the order shown. The last group includes parts with no suitable batch in this pass. It is a possible starting point for further work. Replacing individual parts one for one can increase draw calls or add instances.

| Reason | Catalog | World | Storage | Total |
|---|---:|---:|---:|---:|
| At least 99% transparent | 4,953 | 589 | 234 | 5,776 |
| Moving, structural or protected by a rig reference | 1,023 | 61 | 304 | 1,388 |
| Contains child objects | 2,582 | 83 | 97 | 2,762 |
| Translucent, glass, neon or custom material | 661 | 120 | 86 | 867 |
| Named component outside the trim list | 1,692 | 100 | 78 | 1,870 |
| No usable source surface in the conversion cache | 569 | 14 | 52 | 635 |
| Remaining small pieces with readable surfaces | 2,526 | 228 | 86 | 2,840 |
| Total | 14,006 | 1,195 | 937 | 16,138 |

Among these, 7,439 unions still have collision enabled, including 6,327 in the catalog. This count overlaps the categories. Transparency alone does not imply a part can be removed. The [contact survey](CONTACTS.md) checks the rolling gear separately.

## Models where the part count did not fall

On six ancillary models the original shapes remain hidden and the new visuals add between one and eleven parts. One further model replaces a single part with a mesh. Use the IDs to find each location in the [display inventory](static-inventory.json).

| ID | Location | Parts | Originals hidden | New meshes |
|---|---|---:|---:|---:|
| detached-cab | World | 40 → 41 | 15 | 1 |
| museum-porta | Storage | 21 → 22 | 1 | 1 |
| museum-speeders | Storage | 127 → 127 | 0 | 1 |
| museum-srr-90 | Storage | 454 → 465 | 123 | 11 |
| template-3 | Storage | 253 → 260 | 49 | 7 |
| yard-locomotive | World | 636 → 640 | 102 | 4 |
| yard-tender | World | 99 → 100 | 37 | 1 |

[Breakdown by model](geometry.csv) · [Raw inspection](remaining-unions.json) · [Classification code](../../tools/mesh/Remaining.luau) · [Rendering tests](RENDERING.md) · [Return to report](REPORT.md)
