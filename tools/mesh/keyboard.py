"""Check keyboard coverage against the train inventory and actual Studio inputs."""
import argparse
from collections import Counter
import csv
import io
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "benchmarks" / "mesh"
OUT = ROOT / "performance" / "mesh"


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def coverage(data, batches):
    roster = {v["id"]: v for v in data["inventory"] if v["active"]}
    tracks = {v["id"]: v for v in data["sounds"]}
    actual = {v["id"]: v for batch in batches for v in batch["rows"] if v["cabs"]}
    check(len(roster) == 69 and roster.keys() == tracks.keys() == actual.keys(), "Missing cab")
    result = {}
    for code in sorted(roster):
        record = roster[code]
        check(len(record["seats"]) == 1 and record["seats"][0]["cab"], code + " seat")
        seat = record["seats"][0]
        check(seat["control"] and tracks[code]["controller"] == "RemoteEvent", code + " controller")
        steam = any(item.get("enabled") and item["key"] == "Whistle" for item in seat["keys"])
        # Roblox encodes a Luau table without entries as an empty JSON array.
        audio = {} if seat["audio"] == [] else seat["audio"]
        check(isinstance(audio, dict), code + " audio")
        horn = any(k.startswith("Horn") and v for k, v in audio.items())
        bell = any(k.startswith("Bell") and v for k, v in audio.items())
        mechanical = bool(record["switches"] and record.get("bellLoop"))
        h = "Whistle" if steam else "Horn" if horn else None
        b = "Switch" if mechanical else "Bell" if bell else None
        check((actual[code].get("keyH"), actual[code].get("keyB")) == (h, b), code + " wrong installed action")
        check(len(tracks[code]["switches"]) == record["switches"], code + " switch")
        if mechanical:
            top, = tracks[code]["switches"]
            check(top["trigger"] and top["loop"] and not top["state"] and not top["which"], code + " initial bell")
        result[code] = (record["name"], h, b)
    check(Counter(h for _, h, _ in result.values()) == {"Whistle": 65, "Horn": 4}, "H coverage")
    check(Counter(b for _, _, b in result.values()) == {"Switch": 56, "Bell": 9, None: 4}, "B coverage")
    return result


def verify_actions(examples, catalog):
    def state(obs, code, h_on, b_on):
        _, h, b = catalog[code]
        check(obs["id"] == code and (obs.get("whistle"), obs.get("bell")) == (h, b), code + " binding")
        steam, horn = h_on and h == "Whistle", h_on and h == "Horn"
        check(obs["steam"] == steam and (obs["fx"] > 0) == steam and (obs["horns"] > 0) == horn, code + " H")
        check((obs["loops"] > 0) == (b_on and b == "Switch") and
              (obs["bells"] > 0) == (b_on and b == "Bell"), code + " bell sound")
        if b == "Switch":
            check(all(obs[k] == b_on for k in ("switch", "top", "clanger")), code + " bell mechanism")
        check(obs["proxySpeed"] == 0 and not dict(obs["events"]).get("Power"), code + " unintended throttle")

    check(set(examples) == {"stock-083", "stock-001", "stock-041", "stock-053", "stock-057"}, "Driver samples")
    for code, trial in examples.items():
        name, h, b = catalog[code]
        check(trial["seat"]["name"] == name and trial["seat"]["source"] == "RailroadStock", code + " catalog")
        check(trial["ready"].get("H") == h and trial["ready"].get("B") == b, code + " replication")
        check(trial["exit"]["cleaned"] and trial["exit"]["cleared"] and trial["exit"]["reset"], code + " cleanup")
        for step, key, ring in (("idle", False, False), ("active", True, True), ("ringing", False, True),
                                ("off", False, False), ("beforeLeave", True, True), ("left", False, False),
                                ("empty", False, False)):
            obs = trial[step]
            state(obs, code, key, ring)
            check(obs["occupied"] == obs["panel"] == (step not in ("left", "empty")), code + " driver")
        events = trial["off"]["events"]
        check(events["Hold"] == events["Release"] == 1 and events.get("B", 0) == (2 if b else 0), code + " input count")
        if code in ("stock-083", "stock-053"):
            typing = trial["typing"]
            state(typing["Before"], code, True, False)
            for step in ("Focus", "Typed"):
                state(typing[step], code, False, False)
            check(typing["Box"]["focus"] and typing["End"]["typed"] and typing["End"]["focus"]
                  and typing["End"]["cleared"] and typing["Typed"]["events"] == typing["Focus"]["events"],
                  code + " typing")
    sample = examples["stock-083"]
    check(len(sample["mixed"]) == 6, "Whistle overlap count")
    for obs, sounding in zip(sample["mixed"], (True, True, True, False, True, False)):
        state(obs, "stock-083", sounding, False)
    for k in ("Hold", "B"):
        check(sample["empty"]["events"][k] == sample["left"]["events"][k] + 1, "Unoccupied check " + k)


