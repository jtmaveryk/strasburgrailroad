"""Check the occupied cab and crossing tests from a private Studio Play session."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh"
OUT = ROOT / "performance" / "mesh" / "CONTROLS.md"


def check(value, reason):
    if not value:
        raise ValueError(reason)


def report(runs, gates):
    lines = [
        "# Driver controls and warning signals", "",
        "A single Studio player boarded a cab. Each run requested one notch in forward, cut power, "
        "requested one notch in reverse and cut power again. The driver then left the seat. "
        "The control method is listed for each run. Speeds are single server observations in studs/s "
        "about 1.7 seconds after the command. Forward and reverse are signed world X speeds. "
        "The two stop columns give total speed. The measurements include network ownership handoff.", "",
        "| Cab | Model | Input | Owner | Forward | Cut | Reverse | Idle | Reset on exit |",
        "| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |",
    ]
    seen = set()
    for run in runs:
        seat = run["seat"]
        code = seat["id"]
        source = seat["source"]
        seen.add((code, source))
        check("error" not in run and not seat["anchored"], code + " invalid seating")
        check(run["gui"]["caption"] == seat["caption"] and run["gui"]["seat"] == seat["seat"], code + " GUI")
        check(set(run["gui"]["controls"]) == {"RevUp", "RevDn", "ThrUp", "ThrDn"}, code + " controls")
        check(run["input"] in ("buttons", "client packet"), "Input method")
        for step in ("forward", "brake", "reverse", "idle", "exit"):
            status = run[step]
            check(status["id"] == code and status["source"] == source, "Mixed models")
            check(status["occupied"] and status["hasPanel"] and status["secure"], code + " seat or support")
        forward, brake, reverse, idle, exit_row = (run[k] for k in ("forward", "brake", "reverse", "idle", "exit"))
        check(forward["throttle"] == 1 and reverse["throttle"] == -1, code + " reverser")
        check(abs(forward["maxSpeed"] - seat["maxSpeed"]/8) < .01 and
              abs(reverse["maxSpeed"] - seat["maxSpeed"]/8) < .01, code + " throttle")
        check(brake["maxSpeed"] == idle["maxSpeed"] == idle["throttle"] == 0, code + " idle")
        meter, after = run["meter"], run["after"]
        check(meter["panel"] and meter["sitting"] and meter["speed"] > .65 and
              abs(meter["needle"]-meter["expected"]) <= 4, code + " speedometer")
        check(not after["panel"] and not after["sitting"] and after["avatar"] and after["type"] == "Custom",
              code + " camera and panel")
        check(exit_row["cleaned"] and exit_row["reset"] and exit_row["cleared"], code + " exit")
        check(forward["velocityX"] * reverse["velocityX"] < 0, code + " direction")
        check(min(abs(forward["velocityX"]), abs(reverse["velocityX"])) > .65, code + " no movement")
        ab = "Original" if source == "RideOriginals" else "Converted"
        owner = "/".join(dict.fromkeys([forward["owner"], reverse["owner"]]))
        lines.append(f"| {seat['name']} | {ab} | {run['input']} | {owner} | {forward['velocityX']:.2f} | "
                     f"{brake['speed']:.2f} | {reverse['velocityX']:.2f} | {idle['speed']:.2f} | Yes |")
    check({("stock-" + k, label) for k in ("003", "041", "049", "053", "083")
           for label in ("RideOriginals", "RailroadStock")} == seen and len(runs) == 10,
          "Incomplete set of cab designs")
    lines += ["", "Reset means that the panel was cleared, the player left the seat, proxy speed and "
              "direction returned to zero, and the test train was removed from the registry. The view "
              "returned to the player's humanoid and the speedometer during travel matched the speed "
              "reading within four degrees in every run. [Keyboard tests](KEYBOARD.md) cover H and B. The powered "
              "survey of all 69 locomotives used server commands. Only the rows above represent occupied cabs.", "",
              "## Grade crossing", "",
              "No. 90 reversed along the main line across the eastern approach sensor near X = −8,854. The "
              "sensor responded to actual train parts. The test observed the crossing controller through "
              "the pass and removed the train after stopping. Each controller changed state exactly twice.", "",
              "| No. 90 | Touch events | Warning active through pass | Release after removal |",
              "| --- | ---: | --- | ---: |"]
    check(len(gates) == 2 and {v["library"] for v in gates} == {"RideOriginals", "RailroadStock"}, "Missing gate run")
    for v in gates:
        check(all(v[k] for k in ("passed", "cleaned", "open", "crossed", "after")), "Crossing state")
        check(v["touches"] > 0 and v["edgeCount"] == 2 and 9.5 <= v["releaseSec"] < 14, "Signal timing")
        ab = "Original" if v["library"] == "RideOriginals" else "Converted"
        lines.append(f"| {ab} | {v['touches']} | Yes | {v['releaseSec']:.2f} s |")
    lines += ["", "This checks one crossing controller and its clearance delay. The test did not measure "
              "the gate arm angle or simulate simultaneous traffic on multiple tracks.", "",
              "[Cab runs](../../benchmarks/mesh/cab-runs.json) · [Crossing runs](../../benchmarks/mesh/crossing-pass.json) · "
              "[All locomotive tests](TRACTION.md) · [Project guide](../../benchmarks/mesh/README.md)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    result = report(json.loads((RAW/"cab-runs.json").read_bytes()), json.loads((RAW/"crossing-pass.json").read_bytes()))
    if args.check:
        check(result == OUT.read_text(encoding="utf-8"), "Stale cab report")
    else:
        OUT.write_text(result, encoding="utf-8")
    print("Driver inputs, exit and crossing response verified.")
