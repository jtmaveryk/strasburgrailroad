# Passenger scripts and coach registration

The original character script watched every object leaving Workspace while the player was seated. Its callback compared each object with the seat weld. The revised script watches the seat weld, the humanoid’s current seat and jump requests. The six catalog entries contain 24 copies of this control, including one unlisted car.

## Removing a neighboring train

The same player sat in Cinder Catcher while a nine-car Hourly set was spawned nearby and then removed. Both the original and replacement scripts ran on test clones of the same converted lounge car. A temporary counter inside each script recorded callbacks before and after removing the other train. The counter is absent from the saved game.

| Script | Other train descendants on client | Checks during removal | Jump at rest |
|---|---:|---:|---|
| Original script | 5,368 | 5,369 | Exited |
| Candidate | 5,368 | 0 | Exited |
| Installed script | 5,368 | 0 | Exited |

## Moving seat and removal

A short impulse set the single coach moving on its straight. A jump was requested above 5 studs/s. The car was then removed while occupied. This isolates the seating behavior from locomotive traction and from the regular passenger comfort tests.

| Script | Speed at jump (studs/s) | Stayed aboard | Seat and camera reset after removal |
|---|---:|---|---|
| Original script | 5.20 | Yes | Yes |
| Candidate | 6.20 | Yes | Yes |
| Installed script | 6.11 | Yes | Yes |

## Coach registration

In the final scheduling experiment the same three anchored coach sets spawned six times per method. The first car stayed attached. The other coaches then arrived individually or up to two per Heartbeat. In both alternatives the elapsed registration time counted toward the existing wait. The frame counts include 1.65 seconds of observation following each spawn.

| Method | Mean spawn (ms) | Server intervals over 32 ms | Over 50 ms |
|---|---:|---:|---:|
| Together | 572.4 | 43 | 16 |
| One at a time | 559.2 | 34 | 19 |
| In pairs, installed | 554.8 | 25 | 14 |

The installed factory passed all six failure tests. On each set an occupied-track response prevented insertion. Removing the train after its first coach also cleared the model and the retirement registry entry. The schedule only applies to the Half Hourly, Hourly and Pennsylvania coach sets with their expected car counts and all parts anchored. The regular spawn path handles other models.

Listener calls are event counts for one passenger. They cannot establish a whole-server FPS gain.

[Raw checks](../../benchmarks/mesh/seat-events.json) · [All scheduling trials](ASSEMBLY.md) · [Passenger measurements](PASSENGERS.md) · [Fixtures](../../benchmarks/mesh/README.md)
