"""Recalculate the RBOX pickup experiment and extended-speed checks from Studio captures."""
import argparse
import json
import math
import statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "benchmarks" / "mesh" / "wheel-trials.json"
TARGET = ROOT / "performance" / "mesh" / "HANDLING.md"
ORDER = ("RideOriginals", "RailroadStock")


def require(ok, why):
    if not ok:
        raise ValueError(why)


def combine(pairs):
    values = {name: [] for name in ORDER}
    for pair in pairs:
        require(pair["pickupOnly"] and pair["pickupAll"] and pair["id"] == "stock-004", "Unexpected pickup")
        require(sorted(t["catalog"] for t in pair["rows"]) == sorted(ORDER), "Missing control")
        for run in pair["rows"]:
            require(run["stage"] == "pickupComplete" and run["passed"] and run["cleaned"], "Incomplete pickup")
            require(len(run["pickupPeaks"]) == len(run["settled"]) == len(run["pickups"]) == 4,
                    "Incomplete car report")
            require(max(run["settled"]) < .4, "Moving after stop")
            require(abs(max(v["speed"] for v in run["pickupPeaks"]) - run["approachPeak"]) < 1e-5, "Peak mismatch")
            values[run["catalog"]].append(run)
    require(len(pairs) >= 4, "Use at least four pairs")
    return values


def report(data):
    limited = combine(data["pickup"])
    detailed = combine(data["motion"])
    lines = ["# Wheel alignment and pickup tests", "",
             "A 0.417 stud sideways offset separated the middle of the hidden wheel pairs from the guides on "
             "the three RBOX cars and Cinder Catcher. Centering those contacts leaves their width, mass, "
             "friction, orientation and visible wheels intact. The boxcar set also uses low rebound on the "
             "four N5b caboose cylinders. These tests measure the combined change against the original.", "",
             "## Boxcar pickup", "",
             "No. 90 reversed into the caboose and took up three RBOX boxcars in sequence on a level straight. "
             "All four links were made by contact. Each entry gives the median of the peaks in one group of runs. "
             "Velocity is in studs/s. Sideways measurements use the caboose body during pickup. "
             "The first series kept a single total velocity peak per car. The second measured each axis every step.", "",
             "| Series | Metric | Pairs | Original | Aligned | Change |",
             "| --- | --- | ---: | ---: | ---: | ---: |"]
    for group, name, metric, field in (
        (limited, "First", "Fastest car", lambda t: t["approachPeak"]),
        (detailed, "Second", "Fastest car", lambda t: t["approachPeak"]),
        (detailed, "Second", "Peak sideways", lambda t: t["pickupMotion"][0]["peakSide"]),
        (detailed, "Second", "Peak vertical", lambda t: t["pickupMotion"][0]["peakVertical"]),
        (detailed, "Second", "Peak angular (rad/s)", lambda t: t["pickupMotion"][0]["peakAngular"]),
        (detailed, "Second", "Peak front offset (studs)", lambda t: t["pickupMotion"][0]["span"]),
        (detailed, "Second", "Side and vertical RMS", lambda t: math.sqrt(t["pickupMotion"][0]["energy"] /
                                                                     t["pickupMotion"][0]["seconds"])),
    ):
        a, b = [statistics.median(field(row) for row in group[cat]) for cat in ORDER]
        lines.append(f"| {name} | {metric} | {len(group[ORDER[0]])} | {a:.3f} | {b:.3f} | {b/a-1:+.1%} |")
    lines += ["", "RMS is the square root of the combined squared vertical and lateral speed, weighted by "
              "simulation time. It includes the backing approach. The impact timing varies with the physics step, "
              "so this does not predict every coupling or guarantee a smooth ride.", "",
              "## Higher speed", "",
              "No. 90 pulled each train through the bend at notch four, nominally 28.8 studs/s. "
              "The axle offset measures the distance of a hidden wheel pair’s midpoint from the track centerline. "
              "It includes the wheel geometry itself. The motion and roll columns use car probes through the bend. "
              "Rear stop is distance in studs from the brake request. Entries show original → converted.", "",
              "| Car set | Speed | Max axle offset | Motion RMS | Roll (°/s) | Rear stop |",
              "| --- | ---: | ---: | ---: | ---: | ---: |"]
    names = {"stock-004": "N5b and RBOX", "stock-061": "Cinder Catcher"}
    require({trial["id"] for trial in data["fast"]} == set(names), "Check the two high-speed sets")
    for trial in data["fast"]:
        rows = {r["catalog"]: r for r in trial["rows"]}
        require(trial["notch"] == 4 and all(r["passed"] and r["cleaned"] for r in rows.values()), "Higher speed")
        a, b = [rows[n] for n in ORDER]
        require(a["carsThrough"] == b["carsThrough"] == trial["cars"], "Missing cars")
        c = trial["comparison"]
        require(c["curveSpeedMatched"], "Curve speed mismatch")
        def pair(section, key):
            values = [r[section][key] if section else r[key] for r in (a, b)]
            return " → ".join(f"{v:.3f}" for v in values)
        stop = pair("brake", "tailStuds") if c["stopSpeedMatched"] else "Unmatched"
        lines.append(f"| {names[trial['id']]} | {pair('curve','speed')} | {pair(None,'maxAxleOffset')} | "
                     f"{pair('curve','rider')} | {pair('curve','roll')} | {stop} |")
    lines += ["", "For these runs, the fixture centers each car by the wheel contacts "
              "on a detached copy before spawning. That placement also changes the initial position of the guides "
              "relative to the track. The regular shed spawn keeps its authored position.", "",
              "Lower grip on the caboose did not give consistent additional gains. The installed wheels retain "
              "their original friction. The catalog includes the original CFrame on every adjusted contact. "
              "For the normal-speed tests from the installed train library, see [the ten extra sets](ADDITIONAL.md).", "",
              "[Raw trials](../../benchmarks/mesh/wheel-trials.json) · "
              "[Original wheel offsets](../../benchmarks/mesh/axle-measurements.json) · "
              "[Changed contacts](axle-alignment.json) · [Contact audit](CONTACTS.md)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check", action="store_true")
    args = p.parse_args()
    result = report(json.loads(SOURCE.read_bytes()))
    if args.check:
        require(result == TARGET.read_text(encoding="utf-8"), "Handling report stale")
    else:
        TARGET.write_text(result, encoding="utf-8")
    print("Pickup pairs and high-speed clearance checks verified.")
