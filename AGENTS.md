# Strasburg Railroad collaboration

## Shared development

- Every contributor can work on every part of the project, including scripts, rolling stock, Blender models, audio, scenery, UI, tests and Studio integration. No task assignments, area reservations or designated editors are required.
- Each developer uses a local clone and their own configured MCP connections. Never assume another session shares your chat, tools, credentials, selection or unsaved state. Use the relevant MCP for the task. Pure repository work needs no running editor.
- Work directly on `main`. Make requested commits locally on `main` and leave pushes to the user. Do not create branches or open pull requests unless explicitly requested.
- Check the repository root, branch, working tree and relevant recent changes before editing. Fetch `origin/main` and fast-forward local `main` when safe. Fetch again before committing and check for overlapping edits. Preserve unrelated work and local commits. If histories diverge, review both sides before reconciling. Never force-push shared history.
- Everyone shares the same Team Create place. Capture the target state before work and re-read it immediately before applying edits. Reconcile compatible changes. If edits conflict, preserve both versions and pause only the conflicting operation. Continue independent work.
- For overlapping binary edits, save separate versions and compare them in the authoring tool. Do not overwrite someone else's revision or assume Git can merge the files.

## Git commit messages

Use this format when proposing a commit or making one at the user's request. Review the diff first. In GitHub Desktop, put the subject in Summary and the body in Description. Leave pushing to the user.

- **Subject** — Write `type(scope): short imperative summary` in 72 characters or fewer. Start the summary with a lowercase verb such as `add`, `fix` or `restore`. Preserve proper names and omit the final period.
- **Type** — Use `feat` for new behavior, `fix` for defects, `perf` for performance, `refactor` for internal restructuring, `docs` for documentation, `test` for tests or `chore` for upkeep.
- **Scope** — Name the affected area or asset in lowercase, such as `rail-drive`, `765`, `audio`, `ui` or `repo`. Reuse an existing scope when it fits.
- **Body** — Leave a blank line after the subject. Explain the problem or goal, what changed and why it matters. Wrap prose at about 72 characters. Record checks actually run and their results, or explain why checks were skipped. For Studio edits, include the affected path and save or publish status when known.

### Example messages

```text
fix(rail-drive): restore original power ratings on reset

Reset used the last tuning value as the locomotive's default. Keep
the original rating so repeated tuning sessions can be undone.

Verified in Play Solo by tuning No. 765 twice and resetting after
each change. Both resets restored the original rating.
```

```text
docs(repo): document the Git LFS checkout steps

New contributors need the full models before running the checkout
check. List the LFS commands in the order they should run.

Reviewed the command order in CONTRIBUTING.md. Skipped runtime tests
because only the setup instructions changed.
```

## Roblox Studio MCP

- For Studio work, inspect available sessions, the selected place and Edit versus Play state. The shared target is place 5690559708 in group 445190. Verify the intended target, including any separate test copy. If ambiguous, avoid writes until identified.
- Review the live hierarchy, instance class, exact path, duplicate names, dependencies and current source or model before editing. Treat docs/studio.md as historical. Compare live code with the Git base and src/ changes. Keep the reviewed source and intended Studio changes consistent.
- Inspect tools/studio and tools/mesh installers for replacements, uploads and destructive changes. Test risky edits in an isolated copy. Preserve pivots, attachments, joints, tags, attributes, asset references and existing behavior unless the task calls for changes.
- Apply only the intended changes. Never bulk-sync the place. Rojo is deferred. Keep pilot.project.json offline and disconnected from Team Create.
- Review visible changes in the viewport. Check relevant behavior in Play Solo when practical, inspect Output for new errors and confirm persistent edits in Edit mode. Avoid interrupting another playtest. Publishing requires an explicit request and appropriate account permissions.

## Blender MCP

- For modeling or review, inspect the connection, current file, scene, active collection, selection, units and existing geometry before editing. Confirm the correct asset and preserve unsaved work. Never clear a shared scene as a setup step.
- Keep editable source separate from exports. Use a versioned working copy for risky changes. Preserve scale, orientation, origins, hierarchy, modifiers, materials, UVs and rigging as appropriate.
- Inspect the model from useful angles and close up. Check dimensions, normals, shading, mesh density, texture links and moving clearances. For trains, check wheel and rail alignment, rods, couplers and cab access where relevant.
- Before handing off an export, verify scale, axes, pivots, material assignments and part names. When the task includes Studio integration, inspect the imported result in Studio. Report which checks were actually performed.

## Review and handoff

- Review your own diff, including any binary changes, against the request. Check for regressions, accidental deletions, stale paths and sensitive data. For review requests, report concrete findings by severity with file or instance paths and reproduction steps.
- Follow CONTRIBUTING.md and .gitattributes. Keep original models, audio, previews and recovery data intact. Use Git LFS for designated assets. Never commit credentials or local settings. Never change archived measurements just to make a test pass.
- Run the [relevant checks](CONTRIBUTING.md#checks). After reorganizing files, run `python -B tools/check_checkout.py` on a full checkout or use `--code-only` when assets are intentionally absent. Distinguish historical source mismatches from regressions. If an MCP is unavailable, continue useful local work and state which editor checks remain unverified.
- Summarize changed files, affected Studio paths or Blender objects, test results, remaining manual steps and rollback notes as relevant. Record the Git revision and Studio save together when available. No mandatory second reviewer or assignment is required.
