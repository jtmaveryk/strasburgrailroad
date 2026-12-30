"""Reconcile the remaining unions with each model and its original location."""
import argparse
from collections import Counter
import csv
from io import StringIO
import json
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "performance" / "mesh"
REASONS = {
    "invisible": "At least 99% transparent",
    "structure": "Moving, structural or protected by a rig reference",
    "attachments": "Contains child objects",
    "finish": "Translucent, glass, neon or custom material",
    "otherName": "Named component outside the trim list",
    "noSurface": "No usable source surface in the conversion cache",
    "smallGroups": "Remaining small pieces with readable surfaces",
}
SCOPES = ("Catalog", "World", "Storage")


def require(value, message):
    if not value:
        raise ValueError(message)


def load(name):
    return json.loads((OUT / name).read_bytes())


def report(converted, static, remaining):
    models = {m["id"]: m for m in converted["models"]}
    rows = {m["id"]: m for m in remaining["models"]}
    roots = {m["id"]: m for m in static["roots"]}
    require(len(models) == len(rows) == len(remaining["models"]) == 177 and rows.keys() == models.keys(),
            "Remaining survey needs all 177 converted models")
    require(len(roots) == 91 and len(converted["displayInventory"]) == 91, "Incomplete display list")
    scopes = {k: Counter() for k in SCOPES}
    brief = StringIO(newline="")
    table = csv.writer(brief, lineterminator="\n")
    table.writerow(["ID", "Scope", "Name", "Parts before", "Parts after", "Unions before", "Unions after",
                    *REASONS.values(), "Collidable (overlaps)", "New mesh placements", "Largest mesh faces"])
    exceptions = []
    totals = Counter()
    for key, m in sorted(models.items()):
        before, after, row = m["before"], m["after"], rows[key]
        scope = "Catalog"
        if m["mode"] != "catalog":
            root = roots[key]
            scope = "World" if root["fullPath"].startswith("Workspace.") else "Storage"
            require(scope == "World" or root["fullPath"].startswith("ServerStorage."), key + " location")
            require(root["counts"]["parts"] == before["parts"] and root["counts"].get("csg", 0) == before["unions"],
                    key + " source")
        require(row.get("total", 0) == after["unions"] == sum(row.get(k, 0) for k in REASONS),
                key + " unclassified unions")
        require(after["unions"] <= before["unions"] and row.get("collisions", 0) <= after["unions"], key + " totals")
        stats = {k: v for k, v in row.items() if k != "id"}
        totals.update(stats)
        stat = scopes[scope]
        stat.update(stats)
        stat.update(models=1, partsIn=before["parts"], partsOut=after["parts"], unionsIn=before["unions"],
                    hidden=m["hidden"], added=m["visuals"])
        if after["parts"] >= before["parts"]:
            require(scope != "Catalog" and m["visuals"] == m["added"], key + " unexpected cost")
            exceptions.append((key, scope, before["parts"], after["parts"], m["hidden"], m["visuals"]))
        table.writerow([key, scope, m["name"], before["parts"], after["parts"], before["unions"], after["unions"],
                        *(row.get(k, 0) for k in REASONS), row.get("collisions", 0), m["visuals"], m["largestMesh"]])
    require(dict(totals) == remaining["counts"], "Remaining totals disagree with model survey")
    require([s["models"] for s in scopes.values()] == [101, 54, 22], "Unexpected locations")
    require(all(m["before"]["unions"] > m["after"]["unions"] for m in models.values() if m["mode"] == "catalog"),
            "A template did not remove any unions")
    lines = [
        "# Where the parts and unions went", "",
        "Every catalog template uses fewer parts and fewer unions. No new unions were created. "
        "The visible sections use mesh assets. Wheels, guides, controls, seats, joints, ballast and "
        "contact surfaces can still be independent objects.", "",
        "| Converted models | Count | Parts | Unions | New mesh placements |",
        "|---|---:|---:|---:|---:|"]
    for scope, stat in scopes.items():
        lines.append(f"| {scope} | {stat['models']} | {stat['partsIn']:,} → {stat['partsOut']:,} | "
                     f"{stat['unionsIn']:,} → {stat['total']:,} | {stat['added']:,} |")
    lines += [
        "", "World and storage rows here include only the 76 changed models. The 12 world displays that already "
        "used meshes, three stored reference originals and 61 separately converted yard axles are outside this "
        "table. The catalog lives in ServerStorage and has its own row.", "",
        "## Unions still in use", "",
        "The inspection assigns each retained union to the first matching row, in the order shown. "
        "The last group includes parts with no suitable batch in this pass. It is a possible starting point "
        "for further work. Replacing individual parts one for one can increase draw calls or add instances.", "",
        "| Reason | Catalog | World | Storage | Total |", "|---|---:|---:|---:|---:|"]
    for key, label in [*REASONS.items(), ("total", "Total")]:
        lines.append("| " + label + " | " + " | ".join(f"{v[key]:,}" for v in [*scopes.values(), totals]) + " |")
    lines += [
        "", f"Among these, {totals['collisions']:,} unions still have collision enabled, "
        f"including {scopes['Catalog']['collisions']:,} in the catalog. This count overlaps the categories. "
        "Transparency alone does not imply a part can be removed. The [contact survey](CONTACTS.md) "
        "checks the rolling gear separately.", "",
        "## Models where the part count did not fall", "",
        "On six ancillary models the original shapes remain hidden and the new visuals add between one "
        "and eleven parts. One further model replaces a single part with a mesh. Use the IDs to find each "
        "location in the [display inventory](static-inventory.json).", "",
        "| ID | Location | Parts | Originals hidden | New meshes |", "|---|---|---:|---:|---:|"]
    for key, scope, old, new, hidden, visuals in exceptions:
        lines.append(f"| {key} | {scope} | {old} → {new} | {hidden} | {visuals} |")
    lines += [
        "", "[Breakdown by model](geometry.csv) · [Raw inspection](remaining-unions.json) · "
        "[Classification code](../../tools/mesh/Remaining.luau) · [Rendering tests](RENDERING.md) · "
        "[Return to report](REPORT.md)", ""]
    return {"GEOMETRY.md": "\n".join(lines), "geometry.csv": brief.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    result = report(load("conversion.json"), load("static-inventory.json"), load("remaining-unions.json"))
    for name, contents in result.items():
        path = OUT / name
        if args.check:
            require(path.read_text(encoding="utf-8") == contents, name + " needs rebuilding")
        else:
            path.write_bytes(contents.encode("utf-8"))
    print("Reconciled union reasons and part counts on 177 converted models.")
