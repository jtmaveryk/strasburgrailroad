"""Summarize completed Studio Play Server train trials and retain the raw exceptions."""
import argparse
import csv
import io
import json
import math
from collections import defaultdict
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh" / "paired-rides.json"
OUT = ROOT / "performance" / "mesh"
NAMES = {
    "stock-026": ("Half Hourly", 7, "Cherry Crest"),
    "stock-029": ("Hourly", 9, "Walnut Hollow"),
    "stock-056": ("Pennsylvania", 5, "3701"),
    "stock-028": ("Hoppers", 3, "CEFX"),
}
OLD, NEW = "RideOriginals", "RailroadStock"
MOTION = ("rider", "p95", "roll", "lateral", "vertical")


def require(ok, why):
    if not ok:
        raise ValueError(why)


def near(a, b, target, floor=.8):
    return min(a, b) >= target * floor and abs(b / a - 1) <= .03


def motion(row, key):
    require(all(math.isfinite(row[f]) and row[f] >= 0 for f in MOTION), key + " invalid motion")
    require(math.isclose(row["rider"], math.hypot(row["lateral"], row["vertical"]), abs_tol=.000001),
            key + " invalid RMS motion")


def flatten_long(trial, rep):
    key, target = trial["id"], trial["nominal"]
    n = NAMES[key][1]
    require(trial["cars"] == n and trial["notch"] == 3 and math.isclose(target, 21.6), key + " wrong setup")
    entries = trial["rows"]
    expected = [OLD, NEW] if rep == 1 else [NEW, OLD]
    require([t["catalog"] for t in entries] == expected and not trial.get("truncated"), key + " wrong order")
    data = {r["catalog"]: r for r in entries}
    before, after = data[OLD], data[NEW]
    require(before["probes"] == after["probes"] and len(before["probes"]) == n and min(before["probes"]) > 0,
            key + " different rider positions")
    curve = near(before["curve"]["speed"], after["curve"]["speed"], target, .85)
    straight = near(before["straight"]["speed"], after["straight"]["speed"], target, .85)
    braking = all(near(before["brake"][k], after["brake"][k], target) for k in ("speed", "tailSpeed"))
    result = []
    for variant, v in enumerate((before, after)):
        tag = f"{key} long {rep} {v['catalog']}"
        require(v["train"]["version"] == v["loco"]["version"] == variant, tag + " wrong catalog")
        require(v["train"]["balance"] == variant, tag + " mass setup")
        require(v["carsThrough"] == v["linksAtStop"] == n and v["cleaned"], tag + " link loss or cleanup")
        require(v["maxWheelY"] < 1.5 and v["maxAxleOffset"] < 2.5, tag + " derailment")
        require(v["tailTravel"] > 500 and v["server"]["frames"] > 200, tag + " short sampling window")
        brake = v["brake"]
        require(v["passed"] == brake["settled"] and (v["passed"] or (
                v["stage"] == "brake" and "still moving after 12 s" in v["error"])), tag + " incomplete")
        for seg in ("straight", "curve"):
            motion(v[seg], tag)
        result.append(dict(id=key, test="consist", repeat=rep, original_first=rep == 1,
                           catalog=v["catalog"], cars=n, probes=sum(v["probes"]), passed=v["passed"],
                           matched=curve, approach_matched=straight, stop_matched=braking, linked=True,
                           speed=v["curve"]["speed"], **{k: v["curve"][k] for k in MOTION},
                           approach=v["straight"]["rider"], approach_speed=v["straight"]["speed"],
                           physics_ms=v["server"]["physicsMedian"], physics_p95_ms=v["server"]["physics95"],
                           server_gap_ms=v["server"]["frame95"], travel_frames=v["server"]["frames"],
                           slow_frames=v["slowFrames"], interval_delta=v["curve"]["deltaV"],
                           stop_speed=brake["speed"], car_stop_speed=brake["tailSpeed"],
                           engine_stop=brake["engineStuds"], tail_stop=brake["tailStuds"],
                           settle_s=brake["seconds"] if brake["settled"] else None,
                           gap=v["maxGap"], axle_offset=v["maxAxleOffset"], wheel_height=v["maxWheelY"],
                           error=v.get("error", "")))
    return result


