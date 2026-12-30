"""Compare matched Strasburg Rail Road mesh captures. Run with Python 3.9+.

Reads performance/mesh/{before,after}.json and adds static-before.json and
static-after.json once the latter exists. Use --check to validate in memory
without writing index.html or comparison.csv. The three-run medians cover
only the fleet trials. Static cameras each have their own separate reading.
"""
import argparse
import csv
import io
import json
import math
import statistics
import runpy
from decimal import Decimal
from pathlib import Path

HERE = Path(__file__).resolve().parents[1] / "performance" / "mesh"
VIEWS = {"yard": "Yard", "engines": "Engine house exterior"}
DETAILS = {"shed": "#611 inside the shed", "platform": "Platform coaches", "yard": "Yard"}
# Preserve the capture order and both angles on the hoppers from StaticViews.luau.
STATIC_VIEWS = ("PRR", "Metroliner", "Vintage", "Coach", "SW9", "Hoppers",
                "HoppersBroad", "Cabooses", "Wagons", "NW")
STEPS = ("0", "1", "5", "10")
RUNS = ("Run 1", "Run 2", "Run 3")
MIDDLE = "Median of 3"

# Last column denotes the preferred direction. Context readings have no score.
CLIENT = [
    ("draw", "Draw calls", "calls", "lower"),
    ("tri", "Triangles", "triangles", "lower"),
    ("p95", "Frame time p95", "ms", "lower"),
    ("fps", "Frame rate", "FPS", "higher"),
    ("cpu", "Render CPU time", "ms", "lower"),
    ("gpu", "Render GPU time", "ms", "lower"),
    ("median", "Median frame time", "ms", "lower"),
    ("peak", "Longest frame", "ms", "lower"),
    ("rx", "Data received", "KB/s", "context"),
    ("mem", "Studio process memory", "MB", "context"),
    ("world", "Workspace descendants", "instances", "context"),
    ("instances", "Client instances", "instances", "context"),
    ("moving", "Moving primitives", "count", "context"),
    ("frames", "Frames sampled", "frames", "context"),
]
SERVER = [
    (key + suffix, title + " " + kind, unit, score)
    for suffix, kind in (("", "median"), ("95", "p95"), ("Peak", "peak"))
    for key, title, unit, score in (
        ("physics", "Physics time", "ms", "lower"),
        ("heartbeat", "Heartbeat work", "ms", "lower"),
        ("step", "Heartbeat interval", "ms", "lower"),
        ("contacts", "Contacts", "count", "context"),
        ("moving", "Moving primitives", "count", "context"),
        ("tx", "Data sent", "KB/s", "context"),
    )
] + [
    ("mem", "Studio process memory", "MB", "context"),
    ("world", "Workspace descendants", "instances", "context"),
    ("instances", "Server instances", "instances", "context"),
]
STOCK = [(key, label, "count", score) for key, label, score in (
    ("parts", "Parts", "lower"), ("welds", "Welds", "lower"),
    ("total", "Instances incl. models", "lower"), ("collidable", "Collidable parts", "context"),
    ("anchored", "Anchored parts", "context"), ("hinges", "Hinge constraints", "context"),
    ("scripts", "Enabled onboard scripts", "context"),
)]
SPAWN = [
    ("worst", "Longest Heartbeat gap", "ms", "lower"),
    ("over32", "Gaps over 32 ms", "count", "lower"),
    ("create", "Spawn call elapsed", "ms", "lower"),
]
INTEGRITY = [(key, label, "count", "context") for key, label in (
    ("roots", "Assembly roots"), ("loose", "Isolated roots"), ("wheels", "Named wheel parts"),
    ("hinges", "Hinge constraints"), ("motors", "Motor hinges"), ("parts", "Parts"),
    ("anchored", "Anchored parts"), ("seats", "Vehicle seats"),
)] + [("mass", "Finite assembly mass", "RMU", "context"), ("max", "Largest finite mass", "RMU", "context")]
DRIVE = [
    ("speed", "Speed", "studs/s", "context"),
    ("distance", "Distance from start", "studs", "context"),
    ("height", "Seat elevation", "studs", "context"),
    ("throttle", "Throttle", "setting", "context"),
    ("limit", "Max speed setting", "studs/s", "context"),
    ("motors", "Motor hinges", "count", "context"),
    ("rate", "Max absolute motor target", "rad/s", "context"),
]
SETUP = [
    ("world", "Workspace descendants", "instances", "context"),
    ("storage", "ReplicatedStorage descendants", "instances", "context"),
    ("mem", "Studio process memory", "MB", "context"),
    ("instances", "Client instances", "instances", "context"),
]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def numbered(value, context):
    require(type(value) in (int, float) and math.isfinite(value), f"Invalid {context}: {value!r}")
    return value


def by_name(items, field="name"):
    index = {}
    for item in items:
        name = item[field]
        require(isinstance(name, str) and name and name not in index, f"Missing or duplicate {field}: {name!r}")
        index[name] = item
    return index


def cameras(items, labels):
    views = by_name(items, "view")
    require(views.keys() == set(labels), f"Expected {list(labels)}, found {list(views)}")
    for key, view in views.items():
        require(view["fps"] > 0 and view["frames"] > 0 and view["draw"] > 0 and view["tri"] > 0,
                f"Empty camera sample for {key}")
    signatures = {(v["draw"], v["tri"]) for v in views.values()}
    require(len(signatures) == len(views), "Matching draw calls and triangles across cameras. Check frozen counters.")
    return views


def normalize(data):
    world, storage, mem, instances, streaming, viewport, quality = data["setup"]
    visual = data["visual"]
    meta = {
        "Viewport": str(viewport).replace(", ", " × "),
        "Quality": str(quality).split(".")[-1],
        "Streaming": "On" if streaming else "Off",
        "Field of view": f'{numbered(visual["fov"], "field of view"):g}°',
        "Clock time (hours)": f'{numbered(visual["clock"], "clock time"):g}',
        "Brightness": f'{numbered(visual["brightness"], "brightness"):g}',
    }
    start = dict(world=world, storage=storage, mem=mem, instances=instances)
    spawned, records, fleets = {}, {}, {}
    for stage in (*STEPS, "repeat1", "repeat2"):
        sample = data["samples"][stage] if stage in STEPS else data[stage]
        if stage in STEPS:
            created = by_name(sample["created"])
            require(not spawned.keys() & created.keys(), f"Duplicate spawn at {stage}")
            spawned.update(created)
        fleet = by_name(sample["server"]["stock"])
        require(len(fleet) == (int(stage) if stage in STEPS else 10) and fleet.keys() == spawned.keys(),
                f"Spawn and server model lists disagree at {stage}")
        fleets[stage] = fleet
        total = {key: sum(numbered(m[key], key) for m in fleet.values()) for key, *_ in STOCK}
        records[stage] = dict(cameras(sample["client"], VIEWS), server=sample["server"], stock=total)
    integrity = data["integrity"]
    if isinstance(integrity, list):
        integrity = by_name(integrity)
    require(integrity.keys() == spawned.keys(), "Integrity and spawned model lists disagree")
    checks = {name: dict(m, seats=len(m["driver"])) for name, m in integrity.items()}
    drive = {}
    require(len(data["drive"]) == 4, "Expected all four #90 drive samples")
    for label, sample in zip(("Forward", "First stop", "Reverse", "Final stop"), data["drive"]):
        throttle, limit, distance, height, speed, *rates = sample
        drive[label] = dict(throttle=throttle, limit=limit, distance=distance, height=height, speed=speed,
                            motors=len(rates), rate=max((abs(numbered(v, "motor target")) for v in rates), default=0))
    views = cameras(data["details"], DETAILS)
    details = {name: views[key] for key, name in DETAILS.items()}
    return dict(meta=meta, records=records, spawned=spawned, fleet=fleets["10"], checks=checks, drive=drive,
                details=details, setup={"At setup": start})


def change(old, new):
    difference = Decimal(str(new)) - Decimal(str(old))
    percent = float(100 * difference / Decimal(str(old))) if old else None
    return [old, new, float(difference), percent]