def render(catalog, examples):
    lines = [
        "# PC cab keys", "",
        "While driving, hold **H** for the whistle and release to stop. On the four engines with a horn "
        "and no steam whistle, H operates the horn. Press **B** to start an equipped bell and press it "
        "again to stop it. The original controls still work. Whistle samples keep their original duration "
        "and loop settings.", "",
        "The server registered H for 65 steam whistles and four horns. B operates 56 mechanical bell switches "
        "and nine sound-based bells. Four models have only muted bell references. The [equipment list](keyboard.csv) "
        "matches the key assignments observed after spawning each of the 69 locomotives.", "",
        "## Occupied driver trials", "",
        "The Studio keyboard sent H down, B, H up and B. We checked each resulting sound state, any "
        "whistle particles and both swing scripts where fitted. The test then activated the controls "
        "again and dismounted the player. The throttle stayed at zero.", "",
        "| Train | H | B | Stopped on exit |", "|---|---|---|---|",
    ]
    sheet = io.StringIO(newline="")
    writer = csv.writer(sheet, lineterminator="\n")
    writer.writerow(["stockId", "model", "hold_H", "toggle_B", "occupied_test"])
    for code, (name, h, b) in catalog.items():
        desc = {None: "Unavailable", "Switch": "Swinging bell", "Bell": "Bell sound"}[b]
        writer.writerow([code, name, h or "", desc, code in examples])
        if code in examples:
            lines.append(f"| {code} · {name} | {h} | {desc} | Yes |")
    lines += [
        "", "With No. 90, pressing the button and H together kept the whistle active until both were "
        "released in either order. The vacant cab received two test requests and ignored them. "
        "In No. 90 and PRR 9331 a local text box took focus while H was held. The sound stopped, "
        "the field accepted hb and neither key sent another cab command. No chat message was sent.", "",
        "The inspection checked Studio playback state, volume settings, emitters and bell motion commands. "
        "Hearing the sound on another device depends on the asset and the listener. No muted ID was restored.", "",
        "[Keys while driving](KEYS-MOVING.md) · "
        "[Driver test data](../../benchmarks/mesh/keyboard.json) · [Server checks](../../benchmarks/mesh/SignalCheck.luau) · "
        "[Key listener](../../src/StockKeys.client.luau) · [Cab controller](../../src/StockControls.luau)", ""]
    return {"KEYBOARD.md": "\n".join(lines), "keyboard.csv": sheet.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    data = json.loads((RAW / "keyboard.json").read_bytes())
    tests = json.loads((RAW / "spawn-repeats.json").read_bytes())
    roster = coverage(data, tests["reversed"])
    verify_actions(data["runs"], roster)
    for name, value in render(roster, data["runs"]).items():
        if args.check:
            check((OUT / name).read_text(encoding="utf-8") == value, name + " stale")
        else:
            (OUT / name).write_bytes(value.encode("utf-8"))
    print(f"Verified keyboard assignments on {len(roster)} engines and {len(data['runs'])} occupied keyboard tests.")
