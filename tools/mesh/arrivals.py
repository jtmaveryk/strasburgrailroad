"""Measure player and server frame intervals during a ten-train arrival in Studio."""
import argparse
import csv
import io
import json
import math
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"
RAW = ROOT / "benchmarks" / "mesh" / "arrivals.json"
A, B = "RideOriginals", "RailroadStock"
ORDER = (A, B, B, A)
NAMES = [
    "N&W Class J #611",
    "SRC 90 Present Day",
    "Hourly Coaches",
    "Half Hourly Coaches",
    "Santa Fe Coaches",
    "BoxCar Freight Set",
    "Mixed Freight Set",
    "Empty FlatCar Freight Set Paradise",
    "Mixed Freight Set Paradise",
    "FlatCar Freight Set Paradise"
]


def check(ok, message):
    if not ok:
        raise ValueError(message)


def intervals(us):
    """Summarize individual frame lengths, retaining the time spent in slow frames."""
    check(us and all(type(n) is int and n > 0 for n in us), "Invalid sample")
    raw = sorted(us)
    n = len(raw)
    return {
        "frames": n, "seconds": sum(raw) / 1e6, "fps": 1e6 * n / sum(raw),
        "p50": raw[math.ceil(.50 * n) - 1] / 1e3,
        "p95": raw[math.ceil(.95 * n) - 1] / 1e3,
        "p99": raw[math.ceil(.99 * n) - 1] / 1e3, "peak": raw[-1] / 1e3,
        "over32": sum(v > 32000 for v in raw),
        "over50": sum(v > 50000 for v in raw),
        "over100": sum(v > 100000 for v in raw),
        "long_ms": sum(v for v in raw if v > 32000) / 1e3,
    }


def combined(client, server):
    def merge(rows):
        return intervals([v for t in rows for v in t["us"]])
    data = merge(client)
    data.update({"server_" + k: v for k, v in merge(server).items()})
    data.update(create=mean(v["create"] for v in server), spawns=len(server))
    return data


def inspect(data, order=ORDER, extra_views=()):
    expected = tuple(order)
    check(expected in (ORDER, (B, A, A, B)) and tuple(t["server"]["catalog"] for t in data) == expected,
          "Unexpected arrival order")
    reference, ids = None, None
    rows, settled = [], []
    for i, sample in enumerate(data):
        server, client = sample["server"], sample["client"]
        check(sample["live"] and sample["removed"] == 10, "Incomplete live run or incomplete cleanup")
        meta = client["setup"]
        check(sample["info"] == meta and meta["streaming"] and meta["initial"]["tri"] > 0
              and meta["initial"]["draw"] > 0, "Incomplete setup")
        fixed = {k: v for k, v in meta.items() if k != "initial"}
        if reference is None:
            reference = fixed
        check(fixed == reference, "Different rendering conditions")
        starts = server["starts"]
        check(len(starts) == 10 and client["started"] < starts[0] and client["ended"] >= starts[-1] + 3.5,
              "Client trace misses an arrival")
        check(all(b-a >= 4.24 for a, b in zip(starts, starts[1:])), "Overlapping arrivals")
        check(all(t < starts[0] or t >= starts[-1]+3.5 for t in client.get("corrections", [])),
              "Camera correction during measurement")
        cs, ss = client["observations"], server["observations"]
        stock = sample["parked"]["stock"]
        for source in (cs, ss, stock):
            check([r["name"] for r in source] == NAMES, "Train roster changed")
        identity = {t["name"]: t["id"] for t in ss}
        if ids is None:
            ids = identity
        check(identity == ids and len(set(identity.values())) == len(NAMES), "Unexpected stock IDs")
        visible = {t["name"]: t for t in client["streamed"]}
        check(visible and len(visible) == len(client["streamed"]), "Missing or duplicated client models")
        for name, model in visible.items():
            check(identity[name] == model["id"] and model["mesh"] == int(expected[i] == B), "Unexpected local copy")
        appeared = {t["name"] for t in client["arrivals"]}
        check(set(visible) <= appeared <= set(NAMES), "Unexpected root arrival")
        for j, (local, host) in enumerate(zip(cs, ss)):
            timing = combined([local], [host])
            check(3 < timing["seconds"] < 4 and 3 < timing["server_seconds"] < 4, "Short or overlong window")
            check(local["draw"] > 0 and local["tri"] > 0 and local["cpu"] > 0 and host["create"] > 0,
                  "Missing frame or spawn counters")
            rows.append(dict(run=i+1, catalog=expected[i], position=j+1, name=host["name"], id=host["id"],
                             appeared=host["name"] in appeared, resident=host["name"] in visible,
                             tri=local["tri"], draw=local["draw"], cpu=local["cpu"], gpu=local["gpu"],
                             physics=host["physics"], physics95=host["physics95"],
                             heartbeat95=host["heartbeat95"], **timing))
        views = {v["view"]: v for v in sample["view"]}
        check(set(views) == {"yard", "engines"} | set(extra_views) and len({v["tri"] for v in views.values()}) == len(views)
              and all(v["fps"] > 0 and v["draw"] > 0 and v["tri"] > 0 for v in views.values()),
              "Inconsistent settled render counters")
        settled.append(dict(run=i+1, catalog=expected[i], tri=views["yard"]["tri"], draw=views["yard"]["draw"],
                            fps=views["yard"]["fps"], p95=views["yard"]["p95"], peak=views["yard"]["peak"],
                            physics=sample["parked"]["physics"], resident=len(visible),
                            parts=sum(item["parts"] for item in stock)))
    return rows, settled