def group(label, note, metrics, left, right, focus=0):
    require(left.keys() == right.keys(), f"Unmatched {label} rows: {left.keys() ^ right.keys()}")
    rows = []
    for name, before in left.items():
        cells = []
        for key, *_ in metrics:
            pair = [numbered(row[key], f"{label} / {name} / {key}") for row in (before, right[name])]
            cells.append(change(*pair))
        rows.append([name, cells])
    return dict(label=label, note=note, metrics=metrics, rows=rows, focus=focus)


def section(tab, title, note, groups):
    return dict(tab=tab, title=title, note=note, groups=groups)


def fleet_groups(before, after, repeats):
    for key, title, metrics, note in (
        ("yard", VIEWS["yard"], CLIENT, "The yard camera looks across the tracks. Draw calls count rendering work across the whole scene."),
        ("engines", VIEWS["engines"], CLIENT, "The exterior camera looks over the roof of the engine house. Use Close views for #611 inside."),
        ("server", "Server", SERVER, "Physics and Heartbeat work measure processing time. The Heartbeat interval measures the gap between ticks."),
        ("stock", "Loaded stock", STOCK, "Counts include the spawned models and their contents. Shared server scripts and map scenery are excluded."),
    ):
        sides = []
        for data in (before, after):
            source = data["records"]
            runs = {label: source[k][key] for label, k in zip(RUNS, ("10", "repeat1", "repeat2"))}
            middle = {field: statistics.median(numbered(r[field], field) for r in runs.values()) for field, *_ in metrics}
            if repeats:
                sides.append({**runs, MIDDLE: middle})
            else:
                sides.append({str(n) + (" train" if n == "1" else " trains"): source[n][key] for n in STEPS})
        yield group(title, note, metrics, *sides, focus=3)


def static_cameras(items, filename):
    require(isinstance(items, list), f"Expected a list of camera readings in {filename}")
    for values in items:
        require(isinstance(values, dict) and values.get("view") in STATIC_VIEWS, f"Unknown or missing camera in {filename}")
        camera = f"{filename} / {values['view']}"
        for field, *_ in CLIENT:
            where = f"{camera} / {field}"
            value = numbered(values.get(field), where)
            require(value >= 0, f"Negative reading at {where}")
            if field in ("frames", "tri", "draw", "world", "instances", "moving"):
                require(value == int(value), f"Fractional count at {where}")
        require(values["fps"] > 0 and values["frames"] > 0, f"Empty frame sample at {camera}")
        require(0 < values["median"] <= values["p95"] <= values["peak"], f"Invalid frame times at {camera}")
        # StaticViews.luau stops on the frame that crosses 2.5 seconds. The
        # overshoot cannot exceed the longest frame. Allow for FPS rounding.
        mean_ms = 1000 / values["fps"]
        elapsed_ms = values["frames"] * mean_ms
        require(2500 - 0.1 <= elapsed_ms <= 2500 + values["peak"] + 0.1,
                f"Expected a 2.5-second static sample at {camera}, got {elapsed_ms:.1f} ms")
        require(mean_ms <= values["peak"] + 0.1, f"Mean frame time exceeds peak at {camera}")
    views = cameras(items, STATIC_VIEWS)
    return {key: views[key] for key in STATIC_VIEWS}


def static_pair(before, after):
    left = static_cameras(before, "static-before.json")
    right = static_cameras(after, "static-after.json")
    # Array order can change. Catch a mislabeled reading only when its exact
    # pair of scene counters identifies a different original camera.
    original = {(v["draw"], v["tri"]): name for name, v in left.items()}
    for name, view in right.items():
        source = original.get((view["draw"], view["tri"]))
        require(source is None or source == name,
                f"Check static camera labels. {name} repeats the original draw calls and triangles for {source}.")
    return left, right


def compare(before, after, static_before=None, static_after=None):
    if before.get("place") and after.get("place"):
        require(before["place"] == after["place"], "Place IDs differ")
    a, b = normalize(before), normalize(after)
    require(list(a["spawned"]) == list(b["spawned"]), "Spawn order differs")
    versions = [str(int(x["version"])) if x.get("version") else "" for x in (before, after)]
    conditions = [[key, value, b["meta"][key]] for key, value in a["meta"].items()]
    same_account = before["visual"]["player"] == after["visual"]["player"]
    conditions.append(["Test account", "Baseline", "Baseline" if same_account else "Different account"])
    tabs = [
        section("Ten trains", "Three readings at ten trains",
                "Each median takes the middle of three readings separately for each measure, before and after. The change compares those two medians.",
                list(fleet_groups(a, b, True))),
        section("Load steps", "From zero to ten spawns",
                "Each step uses the first reading at that load. Ten trains means ten server spawns. Streaming and the camera determine what you see.",
                list(fleet_groups(a, b, False))),
        section("Close views", "Three additional views",
                "Each camera has one separate reading at ten spawns. These views stay outside the three-run medians.",
                [group("Detail cameras", "The shed and platform put the stock in view. The yard gives a wider reference.",
                       CLIENT, a["details"], b["details"])]),
        section("Models", "Ten individual spawns",
                "This sample covers the models in the load test. Each model was added once per build.",
                [group("Spawning", "Spawn time includes any waits. Heartbeat gaps cover the call and the next 3.1 seconds.",
                       SPAWN, a["spawned"], b["spawned"]),
                 group("Contents", "These counts come from the first server capture with all ten models present.",
                       STOCK, a["fleet"], b["fleet"]),
                 group("Assemblies", "Mass excludes infinite assemblies. Changes here deserve a mechanical check before drawing conclusions.",
                       INTEGRITY, a["checks"], b["checks"])]),
        section("#90 drive", "Forward, stop and reverse",
                "The test recorded locomotive #90 about 1.3 seconds after each command. These readings describe motion and carry no performance score.",
                [group("Drive", "Speed is the magnitude of linear velocity. Distance is measured from the starting position.",
                       DRIVE, a["drive"], b["drive"])]),
        section("Setup", "Capture conditions",
                "These snapshots precede the first spawn. Process memory includes Studio and can vary with other active sessions.",
                [group("Starting state", "The settings table below shows both captures side by side.", SETUP, a["setup"], b["setup"])]),
    ]
    warnings = []
    if static_before is not None or static_after is not None:
        displays = group("Display cameras",
                         "Hoppers and HoppersBroad show two angles on the same cars. Memory covers the Studio process and can vary with other active sessions.",
                         CLIENT, *static_pair(static_before, static_after))
        repeated = [name for name, cells in displays["rows"] if all(old == new for old, new, *_ in cells)]
        if repeated:
            cameras = "all ten static views" if len(repeated) == len(STATIC_VIEWS) else ", ".join(repeated)
            warnings.append(f"Every reading, including frame times, matches exactly for {cameras}. "
                            "Check that the two static captures came from separate runs.")
        tabs.insert(3, section("Static displays", "Ten static display views",
                               "Each camera records the full scene for about 2.5 seconds at 70° after requesting streaming at the display. These readings are separate from the fleet trials.",
                               [displays]))
    return dict(versions=versions, conditions=conditions, tabs=tabs, warnings=warnings)


def csv_report(data):
    stream = io.StringIO(newline="")
    writer = csv.writer(stream)
    writer.writerow(["Section", "View or group", "Reading", "Metric", "Unit", "Before", "After",
                     "After minus before", "Change (%)", "Preferred", "Before version", "After version"])
    for tab in data["tabs"]:
        for g in tab["groups"]:
            for name, values in g["rows"]:
                # Model names are labels, never spreadsheet formulas.
                safe_name = "'" + name if name.lstrip().startswith(("=", "+", "-", "@")) else name
                for (_, title, unit, pref), (old, new, delta, pct) in zip(g["metrics"], values):
                    writer.writerow([tab["tab"], g["label"], safe_name, title, unit, old, new, delta,
                                     None if pct is None else format(pct, ".10g"), pref, *data["versions"]])
    return stream.getvalue()


