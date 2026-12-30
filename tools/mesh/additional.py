"""Validate, compare and export the ten extra No. 90 consist trials."""
import argparse
import csv
import io
import json
import runpy
from collections import Counter
from pathlib import Path

_rides = runpy.run_path(str(Path(__file__).with_name("ride_results.py")))
change, fmt, motion, near, require = (_rides[k] for k in ("change", "fmt", "motion", "near", "require"))

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh" / "extended-rides.json"
OUT = ROOT / "performance" / "mesh"
SETS = {
    "stock-004": ("Boxcars", 4), "stock-018": ("Empty flatcars, Paradise", 3),
    "stock-019": ("Flatcars", 5), "stock-020": ("Flatcars, Paradise", 4),
    "stock-032": ("Mixed freight", 4), "stock-033": ("Mixed freight, Paradise", 5),
    "stock-058": ("Powhatan Arrow", 4), "stock-061": ("Cinder Catcher", 1),
    "stock-090": ("Santa Fe", 4), "stock-098": ("Vintage Freight", 7),
}
OLD, NEW = "RideOriginals", "RailroadStock"


def inspect(data, phase, sets=SETS):
    for trial in data:
        key = trial["id"]
        cars = sets[key][1]
        target = trial["nominal"]
        require(trial["notch"] == 3 and round(target, 3) == 21.6 and trial["cars"] == cars, key + " route")
        require(not trial.get("truncated") and len(trial["rows"]) in (1, 2), key + " incomplete")
        for r in trial["rows"]:
            variant = r["catalog"]
            tag = f"{phase} {key} {variant}"
            require(variant in (OLD, NEW) and r["cleaned"], tag + " wrong catalog or cleanup")
            record = dict(phase=phase, id=key, catalog=variant, cars=cars, passed=r["passed"],
                          pickup_all=trial["pickupAll"], changed_offsets=len(r.get("mounts", [])),
                          candidate=r.get("candidate", {}).get("setting", ""), stage=r["stage"],
                          error=r.get("error", ""))
            if phase == "installed":
                require(not record["candidate"] and not record["changed_offsets"], tag + " temporary candidate")
            if not r["passed"] and r["stage"] != "brake":
                require(bool(record["error"]), tag + " missing failure reason")
                yield record
                continue
            require(r["train"]["version"] == r["loco"]["version"] == int(variant == NEW), tag + " source")
            require(r["carsThrough"] == r["linksAtStop"] == cars and len(r["probes"]) == cars, tag + " coupling")
            require(r["maxWheelY"] < 1.5 and r["maxAxleOffset"] < 2.5 and r["tailTravel"] > 500, tag + " path")
            require(r["server"]["frames"] > 200 and r["brake"]["settled"] == r["passed"], tag + " duration")
            for k in ("straight", "curve"):
                motion(r[k], tag + " " + k)
            pickups = r["pickups"]
            if trial["pickupAll"]:
                require(len(pickups) == cars, tag + " pickups")
            record.update(through=r["carsThrough"], links=r["linksAtStop"], probes=sum(r["probes"]),
                          pickups=len(pickups), pickup_gap=max((p["gap"] for p in pickups), default=None),
                          maximum_gap=r["maxGap"], min_spacing=r["nearestCenters"], max_spacing=r["farthestCenters"],
                          wheel_y=r["maxWheelY"], axle_offset=r["maxAxleOffset"], speed=r["curve"]["speed"],
                          approach=r["straight"]["rider"], motion=r["curve"]["rider"], p95=r["curve"]["p95"],
                          roll=r["curve"]["roll"], vertical=r["curve"]["vertical"], lateral=r["curve"]["lateral"],
                          median_physics_ms=r["server"]["physicsMedian"], p95_physics_ms=r["server"]["physics95"],
                          frame95_ms=r["server"]["frame95"], travel_frames=r["server"]["frames"],
                          stop_speed=r["brake"]["speed"], tail_speed=r["brake"]["tailSpeed"],
                          engine_stop=r["brake"]["engineStuds"], tail_stop=r["brake"]["tailStuds"],
                          stop_s=r["brake"]["seconds"] if r["passed"] else None, balance=r["train"]["balance"])
            yield record


