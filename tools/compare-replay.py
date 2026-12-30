"""Export matched same-map Studio replay measurements with Python 3.10+.

Run python -B tools/compare-replay.py. Both legs kept server-only templates in
the same Play session. The optimized leg ran second with warm caches. These
samples cannot isolate replication savings or predict live-server performance.
Scene data, memory tags and process totals are different, non-additive scopes.
The cleanup snapshot has no matching baseline. Usage.luau limits category lists
to 22 entries, so only complete script and instance categories are compared.
"""
import csv
import json
import math
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1] / "performance"
INPUT = ROOT / "raw" / "fleet-replay.json"
OUTPUT = ROOT / "fleet-replay.csv"
HEADER = ("section", "scope", "metric", "unit", "original", "optimized",
          "change_optimized_minus_original", "change_percent_of_original", "note")
VIEWS = {"engines": "Engine house exterior", "yard": "Yard"}
# Roblox documents DataReceiveKbps and DataSendKbps as kilobytes per second.
# https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Stats.yaml#L46-L81
CAMERA = {
    "fps": ("Frame rate", "FPS"), "draw": ("Median draw calls", "count"),
    "tri": ("Median triangles", "count"), "median": ("Median frame", "ms"),
    "p95": ("P95 frame", "ms"), "peak": ("Worst frame", "ms"),
    "cpu": ("Median render CPU", "ms"), "gpu": ("Median render GPU", "ms"),
    "rx": ("Median receive rate", "KB/s"), "frames": ("Frames sampled", "count"),
    "world": ("Workspace descendants", "count"), "instances": ("Instances", "count"),
    "moving": ("Moving primitives", "count"), "mem": ("Studio process memory", "MB"),
}
SERVER = {
    "physics": ("Physics step", "ms"), "heartbeat": ("Heartbeat time", "ms"),
    "step": ("Heartbeat interval", "ms"), "contacts": ("Physics contacts", "count"),
    "moving": ("Moving primitives", "count"), "tx": ("Send rate", "KB/s"),
}
FLEET = {
    "scripts": "Enabled onboard server scripts", "parts": "Parts", "welds": "Welds",
    "collidable": "Collidable parts", "anchored": "Anchored parts",
    "hinges": "Hinge constraints", "total": "Instances including models",
}
SCENE = {
    "ScriptMemory": "bytes", "AudioMemory": "bytes", "AnimationMemory": "bytes",
    "InstanceComposition": "count", "UnparentedInstances": "count",
}
CALL_NOTE = "Original call deferred assembly. Updated call includes setup and waits."
GAP_NOTE = "Heartbeat intervals during each spawn call and about 3.1 seconds afterward."
SCRIPT_NOTE = "Counts only enabled Scripts in the spawned models. Shared controllers are outside them."


def index(rows, key="name"):
    by_name = {r[key]: r for r in rows}
    if len(by_name) != len(rows):
        raise ValueError(f"Duplicate {key} in replay")
    return by_name


