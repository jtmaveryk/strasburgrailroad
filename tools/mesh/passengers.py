"""Check the seat, camera, route and controls, then summarize the occupied train tests."""
import argparse
import csv
import io
import json
import math
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh" / "passengers.json"
OUTPUT = ROOT / "performance" / "mesh"
TRAINS = {"026": ("Cherry Crest", 7), "029": ("Walnut Hollow", 9)}
TYPES = {"A": "RideOriginals", "B": "RailroadStock"}


def require(test, text):
    if not test:
        raise ValueError(text)


def view_angle(x, y):
    dot = sum(a * b for a, b in zip(x, y))
    return math.degrees(math.acos(max(-1, min(1, dot))))


def evaluate(pairs, auto=False):
    readings = []
    for number, pair in enumerate(pairs, 1):
        require(len(pair) == 2 and {v["variant"] for v in pair} == set(TYPES), "Need one of each")
        letter = "".join(v["variant"] for v in pair)
        code = pair[0]["id"]
        target, cars = TRAINS[code]
        start = len(readings)
        for sample in pair:
            variant = sample["variant"]
            main = sample["trial"]
            client = sample["client"]
            require(sample["id"] == code and main["id"] == "stock-" + code and main["cars"] == cars
                    and main["notch"] == 3 and len(main["rows"]) == 1 and not main.get("candidate"), "Wrong test")
            r = main["rows"][0]
            require(r["cleaned"] and (r["passed"] or r["stage"] == "brake"), "Unfinished ride")
            require(r["catalog"] == TYPES[variant] and r["carsThrough"] == r["linksAtStop"] == cars
                    and r["reachedSpeed"] and r["train"]["version"] == r["loco"]["version"] == int(variant == "B"),
                    "Invalid equipment or lost car")
            passenger = r["passenger"]
            require(target in passenger["coach"], "Wrong passenger")
            ownership = {}
            if auto:
                visits = r["ownership"]
                checks = visits["checks"]
                require(checks >= 10 and all(type(visits[k]) is int and 0 <= visits[k] <= checks
                        for k in ("engine", "passenger", "allCars", "changed")), "Missing ownership checks")
                ownership = dict(checks=checks, initial_server=passenger["serverOwned"],
                                 owner_changes=visits["changed"], **{k + "_pct": 100 * visits[k] / checks
                                 for k in ("engine", "passenger", "allCars")})
            else:
                require(passenger["serverOwned"] and "ownership" not in r, "Server did not retain the passenger")
            require(client["passed"] and client["live"] and client["seated"] and client["firstPerson"] >= .99
                    and client["mode"].endswith("LockFirstPerson") and client["cameraType"].endswith(".Custom")
                    and client["quality"].endswith("Level21") and client["fov"] == 70, "Invalid view or stale render data")
            v = client["motion"]
            require(v["frames"] >= 250 and v["seconds"] > 20 and math.isclose(v["frames"]/v["seconds"], v["fps"])
                    and 0 < v["p95"] <= v["peak"] and 0 <= v["over32"] <= v["frames"], "Frame counters")
            for key in ("tri", "draw"):
                lo, hi = client["range"][key]
                require(0 < lo < hi and lo <= v[key] <= hi, "Stale graphics")
            for key in ("camera", "seat", "avatar"):
                require(math.isfinite(v[key]) and v[key] > 0, "Bad displacement")
            readings.append(dict(pair=number, order=letter, id=main["id"], name=target, variant=variant,
                                 car=passenger["car"], seats=passenger["seats"], seatX=passenger["seatX"],
                                 seatY=passenger["seatY"], seatZ=passenger["seatZ"], viewport=client["viewport"],
                                 **v, **ownership, sim_speed=r["curve"]["speed"], sim_motion=r["curve"]["rider"],
                                 sim_physics_ms=r["server"]["physicsMedian"], settled=r["brake"]["settled"],
                                 links=r["linksAtStop"], max_head=client["maxHeadDistance"],
                                 engine_speed=r["brake"]["speed"], rear_speed=r["brake"]["tailSpeed"],
                                 engine_travel=r["brake"]["engineStuds"], rear_travel=r["brake"]["tailStuds"],
                                 stop_window=r["brake"]["seconds"]))
        a, b = readings[start:]
        require(a["viewport"] == b["viewport"] and a["car"] == b["car"] and a["seats"] == b["seats"],
                "Unmatched screen or seat")
        for key in ("seatX", "seatY", "seatZ"):
            require(abs(a[key] - b[key]) < .12, "Seat positions differ")
        for key in ("sim_speed", "speed"):
            require(min(a[key], b[key]) > .85 * 21.6 and abs(b[key]/a[key] - 1) <= .03, "Different speeds")
        for k in ("engine_travel", "rear_travel", "stop_window"):
            require(all(math.isfinite(v[k]) and v[k] >= 0 for v in (a, b)), k)
        old, new = sorted((a, b), key=lambda v: v["variant"])
        a["matched_stop"] = b["matched_stop"] = all(
            min(old[k], new[k]) >= 21.6 * .8 and abs(new[k] / old[k] - 1) <= .03
            for k in ("engine_speed", "rear_speed"))
        for key in ("viewLocal", "viewWorld"):
            angle = view_angle(*[s["client"][key] for s in pair])
            require(angle < 5, f"Unmatched {target} views by {angle:.2f} degrees")
            a[key + "_deg"] = b[key + "_deg"] = angle
    return readings