def flatten_short(pair, key, rep):
    before, after = pair[OLD], pair[NEW]
    require(before["probes"] == after["probes"] > 0, key + " different rider positions")
    speed = near(before["phases"]["cruise"]["carSpeed"], after["phases"]["cruise"]["carSpeed"], 21.6, .85)
    braking = all(near(before[k], after[k], 21.6) for k in ("stopStartSpeed", "carStopSpeed"))
    result = []
    for variant, v in enumerate((before, after)):
        tag = f"{key} short {rep} {v['catalog']}"
        require(v["passed"] and v["cleaned"] and v["linkedAtStop"] and v["coupled"], tag + " failed")
        require(v["engineMeshVersion"] == variant and v["catalog"] == (OLD, NEW)[variant], tag + " wrong version")
        require(v["maxDrift"] < 2 and v["maxWheelDeltaY"] < 1.2 and v["pulledStuds"] > 10, tag + " track")
        cruise = v["phases"]["cruise"]
        require(cruise["seconds"] >= 2.49 and cruise["frames"] > 15, tag + " short window")
        motion(cruise, tag)
        result.append(dict(id=key, test="single", repeat=rep, original_first=rep == 1, catalog=v["catalog"],
                           cars=1, probes=v["probes"], passed=v["passed"], matched=speed,
                           stop_matched=braking, linked=v["linkedAtStop"], speed=cruise["carSpeed"],
                           **{k: cruise[k] for k in MOTION}, stop_speed=v["stopStartSpeed"],
                           car_stop_speed=v["carStopSpeed"], engine_stop=v["brake"]["engineStuds"],
                           tail_stop=v["brake"]["carStuds"], settle_s=v["brake"]["seconds"],
                           gap=v["maxGap"], drift=v["maxDrift"], wheel_delta=v["maxWheelDeltaY"]))
    return result


def validate(raw):
    result = []
    for rep, name in enumerate(("originalFirst", "convertedFirst"), 1):
        trials = raw[name]
        require(len(trials) == len(NAMES) and {r["id"] for r in trials} == set(NAMES), name + " incomplete")
        for trial in trials:
            result.extend(flatten_long(trial, rep))
    short = raw["single"]
    require([q["catalog"] for q in short] == [OLD, NEW, NEW, OLD], "Single car order")
    for rep in (1, 2):
        indexed = defaultdict(dict)
        for group in short[(rep - 1)*2:rep*2]:
            for v in group["rows"]:
                key = v["test"]["id"]
                require(key in NAMES and group["catalog"] not in indexed[key], key + " duplicate")
                indexed[key][group["catalog"]] = v
        for key in NAMES:
            result.extend(flatten_short(indexed[key], key, rep))
    require(len(result) == 32, "Expected 16 full trains and 16 single-car pulls")
    return result


