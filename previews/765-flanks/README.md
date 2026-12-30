# Rail Drive No. 765 · Cab and tender

Saved in Strasburg Railroad Team Create version 6457. Unpublished.

Open index.html with the JPEG files in the same directory. Select an angle and drag the divider or focus it and use the arrow keys. The left image shows the template before this pass. The right image shows the changes with the uploaded assets loaded in Studio. Each 1296 × 764 pair uses the eye, target and vertical field of view recorded in cameras.json. The inspection origin is (75, 550, 0). Cabin views at 55 degrees use the same two lamps in both captures. The Fast Travel Menu in the lower corner is part of the Studio view.

## Changes

- **Roof curve** — The lower curve now starts directly above the rear wall on both sides. The roof crown and overall cab position stay in place.
- **Rear wall** — The two doorway posts carry the full thickness of the header down to the floor, enclosing the vertical pipes and ends of the wood lining.
- **From the apron** — The new inner faces close the corners behind the backless seats. The outer rolled edges, grabs and center passage stay in place.
- **Crew seating** — The new backless cushions are 1.65 studs deep, close to the front pair at 1.58. The gap between cushions is now about 1.25 studs.
- **Tender** — Continuous black paint replaces the alternating vertical bands. Subtle wear and rows of rivets run across the tank.
- **Lettering** — The surface behind the gold lettering now has the same paint and rivets as the rest of the side. There are no rectangular patches under the letters.
- **Opposite side** — The same continuous finish covers the other flank. Both sides keep the original lettering.
- **Compressor** — Each compressor support now uses a single casting from top to bottom, eliminating the contrasting lower section.
- **Bolt clearance** — Raised both fasteners by 0.216 studs so the shelf clears the lower edges of their heads.
- **Full profile** — Rail Drive No. 765 and tender. The revised roof and tank panels preserve the original overall dimensions.

The rear seat anchors now face diagonally forward and toward the aisle to clear the thicker wall and the front seats. The driver and fireman controls retain their original positions.

## Verification

- Reopened seven uploaded meshes and verified triangle counts. Read back both 1024 × 1024 tank maps and checked the installed mesh IDs and spawn bounds.
- The Studio clearance benchmark sampled 40,179 points including control positions and the interior surfaces of the rear wall. All four seats passed with standard R6 and R15 reference rigs. This is a static geometry test. Live sitting, accessories, custom scales and moving train behavior were not tested in this pass.
- All ten image pairs showed a dominant alignment offset of zero pixels. The slider also passed keyboard and narrow viewport checks.

## Project files

The mesh and material builders are tools/mesh/CabFlanks765.luau and tools/mesh/TankPaint765.luau. The guarded installer tools/studio/CabFlanks765.luau targets the previous bell revision of the Rail Drive template. The changes are already installed. The clearance check is benchmarks/engineer/CabClearance765.luau. Run `node tools/mesh/Pack765Service.cjs flanks` with Playwright and Chrome available to rebuild the standalone comparison.
