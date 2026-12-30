"""Compare physical pickup tests, both orders on ten sets and initial contact tests on four."""
import argparse
from collections import Counter
import json
from pathlib import Path
import runpy
from statistics import mean

extra = runpy.run_path(str(Path(__file__).with_name("additional.py")))
OLD, NEW, OUT, fmt, change, near, require = (extra[k] for k in ("OLD", "NEW", "OUT", "fmt", "change", "near", "require"))
RAW = extra["RAW"].with_name("contact-rides.json")
PRIMARY = {k: (name, n) for k, (name, n, _) in extra["_rides"]["NAMES"].items()}
SETS = {**PRIMARY, **extra["SETS"]}


def inspect(sequence, order, names):
    require(len(sequence) == len(names) and {t["id"] for t in sequence} == set(names), "Pickup coverage")
    for t in sequence:
        key = t["id"]
        require(t["pickupAll"] and not t.get("candidate") and
                tuple(r["catalog"] for r in t["rows"]) == order, key + " wrong pickup configuration")
        for r in t["rows"]:
            require(not r.get("mounts") and not r.get("candidate"), key + " disposable adjustment")
            if r["stage"] in ("complete", "brake"):
                require(len(r["pickups"]) == names[key][1] and r["linksAtStop"] == names[key][1],
                        key + " missing physical connection")
        if all(r["stage"] in ("complete", "brake") for r in t["rows"]):
            require(t["rows"][0]["probes"] == t["rows"][1]["probes"], key + " incompatible measurements")
    phase = "original first" if order[0] == OLD else "converted first"
    return list(extra["inspect"](sequence, phase, names))


def collect(first, second):
    rows = inspect(first["installed"], (NEW, OLD), extra["SETS"]) + inspect(second, (OLD, NEW), SETS)
    counts = Counter((v["id"], v["catalog"]) for v in rows)
    result = {}
    for key in SETS:
        n = 1 if key in PRIMARY else 2
        left, right = [[r for r in rows if r["id"] == key and r["catalog"] == c] for c in (OLD, NEW)]
        require(counts[key, OLD] == counts[key, NEW] == n, key + " duplicate trial")
        matches, stops = [], []
        for a, b in zip(left, right):
            require(a["phase"] == b["phase"], key + " mismatched order")
            reached = "speed" in a and "speed" in b
            same = reached and near(a["speed"], b["speed"], 21.6, .85)
            stop = reached and all(near(a[k], b[k], 21.6) for k in ("stop_speed", "tail_speed"))
            for record in (a, b):
                record.update(speed_match=same, brake_match=stop)
            if same:
                matches.append((a, b))
            if stop:
                stops.append((a, b))
        result[key] = dict(left=left, right=right, matches=matches, stops=stops, count=n)
    return rows, result


def both(pairs, field):
    if not pairs:
        return None
    return tuple(mean(pair[i][field] for pair in pairs) for i in (0, 1))


