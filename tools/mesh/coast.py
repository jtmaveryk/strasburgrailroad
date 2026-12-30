"""Compare the disconnected travel of matched cars in Studio."""
import argparse
import json
import math
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT/"benchmarks"/"mesh"/"coast.json"
OUT = ROOT/"performance"/"mesh"/"COAST.md"
OLD, NEW = "RideOriginals", "RailroadStock"
NAMES = {"026": "Half Hourly", "029": "Hourly", "056": "Pennsylvania", "028": "Hoppers", "090": "Santa Fe"}


def check(condition, name):
    if not condition:
        raise ValueError(name)


def summarize(data, comparisons=None):
    lines = [
        "# Rolling after uncoupling", "",
        "The weight adjustments changed how some cars coast. The powered stopping tests hold the train "
        "together throughout the stop. These tests let the car roll alone on level track. Tests use "
        "the leading car by original X coordinate, matched within 0.01 stud between libraries. "
        "Each distance is the greatest forward displacement in studs after release.", "",
        "## Released from a moving locomotive", "",
        "No. 90 coupled by contact at Station 2, accelerated, held its notch for 2.25 seconds and kept "
        "moving after both ropes were reset to their own attachment. The release tests the physical "
        "effect of uncoupling. It bypasses the actual click. The car had to remain below 0.35 studs/s "
        "for half a second to count as stopped. The observation window ends at eight seconds. "
        "Settling time includes the final half second. The table shows averages for matched pairs. "
        "Speeds are in studs/s and distances in studs.", "",
        "| Set | Notch | Pairs | Release speed | Travel | Difference | Settling time, s |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ]
    paired = {}
    runs = data["powered"]
    check(len(runs) % 2 == 0, "Unpaired powered run")
    for a, b in zip(runs[::2], runs[1::2]):
        check({a["catalog"], b["catalog"]} == {OLD, NEW} and a["notch"] == b["notch"],
              "Different settings in powered pair")
        keys = [[v["test"]["id"] for v in run["rows"]] for run in (a, b)]
        check(keys[0] and keys[0] == keys[1] and len(set(keys[0])) == len(keys[0]), "Different release cars")
    for run in runs:
        name, level = run["catalog"], run["notch"]
        check(name in (OLD, NEW) and level in (1, 3), "Invalid release test")
        for v in run["rows"]:
            code = v["test"]["id"][-3:]
            check(v["catalog"] == name and v["notch"] == level and v["passed"] and v["cleaned"], code + " release")
            check(v["coupled"] and v["stopped"] and v["released"] and v["clearance"] > 1, code + " disconnect")
            check(v["maxDrift"] < 2 and v["maxWheelDeltaY"] < 1.2 and v["farthest"] >= 0, code + " tracking")
            check(v["engineMeshVersion"] == int(name == NEW), code + " catalog")
            check(v["stage"] == "complete" and .5 <= v["seconds"] < 8.1 and v["motion"] and
                  v["motion"][-1]["t"] <= v["seconds"] and abs(v["motion"][-1]["v"]) < .35,
                  code + " incomplete settling sample")
            paired.setdefault((level, code), {OLD: [], NEW: []})[name].append(v)
    check(set(paired) == {(level, code) for code in NAMES for level in (1, 3)}, "Incomplete coast roster")
    omissions = []
    for (level, code), values in sorted(paired.items()):
        check(len(values[OLD]) >= 2 and len(values[OLD]) == len(values[NEW]), code + " unpaired")
        same = []
        for a, b in zip(values[OLD], values[NEW]):
            check(abs(a["authoredX"] - b["authoredX"]) < .01, code + " different source cars")
            if min(a["atRelease"], b["atRelease"]) >= level*7.2*.8 and abs(b["atRelease"]/a["atRelease"]-1) <= .03:
                same.append((a, b))
        n = len(values[OLD])
        if len(same) != n:
            qty = n - len(same)
            omissions.append(f"{NAMES[code]} at notch {level} had {qty} {'pair' if qty == 1 else 'pairs'} outside the speed tolerance.")
        if not same:
            lines.append(f"| {NAMES[code]} | {level} | 0/{n} | — | — | — | — |")
            continue
        u, v = [mean(pair[i]["atRelease"] for pair in same) for i in (0, 1)]
        x, y = [mean(pair[i]["farthest"] for pair in same) for i in (0, 1)]
        t0, t1 = [mean(pair[i]["seconds"] for pair in same) for i in (0, 1)]
        if comparisons is not None:
            comparisons[f"{NAMES[code]} · notch {level}"] = (
                dict(speed=u, distance=x, pairs=len(same)), dict(speed=v, distance=y, pairs=len(same)))
        lines.append(f"| {NAMES[code]} | {level} | {len(same)}/{n} | {u:.2f} → {v:.2f} | "
                     f"{x:.2f} → {y:.2f} | {y-x:+.2f} | {t0:.2f} → {t1:.2f} |")
    count = sum(len(r["rows"]) for r in runs)
    lines += ["", f"All {count} releases ended with a disconnected car at rest on the rails. "
              "Speed pairs must reach at least 80% of the target and agree within 3%.", *omissions, "",
              "## Standardized initial speed", "",
              "On a separate section of the main line, a one-time forward impulse set the initial speed to "
              "20 studs/s. Free axles received matching rotation. This screens sensitivity to weight "
              "distribution using a controlled initial state. It cannot establish the distance a powered "
              "train requires to stop. Santa Fe used the detached candidate that was then installed.", "",
              "| Set | Wheels | Travel | Difference |", "|---|---:|---:|---:|"]
    seen = set()
    for trial in data["impulse"]:
        code = trial["id"]
        check(code in NAMES and code not in seen, "Impulse roster")
        seen.add(code)
        rows = trial["rows"]
        a = next(x for x in rows if x["catalog"] == OLD)
        b = next(x for x in rows if x["catalog"] == NEW and x.get("candidate") == ("coach08" if code == "090" else None))
        for i, r in enumerate((a, b)):
            check(r["pass"] and r["cleaned"] and r["stopped"] and r["version"] == i, code + " impulse trial")
            check(r["wheels"] == a["wheels"] and r["speed"] == -20 and math.isclose(a["authoredX"], r["authoredX"], abs_tol=.01),
                  code + " impulse start")
        lines.append(f"| {NAMES[code]} | {a['wheels']} | {a['travel']:.2f} → {b['travel']:.2f} | "
                     f"{b['travel']-a['travel']:+.2f} |")
    check(seen == set(NAMES), "Missing impulse run")
    lines += ["", "The tests do not model unattended stock on a slope, impacts with stationary cars or "
              "a player driving another train into the same track. Small changes across single attempts "
              "may be simulation variation.", "",
              "[Powered stops](RIDES.md) · [Raw attempts](../../benchmarks/mesh/coast.json) · "
              "[Release fixture](../../benchmarks/mesh/PoweredRelease.luau) · "
              "[Impulse fixture](../../benchmarks/mesh/FreeRoll.luau)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    report = summarize(json.loads(RAW.read_bytes()))
    if args.check:
        check(OUT.read_text(encoding="utf-8") == report, "Stale coast report")
    else:
        OUT.write_bytes(report.encode("utf-8"))
    print("Validated coast trials.")
