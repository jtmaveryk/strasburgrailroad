"""Check individual H and B commands and playback on all 69 occupied locomotives."""
import argparse
from collections import Counter
import csv
import io
import json
from pathlib import Path
import runpy

keys = runpy.run_path(str(Path(__file__).with_name("keyboard.py")))
RAW, OUT, check = keys["RAW"], keys["OUT"], keys["check"]
FILE = RAW / "keys-fleet.json"
INSTRUMENTS = ("steam", "horn", "loop", "bell")


def setup():
    equipment = json.loads((RAW / "keyboard.json").read_bytes())
    runs = json.loads((RAW / "spawn-repeats.json").read_bytes())
    return keys["coverage"](equipment, runs["reversed"])


def verify_side(obs, client, code, h, b, loop_asset=None):
    tag = code + (" client " if client else " server ")
    check(obs["client"] is client and obs["id"] == code, tag + "observer identity")
    check(obs["H"] == h and obs.get("B") == b, tag + "bindings")
    check(obs["driver"] and obs["frames"] > 3, tag + "driver")
    check(obs["maxPower"] == obs["maxThrottle"] == 0, tag + "power request")
    expected = ["H", "B", "release", "B"] if client or b else ["H", "release"]
    check([r["key"] for r in obs["events"]] == expected, tag + "key sequence")
    times = [x["at"] for x in obs["events"]]
    check(all(a < z for a, z in zip(times, times[1:])) and times[-1] <= obs["ended"], tag + "event times")
    main = "steam" if h == "Whistle" else "horn"
    secondary = {"Switch": "loop", "Bell": "bell", None: None}[b]
    selected = {k for k in (main, secondary) if k}
    states = obs["transitions"]
    check(states and [r["at"] for r in states] == sorted(r["at"] for r in states), tag + "sample times")
    actual = []
    for s in states:
        check(not any(s[k] for k in INSTRUMENTS if k not in selected), tag + "unrequested sound")
        pair = (s[main] > 0, bool(secondary and s[secondary]))
        if not actual or actual[-1] != pair:
            actual.append(pair)
    want = [(False, False), (True, False)]
    if b:
        want.extend([(True, True), (False, True)])
    want.append((False, False))
    check(actual == want, tag + "playback transitions " + str(actual))
    check(any(s["fx"] and s["steam"] for s in states) == (main=="steam"), tag + "emitter")
    check(any(s["swing"] == 7 and s["loop"] for s in states) == (secondary=="loop"), tag + "swing")
    check(not any(s[k] for s in (states[0], states[-1]) for k in ("fx", "swing")), tag + "idle effects")
    # Some engines have spare bell loops. Only the one wired to the switch should play.
    active = []
    for rec in obs["tracks"]:
        if rec["tag"] not in selected or (
            rec["tag"] == "loop" and loop_asset and rec["asset"] != loop_asset
        ):
            check(not rec["played"], tag + "unwired audio")
            continue
        active.append(rec)
    if secondary == "loop":
        check(sum(r["tag"] == "loop" for r in active) == 1, tag + "wired loop")
    check({r["tag"] for r in active} == selected, tag + "selected tracks")
    check(all(r["played"] and r["asset"] and r["maxVolume"] > 0 for r in active), tag + "track playback")
    if client:
        check(all(r["loaded"] for r in active), tag + "not loaded")
        check(all(r["maxTime"] > 0 for r in active), tag + "stationary playhead")
    return dict(sources=sorted(r["asset"] for r in active), playing=len(active),
                commands=len(times), frames=obs["frames"], advancing=sum(r["maxTime"]>0 for r in active))