PAGE = r'''<!doctype html>
<html lang="en"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mesh performance · Strasburg Rail Road</title>
<style>
:root{--ink:#172f2d;--muted:#53625e;--pine:#123e37;--green:#08644f;--cream:#f6f4ec;--paper:#fffefa;--line:#d5d8ce;--red:#a13c20;--amber:#d5ad64;--grey:#81918c}
*{box-sizing:border-box}
body{margin:0;background:var(--cream);color:var(--ink);font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Arial,sans-serif;font-variant-numeric:tabular-nums}
kbd{font:bold 1em ui-monospace,monospace;border-radius:4px;padding:1px 5px;background:var(--paper);border:1px solid var(--grey);border-bottom-width:2px;color:var(--ink)}
#cabkeys a{color:var(--pine)}
button,select{font:inherit;color:inherit;cursor:pointer}
button{border:0;background:none;padding:0}
a{color:inherit;text-underline-offset:4px}
:focus-visible{outline:3px solid #c27614;outline-offset:3px}
.wrap{width:min(1110px,94%);margin-inline:auto}
header{background:var(--pine);color:white;border-top:4px solid var(--amber)}
.line,.head,.tools,.actions,.selects,.sectionhead,.lockup{display:flex;align-items:center;gap:16px;flex-wrap:wrap}
.line,.head,.tools,.sectionhead{justify-content:space-between}
.head{padding:19px 0 20px}
.stamp,.eyebrow,th,label,.caps{font-size:.72rem;font-weight:700;letter-spacing:.09em;text-transform:uppercase}
.stamp{color:#efcf93;letter-spacing:.16em}
h1,h2{font:400 clamp(1.7rem,4vw,2.4rem)/1.12 Georgia,serif;letter-spacing:-.025em;margin:3px 0}
h2{font-size:clamp(1.55rem,3vw,2rem)}
h3{margin:0;font-size:1.13rem}
p{margin:6px 0 0;color:var(--muted);max-width:85ch}
.actions{gap:19px;font-size:.87rem;font-weight:600}
#download{border:1px solid #82a09a;padding:7px 14px;border-radius:5px;text-decoration:none}
#download:hover{background:#24564e}
nav{display:flex;flex-wrap:wrap;justify-content:space-between;gap:0 10px;font-size:.868rem}
nav button{padding:12px 2px;border-bottom:3px solid transparent;color:#c9ded7;font-weight:600}
nav button[aria-pressed=true],nav button:hover{color:white;border-color:var(--amber)}
nav button:focus-visible{outline-offset:-4px}
@media(max-width:1150px){
nav{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:0 6px}
nav button{padding:9px 0;line-height:1.23;min-height:42px}
}
@media(max-width:800px){nav{grid-template-columns:repeat(4,minmax(0,1fr))}}
@media(max-width:555px){nav{grid-template-columns:repeat(3,minmax(0,1fr));font-size:.8rem}}
#meta{font-size:.84rem;color:var(--muted);padding:12px 0;border-bottom:1px solid var(--line)}
#versions{font-weight:650;color:var(--pine)}
.notice{background:#ffebd4;color:#813518;padding:10px 14px;border-left:4px solid var(--red);max-width:none}
.tools{margin:22px 0 4px}
.selects{gap:12px;max-width:100%}.selects label{min-width:0;max-width:100%}
label{display:flex;flex-direction:column;gap:3px;color:var(--muted)}
select{font-size:.88rem;letter-spacing:0;font-weight:600;padding:8px 25px 8px 10px;background:var(--paper);border:1px solid #b3bdb6;border-radius:5px;color:var(--ink);text-transform:none;max-width:100%}
#cards{margin:18px 0 13px;display:grid;grid-template-columns:repeat(auto-fit,minmax(184px,1fr));gap:9px}
#cards:empty{display:none}
.card{display:block;border:1px solid var(--line);border-radius:7px;background:var(--paper);text-align:left;padding:13px 15px}
.card[aria-pressed=true],.card:hover{border-color:var(--pine);box-shadow:inset 0 3px var(--pine)}
.card .label{display:block;font-size:.83rem;color:var(--muted);font-weight:600}
.card strong{font-size:1.7rem;font-weight:600;letter-spacing:-.03em}
.card small{font-size:.84rem;font-weight:500}
.card .trend{display:block;font-size:.82rem}
.good{color:var(--green)}.bad{color:var(--red)}.even{color:var(--muted)}
.box{margin:15px 0;background:var(--paper);border:1px solid var(--line);border-radius:8px;overflow:hidden}
.sectionhead{padding:15px 19px 12px;gap:8px}
.sectionhead p,.sub,.caption{font-size:.86rem}
.sectionhead label{min-width:0;max-width:100%}
#pattern{margin:0;padding:0 19px 13px;font-size:.92rem;max-width:none}
.caption{padding:11px 19px;background:#f0f1e9;margin:0;max-width:none}
.scroll{overflow-x:auto}
table{width:100%;border-collapse:collapse;white-space:nowrap;text-align:right;font-size:.92rem}
th,td{padding:9px 18px;border-top:1px solid #e0e3dc}
thead th{color:var(--muted);background:#f8f8f3;text-transform:uppercase}
td:first-child,th:first-child{text-align:left}
tbody th{font-size:.92rem;letter-spacing:0;text-transform:none;font-weight:600}
tbody tr:hover,tbody tr.active{background:#eff5f0}
tbody tr.median{border-top:2px solid var(--pine);font-weight:650}
tbody button{text-decoration:underline dotted #88948b;text-underline-offset:4px}
tbody button:hover{color:var(--green);text-decoration:underline}
tbody button[aria-pressed=true]{font-weight:700;color:var(--green)}
td:last-child{font-weight:600}
td small,th small{color:var(--muted);font-weight:400}
.graph{width:29%;min-width:110px}
.pair{display:grid;gap:4px;background:linear-gradient(to right,#e4e6df 1px,transparent 1px) 0 0/25% 100%}
.pair i{background:var(--grey);height:7px;border-radius:0 2px 2px 0}
.pair i:last-child{background:var(--pine)}
.pair.bad i:last-child{background:var(--red)}
.swatch{display:inline-block;width:16px;height:7px;vertical-align:middle;margin:0 6px 0 11px;background:var(--grey)}
.swatch.new{background:var(--pine)}
.legend{color:var(--muted);font-size:.83rem}
#summary{font-weight:650}
#conditions td{white-space:normal;overflow-wrap:anywhere}
details{border-top:1px solid var(--line);padding:13px 0}
summary{cursor:pointer;font-weight:600}
details p{max-width:105ch;font-size:.9rem}
footer{padding:15px 0 35px;color:var(--muted);font-size:.86rem}
[hidden]{display:none!important}
@media(max-width:760px){
.head{gap:12px}.lockup{gap:10px}.lockup svg{width:40px}.stamp{font-size:.64rem}
#meta{gap:3px}.tools{margin-top:16px}
.selects{width:100%;gap:8px}.selects label{flex:1 1 125px;min-width:0}
select{padding:8px 3px;font-size:.8rem;width:100%}
#cards{grid-template-columns:repeat(2,minmax(0,1fr))}
.card{padding:10px}.card strong{font-size:1.44rem}.card .trend,.card .label{font-size:.77rem}
td,th{padding:8px 10px}.sectionhead,.caption{padding:11px}#pattern{padding-inline:11px}
.graph,.legend{display:none}table,tbody th{font-size:.83rem}thead th{font-size:.63rem;letter-spacing:.05em}
#compare th:first-child{white-space:normal;min-width:77px}
}
@media(max-width:460px){#compare td,#compare th{padding:7px 5px}#compare{font-size:.77rem}#compare tbody th{font-size:.76rem}.actions{font-size:.8rem}.wrap{width:95%}}
@media print{nav,.actions,select,label,.lockup svg,footer{display:none}body,.box,header{background:white;color:black}.box,tr{break-inside:avoid}#cards{grid-template-columns:repeat(4,1fr)}.pair,.swatch{print-color-adjust:exact}}
</style></head>
<body>
<header><div class="wrap">
<div class="head"><div class="lockup">
<svg width="56" height="56" viewBox="0 0 60 60" fill="none" stroke="#efcf93" stroke-width="2" aria-hidden="true">
<circle cx="30" cy="30" r="25"/><circle cx="30" cy="30" r="21"/>
<path d="M30 9v42M9 30h42M15 15l30 30M15 45l30-30M4 55h52"/>
<circle cx="30" cy="30" r="6" fill="#123e37"/><path d="M30 30h27" stroke-width="4"/>
</svg>
<div><div class="stamp">Strasburg Rail Road</div><h1>Mesh performance</h1></div></div>
<div class="actions"><a id="cabJump" href="#cabkeys">PC keys</a><a href="visuals/index.html">Compare screenshots</a><a href="../fleet.html">Earlier tests</a><a href="REPORT.md">Read the report</a><a id="download" href="comparison.csv" download="comparison.csv">Download CSV ↓</a></div></div>
<nav aria-label="Comparison sections" id="nav"></nav></div></header>
<main class="wrap">
<div class="line" id="meta"><span id="versions"></span><span id="settings"></span></div>
<p id="warning" class="notice" hidden></p>
<noscript>Open comparison.csv for the readings, or enable JavaScript to explore them here.</noscript>
<div class="tools"><h2 id="title"></h2><div class="selects">
<label id="groupLabel">View<select id="group"></select></label>
<label>Measure<select id="metric"></select></label>
</div></div>
<p id="intro"></p>
<div id="cards" role="group" aria-label="Ten-train medians after conversion"></div>
<section class="box" aria-labelledby="measure">
<div class="sectionhead"><div><h3 id="measure"></h3><p id="summary" aria-live="polite"></p></div>
<span class="legend"><i class="swatch"></i>Before <i class="swatch new"></i>After</span></div>
<p id="pattern"></p>
<div class="scroll" role="region" aria-label="Measures by reading" tabindex="0">
<table id="compare"></table></div><p class="caption" id="caption"></p></section>
<section class="box" aria-labelledby="all">
<div class="sectionhead"><div><h3 id="all">All measures</h3><p class="sub" id="sub"></p></div>
<label id="rowLabel">Reading<select id="row"></select></label></div>
<div class="scroll" role="region" aria-label="All measures for selected reading" tabindex="0"><table id="full"></table></div>
</section>
<section class="box" id="setup" hidden><h3 class="sectionhead">Capture settings</h3>
<div class="scroll"><table id="conditions"></table></div></section>
<details id="cabkeys">
<summary>PC controls for the 69 locomotives</summary>
<p>In the driver’s seat, hold <kbd>H</kbd> for the whistle. Release to stop. PRR 9331, SRC 33, SRC 8618 and Strasburg Mavis use the horn instead.</p>
<p>Press <kbd>B</kbd> once to start the bell and again to stop it. B works on 65 engines. Dummy Thomas, Lady, Percy and Strasburg Thomas have no working bell audio. Typing in a text field suspends both keys.</p>
<p><a href="keyboard.csv">Equipment list</a> · <a href="KEYS-FLEET.md">All cabs</a> · <a href="KEYBOARD.md">Keyboard tests</a> · <a href="KEYS-MOVING.md">While driving</a> · <a href="CONTROLS.md">Cab controls</a> · <a href="DIESELS.md">Diesel couplers</a></p>
</details>
<details open><summary>How to read the results</summary>
<p>Each fleet camera records about 3.5 seconds. Render times, draw calls and triangle counts use the median frame. Frame rate uses frames divided by elapsed time. At the 60 FPS cap, time spent rendering can change even when FPS stays flat. Frame time p95 is the threshold that 95% of frames meet or beat.</p>
<p>Server readings cover about four seconds per load. Ten trains counts server spawns. Some trains may be outside the camera or streaming range. Memory covers the Studio process, including other active sessions.</p>
<p>Change is after minus before. Percentages use the before value and stay blank in the CSV if it was zero. Green signals a favorable direction, rust an unfavorable one. Gray marks ties and measurements with no preferred direction. Small differences can reflect run-to-run variation. These short Studio readings do not predict live multiplayer performance.</p>
</details>
<footer class="line"><span>Strasburg Rail Road · Studio measurements</span><a href="HISTORY.md">All four versions</a><a href="RECHECKS.md">Session checks</a><a href="STANDING.md">Standing player</a><a href="RENDERING.md">Per-train rendering</a><a href="DRAW-COSTS.md">Draw calls</a><a href="TEXTURE-COST.md">Fine textures</a><a href="ARRIVALS.md">Arrivals</a><a href="GRADE.md">Grade stops</a><a href="RIDES.md">Ride tests</a><a href="PASSENGERS-FINAL.md">Passenger view</a><a href="PASSENGERS-AUTO.md">Automatic ownership</a><a href="CONTACT-RIDES.md">Pickup by contact</a><a href="GEOMETRY.md">Parts and unions</a><a href="MESH-REPAIRS.md">Mesh repairs</a><a href="TRACTION.md">Engines</a><a href="COAST.md">Coasting</a><a href="ROADWORTHY.md">Fleet check</a><a href="SPAWNS.md">Spawn repeats</a><a href="REPORT.md">Methods and limitations ↗</a></footer>
</main>
<script id="source" type="application/json">__DATA__</script>
<script>
"use strict";
const $=id=>document.getElementById(id), data=JSON.parse($("source").textContent);
const esc=s=>String(s).replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;");
const fmt=n=>n.toLocaleString("en-US",Math.abs(n)<1 && n!==0?{maximumSignificantDigits:3}:{maximumFractionDigits:Math.abs(n)<10?3:2});
const signed=n=>(n>0?"+":"")+fmt(n);
const percent=n=>n===null?"—":signed(Math.abs(n)>=1?Math.round(n*10)/10:n)+"%";
const unit=u=>["ms","FPS","MB","KB/s","rad/s","deg/s","studs/s","studs","RMU"].includes(u)?" "+u:"";
const tone=(pref,d)=>!d||pref==="context"?"even":(pref==="lower")===(d<0)?"good":"bad";
function options(id,labels,value){
    const el=$(id);
    el.innerHTML=labels.map((t,i)=>'<option value="'+i+'">'+esc(t)+'</option>').join("");
    el.value=value;
}
function activate(id,idx){
    Array.from($(id).querySelectorAll("button")).forEach((el,i)=>el.setAttribute("aria-pressed",i===idx));
}
const changes=data.conditions.filter(([,a,b])=>a!==b).map(([k])=>k);
$("versions").textContent=data.versions.map((v,i)=>(i?"After":"Before")+(v?" · v"+v:"")).join("   →   ");
$("settings").textContent=data.conditions.slice(0,3).map(([k,a,b])=>(k==="Streaming"?"Streaming ":"")+a+(a===b?"":" → "+b)).join("   /   ");
const warnings=[...data.warnings];
if(changes.length)warnings.push("Capture settings differ for "+changes.join(", ")+". See Setup before attributing changes to the conversion.");
if(warnings.length){
    $("warning").hidden=false;
    $("warning").textContent=warnings.join(" ");
}
$("conditions").innerHTML='<thead><tr><th>Setting</th><th>Before</th><th>After</th></tr></thead><tbody>'+
    data.conditions.map(([key,a,b])=>'<tr><th scope="row">'+esc(key)+'</th><td>'+esc(a)+'</td><td class="'+(a===b?"":"bad")+'">'+esc(b)+'</td></tr>').join("")+'</tbody>';
if(typeof URL.createObjectURL==="function")$("download").href=URL.createObjectURL(new Blob([data.csv],{type:"text/csv;charset=utf-8"}));
let t=0,g=0,m=0,r=0;
const current=()=>data.tabs[t].groups[g];
$("nav").innerHTML=data.tabs.map((tab,i)=>'<button data-tab="'+i+'">'+esc(tab.tab)+'</button>').join("");
function selectTab(index){
    const previous=current().label;
    const metric=current().metrics[m][0];
    t=index;
    const tab=data.tabs[t];
    activate("nav",t);
    $("title").textContent=tab.title;
    $("intro").textContent=tab.note;
    $("setup").hidden=tab.tab!=="Setup";
    $("groupLabel").hidden=tab.groups.length===1;
    const labels=tab.groups.map(group=>group.label);
    const next=Math.max(0,labels.indexOf(previous));
    options("group",labels,next);
    selectGroup(next,labels.includes(previous)?metric:null);
}
function selectGroup(index,oldKey=current().metrics[m][0]){
    g=index;
    const group=current();
    r=group.focus;
    m=Math.max(0,group.metrics.findIndex(([key])=>key===oldKey));
    options("metric",group.metrics.map(([,label])=>label),m);
    options("row",group.rows.map(([label])=>label),r);
    $("rowLabel").hidden=group.rows.length===1;
    $("caption").textContent=group.note;
    render();
}
function deltas(cell,pref){
    const cls=tone(pref,cell[2]);
    return '<td class="'+cls+'">'+signed(cell[2])+'</td><td class="'+cls+'">'+percent(cell[3])+'</td>';
}
function runPattern(rows,index,displays=false){
    const changes=(displays?rows:rows.slice(0,3)).map(([,values])=>Math.sign(values[index][2]));
    const noun=displays?"view":"run";
    const labels=["lower","unchanged","higher"];
    const clauses=labels.map((word,i)=>{
        const count=changes.filter(d=>d===i-1).length;
        const amount=count===changes.length?(displays?"all ten":"all three"):count;
        return count?word+" in "+amount+" "+noun+(count===1?"":"s"):"";
    }).filter(Boolean);
    const last=clauses.pop();
    return "After conversion, the reading was "+(clauses.length?clauses.join(", ")+" and ":"")+last+".";
}
function render(){
    const group=current(), rows=group.rows, [name,cells]=rows[r];
    const [,title,u,pref]=group.metrics[m];
    $("metric").value=m;
    $("row").value=r;
    $("cards").innerHTML=t===0?group.metrics.slice(0,4).map(([,label,unitName,preference],i)=>{
        const [before,after,d,pct]=rows[group.focus][1][i];
        return '<button class="card" data-metric="'+i+'" aria-pressed="'+(m===i)+'"><span class="label">'+esc(label.replace(/ median$/,""))+' · median</span>'+
            '<strong>'+fmt(after)+'</strong><small>'+unit(unitName)+'</small><span class="trend '+tone(preference,d)+'">'+
            (pct===null?signed(d):percent(pct))+' from '+fmt(before)+'</span></button>';
    }).join(""):"";
    const reading=cells[m], score=tone(pref,reading[2]);
    const result=!reading[2]?"unchanged":(percent(reading[3])==="—"?signed(reading[2])+unit(u):percent(reading[3]));
    $("measure").textContent=title+(unit(u)?" ("+u+")":"");
    $("summary").className=score;
    $("summary").textContent=name+"  ·  "+result+"  ·  "+(pref==="context"?"Context only":pref==="lower"?"Lower is better":"Higher is better");
    const displays=data.tabs[t].tab==="Static displays";
    $("pattern").hidden=t!==0&&!displays;
    $("pattern").textContent=$("pattern").hidden?"":runPattern(rows,m,displays);
    const max=Math.max(0.00000001,...rows.flatMap(([,cs])=>cs[m].slice(0,2).map(Math.abs)));
    const chart=rows.every(([,cs])=>cs[m][0]>=0&&cs[m][1]>=0);
    document.querySelector(".legend").hidden=!chart;
    $("compare").innerHTML='<thead><tr><th>'+(displays?"Camera":"Reading")+'</th><th>Before</th><th>After</th>'+
        (chart?'<th class="graph">Relative scale</th>':'')+'<th>Δ</th><th>Change</th></tr></thead><tbody>'+
        rows.map(([label,cs],i)=>{
            const c=cs[m];
            const pair=chart?'<td class="graph" title="Before '+fmt(c[0])+' · After '+fmt(c[1])+'"><div class="pair '+tone(pref,c[2])+'">'+
                c.slice(0,2).map(n=>'<i style="width:'+(n*100/max)+'%"></i>').join("")+'</div></td>':'';
            return '<tr class="'+(i===r?"active ":"")+(t===0&&i===group.focus?"median":"")+'">'+
                '<th scope="row"><button data-row="'+i+'" aria-pressed="'+(i===r)+'">'+esc(label)+'</button></th>'+
                '<td>'+fmt(c[0])+'</td><td>'+fmt(c[1])+'</td>'+pair+deltas(c,pref)+'</tr>';
        }).join("")+'</tbody>';
    $("all").textContent=group.label+" · "+name;
    $("sub").textContent="Select a measure to compare it above. Δ shows the difference in the original unit.";
    $("full").innerHTML='<thead><tr><th>Measure</th><th>Before</th><th>After</th><th>Δ</th><th>Change</th></tr></thead><tbody>'+
        group.metrics.map(([,label,measure,preference],i)=>{
            const c=cells[i];
            return '<tr class="'+(m===i?"active":"")+'"><th scope="row"><button data-metric="'+i+'" aria-pressed="'+(m===i)+'">'+
                esc(label)+'</button> <small>'+unit(measure)+'</small></th><td>'+fmt(c[0])+'</td><td>'+fmt(c[1])+'</td>'+deltas(c,preference)+'</tr>';
        }).join("")+'</tbody>';
}
$("group").onchange=e=>selectGroup(+e.target.value);
$("metric").onchange=e=>{m=+e.target.value;render();};
$("row").onchange=e=>{r=+e.target.value;render();};
document.addEventListener("click",e=>{
    const el=e.target.closest("button");
    if(!el)return;
    const d=el.dataset;
    if("tab" in d){selectTab(+d.tab);return;}
    const parent=el.closest("[id]").id;
    if("metric" in d)m=+d.metric;
    if("row" in d)r=+d.row;
    if(parent==="cards")r=current().focus;
    render();
    $(parent).querySelector('button[aria-pressed="true"]')?.focus({preventScroll:true});
});
$("cabJump").onclick=()=>{ $("cabkeys").open=true; };
if(typeof location!=="undefined" && location.hash==="#cabkeys")$("cabkeys").open=true;
selectTab(0);
</script></body></html>
'''