def sheet(rows):
    buf = io.StringIO(newline="")
    keys = list(dict.fromkeys(k for r in rows for k in r))
    writer = csv.DictWriter(buf, fieldnames=keys, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return buf.getvalue()


def pair(rows, field, match="matched"):
    values = [[v[field] for v in rows if v["catalog"] == c and v.get(match) and v[field] is not None]
              for c in (OLD, NEW)]
    if not values[0] or len(values[0]) != len(values[1]):
        return None
    return tuple(map(mean, values))


def fmt(values, digits=2):
    return " → ".join(f"{x:.{digits}f}" for x in values) if values else "—"


def change(values):
    return f"{values[1]/values[0]-1:+.1%}" if values and values[0] else "—"


def subset(rows, test, key):
    return [v for v in rows if v["test"] == test and v["id"] == key]


def report(rows):
    lines = [
        "# Powered ride results",
        "",
        "No. 90 reversed into each train, pulled it at notch 3, then received the zero-speed command. "
        "The tests used the existing motor controls, physical contact and coupler ropes. All trials ran on a "
        "Studio server with no occupants. The station and bend runs use different track and loads.",
        "",
        "Each pair reads original → converted. Motion is the root mean square of vertical and lateral velocity "
        "in studs/s. Lower values mean less shake at the probe. Roll is in degrees/s. P95 is the 95th "
        "percentile of the instantaneous motion samples. The values below average each condition's two "
        "trials, with the order reversed on the second pair. Only matched pairs contribute.",
        "",
    ]
    for test, title in (("consist", "Complete trains on the bend"), ("single", "One car on level track")):
        lines += [
            f"## {title}", "",
            "| Cars or car | Pairs | Speed | Motion | Change | P95 | Roll | Vertical | Lateral |",
            "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
        ]
        for key, (name, n, car) in NAMES.items():
            r = subset(rows, test, key)
            label = f"{name} × {n}" if test == "consist" else car
            readings = [fmt(pair(r, f), 3) for f in ("p95", "roll", "vertical", "lateral")]
            lines.append(f"| {label} | {sum(v['matched'] for v in r)//2}/2 | {fmt(pair(r,'speed'))} | "
                         f"{fmt(pair(r,'rider'),3)} | {change(pair(r,'rider'))} | " + " | ".join(readings) + " |")
        lines.extend(["", "### Stopping and couplers", "",
                      "The distance is the maximum forward travel in studs after commanding zero speed. "
                      "The rear measurement uses the last coupler on the full train or the sampled car body on the single. "
                      "Settling counts use all attempts, including ones outside the speed match.", "",
                      "| Train | Speed-matched stops | Engine | Rear | Rear change | Linked at end | Settled |",
                      "|---|---:|---:|---:|---:|---:|---:|"])
        for key, (name, n, car) in NAMES.items():
            r = subset(rows, test, key)
            def count(field):
                return " → ".join(f"{sum(bool(v[field]) for v in r if v['catalog']==c)}/2" for c in (OLD, NEW))
            rear = pair(r, "tail_stop", "stop_matched")
            lines.append(f"| {name} | {sum(v['stop_matched'] for v in r)//2}/2 | "
                         f"{fmt(pair(r,'engine_stop','stop_matched'))} | {fmt(rear)} | {change(rear)} | "
                         f"{count('linked')} | {count('passed')} |")
        lines.append("")
        if test == "consist":
            lines.extend(["### Server time and level approach", "",
                          "Each time is in milliseconds during travel. Physics is the average of the two trial "
                          "medians. The approach includes different degrees of slack across cars.", "",
                          "| Train | Physics | Change | Physics P95 | Frame P95 | Approach motion | Change |",
                          "|---|---:|---:|---:|---:|---:|---:|"])
            for key, (name, _, _) in NAMES.items():
                r = subset(rows, test, key)
                phys = pair(r, "physics_ms")
                approach = pair(r, "approach", "approach_matched")
                lines.append(f"| {name} | {fmt(phys)} | {change(phys)} | {fmt(pair(r,'physics_p95_ms'))} | "
                             f"{fmt(pair(r,'server_gap_ms'))} | {fmt(approach,3)} | {change(approach)} |")
            lines.append("")
    lines += ["## Exceptions and interpretation", ""]
    for v in rows:
        tag = f"{v['id']} · {v['test']} · pair {v['repeat']}"
        if not v["passed"]:
            lines.append(f"- {tag} · {v['catalog']} completed travel, then missed the 12-second settling "
                         "limit. The motion window had already ended. The maximum stopping travel is "
                         "bounded by the observation window. The CSV leaves its settling time blank.")
        if v["catalog"] == OLD:
            for field, label in (("matched", "travel"), ("approach_matched", "approach"), ("stop_matched", "braking")):
                if v.get(field) is False:
                    lines.append(f"- {tag} had unmatched {label} speeds. That comparison was omitted.")
    lines += [
        "",
        "- Passenger probes sit 2.2 studs above the end seat rows where seats exist. The single 3701 "
        "has no passenger seats, so its probe uses the same floor in both versions. Full trains use two "
        "frame probes on each seatless vehicle. Empty seats and frame probes cannot establish how a networked human "
        "rider experiences motion.",
        "- The full consists cross the same 510-stud, 24-segment bend. The axes follow the local rail tangent "
        "so normal turning contributes less to measured sway. The exit slopes down 0.25°. The station test "
        "uses 2.5 seconds of steady travel along a straight.",
        "- Travel pairs must reach 85% of 21.6 studs/s and agree within 3%. Braking pairs must agree "
        "within 3% for both ends and reach 80% of target speed. A dash means there was no qualifying pair.",
        "- Full-train settling requires the engine and all cars to stay below 0.4 studs/s along the rails "
        "for 0.4 seconds. The engine was commanded to zero speed with torque applied. The test does not "
        "simulate a separate brake system.",
        "- Speed commands mirror the cab controller. These measurements combine the geometry and the "
        "ride adjustments. They do not isolate the effect of meshing. Two trials check repeatability. "
        "They cannot establish a confidence interval. Isolated stalls, track switches, other speeds and multiplayer remain separate questions.",
        "",
        "[Per-run CSV](rides.csv) · [Raw results](../../benchmarks/mesh/paired-rides.json) · "
        "[Curve fixture](../../benchmarks/mesh/LongConsistRide.luau) · "
        "[Station fixture](../../benchmarks/mesh/MatchedSingle.luau)", "",
    ]
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Render and check current output without writing it.")
    args = parser.parse_args()
    rows = validate(json.loads(RAW.read_text(encoding="utf-8-sig")))
    files = {"rides.csv": sheet(rows), "RIDES.md": report(rows)}
    for name, body in files.items():
        target = OUT / name
        if args.check:
            require(target.read_text(encoding="utf-8") == body, name + " is stale")
        else:
            target.write_bytes(body.encode("utf-8"))
    print(f"Validated {len(rows)} powered runs, {sum(r['linked'] for r in rows)} stayed coupled, "
          f"{sum(r['passed'] for r in rows)} settled in the allotted time.")


if __name__ == "__main__":
    main()
