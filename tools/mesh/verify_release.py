"""Reconcile the saved Studio edit, asset manifest, startup checks and original archives."""
import argparse
import json
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"
RAW = ROOT / "benchmarks" / "mesh"


def check(ok, message):
    if not ok:
        raise ValueError(message)


def read(name, folder=OUT):
    return json.loads((folder / name).read_bytes())


def validate_release(a, edit, details, manifest, conversion, runtime):
    check(a["place"] == details["place"] == 5690559708 and a["group"] == conversion["groupId"] == 445190,
          "Incorrect place or creator")
    check(details["gameId"] == 2011016935 and a["version"] == details["version"] > 6105, "Version mismatch")
    check(not any(a[k] for k in ("issues", "temporary", "untouchable", "missingSwitchIds")), "Audit findings")
    check(edit["loader"] and details["loader"] and details["workRemoved"] and not edit["other"]
          and not edit["work"] and not details["missing"] and not details["invalid"], "Temporary model or missing script")
    check(details["autoPark"] and details["parkingEnabled"] and details["shovelScripts"] == 3, "Vehicle or scenery state")
    check(edit["streaming"] and edit["min"] == 256 and edit["target"] == 2048, "Streaming configuration")
    check(edit["selected"] == 83 and edit["models"] == 101 and edit["refs"] == 86
          and len(edit["tools"]) == 2 and all(edit["tools"].values()), "Menu or ticket configuration")
    check(not runtime["missing"] and len(runtime["files"]) == 33, "Missing source fingerprints")
    check(runtime["files"]["RemainSeated.client.luau"]["count"] == 24, "Passenger script coverage")
    check(runtime["files"]["StockKeys.client.luau"]["count"] == 1, "Keyboard script coverage")
    counts = a["counts"]
    active = {r["id"] for batch in read("roadworthy.json", RAW) for r in batch["rows"]}
    check(set(a["activeIDs"]) == active and len(a["activeIDs"]) == counts["active"] == 83, "Selectable set")
    m = [r for r in conversion["models"] if r["mode"] == "catalog"]
    check(counts["stock"] == len(m) == 101 and counts["models"] == len(conversion["models"]), "Catalog mismatch")
    for k in ("parts", "unions"):
        check(counts[k] == sum(t["after"][k] for t in m), k)
    check(counts["ride"] == len(conversion["ride"]) == len({r["id"] for r in conversion["ride"]}), "Tuning count")
    check(counts["supports"] == 24 and counts["contacts"] == 267 and counts["switchContacts"] == 4, "Stock rig")
    check(counts["axles"] == 61 and counts["world"] + counts["stored"] == counts["mesh"], "Mesh locations")
    check(counts["worldMuted"] == details["ambient"] and counts["stockMuted"] == details["fleet"]
          and counts["sounds"] == details["muteTotal"] + counts["otherMuted"], "Audio totals")
    sounds = read("legacy-sounds.json")
    check(counts["switches"] == len(sounds["scriptChanges"]) and counts["sounds"] == 217 + len(sounds["silenced"]["rows"]),
          "Missing original audio references")
    wanted = {v["id"]: [v["placements"], v["faces"]] for v in manifest if v["placements"]}
    check(a["assets"] == wanted and counts["unique"] == len(wanted), "Unexpected mesh ID, faces or placement")
    check(counts["mesh"] == sum(p for p, _ in wanted.values()), "Placement total")
    check(counts["triangles"] == sum(p*t for p, t in wanted.values()), "Face total")
    centered = read("axle-alignment.json")
    check(a["aligned"] == {k: len(row["contacts"]) for k, row in centered.items()}, "Axle coverage")
    for key, group in centered.items():
        check(group["count"] == len(group["contacts"]) == {"stock-004": 24, "stock-061": 8}[key], key)
        check(len({p["index"] for p in group["contacts"]}) == group["count"], "Duplicate axle")
        for p in group["contacts"]:
            check(p["old"][:2] == p["new"][:2] and .415 < p["new"][2] - p["old"][2] < .421,
                  "Unexpected contact translation")
    mounts = read("coupler-offsets.json")["adjusted"]
    check(Counter(r["id"] for r in mounts) == a["mounts"] and len(mounts) == 22, "Reversed attachments")
    for r in mounts:
        check(r["before"] < -.32 and r["after"] > .32 and abs(r["targetZ"] + r["offset"][2]) < .00001,
              r["id"] + " invalid offset")