def build(data):
    report = csv_report(data)
    payload = json.dumps(dict(data, csv=report), ensure_ascii=True, allow_nan=False, separators=(",", ":"))
    safe = payload.replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
    return PAGE.replace("__DATA__", safe), report


def ride_section(rows, names):
    """Add only measurements with a matching setup and speed on both builds."""
    motion = [
        ("rider", "Combined motion RMS", "studs/s", "lower"),
        ("vertical", "Vertical motion RMS", "studs/s", "lower"),
        ("lateral", "Lateral motion RMS", "studs/s", "lower"),
        ("roll", "Roll rate RMS", "deg/s", "lower"),
        ("p95", "Motion p95", "studs/s", "lower"),
        ("speed", "Average speed", "studs/s", "context"),
    ]
    costs = [
        ("physics_ms", "Physics median", "ms", "lower"),
        ("physics_p95_ms", "Physics p95", "ms", "lower"),
        ("server_gap_ms", "Server frame p95", "ms", "lower"),
    ]
    stop = [
        ("engine_stop", "Engine travel after zero speed command", "studs", "context"),
        ("tail_stop", "Rear travel after zero speed command", "studs", "context"),
        ("stop_speed", "Engine speed at command", "studs/s", "context"),
        ("car_stop_speed", "Rear speed at command", "studs/s", "context"),
    ]
    groups = []
    for kind, speed_gate, label, fields, note in (
        ("consist", "matched", "Through the curve", motion + costs,
         "All cars crossed a 510-stud bend. Lower sideways and vertical speed means less shake. "
         "Server statistics cover the travel phase."),
        ("consist", "approach_matched", "Level approach",
         [("approach", "Combined motion RMS", "studs/s", "lower"),
          ("approach_speed", "Average speed", "studs/s", "context")],
         "Each car is measured on the straight before it enters the bend."),
        ("consist", "stop_matched", "Full train stopping", stop,
         "Maximum forward travel after commanding zero speed. Both original seven-car runs missed the "
         "12-second settling limit. These two distances are limited to that observation window."),
        ("single", "matched", "One car on level track", motion,
         "The locomotive picked up a single car. Motion was sampled for 2.5 seconds at steady speed."),
        ("single", "stop_matched", "Single car stopping", stop,
         "Maximum travel of the engine and coach or hopper after commanding zero speed."),
    ):
        a, b = {}, {}
        for key, (name, count, car) in names.items():
            subset = [row for row in rows if row["id"] == key and row["test"] == kind and row[speed_gate]]
            if not subset:
                continue
            title = f"{name} × {count}" if kind == "consist" else car
            n = len(subset) // 2
            for catalog, target in (("RideOriginals", a), ("RailroadStock", b)):
                trials = [row for row in subset if row["catalog"] == catalog]
                require(len(trials) == n and n in (1, 2), "Unpaired motion readings")
                title_key = title if n == 2 else title + " · 1 pair"
                target[title_key] = {field: statistics.mean(x[field] for x in trials) for field, *_ in fields}
        if a:
            groups.append(group(label, note, fields, a, b))
    require(groups, "No valid motion readings")
    return section("Ride quality", "No. 90 under load",
                   "Each comparison averages two speed-matched tests per build unless marked. "
                   "Server-owned, empty trains were tested in opposite orders. "
                   "Probes use passenger seats where present and frame references elsewhere.", groups)


