"""Check PC cab inputs against the occupied, moving controller and normal drive GUI."""
import argparse
import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "performance" / "mesh"
RAW = OUT.parents[1] / "benchmarks" / "mesh" / "keys-moving.json"


def require(value, message):
    if not value:
        raise ValueError(message)


def validate(data):
    expected = {"stock-083": ("Whistle", "Switch"), "stock-041": ("Whistle", "Bell"),
                "stock-053": ("Horn", "Bell")}
    require(set(data) == set(expected), "Missing drive trial")
    comparisons = []
    for stock, (h, b) in expected.items():
        entry = data[stock]
        seat = entry["seat"]
        idle = entry["idle"]
        require(seat["id"] == stock and seat["source"] == "RailroadStock" and idle["occupied"] and
                idle["proxySpeed"] == 0 and idle["whistle"] == h and idle["bell"] == b, stock + " binding")
        for i, name in enumerate(("forward", "reverse"), 1):
            group = entry[name]
            start = group["run"]
            tag = stock + " " + name
            readings = []
            require(start["motors"] and math.isclose(start["proxySpeed"], seat["maxSpeed"]/8, rel_tol=1.e-5),
                    tag + " initial power")
            for phase, horn, ringing in (("run", False, False), ("both", True, True), ("bell", False, True),
                                         ("off", False, False), ("stopped", False, False)):
                obs = group[phase]
                require(obs["id"] == stock and obs["occupied"] and obs["panel"] and obs["owner"], tag + " driver")
                require(obs["whistle"] == h and obs["bell"] == b, tag + " signal bindings")
                require(obs["steam"] == (h == "Whistle" and horn) and (obs["fx"] > 0) == obs["steam"] and
                        (obs["horns"] > 0) == (h == "Horn" and horn), tag + " H state " + phase)
                require((obs["bells"] > 0) == (b == "Bell" and ringing) and
                        (obs["loops"] > 0) == (b == "Switch" and ringing), tag + " B state " + phase)
                if b == "Switch":
                    require(all(obs[key] == ringing for key in ("switch", "top", "clanger")), tag + " swing")
                if phase == "stopped":
                    require(obs["speed"] < .65 and obs["proxySpeed"] == 0, tag + " stop")
                    require(obs["events"]["Hold"] == obs["events"]["Release"] == i and
                            obs["events"]["B"] == 2*i, tag + " input count")
                    continue
                require(obs["direction"] == (1 if i == 1 else -1) and obs["proxySpeed"] == start["proxySpeed"]
                        and obs["motors"] == start["motors"], tag + " motor setting " + phase)
                require(obs["events"]["Power"] == start["events"]["Power"], tag + " power packet " + phase)
                require(obs["velocity"] * obs["direction"] > .65, tag + " did not move " + phase)
                readings.append(obs["velocity"])
            comparisons.append((seat["name"], name, h, b, readings, group["stopped"]["speed"]))
        require(all(entry["exit"][key] for key in ("cleared", "cleaned", "reset")) and
                entry["after"]["avatar"] and not entry["after"]["sitting"] and not entry["after"]["panel"],
                stock + " cab release")
    return comparisons


def report(rows):
    lines = [
        "# H and B while driving", "",
        "The Studio driver selected forward with the cab buttons and applied one notch of power. "
        "While moving, the driver held H, tapped B, released H, tapped B again and reduced power to zero "
        "with the cab button. The same sequence ran in reverse before dismounting.", "",
        "Each row shows signed speed along the track at the first four checks in studs/s. "
        "The last column shows remaining speed after the stop. "
        "The train can still be accelerating during the first reading.", "",
        "| Locomotive | Direction | Start | H and bell | Bell only | Both off | Stopped |",
        "|---|---|---:|---:|---:|---:|---:|"]
    for loco, direction, _, _, readings, stop in rows:
        numbers = " | ".join(f"{value:.2f}" for value in [*readings, stop])
        lines.append(f"| {loco} | {direction.title()} | {numbers} |")
    lines += [
        "", "All six runs retained their direction, target speed, drive motor commands and player ownership. "
        "The H and B events sent no power packets. The server observed the expected whistle or horn, bell "
        "and any fitted whistle particles and swing commands. The driver dismounted cleanly in each cab.", "",
        "These runs use one local driver. They verify the reported control and playback states. "
        "They cannot establish audio quality or sound levels on another device.", "",
        "[Keyboard coverage](KEYBOARD.md) · [Raw observations](../../benchmarks/mesh/keys-moving.json) · "
        "[Instrument check](../../benchmarks/mesh/MovingSignal.luau) · [Cab buttons](../../benchmarks/mesh/CabPanel.luau)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rows = validate(json.loads(RAW.read_bytes()))
    path = OUT / "KEYS-MOVING.md"
    body = report(rows)
    if args.check:
        require(path.read_text(encoding="utf-8") == body, "Moving cab report needs rebuilding")
    else:
        path.write_bytes(body.encode("utf-8"))
    print(f"Verified {len(rows)} moving keyboard trials.")
