# Nickel Plate Road 765 · Hand firing

Rail Drive 765 only. Studio version 6409 was saved to Roblox without publishing.

Open index.html to compare four pairs of 1296 × 764 Studio views. The firedoor is posed open at the same setting in each pair. The adjoining MP4 shows the fireman working in Solo Play.

## Using the shovel

Sit in the fireman’s seat and select **Shovel coal**, or stand in the center of the apron near the tender and click the racked shovel when the fireman’s seat is free. Existing crew permissions apply. The automatic stoker can continue running. Use the usual ignition control to light a cold fire.

The avatar rises, walks to the tender, takes the shovel, dips into the pile, carries a load to the open firedoor, throws it in, and replaces the tool. The camera follows the action and returns afterward. The seat remains reserved for the fireman. The standing version returns the player to the starting point.

## Changes

- Extended the modeled fuel bed from 1.75 to 6.77 studs and added a splayed throat, grate bars, refractory walls and an arch. Lowered the concealed top of the ashpan that crossed the opening.
- Spread the clinker, embers and three flame layers over the larger chamber. A fresh charge briefly dampens the flame before the draft catches it. The fire continues to respond to fuel, heat and draft behind closed doors.
- Added individual coal pieces along the bunker, guide rails, slides, keepers, a spill plate, loose coal and a dished steel shovel with a wooden D-grip.
- Added timed dust, coal in flight, lit-fire sparks, a light pulse and short impact sounds. The sounds reuse existing stock audio with different pitches.
- Each stroke transfers up to 16 lb from the tender to the grate. This is a gameplay setting. The available coal and grate capacity limit the load. A cold grate can receive coal. Multiple requests cannot start overlapping strokes. Manual closure before release blocks the transfer.

## Checks

Studio mesh readback passed for 12 assets. The path test sampled 1,206 positions and cast 27 rays through the chamber. The existing furnace, perforated-door and Rail Drive movement checks passed. Camera clearance was checked at 20 positions.

Solo Play used an R15 avatar on a stationary 765. A cold stroke changed 44,000 lb to 43,984 lb with one charge recorded after duplicate input. Standing pickup, hot firing, early closure, interruption and restoration of the ordinary camera and controls were exercised. The final recording is 13.25 seconds with 398 encoded frames. Studio reported six capture drops.

The animation keeps the seated operator attached to the engine during the stroke. Avatar scaling and accessories can affect hand alignment. R6, multiple simultaneous clients and a firing cycle while moving on curves have not been verified in Play.