def spawn_section(rows):
    fields = [
        ("spawnMs", "Factory spawn", "ms", "lower"),
        ("peakMs", "Peak server frame", "ms", "lower"),
        ("p95Ms", "Server frame p95", "ms", "lower"),
        ("over32", "Intervals over 32 ms", "count", "lower"),
        ("parts", "Parts after release", "parts", "lower"),
        ("roots", "Assemblies", "count", "context"),
        ("mass", "Finite mass", "RMU", "context"),
        ("seats", "Seats", "count", "context"),
        ("motors", "Powered hinges", "count", "context"),
        ("couplers", "Couplers", "count", "context"),
    ]
    a, b = {}, {}
    for row in sorted(rows, key=lambda r: r["original"].get("spawnMs", 0), reverse=True):
        if any(key not in x for x in (row, row["original"]) for key, *_ in fields):
            continue
        key = row["id"][-3:] + " · " + row["name"].strip()
        a[key], b[key] = row["original"], row
    require(len(a) == 83, "Missing selectable roster measurements")
    return section("All spawns", "83 paired factory spawns",
                   "Each train was spawned once per build, alternating which build went first by stock ID. "
                   "Models are listed by original spawn time. Comparisons include repaired trains.",
                   [group("Full catalog of selectable trains", "Factory time includes intentional staging waits. "
                          "Frame measurements cover spawning and the next 2.25 seconds. See the fleet check "
                          "for changes to contacts, loose parts and support welds.", fields, a, b)])