def measurements(leg):
    """Yield one record per measured value so comparisons join by label, never array position."""
    cameras = index(leg["client"], "view")
    stock = index(leg["server"]["stock"])
    created = index(leg["created"])
    if cameras.keys() != VIEWS.keys() or len({(v["draw"], v["tri"]) for v in cameras.values()}) != 2:
        raise ValueError("Missing views or frozen geometry readings")
    if len(stock) != 10 or not (stock.keys() == created.keys() == leg["integrity"].keys()):
        raise ValueError("Expected the same ten models across spawn, server and integrity samples")
    for key, name in VIEWS.items():
        for field, (label, unit) in CAMERA.items():
            note = "Both legs used server-only stock. The updated leg ran second with warm caches." if field == "fps" else ""
            yield "Client camera", name, label, unit, cameras[key][field], note
    for field, (label, unit) in SERVER.items():
        for suffix, stat in (("", "Median"), ("95", "P95"), ("Peak", "Peak")):
            yield "Server", stat, label, unit, leg["server"][field + suffix], ""
    for field in ("world", "instances", "mem"):
        yield "Server", "Snapshot", *CAMERA[field], leg["server"][field], ""
    for field, label in FLEET.items():
        note = SCRIPT_NOTE if field == "scripts" else ""
        yield "Fleet", "Ten trains", label, "count", sum(r[field] for r in stock.values()), note
    for field, label in (("roots", "Assembly roots"), ("loose", "Loose roots"),
                         ("motors", "Powered hinges"), ("wheels", "Wheel markers")):
        total = sum(r[field] for r in leg["integrity"].values())
        yield "Fleet", "Ten trains", label, "count", total, ""

    gaps = [r["worst"] for r in created.values()]
    yield "Spawn summary", "Ten trains", "Longest Heartbeat gap", "ms", max(gaps), GAP_NOTE
    yield "Spawn summary", "Ten trains", "Median of worst gaps", "ms", median(gaps), GAP_NOTE
    yield "Spawn summary", "Ten trains", "Gaps over 32 ms", "count", sum(r["over32"] for r in created.values()), GAP_NOTE
    yield "Spawn summary", "Ten trains", "Median spawn call", "ms", median(r["create"] for r in created.values()), CALL_NOTE

    for side in ("client", "server"):
        capture = leg[side + "Memory"]
        scope = side.capitalize()
        for label, unit in SCENE.items():
            summary = capture["stats"][label]
            yield "Scene analysis", scope, label, unit, summary["size"], "SceneAnalysisService total"
            if label in ("ScriptMemory", "InstanceComposition"):
                for category, size in summary["categories"]:
                    yield "Scene " + label, scope, category, unit, size, "Category snapshot"
        yield "Process", scope + " sample", "Total Studio memory", "MB", capture["process"], "Same process at different times."
    # The two Stats snapshots in each leg may contain the same process-wide tag values.
    client, server = leg["clientMemory"]["memory"], leg["serverMemory"]["memory"]
    if client != server:
        raise ValueError("Memory tags differ across client and server snapshots. Check scope before combining.")
    for tag, value in sorted(client.items()):
        yield "Memory tag", "Studio", tag, "MB", value, "Same reading on both sides. Do not add memory tags."

    for name, item in created.items():
        yield "Per model", name, "Longest Heartbeat gap", "ms", item["worst"], GAP_NOTE
        yield "Per model", name, "Gaps over 32 ms", "count", item["over32"], GAP_NOTE
        yield "Per model", name, "Spawn call elapsed", "ms", item["create"], CALL_NOTE
        for field in ("scripts", "parts", "welds", "collidable"):
            yield "Per model", name, FLEET[field], "count", stock[name][field], SCRIPT_NOTE if field == "scripts" else ""


def collect(leg):
    result = {}
    for section, scope, label, unit, value, note in measurements(leg):
        key = section, scope, label, unit
        if key in result or type(value) not in (int, float) or not math.isfinite(value) or value < 0:
            raise ValueError(f"Duplicate or invalid measurement for {key}")
        result[key] = value, note
    return result


def compare(replay):
    a, b = replay["original"], replay["optimized"]
    if a["setup"][4:] != b["setup"][4:] or list(index(a["created"])) != list(index(b["created"])):
        raise ValueError("Studio settings or train order changed")
    original, optimized = collect(a), collect(b)
    if original.keys() != optimized.keys():
        raise ValueError(f"Unpaired replay readings {original.keys() ^ optimized.keys()}")
    for key, (before, note) in original.items():
        after = optimized[key][0]
        change = after - before
        pct = round(100 * change / before, 6) if before else ""
        if not before:
            note = (note + " Percentage undefined at zero baseline.").strip()
        yield (*key, round(before, 9), round(after, 9), round(change, 9), pct, note)


if __name__ == "__main__":
    rows = list(compare(json.loads(INPUT.read_bytes())))
    with OUTPUT.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(HEADER)
        writer.writerows(rows)
    print(f"Saved {len(rows)} paired measurements to {OUTPUT}")
