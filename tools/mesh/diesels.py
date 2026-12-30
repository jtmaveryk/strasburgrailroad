"""Check actual full-size diesel pickups on each end using the original and installed sets."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh" / "diesel-pickups.json"
OUTPUT = ROOT / "performance" / "mesh" / "DIESELS.md"


def check(yes, what):
    if not yes:
        raise ValueError(what)


def build(rows):
    groups = defaultdict(list)
    numbers = {"stock-053": "PRR 9331", "stock-065": "SRC 33"}
    for r in rows:
        p = r["test"]
        key, flip = p["id"], p["flip"]
        new = int(p["lib"] == "RailroadStock")
        check(p["forward"] == 1 and type(flip) is bool and p["lib"] in ("RideOriginals", "RailroadStock"),
              "Direction or source")
        check(r["name"] == numbers[key] and r["engine"] == r["coach"] == new and
              r["cleaned"] and not r.get("error") and r["frames"] >= 60, key + " conditions")
        check(r["canTouch"] == bool(new) and r["drift"] < 2 and
              abs(r["start"][0]-118.4) < .2 and abs(r["start"][3]-116) < .2, key + " initial state")
        if new:
            check(all(r.get(field) for field in ("coupled", "pulled", "connected", "stopped", "passed")) and
                  r["travel"] > 6 and min(r["speed"], r["trailing"]) > 1 and r["stage"] == "complete",
                  key + " coupling or traction")
        else:
            check(not r["passed"] and not r["coupled"] and r["stage"] == "contact" and r["approach"] > 1,
                  key + " baseline changed")
        groups[(key, flip)].append(r)
    check(len(groups) == 4 and len(rows) == 16, "Both directions and builds are required")
    lines = [
        "# Diesel pickups with a full coach", "",
        "PRR 9331 and SRC 33 each have two physical couplers. The original disabled touch on all four. "
        "On the converted train each of those ends accepts contact again. For both ends, we placed an "
        "engine on the Station 2 straight facing the same detached leading Half Hourly coach. For the "
        "front coupler, only the detached engine copy was turned around before entering the world.", "",
        "Every trial used the factory, normal wheel motors, rope contacts, and a single power notch. "
        "The passenger car was stationary. After contact the engine changed direction to pull the car "
        "for 4.5 seconds before braking. Two attempts per end and build used both test orders. "
        "Distance and time are medians of the converted runs.", "",
        "| Engine | End | Original connected | Converted connected | Coach travel, studs | Stop, s | Still coupled |",
        "|---|---|---:|---:|---:|---:|---:|"]
    for (key, flip), series in sorted(groups.items()):
        check([s["engine"] for s in series] == ([1, 0, 0, 1] if flip else [0, 1, 1, 0]), key + " order")
        check(max(s["authoredX"] for s in series) - min(s["authoredX"] for s in series) < .01,
              key + " wrong car")
        placed = [s for s in series if s["engine"]]
        end = "Front" if flip else "Rear"
        lines.append(f"| {numbers[key]} | {end} | 0/2 | 2/2 | {median(s['travel'] for s in placed):.2f} | "
                     f"{median(s['stopTime'] for s in placed):.2f} | 2/2 |")
    lines += [
        "", "The original contact test ended as soon as the engine passed the intended contact point "
        "without a link, or reached the time or travel limit. Stop time includes a 0.4-second interval "
        "under 0.45 studs/s at both ends. These tests did not include a driver, grade or curve.", "",
        "[Raw results](../../benchmarks/mesh/diesel-pickups.json) · "
        "[Fixture](../../benchmarks/mesh/DieselPickup.luau) · [Cab keys](KEYBOARD.md) · "
        "[Locomotive results](TRACTION.md)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    report = build(json.loads(RAW.read_bytes()))
    if args.check:
        check(OUTPUT.read_text(encoding="utf-8") == report, "Stale pickup report")
    else:
        OUTPUT.write_bytes(report.encode("utf-8"))
    print("Verified 16 diesel coach pickups covering all four repaired ends.")