def add_spawn_groups(section_data, rowsets):
    first = section_data["groups"][0]
    fields = first["metrics"][:4]
    first["label"] = "First pass · all trains"
    section_data["title"] = "Spawning all 83 selectable trains"
    section_data["note"] = ("Two full passes changed which library went first. The 12 targeted models "
                            "also ran four extra times. The factory includes deliberate waits for larger trains.")
    for size, label, description in (
        (2, "Reverse order · all trains", "Second pass. Both libraries used the same factory."),
        (6, "Six runs · selected trains", "Medians by train for 11 longer first-pass spawns and the "
         "Hourly coaches. The slower first pass determined the selection. Each library went first three times.")):
        left, right = {}, {}
        for key, trials in rowsets.items():
            if len(trials) < size:
                continue
            title = key[-3:] + " · " + trials[0]["name"].strip()
            sample = trials[1:2] if size == 2 else trials
            for target, side in ((left, [v["original"] for v in sample]), (right, sample)):
                target[title] = {field: statistics.median(r[field] for r in side) for field, *_ in fields}
        section_data["groups"].append(group(label, description, fields, left, right))


def arrival_groups(data):
    left, right = data
    client = [
        ("over32", "Frames over 32 ms", "frames", "lower"),
        ("over50", "Frames over 50 ms", "frames", "lower"),
        ("over100", "Frames over 100 ms", "frames", "lower"),
        ("long_ms", "Time in frames over 32 ms", "ms", "lower"),
        ("fps", "Frame rate", "FPS", "higher"),
        ("p50", "Median frame time", "ms", "lower"),
        ("p95", "Frame time p95", "ms", "lower"),
        ("p99", "Frame time p99", "ms", "lower"),
        ("peak", "Longest frame", "ms", "lower"),
        ("frames", "Frames sampled", "frames", "context"),
        ("seconds", "Time sampled", "s", "context"),
        ("spawns", "Windows", "count", "context"),
    ]
    host = [
        ("server_over32", "Server intervals over 32 ms", "count", "lower"),
        ("server_over50", "Server intervals over 50 ms", "count", "lower"),
        ("server_over100", "Server intervals over 100 ms", "count", "lower"),
        ("create", "Mean factory time", "ms", "lower"),
        ("server_p95", "Server interval p95", "ms", "lower"),
        ("server_p99", "Server interval p99", "ms", "lower"),
        ("server_peak", "Longest server interval", "ms", "lower"),
        ("server_frames", "Server intervals sampled", "count", "context"),
        ("spawns", "Windows", "count", "context"),
    ]
    note = ("Fixed yard camera, 3.5 seconds per spawn. Each build has 20 windows in two sequences. "
            "Order rows cover ten windows each and train rows cover two. "
            "Earlier trains remain present as each new train arrives. Streaming can keep distant models off the client.")
    return [group("Yard arrivals · client", note, client, left, right),
            group("Yard arrivals · server", note, host, left, right)]


def standing_section(analysis, data):
    _, views = analysis["validate"](data)
    by_side = ({}, {})
    metrics = [
        ("fps", "Frame rate", "FPS", "higher"),
        ("p95", "Frame time p95", "ms", "lower"),
        ("draw", "Draw calls", "calls", "lower"),
        ("tri", "Triangles", "triangles", "lower"),
        ("cpu", "Render CPU", "ms", "lower"),
        ("gpu", "Render GPU", "ms", "lower"),
        ("server_physics", "Server physics", "ms", "lower"),
        ("moving", "Client moving primitives", "count", "context"),
        ("user_roots", "Player-owned assemblies at check", "count", "context"),
    ]
    for slot, values in zip(by_side, analysis["views"](views, None, "yard")):
        slot["Both positions · Yard"] = values
    for site, label in (("shed","By shed"),("station","By station")):
        for camera, view in analysis["CAMS"].items():
            pair = analysis["views"](views, site, camera)
            for slot, values in zip(by_side,pair):
                slot[label + " · " + view] = values
    groups = [group("With ten trains",
                    "The first row averages four runs per fleet. Each location has two runs per fleet. "
                    "Server physics and ownership are measured "
                    "once after all three views. Only seven trains had geometry in the local area.",
                    metrics, *by_side)]
    batches = ({}, {})
    for label, source in [("Both positions",data)]+[(analysis["TITLES"][s],{s:batch}) for s,batch in data.items()]:
        for slot,values in zip(batches,analysis["summary"](source)):
            slot[label] = values
    individual = {view: ({}, {}) for view in analysis["CAMS"]}
    for site, label in (("shed", "Shed"), ("station", "Station")):
        for start in (0, 2):
            pair = data[site][start:start+2]
            first = "original" if pair[0]["server"]["catalog"] == analysis["A"] else "converted"
            title = f"{label} · {start+1} & {start+2} · {first} first"
            for slot, record in zip(batches, analysis["summary"]({site:pair})):
                slot[title] = record
            for row in views:
                if row["site"] == site and row["run"] in (start+1, start+2):
                    side = int(row["catalog"] == analysis["B"])
                    individual[row["view"]][side][title] = row
    for name, slots in individual.items():
        groups.append(group("All runs · " + analysis["CAMS"][name],
                            "Each row pairs adjacent runs. Before is the original fleet and after is the "
                            "converted fleet. The row label gives the order in which they actually ran.",
                            metrics, *slots))
    extras = arrival_groups(batches)
    for result in extras:
        result["label"] = result["label"].replace("Yard arrivals","While spawning")
        result["note"] = ("Yard camera during ten train arrivals. Each player position and fleet contains "
                          "twenty windows of 3.5 seconds. The first row includes all forty. The last four "
                          "rows compare ten windows each, in both orders.")
    before, after = (side["Both positions · Yard"]["fps"] for side in by_side)
    slow_a, slow_b = (side["Both positions"]["over32"] for side in batches)
    return section("Standing player", "At the engine house and station",
                   f"Across eight runs on the same map, yard FPS averaged {before:.2f} with the originals "
                   f"and {after:.2f} with the converted trains. During 40 spawns per fleet, the client recorded "
                   f"{slow_a} → {slow_b} frames over 32 ms. Choose a view to see each pair or the timing during spawning.",
                   groups+extras)