def validate(data):
    rows = [r for tag, trials in data.items() for r in inspect(trials, tag)]
    installed = [r for r in rows if r["phase"] == "installed"]
    expected = {(key, c) for key in SETS for c in (OLD, NEW)}
    require(Counter((r["id"], r["catalog"]) for r in installed) == Counter(expected),
            "Need one original and one installed run for every additional set")
    by_id = {}
    for key in SETS:
        a, b = [next(r for r in installed if r["id"] == key and r["catalog"] == c) for c in (OLD, NEW)]
        require(a["pickup_all"] == b["pickup_all"], key + " mode differs")
        reached = "speed" in a and "speed" in b
        if reached:
            require(a["probes"] == b["probes"], key + " probe count")
        same = reached and near(a["speed"], b["speed"], 21.6, .85)
        stop = reached and all(near(a[k], b[k], 21.6) for k in ("stop_speed", "tail_speed"))
        by_id[key] = a, b, same, stop
    return rows, by_id


def spreadsheet(rows):
    target = io.StringIO(newline="")
    fields = list(dict.fromkeys(k for row in rows for k in row))
    writer = csv.DictWriter(target, fieldnames=fields, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return target.getvalue()


def report(rows, by_id):
    lines = [
        "# Remaining passenger and freight sets", "",
        "These ten sets complete the 14 selectable non-powered templates alongside the four in "
        "[the repeated ride tests](RIDES.md). No. 90 backs onto the cars, pulls them through the same "
        "bend, then commands zero speed. Each entry is one original → installed comparison. "
        "Results are sensitive to the exact point where the couplers take up slack.", "",
        "Motion combines vertical and lateral speed at the car probes, in studs/s RMS. "
        "Speed is the mean along the train. The physics column shows median server milliseconds per "
        "frame during travel. Each comparison uses the same probe count and pickup mode. "
        "Dashes omit unmatched or incomplete results.", "",
        "| Set | Cars | Speed | Motion | Change | P95 motion | Physics | Change |",
        "|---|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for key, (a, b, same, stop) in by_id.items():
        name, n = SETS[key]
        def take(k):
            return (a[k], b[k]) if same else None
        speed = (a["speed"], b["speed"]) if "speed" in a and "speed" in b else None
        physics = take("median_physics_ms")
        lines.append(f"| {name} | {n} | {fmt(speed)} | {fmt(take('motion'), 3)} | {change(take('motion'))} | "
                     f"{fmt(take('p95'), 3)} | {fmt(physics)} | {change(physics)} |")
    lines += [
        "", "## Coupling and stopping", "",
        "Pickup gap is the largest separation of the two rope endpoints at first contact. "
        "The engine and rear columns give maximum forward travel in studs after the stop command. "
        "Braking comparisons require matching start speeds at both ends. All motion comparisons "
        "require at least 85% of 21.6 studs/s and agreement within 3%. Stops require 80% and 3%.", "",
        "| Set | Pickup method | Pickup gap | Links at stop | Engine | Rear | Settled |",
        "|---|---|---:|---:|---:|---:|---|",
    ]
    for key, (a, b, same, stop) in by_id.items():
        def take(k):
            return (a[k], b[k]) if a.get(k) is not None and b.get(k) is not None else None
        method = "All by contact" if a["pickup_all"] else "Cars prelinked"
        verdict = " → ".join("Yes" if r["passed"] else "No" for r in (a, b))
        lines.append(f"| {SETS[key][0]} | {method} | {fmt(take('pickup_gap'), 3)} | {fmt(take('links'), 0)} | "
                     f"{fmt(take('engine_stop') if stop else None)} | {fmt(take('tail_stop') if stop else None)} | "
                     f"{verdict} |")
    lines += ["", "## Test boundaries", ""]
    for r in rows:
        if not r["passed"] and r["phase"] == "installed":
            lines.append(f"- {r['id']} in {r['catalog']} stopped at {r['stage']}. {r['error']}")
    lines += [
        "- The server held physics ownership with the cars empty. The test controls drive the original "
        "motors. A low shake value on this route says little about a busy multiplayer server or a turnout.",
        "- For the three freight sets with reversed attachments, only the installed rows include the final "
        "geometry without a temporary override. The comparison CSV also retains the earlier geometry "
        "and experiments on disposable clones. The extra rows do not contribute to the tables.",
        "- The Paradise copies were aligned to the same approach track for this test. The spawner test "
        "uses the original locations.", "",
        "[All runs](additional.csv) · [Raw results](../../benchmarks/mesh/extended-rides.json) · "
        "[Studio fixture](../../benchmarks/mesh/LongConsistRide.luau)", "",
    ]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rows, pairs = validate(json.loads(RAW.read_bytes()))
    for name, content in (("ADDITIONAL.md", report(rows, pairs)), ("additional.csv", spreadsheet(rows))):
        if args.check:
            require((OUT / name).read_text(encoding="utf-8") == content, name + " is stale")
        else:
            (OUT / name).write_bytes(content.encode("utf-8"))
    print(f"{len(rows)} runs, {len(pairs)} installed pairs, {sum(p[2] for p in pairs.values())} matched on speed.")
