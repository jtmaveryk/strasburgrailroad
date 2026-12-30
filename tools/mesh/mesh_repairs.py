"""Keep a location register for unresolved mesh references without changing the Roblox models."""
import argparse
from collections import Counter
import csv
from io import StringIO
import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "performance" / "mesh"
RECORDS = {"stock-005": ("431446104", "Cagney #3", 5),
           "stock-059": ("7132769403", "RDG 1887", 2),
           "stock-066": ("7132769403", "SRC 4", 2)}


def require(value, message):
    if not value:
        raise ValueError(message)


def xyz(values):
    return ", ".join(f"{n:.4f}" for n in values)


def report(legacy, archive, edit=None):
    rows = archive["parts"]
    require(archive["archive"] and not archive["unmatched"], "Missing original comparison")
    require(Counter(p["key"] for p in rows) == {k: v[2] for k, v in RECORDS.items()}, "Part count")
    require(Counter((p["key"], p["id"], p["parent"], p["name"]) for p in rows) ==
            Counter((p["id"], item["id"], p["parent"], p["name"]) for item in legacy for p in item["parts"]),
            "Legacy parts differ from preload investigation")
    text = [
        "# Nine mesh references for repair", "",
        "The two older assets below failed to load on both original and converted trains in Studio. "
        "The asset metadata was readable. It does not establish why the mesh content failed. "
        "All nine MeshPart objects still use their original IDs. No substitute assets were uploaded for them.", "",
        "## Locate a part", "",
        "In ServerStorage → RailroadStock, use the StockId to identify the model. "
        "Select the matching MeshPart by name and compare its Position with the world X, Y, Z below. "
        "The units are studs. Identically named siblings have different positions. The CSV also gives "
        "offsets in the train pivot's coordinate system for moved copies.", "",
        "| No. | Train | StockId | Mesh ID | Object | Position in the template |",
        "|---:|---|---|---:|---|---|"]
    output = StringIO(newline="")
    table = csv.writer(output, lineterminator="\n")
    table.writerow(["No.", "Train", "StockId", "Mesh ID", "Original URI", "Current URI", "Explorer path",
                    "X", "Y", "Z", "Local X", "Local Y", "Local Z", "Size X", "Size Y", "Size Z", "CanCollide",
                    "Massless", "CanQuery", "CanTouch", "Status"])
    seen = set()
    for expected, p in enumerate(rows, 1):
        key = p["key"]
        asset, name, _ = RECORDS[key]
        require(p["number"] == expected and p["train"] == name and p["id"] == asset and
                p["source"] == p["original"] == "rbxassetid://" + asset, key + " ID or name changed")
        require(p["positionChange"] < .001 and p["sizeChange"] < .001 and p["angleChange"] < .002 and
                p["sameProperties"] and not p["collision"] and not p["massless"] and p["query"] and p["transparency"] == 0, key + " properties")
        require(p["path"].startswith("ServerStorage.RailroadStock." + name + ".") and
                p["path"].endswith(p["parent"] + "." + p["name"]), key + " location")
        require(all(len(p[x]) == 3 and all(math.isfinite(u) for u in p[x]) for x in ("size","offset","world")),
                key + " coordinates")
        position = xyz(p["world"])
        seen.add((key, position))
        table.writerow([expected, name, key, asset, p["original"], p["source"], p["path"], *p["world"],
                        *p["offset"], *p["size"], p["collision"], p["massless"], p["query"], p["touch"],
                        "Retained for repair"])
        text.append(f"| {expected} | {name} | {key} | {asset} | {p['parent']} → {p['name']} | {position} |")
    require(len(seen) == 9, "Ambiguous positions")
    if edit is not None:
        require(not edit["archive"] and len(edit["parts"]) == 9, "Check the release location survey")
        for a, b in zip(rows, edit["parts"]):
            require(all(a[k] == b[k] for k in ("key", "id", "path", "source", "name", "parent", "query",
                    "massless", "touch", "collision")) and math.dist(a["world"], b["world"]) < .001 and
                    math.dist(a["size"], b["size"]) < .001, "Release references no longer agree")
    text += ["", "Cagney #3 is an unlisted template. The two safety-valve pairs are on selectable engines. "
             "All nine are non-colliding, but they still have mass. Preserve their size and placement during any repair.",
             "", "## Repair procedure", "",
             "1. Check access to the existing assets with the original owner and The Last Spike. Retest each "
             "original ID in a private session. Keep a working original ID if the content becomes available.",
             "2. If an original is unavailable, obtain its source and permission before replacing it. "
             "Any future upload for this project belongs under The Last Spike, group 445190.",
             "3. Check Cagney fittings on the unlisted model and the two valves on each of RDG 1887 and SRC 4. "
             "Use a temporary copy for first-person, close exterior and normal running checks before replacing anything.",
             "", "The [read-only location survey](../../benchmarks/mesh/LocateRepairs.luau) can be run in Studio Edit "
             "without the old templates. The stored comparison includes both original and current URIs. "
             "The Cagney lookup used the unlisted archive and the other two used the selectable archive.", "",
             "[Repair CSV](mesh-repairs.csv) · [Original comparison](mesh-repairs.json) · "
             "[Saved edit](mesh-repairs-release.json) · [Preload records](legacy-meshes.json) · "
             "[Appearance and loading tests](RENDERING.md)", ""]
    return {"MESH-REPAIRS.md": "\n".join(text), "mesh-repairs.csv": output.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    def read(name):
        return json.loads((OUT / name).read_bytes())
    records = report(read("legacy-meshes.json"), read("mesh-repairs.json"),
                     read("mesh-repairs-release.json") if args.check else None)
    for name, contents in records.items():
        path = OUT / name
        if args.check:
            require(path.read_text(encoding="utf-8") == contents, name + " needs updating")
        else:
            path.write_bytes(contents.encode("utf-8"))
    print("Reconciled nine original mesh references on three trains.")