def report(rows, results):
    throughput = sum("speed" in v for v in rows)
    tests = len(rows)
    total = sum(v["cars"] for v in rows if "speed" in v)
    lines = [
        "# Pickup by contact across all 14 car sets", "",
        "No. 90 backed onto separate cars on the approach to the bend. The existing touch events and "
        "ropes made the connections. The train then pulled away at notch three. The fixture checked the "
        "links, wheel positions and motion of each car until the train stopped or the 12-second stop "
        "window expired.", "",
        f"{throughput} of {tests} runs completed the bend and retained all connections through the "
        f"stop check. That covers {total} car pickups. "
        f"{sum(r['passed'] for r in rows)} runs also settled within the stop window.", "",
        "The Half Hourly, Hourly, Pennsylvania and hopper sets each have one new pair here. The cars in "
        "[their earlier tests](RIDES.md) began linked. The other ten sets each have two contact pairs. "
        "One runs the converted train first and the other runs the original first. The "
        "[earlier ten comparisons](ADDITIONAL.md) form half of those trials.", "",
        "## Motion on the bend", "",
        "Within a pair both trains must reach 85% of 21.6 studs/s and match speeds within 3%. "
        "The table averages qualifying runs for each build. Motion is combined sideways and vertical "
        "velocity in studs/s RMS at the car probes. The two order columns let you see whether the "
        "motion change repeated. A dash means a run was absent or outside tolerance.", "",
        "| Set | Pairs used | Speed | Motion | Change | Converted first | Original first | Physics, ms |",
        "|---|---:|---:|---:|---:|---:|---:|---:|"]
    for key, t in results.items():
        m = t["matches"]
        take = lambda field: both(m, field)
        effects = {pair[0]["phase"]: change(both([pair], "motion")) for pair in m}
        lines.append(f"| {SETS[key][0]} | {len(m)}/{t['count']} | {fmt(take('speed'))} | "
                     f"{fmt(take('motion'), 3)} | {change(take('motion'))} | {effects.get('converted first','—')} | "
                     f"{effects.get('original first','—')} | {fmt(take('median_physics_ms'), 3)} |")
    if all(t["matches"] for t in results.values()):
        physics = [both(t["matches"], "median_physics_ms") for t in results.values()]
        total = tuple(mean(pair[i] for pair in physics) for i in (0, 1))
        lines += ["", f"Across all {len(physics)} sets with equal weight, mean server physics time was "
                  f"{fmt(total,3)} ms ({change(total)}). This averages the trial medians "
                  "within each set before comparing the two fleets."]
    lines += [
        "", "## Connection and braking", "",
        "The gap is the greatest separation of paired attachment points recorded on a run, averaged "
        "across complete pairs. Stopping distance is the greatest forward travel in studs after "
        "commanding zero. At the instant of that command, engine and rear speeds must each reach "
        "80% of target and agree within 3% between builds. Only the two distance columns use that filter.", "",
        "| Set | Cars | Max gap | Matched stops | Engine | Rear | Settled |",
        "|---|---:|---:|---:|---:|---:|---:|"]
    for key, t in results.items():
        stops = t["stops"]
        succeeded = " → ".join(f"{sum(v['passed'] for v in t[k])}/{t['count']}" for k in ("left", "right"))
        reached = [(a, b) for a, b in zip(t["left"], t["right"]) if "speed" in a and "speed" in b]
        lines.append(f"| {SETS[key][0]} | {SETS[key][1]} | {fmt(both(reached,'maximum_gap'),3)} | "
                     f"{len(stops)}/{t['count']} | {fmt(both(stops,'engine_stop'))} | "
                     f"{fmt(both(stops,'tail_stop'))} | {succeeded} |")
    if throughput < tests or any(not r["passed"] for r in rows):
        lines += ["", "## Exceptions", ""]
        for r in rows:
            if not r["passed"]:
                lines.append(f"- {r['id']} · {r['phase']} · {r['catalog']} · {r['stage']} · {r['error'].splitlines()[0]}")
    lines += [
        "", "These are small samples from one bend and one approach speed. Pickup slack, wheel position "
        "and timing change from run to run. The server owned the empty stock. The Paradise sets were "
        "leveled on test copies only. The [occupied tests](PASSENGERS-FINAL.md) use the local player.", "",
        "[All runs](contact-rides.csv) · [Original first](../../benchmarks/mesh/contact-rides.json) · "
        "[Converted first](../../benchmarks/mesh/extended-rides.json) · "
        "[Test script](../../benchmarks/mesh/LongConsistRide.luau)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rows, measurements = collect(json.loads(extra["RAW"].read_bytes()), json.loads(RAW.read_bytes()))
    for name, data in (("CONTACT-RIDES.md", report(rows, measurements)),
                       ("contact-rides.csv", extra["spreadsheet"](rows))):
        path = OUT / name
        if args.check:
            require(path.read_text(encoding="utf-8") == data, name + " needs rebuilding")
        else:
            path.write_bytes(data.encode("utf-8"))
    print(f"Checked {len(rows)} contact runs on {len(measurements)} sets.")
