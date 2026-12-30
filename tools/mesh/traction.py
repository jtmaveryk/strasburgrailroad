"""Compare low-notch Studio server trials with archived and installed locomotives."""
import argparse
import csv
import io
import json
import math
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh"
OUT = ROOT / "performance" / "mesh"
OLD = "RideOriginals"
NEW = "RailroadStock"


def check(ok, context):
    if not ok:
        raise ValueError(context)


def roster():
    records = json.loads((RAW / "roadworthy.json").read_bytes())
    engines = {x["id"]: x["motors"] for b in records for x in b["rows"] if x["cabs"]}
    check(len(engines) == 69, "Expected 69 cabs")
    return engines


def validate(batches):
    expected = roster()
    rows = {}
    for b in batches:
        check(b["cleaned"], "Fixture cleanup")
        for entry in b["rows"]:
            code = f"stock-{entry['number']:03}"
            sides = {v["catalog"]: v for v in entry["trials"]}
            check(code in expected and code not in rows and len(entry["trials"]) == 2 and set(sides) == {OLD, NEW},
                  code + " unexpected test pair")
            base, active = sides[OLD], sides[NEW]
            for i, v in enumerate((base, active)):
                check(v["id"] == code and v["cleaned"] and v["name"] == base["name"], code + " wrong model")
                if v["phase"] != "complete":
                    check(not v["pass"] and v.get("error"), code + " interrupted trial missing failure reason")
                    continue
                check(v["engine"] == i and v["motors"] == expected[code], code + " wrong motor set")
                check(v["contacts"] == base.get("contacts", v["contacts"]), code + " missing contact")
                for phase in ("forward", "brake", "reverse", "idle"):
                    a = v[phase]
                    check(a["samples"] > 1 and a["min"]-1e-7 <= a["speed"] <= a["max"]+1e-7
                          and math.isfinite(a["exit"]) and a["motion"] >= 0, code + " " + phase)
                check(v["pass"] == (v["drive"] and v["stop"] and v["motorResponse"]
                                    and not v["detached"] and not v["errors"]), code + " status")
            rows[code] = (base, active)
    check(set(rows) == set(expected), "Missing IDs " + " ".join(sorted(set(expected) - set(rows))))
    return {k: rows[k] for k in sorted(rows)}


def csv_text(rows):
    f = io.StringIO(newline="")
    w = csv.writer(f, lineterminator="\n")
    keys = ["phase", "pass", "motors", "contacts", "requested", "locked", "supports", "detached", "motorResponse",
            "maximumVertical", "maximumLateral", "drive", "stop", "error"]
    fields = ("speed", "x", "motion", "exit", "active", "samples")
    phases = ("forward", "brake", "reverse", "idle")
    w.writerow(["id", "name", "catalog", *keys, "runtime_errors",
                *(f"{phase}_{key}" for phase in phases for key in fields)])
    for code, pair in rows.items():
        for v in pair:
            w.writerow([code, v["name"], v["catalog"], *(v.get(k) for k in keys), " / ".join(v["errors"]),
                        *(v.get(phase, {}).get(key) for phase in phases for key in fields)])
    return f.getvalue()


def summary(rows):
    complete = [r for r in rows.values() if all(x["phase"] == "complete" for x in r)]
    size = len(complete)
    out = ["# Locomotive movement checks", "",
           "Each model ran on the same level track in Studio using the factory rig, the engine's own wheel "
           "contacts and one throttle notch. A zero-speed request followed each direction. Empty engines "
           "ran under server ownership. Test order alternated by stock ID. No forces or position changes "
           "were applied once a locomotive was in Workspace.", "",
           f"Measured {len(rows)} paired locomotives. {size} returned all four phases in both forms. "
           "Each test allowed 1.8 seconds for movement in each direction and 1.5 seconds for each stop.", "",
           "| Observation | Original | Converted |", "|---|---:|---:|"]
    def counts(label, fn, members):
        values = [sum(bool(fn(p[i])) for p in members) for i in (0, 1)]
        out.append(f"| {label} | {values[0]}/{len(members)} | {values[1]}/{len(members)} |")
    counts("Completed checks", lambda x: x["pass"], list(rows.values()))
    counts("Moved in opposite directions", lambda x: x["drive"], complete)
    counts("Both stops below 0.65 studs/s", lambda x: x["stop"], complete)
    counts("All powered hinges responded", lambda x: x["motorResponse"],
           [r for r in complete if r[1]["motors"] > 0])
    counts("Cleanup confirmed", lambda x: x["cleaned"], list(rows.values()))
    successful = [r for r in complete if r[0]["pass"] and r[1]["pass"]]
    changed = []
    for p in successful:
        for phase in ("forward", "reverse"):
            a,b = (v[phase]["speed"] for v in p)
            if abs(b/a-1) > .1:
                changed.append((p[1]["id"], phase, a, b))
    for label, name, stat in (("Forward", "forward", "speed"), ("First stop", "brake", "exit"),
                              ("Reverse", "reverse", "speed"), ("Second stop", "idle", "exit")):
        if successful:
            vals = [median(abs(r[i][name][stat]) for r in successful) for i in (0, 1)]
            out.append(f"| {label} median speed magnitude in studs/s | {vals[0]:.3f} | {vals[1]:.3f} |")
    out.extend(["", "Speed medians use the pairs that passed in both forms. The direction check requires "
                "opposite signs and speeds over 0.65 studs/s. The PRR 3730 K4 uses a different drive design "
                "and has no powered HingeConstraints. Its movement is evaluated directly.", "",
                "## Follow-up", ""])
    n = 0
    for code, pair in rows.items():
        for v in pair:
            if not v["pass"]:
                reasons = [name for name in ("drive", "stop", "motorResponse") if v.get(name) is False]
                if v.get("detached"): reasons.append("detached support")
                if v.get("error"): reasons.append(v["error"])
                reasons += v["errors"]
                out.append(f"- {code} {v['name']} · {v['catalog']} · {', '.join(reasons)}")
                n += 1
    if not n:
        out.append("All tested engines moved and stopped in both forms.")
    for code, phase, a, b in changed:
        out.append(f"- {code} {phase} signed speed changed from {a:.2f} to {b:.2f} studs/s.")
    out.extend(["", "The [per-engine CSV](traction.csv) retains signed world X velocity, displacement, "
                "motion at the control seat, end speed and sample counts. A moving train can face either "
                "direction. These short empty runs do not test passenger loads, high-speed operation, "
                "all driver inputs or multiplayer handoff.", "",
                "[Raw captures](../../benchmarks/mesh/traction.json) · "
                "[Test fixture](../../benchmarks/mesh/EngineTraction.luau)", ""])
    return "\n".join(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    opts = parser.parse_args()
    rows = validate(json.loads((RAW / "traction.json").read_bytes()))
    for f, text in (("traction.csv", csv_text(rows)), ("TRACTION.md", summary(rows))):
        p = OUT / f
        if opts.check:
            check(p.read_text(encoding="utf-8") == text, f + " out of date")
        else:
            p.write_bytes(text.encode("utf-8"))
    print(f"Validated {len(rows)} pairs, {sum(v[1]['pass'] for v in rows.values())} passed on current stock.")


if __name__ == "__main__":
    main()
