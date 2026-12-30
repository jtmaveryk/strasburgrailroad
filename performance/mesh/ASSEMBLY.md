# Assembly timing trials

These experiments ran on temporary factory copies in Studio Play. The early, staged, release and fresh batches built the same ten large converted models two or three times per method. The registration experiments focused on the seven-car, nine-car and Pennsylvania coach sets. They ran four or six times per method, with the order varied throughout. Each run added 1.65 seconds of observation after the factory returned. A Heartbeat interval over 32 ms is a server slowdown. It is separate from the client frame rate.

Each group has its own original waiting schedule as a control. The excess column is the sum, across all runs, of milliseconds above 25 for each interval exceeding 25 ms. Peak columns summarize the longest interval in each individual spawn. A dash means the first experiment did not record that counter. Checks counts exact matches against the original assembly totals. In the fresh batch, the two No. 611 variants each have three previously anchored pieces attached to their intended body, reducing both anchor and assembly counts by three. The release validator checks those repairs separately.

| Batch | Method | Checks | Mean spawn, ms | Over 32 ms | Over 50 ms | Excess, ms | Median peak, ms | Worst peak, ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| early | default | 20/20 | 517.7 | 36 | — | — | 49.95 | 95.50 |
| early | paced | 20/20 | 253.9 | 47 | — | — | 49.02 | 73.45 |
| staged | default | 20/20 | 529.0 | 34 | 10 | 877 | 49.42 | 79.42 |
| staged | staged | 20/20 | 180.2 | 46 | 16 | 1256 | 54.47 | 95.60 |
| staged | spread | 20/20 | 484.9 | 39 | 13 | 925 | 49.21 | 76.49 |
| release | default | 20/20 | 567.3 | 50 | 14 | 1165 | 54.45 | 95.23 |
| release | release | 20/20 | 475.4 | 45 | 16 | 1207 | 50.69 | 100.50 |
| release | fixed | 20/20 | 476.2 | 49 | 18 | 1309 | 53.27 | 147.96 |
| fresh | release | 24/30 | 406.2 | 64 | 17 | 1484 | 46.14 | 86.46 |
| fresh | default | 24/30 | 517.4 | 47 | 16 | 1184 | 44.94 | 79.96 |
| registration | default | 12/12 | 569.2 | 29 | 12 | 757 | 57.73 | 77.11 |
| registration | batch | 12/12 | 642.1 | 13 | 7 | 442 | 48.51 | 86.88 |
| registration | bypair | 12/12 | 595.4 | 17 | 10 | 477 | 51.20 | 68.84 |
| overlap | car | 18/18 | 559.2 | 34 | 19 | 1048 | 58.24 | 85.40 |
| overlap | pair | 18/18 | 554.8 | 25 | 14 | 817 | 53.93 | 84.16 |
| overlap | default | 18/18 | 572.4 | 43 | 16 | 1060 | 54.10 | 99.94 |

## Scheduling options

- **default** uses the existing registration delay and release delay.
- **paced** finishes a wait early after two or three consecutive Heartbeats at 45 Hz or faster.
- **staged** creates welds on a private copy before registering that copy in the world.
- **spread** uses smaller welding batches and requires more consecutive fast frames than paced.
- **release** preserves registration timing. After welding, four consecutive Heartbeats at 40 Hz or faster can end the final delay early.
- **fixed** preserves registration timing and uses 100 ms for the final large-model delay.
- **batch** and **bypair** insert coaches individually or in pairs, with the original registration and release waits.
- **car** and **pair** use the same grouping but count the time spent inserting coaches toward the existing registration wait. The final release delay is unchanged.

The **pair** schedule is installed for Half Hourly, Hourly and Pennsylvania coaches. It leaves the first car attached and registers up to two more per Heartbeat. All cars stay anchored until the normal weld and release pass. There were 25 intervals over 32 ms across 18 spawns compared with 43 for the control. The corresponding averages were 555 and 572 ms. Intervals over 50 ms fell from 16 to 14. Every registration test passed the independent model checks. An additional cancellation guard checks that the first car is still attached after each wait. Other stock retains the original scheduling. The shorter final delay in the release experiment incurred more long intervals on a fresh session, so it was declined.

The early, staged and release tests used a single Play session. Its templates predated the final support markers. The fresh and registration tests used the repaired templates, including the new supports. Each method was measured against its own control. The [83-pair fleet test](ROADWORTHY.md) covers the installed assembly code independently. These Studio results depend on the selected models, machine and other work on the server.

To inspect the trial, run the [fixture builder](../../tools/mesh/assembly_trial.py) with a method name. It prints a Luau command using the current diagnostic checks and the archived implementations. Run it only in a fresh private Studio Play server with clear tracks. The [raw file](../../benchmarks/mesh/assembly-trials.json) retains every result, including early slow frames for the later trials.
