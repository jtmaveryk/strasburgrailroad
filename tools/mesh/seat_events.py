"""Reconcile passenger event counts, mid-spawn removal and registration comparisons."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh"
OUT = ROOT / "performance" / "mesh" / "SEATS.md"
GROUPS = {"stock-026", "stock-029", "stock-056"}
VERSIONS = {"A": "Original script", "B": "Candidate", "I": "Installed script"}


def check(value, why):
    if not value:
        raise ValueError(why)


def verify_factory(timings, cancels):
    expected = Counter((k, mode) for k in GROUPS for mode in ("deny", "cancel"))
    check(Counter((r["id"], r["mode"]) for r in cancels) == expected, "Coverage of aborted registration")
    for trial in cancels:
        check(trial["cleaned"] and trial["pass"] and trial["confirm"] == 1, "Factory cleanup")
        if trial["mode"] == "cancel":
            check(not trial["success"] and trial["entries"] == trial["modelCount"] == 1
                  and "removed during registration" in trial["message"], "Unexpected cancellation")
        else:
            check(trial["success"] and not trial["entries"] and trial["message"] == "Track occupied",
                  "Denial reached workspace")
    matches = defaultdict(list)
    for entry in timings["overlap"]:
        t = entry["trial"]
        check(t["cleaned"] and {v["id"] for v in t["rows"]} == GROUPS and len(t["rows"]) == 3,
              "Wrong timing cohort")
        for row in t["rows"]:
            check(row["pass"] and row["cleaned"] and row["spawnMs"] > 0 and row["over32"] >= row["frames50"],
                  "Invalid measured spawn")
            matches[entry["label"]].append(row)
    check(Counter({k: len(v) for k, v in matches.items()}) == {"pair": 18, "car": 18, "default": 18},
          "Unmatched timing samples")
    t = {k: (mean(v["spawnMs"] for v in rows), sum(v["over32"] for v in rows),
             sum(v["frames50"] for v in rows)) for k, rows in matches.items()}
    return t


def validate(data):
    sources = data["sources"]
    by_id = {key: len(rows) for key, rows in data["programs"].items()}
    check(sources["commit"] and sources["total"] == 26 and by_id == sources["passengers"]
          and sum(by_id.values()) == 24, "Revised passenger controls")
    lines = ["# Passenger scripts and coach registration", "",
             "The original character script watched every object leaving Workspace while the player was "
             "seated. Its callback compared each object with the seat weld. The revised script watches "
             "the seat weld, the humanoid’s current seat and jump requests. The six catalog entries "
             "contain 24 copies of this control, including one unlisted car.", "",
             "## Removing a neighboring train", "",
             "The same player sat in Cinder Catcher while a nine-car Hourly set was spawned nearby and "
             "then removed. Both the original and replacement scripts ran on test clones of the same "
             "converted lounge car. A temporary counter inside each script recorded callbacks before "
             "and after removing the other train. The counter is absent from the saved game.", "",
             "| Script | Other train descendants on client | Checks during removal | Jump at rest |",
             "|---|---:|---:|---|"]
    for suite in ("nearby", "moving"):
        tests = {r["variant"]: r for r in data[suite]}
        check(set(tests) == set(VERSIONS) and len(data[suite]) == 3, "Passenger comparison coverage")
        if suite == "moving":
            lines += ["", "## Moving seat and removal", "",
                      "A short impulse set the single coach moving on its straight. A jump was requested "
                      "above 5 studs/s. The car was then removed while occupied. This isolates the seating "
                      "behavior from locomotive traction and from the regular passenger comfort tests.", "",
                      "| Script | Speed at jump (studs/s) | Stayed aboard | Seat and camera reset after removal |",
                      "|---|---:|---|---|"]
        for key, name in VERSIONS.items():
            trial = tests[key]
            check(trial["pre"]["active"] and trial["pre"]["seated"] and trial["pre"]["weld"]
                  and trial["start"]["created"] and trial["end"]["cleaned"] and trial["end"]["health"] > 0,
                  "Failed passenger control or cleanup")
            j = trial["jump"]
            a = trial["after"]
            if suite == "nearby":
                w = trial["warm"]
                n = a["events"] - w["events"]
                check(w["nearby"] > 0 and a["nearby"] == 0 and a["seated"] and a["active"] and a["weld"],
                      "Neighbor check invalid")
                check(n >= w["nearby"] if key == "A" else n == 0, "Incorrect listener behavior")
                check(not j["seated"] and not j["active"] and j["camera"], "Stationary jump")
                lines.append(f"| {name} | {w['nearby']:,} | {n:,} | Exited |")
            else:
                check(j["fired"] and j["speed"] > 5 and j["aboard"] and j["active"] and not j["canJump"]
                      and trial["move"]["aboard"], "Moving jump failed")
                check(trial["vanished"]["seatedBefore"] and trial["vanished"]["out"] and not a["seated"]
                      and not a["active"] and a["camera"], "Occupied coach removal")
                lines.append(f"| {name} | {j['speed']:.2f} | Yes | Yes |")
    return lines


def report(data, timings):
    lines = validate(data)
    results = verify_factory(timings, data["denials"])
    lines += ["", "## Coach registration", "",
              "In the final scheduling experiment the same three anchored coach sets spawned six times per "
              "method. The first car stayed attached. The other coaches then arrived individually or up to "
              "two per Heartbeat. In both alternatives the elapsed registration time counted toward the "
              "existing wait. The frame counts include 1.65 seconds of observation following each spawn.", "",
              "| Method | Mean spawn (ms) | Server intervals over 32 ms | Over 50 ms |",
              "|---|---:|---:|---:|"]
    for k, label in (("default", "Together"), ("car", "One at a time"), ("pair", "In pairs, installed")):
        avg, a, b = results[k]
        lines.append(f"| {label} | {avg:.1f} | {a} | {b} |")
    lines += ["", "The installed factory passed all six failure tests. On each set an occupied-track response "
              "prevented insertion. Removing the train after its first coach also cleared the model and the "
              "retirement registry entry. The schedule only applies to the Half Hourly, Hourly and Pennsylvania "
              "coach sets with their expected car counts and all parts anchored. The regular spawn path handles "
              "other models.", "",
              "Listener calls are event counts for one passenger. They cannot establish a whole-server FPS gain.", "",
              "[Raw checks](../../benchmarks/mesh/seat-events.json) · [All scheduling trials](ASSEMBLY.md) · "
              "[Passenger measurements](PASSENGERS.md) · [Fixtures](../../benchmarks/mesh/README.md)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    content = report(json.loads((RAW / "seat-events.json").read_bytes()),
                     json.loads((RAW / "assembly-trials.json").read_bytes()))
    if args.check:
        check(OUT.read_text(encoding="utf-8") == content, "Seat report stale")
    else:
        OUT.write_text(content, encoding="utf-8")
    print("Seated controls, 54 registration runs and six cancellation cases verified.")
