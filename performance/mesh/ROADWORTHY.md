# Selectable fleet · Studio roadworthiness

**83 of 83 selectable models** had paired test attempts in 7 batches. The catalog also contains 18 unlisted models outside this test.

- The initial comparison recorded **72 passing and 11 failing pairs**. The original model triggered a flag in 1 of 83 trials. This check flags all changes to the original assembly and coupler counts, including repairs.
- **0 pairs need review** after checking 2 models with contact repairs and 10 models with repaired body attachments against their specific expected changes.
- Cleanup succeeded for 166 of 166 test copies.
- 83 pairs returned full timing windows and 83 returned both inspections.
- Recorded settle windows were 2.25 seconds. Batch elapsed times totaled 443.18 seconds.

The [per-train CSV](roadworthy.csv) includes every pair and both issue records. Blank cells mean the measurement was unavailable. Deltas are current minus original.

## Findings

- stock-053 PRR 9331 retained two couplers. Touch was disabled on both original ends and enabled on both current ends.
- stock-065 SRC 33 retained two couplers. Touch was disabled on both original ends and enabled on both current ends.

Only stock-053 and stock-065 qualify for that exception. The test inspects CanTouch and attachment wiring. An actual coupling requires a contact test.

Verified 24 support welds after release. The largest offset from the authored frame was 0.00008 studs. The raw test records a difference whenever a free assembly becomes attached, including the removal of the six stationary parts from the two No. 611 variants.

| Model | Attached components | Assembly roots | Parts lost at startup |
| --- | --- | ---: | ---: |
| stock-003 Black Livery 89 | tender cover and control | 28 → 27 | 1 → 0 |
| stock-039 N&amp;W 475 Christmas Lights | four holiday light curves | 37 → 37 | 80 → 0 |
| stock-041 N&amp;W Class J #611 | two spark emitters and a horn placeholder | 35 → 32 | 0 → 0 |
| stock-042 N&amp;W Class J #611 Snow | two spark emitters and a horn placeholder | 35 → 32 | 0 → 0 |
| stock-059 RDG 1887 | paired side markings | 33 → 32 | 0 → 0 |
| stock-086 SRC Egg 89 | tender cover and control | 28 → 27 | 1 → 0 |
| stock-091 SilverStar | two flags and the bell control | 28 → 27 | 2 → 0 |
| stock-099 Yellow V1 89 | tender cover and control | 28 → 27 | 1 → 0 |
| stock-100 Yellow V2 89 | tender cover and control | 28 → 27 | 1 → 0 |
| stock-101 Yellow V3 89 | tender cover and control | 28 → 27 | 1 → 0 |

The earlier startup trace and both raw issue records stay in the project. SilverStar's original control can either fall through the map or remain loose. Only those two measured outcomes qualify as expected differences.

The recorded issue lists contain no additional findings.

## Server timing

Each column uses paired trials with both timing windows, including flagged models. The paired median uses each model's own difference. Lower times are faster.

| Reading | Original median | Current median | Paired median Δ | Lower / equal / higher |
| --- | ---: | ---: | ---: | ---: |
| Factory spawn | 462.50 ms | 160.13 ms | -126.39 ms | 72 / 0 / 11 |
| Peak Heartbeat gap | 35.89 ms | 31.05 ms | -2.94 ms | 50 / 0 / 33 |
| p95 Heartbeat gap | 18.30 ms | 18.10 ms | -0.04 ms | 50 / 4 / 29 |

- Largest increase for factory spawn was +72.21 ms on stock-057 Percy.
- Largest increase for peak heartbeat gap was +51.42 ms on stock-057 Percy.
- Largest increase for p95 heartbeat gap was +2.41 ms on stock-029 Hourly Coaches.
- Original runs had 106 of 13,182 Heartbeat intervals over 32 ms (0.80%).
- Current runs had 55 of 12,323 Heartbeat intervals over 32 ms (0.45%).

## Geometry, controls and physics

Totals use models with both inspections. The change column counts pairs with unequal values, including intentional changes. Counts refer to surviving parts after settling.

| Measure | Original | Current | Δ | Pairs changed |
| --- | ---: | ---: | ---: | ---: |
| Parts | 105,816 | 46,911 | -58,905 | 83 |
| Replacement meshes | 0 | 1,341 | +1,341 | 83 |
| Tagged mesh faces | 0 | 8,528,348 | +8,528,348 | 83 |
| DetailMass parts | 0 | 1,231 | +1,231 | 83 |
| Assembly roots | 2,323 | 2,310 | -13 | 9 |
| Seats | 928 | 928 | +0 | 0 |
| Powered hinges | 234 | 234 | +0 | 0 |
| Cab seats | 69 | 69 | +0 | 0 |
| Motor configurations | 68 | 68 | +0 | 0 |
| Tagged couplers | 267 | 267 | +0 | 0 |
| Couplers with touch disabled | 4 | 0 | -4 | 2 |
| Anchored parts | 6 | 0 | -6 | 2 |
| Incomplete hinges | 266 | 266 | +0 | 0 |
| Finite assembly mass (RMU) | 55,260,834.80 | 55,260,919.77 | +84.97 | 72 |

Current trials found no anchored parts.

Current trials found no couplers with touch disabled.

Across 83 positive original mass readings, the median paired change was +0.0000%. The largest absolute change was -0.0017% on stock-049.

## Scope

The server spawned each empty model on a clear berth. The original ran first on even stock IDs. One run per variant leaves results sensitive to loading, cache order and Studio scheduling. Factory time includes intentional setup waits. Heartbeat gaps cover spawning and settling.

The original roster recorded three anchored parts on each No. 611 variant and 266 incomplete hinges across selectable stock. The fixture checks counts against those baselines. Static checks cannot establish ride quality, player controls, braking or live multiplayer behavior.

Finite mass excludes infinite assemblies and can change with ride adjustments. Face counts cover replacement mesh metadata only. Client rendering, draw calls, frame rates and on-screen triangles require separate captures.
