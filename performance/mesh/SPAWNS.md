# Spawn times in both orders

Every selectable model went through the factory twice per library. The second pass swapped which library spawned first for each model. The first pass preceded the PC key addition. The second pass also checked the new keyboard bindings. Both libraries shared the same controller within each pass. The 11 trains that took longer after conversion in the first pass and the Hourly set, which had the largest P95 increase, received four more paired trials. Those extra trials are excluded from the two fleet rows.

| Pass | Pairs | Median spawn in ms | Median peak frame in ms | Intervals over 32 ms | Faster spawns |
|---|---:|---:|---:|---:|---:|
| First | 83 | 462.50 → 160.13 | 35.89 → 31.05 | 106 → 55 | 72 |
| Reversed | 83 | 480.60 → 125.95 | 46.85 → 32.01 | 138 → 68 | 77 |

Originals lost 87 and 90 parts during settling. The difference came from stock-091, which lost two parts in one run and five in the other. The converted trains retained all their parts in both passes.

## Trains selected for extra trials

Times below are in milliseconds. Each side uses six runs with each library going first three times. The final column counts pairs where the installed train took longer to spawn. Absolute gaps of a few milliseconds can reflect where a spawn landed within the frame. These rows are selected because of their first results, so they cannot estimate the proportion of regressions for the full catalog.

| Model | First spawn | Median spawn | Median peak frame | Median P95 frame | Slower |
|---|---:|---:|---:|---:|---:|
| stock-004 BoxCar Freight Set | 23.33 → 31.25 | 28.55 → 29.18 | 18.37 → 18.49 | 18.02 → 18.01 | 3/6 |
| stock-017 Dummy Thomas | 29.18 → 29.84 | 29.62 → 30.11 | 19.05 → 18.65 | 18.02 → 18.01 | 4/6 |
| stock-018 Empty FlatCar Freight Set Paradise | 29.56 → 31.09 | 30.49 → 30.59 | 18.90 → 19.12 | 18.02 → 18.03 | 3/6 |
| stock-020 FlatCar Freight Set Paradise | 28.96 → 29.81 | 29.27 → 29.79 | 19.01 → 18.66 | 18.02 → 17.99 | 4/6 |
| stock-029 Hourly Coaches | 783.11 → 657.21 | 928.12 → 655.50 | 60.91 → 63.54 | 21.61 → 19.99 | 0/6 |
| stock-031 Lady | 29.94 → 32.65 | 27.65 → 29.80 | 28.73 → 22.50 | 18.02 → 18.01 | 4/6 |
| stock-033 Mixed Freight Set Paradise | 420.06 → 430.36 | 406.79 → 413.63 | 24.59 → 23.73 | 18.04 → 18.04 | 6/6 |
| stock-040 N&amp;W 475 Snow | 428.58 → 434.29 | 458.56 → 427.77 | 34.96 → 29.75 | 20.46 → 18.49 | 2/6 |
| stock-057 Percy | 30.02 → 102.23 | 28.34 → 31.41 | 24.05 → 20.49 | 18.03 → 18.02 | 6/6 |
| stock-066 SRC 4 | 72.90 → 82.66 | 74.50 → 73.47 | 38.02 → 34.83 | 19.05 → 18.87 | 4/6 |
| stock-068 SRC 475 (1996-1998/2000-2004) | 449.05 → 463.58 | 474.02 → 434.34 | 37.26 → 38.62 | 18.97 → 18.74 | 1/6 |
| stock-090 Santa Fe Coaches | 505.33 → 507.73 | 605.53 → 505.08 | 51.90 → 43.91 | 18.45 → 18.19 | 1/6 |

All timing windows include the same 2.25-second settling period following the measured factory call. The large-object registration delays are included in spawn time. All model comparisons use the installed factory and their corresponding templates.

[Every trial](spawn-repeats.csv) · [First pass](ROADWORTHY.md) · [Additional raw runs](../../benchmarks/mesh/spawn-repeats.json)