def traction_group(rows):
    metrics = [
        ("forward", "Forward speed", "studs/s", "context"),
        ("reverse", "Reverse speed", "studs/s", "context"),
        ("brake", "Speed after first stop", "studs/s", "lower"),
        ("idle", "Speed after second stop", "studs/s", "lower"),
        ("vertical", "Largest vertical shift", "studs", "context"),
        ("lateral", "Largest lateral shift", "studs", "context"),
        ("motors", "Powered hinges", "count", "context"),
        ("contacts", "Running contacts", "count", "context"),
    ]
    a, b = {}, {}
    for code, pair in rows.items():
        if any(r["phase"] != "complete" for r in pair):
            continue
        title = code[-3:] + " · " + pair[0]["name"].strip()
        for target, r in zip((a, b), pair):
            target[title] = dict(forward=abs(r["forward"]["speed"]), reverse=abs(r["reverse"]["speed"]),
                                 brake=r["brake"]["exit"], idle=r["idle"]["exit"],
                                 vertical=r["maximumVertical"], lateral=r["maximumLateral"],
                                 motors=r["motors"], contacts=r["contacts"])
    return group("Locomotives · power and stops",
                 f"{len(a)} of {len(rows)} locomotive pairs completed all phases. Speed uses the magnitude "
                 "of mean velocity along the test track. The server commanded one notch for 1.8 seconds "
                 "and zero for 1.5 seconds in each direction. See the engine report for failures.",
                 metrics, a, b)


def coast_group(records):
    fields = [
        ("distance", "Coasting distance", "studs", "context"),
        ("speed", "Speed at release", "studs/s", "context"),
        ("pairs", "Matched pairs", "count", "context"),
    ]
    left = {k: r[0] for k, r in records.items()}
    right = {k: r[1] for k, r in records.items()}
    return group("Single cars · coast after release",
                 "No. 90 pulled one car and released it on level track. Distances are the mean "
                 "maximum forward travel from release at matched speeds. The locomotive kept moving.",
                 fields, left, right)


def additional_groups(pairs, names):
    metrics = [
        ("motion", "Combined motion RMS", "studs/s", "lower"),
        ("p95", "Motion p95", "studs/s", "lower"),
        ("roll", "Roll rate RMS", "deg/s", "lower"),
        ("vertical", "Vertical motion RMS", "studs/s", "lower"),
        ("lateral", "Lateral motion RMS", "studs/s", "lower"),
        ("median_physics_ms", "Server physics median", "ms", "lower"),
        ("p95_physics_ms", "Server physics p95", "ms", "lower"),
        ("speed", "Travel speed", "studs/s", "context"),
    ]
    stops = [
        ("tail_stop", "Rear travel", "studs", "context"),
        ("engine_stop", "Engine travel", "studs", "context"),
        ("stop_speed", "Engine speed at command", "studs/s", "context"),
        ("tail_speed", "Tail speed at command", "studs/s", "context"),
        ("links", "Couplers connected at stop", "count", "context"),
    ]
    groups = []
    for index, label, fields in ((2, "Other sets on the bend", metrics), (3, "Other sets stopping", stops)):
        a, b = {}, {}
        for key, pair in pairs.items():
            if not pair[index]:
                continue
            title, cars = names[key]
            row = f"{title} × {cars}"
            a[row], b[row] = pair[:2]
        if a:
            groups.append(group(label, f"{len(a)} of {len(pairs)} additional sets qualified. "
                                "One paired run each. Some trains have no passenger seats, so the "
                                "measurement uses their frame. Check the report for unmatched speeds.",
                                fields, a, b))
    return groups


def contact_groups(results, sets):
    for key, title, fields in [
        ("matches", "Pickup by contact · bend", [
            ("motion", "Combined motion RMS", "studs/s", "lower"),
            ("p95", "Motion p95", "studs/s", "lower"),
            ("speed", "Mean speed", "studs/s", "context"),
            ("vertical", "Vertical motion RMS", "studs/s", "lower"),
            ("lateral", "Lateral motion RMS", "studs/s", "lower"),
            ("median_physics_ms", "Server physics median", "ms", "lower"),
            ("maximum_gap", "Largest coupler gap", "studs", "context")]),
        ("stops", "Pickup by contact · stopping", [
            ("tail_stop", "Rear travel", "studs", "context"),
            ("engine_stop", "Engine travel", "studs", "context"),
            ("stop_speed", "Engine speed at command", "studs/s", "context"),
            ("tail_speed", "Rear speed at command", "studs/s", "context"),
            ("links", "Couplers connected at stop", "count", "context")]),
    ]:
        a, b = {}, {}
        for code, row in results.items():
            pairs = row[key]
            if not pairs:
                continue
            label = f"{sets[code][0]} · {len(pairs)}/{row['count']} pairs"
            for i, side in enumerate((a, b)):
                side[label] = {k: statistics.mean(p[i][k] for p in pairs) for k, *_ in fields}
        if a:
            yield group(title, "Separate cars connected by contact. The columns average pairs with matching "
                        "speeds. Half Hourly, Hourly, Pennsylvania and Hoppers have one contact pair each. "
                        "The other ten sets ran twice, once in each order.", fields, a, b)


def grade_group(pairs, roster):
    fields = [("tail", "Rear movement after stop", "studs", "lower"),
              ("engine", "Engine movement after stop", "studs", "lower"),
              ("lateSpeed", "Peak speed in last five seconds", "studs/s", "lower"),
              ("quietEnd", "Final continuous quiet time", "s", "higher"),
              ("speed", "Peak speed in neutral", "studs/s", "context"),
              ("frames", "Physics samples", "count", "context")]
    left, right = {}, {}
    for code, (rows, _, _) in pairs.items():
        name = roster[code][0]
        left[name], right[name] = (side["hold"] for side in rows)
    return group("Downhill stop · neutral", "Each train ran at notch four. Starting 0.6 seconds after selecting "
                 "neutral, the test measured the largest absolute movement over 15 seconds on a 0.25° grade. "
                 "Quiet time uses a speed threshold of 0.4 studs/s. Both builds kept their couplers connected.",
                 fields, left, right)


def train_section(pairs):
    fields = [
        ("netTri", "Triangles above empty view", "triangles", "lower"),
        ("netDraw", "Draw calls above empty view", "calls", "lower"),
        ("visible", "Visible parts", "parts", "lower"),
        ("parts", "All physical parts", "parts", "lower"),
        ("fps", "Client frame rate", "FPS", "higher"),
        ("p95", "Client frame p95", "ms", "lower"),
        ("cpu", "Render CPU", "ms", "lower"),
        ("gpu", "Render GPU", "ms", "lower"),
    ]
    groups = []
    for category in ("Every train", "Locomotives", "Car sets", "Unlisted"):
        a, b = {}, {}
        for row in sorted(pairs, key=lambda r: r["before"]["netTri"], reverse=True):
            if category != "Every train" and row["kind"] != category:
                continue
            label = row["id"][-3:] + " · " + row["name"].strip()
            a[label], b[label] = row["before"], row["after"]
        groups.append(group(category, "Ordered by original triangle count. Each pair uses the original "
                            "framing. Frame timing includes client work outside the camera view. "
                            "The rendering report lists preload failures.", fields, a, b))
    return section("Per train", "101 isolated render comparisons",
                   "Each train was anchored alone against the sky. Triangle and draw counts subtract the "
                   "empty view. The yard captures show trains in their surroundings.", groups)


