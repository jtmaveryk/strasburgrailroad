# Rail Drive No. 765 · Cab, firebox and tender

Saved in Team Create version 6460. The template is in ServerStorage.RailroadStock.765. This revision is unpublished.

Open index.html beside the JPEG files. Select a view and drag the divider, or use the arrow keys with the divider focused. Before is on the left. The after views use the uploaded assets reloaded in Studio. Each 1296 × 764 pair uses the same camera position, target and vertical field of view in cameras.json. The inspection origin is (75, 550, 0). The Fast Travel Menu in the corner belongs to the Studio view. The 55-degree cab views use the same two lamps in each capture.

## Changes

- **Fireman seats** — Both cushions are longer. The backless seat and its plinth now reach the rear wall.
- **Engineer seats** — Both pairs use the same proportions. The control and seat positions are unchanged.
- **Fireman floor** — Removed the projecting block, two bolt heads and two short floating rods. The original pedals and linkage stay in place.
- **Engineer floor** — Removed the corresponding pieces across the aisle.
- **Rolled corner** — Recessed the square post inside the curve. The side and rear panels meet at the same depth.
- **Rear wall** — The cab side, rolled corners, rear panels and arch now share one painted steel finish.
- **Below the roof** — The lining now sits inside the metal. A folded edge closes the seam beneath the eaves.
- **Roof profile** — The curve still starts at the rear cab wall.
- **Left firebox** — Cut the jacket and boiler bands back under the running board, exposing the riveted graphite firebox.
- **Right firebox** — Extended the sheet up to the underside of the board and closed the transition to the forward boiler.
- **Tender deck** — Continuous paint coordinates replace the stretched horizontal bands. The seams and rivet strips remain.
- **Water hatches** — The three hatch lids have an even paint finish. The handles, pivots and hinge plates retain their positions.
- **Full train** — The full Rail Drive locomotive and tender at the original camera position.

The front cushions are about 1.90 studs deep and the rear cushions are 2.00 studs deep. The gap between rows is about 0.95 studs. The rear edge meets the interior wall at the same longitudinal position on both sides. All four existing seating anchors and the controls remain in place.

## Checks

- Reloaded 11 uploaded meshes, checked triangle counts, verified the installed mesh IDs and dimensions, and checked that the three hatch positions and stock spawn bounds were preserved.
- The Studio clearance benchmark checked all four seats against R6 and R15 reference bodies with 38,618 surface samples and control positions. This was a static test. Live train operation, custom avatar sizes and accessories were not tested.
- All 13 camera pairs measured a dominant alignment offset of zero pixels. The standalone comparison also passed the narrow viewport and keyboard checks.

## Project files

The geometry builder is tools/mesh/CabPanels765.luau. The installer tools/studio/CabPanels765.luau expects the preceding cab and tender revision and is already applied. The seat test is benchmarks/engineer/CabClearance765.luau. Use `node tools/mesh/Pack765Service.cjs cabpanels` with Playwright and Chrome available to rebuild the standalone page.
