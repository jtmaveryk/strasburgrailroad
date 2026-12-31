# Assets and recovery

| Location | What it preserves | How to use it |
| --- | --- | --- |
| [Originals](../archive/studio/6105/README.md) | Three model exports and companion JSON manifests from save 6105 | Verify the hashes, then follow the archive guide in an isolated place. |
| [Mesh workshop](../tools/mesh/) | Seven Studio staging places, recovery geometry, builders and upload helpers | Use the [conversion notes](../tools/mesh/README.md) to identify inputs. These are partial working files. |
| [Museum exhibits and scenery](../assets/README.md) | Editable Blender files, exports, surveys, textures, placement records and generators | Work in a disposable copy. Compare historical placements with the separate Edit capture for version 6782. |
| [Catalog](../performance/mesh/models.csv) | Model IDs and conversion history | Pair with the [asset table](../performance/mesh/assets.csv) for hosted dependencies. |
| [Audio](../audio/) | Produced clips, scripts and voice packages | For No. 90, run `python tools/no90_audio.py "path/to/recording.m4a"` from the root. The original field recording lives outside this checkout. |
| [Previews](../previews/) | Before/after views, videos, design files and distribution ZIPs | Open an index locally. Keep linked image sets together. |
| [Benchmarks](../benchmarks/) and [performance](../performance/) | Saved observations and generated reports | Keep historical captures associated with their measured saves. |

## Recovery boundaries

The original fleet predates later locomotive and cab changes. No complete current place backup is established by these files. Keep Studio version history and verify hosted mesh, texture and audio access before any restoration. A successful checkout check only confirms local files.

For future original art, use `assets/locomotives/NKP-765/` or another equipment-specific directory, with `blender/`, `textures/` and `exports/` created as needed. Record the source, permissions, units and Studio destination alongside the art. Keep local trial exports under ignored `build/`. Coordinate edits to binary files before starting.

Check LFS coverage with `git check-attr filter -- path/to/file`. Expect `filter: lfs` for binary assets. Use `git lfs ls-files` to review tracked objects. Store curated snapshots only. Repeated revisions of large binaries consume additional storage.
