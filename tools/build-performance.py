"""Build the offline Strasburg performance report from Studio captures.

Run with Python 3.10+ from any directory. No packages, network, server or build
step are required. --input-dir and --output-dir override the project defaults.
"""
from __future__ import annotations

import argparse
import csv
import io
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "performance"
LOADS = (0, 1, 5, 10)
VIEWS = ("yard", "engines")
DIRECTIONS = ("+X", "-X", "+Z", "-Z")
FILES = ("fleet-before", "fleet-after", "map-before", "map-after")

# Each column has a label, unit, preferred direction (+1 higher, -1 lower,
# 0 context only), and the number of decimals displayed on individual rows.
RENDER = {
    "fps": ("Frame rate", "FPS", 1, 2),
    "draw": ("Draw calls", "", -1, 0),
    "tri": ("Triangles", "", -1, 0),
    "p95": ("P95 frame", "ms", -1, 2),
    "median": ("Median frame", "ms", -1, 2),
    "cpu": ("Render CPU", "ms", -1, 2),
    "gpu": ("Render GPU", "ms", -1, 2),
}
CLIENT = {
    **RENDER,
    "peak": ("Worst frame", "ms", -1, 2),
    "moving": ("Moving primitives", "", 0, 0),
    "instances": ("Client instances", "", -1, 0),
    "world": ("Workspace descendants", "", -1, 0),
    "mem": ("Studio process", "MB", 0, 1),
    "rx": ("Receive rate", "KB/s", 0, 2),
    "frames": ("Frames sampled", "", 0, 0),
}
STOCK = {
    "parts": ("Parts", "", -1, 0),
    "welds": ("Welds", "", -1, 0),
    "scripts": ("Enabled server scripts", "", -1, 0),
    "collidable": ("Collidable parts", "", -1, 0),
    "total": ("Instances in trains", "", -1, 0),
    "anchored": ("Anchored parts", "", 0, 0),
    "hinges": ("Hinge constraints", "", 0, 0),
}
SERVER = {
    "physics": ("Physics step", "ms", -1, 3),
    "heartbeat": ("Heartbeat", "ms", -1, 3),
    "contacts": ("Physics contacts", "", -1, 0),
    "moving": ("Moving primitives", "", 0, 0),
    "step": ("Heartbeat interval", "ms", -1, 2),
    "tx": ("Send rate", "KB/s", 0, 2),
}
for key, (label, unit, sense, decimals) in list(SERVER.items()):
    for suffix, prefix in (("95", "P95"), ("Peak", "Peak")):
        SERVER[key + suffix] = (prefix + " " + label.lower(), unit, sense, decimals)