def occupied_groups(rows, label="", detail=""):
    """Use only matched first-person comparisons validated by passengers.py."""
    labels = list(dict.fromkeys(v["name"] for v in rows))
    require(set(labels) == {"Cherry Crest", "Walnut Hollow"}, "Passenger coverage")
    for name, summary, fields in [
        ("Passenger motion", "Camera, avatar and seat displacement in the 250 ms centered sampling window. "
         "The measurement excludes normal forward travel. Lower RMS means less short-term movement.", [
             ("camera", "Camera movement RMS", "studs", "lower"),
             ("avatar", "Avatar movement RMS", "studs", "lower"),
             ("seat", "Seat movement RMS", "studs", "lower"),
             ("sim_motion", "Server motion RMS", "studs/s", "lower"),
             ("sim_physics_ms", "Server physics median", "ms", "lower"),
             ("speed", "Train speed", "studs/s", "context")]),
        ("Passenger view", "The first-person view includes scenery, players and rolling stock. "
         "Figures are medians across matched runs from the same seats and camera angles.", [
             ("tri", "Scene triangles", "triangles", "lower"), ("draw", "Scene draw calls", "calls", "lower"),
             ("fps", "Frames per second", "FPS", "higher"),
             ("p95", "Frame time p95", "ms", "lower"), ("peak", "Worst frame", "ms", "lower"),
             ("over32", "Frames above 32 ms", "frames", "lower")]),
    ]:
        sides = []
        for variant in ("A", "B"):
            side = {}
            for coach in labels:
                matches = [v for v in rows if v["variant"] == variant and v["name"] == coach]
                require(matches, "Empty occupied comparison")
                side[coach] = {k: statistics.median(r[k] for r in matches) for k, *_ in fields}
            sides.append(side)
        yield group(name + (" · " + label if label else ""), detail + summary, fields, *sides)


def load_comparison(directory=HERE):
    def read(name):
        return json.loads((directory / name).read_text(encoding="utf-8-sig"))

    fleet = read("before.json"), read("after.json")
    if (directory / "static-after.json").exists():
        displays = read("static-before.json"), read("static-after.json")
        require(all(isinstance(values, list) for values in displays), "Both static captures must be arrays")
        data = compare(*fleet, *displays)
    else:
        data = compare(*fleet)
    tests = directory.parents[1] / "benchmarks" / "mesh"
    files = Path(__file__).parent / "mesh"
    if (tests / "paired-rides.json").exists():
        rides = runpy.run_path(str(files / "ride_results.py"))
        raw = json.loads((tests / "paired-rides.json").read_text(encoding="utf-8-sig"))
        study = ride_section(rides["validate"](raw), rides["NAMES"])
        if (tests / "extended-rides.json").exists():
            additional = runpy.run_path(str(files / "additional.py"))
            runs = json.loads((tests / "extended-rides.json").read_bytes())
            _, pairs = additional["validate"](runs)
            study["groups"].extend(additional_groups(pairs, additional["SETS"]))
            study["note"] = ("The first four sets were tested in both orders. The additional sets "
                             "use one pair per set. All measurements use empty trains on a Studio server.")
            if (tests / "contact-rides.json").exists():
                pickups = runpy.run_path(str(files / "contact_rides.py"))
                _, physical = pickups["collect"](runs, json.loads((tests / "contact-rides.json").read_bytes()))
                study["groups"].extend(contact_groups(physical, pickups["SETS"]))
        if (tests / "passengers.json").exists():
            passenger = runpy.run_path(str(files / "passengers.py"))
            groups = []
            for phase, title, explanation in (
                ("passengers-final", "server", "Final scripts with server physics. "),
                ("passengers-auto", "automatic", "Roblox assigned physics ownership after boarding. "
                 "Server motion and CPU costs depend on which assemblies ran on the client. "),
                ("passengers", "earlier run", "Same geometry with server physics, before the seat and scheduling changes. "),
            ):
                capture = tests / (phase + ".json")
                if capture.exists():
                    results = passenger["evaluate"](json.loads(capture.read_bytes()), phase == "passengers-auto")
                    groups.extend(occupied_groups(results, title, explanation))
            study["groups"][1:1] = groups
            study["note"] = ("Passenger measurements use the same seats in Cherry Crest and Walnut Hollow. "
                             "The other tests ran with empty cars. The first four sets ran in both orders.")
        if (tests / "grade.json").exists():
            downhill = runpy.run_path(str(files / "grade.py"))
            results = downhill["validate"](json.loads((tests / "grade.json").read_bytes()))
            study["groups"].append(grade_group(results, downhill["ROSTER"]))
        if (tests / "coast.json").exists():
            coast = runpy.run_path(str(files / "coast.py"))
            coasting = {}
            coast["summarize"](json.loads((tests / "coast.json").read_bytes()), coasting)
            if coasting:
                study["groups"].append(coast_group(coasting))
        if (tests / "traction.json").exists():
            power = runpy.run_path(str(files / "traction.py"))
            engines = power["validate"](json.loads((tests / "traction.json").read_bytes()))
            study["groups"].append(traction_group(engines))
        data["tabs"].insert(1, study)
    if (tests / "roadworthy.json").exists():
        checker = runpy.run_path(str(files / "roadworthy.py"))
        raw = checker["load"](tests / "roadworthy.json")
        spawning = spawn_section(checker["validate"](raw, checker["roster"]()))
        if (tests / "spawn-repeats.json").exists():
            repeats = runpy.run_path(str(files / "spawn_repeats.py"))
            source = checker["load"](tests / "spawn-repeats.json")
            sets, _ = repeats["evaluate"](raw, source, checker["roster"]())
            add_spawn_groups(spawning, sets)
        if (tests / "arrivals.json").exists():
            arrivals = runpy.run_path(str(files / "arrivals.py"))
            runs = json.loads((tests / "arrivals.json").read_bytes())
            arrivals["inspect"](runs)
            spawning["groups"].extend(arrival_groups(arrivals["groups"](runs)))
        data["tabs"].insert(-1, spawning)
        if (tests / "render-pairs.json").exists():
            pairs = runpy.run_path(str(files / "render_pairs.py"))
            captures = checker["load"](tests / "render-pairs.json")
            readings, _ = pairs["validate"](captures, read("conversion.json"), raw)
            data["tabs"].insert(-1, train_section(readings))
    extra = tests / "clean-repeats.json"
    if extra.exists():
        check = runpy.run_path(str(files / "rechecks.py"))
        evidence = json.loads(extra.read_bytes())
        check["validate"](evidence, *fleet)
        first, primary = map(normalize, fleet)
        fresh = normalize(evidence["repeats"][1])
        groups = list(fleet_groups(first, fresh, True))
        for g in fleet_groups(first, fresh, False):
            g["label"] += " · load"
            groups.append(g)
        groups.append(group("Additional views", "The train shed, passenger platform and wide yard view in the second clean session.",
                            CLIENT, first["details"], fresh["details"]))
        groups.append(group("Display cameras", "Repeat of the ten static views after clearing the second fleet.",
                            CLIENT, *static_pair(read("static-before.json"), evidence["static"])))
        def fps(stage):
            return statistics.median(stage["records"][step]["yard"]["fps"] for step in ("10","repeat1","repeat2"))
        message = (f"Median yard FPS was {fps(first):.2f} before conversion, {fps(primary):.2f} in the first "
                   f"clean session and {fps(fresh):.2f} in the next one. ")
        data["tabs"][0]["note"] = message + "This tab shows the first session. See Session check for the repeat."
        data["tabs"].insert(1, section("Session check", "Second Studio session",
                              message + "This compares the original readings to the second session on the same converted build. "
                              "Use the group selector for load steps and static cameras.", groups))
    if (tests / "standing.json").exists():
        standing = runpy.run_path(str(files / "standing.py"))
        raw = json.loads((tests / "standing.json").read_bytes())
        trial = standing_section(standing, raw)
        data["tabs"].insert(2, trial)
        data["tabs"][0]["note"] += " Standing player compares both fleets in the same session."
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate available comparisons in memory only.")
    args = parser.parse_args()
    try:
        data = load_comparison()
        page, report = build(data)
        if not args.check:
            (HERE / "index.html").write_text(page, encoding="utf-8")
            with (HERE / "comparison.csv").open("w", encoding="utf-8", newline="") as stream:
                stream.write(report)
    except (OSError, KeyError, TypeError, ValueError, IndexError) as exc:
        parser.error(f"Mesh comparison could not be built. {exc}")
    for key, a, b in data["conditions"]:
        if a != b:
            print(f"Warning: {key} differs ({a} -> {b})")
    for message in data["warnings"]:
        print("Warning:", message)
    print("Included ten static views." if any(tab["tab"] == "Static displays" for tab in data["tabs"])
          else "Fleet only. No static-after.json found.")
    print("Validated in memory." if args.check else f"Wrote index.html and comparison.csv in {HERE}")


if __name__ == "__main__":
    main()
