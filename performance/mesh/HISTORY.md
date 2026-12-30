# Performance across the fleet and mesh work

This timeline uses the same two views and spawn order in four private Studio sessions. It starts at the earlier fleet rollback, after the first scenery work. Each version used streaming, quality level 21 and a 1296 × 764 viewport. The sessions were separate, with different caches and background activity. The last column is the direct difference between the first and last sessions.

The main rows use the first ten-train reading from each session. The final row of each camera section shows the next reading with that same fleet. See the [mesh comparison](REPORT.md) for the three-run medians that isolate the most recent pass.

## Yard

| Measurement | [Pre-fleet 6058](../raw/fleet-before.json) | [Fleet 6085](../raw/fleet-after.json) | [Pre-mesh 6105](before.json) | [Mesh 6158](after.json) | Overall |
|---|---:|---:|---:|---:|---:|
| FPS | 38.26 | 48.25 | 49.46 | 46.74 | +22.2% |
| Triangles | 8,464,974 | 6,768,120 | 7,354,367 | 4,184,879 | -50.6% |
| Draw calls | 5,103 | 4,918 | 4,983 | 4,514 | -11.5% |
| Frame p95, ms | 27.87 | 22.18 | 21.30 | 22.48 | -19.4% |
| Render CPU, ms | 23.40 | 18.04 | 17.84 | 18.67 | -20.2% |
| GPU, ms | 9.12 | 6.91 | 6.54 | 5.98 | -34.4% |
| Settled FPS | 38.84 | 46.11 | 49.81 | 46.61 | +20.0% |

## Engine house exterior

| Measurement | [Pre-fleet 6058](../raw/fleet-before.json) | [Fleet 6085](../raw/fleet-after.json) | [Pre-mesh 6105](before.json) | [Mesh 6158](after.json) | Overall |
|---|---:|---:|---:|---:|---:|
| FPS | 43.35 | 54.72 | 56.67 | 53.33 | +23.0% |
| Triangles | 2,633,498 | 2,448,959 | 3,040,427 | 1,864,190 | -29.2% |
| Draw calls | 2,158 | 2,184 | 2,329 | 2,008 | -7.0% |
| Frame p95, ms | 24.42 | 19.46 | 18.72 | 19.83 | -18.8% |
| Render CPU, ms | 20.48 | 15.80 | 15.24 | 15.92 | -22.3% |
| GPU, ms | 6.59 | 4.87 | 4.54 | 3.91 | -40.7% |
| Settled FPS | 44.10 | 53.40 | 55.76 | 53.62 | +21.6% |

## Server

| Measurement | [Pre-fleet 6058](../raw/fleet-before.json) | [Fleet 6085](../raw/fleet-after.json) | [Pre-mesh 6105](before.json) | [Mesh 6158](after.json) | Overall |
|---|---:|---:|---:|---:|---:|
| Physics, ms | 2.343 | 0.738 | 1.504 | 0.568 | -75.7% |
| Physics p95, ms | 2.787 | 0.838 | 1.619 | 0.691 | -75.2% |
| Heartbeat p95, ms | 1.794 | 1.734 | 1.689 | 1.730 | -3.6% |
| Instances | 363,120 | 352,378 | 352,710 | 270,145 | -25.6% |
| Contacts | 5,631 | 4,173 | 4,043 | 3,022 | -46.3% |
| Moving primitives | 970 | 25 | 570 | 28 | -97.1% |
| Settled physics, ms | 2.247 | 0.806 | 1.459 | 0.521 | -76.8% |

## Inside the ten trains

| Measurement | [Pre-fleet 6058](../raw/fleet-before.json) | [Fleet 6085](../raw/fleet-after.json) | [Pre-mesh 6105](before.json) | [Mesh 6158](after.json) | Overall |
|---|---:|---:|---:|---:|---:|
| Parts | 14,891 | 14,619 | 14,619 | 7,862 | -47.2% |
| Objects | 40,097 | 38,505 | 38,507 | 24,624 | -38.6% |
| Enabled scripts | 417 | 40 | 40 | 40 | -90.4% |
| Collidable parts | 3,960 | 3,474 | 3,474 | 3,081 | -22.2% |
| Welds | 15,223 | 14,389 | 14,389 | 7,635 | -49.8% |

ReplicatedStorage descendants at client setup went 168,525 → 64 → 64 → 64. Enabled script totals above cover the spawned models. Shared controllers run outside those models.

All four sessions used the same ten server spawns. Streaming can keep distant cars outside the view. The CSV includes both cameras, the full server readings and train totals at 0, 1, 5 and 10 spawns, plus the next ten-train reading and client setup. Process memory and contact activity are particularly sensitive to the test environment.

[Full timeline CSV](history.csv) · [Earlier fleet work](../FLEET.md) · [Map and streaming](../RESULTS.md) · [Latest dashboard](index.html)
