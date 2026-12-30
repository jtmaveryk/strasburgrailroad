"""Check physical pickup and the 15 seconds after shifting to neutral on a downgrade."""
import argparse
import json
import math
from pathlib import Path
import runpy

rides = runpy.run_path(str(Path(__file__).with_name("ride_results.py")))
OLD, NEW, OUT, require, near, fmt, change = (rides[k] for k in ("OLD", "NEW", "OUT", "require", "near", "fmt", "change"))
FILE = rides["RAW"].with_name("grade.json")
ROSTER = {k: v for k, v in rides["NAMES"].items() if k != "stock-028"}


def validate(data):
    require(len(data) == len(ROSTER) and {t["id"] for t in data} == set(ROSTER), "Missing passenger comparison")
    result = {}
    for t in data:
        key = t["id"]
        count = ROSTER[key][1]
        require(t["notch"] == 4 and math.isclose(t["nominal"], 28.8) and t["pickupAll"] and
                not t.get("candidate") and not t.get("mounts") and not t.get("truncated"), key + " settings")
        require(t["cars"] == count and len(t["rows"]) == 2, key + " car count")
        pair = {}
        for row in t["rows"]:
            tag = row["catalog"]
            require(tag in (OLD, NEW) and tag not in pair and row["cleaned"], key + " library")
            require(row["train"]["version"] == row["loco"]["version"] == int(tag == NEW), key + " model version")
            require(not row.get("candidate") and not row.get("mounts"), key + " trial adjustments")
            require(row["carsThrough"] == row["linksAtStop"] == len(row["pickups"]) == count, key + " connections")
            require(len(row["probes"]) == count and min(row["probes"]) > 0 and row["maxWheelY"] < 1.5
                    and row["maxAxleOffset"] < 2.5, key + " running gear")
            rides["motion"](row["curve"], key)
            hold = row["hold"]
            require(15 <= hold["seconds"] < 15.5 and hold["frames"] > 100 and .249 < hold["grade"] < .251
                    and len(hold["history"]) == 15, key + " neutral hold")
            for i, v in enumerate(hold["history"], 1):
                require(i <= v["at"] < i+.5 and hold["engine"] >= abs(v["engine"]) and
                        hold["tail"] >= abs(v["tail"]) and hold["speed"] >= v["speed"] >= 0, key + " track")
                if i >= 10:
                    require(v["speed"] <= hold["lateSpeed"], key + " late speed")
            require(row["brake"]["settled"] == row["passed"] and (
                row["stage"]=="complete" if row["passed"] else row["stage"]=="brake" and
                "still moving after 12 s" in row["error"]), key + " brake result")
            pair[tag] = row
        a, b = pair[OLD], pair[NEW]
        require(a["probes"] == b["probes"], key + " mismatched probes")
        speed = near(a["curve"]["speed"], b["curve"]["speed"], 28.8, .85)
        stop = all(near(a["brake"][k], b["brake"][k], 28.8) for k in ("speed", "tailSpeed"))
        result[key] = ((a, b), speed, stop)
    return result


def report(groups):
    lines = [
        "# Passenger trains on the downhill straight", "",
        "No. 90 collected the cars one by one, then pulled through the same bend at notch four. "
        "The server commanded zero speed after the rear cleared the curve. It selected neutral after "
        "all car bodies and the engine remained below 0.4 studs/s along the track for 0.4 seconds, "
        "or after the 12-second limit. Both versions ran on the same 0.25° descent without occupants.", "",
        "## Higher approach speed", "",
        "Each row is one original → converted pair. Motion combines vertical and sideways speed at the "
        "car probes in studs/s RMS. The stop columns show maximum forward travel in studs from the zero "
        "command. Motion requires speeds within 3% of each other, reaching at least 85% of the 28.8 studs/s "
        "target. Engine and rear speeds for the stopping comparison use 3% and 80%. "
        "A dash indicates unmatched speeds.", "",
        "| Train | Speed on bend | Motion | Change | Engine stop | Rear stop | Settled in 12 s |",
        "|---|---:|---:|---:|---:|---:|---:|"]
    hold_lines = []
    for key, (title, n, _) in ROSTER.items():
        pair, moving, stopping = groups[key]
        def values(group, field):
            return tuple(v[group][field] for v in pair)
        motion = values("curve", "rider") if moving else None
        engine = values("brake", "engineStuds") if stopping else None
        tail = values("brake", "tailStuds") if stopping else None
        status = " → ".join("Yes" if r["passed"] else "No" for r in pair)
        lines.append(f"| {title} × {n} | {fmt(values('curve','speed'))} | {fmt(motion,3)} | {change(motion)} | "
                     f"{fmt(engine)} | {fmt(tail)} | {status} |")
        hold_lines.append(f"| {title} | {fmt(values('hold','engine'),3)} | {fmt(values('hold','tail'),3)} | "
                          f"{fmt(values('hold','lateSpeed'),3)} | {fmt(values('hold','quietEnd'))} |")
    lines.extend(["", "## Fifteen more seconds in neutral", "",
                  "Observation begins 0.6 seconds after selecting neutral. The engine and rear columns use the "
                  "largest absolute movement along the track from that point, in studs. Late speed uses the "
                  "fastest car body or engine along the rails in the last five seconds. Quiet time is the "
                  "uninterrupted time below 0.4 studs/s at the end of the sample. All links remained in place.",
                  "", "| Train | Engine movement | Rear movement | Late speed, studs/s | Quiet time at end, s |",
                  "|---|---:|---:|---:|---:|", *hold_lines, "",
                  "These observations include slack and any continued settling. A short test of a coupled "
                  "train under zero power on one grade cannot establish how a detached car would behave "
                  "or whether a parked train stays still indefinitely.", "",
                  "[Raw observations](../../benchmarks/mesh/grade.json) · "
                  "[Fixture](../../benchmarks/mesh/LongConsistRide.luau) · "
                  "[Normal speed](CONTACT-RIDES.md) · [Uncoupled cars](COAST.md)", ""])
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    readings = validate(json.loads(FILE.read_bytes()))
    text = report(readings)
    output = OUT / "GRADE.md"
    if args.check:
        require(output.read_text(encoding="utf-8") == text, "Stale grade results")
    else:
        output.write_bytes(text.encode("utf-8"))
    print(f"Checked {len(readings)*2} downhill stops.")