def validate(raw, catalog):
    equipment = json.loads((RAW / "keyboard.json").read_bytes())
    loops = {r["id"]: r["switches"][0]["sound"] for r in equipment["sounds"]
             if catalog[r["id"]][2] == "Switch"}
    check(all(loops.values()) and len(loops) == 56, "Missing bell switch source")
    ids = [r["server"]["id"] for r in raw]
    check(len(ids) == len(set(ids)) == 69 and set(ids) == set(catalog), "Incomplete occupied roster")
    results = []
    for run in raw:
        code = run["server"]["id"]
        name, h, b = catalog[code]
        seat = run["start"]["driver"]
        check((seat["id"], seat["name"], seat["source"]) == (code, name, "RailroadStock"), code + " driver")
        for side, init in ((True, run["ready"]), (False, run["start"]["observer"])):
            check(init["client"] is side and init["id"] == code and (init["H"], init.get("B")) == (h, b),
                  code + " initial controls")
        host, local = (verify_side(run[label], label == "client", code, h, b, loops.get(code))
                       for label in ("server", "client"))
        check(host["sources"] == local["sources"], code + " assets differ between server and client")
        end = run["exit"]
        check(end["id"] == code and end["source"] == "RailroadStock" and
              all(end[k] for k in ("occupied", "hasPanel", "secure", "reset", "cleared", "cleaned")),
              code + " cleanup")
        check(end["throttle"] == end["maxSpeed"] == 0, code + " throttle at end")
        results.append(dict(id=code, name=name.strip(), h=h, b=b or "Unavailable",
                            input_events=local["commands"], commands=host["commands"],
                            client_samples=local["frames"], server_samples=host["frames"],
                            client_playing=local["playing"], client_advancing=local["advancing"],
                            server_playing=host["playing"], sounds=" ".join(local["sources"])))
    return sorted(results, key=lambda r: r["id"])


def outputs(rows):
    sheet = io.StringIO(newline="")
    w = csv.DictWriter(sheet, fieldnames=rows[0].keys(), lineterminator="\n")
    w.writeheader()
    w.writerows(rows)
    total = lambda key: sum(r[key] for r in rows)
    h, b = (Counter(r[key] for r in rows) for key in ("h", "b"))
    sounds = len(set(token for row in rows for token in row["sounds"].split()))
    lines = [
        "# H and B in every occupied cab", "",
        f"I sat the Studio test player in all {len(rows)} selectable locomotives, one at a time. "
        "Each run used the production driver panel, controller and keyboard listener. "
        "I pressed H, tapped B, released H and tapped B again, with about 0.4 seconds between inputs. "
        "Both the driver and server recorded transitions independently.", "",
        f"- H started and stopped {h['Whistle']} whistles and {h['Horn']} horns.",
        f"- B started and stopped {b['Switch']} swinging bells and {b['Bell']} audio bells. "
        f"The {b['Unavailable']} cabs with muted bell references ignored B.",
        f"- The client recorded {total('input_events')} input events. The server received {total('commands')} "
        "signal commands and no throttle requests during the sequence. The missing B commands correspond to "
        "the muted bells.",
        f"- The client observed {total('client_playing')} loaded and playing signal sounds across {sounds} distinct "
        f"asset IDs. The playhead advanced on {total('client_advancing')} of those sounds.",
        "- Four PRR engines have an extra bell loop beside the one connected to the switch. "
        "Only the connected loop played on both sides. The check rejects unexpected playback.",
        "- All test copies released the seat, closed the panel, reset speed and left the registry.", "",
        "## How to interpret the tests", "",
        "The repeated tests routed just the local test copy’s signal sounds through a temporary muted group. "
        "The test used playback state, emitter activity, source volume and bell commands. It did not measure "
        "perceived loudness or sound quality on another player’s device. The observer removed the group when "
        "each run ended. No group or observer is needed in the game.", "",
        "See the [per-engine CSV](keys-fleet.csv) for all readings and the "
        "[raw events](../../benchmarks/mesh/keys-fleet.json) for timestamps. "
        "The [five detailed checks](KEYBOARD.md) also cover dismount, typing and overlap with the existing "
        "button controls. The [six moving tests](KEYS-MOVING.md) checked power in forward and reverse.", "",
        "[Observer](../../benchmarks/mesh/SignalSweep.luau) · [Setup](../../benchmarks/mesh/CabStart.luau) · "
        "[Cleanup](../../benchmarks/mesh/CabRead.luau) · [Train report](REPORT.md)", ""]
    return {"KEYS-FLEET.md": "\n".join(lines), "keys-fleet.csv": sheet.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    records = validate(json.loads(FILE.read_bytes()), setup())
    for name, value in outputs(records).items():
        if args.check:
            check((OUT / name).read_text(encoding="utf-8") == value, "Stale " + name)
        else:
            (OUT / name).write_bytes(value.encode("utf-8"))
    print(f"Checked signals in {len(records)} occupied locomotives.")