def report(rows, phase="passengers"):
    charts = [
        ("Client speed (studs/s)", "speed", 2), ("FPS", "fps", 2),
        ("95th percentile frame (ms)", "p95", 2), ("Worst frame (ms)", "peak", 2),
        ("Frames over 32 ms", "over32", 1), ("Scene triangles", "tri", 0),
        ("Draw calls", "draw", 0), ("Seat movement (studs RMS)", "seat", 5),
        ("Avatar movement (studs RMS)", "avatar", 5), ("Camera movement (studs RMS)", "camera", 5),
        ("Server car motion (studs/s RMS)", "sim_motion", 3),
        ("Server physics (ms)", "sim_physics_ms", 3)]
    lines = ["# Riding in the passenger cars", "",
             "A Studio player occupied the same ordinary seat in the two passenger sets. No. 90 picked up "
             "the linked cars and ran at notch three through the bend. The server retained network ownership. "
             "The client used the regular first-person camera, a 70° field of view and quality level 21. "
             "The measurements include scenery, the train and the avatar.", "",
             "## View from the seat", "",
             "Each number is the median of the runs for the named coach. Triangle counts, draw calls and "
             "speed use each run’s median. FPS divides recorded frames by elapsed frame time. The frame-time "
             "columns summarize the 95th percentile and worst frame within each run. The before and after "
             "views must agree within five degrees. The two train speeds must match within 3%.", ""]
    if phase != "passengers":
        auto = phase == "passengers-auto"
        lines[0] = "# Passenger recheck with " + ("automatic ownership" if auto else "server ownership")
        if auto:
            lines[2] = lines[2].replace("The server retained network ownership.",
                "At boarding, Roblox resumed automatic physics ownership of the engine and cars.")
        lines[3:3] = ["", "This series ran with the revised passenger script and staged coach registration. "
                     "[Earlier passenger tests](PASSENGERS.md) used the same geometry and weight distribution."]
    require({r["name"] for r in rows} == {x[0] for x in TRAINS.values()}, "Missing coach")
    for name, cars in TRAINS.values():
        choose = [r for r in rows if r["name"] == name]
        a = [r for r in choose if r["variant"] == "A"]
        b = [r for r in choose if r["variant"] == "B"]
        require(len(a) == len(b), "Incomplete data")
        seat = a[0]
        lines += [f"### {name}", "",
                  f"Car {seat['car']} of {cars}. {len(a)} paired comparisons, {sum(r['frames'] for r in choose):,} "
                  f"frames. Viewport {seat['viewport'].replace(', ', ' × ')}. Largest mean camera direction "
                  f"difference {max(r['viewWorld_deg'] for r in choose):.2f}°.", "",
                  "| Measurement | Original | Mesh build | Change |", "| --- | ---: | ---: | ---: |"]
        for label, key, places in charts:
            old = median(r[key] for r in a)
            new = median(r[key] for r in b)
            diff = f"{new / old - 1:+.1%}" if old else "—"
            if old and abs(new / old - 1) < .0005:
                diff = "0.0%"
            lines.append(f"| {label} | {old:,.{places}f} | {new:,.{places}f} | {diff} |")
        lines += [""]
    if phase == "passengers-auto":
        lines += ["## Who simulated the train", "",
                  "The fractions show how often the player owned the listed assemblies during server checks "
                  "on the trip. All cars counts a sample only when every car body belonged to that player. "
                  "The last column counts changes to the engine or car ownership pattern. One local player "
                  "rode the train. There was no competing driver on another device.", "",
                  "| Pair | Coach | Build | Checks | Engine | Seat | All cars | Changes |",
                  "|---|---|---|---:|---:|---:|---:|---:|"]
        for r in rows:
            build = "Original" if r["variant"] == "A" else "Converted"
            lines.append(f"| {r['pair']} | {r['name']} | {build} | {r['checks']} | "
                         f"{r['engine_pct']:.1f}% | {r['passenger_pct']:.1f}% | {r['allCars_pct']:.1f}% | "
                         f"{r['owner_changes']} |")
        lines += ["", "The server sees updates from client-owned assemblies. Its reported velocities, "
                  "physics time and sampling frequency can differ from the local simulation. Compare the "
                  "client's seat and camera motion within this group.", ""]
    lines += ["## Occupied stop checks", "",
              "Each row keeps the original in the left column even when the converted train ran first. "
              "Travel is the greatest displacement in studs after commanding zero speed, up to the end "
              "of the stop window. Travel comparisons require both ends to start within 3% between builds "
              "and at least 80% of target speed. A dash means the speeds did not match.", "",
              "| Pair | Seat | First run | Engine travel | Rear travel | Rear change | Settled |",
              "|---|---|---|---:|---:|---:|---:|"]
    for number in sorted({v["pair"] for v in rows}):
        a, b = sorted([v for v in rows if v["pair"] == number], key=lambda v: v["variant"])
        first = "Original" if a["order"] == "AB" else "Converted"
        def distance(field):
            return f"{a[field]:.3f} → {b[field]:.3f}" if a["matched_stop"] else "—"
        rear = f"{b['rear_travel'] - a['rear_travel']:+.3f}" if a["matched_stop"] else "—"
        closed = " → ".join("Yes" if r["settled"] else "No" for r in (a, b))
        lines.append(f"| {number} | {a['name']} | {first} | {distance('engine_travel')} | "
                     f"{distance('rear_travel')} | {rear} | {closed} |")
    lines.append("")
    stops = sum(not r["settled"] for r in rows)
    lines += ["## Reading the results", "",
              "For every client frame, the fixture measures the lateral and vertical offset from the local "
              "track center. It compares that offset with the midpoint between samples 125 milliseconds before "
              "and after it. The table gives the time-weighted root mean square of that difference. "
              "It is a short-term displacement in studs. Camera motion is influenced by camera behavior, "
              "avatar animation, network interpolation and frame timing. It cannot measure comfort directly.", "",
              "The server motion metric instead measures the combined sideways and vertical velocity at the car "
              "probes. Both measures exclude normal forward movement. Server physics includes other activity in "
              "the private Studio run. Results can differ with other drivers, passengers, devices or graphics settings.", "",
              f"All {len(rows)} occupied rides retained the passenger and all couplers through the bend. "
              f"{stops} runs did not settle inside the 12-second stop check. The rows include those runs "
              "because the motion window had already ended.", "",
              f"[Every ride]({phase}.csv) · [Raw runs](../../benchmarks/mesh/{phase}.json) · "
              "[Camera sampler](../../benchmarks/mesh/PassengerView.luau) · "
              "[Server fixture](../../benchmarks/mesh/PassengerRide.luau) · [Unoccupied rides](RIDES.md)", ""]
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--phase", choices=("passengers", "passengers-final", "passengers-auto"), default="passengers")
    args = parser.parse_args()
    phase = args.phase
    rows = evaluate(json.loads(RAW.with_name(phase+".json").read_bytes()), phase == "passengers-auto")
    out = io.StringIO()
    writer = csv.DictWriter(out, fieldnames=list(rows[0]), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    for path, data in [(phase+".csv", out.getvalue()), (phase.upper()+".md", report(rows, phase))]:
        f = OUTPUT / path
        if args.check:
            require(data == f.read_text(encoding="utf-8"), f"Stale {path}")
        else:
            f.write_text(data, encoding="utf-8")
    print(f"Checked {len(rows)} occupied train runs and {sum(v['frames'] for v in rows)} client frames.")


if __name__ == "__main__":
    main()
