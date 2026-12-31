# Working on Strasburg Railroad

## First checkout

Accept the private GitHub invitation. Install Git, Git LFS and Python 3.11 or newer. Each developer needs their own clone. Open that folder in Codex. Choose one of the following checkout options.

### Full checkout for assets and recovery

Clone with GitHub Desktop or Git, then run these commands from the repository root. The initial assets occupy about 869 MiB before local LFS caching.

```powershell
git lfs install --local
git lfs pull
python -B tools/check_checkout.py
```

### Code-only checkout

For scripts, documentation and most tests, start from the parent directory with these commands. The download setting applies to this clone only.

```powershell
git clone --no-checkout https://github.com/jtmaveryk/strasburgrailroad.git
Set-Location strasburgrailroad
git lfs install --local --skip-smudge
git checkout main
python -B tools/check_checkout.py --code-only
```

The small pointer files stand in for the assets. Before opening or editing an asset, fetch its folder, for example `git lfs pull --include="audio/**"`. Repeat after switching branches or pulling changes. To switch to automatic downloads, run `git lfs install --local --force` and `git lfs pull`.

For Studio work, open the group experience through Team Create. Confirm editing access and verify the place ID against the [Studio guide](docs/studio.md). The Git checkout alone cannot run the railroad.

## Working directly on main

Everyone works and commits directly on `main`. No feature branch or pull request is required. Developers push their own commits. Agents leave pushes to the developer.

- Before editing, check `git status` and confirm you are on `main`. Run `git pull --ff-only origin main` when safe. If Git reports conflicts or diverging history, preserve local work and compare both versions before proceeding.
- For Team Create edits, record affected paths and the starting save. Test installers on an isolated copy first. Recheck the live source immediately before editing and reconcile concurrent changes.
- For overlapping model, audio or art changes, preserve both revisions under separate names. Compare in the authoring tool before selecting the final version. Follow the [asset guide](docs/assets.md) for locations, permissions and recovery.
- Before committing, fetch updates, review the Changes panel and [run the relevant checks](#checks). Commit only the related source, assets and notes using the [commit message format and examples](AGENTS.md#git-commit-messages).
- Fetch again before pushing to `main`. If a teammate pushed first, integrate their changes locally, review the combined diff and rerun affected checks. Never force-push.
- Verify Studio changes in Play Solo and record the commit and Studio save together. Publish the experience only when explicitly requested and authorized.

## Checks

Run the everyday checks from either checkout. They check portable paths, local Markdown links, LFS metadata, the three original fleet manifests, the offline Rojo mapping and recorded behavior. Downloaded archives are checked against their hashes.

```powershell
python -B tools/check_checkout.py --code-only
python -B -m unittest discover -s tools
```

The [GitHub workflow](.github/workflows/checks.yml) also checks committed LFS pointers and compiles all Luau files on pull requests and changes to main. Compilation does not run the game. Record relevant Studio playtests separately.

Before handing off assets or changing mesh reports, use a full checkout and Node.js. Run the commands below. On GitHub, manually running **Project checks** also downloads all LFS objects and verifies their integrity. Routine runs avoid that bandwidth cost.

```powershell
python -B tools/check_checkout.py
python -B tools/mesh/verify_all.py --reports-only
```

### Historical source comparisons

`python -B tools/compare_studio_sources.py` compares local scripts to the saved mesh, pilot and engineer inventories. All three comparisons fail on the initial import because its 84 runtime files postdate those inventories. The strict `python -B tools/mesh/verify_all.py` also checks source coverage against save 6158. Use a matching revision for reproduction. Preserve the original measurements and capture new evidence for a new save.

The [separate fleet verifier](benchmarks/engineer/fleet/README.md) needs missing review files and measurements. A passing mesh report check does not certify the fleet or the live place.

Audio processing is optional. It requires numpy, scipy, imageio-ffmpeg and a source recording. See [asset notes](docs/assets.md).

## Opening the repository to the team

1. Review the initial import, asset permissions and LFS storage budget. The maintainer creates the first main commit and pushes it with Git LFS enabled.
2. Run **Project checks** manually on main and verify a separate full clone. Confirm the shared group can access the referenced Studio assets.
3. Allow developers to push directly to `main`. Block force pushes and deletion. Review **Repository and Luau** results after each push. Keep GitHub access and Studio editing access separate.
4. For each release, record the Git revision, Studio place, save and publication state together. To roll back, revert the Git change and review the corresponding Studio changes separately before restoring anything in the shared place.
