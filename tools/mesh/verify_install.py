"""Reconcile the original stock, Studio instance counts and approved asset IDs."""
import argparse
import csv
import hashlib
import io
import json
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    return path.read_text(encoding="utf-8-sig").strip()


def parse(name):
    return json.loads(read(OUT / name))


def check_archives():
    archived = {}
    for stem, n in [("RailroadStock", 101), ("Display-and-stored", 91), ("YardScrapAxles", 61)]:
        path = ROOT / "archive/studio/6105" / f"{stem}.json"
        manifest = json.loads(read(path))
        require(manifest["file"] == f"{stem}.rbxm", "Unexpected archive")
        model = path.with_name(manifest["file"]).read_bytes()
        require(len(model) == manifest["bytes"], path.name + " size")
        require(hashlib.sha256(model).hexdigest().upper() == manifest["sha256"].upper(), path.name + " digest")
        ids = [x["id"] for x in manifest["entries"]]
        require(len(set(ids)) == len(ids) == n, path.name + " entries")
        archived[stem] = set(ids)
    return archived


def validate(assets, conversion, catalog, archive):
    models = conversion["models"]
    side = conversion["displayInventory"]
    row_ids = set(row["id"] for row in models)
    require(len(row_ids) == len(models), "Duplicate model")
    require(archive["RailroadStock"] == {r for r in row_ids if r.startswith("stock-")}, "Catalog coverage")
    require(archive["Display-and-stored"] == {x["id"] for x in side} and len(side) == 91, "Display coverage")
    require(row_ids - archive["RailroadStock"] == {r["id"] for r in side if r["converted"]}, "Display changes")
    require({r["id"] for r in catalog["rows"]} == archive["RailroadStock"] and len(catalog["rows"]) == 101,
            "Missing inventory rows")
    inventory = {r["id"]: r for r in catalog["rows"]}
    ids = {a["id"]: a for a in assets}
    require(len(ids) == len(assets) == len(set(a["key"] for a in assets)) == len(set(a["name"] for a in assets)),
            "Duplicate asset ID, name or receipt")
    placements = Counter()
    by_id = defaultdict(set)
    for row in models:
        code = row["id"]
        pre, post = row["before"], row["after"]
        require(pre["parts"] - row["removed"] + row["added"] == post["parts"], code + " part accounting")
        require(pre["unions"] - row["solidsRemoved"] == post["unions"], code + " union accounting")
        require(pre["meshes"] + row["visuals"] == post["meshes"], code + " mesh accounting")
        require(row["sourceParts"] == row["removed"] + row["hidden"], code + " source accounting")
        require(row["added"] == row["visuals"] + post["proxy"], code + " proxy accounting")
        require(all(pre[k] == post[k] for k in ("welds", "seats", "hinges")), code + " rig counts")
        require(len(row["assetIds"]) == row["visuals"] > 0, code + " sections")
        pieces = [ids[x] for x in row["assetIds"]]
        require(sum(x["faces"] for x in pieces) == row["meshFaces"], code + " triangle count")
        require(max(x["faces"] for x in pieces) == row["largestMesh"], code + " max triangles")
        require(sum(x["sourceParts"] for x in pieces) == row["sourceParts"], code + " replaced parts")
        placements.update(row["assetIds"])
        for piece in pieces:
            by_id[piece["id"]].add(code)
        if code in inventory:
            actual = inventory[code]
            require(row["name"] == actual["name"] and actual["parts"] == post["parts"]
                    and actual.get("UnionOperation", 0) == post["unions"] and actual["MeshPart"] == post["meshes"],
                    code + " live inventory mismatch")
    axle = conversion["wheelsets"]
    asset = axle["asset"]["id"]
    placements[asset] += axle["transforms"]
    by_id[asset].add("scrap-axles")
    require(axle["transforms"] == 61 and axle["brushTags"] == 60 and axle["maxPlacementError"] < 0.005,
            "Yard axle preservation")
    for a in assets:
        i = a["id"]
        require(i.isdigit() and a["creatorGroupId"] == 445190 and a["status"] == "Active"
                and a["moderation"] == "Approved", i + " group / moderation")
        require(a["name"].startswith("Strasburg Railroad ") and 20 <= len(a["name"]) <= 50, i + " display name")
        require(0 < a["faces"] <= 15800 and 0 < a["vertices"] <= 60000, i + " triangle or vertex budget")
        require(a["sizeError"] < .018 and a["offsetError"] < .02, i + " mesh verification")
        require(a["placements"] == placements[i] and by_id[i] == set(a["models"]), i + " usage")
        require(bool(a["replacedBy"]) != bool(placements[i]), i + " unknown asset state")
        todo = [(i, set())]
        while todo:
            index, ancestors = todo.pop()
            require(index in ids and index not in ancestors, i + " invalid successor")
            todo.extend((other, ancestors | {index}) for other in ids[index]["replacedBy"])
    summary = conversion["summary"]
    require(sum(placements.values()) == summary["meshPlacements"] == conversion["placementAudit"]["total"],
            "Placement count")
    require(summary["uploaded"] == len(assets) and summary["models"] == len(models), "Catalog totals")
    require(summary["uniqueInUse"] == sum(1 for x in assets if x["placements"]), "Use count")
    require(summary["installedFaces"] == sum(a["faces"] * a["placements"] for a in assets), "Face total")
    require(conversion["placementAudit"]["maxCenter"] < .009, "Center alignment")
    return summary


def grid(headers, rows):
    output = io.StringIO(newline="")
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(headers)
    writer.writerows(rows)
    return output.getvalue()


def tables(assets, conversion):
    yield "assets.csv", grid(
        ["Roblox asset ID", "Name", "Group ID", "State", "Moderation", "Created UTC", "Placements", "Faces",
         "Vertices", "Source parts", "Model IDs", "Replaced by asset IDs"],
        ((x["id"], x["name"], x["creatorGroupId"], x["status"], x["moderation"], x["createdAt"], x["placements"],
          x["faces"], x["vertices"], x["sourceParts"], " ".join(x["models"]), " ".join(x["replacedBy"])) for x in assets))
    yield "models.csv", grid(
        ["ID", "Name", "Scope", "Parts before", "Parts after", "Removed", "Hidden", "Ballast proxies",
         "Unions before", "Unions after", "New mesh instances", "New mesh faces", "Largest new mesh", "Seats",
         "Hinges", "Original welds", "Visual welds", "Mass before", "Mass after", "Mesh asset IDs"],
        ((r["id"], r["name"], r["mode"], r["before"]["parts"], r["after"]["parts"], r["removed"], r["hidden"],
          r["after"]["proxy"], r["before"]["unions"], r["after"]["unions"], r["visuals"], r["meshFaces"],
          r["largestMesh"], r["after"]["seats"], r["after"]["hinges"], r["after"]["welds"],
          r["after"].get("visualWelds", 0), round(r["before"]["mass"], 5), round(r["after"]["mass"], 5),
          " ".join(r["assetIds"])) for r in conversion["models"]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Verify without writing the CSVs")
    args = parser.parse_args()
    groups = check_archives()
    records = parse("asset-manifest.json")
    audit = parse("conversion.json")
    counts = validate(records, audit, parse("inventory-after.json"), groups)
    print(json.dumps(counts, indent=2))
    for name, contents in tables(records, audit):
        file = OUT / name
        if args.check:
            require(file.exists() and read(file) == contents.strip(), name + " needs rebuilding")
        else:
            file.write_text(contents, encoding="utf-8-sig", newline="")
