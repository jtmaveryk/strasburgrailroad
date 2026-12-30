# No. 90 · Engineer V2
Strasburg Railroad · Unpublished Studio version 6191

## First trip

1. Light the fire with **J**. At 20 psi open the blower with **K**. At 70 psi start the air compressor with **P**. Wait for the brakes to charge. The fireman and steam cutoff start in automatic mode.
2. Select forward with **E** or reverse with **Q**. Step through neutral with the throttle shut and the engine stopped. Use **B** for the bell.
3. Tap **R** until the train brake is off, or move the brake slider to zero. Watch the pipe return to 90 psi and the cylinder fall to zero. If the engine brake is set, open **T** and release it too.
4. Open the regulator gradually with **W**. **S** reduces steam. Another step at zero starts applying the train brake. On a cold or long-standing engine the cylinder drains clear automatically during the first few revolutions. **V** gives a brief extra drain.
5. **H** sounds the whistle. **G** starts a 16-second long, long, short, long crossing call. Start it on approach. Press **G** again to cancel, or take over with **H**. The game does not detect crossing occupancy for this call.
6. Close the regulator early and coast. Apply the train brake with **F**. Use **R** to release in steps. **Z** makes an emergency application. Once stopped press **R** and allow the line to recharge. Opening the regulator no longer releases the train brake.
7. Use **C** for the cab camera while seated. **U** folds the panels. The remote and seat share one set of controls. While walking with the remote, use the throttle slider so W and S remain available for movement.

## Running gear

**T** swaps the gauges for the running gear panel. **Pipe** is pressure at the engine, **Rear** is the simulated tail pressure and **Cylinder** is locomotive brake-cylinder pressure. The main air gauge on the normal panel shows the compressor reservoir. A service application lowers line pressure and raises cylinder pressure. A longer train responds more slowly. Rapid releases and reapplications can use air faster than the modeled car reservoirs recover.

The **engine brake** acts on the locomotive portion of the load. Use the train brake to slow the whole consist. With the engine brake applied, steam admission is held closed. Close the regulator before releasing it to avoid a sudden pull. Losing cars at speed triggers an emergency application on No. 90. Detached cars have no separate pneumatic simulation.

**Steam cutoff** is the percentage of the piston stroke during which steam enters the cylinder. Longer admission helps starting. Shorten it as speed builds to save steam. Dragging the control switches to manual operation. Tap the mode button to return to automatic. Fireman mode remains independent. Sand with **X** and reduce power if the wheels slip.

## Studio observations

| Light engine trial | Result |
| --- | ---: |
| Cold start to ready | 21.8 s |
| Full service from 15 mph | 168 studs in 10.25 s |
| Emergency from 15 mph | 119 studs in 7.46 s |
| Engine brake at 50% with train brake released | 33 psi cylinder, 90 psi pipe |
| Full service | 65 psi cylinder, 64 psi pipe |

Each stopping trial used one run on the test straight to 0.2 mph. The game represents car brakes with an aggregate reservoir and braking force through the powered axles. Distances vary with load, grade and adhesion. The coupler check covered incoming and outgoing links on 166 ports across 30 templates using anchored test copies. It did not drive every consist.

## Research and assumptions

- [Steam locomotive glossary](https://www.railway-technical.org/st-glos.shtml) describes the relationship between cutoff, starting and expansion. The game uses 15–75% travel, with automatic operation normally staying at 20% or more.
- [Santa Fe steam operating book](https://old.atsfrr.org/Members/Rules/SteamOp.pdf#page=48) describes starting with cylinder cocks open. The time and distance of automatic draining are game settings.
- [FRA brake report](https://railroads.dot.gov/sites/fra.dot.gov/files/fra_net/1602/ecp_report081106.pdf#page=21) and [TSB background on automatic and independent brakes](https://www.tsb.gc.ca/eng/medias-media/fiches-facts/R19C0015/r19c0015-20220331-3.html) inform the brake model. The 90 psi line, 26 psi full-service reduction, cylinder pressures and recharge timing are simulation choices. No. 90's current brake calibration was not verified.
- [FRA crossing whistle pattern](https://railroads.dot.gov/railroad-safety/divisions/crossing-safety-and-trespass-prevention/train-horn-rulequiet-zones) informs the optional call. The lengths of the individual blasts are game timings.
- The reference figures for No. 90 differ. [American-Rails](https://www.american-rails.com/90.html) lists 190 psi and [Train Fanatics](https://trainfanatics.com/christmas-season-strasburg-railroad/) lists 200 psi. The game retains its 200 psi ceiling and 50 mph light-engine cap. Neither is a verified present-day operating limit for Strasburg. Boiler warmup is intentionally compressed.
