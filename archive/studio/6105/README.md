# Original Strasburg train models

These Roblox binary models preserve the original stock from unpublished place version **6105**, before train meshing and ride adjustments. The wheelsets were captured separately from the unchanged scrap yard before their conversion. They include the earlier fleet and map work. Each archive was serialized in Studio and deserialized again to check its root, entry count and descendant count. Each companion JSON file identifies the entries and records the byte count and SHA-256 digest. The copies live outside the place so running servers do not need a second fleet.

| Archive | Root | Contents |
|---|---|---|
| [RailroadStock.rbxm](RailroadStock.rbxm) | `RailroadStock` | 101 models identified by their original `StockId`, 164,532 descendants |
| [Display-and-stored.rbxm](Display-and-stored.rbxm) | `StaticStock6105` | 91 named wrapper folders, 19,175 descendants including wrappers |
| [YardScrapAxles.rbxm](YardScrapAxles.rbxm) | `YardScrapAxles6105` | 61 anchored wheelsets, each with its original pivot and tags |

The display archive includes existing mesh displays, inactive templates and other preserved train variants. The wheelset file preserves each loose axle in the scrap yard with its world transform. Sixty have brush tags and one is untagged. To restore the set, use the 61 original children in place of the 61 axle mesh instances under `Workspace.Man Made Objects.Yard scrap`. Other scenery is in the place version.

## Restoring one train

1. Save a development copy of the current place and work there in Edit. Insert the local RBXM into an empty staging folder under ServerStorage. Keep it away from live spawners and from Workspace while checking references.
2. Match a catalog entry by `StockId` using [the catalog manifest](RailroadStock.json). Several stock names repeat. For displays, use [the display manifest](Display-and-stored.json), the wrapper folder name and its `OriginalParent` attribute. The child of the wrapper is the original model.
3. Retain a copy of the current model. Either preserve the existing root and restore its contents, attributes, tags and pivot, or replace the whole root and reconnect references to the old instance. Check PrimaryPart, ObjectValues, joint endpoints, spawner references and external script links. The archives contain only instances within the serialized roots. For a display use the exact original parent and pivot.
4. Check there is one template per `StockId` in the active catalog, remove the staging copies from the test place, and test spawning, seating, coupling, forward and reverse travel and braking. For a display also check nearby scenery and collisions.

For a complete rollback with cross-model references intact, open version 6105 of place 5690559708 from version history in a separate development copy. That restores the entire place as it was at this point. Later unrelated edits would need to be carried forward separately.

## Verifying the local files

For a code-only checkout, download these models first with `git lfs pull --include="archive/studio/6105/**"`. Run this in PowerShell from the project root.

```powershell
Get-ChildItem -LiteralPath archive/studio/6105 -Filter '*.json' | ForEach-Object {
    $manifest = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json
    $file = Get-Item -LiteralPath (Join-Path $_.DirectoryName $manifest.file)
    $digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    if ($digest -ne $manifest.sha256 -or $file.Length -ne $manifest.bytes) {
        throw "Archive mismatch in $($file.Name)"
    }
    Write-Output "Verified $($file.Name) with $($manifest.entries.Count) entries"
}
```