def groups(data):
    """Match first and reverse-order runs. Keep actual timings for each position."""
    out = []
    for catalog in (A, B):
        side = [r for r in data if r["server"]["catalog"] == catalog]
        def pool(runs, keep):
            def take(who):
                return [row for r in runs for row in r[who]["observations"] if keep(row["name"])]
            return combined(take("client"), take("server"))
        values = {"All 20 windows": pool(side, lambda _: True)}
        for run, label in zip(side, ("Original first", "Converted first")):
            values[label] = pool([run], lambda _: True)
        for name in NAMES:
            values[name] = pool(side, lambda n: n == name)
        out.append(values)
    return out


def report(data, rows, settled):
    left, right = groups(data)
    fields = (("frames", "Client frames", 0), ("seconds", "Client duration, s", 2),
              ("fps", "Client FPS", 2), ("p95", "Client p95, ms", 2),
              ("p99", "Client p99, ms", 2), ("peak", "Longest client frame, ms", 2),
              ("over32", "Client frames over 32 ms", 0), ("over50", "Client frames over 50 ms", 0),
              ("over100", "Client frames over 100 ms", 0), ("long_ms", "Time in client frames over 32 ms, ms", 1),
              ("server_p95", "Server interval p95, ms", 2), ("server_p99", "Server interval p99, ms", 2),
              ("server_peak", "Longest server interval, ms", 2), ("server_over32", "Server intervals over 32 ms", 0),
              ("server_over50", "Server intervals over 50 ms", 0), ("server_over100", "Server intervals over 100 ms", 0),
              ("create", "Mean factory time, ms", 1))
    meta = data[0]["info"]
    lines = [
        "# Frame delays when trains arrive", "",
        "I placed the camera above the yard and recorded the time between frames while the server "
        "spawned ten trains. Then I removed the trains and repeated the same sequence. "
        "The original fleet ran first and last, with two converted fleets in the middle. "
        "All four runs used the same Studio session, map, spawn code and camera.", "",
        f"The viewport was {meta['viewport'].replace(', ', ' × ')} at {meta['quality'].split('.')[-1]}, "
        f"with a {meta['fov']:g}° field of view and streaming enabled. Each reading spans 3.5 seconds "
        "from the start of the factory call. Calls were at least 4.25 seconds apart. "
        "The client used its estimate of server time. Frames are assigned by their end time, so "
        "a frame at either boundary can move into or out of the reading.", "",
        "## All arrivals", "",
        "Each column combines 20 windows. FPS uses frame count divided by elapsed frame time. "
        "Counts include only frames strictly over the threshold. Time in slow frames includes "
        "their full duration. Percentiles use the nearest rank in the combined sample.", "",
        "| Measurement | Part-built | Converted | Change |", "|---|---:|---:|---:|"]
    for key, label, digits in fields:
        a, b = left["All 20 windows"][key], right["All 20 windows"][key]
        delta = f"{100*(b/a-1):+.1f}%" if a else "—"
        lines.append(f"| {label} | {a:,.{digits}f} | {b:,.{digits}f} | {delta} |")
    lines.extend(["", "## Test order and individual arrivals", "",
                  "Each order row covers ten calls per version. Each named row pools that step from two "
                  "sequences per version. Conditions change along the row order because previously spawned "
                  "trains remain in the yard. An individual row includes the work of the rest of the scene. "
                  "The last column counts the trials where the client received the model root. A root can arrive even while the train’s geometry is outside the streamed area.",
                  "", "| Spawn | FPS | p99, ms | Worst, ms | Over 32 ms | Over 50 ms | Server over 32 ms | Root seen |",
                  "|---|---:|---:|---:|---:|---:|---:|---:|"])
    for name in list(left)[1:]:
        def pair(key, d=0):
            return f"{left[name][key]:.{d}f} → {right[name][key]:.{d}f}"
        seen = " → ".join(str(sum(r["appeared"] for r in rows if r["name"]==name and r["catalog"]==c))
                          for c in (A, B)) if name in NAMES else "—"
        lines.append(f"| {name} | {pair('fps',2)} | {pair('p99',2)} | {pair('peak',2)} | {pair('over32')} | "
                     f"{pair('over50')} | {pair('server_over32')} | {seen} |")
    lines += ["", "## Same yard with all ten trains spawned", "",
              "After each sequence the camera checked the engine house, then the yard. The table uses "
              "the yard readings. The server measures physics separately over four seconds. "
              "Streaming determines which of the ten models the player receives. Resident counts refer "
              "to model roots on the client at the end of the arrival sequence. In a separate [client inventory](../../benchmarks/mesh/finish-geometry.json) with these ten converted trains, the client had all ten roots. Only the seven local trains had BaseParts. The three at Paradise had none.", "",
              "| Run | Models | Resident | Server parts | FPS | p95, ms | Worst, ms | Triangles | Draws | Physics, ms |",
              "|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for r in settled:
        title = "Part-built" if r["catalog"] == A else "Converted"
        lines.append(f"| {r['run']} | {title} | {r['resident']} | {r['parts']:,} | {r['fps']:.2f} | "
                     f"{r['p95']:.2f} | {r['peak']:.2f} | {r['tri']:,} | {r['draw']:,} | {r['physics']:.3f} |")
    lines += ["", "These runs isolate the two libraries while the converted scenery and both sets of templates "
              "remain loaded. They do not measure first-time asset downloads, the menu, permissions or public "
              "network latency. Compare with the [clean place comparison](REPORT.md) and "
              "[whole catalog spawn checks](SPAWNS.md).", "",
              "[Per-window CSV](arrivals.csv) · [Raw frame intervals in microseconds](../../benchmarks/mesh/arrivals.json) · "
              "[Client fixture](../../benchmarks/mesh/ArrivalClient.luau) · "
              "[Server fixture](../../benchmarks/mesh/ArrivalServer.luau) · "
              "[Cleanup](../../benchmarks/mesh/ArrivalCleanup.luau)", ""]
    return "\n".join(lines)


def table(rows):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    data = json.loads(RAW.read_bytes())
    runs, yard = inspect(data)
    for name, output in (("ARRIVALS.md", report(data, runs, yard)), ("arrivals.csv", table(runs))):
        file = OUT / name
        if args.check:
            check(file.read_text(encoding="utf-8") == output, "Stale " + name)
        else:
            file.write_bytes(output.encode("utf-8"))
    print(f"Verified {len(runs)} arrival windows, {sum(r['frames'] for r in runs):,} client frames "
          f"and {sum(r['server_frames'] for r in runs):,} server intervals.")