def supports(report, expected):
    planned = Counter(t["id"] for t in report["installed"])
    check(planned == expected and len(planned) == 10, "Support markers")
    check(set(planned) == {v["id"] for v in report["after"]} and len(report["after"]) == len(planned),
          "Missing startup tests")
    for v in report["after"]:
        check(v["folder"] == "RailroadStock" and not v.get("error") and v["cleaned"], "Incomplete startup test")
        check(not v["dropped"] and v["initial"] == v["remaining"], "Lost object on " + v["id"])
    return sum(len(v["dropped"]) for v in report["before"] if v["folder"] == "RideOriginals")


def switches(report):
    data = report["after"]
    seen = defaultdict(list)
    for test in data:
        label = test["scope"]
        seen[label].append(test)
        check(not test.get("error") and test["cleaned"] and [r["side"] for r in test["cases"]] == list("RNRN"),
              "Incomplete switch test " + label)
        for r in test["cases"]:
            # mesh and hiddenContact count parts present, even when the switch is inactive.
            # wrong counts any incorrect collision, touch, query or visibility state in the fixture.
            split = label in {"RailroadStock/stock-094", "RailroadStock/stock-095"}
            check((r["mesh"], r["hiddenContact"]) == ((1, 2) if split else (0, 0)), label + " switch composition")
            check(not (r["weight"] or r["wrong"]), label + " weight or wrong contact")
            if not label.startswith("RideOriginals/"):
                check(not r["sound"], label + " tried to play broken audio")
    check(len(seen["map"]) == 9, "Map switches")
    for suffix in ("041", "042", "094", "095"):
        new = seen["RailroadStock/stock-" + suffix]
        old = seen["RideOriginals/stock-" + ("094" if suffix == "095" else suffix)]
        check(len(new) == len(old) == 1, "Missing switch pair")
        check([v["physical"] for v in old[0]["cases"]] == [v["physical"] for v in new[0]["cases"]],
              suffix + " contact sizes differ")
    return sum(len(t["cases"]) for t in data)


def contact_check(ref, fittings, road):
    rows = ref["rows"]
    check(len(rows) == len({row["id"] for row in rows}) == 101 and not ref["mismatch"], "Wheel or guide change")
    check(all(row["before"]["running"] == row["after"]["running"] for row in rows), "Wheel count")
    check(sum(r["after"]["running"] for r in rows) == ref["running"] == 2321, "Running gear coverage")
    for key, totals in dict(count=[19966, 19573], query=[19961, 19568], touch=[51664, 42709]).items():
        check([sum(r[tag][key] for r in rows) for tag in ("before", "after")] == totals, key)
    changes = {r["id"]: r["before"]["count"] - r["after"]["count"]
               for r in rows if r["before"]["count"] != r["after"]["count"]}
    check(changes == {"stock-032": fittings["n"]} and fittings["count"] == {"0.15 0.15 0.15": 393},
          "Unexpected collidable part removed")
    for name in ("edit", "restored"):
        result = road[name]
        check(not result["slabToGuide"] and result["slabToRail"] and result["guideToRail"]
              and result["id"] == 2 and result["creator"] == 445190, "Road collision response")
    blocked, clear = (entry["rows"][0] for entry in road["coach"])
    check(blocked["crossing"]["verified"] > 0 and blocked["stage"] == "travel" and not blocked["passed"]
          and blocked["cleaned"] and "stalled" in blocked["error"] and clear["passed"] and clear["cleaned"]
          and not clear["crossing"]["verified"] and clear["carsThrough"] == 7, "Road experiment")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    contact_check(read("contact-comparison.json"), read("hopper-fittings.json"), read("road-clearance.json", RAW))
    release = read("release.json")
    receipt = read("save-receipt.json")
    after = read("after.json")
    check(receipt["status"] == "Saved" and receipt["location"] == "TeamCreate" and
          receipt["version"] == release["savedVersion"] == after["version"] == 6158 and
          release["version"] == after["openVersion"] == 6129, "Studio session or save receipt mismatch")
    logs = read("clean-logs.json")
    check(set(logs) == {"first", "repeat", "fresh"} and all(
        set(trial)=={"server","client"} and all(not any(obs.values()) for obs in trial.values())
        for trial in logs.values()), "Review clean-session Studio warnings")
    checks = read("release-check.json")
    validate_release(release, checks["edit"], checks["details"], read("asset-manifest.json"),
                     read("conversion.json"), read("runtime-current.json"))
    dropped = supports(read("support-checks.json"), release["supportIDs"])
    toggles = switches(read("switch-checks.json"))
    print(f"Verified unpublished save {release['savedVersion']}, {release['counts']['unique']} active mesh IDs, "
          f"{toggles} switch cases and ten repaired templates. The original loss trace recorded {dropped} dropped parts.")


if __name__ == "__main__":
    main()
