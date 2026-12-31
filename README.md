# Strasburg Railroad · The Last Spike

Private development project for the Strasburg Rail Road Roblox experience. The repository contains the source, fleet archives, tools and recorded tests. The active place lives in Team Create.

## Repository guide

**[First checkout and collaboration](CONTRIBUTING.md)** · **[Studio paths](docs/studio.md)** · **[Asset recovery](docs/assets.md)** · **[Fleet guide](RAIL-FLEET.md)**

| Work area | Start here |
| --- | --- |
| Driving and rolling stock | [Runtime code](src/) · [Cab scripts](src/stock/) · [Valve tooling](tools/valves/) |
| 765 | [Cab, pilot and tender](previews/765-detail/README.md) · [Geometry](tools/mesh/Graphite765.luau) · [Studio installer](tools/studio/Graphite765.luau) |
| Models and materials | [Conversion guide](tools/mesh/README.md) · [Mesh catalog](performance/mesh/assets.csv) · [Original models](archive/studio/6105/README.md) |
| Museum and scenery | [Exhibits, farms and field sources](assets/README.md) · [Cherry Crest gallery](previews/cherry-crest/west/index.html) · [Studio tools](tools/studio/scenery/README.md) |
| Sound | [No. 90](audio/90/) · [Narration](audio/Strasburg%20Narration/) |
| Verification | [Engineer tests](benchmarks/engineer/README.md) · [Mesh checks](benchmarks/mesh/README.md) · [Performance](performance/RESULTS.md) |
| Releases | [Announcement](COMMUNITY-ANNOUNCEMENT.md) · [Update log](COMMUNITY-UPDATE-LOG.md) · [Preview packages](previews/) |

Use Git LFS on every checkout. Open local HTML reports after downloading the assets. Studio installers can change models or upload assets. Review their targets before running them.

## Working together

Start with the [checkout options and checks](CONTRIBUTING.md). A code-only clone can run the everyday checks without downloading the models, recordings and previews. Use a full checkout for asset work and recovery.

Work and commit directly on `main`. Fetch updates before editing and again before pushing. Everyone shares one Team Create place. Capture affected Studio paths before editing, recheck them immediately before applying changes and record the tested save with the commit. The [Rojo pilot](docs/studio.md) stays offline.

## Development notes

[Browse the Studio save history, engineering notes and report commands](docs/development-notes.md). These records describe specific builds. Check the live place before applying an installer or relying on a recorded path.