SERVER.update({
    "instances": ("Server instances", "", 0, 0),
    "world": ("Workspace descendants", "", -1, 0),
    "mem": ("Studio process", "MB", 0, 1),
})
SPAWN = {
    "create": ("Spawn call elapsed", "ms", 0, 2),
    "worst": ("Worst server frame", "ms", -1, 2),
    "over32": ("Server frames over 32 ms", "", -1, 0),
}
# Pairs are measured individually. Compare mechanism counts separately from trim,
# mass and movement. "create" has different boundaries across the two builds.
PAIR_METRICS = {
    "parts": ("Parts", "", -1, 0),
    "welds": ("Welds", "", -1, 0),
    "scripts": ("Server scripts in model", "", -1, 0),
    "collision": ("Collidable parts", "", -1, 0),
    "roots": ("Assembly roots", "", 0, 0),
    "loose": ("Loose roots", "", -1, 0),
    "anchored": ("Anchored parts", "", 0, 0),
    "hinges": ("Hinge constraints", "", 0, 0),
    "broken": ("Incomplete hinges", "", -1, 0),
    "motors": ("Powered hinges", "", 0, 0),
    "axles": ("Axles", "", 0, 0),
    "seats": ("Seats", "", 0, 0),
    "wheels": ("Wheel markers", "", 0, 0),
    "mass": ("Finite assembly mass", "RMU", 0, 2),
    "low": ("Lowest marker", "studs", 0, 3),
    "high": ("Highest marker", "studs", 0, 3),
    "spin": ("Peak root angular speed", "rad/s", 0, 3),
    "moving": ("Peak root speed", "studs/s", 0, 3),
    "worst": ("Longest Heartbeat gap", "ms", -1, 2),
    "over32": ("Heartbeat gaps over 32 ms", "", -1, 0),
    "create": ("Clone and parent vs. spawn setup", "ms", 0, 2),
}
CHECK_COUNTS = ("roots", "loose", "anchored", "hinges", "broken", "motors", "axles", "seats", "wheels")
INTEGRITY = {
    "motors": ("Powered hinges", "", 0, 0),
    "wheels": ("Wheel markers", "", 0, 0),
    "roots": ("Assembly roots", "", 0, 0),
    "loose": ("Loose roots", "", -1, 0),
    "mass": ("Finite assembly mass", "RMU", 0, 2),
}
SETUP = {
    "world": ("Workspace descendants", "", -1, 0),
    "catalog": ("ReplicatedStorage descendants", "", -1, 0),
    "mem": ("Studio process", "MB", 0, 1),
    "instances": ("Client instances", "", -1, 0),
}
# The editor inventory is independent of the snapshots taken in Play mode.
# Some builds omit fields. Leave an unreported measurement blank.
CATALOG = {
    "models": ("Stored models", "", 0, 0),
    "refs": ("Resolved menu references", "", 0, 0),
    "ids": ("Distinct menu models", "", 0, 0),
    "unavailable": ("Unavailable references", "", -1, 0),
    "clientCatalog": ("ReplicatedStorage in Edit", "", -1, 0),
}
CATALOG_COUNTS = {
    "instances": ("Instances in stored models", "", -1, 0),
    "parts": ("Parts", "", -1, 0),
    "welds": ("Stored welds", "", 0, 0),
    "seat": ("Seats", "", 0, 0),
    "hinges": ("Hinges", "", 0, 0),
    "axles": ("Axles", "", 0, 0),
    "incompleteWeld": ("Incomplete welds", "", -1, 0),
    "sources": ("Script containers", "", -1, 0),
    "Script": ("Enabled server scripts", "", -1, 0),
    "LocalScript": ("Enabled LocalScripts", "", -1, 0),
    "ModuleScript": ("ModuleScripts", "", 0, 0),
    "motors": ("Prebuilt hinge motors", "", 0, 0),
    "noCollision": ("Internal collision exclusions", "", 0, 0),
    "muted": ("Failed sounds silenced", "", 0, 0),
    "shadow": ("Shadow-casting parts", "", -1, 0),
    "Precise": ("Precise render fidelity", "", -1, 0),
    "Automatic": ("Automatic render fidelity", "", 0, 0),
    "Performance": ("Performance render fidelity", "", 0, 0),
    "query": ("Queryable parts", "", -1, 0),
    "touch": ("Touch-enabled parts", "", -1, 0),
    "collision": ("Collidable parts", "", -1, 0),
    "colBox": ("Box collisions", "", 0, 0),
    "colHull": ("Hull collisions", "", 0, 0),
    "colDefault": ("Default collisions", "", 0, 0),
    "colPreciseConvexDecomposition": ("Precise convex decomposition", "", 0, 0),
    "lights": ("Lights", "", 0, 0),
    "shadowLight": ("Shadow-casting lights", "", -1, 0),
    "emitters": ("Particle emitters", "", 0, 0),
    "excessive": ("High-rate emitters", "", -1, 0),
    "sound": ("Sound objects", "", 0, 0),
}
ROUTE = {
    **RENDER,
    "worst": ("Worst frame", "ms", -1, 2),
    "physics": ("Physics step", "ms", -1, 3),
    "heartbeat": ("Heartbeat", "ms", -1, 3),
    "request": ("Stream request", "ms", 0, 2),
    "instances": ("Client instances", "", -1, 0),
    "world": ("Workspace descendants", "", -1, 0),
    "parts": ("Primitives", "", -1, 0),
    "moving": ("Moving primitives", "", 0, 0),
    "memory": ("Studio process", "MB", 0, 1),
    "rx": ("Receive rate", "KB/s", 0, 2),
    "tx": ("Send rate", "KB/s", 0, 2),
    "frames": ("Frames sampled", "", 0, 0),
}
PASSES = ("Terrain", "Grass", "Opaque", "Transparent", "Shadows", "Particles", "Cloud", "UI")
PASS_METRICS = {
    f"{name}_{key}": (name + " " + label, "", -1, 0)
    for name in PASSES
    for key, label in (("draw", "draw calls"), ("tri", "triangles"))
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def number(value, where):
    require(type(value) in (int, float) and math.isfinite(value) and value >= 0,
            f"{where} needs a finite nonnegative value")
    return value


def select(obj, columns, where):
    require(isinstance(obj, dict), f"{where} needs a record")
    return {key: number(obj.get(key), f"{where}.{key}") for key in columns}


def indexed(items, key, where):
    require(isinstance(items, list), f"{where} needs a list")
    result = {}
    for row in items:
        require(isinstance(row, dict), f"{where} needs object rows")
        name = row.get(key)
        require(isinstance(name, str) and name.strip() and name not in result,
                f"{where} contains an invalid or duplicate {key} {name!r}")
        result[name] = row
    return result


def view_size(value):
    require(isinstance(value, str), "Expected a viewport size string")
    match = re.fullmatch(r"\s*(\d+)\s*[,x×]\s*(\d+)\s*", value)
    require(match and all(int(n) > 0 for n in match.groups()), f"Invalid viewport {value!r}")
    return " × ".join(match.groups())


def check_view(row, where):
    require(min(row[k] for k in ("draw", "tri", "frames", "fps", "median")) > 0,
            f"{where} has no usable render samples")
    require(row["median"] <= row["p95"] <= row.get("worst", row.get("peak")),
            f"{where} frame percentiles are inconsistent")
    return row["draw"], row["tri"]


def fleet_run(raw, where):
    """Extract and check each capture independently before matching conditions."""
    require(isinstance(raw, dict) and isinstance(raw.get("samples"), dict), f"{where} lacks samples")
    require(not raw.get("unusableViews"), f"{where} has flagged views. Recapture the final run.")
    samples = raw["samples"]
    setup = samples.get("setup")
    require(isinstance(setup, list) and len(setup) >= 7, f"{where} lacks setup metadata")
    require(type(setup[4]) is bool and isinstance(setup[6], str), f"{where} setup metadata invalid")
    meta = {
        "place": raw.get("place"), "version": raw.get("version"),
        "viewport": view_size(setup[5]), "streaming": setup[4],
        "quality": setup[6].rsplit(".", 1)[-1].replace("Level", ""),
    }
    require(meta["place"] and meta["quality"], f"{where} lacks place ID or quality")
    created, server, clients = {}, {}, {}
    fleet = {}
    cameras = {view: set() for view in VIEWS}
    steps = [(str(n), n, samples.get(str(n))) for n in LOADS]
    if raw.get("steady") is not None:
        steps.append(("steady", 10, raw["steady"]))
    for step, count, sample in steps:
        desc = f"{where} / {step}"
        require(isinstance(sample, dict), f"Missing sample {desc}")
        client = indexed(sample.get("client"), "view", desc)
        require(set(client) == set(VIEWS), f"{desc} needs the yard and engines views")
        for view in VIEWS:
            pos = f"{desc} / {view}"
            values = select(client[view], CLIENT, pos)
            cameras[view].add(check_view(values, pos))
            clients[view, step] = values
        require(any(clients["yard", step][k] != clients["engines", step][k] for k in ("draw", "tri")),
                f"{desc} has identical geometry counters across cameras. Check for a frozen viewport.")
        if step != "steady":
            additions = indexed(sample.get("created", []), "name", desc + " creates")
            for name, timing in additions.items():
                require(name not in created, f"{desc} repeats a spawn for {name}")
                created[name] = select(timing, SPAWN, f"{desc} / {name}")
        source = sample.get("server")
        stats = select(source, SERVER, desc + " server")
        vehicles = indexed(source.get("stock"), "name", desc + " stock")
        require(len(vehicles) == count and set(vehicles) == set(created),
                f"{desc} stock and cumulative spawn names do not match {count} expected trains")
        fleet = {name: select(vehicle, STOCK, desc + " / " + name) for name, vehicle in vehicles.items()}
        for metric in STOCK:
            stats[metric] = sum(vehicle[metric] for vehicle in fleet.values())
        server[step] = stats
        if step == "10":
            for name, vehicle in fleet.items():
                created[name].update(vehicle)
    for view, signatures in cameras.items():
        require(len(signatures) > 1, f"{where} has frozen render counters across loads for {view}")
    integrity = raw.get("integrity")
    if integrity:
        require(isinstance(integrity, dict) and set(integrity) == set(created),
                f"{where} integrity records do not match the fleet")
        for name in created:
            created[name].update(select(integrity[name], INTEGRITY, f"{where} / {name} integrity"))
    details = {}
    if raw.get("details") is not None:
        extra = indexed(raw["details"], "view", where + " details")
        require(set(extra) == {"shed", "platform", "yard"}, f"{where} needs shed, platform and yard details")
        for view, rec in extra.items():
            details[view] = select(rec, CLIENT, where + " / " + view)
        signatures = {check_view(rec, where + " / " + view) for view, rec in details.items()}
        require(len(signatures) == len(details), f"{where} close-ups have repeated geometry counters")
    return {
        "details": details, "meta": meta, "setup": select(dict(zip(SETUP, setup)), SETUP, where),
        "client": clients, "server": server, "spawn": created, "integrity": bool(integrity),
    }


def route_run(raw, where):
    require(isinstance(raw, list) and len(raw) >= 4, f"{where} lacks route metadata")
    rows, size, fov, streaming = raw[:4]
    require(isinstance(rows, list) and len(rows) == 44, f"{where} needs 44 route captures")
    require(number(fov, where + " FOV") > 0 and type(streaming) is bool, f"{where} invalid metadata")
    result, seen = {}, {}
    for row in rows:
        require(isinstance(row, dict), f"{where} expects an object per view")
        name, direction = row.get("name"), row.get("dir")
        require(isinstance(name, str) and name.strip() and direction in DIRECTIONS,
                f"{where} invalid station or direction")
        desc = f"{where} / {name} {direction}"
        require((name, direction) not in result, f"Duplicate {desc}")
        values = select(row, ROUTE, desc)
        seen.setdefault(name, set()).add(check_view(values, desc))
        for render_pass in PASSES:
            if render_pass not in row:
                continue  # An absent render pass is unknown, never a zero.
            pair = row[render_pass]
            require(isinstance(pair, list) and len(pair) == 2, f"{desc} invalid {render_pass} pass")
            for key, value in zip(("draw", "tri"), pair):
                values[f"{render_pass}_{key}"] = number(value, desc + " / " + render_pass)
        result[name, direction] = values
    require(len(seen) == 11, f"{where} needs 11 stations with all four directions")
    for name, signatures in seen.items():
        require(len(signatures) == 4, f"{where} / {name} repeated geometry counters. Check for frozen views.")
    return {"viewport": view_size(size), "fov": fov, "streaming": streaming}, result


def row(name, before, after, metrics, tag=""):
    return {"name": name, "tag": tag, "values": {k: [before.get(k), after.get(k)] for k in metrics}}


def catalog_pair(a, b):
    if not a or not b:
        return None
    records = []
    columns = {}
    for source in (a, b):
        require(isinstance(source, dict) and isinstance(source.get("counts"), dict),
                "Expected catalog inventory and counts")
        values = {}
        for record, fields in ((source, CATALOG), (source["counts"], CATALOG_COUNTS)):
            for key, definition in fields.items():
                if key in record:
                    values[key] = number(record[key], "catalog / " + key)
                    columns[key] = definition
        records.append(values)
    return {"metrics": columns, "rows": [row("Edit inventory", *records, columns)]}


def stock_pairs(captures):
    require(isinstance(captures, dict) and captures, "catalog-pairs needs a nonempty object by stock ID")
    result = []
    for stock_id, fixture in sorted(captures.items()):
        require(re.fullmatch(r"stock-[0-9]+", stock_id) and isinstance(fixture, dict),
                f"Invalid catalog-pairs entry {stock_id!r}")
        name = fixture.get("name")
        require(isinstance(name, str) and name.strip(), f"Missing train name for {stock_id}")
        sides = []
        for side in ("before", "after"):
            record = fixture.get(side)
            where = f"catalog-pairs / {stock_id} / {side}"
            require(isinstance(record, dict) and record.get("name", name) == name,
                    f"Missing or mismatched train for {where}")
            values = {}
            for key, (_, unit, _, _) in PAIR_METRICS.items():
                value = record.get(key)
                pos = where + " / " + key
                if key in ("low", "high"):
                    if value is None:
                        continue
                    require(type(value) in (int, float) and math.isfinite(value), f"Invalid height at {pos}")
                else:
                    number(value, pos)
                    if not unit:
                        require(int(value) == value, f"Expected a count at {pos}")
                values[key] = value
            if "low" in values and "high" in values:
                require(values["low"] <= values["high"], f"Reversed wheel marker heights for {where}")
            sides.append(values)
        item = row(name, *sides, PAIR_METRICS)
        item["id"] = stock_id
        item["changed"] = [k for k in CHECK_COUNTS if sides[0][k] != sides[1][k]]
        result.append(item)
    return {"metrics": PAIR_METRICS, "rows": result, "checks": CHECK_COUNTS}


def compare(fleet_before, fleet_after, map_before, map_after):
    a = fleet_run(fleet_before, "fleet-before")
    b = fleet_run(fleet_after, "fleet-after")
    ma, va = route_run(map_before, "map-before")
    mb, vb = route_run(map_after, "map-after")
    for field in ("place", "quality", "viewport"):
        require(a["meta"][field] == b["meta"][field], f"Fleet {field} differs between sessions")
    for field in ("viewport", "fov"):
        require(ma[field] == mb[field], f"Scenery {field} differs between sessions")
    require(list(a["spawn"]) == list(b["spawn"]), "Trains or their spawn order differ between sessions")
    require(va.keys() == vb.keys(), "Scenery station or direction sets differ between sessions")
    steps = list(a["server"])
    require(steps == list(b["server"]), "Settled sample is available for only one session")
    loads = {n: ("10 settled" if n == "steady" else n + (" train" if n == "1" else " trains")) for n in steps}
    servers = {**SERVER, **STOCK}
    spawn = {**SPAWN, **STOCK}
    if a["integrity"] and b["integrity"]:
        spawn.update(INTEGRITY)
    route = dict(ROUTE)
    for metric, definition in PASS_METRICS.items():
        if any(metric in va[k] or metric in vb[k] for k in va):
            route[metric] = definition
    require(a["details"].keys() == b["details"].keys(), "Close-up samples differ between sessions")
    detail_names = {"shed": "#611 inside the shed", "platform": "Platform coaches", "yard": "Yard"}
    details = [
        row(title, a["details"][key], b["details"][key], CLIENT, key)
        for key, title in detail_names.items() if key in a["details"]
    ]
    stations = list(dict.fromkeys(name for name, _ in va))
    return {
        "pairs": None,
        "catalog": catalog_pair(fleet_before.get("catalog"), fleet_after.get("catalog")),
        "detailNotes": [f.get("detailNote", "") for f in (fleet_before, fleet_after)],
        "details": {"metrics": CLIENT, "rows": details} if details else None,
        "metadata": [a["meta"], b["meta"]], "routeMeta": [ma, mb],
        "setup": {"metrics": SETUP, "rows": [row("At join", a["setup"], b["setup"], SETUP)]},
        "fleet": {"metrics": CLIENT, "rows": [
            row(loads[n], a["client"][v, n], b["client"][v, n], CLIENT, v)
            for v in VIEWS for n in steps]},
        "server": {"metrics": servers, "rows": [
            row(loads[n], a["server"][n], b["server"][n], servers) for n in steps]},
        "spawn": {"metrics": spawn, "rows": [
            row(name, a["spawn"][name], b["spawn"][name], spawn) for name in a["spawn"]]},
        "map": {"metrics": route, "rows": [
            row(name, va[name, d], vb[name, d], route, d) for name in stations for d in DIRECTIONS]},
    }



def safe_text(value):
    # Route axis labels such as +X otherwise open as formulas in a spreadsheet.
    if isinstance(value, str) and value.lstrip().startswith(("=", "+", "-", "@")):
        return "'" + value
    return value


def differences(pair):
    before, after = pair
    if before is None or after is None:
        return "", ""
    delta = after - before
    return round(delta, 9), round(100 * delta / before, 6) if before else ""


def fleet_csv(report):
    stream = io.StringIO(newline="")
    writer = csv.writer(stream)
    writer.writerow(("section", "camera", "scenario_or_model", "metric", "label", "unit",
                     "before", "after", "delta", "change_pct", "preferred", "stock_id"))
    for category in ("setup", "catalog", "fleet", "details", "server", "spawn", "pairs"):
        block = report[category]
        if not block:
            continue
        for record in block["rows"]:
            for metric, pair in record["values"].items():
                title, unit, sense, _ = block["metrics"][metric]
                preferred = {-1: "lower", 0: "", 1: "higher"}[sense]
                writer.writerow((category, record["tag"], safe_text(record["name"]), metric,
                                 title, unit or "count", *pair, *differences(pair), preferred,
                                 record.get("id", "")))
    return stream.getvalue()


def route_csv(report):
    stream = io.StringIO(newline="")
    writer = csv.writer(stream)
    block = report["map"]
    columns = ["station", "direction"]
    for key, (_, unit, _, _) in block["metrics"].items():
        field = key + "_" + unit if unit and key.lower() != unit.lower() else key
        columns.extend(field + "_" + suffix for suffix in ("before", "after", "delta", "change_pct"))
    writer.writerow(columns)
    for record in block["rows"]:
        # Prefix with the axis word so Excel cannot evaluate a direction as a formula.
        values = [safe_text(record["name"]), "axis " + record["tag"]]
        for pair in record["values"].values():
            values.extend((*pair, *differences(pair)))
        writer.writerow(values)
    return stream.getvalue()


def build(input_dir: Path):
    captures = [json.loads((input_dir / (name + ".json")).read_bytes()) for name in FILES]
    report = compare(*captures)
    pair_path = input_dir / "catalog-pairs.json"
    if pair_path.is_file():
        report["pairs"] = stock_pairs(json.loads(pair_path.read_bytes()))
    exports = {"fleet-comparison.csv": fleet_csv(report), "map-comparison.csv": route_csv(report)}
    payload = json.dumps({**report, "exports": exports}, ensure_ascii=True,
                         separators=(",", ":"), allow_nan=False)
    # The HTML parser terminates script elements on a literal closing tag, even in JSON.
    payload = payload.replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
    return {**exports, "fleet.html": PAGE.replace("__PAYLOAD__", payload)}


def main():
    cli = argparse.ArgumentParser(description="Generate a paired Studio performance report")
    cli.add_argument("--input-dir", type=Path, default=ROOT / "raw",
                     help="Folder with four Studio captures and optional catalog-pairs.json")
    cli.add_argument("--output-dir", type=Path, default=ROOT, help="Output folder for HTML and CSVs")
    cli.add_argument("--check", action="store_true", help="Validate the inputs and render in memory only")
    args = cli.parse_args()
    try:
        files = build(args.input_dir)
        if args.check:
            print("Validated paired measurements including 44 scenery views. No files written.")
            return 0
        args.output_dir.mkdir(exist_ok=True, parents=True)
        for name, contents in files.items():
            path = args.output_dir / name
            path.write_text(contents, encoding="utf-8", newline="")
            print(path)
        return 0
    except (ValueError, OSError, OverflowError) as exc:
        print(f"Performance report failed. {exc}", file=sys.stderr)
        return 1


PAGE = r'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Strasburg Railroad · Studio performance</title>
<style>
:root {
  --pine:#123d35; --teal:#176553; --leaf:#dceee3; --ink:#192e2b; --faint:#51635f;
  --gold:#edc37a; --rust:#9b361e; --warm:#f9e3d9; --line:#cecfc1; --paper:#f5f2e9;
  --white:#fffef9; --base:#a09272; --soft:#ecebe3;
  --serif:Georgia,'Times New Roman',serif;
  font:16px/1.45 'Segoe UI',system-ui,sans-serif;
  color:var(--ink); background:var(--paper); font-variant-numeric:tabular-nums lining-nums;
}
*{box-sizing:border-box}
body,p,h1,h2,h3,ul,figure{margin:0}
button,select{font:inherit;color:inherit;cursor:pointer}
button{border:0;background:none;padding:0;text-align:inherit}
button:hover{color:var(--teal)}
.sub a,.sheet a{color:var(--teal);font-weight:600;text-underline-offset:.17em}
.sub a:hover,.sheet a:hover{color:var(--rust)}
:focus-visible{outline:3px solid #0875ba;outline-offset:3px}
[hidden]{display:none!important}
.wrap{width:min(1140px,calc(100% - 6vw));margin-inline:auto}
header{color:#fff8e5;background:var(--pine);border-bottom:5px double var(--gold)}
.mast{display:flex;align-items:center;gap:20px;padding-block:27px}
.badge{width:74px;height:74px;flex:none;color:var(--gold)}
.kicker{font-size:.72rem;font-weight:700;letter-spacing:.15em;text-transform:uppercase}
header .kicker{color:var(--gold)}
header .newer{display:inline-block;color:var(--gold);font-size:.87rem;margin-top:.35rem;text-underline-offset:.18em;font-weight:600}
@media print{header .newer{display:none}}
h1,h2,h3{font-family:var(--serif);line-height:1.1;font-weight:normal;letter-spacing:-.025em}
h1{font-size:clamp(1.9rem,3.7vw,3rem)}
h2{font-size:clamp(1.65rem,3vw,2.25rem)}
h3{font-size:1.45rem}
.mast aside{margin-left:auto;text-align:right;font-size:.88rem;color:#dfebdf;line-height:1.7}
.mast aside strong{font-weight:600;color:var(--gold)}
.bar{border-bottom:1px solid var(--line);background:var(--white)}
.flex{display:flex;gap:12px;align-items:center;flex-wrap:wrap}
.push{justify-content:space-between}
[role=tablist]{display:flex;gap:clamp(12px,2vw,32px)}
[role=tab]{font-size:.94rem;font-weight:650;white-space:nowrap;padding:15px 0 12px;border-bottom:3px solid transparent;color:var(--faint)}
[role=tab][aria-selected=true]{border-color:var(--pine);color:var(--pine)}
[role=tab]:hover{border-color:var(--base)}
.action,select,.choice button,.tagButton{font-size:.87rem;font-weight:600;min-height:39px}
.action{color:var(--pine);display:inline-flex;align-items:center;gap:6px}
.action svg{width:16px;height:16px}
.action:hover,.link:hover{text-decoration:underline;text-underline-offset:4px}
main{padding-top:30px;padding-bottom:23px}
.sub,.note,.legend,.quiet{color:var(--faint)}
.sub{margin-top:6px;font-size:.95rem;max-width:70ch}
.note{font-size:.84rem;margin-top:14px;max-width:95ch}
.small,.legend,.hint{font-size:.8rem}
.choice{display:inline-flex;max-width:100%;padding:3px;background:#e2e5da;border:1px solid #c9cdbf;border-radius:6px}
.choice button{border-radius:4px;padding:7px 12px;min-height:36px}
.choice button[aria-pressed=true]{background:var(--pine);color:var(--white)}
select,.tagButton{border-radius:4px;border:1px solid #acae9f;background:var(--white);padding:6px 10px}
.tagButton:hover,select:hover{border-color:var(--teal)}
.tagButton[aria-pressed=true]{background:var(--pine);color:var(--white);border-color:var(--pine)}
.summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));margin:20px 0 0;border:1px solid var(--line);background:var(--white)}
.summary button{padding:15px 18px 17px;min-width:0;border-top:4px solid transparent}
.summary button+button{border-left:1px solid var(--line)}
.summary button[aria-pressed=true]{border-top-color:var(--teal);background:#f6fbf5}
.summary button:hover{background:var(--leaf)}
.summary .metric{font-size:.82rem;font-weight:650}
.big{display:block;font-size:clamp(1.45rem,2.5vw,2rem);font-weight:600;letter-spacing:-.04em;margin:.2em 0}
.big small{font-size:.55em;font-weight:500;letter-spacing:0}
.valueLine{display:flex;align-items:center;flex-wrap:wrap;gap:.32rem .6rem}
.change{padding:2px 6px;border-radius:3px;background:var(--soft);color:var(--faint);font-size:.8rem;font-weight:650;white-space:nowrap}
.good{color:#125842;background:var(--leaf)}
.bad{color:var(--rust);background:var(--warm)}
.signal{margin-top:15px;padding:10px 13px;color:#753b27;background:#faebdf;border-left:3px solid #ba613e;font-size:.87rem}
.signal.neutral{color:var(--faint);background:var(--soft);border-color:var(--base)}
.sheet{padding:22px 24px;margin-top:20px;border:1px solid var(--line);background:var(--white)}
.sheet .head{margin-bottom:14px}
.sheet .kicker{font-size:.67rem;color:var(--teal);margin-bottom:6px}
.legend{display:flex;gap:6px 14px;align-items:center;flex-wrap:wrap}
.legend span{display:inline-flex;align-items:center;gap:5px}
.legend i{display:inline-block;width:14px;height:8px;background:var(--base)}
.legend .after{background:var(--teal)}
.legend .bad{background:var(--rust)}
.filter{font-size:.78rem;color:var(--faint);display:flex;align-items:center;gap:6px}
.filter select{color:var(--ink);max-width:100%}
.grid{display:grid;grid-template-columns:minmax(126px,1.25fr) 3fr minmax(95px,.72fr) minmax(95px,.72fr) minmax(86px,.72fr);column-gap:16px;align-items:center}
.thead{font-size:.72rem;font-weight:650;color:var(--faint);padding:9px 12px}
.colR{text-align:right}
.plotRow{position:relative;width:100%;min-height:48px;padding:9px 12px;font-size:.88rem;border-top:1px solid #deded4}
.plotRow:hover,.plotRow[aria-pressed=true],.matrix button[aria-pressed=true]{background:#edf2e9;color:inherit}
.plotRow[aria-pressed=true]{box-shadow:inset 4px 0 var(--teal)}
.plotRow strong{font-weight:650}
.plotRow .label{overflow-wrap:anywhere}
.tracks{height:22px;display:flex;flex-direction:column;justify-content:space-between;background:repeating-linear-gradient(90deg,#e0e1d9 0 1px,transparent 1px 25%);border-right:1px solid #e0e1d9}
.tracks i{display:block;height:9px;background:var(--base)}
.tracks i:last-child{background:var(--teal)}
.tracks.regression i:last-child{background:var(--rust)}
.axis{font-size:.73rem;color:var(--faint);display:flex;justify-content:space-between}
.tableWrap{overflow-x:auto}
table{border-collapse:collapse;width:100%;font-size:.9rem}
th,td{text-align:right;font-weight:400;padding:10px 9px;border-bottom:1px solid #e1e0d6}
th:first-child{text-align:left}
thead th{color:var(--faint);font-weight:650;font-size:.77rem;white-space:nowrap;background:#f1f1e9}
tbody tr:last-child>*{border-bottom:none}
tbody tr:hover>*{background:#f7f7ef}
table .afterNum{font-weight:650}
.mutedUnit{font-size:.76rem;color:var(--faint);white-space:nowrap}
.reportTable td{white-space:nowrap}
.reportTable .cost th{box-shadow:inset 3px 0 #bf5e3d}
.matrix{table-layout:fixed;border-spacing:4px;border-collapse:separate}
.matrix td,.matrix th{padding:0;border:0}
.matrix th:first-child{width:18%;padding-left:6px;overflow-wrap:anywhere}
.matrix thead th{text-align:center;background:none}
.matrix thead th:first-child{text-align:left}
.matrix button{position:relative;width:100%;display:block;min-height:53px;padding:7px 4px;background:#f2f2ec;border:1px solid transparent;color:var(--ink);text-align:center}
.matrix button:hover{border-color:var(--teal);background:#f6faf4;color:var(--ink)}
.matrix button[aria-pressed=true]{box-shadow:inset 0 0 0 2px var(--teal)}
.matrix button b,.matrix button span{display:block}
.matrix button b{font-weight:600}
.matrix .gain{background:#e4f1e7}
.matrix .loss{background:#f9e7dc}
.matrix .gain span{color:#155a45}
.matrix .loss span{color:var(--rust)}
.matrix button .hint{color:var(--faint)}
#tip{position:fixed;z-index:4;pointer-events:none;max-width:min(320px,95vw);font-size:.82rem;line-height:1.6;background:var(--pine);color:white;box-shadow:0 4px 15px #123d3533;padding:9px 13px;border-radius:4px}
#tip b{color:var(--gold);display:block;font-weight:650}
.sr{position:absolute;width:1px;height:1px;margin:-1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}
.material{display:grid;grid-template-columns:1fr 1fr;gap:20px 35px;margin-top:22px}
.material h3{margin-bottom:10px}
.material p{max-width:70ch;font-size:.93rem;color:var(--faint);margin-block:6px}
.material code{font-size:.85rem;overflow-wrap:anywhere}
footer{padding:0 0 33px;color:var(--faint);font-size:.8rem}
footer .flex{border-top:3px double var(--line);padding-top:13px}
.link{font-weight:650;color:var(--teal)}
.inventory{padding:15px 17px;min-width:0;border-top:4px solid var(--teal)}
.inventory+.inventory{border-left:1px solid var(--line)}
.inventory .big{margin:.14rem 0}
.stockTools{margin-top:20px;align-items:flex-end}
.stockTools label{display:grid;gap:4px;color:var(--faint);font-size:.8rem;font-weight:600}
.stockTools label:first-child{flex:1 1 200px}
.stockTools input{background:var(--white);min-height:39px;border-radius:4px;border:1px solid #acae9f;padding:6px 10px;font:inherit}
.stockTools input,.stockTools select{min-width:0;width:100%;color:var(--ink);font-size:.9rem}
.stockTools input::placeholder{font-weight:400}
.counts{margin-top:14px;display:flex;flex-wrap:wrap;gap:5px 24px;font-size:.85rem}
.counts span{white-space:nowrap}
.stockSheet{padding:14px 0}
.stockSheet .head{padding:0 15px}
.stockScroll{overflow:auto;max-height:36rem;scroll-padding-top:64px}
.stock{border-collapse:separate;border-spacing:0;font-size:.83rem}
.stock thead th{position:sticky;top:0;background:#edeee5;z-index:1;line-height:1.3}
.stock thead th small{font-size:.7rem;font-weight:500}
.stock th,.stock td{padding:9px 10px}
.stock thead th:nth-child(2),.stock td:nth-child(2){text-align:left}
.stock tbody th{min-width:170px;max-width:235px;overflow-wrap:anywhere}
.stock td{white-space:nowrap}
.stock .status{white-space:normal;min-width:110px;max-width:142px}
.stock .status small,.stock td strong,.stock button small{display:block}
.stock button{display:grid;grid-template-columns:14px 1fr;color:var(--pine);width:100%;gap:5px;font-weight:650}
.stock button:hover span{text-decoration:underline}
.stock button small{font-size:.73rem;font-weight:400;color:var(--faint)}
.stock button::before{content:"+";text-align:center}
.stock button[aria-expanded=true]::before{content:"−"}
.stock td strong{font-weight:600}
.stock tr:has(button[aria-expanded=true])>*{background:#eaf1ea}
.stock .flag,.warning{color:var(--rust);font-weight:600}
.stock .existing{color:#805311;font-weight:600}
.stock td.expand{padding:13px 18px 17px;text-align:left;background:#f5f6ef;white-space:normal}
.stock .readings{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:1px 22px;margin-top:6px}
.stock .reading{display:flex;flex-wrap:wrap;gap:3px 8px;justify-content:space-between;padding:6px 0;border-bottom:1px solid #dbdecf}
.stock .reading b{font-weight:600;white-space:nowrap}
.stock .reading.changed{color:var(--rust)}
@media(max-width:860px){
 .mast{gap:14px}.badge{width:55px;height:55px}
 .bar .wrap{gap:0}.bar .action{font-size:.8rem}
 .summary button{padding:12px}
 .grid{grid-template-columns:minmax(100px,1.2fr) 2fr 84px 84px 78px;column-gap:9px}
 .sheet{padding:17px 15px}
}
@media(max-width:680px){
 .inventory{padding:11px 9px}.inventory:nth-child(3){border-left:0}
 .stockTools label{flex:1 1 118px;min-width:0}
 .stockTools label:first-child{flex-basis:100%}
 .stockTools .tagButton{padding-inline:8px}
 .stockScroll{max-height:none}
 .stock,.stock tbody,.stock tbody th,.stock tbody td{display:block}
 .stock tbody th,.stock td.status{max-width:none;min-width:0}
 .stock thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
 .stock tr{display:grid;grid-template-columns:1fr 1fr;padding:11px 9px;border-top:1px solid var(--line)}
 .stock tr[hidden]{display:none}
 .stock th,.stock td{padding:4px 6px;border:0;text-align:left;white-space:normal}
 .stock .model,.stock td.status,.stock td.expand{grid-column:1/-1}
 .stock .model button{min-height:34px}.stock td.status small{display:inline;margin-left:5px}
 .stock td[data-label]::before{content:attr(data-label);display:block;color:var(--faint);font-size:.72rem}
 .stock td strong{display:inline}.stock td strong::before{content:" → "}
 .stock .readings{grid-template-columns:1fr}.stock td.expand{padding:10px}
 .wrap{width:94%}.mast{flex-wrap:wrap;gap:8px 12px;padding-block:16px}
 .mast aside{display:flex;gap:8px;text-align:left;font-size:.75rem;margin:0;flex-wrap:wrap}
 .mast aside br{display:none}
 .mast .kicker{font-size:.62rem}.mast h1{font-size:clamp(1.5rem,6.6vw,2rem)}.badge{width:43px;height:43px}
 [role=tablist]{width:100%;justify-content:space-between;gap:2px;overflow-x:auto}
 [role=tablist]:has(#tab-details:not([hidden])) [role=tab]{font-size:clamp(.67rem,2.8vw,.82rem)}
 [role=tab]{font-size:.82rem;padding-block:13px 10px}
 .bar .action{display:none}
 main{padding-block:20px}.sub{font-size:.88rem}
 .summary{grid-template-columns:repeat(2,minmax(0,1fr));margin-top:12px}
 .summary button:nth-child(3){border-left:0}
 .summary button:nth-child(n+3){box-shadow:0 -1px 0 var(--line)}
 .summary .metric{font-size:.78rem}
 .summary .big{font-size:clamp(1.25rem,5vw,1.65rem)}
 .summary .small{font-size:.76rem}
 .sheet{padding:14px 10px;margin-top:14px}
 .grid{grid-template-columns:minmax(0,1fr) max(61px,19%) max(61px,19%) 66px;column-gap:5px;row-gap:7px}
 .grid .tracks{grid-row:2;grid-column:1/-1}.grid .axis{display:none}
 .grid .label{grid-column:1}.grid .colR{align-self:center}
 .plotRow{padding:10px 6px;font-size:clamp(.71rem,3vw,.8rem)}.thead{padding:4px 6px;font-size:.7rem}
 .thead .colR:nth-last-child(n+2){min-width:54px}
 .plotRow .colR:nth-last-child(n+2){min-width:54px}
 .change,.hint{font-size:.71rem;padding-inline:4px}
 .material{grid-template-columns:1fr}
 table{font-size:.8rem}.reportTable .absolute{display:none}
 td,th{padding:9px 4px}
 .reportTable .change{display:inline-block}.matrix{border-spacing:2px;font-size:.77rem}
 .matrix th:first-child{width:19%;padding-left:0}
 .matrix button{padding-inline:0}.matrix button .hint{padding-inline:0}
 .matrix button b{font-size:clamp(.64rem,2.85vw,.78rem)}
 .filter{flex-wrap:wrap;max-width:100%}.filter select{max-width:100%}
 .legend{font-size:.75rem}
}
@media print {
 @page{margin:11mm}
 :root{background:white;font-size:10pt}
 header,.bar{color:var(--pine);background:white}
 header .kicker,.mast aside,.mast aside strong,.badge{color:var(--pine)}
 .mast{padding:12px 0}.wrap{width:100%}
 .bar,.action,.link,#tip,.choice button[aria-pressed=false],.filter,.tagButton{display:none!important}
 .sheet{padding:12px;margin-top:12px}.plotRow,tr,h2,h3{break-inside:avoid}
 .matrix button{padding:4px 0;min-height:34px}
 .summary button{padding:8px}.summary .big{font-size:18pt}
 .summary,.tracks,.change,.matrix,.choice{print-color-adjust:exact;-webkit-print-color-adjust:exact}
 .tableWrap,.stockScroll{overflow:visible;max-height:none}
 .stockTools{display:none}
 .stock thead th{position:static}
 .stock th,.stock td{padding:4px 3px}
 .stock tbody th,.stock td.status{min-width:0}
 .stock{font-size:8.5pt}
 th,td{padding:5px 8px}.grid{grid-template-columns:1fr 2fr 82px 82px 72px}
}
</style>
</head>
<body>
<header>
  <div class="wrap mast">
    <svg class="badge" viewBox="0 0 94 94" aria-hidden="true" fill="none" stroke="currentColor">
      <circle cx="47" cy="47" r="45" stroke-width="1.5"/><circle cx="47" cy="47" r="41"/>
      <path d="M18 64h58M23 69h48M30 74h34M31 25c5-7 13-2 16-6m-9 10c6-6 12-1 18-8" stroke-linecap="round" stroke-width="2"/>
      <path d="M22 32h15l-4 5v9h6v-3q4-7 9 0v3h4V33h-2l2-3h20l2 3h-3v19h4v4H20l2-5h4V37z" fill="currentColor" stroke="none"/>
      <path d="M56 35h11v11H56z" fill="#123d35" stroke="none"/>
      <g fill="#123d35" stroke-width="2">
        <circle cx="29" cy="57" r="5"/><circle cx="46" cy="55" r="8"/><circle cx="64" cy="55" r="8"/>
      </g>
      <path d="M45 57h20" stroke-width="3" stroke-linecap="round"/>
    </svg>
    <div><p class="kicker">Strasburg Railroad</p><h1>Studio performance</h1><a class="newer" href="mesh/index.html">Open the train mesh comparison →</a></div>
    <aside id="versions"></aside>
  </div>
</header>
<div class="bar">
  <div class="wrap flex push">
    <div role="tablist" aria-label="Performance sections">
      <button id="tab-fleet" role="tab" aria-controls="page" aria-selected="true">Fleet</button>
      <button id="tab-details" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Close-ups</button>
      <button id="tab-server" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Server</button>
      <button id="tab-spawn" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Spawns</button>
      <button id="tab-pairs" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Stock</button>
      <button id="tab-map" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Route</button>
      <button id="tab-method" role="tab" aria-controls="page" aria-selected="false" tabindex="-1">Method</button>
    </div>
    <button class="action" data-export="current">
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 2v14m-6-6 6 6 6-6M4 16v5h16v-5"/></svg>
      <span id="exportLabel">Fleet CSV</span>
    </button>
  </div>
</div>
<main class="wrap" role="tabpanel" id="page" tabindex="0" aria-labelledby="tab-fleet">
  <noscript>This local report uses JavaScript. You can also open fleet-comparison.csv or map-comparison.csv.</noscript>
</main>
<footer class="wrap">
  <div class="flex push">
    <span>Single-player Studio captures · Directional changes include measurement noise.</span>
    <div class="flex">
      <button class="link" data-export="fleet">Download fleet CSV</button>
      <button class="link" data-export="map">Download route CSV</button>
      <button class="link" id="print">Print view</button>
    </div>
  </div>
</footer>
<div id="tip" role="tooltip" hidden></div>
<div id="announcement" role="status" aria-live="polite" class="sr"></div>
<script type="application/json" id="source">__PAYLOAD__</script>
<script>
"use strict";
const data = JSON.parse(document.getElementById("source").textContent);
const $ = id => document.getElementById(id);
const esc = v => String(v).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const page = $("page"), tip = $("tip");
if(!data.details)$("tab-details").remove();
if(!data.pairs)$("tab-pairs").remove();
const tabs = Array.from(document.querySelectorAll('[role="tab"]'));
const meta = data.metadata, routeMeta = data.routeMeta;
const cameraNames = {yard:"Yard",engines:"Engine house exterior"};
const byId = {details:"Ten spawned trains",fleet:"Train counts",server:"Train counts",spawn:"Trains and sets",map:"Station and direction"};
const primary = {
  details:["fps","draw","tri","p95"], fleet:["fps","draw","tri","p95"], server:["physics","heartbeat","scripts","parts"],
  spawn:["create","worst","over32","welds"], map:["fps","draw","tri","p95"]
};
const state = {
  page:"fleet", camera:"yard", metric:{details:"tri",fleet:"fps",server:"physics",spawn:"create",map:"tri"},
  picked:{details:0,fleet:3,server:3,spawn:0,map:-1}, sort:"default", regressions:false
};
const version = (m,label) => m.version ? "v"+m.version : label;
const verA=version(meta[0],"Before"),verB=version(meta[1],"Updated edit");
$("versions").innerHTML="<strong>"+esc(verA)+" &nbsp;→&nbsp; "+esc(verB)+"</strong><br><span>"+esc(meta[0].viewport)+" · Quality "+esc(meta[0].quality)+"</span>";

function fmt(value,digits=0){
  if(value==null)return "—";
  return value.toLocaleString("en-US",{minimumFractionDigits:digits,maximumFractionDigits:digits});
}
function compact(value,digits=0){
  if(value==null)return "—";
  if(value>=1e6)return fmt(value/1e6,2)+"M";
  if(value>=1e4)return fmt(value/1e3,1)+"k";
  return fmt(value,digits);
}
function signed(value,digits=1){
  if(value==null)return "—";
  if(value===0)return "0";
  const abs=Math.abs(value), limit=10**-digits;
  return (value<0?"−":"+")+(abs<limit?"<"+fmt(limit,digits):fmt(abs,digits));
}
const paired = p => p[0]!=null && p[1]!=null;
const delta = p => paired(p) ? p[1]-p[0] : null;
function direction(p,spec){
  return paired(p) ? Math.sign(delta(p))*spec[2] : 0;
}
function percent(p,digits){
  if(!paired(p))return "—";
  if(p[0]===0)return signed(p[1],digits);
  return signed(100*delta(p)/p[0])+"%";
}
function chip(p,spec){
  const d=direction(p,spec);
  const status=d>0?"Lower cost or faster. ":d<0?"Higher cost or slower. ":"";
  const zero=paired(p)&&p[0]===0;
  return '<span class="change '+(d>0?"good":d<0?"bad":"")+'"><span class="sr">'+status+'</span>'+
    percent(p,spec[3])+(zero?'<span class="sr"> absolute change from zero</span>':"")+'</span>';
}
const station = name => String(name).replace(/(^| )\w/g,letter=>letter.toUpperCase());
function rows(){
  const list=data[state.page].rows;
  return state.page==="fleet" ? list.filter(r=>r.tag===state.camera) : list;
}
function nameOf(record){
  if(state.page==="map" && record.tag)return station(record.name)+" "+record.tag;
  return record.name;
}
function average(records,schema){
  const result={name:"Route mean",tag:"",values:{},n:{}};
  for(const key of Object.keys(schema)){
    const pairs=records.map(r=>r.values[key]).filter(paired);
    result.n[key]=pairs.length;
    result.values[key]=[0,1].map(i=>pairs.length?pairs.reduce((n,p)=>n+p[i],0)/pairs.length:null);
  }
  return result;
}
const routeMean=average(data.map.rows,data.map.metrics);
function picked(records){
  return state.page==="map" && state.picked.map<0 ? routeMean : records[state.picked[state.page]];
}
const decimals = (rec,spec) => rec.n && spec[3]===0 ? 1 : spec[3];
const units = spec => spec[1]?' <span class="mutedUnit">'+spec[1]+'</span>':"";
function headline(){
  let title, desc, choices="";
  switch(state.page){
    case "fleet":
      title="Fleet rendering";
      desc="Select a camera and a server train count. The camera may see only part of the fleet.";
      choices='<div class="choice" role="group" aria-label="Camera">'+
        Object.entries(cameraNames).map(([k,v])=>'<button data-cam="'+k+'" aria-pressed="'+(state.camera===k)+'">'+v+'</button>').join("")+"</div>";
      break;
    case "details":
      title="Additional fleet views";
      desc="Ten trains were spawned for each close-up. The number visible varies by camera.";
      break;
    case "server":
      title="Server load";
      desc="Physics and heartbeat are separate timing counters. The train totals cover all spawned models.";
      break;
    case "spawn":
      title="Spawn costs";
      desc="The original spawn call cloned and parented the model, then deferred assembly. The updated call includes setup. Use the longest server frame to compare stalls.";
      break;
    case "map":
      title="Scenery along the route";
      desc="Eleven locations, four directions each. Select a view to inspect it or compare the mean of matched views.";
      choices='<button id="mean" class="tagButton" aria-pressed="'+(state.picked.map<0)+'">Route mean</button>';
      break;
  }
  const notes=state.page==="details"?data.detailNotes.map((t,i)=>t?
    '<div class="note"><b class="kicker">'+(i===0?'Before':'After')+' close-ups</b><p>'+esc(t)+'</p></div>':'').join(""):"";
  return '<div class="flex push"><div><h2>'+title+'</h2><p class="sub">'+desc+'</p></div>'+choices+'</div>'+notes;
}
function summary(rec,schema){
  const group=state.page, metric=state.metric[group];
  const caption=(group==="fleet"?cameraNames[state.camera]+" · ":"")+nameOf(rec);
  const cards=primary[group].map(k=>{
    const s=schema[k],p=rec.values[k],d=decimals(rec,s);
    return '<button data-key="'+k+'" aria-pressed="'+(k===metric)+'"><span class="metric">'+s[0]+'</span>'+
      '<span class="big">'+fmt(p[1],d)+(s[1]?' <small>'+s[1]+'</small>':'')+'</span>'+
      '<span class="valueLine"><span class="small quiet">From '+fmt(p[0],d)+'</span>'+chip(p,s)+'</span></button>';
  }).join("");
  return '<div class="summary" role="group" aria-label="'+esc(caption)+' after results">'+cards+'</div>'+
    '<div class="flex push" style="margin-top:8px"><b class="small">'+esc(caption)+'</b><span class="small quiet">After values · Select a measure to chart it</span></div>';
}
function selector(schema){
  const key=state.metric[state.page];
  return '<label class="filter">Measure <select id="metric">'+
    Object.entries(schema).map(([k,s])=>'<option value="'+k+'" '+(key===k?"selected":"")+'>'+s[0]+(s[1]?" ("+s[1]+")":"")+'</option>').join("")+'</select></label>';
}
function sortMenu(){
  if(state.page!=="spawn")return "";
  return '<label class="filter">Order <select id="sort">'+
    [["default","Spawn order"],["high","Highest after"],["up","Largest rise"],["down","Largest drop"]].map(([key,label])=>
      '<option value="'+key+'" '+(state.sort===key?"selected":"")+'>'+label+'</option>').join("")+'</select></label>';
}
function chartHeader(schema){
  const group=state.page, s=schema[state.metric[group]];
  const suffix=s[2]===0?"Context only":(s[2]===1?"Higher is better":"Lower is better");
  return '<div class="flex push head"><div><p class="kicker">'+byId[group]+' · '+suffix+'</p><h3>'+s[0]+units(s)+'</h3></div>'+
    '<div class="flex">'+selector(schema)+sortMenu()+'</div></div>';
}
function barChart(records,schema){
  const group=state.page, metric=state.metric[group], s=schema[metric], d=s[3];
  const entries=records.map((r,i)=>({r,i,p:r.values[metric]}));
  if(group==="spawn"&&state.sort!=="default"){
    entries.sort((a,b)=>state.sort==="high"?b.p[1]-a.p[1]:
      state.sort==="up"?delta(b.p)-delta(a.p):delta(a.p)-delta(b.p));
  }
  const max=Math.max(...entries.flatMap(e=>e.p));
  const width=n=>max===0?0:100*n/max;
  let body='<div class="legend"><span><i></i>Before</span><span><i class="after"></i>After</span>'+
    (s[2]?'<span><i class="bad"></i>After, worse</span>':'')+'</div>';
  body+='<div class="grid thead" aria-hidden="true"><span>'+(group==="spawn"?"Model":group==="details"?"View":"Server load")+'</span>'+
    '<span class="axis"><span>0</span><span>'+fmt(max,d)+'</span></span>'+
    '<span class="colR">Before</span><span class="colR">After</span><span class="colR">Change</span></div>';
  for(const {r,i,p} of entries){
    const regression=direction(p,s)<0;
    body+='<button class="grid plotRow" data-pick="'+i+'" aria-pressed="'+(state.picked[group]===i)+'">'+
      '<span class="label">'+esc(r.name)+'</span>'+
      '<span aria-hidden="true" class="tracks '+(regression?"regression":"")+'"><i style="width:'+width(p[0])+'%"></i><i style="width:'+width(p[1])+'%"></i></span>'+
      '<span class="colR"><span class="sr">Before </span>'+fmt(p[0],d)+'</span>'+
      '<strong class="colR"><span class="sr">After </span>'+fmt(p[1],d)+'</strong><span class="colR">'+chip(p,s)+'</span></button>';
  }
  const notes={
    fleet:"The settled sample is a separate reading at ten trains. FPS clusters near the 60 FPS limit. Check frame times and geometry for changes hidden by that limit.",
    details:"These extra samples show different viewing angles. They are separate from the original two fleet cameras.",
    server:"Time and contact counters use medians unless labeled P95 or peak. Train counts are snapshots at the end of each load step.",
    spawn:"Elapsed call time excludes the original model’s later assembly work. It includes any waits during the updated setup. Each model was created once per session."
  };
  return '<section class="sheet">'+chartHeader(schema)+body+'<p class="note">Select a row for its full comparison. '+
    esc(group==="fleet"&&!records.some(r=>r.name==="10 settled")?notes.fleet.split(". ").slice(1).join(". "):notes[group])+'</p></section>';
}
function matrix(records,schema){
  const key=state.metric.map, s=schema[key], d=s[3];
  let body='<div class="legend"><span>After values and change</span>';
  if(s[2])body+='<span class="change good">Better</span><span class="change bad">Worse</span>';
  body+='</div><table class="matrix"><caption class="sr">Scenery comparison by camera direction</caption><thead><tr><th scope="col">Location</th>'+
    records.slice(0,4).map(r=>'<th scope="col">'+r.tag+'</th>').join("")+'</tr></thead><tbody>';
  records.forEach((record,i)=>{
    if(i%4===0)body+='<tr><th scope="row">'+esc(station(record.name))+'</th>';
    const p=record.values[key], sense=direction(p,s);
    const name=esc(nameOf(record));
    body+='<td><button class="'+(sense>0?"gain":sense<0?"loss":"")+'" data-pick="'+i+'" aria-pressed="'+(state.picked.map===i)+'" aria-label="'+name+
      ', before '+fmt(p[0],d)+', after '+fmt(p[1],d)+', change '+percent(p,d)+'"><b>'+compact(p[1],d)+'</b><span class="hint">'+percent(p,d)+'</span></button></td>';
    if(i%4===3)body+='</tr>';
  });
  const note='Mean based on '+routeMean.n[key]+' of 44 paired views. A dash means the counter was unavailable. K and M indicate thousands and millions.';
  return '<section class="sheet">'+chartHeader(schema)+body+'</tbody></table><p class="note">'+note+'</p></section>';
}

function detailTable(rec,schema,caption,withFilter=true){
  const all=Object.keys(schema);
  const worse=all.filter(k=>direction(rec.values[k],schema[k])<0);
  const filtered=withFilter && state.regressions;
  const metrics=filtered?worse:all;
  const button=withFilter?'<button class="tagButton" id="regressions" aria-pressed="'+filtered+'">Worse only ('+worse.length+')</button>':"";
  let html='<section class="sheet"><div class="flex push head"><div><p class="kicker">'+
    (filtered?"Measures that worsened":"Paired measurements")+'</p><h3>'+esc(caption)+'</h3></div>'+button+'</div>';
  if(!metrics.length)return html+'<p class="quiet">No paired measure in this selection moved in the unfavorable direction.</p></section>';
  html+='<div class="tableWrap"><table class="reportTable"><caption class="sr">'+esc(caption)+'</caption><thead><tr>'+
    '<th scope="col">Measure</th><th scope="col">Before</th><th scope="col">After</th><th scope="col" class="absolute">Difference</th><th scope="col">Change</th></tr></thead><tbody>';
  for(const k of metrics){
    const spec=schema[k], pair=rec.values[k], d=decimals(rec,spec);
    const coverage=rec.n && rec.n[k]!==44 ? ' <span class="mutedUnit">('+rec.n[k]+'/44)</span>':"";
    html+='<tr class="'+(direction(pair,spec)<0?"cost":"")+'"><th scope="row">'+spec[0]+units(spec)+coverage+'</th>'+
      '<td>'+fmt(pair[0],d)+'</td><td class="afterNum">'+fmt(pair[1],d)+'</td>'+
      '<td class="absolute">'+signed(delta(pair),d)+'</td><td>'+chip(pair,spec)+'</td></tr>';
  }
  html+='</tbody></table></div><p class="note">Change uses the original value as the baseline. A zero baseline shows the absolute difference. Gray highlights mark context, missing pairs or unchanged results.</p>';
  return html+'</section>';
}
function prompt(records,schema) {
  const g=state.page, k=state.metric[g], spec=schema[k];
  if(spec[2]===0)return "";
  const measured=records.filter(r=>paired(r.values[k]));
  const worse=measured.filter(r=>direction(r.values[k],spec)<0);
  if(!measured.length)return '<p class="signal neutral">No paired observations for this measure.</p>';
  const subject={fleet:"loads",details:"views",server:"loads",spawn:"models",map:"views"}[g];
  if(!worse.length)return '<p class="signal neutral">No worsening in '+spec[0].toLowerCase()+' across '+measured.length+' paired '+subject+'.</p>';
  worse.sort((a,b)=>Math.abs(delta(b.values[k]))-Math.abs(delta(a.values[k])));
  const first=worse[0], pair=first.values[k], digits=spec[3];
  return '<p class="signal"><b>'+worse.length+' of '+measured.length+' '+subject+' worsened.</b> The largest unfavorable shift in '+
    spec[0].toLowerCase()+' was at '+esc(nameOf(first))+' ('+fmt(pair[0],digits)+' → '+fmt(pair[1],digits)+' '+spec[1]+').</p>';
}
const streaming=(m)=>m.streaming?"On":"Off";
function pairControls(){
  return '<h2>Individual stock tests</h2><p class="sub">Each row compares one original model with its updated counterpart. Search a name or stock ID and open its row for the physics counts. This sweep preceded the final Half Hourly coach alignment. Its follow-up is in the <a href="FLEET.md#coach-alignment">fleet report</a>.</p>'+
    '<p class="note">The original call only cloned and parented the model. Legacy assembly continued after it returned. The new call includes spawn setup and any waits, so these times cover different work. The longest Heartbeat gap shows the largest observed server interval.</p>'+
    '<div class="flex stockTools"><label>Find stock<input id="stockQuery" type="search" placeholder="Name or stock ID" autocomplete="off"></label>'+
    '<label>Show<select id="stockFilter"><option value="all">All tests</option><option value="changed">Mechanism changes</option>'+
    '<option value="incomplete">Incomplete hinges</option><option value="higher">Longer worst gap</option>'+
    '<option value="more">More gaps over 32 ms</option><option value="new">New loose roots or incomplete hinges</option></select></label>'+
    '<label>Order<select id="stockOrder"><option value="worst">Worst gap after</option><option value="rise">Largest gap increase</option>'+
    '<option value="gaps">Most gaps over 32 ms</option><option value="setup">Longest new setup</option>'+
    '<option value="name">Model name</option><option value="id">Stock ID</option></select></label>'+
    '<button class="tagButton" id="stockClear">Reset</button></div><div id="stockResults"></div>';
}
function filteredStock(query,filter,order){
  const search=query.toLowerCase().trim();
  const rows=data.pairs.rows.filter(item=>{
    if(!(item.name+" "+item.id).toLowerCase().includes(search))return false;
    const v=item.values;
    switch(filter){
      case "changed": return item.changed.length>0;
      case "incomplete": return v.broken.some(n=>n>0);
      case "higher": return delta(v.worst)>0;
      case "more": return delta(v.over32)>0;
      case "new": return delta(v.loose)>0 || delta(v.broken)>0;
      default: return true;
    }
  });
  function sortValue(item){
    const v=item.values;
    switch(order){
      case "worst": return v.worst[1];
      case "rise": return delta(v.worst);
      case "gaps": return v.over32[1];
      case "setup": return v.create[1];
      default:return 0;
    }
  }
  return rows.sort((a,b)=>(order==="name"?a.name.localeCompare(b.name):sortValue(b)-sortValue(a))||a.id.localeCompare(b.id));
}
function median(values){
  values.sort((a,b)=>a-b);
  const i=Math.floor(values.length/2);
  return values.length%2?values[i]:(values[i]+values[i-1])/2;
}
function pairSummary(records){
  const matched=records.filter(r=>!r.changed.length).length;
  const sum=nums=>nums.reduce((a,n)=>a+n,0);
  const aggregate=(key,fn)=>[0,1].map(i=>fn(records.map(r=>r.values[key][i])));
  function stat(label,metric,fn){
    const spec=data.pairs.metrics[metric], p=aggregate(metric,fn), d=spec[3];
    const change=metric==="create"?"":chip(p,spec);
    return '<div class="inventory"><span class="metric">'+label+'</span><b class="big">'+fmt(p[1],d)+
      (spec[1]?' <small>'+spec[1]+'</small>':'')+'</b><div class="valueLine"><span class="small quiet">'+
      (metric==="create"?'Old call ':'From ')+fmt(p[0],d)+'</span>'+change+'</div></div>';
  }
  const totals=["parts","collision","welds","scripts","broken"].map(key=>{
    const p=aggregate(key,sum);
    return '<span><b>'+data.pairs.metrics[key][0]+'</b> '+fmt(p[0])+' → '+fmt(p[1])+'</span>';
  });
  return '<div class="summary"><div class="inventory"><span class="metric">Mechanism counts held</span>'+
    '<b class="big">'+matched+' <small>of '+records.length+'</small></b><span class="small quiet">'+
    data.pairs.checks.length+' counts per stock ID</span></div>'+
    stat("Longest Heartbeat gap","worst",nums=>Math.max(...nums))+stat("Gaps over 32 ms","over32",sum)+
    stat("Median new setup","create",median)+'</div><div class="counts">'+totals.join("")+'</div>'+
    '<p class="note">Totals cover the filtered models tested separately. The mechanism check compares '+data.pairs.checks.map(k=>data.pairs.metrics[k][0].toLowerCase()).join(", ")+
    '. Matching counts can include pre-existing issues and do not establish driving behavior.</p>';
}
function pairReadings(item){
  const measurements=Object.entries(data.pairs.metrics).map(([key,spec])=>{
    const p=item.values[key], d=spec[3];
    if(p[0]===null&&p[1]===null)return "";
    return '<div class="reading '+(item.changed.includes(key)?'changed':'')+'"><span>'+spec[0]+units(spec)+
      '</span><b>'+fmt(p[0],d)+' → '+fmt(p[1],d)+'</b></div>';
  }).join("");
  return '<b>'+esc(item.name)+' · Before → After</b><div class="readings">'+measurements+'</div>'+
    '<p class="note">Wheel markers count Glider and Wheel Collide parts. Speed readings are the maximum across assembly roots about 3.25 seconds after spawning. An incomplete hinge has one or more missing attachments.</p>';
}
function pairRow(item){
  const v=item.values, changes=item.changed.length;
  const status=changes?'<span class="flag">'+changes+' count'+(changes===1?'':'s')+' changed</span>':'Counts held';
  const defects=v.broken[0]===v.broken[1]?'Pre-existing incomplete hinges '+v.broken[0]:'Incomplete hinges '+v.broken[0]+' → '+v.broken[1];
  const flag=v.broken.some(n=>n>0)?'<small class="'+(delta(v.broken)>0?'flag':'existing')+'">'+defects+'</small>':'';
  function valueCell(label,key){
    const p=v[key], d=data.pairs.metrics[key][3], trend=direction(p,data.pairs.metrics[key]);
    return '<td data-label="'+label+'"><span class="quiet">'+fmt(p[0],d)+'</span><strong class="'+(trend<0?'warning':'')+'">'+fmt(p[1],d)+'</strong></td>';
  }
  return '<tr><th class="model" scope="row"><button data-stock="'+item.id+'" aria-expanded="false" aria-controls="read-'+item.id+'">'+
    '<span>'+esc(item.name)+'<small>'+item.id+'</small></span></button></th><td class="status">'+status+flag+'</td>'+
    valueCell("Parts","parts")+valueCell("Scripts","scripts")+valueCell("Worst gap, ms","worst")+valueCell("Gaps over 32 ms","over32")+
    '<td data-label="Clone + parent, ms">'+fmt(v.create[0],2)+'</td><td data-label="Setup, ms">'+fmt(v.create[1],2)+'</td></tr>'+
    '<tr id="read-'+item.id+'" hidden><td class="expand" colspan="8"></td></tr>';
}
function renderPairs(){
  const records=filteredStock($("stockQuery").value,$("stockFilter").value,$("stockOrder").value);
  const label=records.length+' of '+data.pairs.rows.length+' models';
  $("announcement").textContent=label;
  $("stockResults").innerHTML=records.length?pairSummary(records)+
    '<section class="sheet stockSheet"><div class="head"><h3>'+label+'</h3><p class="note">Each paired column shows before first, then after. Rust highlights higher costs or count changes. Select a train for its full readings.</p></div>'+
    '<div class="stockScroll" role="region" tabindex="0" aria-label="Stock tests"><table class="stock"><thead><tr>'+
    '<th scope="col">Train</th><th scope="col">Mechanisms</th><th scope="col">Parts</th><th scope="col">Scripts</th>'+
    '<th scope="col">Worst gap<br><small>ms</small></th><th scope="col">Gaps<br><small>over 32 ms</small></th>'+
    '<th scope="col">Clone + parent<br><small>Before, ms</small></th><th scope="col">Setup<br><small>After, ms</small></th>'+
    '</tr></thead><tbody>'+records.map(pairRow).join("")+'</tbody></table></div></section>':
    '<div class="sheet">No stock matched. Try a different filter or reset the search.</div>';
}
function toggleStock(button){
  const stockId=button.dataset.stock;
  const details=$("read-"+stockId);
  const open=details.hidden;
  if(open&&!details.firstElementChild.hasChildNodes()){
    const item=data.pairs.rows.find(r=>r.id===stockId);
    details.firstElementChild.innerHTML=pairReadings(item);
  }
  details.hidden=!open;
  button.setAttribute("aria-expanded",String(open));
}
function method(){
  const facts=[
    ["Studio place",...meta.map(m=>m.place)],
    ["Version",verA,verB],
    ["Fleet viewport",...meta.map(m=>m.viewport)],
    ["Fleet graphics quality",...meta.map(m=>m.quality)],
    ["Fleet streaming",...meta.map(streaming)],
    ["Route viewport",...routeMeta.map(m=>m.viewport)],
    ["Route field of view",...routeMeta.map(m=>m.fov+"°")],
    ["Route streaming",...routeMeta.map(streaming)]
  ];
  return '<h2>How to read the tests</h2><p class="sub">Fleet and route results use matched cameras in separate single-player Studio sessions. Individual stock tests alternate the original and updated model in a shared session.</p>'+
    '<section class="sheet"><div class="tableWrap"><table><caption class="sr">Test conditions</caption><thead><tr><th scope="col">Setting</th><th scope="col">Before</th><th scope="col">After</th></tr></thead><tbody>'+
    facts.map(([k,a,b])=>'<tr><th scope="row">'+k+'</th><td>'+esc(a)+'</td><td>'+esc(b)+'</td></tr>').join("")+
    '</tbody></table></div></section>'+
    '<section class="sheet material">'+
    '<div><h3>Fleet and cameras</h3><p>Two fixed cameras sampled the same sequence of zero, one, five and ten spawned trains. The yard and engine house exterior see different parts of the map. Streaming and occlusion affect how much of the fleet is visible.</p>'+
    (data.details?'<p>The separate close-ups used three matched viewpoints with ten trains spawned.</p>':'')+
    '<p>Frame rate uses sampled frames divided by elapsed time. Near the 60 FPS cap, lower rendering costs can leave the average FPS almost unchanged.</p></div>'+
    '<div><h3>Frame times</h3><p>P95 is the frame time at or below which 95% of samples fell. The worst frame is the longest observed interval. CPU, GPU, physics and heartbeat counters describe different work and are not additive.</p>'+
    '<p>Scene counters use medians. The optional per-pass counters come from a separate snapshot and can differ from the total. Absent values are left blank in CSVs.</p></div>'+
    '<div><h3>Route comparison</h3><p>Each location was sampled in four fixed directions. The route mean weights matched directions equally. A mean P95 averages individual view percentiles.</p>'+
    '<p>Each location shares one stream-request time across its four directions. A completed request does not establish that every distant object loaded.</p></div>'+
    '<div><h3>Server and spawns</h3><p>The original call measured cloning and parenting. Assembly ran later. The updated call also measured setup, including any waits. The worst server frame covers a spawn and the observation window after it. Frames over 32 ms flag stutters during that test.</p>'+
    '<p>Model counts come from the ten-train snapshot. Enabled server scripts do not include new shared controllers outside the models. RMU means Roblox mass units.</p></div>'+
    '<div><h3>Limits of the comparison</h3><p>Small changes can reflect normal variation. No statistical significance is implied. Studio process memory includes the editor and active sessions, and cannot isolate the player’s device cost.</p>'+
    '<p>These local tests measure this configuration. Published servers, mobile hardware, crowded sessions and trains at speed may behave differently.</p></div>'+
    '<div><h3>Source captures</h3><p>Files in <code>performance/raw/</code> supply the figures. The dashboard and downloadable CSVs work offline. See the <a href="FLEET.md">fleet report</a>, <a href="fleet-replay.csv">matched replay</a> and <a href="streaming-targets.csv">streaming tests</a> for the follow-ups.</p>'+
    '<p><code>fleet-before.json</code><br><code>fleet-after.json</code><br><code>map-before.json</code><br><code>map-after.json</code>'+(data.pairs?'<br><code>catalog-pairs.json</code>':'')+'</p>'+
    '<p>Percentage change is 100 × (after − before) / before. Deltas use unrounded values. A blank percentage in a CSV indicates an unavailable pair or a zero baseline.</p></div></section>';
}
function render(){
  hideTip();
  const group=state.page;
  for(const tab of tabs){
    const active=tab.id==="tab-"+group;
    tab.setAttribute("aria-selected",active);
    tab.tabIndex=active?0:-1;
  }
  page.setAttribute("aria-labelledby","tab-"+group);
  $("exportLabel").textContent=group==="map"?"Route CSV":"Fleet CSV";
  if(group==="pairs"){
    page.innerHTML=pairControls();
    renderPairs();
    return;
  }
  if(group==="method"){
    page.innerHTML=method();
    $("announcement").textContent="How to read the tests";
    return;
  }
  const all=rows(), current=picked(all), schema=data[group].metrics;
  const caption=(group==="fleet"?cameraNames[state.camera]+" · ":"")+nameOf(current);
  page.innerHTML=headline()+summary(current,schema)+prompt(all,schema)+
    (group==="map"?matrix(all,schema):barChart(all,schema))+
    detailTable(current,schema,caption)+
    (group==="server"?detailTable(data.setup.rows[0],data.setup.metrics,"Client at join",false):"")+
    (group==="server"&&data.catalog?'<details class="sheet"><summary class="link" style="cursor:pointer">Full catalog in Edit mode</summary>'+
      '<p class="note">This inventory covers the entire library, including unused variants. Studio adds objects in Play mode. The counts differ from the client and spawned train samples above.</p>'+
      detailTable(data.catalog.rows[0],data.catalog.metrics,"Stored models",false)+'</details>':"");
  $("announcement").textContent=caption+". "+schema[state.metric[group]][0]+" selected.";
}
function refresh(control){
  // Restore keyboard focus and keep the active chart row in place when the page reflows.
  const offset=control.getBoundingClientRect().top;
  const selector=control.id?"#"+control.id:
    ["pick","key","cam"].filter(k=>control.dataset[k]!=null).map(k=>'[data-'+k+'="'+control.dataset[k]+'"]').join("");
  render();
  const fresh=selector && page.querySelector(selector);
  if(fresh){
    fresh.focus({preventScroll:true});
    const shift=fresh.getBoundingClientRect().top-offset;
    if(Math.abs(shift)>1)window.scrollBy(0,shift);
  }
}
function selectTab(tab){
  state.page=tab.id.slice(4);
  state.regressions=false;
  render();
}
tabs.forEach((tab,index)=>{
  tab.addEventListener("click",()=>selectTab(tab));
  tab.addEventListener("keydown",e=>{
    const next={ArrowRight:(index+1)%tabs.length,ArrowLeft:(index+tabs.length-1)%tabs.length,Home:0,End:tabs.length-1}[e.key];
    if(typeof next!=="number")return;
    e.preventDefault();
    selectTab(tabs[next]);
    tabs[next].focus();
  });
});
page.addEventListener("click",e=>{
  const b=e.target.closest("button");
  if(!b)return;
  if(b.dataset.stock)return toggleStock(b);
  if(b.id==="stockClear"){
    $("stockQuery").value="";
    $("stockFilter").value="all";
    $("stockOrder").value="worst";
    renderPairs();
    $("stockQuery").focus();
    return;
  }
  if(b.dataset.cam)state.camera=b.dataset.cam;
  else if(b.dataset.key)state.metric[state.page]=b.dataset.key;
  else if(b.dataset.pick!=null)state.picked[state.page]=Number(b.dataset.pick);
  else if(b.id==="mean")state.picked.map=-1;
  else if(b.id==="regressions")state.regressions=!state.regressions;
  else return;
  refresh(b);
});
page.addEventListener("input",e=>{
  if(e.target.id==="stockQuery")renderPairs();
});
page.addEventListener("change",e=>{
  if(e.target.id==="stockFilter"||e.target.id==="stockOrder")return renderPairs();
  if(e.target.id==="metric")state.metric[state.page]=e.target.value;
  else if(e.target.id==="sort")state.sort=e.target.value;
  else return;
  refresh(e.target);
});
function hideTip(){tip.hidden=true;}
function showTip(target,mouse){
  const b=target.closest("[data-pick]");
  if(!b)return hideTip();
  const record=rows()[Number(b.dataset.pick)];
  const k=state.metric[state.page], spec=data[state.page].metrics[k], p=record.values[k], d=spec[3];
  const unit=spec[1]?" "+spec[1]:"";
  tip.innerHTML='<b>'+esc(nameOf(record))+' · '+spec[0]+'</b>Before '+fmt(p[0],d)+unit+'<br>After '+fmt(p[1],d)+unit+
    '<br>Difference '+signed(delta(p),d)+unit;
  tip.hidden=false;
  const box=b.getBoundingClientRect(), left=mouse?mouse.clientX:box.left+box.width/2, top=mouse?mouse.clientY:box.bottom;
  const x=Math.max(5,Math.min(left+12,innerWidth-tip.offsetWidth-6));
  const y=top+tip.offsetHeight+16<innerHeight?top+12:Math.max(5,(mouse?top:box.top)-tip.offsetHeight-12);
  tip.style.left=x+"px";tip.style.top=y+"px";
}
page.addEventListener("pointerover",e=>{if(e.pointerType==="mouse")showTip(e.target,e);});
page.addEventListener("pointerleave",hideTip);
page.addEventListener("focusin",e=>{if(e.target.matches(":focus-visible"))showTip(e.target);});
page.addEventListener("focusout",hideTip);
window.addEventListener("scroll",hideTip,{passive:true});
window.addEventListener("resize",hideTip);
window.addEventListener("keydown",e=>{if(e.key==="Escape")hideTip();});
$("print").addEventListener("click",()=>window.print());
document.querySelectorAll("[data-export]").forEach(el=>el.addEventListener("click",()=>{
  const dataset=el.dataset.export==="current"?state.page:el.dataset.export;
  const filename=dataset==="map"?"map-comparison.csv":"fleet-comparison.csv";
  const url=URL.createObjectURL(new Blob(["\ufeff",data.exports[filename]],{type:"text/csv;charset=utf-8"}));
  const link=document.createElement("a");
  link.download=filename;link.href=url;
  document.body.append(link);link.click();link.remove();
  setTimeout(()=>URL.revokeObjectURL(url),5000);
}));
render();
</script>
</body>
</html>
'''


if __name__ == "__main__":
    raise SystemExit(main())
