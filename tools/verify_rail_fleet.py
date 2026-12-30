"""Validate the saved Rail Drive fleet evidence and generated viewer.

Run from the checkout with Python 3.10+. This checks the recorded Studio
results. See benchmarks/engineer/fleet/README.md for a fresh Studio run.
"""
from __future__ import annotations

from collections import Counter
from hashlib import sha256
import json
import math
from pathlib import Path
import re

import fleet_report as viewer

ROOT = viewer.ROOT
FOLDER = viewer.RESULTS.parent
HALF_HOURLY = "stock-026"


def require(condition, *where):
    if not condition:
        raise ValueError(" ".join(map(str, where)))


def matching(rows, keys, name):
    indexed = viewer.by_id(rows)
    require(len(indexed) == len(rows), name, "duplicate ID")
    require(set(indexed) == keys, name, "mismatched IDs", sorted(set(indexed) ^ keys))
    return indexed


def check_sources(meta, digest):
    files = meta["source"]
    require(meta["place"] == 5690559708 and meta["studsPer56In"] == 6.4, "target game or scale")
    require(len({s["file"] for s in files}) == len(files) == len({s["studio"] for s in files}) == 17, "source count")
    for item in files:
        path = ROOT / item["file"]
        source = path.read_text("utf-8")
        actual = sha256(source.encode()).hexdigest().upper()
        if actual != item["sha256"] and "workspaceSha256" in item:
            # Another project can have a newer, uninstalled copy. Verify its
            # exact digest and reproduce the entire source measured in Studio.
            require(actual == item["workspaceSha256"], "Workspace changed", path)
            lines = source.splitlines(keepends=True)
            for start, stop, previous in reversed(item["studioLines"]):
                lines[start:stop] = [previous]
            actual = sha256("".join(lines).encode()).hexdigest().upper()
            print(item["file"], "has a separate workspace revision. Checked both revisions.")
        require(actual == item["sha256"], "Changed since test", path)
        if path.name == "RailValveCurves.luau":
            require(actual == digest, "rebake discrepancy")
    print(len(files), "recorded Studio source digests verified")


def check_roster(r):
    ids = set(r["specs"])
    cars = r["pickup"]["sets"]
    steam = {k for k, s in r["specs"].items() if s.get("psi")}
    diesel = {k for k, s in r["specs"].items() if s.get("hp")}
    replicas = {k for k, s in r["specs"].items() if s.get("replica")}
    require(r["spawn"]["cabViews"] == 110, "forward cab mounts")
    labels = r["spawn"]["names"]
    require(set(labels) == set(r["roster"]) and len(labels) == 74, "spawn labels")
    require(all(x and "Rail Drive" not in x for x in labels.values()) and r["spawn"]["remoteNames"] == 60, "train names")
    require((r["spawn"]["probes"], r["spawn"]["replaced"], r["spawn"]["boxes"]) == (151, 40, 5), "crew fittings")
    require(len(ids) == 60 and len(steam) == 54, "engine count")
    require(diesel == {"stock-053", "stock-065", "stock-076", "stock-093"}, "diesels")
    require(replicas == {"stock-017", "stock-057"}, "replicas")
    for k, weight in (("stock-017", 29800), ("stock-057", 24000)):
        require(r["specs"][k]["weight"] == weight and r["specs"][k]["pull"] == 0, k, "replica rating")
    require(ids == steam | diesel | replicas and not ids.intersection(cars), "class coverage")
    require(set(r["roster"]) == ids | set(cars) and len(cars) == 14, "roster")
    require("stock-090" in cars and "stock-094" in steam, "Thomas or Santa Fe assignment")
    for excluded in (60, 80, 81, 82, 83, 84, 87, 88, 92, 103, 765):
        require(f"stock-{excluded:03d}" not in r["roster"], "scope", excluded)
    for group in ("spawn", "motion", "pickup", "geometry", "render", "cab", "cars", "tow", "road"):
        require(r[group]["errors"] == [], group, r[group]["errors"])
    spawn = r["spawn"]
    require(spawn["ok"] == 74 and spawn["remaining"] == spawn["loose"] == 0, "spawn or cleanup")
    require(spawn["engines"] == 60 and set(spawn["devices"]) == ids and spawn["crew"] == 50, "spawn coverage")
    ports = {k: 2 for k in ids}
    ports.update({k: 2 * v["cars"] for k, v in cars.items()})
    require(spawn["ports"] == ports and sum(ports.values()) == 250, "coupling points")
    require(all(spawn["assets"].values()) and len(spawn["assets"]) >= 30, "spawn assets")
    require(spawn["sets"] == {k: v["cars"] for k, v in cars.items()}, "car count by set")
    require(sum(spawn["sets"].values()) == spawn["cars"] == 65 and r["pickup"]["ok"] == 14, "pickup coverage")
    require(cars[HALF_HOURLY]["weight"] == r["meta"]["loadedLb"] == 602000, "reference weight")
    motion = r["motion"]
    require(motion["ok"] == 60 and motion["unpowered"] == 2 and not motion["noRotation"], "displacement test")
    print(len(steam), "steam,", len(diesel), "diesel,", len(replicas), "replicas and", len(cars), "car sets")
    return ids, steam, diesel, replicas


def check_gear(r, ids, steam, diesel):
    geo = r["geometry"]
    rows = matching(geo["rows"], ids, "mechanisms")
    require(geo["turnStep"] == 2, "angular increment")
    parts = ("drivers", "idlers", "main", "side", "cross", "links")
    totals = Counter()
    poses, checks = 0, 0
    for k, g in rows.items():
        expected = 0 if k in diesel or k == "stock-017" else 2
        require(g["cross"] == g["main"] == expected, k, "main rod")
        require(g["side"] == (0 if k in diesel else 2), k, "side rod")
        require(g["drivers"] >= 2 and g.get("seating", 0) < .005, k, "rolling gear")
        require(g["settings"] == (17 if k in steam and k != "stock-031" else 1), k, "reversing gear")
        require(g["worst"] <= .010 and not g.get("trouble"), k, "pin error")
        for key in parts:
            totals[key] += g[key]
        poses += g["settings"] * 361 * sum(g[p] for p in parts)
        checks += g["settings"] * 361 * g["pins"]
    require(totals == dict(drivers=192, idlers=289, side=112, main=110, cross=110, links=1091), totals)
    require(poses == geo["poses"] == 11471136, "transforms", poses)
    require(sum(g["pins"] for g in rows.values()) == geo["pairs"] == 2318 and checks == 14075390, "pins", checks)
    require(max(g["worst"] for g in rows.values()) == geo["peak"], "peak")
    valves = r["valves"]
    require((valves["gearSettings"], valves["wheelPositions"]) == (65, 720), "valve bake")
    require(len({v["class"] for v in valves["results"]}) == 11, "valve layouts")
    for v in valves["results"]:
        for setting in ("forward", "reverse"):
            for side in v[setting]:
                target = {"D16sb": 6, "A5s": 5, "K4s": 7}.get(v["class"])
                stroke = side["strokeIn"]
                require(stroke > 0 and (target is None or abs(stroke - target) < .055), v["class"], setting)
                if v["class"] in ("J", "M"):
                    full = 8.5 if v["class"] == "J" else 6.8
                    require(abs(stroke - full) < .04 and len(v["yokeStopsRad"]) == 2, v["class"], "Baker gear")
    lib, rec = r["library"], r["recovery"]
    require((lib["name"], lib["version"], lib["groups"], lib["parts"]) == ("RailTruckParts", 6105, 12, 103), "library")
    require(len(rec["rows"]) == 41 and rec["n"] == sum(v["n"] for v in rec["rows"]) == 526, "restoration")
    require(rec["colors"] == 0 and rec["max"] < .011 and rec["angle"] < .001, "archived parts")
    print(f'{poses:,} transforms, {checks:,} pin checks, largest error {geo["peak"]:.6f} stud')



def check_braking(k, data, with_cars=True):
    s, d = data["service"], data["dump"]
    require(0 < d["sec"] < s["sec"] and 0 < d["feet"] < s["feet"], k, "stops")
    require(s["cyl"] == s["peak"] == s["psi"] == 64, k, "service")
    require(d["cyl"] == 68 and d["peak"] == 77 and d["psi"] == 0, k, "emergency")
    if with_cars:
        require(s["car"] == 64 and d["car"] == 77, k, "car brake")
        require(0 < d["carBuildSec"] < s["carBuildSec"], k, "propagation")


def check_performance(r, ids, steam, diesel, replicas):
    specs, sets = r["specs"], r["pickup"]["sets"]
    perf = matching(r["performance"]["fleet"], ids, "flat")
    old = matching(r["before"]["fleet"], ids, "baseline")
    checks = r["performance"]["checks"]
    powered = steam | diesel
    require(len({perf[k]["kind"] for k in powered}) == len(checks["envelope"]) == 15, "powered classes")
    require(sum("drop" in old[k]["loaded"] for k in powered) == 15, "baseline dropped readiness")
    require(sum("t15" not in old[k]["loaded"] for k in powered) == 11, "baseline 15 mph")
    for kind, shorter in (("service", 25), ("dump", 2)):
        differences = [perf[k]["loaded"][kind]["feet"] - old[k]["loaded"][kind]["feet"] for k in powered]
        require(sum(x < 0 for x in differences) == shorter and 0 not in differences, kind, "baseline comparison")
    for k, row in perf.items():
        spec, name = specs[k], row["kind"]
        require(name == spec.get("class", spec["family"]), "profile", k)
        if k in replicas:
            require(row["solo"] == row["parted"] == spec["pull"] == 0, "replica drive", k)
            require(row["towed"] == spec["limit"] == 20, "replica ceiling", k)
            continue
        for mode in ("loaded", "light"):
            v = row[mode]
            require(v["id"] == k and v["lb"] == spec["weight"] + (602000 if mode == "loaded" else 0), k, mode, "mass")
            require("drop" not in v and 0 < v["t15"] < 180 and v["ready"] > 0 and v["reverse"] < 0, k, mode, "motion")
            require(15 <= v["top"] <= spec["limit"] + .1 and v["rvmax"] == spec.get("reverse", spec["limit"]), k, mode, "ceiling")
            check_braking(k, v, mode == "loaded")
            if k in steam:
                require(0 < v["remainingGal"] < spec["gallons"] and 0 < v["remainingCoal"] < spec["coal"], k, "supplies")
                require(.8 * spec["psi"] < v["finalPSI"] <= spec["psi"], k, mode, "boiler")
            else:
                require(spec["idleGPH"] < v["flow"] <= spec["ratedGPH"] and 0 < v["fuel"] < spec["tankGal"], k, "fuel")
        check_braking(name, checks["envelope"][name])
        require(15 <= checks["envelope"][name]["mph"] <= spec["limit"], name, "ten minutes")
        pump, c = checks["recovery"][name], checks[name]
        require(pump["min"] < pump["cutIn"] < pump["full"] and 0 < pump["secondCutout"] < 100, name, "compressor")
        require(0 < c["slipAt"] <= 3 and c["up"] < c["flat"] < c["down"] and c["independent"] == (45 if k in steam else 50), name, "gradient/independent")
        if k in steam:
            require(c["beats"] == 4 and c["glassAfterFeed"] > c["glassBeforeFeed"] and c["safeties"] >= 2, k, "steam")
        else:
            for f in ("rpm", "notches"):
                require(len(set(c[f])) == 8 and sorted(c[f]) == c[f], k, f)
            kind = "ge" if name == "GE 44-ton" else "sw"
            motor, fuel = checks["motors"][kind], checks["fuel"][kind]
            require(motor["recovered"] == spec["pull"] > motor["limit"] == spec["continuous"], k, "heating")
            require(fuel["emptySpeed"] > 0 and fuel["restart"] > 0 and 0 < fuel["after"] < fuel["capacity"] == spec["tankGal"], k, "dry tank")
    air = checks["air"]
    require(air["graduated"] == [16, 32, 48, 64] and air["slide"], "automatic and slide")
    require(air["reapplied"] < air["recharged"] == 64 and air["peak"] == air["cars"] == 77 and air["settled"] == 68, "air recovery")
    require(checks["water"]["low"] < checks["water"]["recovered"], "boiler recovery")
    for key in ("service", "dump"):
        trials = [trial[key] for trial in checks["step"]]
        require(max(trials) - min(trials) < 3, key, "time step sensitivity")
    require(r["tuning"]["pullRatio"] == 2, "live override")
    matrix = r["matrix"]
    require(len(matrix) == 812, "load cases")
    require({(v["engine"], v["set"]) for v in matrix} == {(k, s) for k in powered for s in sets}, "load coverage")
    for v in matrix:
        require(v["weight"] == specs[v["engine"]]["weight"] + sets[v["set"]]["weight"], "set weight", v)
        require(0 < v["t15"] < 180 and 0 < v["emergency"] < v["service"], "set performance", v)
        require(0 < v["emergencySec"] < v["serviceSec"], "braking time", v)
    print("116 powered level runs, 15 powered classes, 812 measured loads and 1,624 stops")


def check_track(r, powered):
    track = r["track"]
    by_id = matching(track["mainline"], powered, "track")
    for k, row in by_id.items():
        require(row["lb"] == r["specs"][k]["weight"] + 602000 and abs(row["gap"] - 1.05) < .1, k, "coupled test")
        s, d = row["service"], row["emergency"]
        require(15 <= s["v"] <= 15.1 and 15 <= d["v"] <= 15.1 and s["feet"] > d["feet"] > 0, k, "coupled stops")
    require(len(track["replicas"]) == 4 and {v["face"] for v in track["replicas"]} == {-1, 1}, "replica pickup")
    require(all(0 < x["speed"] <= 20 for x in track["replicas"]), "replica tow")
    event = matching(track["event"], {"stock-017", "stock-057"}, "event trains")
    for k, h in (("stock-017", "stock-065"), ("stock-057", "stock-076")):
        pair = event[k]
        require(pair["helper"] == h and pair["limit"] == 20 and pair["parted"], k, "event helper")
        require(pair["trailing"] == 602000 + r["specs"][k]["weight"], k, "replica weight")
        require(pair["lb"] == pair["trailing"] + r["specs"][h]["weight"], k, "total event weight")
        for way, sign, pressure in (("push", 1, 64), ("pull", -1, 77)):
            leg = pair[way]
            require(leg["cylinder"] == pressure and .1 < leg["pipeDelay"] < leg["stop"], k, way, "event air")
            require(15 <= sign * leg["mph"] <= 15.2 and leg["time"] > 1, k, way, "event run")
        require(pair["push"]["feet"] > pair["pull"]["feet"] > 0, k, "event stop")
    slip = track["slip"]
    require(0 < slip["at"] <= 2.2 and slip["rim"] > slip["sanded"] >= slip["mph"] > 0, "pusher slip")
    single, ge, steam = track["power"]
    require(ge["speed"][0] > single["speed"][0] and steam["speed"][-1] > ge["speed"][-1], "helper power")
    require(len(track["triple"]["effort"]) == 3 and min(track["triple"]["effort"]) > 0, "multiple units")
    curve = matching(r["curve"], powered, "curve")
    require(sum(g["count"] for g in curve.values()) == 89430 and sum(g["truck"] > 0 for g in curve.values()) == 20, "curves")
    for k, g in curve.items():
        require(g["count"] == 330 * g["frames"] and g["error"] < .15 and g["dz"] > 130, k, "curve course")
        require(g["rail"] < .12 and g["lateral"] < .02 and g["pin"] < .005, k, "swinging truck")
    require(len(r["grades"]) == 3, "grade checks")
    for v in r["grades"]:
        require(v["minGrade"] < 0 < v["maxGrade"] and v["samples"] and v["climb"], v["name"], "grade")
        require(v["fast"] > v["slow"] > 0 and v["axles"] == 30, v["name"], "grade response")
        require(v["pivotError"] < .02 and v["gap"] < .15, v["name"], "coach pivot and coupling")
        if v["dir"] == -1:
            require(.25 < v["truckYawDegrees"] < 15, v["name"], "loaded truck swing")
        else:
            require(v["minGrade"] <= -15 and v["maxGrade"] >= 15, v["name"], "loaded ascent")
    lady = r["lady"]
    require(lady["templates"]["empty"] == len(lady["templates"]["doubles"]) == 2, "Lady template duplicates")
    for role in ("before", "after"):
        trials = lady[role]
        require(len(trials) == 3 and all(x["id"] == "stock-031" for x in trials), "Lady comparison", role)
        for v in trials:
            require(len(v["check"]) == 4 and sum(t[0] for t in v["check"]) >= 5, "Lady observation interval")
            require(v["oneSided"] == (role == "before"), "Lady links", role)
            for _, own, mate, other_own, other_mate in v["check"]:
                require(other_own and other_mate and own == mate == (role == "after"), "Lady references", role)
    line = matching(r["line"], powered, "line")
    links, miles, samples = 0, 0, 0
    for k, row in line.items():
        spec = r["specs"][k]
        require(row["frames"] == 14 and row["axles"] == 30 and row["lb"] == by_id[k]["lb"], k, "line consist")
        require(row["axial"] < .18 and row["maxStroke"] < .2 and row["maxYaw"] < 20, k, "couplers")
        require([c["index"] for c in row["couplers"]] == [7, 1], k, "client sample locations")
        for c in row["couplers"]:
            require(c["oneSided"] is False, k, "incomplete coupler references")
            require(c["closure"] < .012 and c["jaw"] < .012 and c["rotation"] < .003, k, "jaws")
            require(c["travel"] < .21 and c["alignment"] < .015, k, "shank")
        out, home = row["outbound"], row["home"]
        require(out["max"] >= 1.5 and home["min"] <= -1.5 and out["z"] > 8300 and row["returnError"] < 400, k, "route")
        require(row["readings"] == 2 * (out["time"] + home["time"]), k, "telemetry")
        links += 7 * row["readings"]
        if "psi" in spec:
            require(0 < home["coal"] < out["coal"] < spec["coal"], k, "coal use")
            require(0 < home["water"] < out["water"] < spec["gallons"], k, "water use")
        else:
            require(0 < home["fuel"] < out["fuel"] < spec["tankGal"], k, "diesel use")
        for leg in (out, home):
            require(25000 < leg["studs"] < 27000 and 0 < leg["time"] < 2300 and leg["minimumAir"] >= 85, k, "leg")
            require(0 < leg["stopFeet"] < 420 and 0 < leg["approach"] <= leg["top"] <= 20, k, "station stop")
            trace = leg["trace"]
            require(len(trace) == 107 and 0 <= leg["studs"] - trace[-1][10] < 250, k, "trace length")
            for i, p in enumerate(trace):
                require(len(p) == 12 and all(math.isfinite(x) for x in p), k, i, "trace format")
                require(0 <= p[10] - i * 250 < 25 and 0 <= p[3] <= leg["top"], k, i, "distance or speed")
                require(leg["min"] <= p[4] <= leg["max"] and (trace[i-1][5] if i else 0) < p[5] <= leg["time"], k, i, "time or grade")
                require(leg["minimumAir"] <= p[6] <= leg["maximumAir"] and 0 <= p[9] <= 64 and 0 <= p[11] <= 8, k, i, "air or power")
                if "psi" in spec:
                    require(0 < leg["minimumBoiler"] <= p[7] <= leg["maximumBoiler"] <= spec["psi"], k, i, "boiler")
                else:
                    require(spec["idleRPM"] <= p[7] <= spec["maxRPM"], k, i, "engine speed")
            miles += leg["studs"] * 56 / 12 / 6.4 / 5280
            samples += len(trace)
    print(f"{len(line)} round trips, {miles:.2f} model miles, {samples:,} samples and {links:,} coupling readings")


def check_render(r, ids, steam, diesel):
    motors = matching(r["render"]["rows"], ids, "visible motion")
    geometry = viewer.by_id(r["geometry"]["rows"])
    signals = set()
    count = Counter()
    for k, v in motors.items():
        g = geometry[k]
        expected = sum(g[p] for p in ("drivers", "idlers", "side", "main", "cross", "links"))
        require(v["motors"] == v["visible"] == expected and not (v["errors"] or v["hidden"] or v["still"]), k, "visible joints")
        require(v["worst"] < .015 and v["radians"] < .005, k, "client pose")
        bell = r["spawn"]["devices"][k].get("Bell", 0)
        require(bell == r["spawn"]["devices"][k].get("Clapper", 0), k, "incomplete bell")
        if bell:
            require(v["cordSpans"] > 0 and min(v["swing"], v["strike"]) > .08 and v["bellRest"] < .01, k, "bell motion")
        if v["cordSpans"]:
            require(v["cordTravel"] > .02 and v["cordRest"] < .01, k, "bell cord")
        require(v["whistleLoaded"] and v["bellLoaded"] and not v["missingAudio"], k, "audio")
        signals.update((v["whistle"], v["bell"]))
        if k in steam:
            require(v["stacks"] == 1 and v["drains"] == 4 and v["valves"] == (4 if r["specs"][k]["family"] == "J" else 2), k, "steam ports")
        else:
            require(v["drains"] == v["valves"] == 0, k, "unexpected steam")
            if k in diesel:
                require(v["pickupPipes"] == v["stacks"] == (2 if "fieldUp" in r["specs"][k] else 1), k, "exhausts")
                require(v["loadPitch"] > v["idlePitch"] > 0 and min(v["idleGain"], v["loadGain"]) > 0, k, "diesel audio")
            else:
                require(v["stacks"] == 0, k, "replica stack")
        expected = 2 * (v["stacks"] + v["valves"]) + v["drains"] + (2 if k in steam else 0)
        require(v["emitterChecks"] == expected and v["minDot"] > .999, k, "emitter angles")
        for key in ("motors", "emitterChecks", "samples", "valves", "stacks", "drains", "audio"):
            count[key] += v[key]
    require(count == dict(motors=1904, samples=519, valves=112, stacks=60, drains=216, emitterChecks=668, audio=1628), "totals", count)
    require(sum("swing" in v for v in motors.values()) == 16, "articulated bells")
    require(sum(bool(v["cordSpans"]) for v in motors.values()) == 37, "bell pulls")
    require(sum(v["cordSpans"] for v in motors.values()) == 53, "bell rope spans")
    require(len(signals) == 32, "unique horns, bells and whistles")
    require(all(a["rms"] > 0 and a["peak"] > 0 for a in r["audio"]), "silent asset")
    for name, v in r["porter"].items():
        open_now = name == "safety"
        require(v["SafetyValves"] == (2 if open_now else 0), name, "pop valve count")
        require(v["WorkingPSI"] == 180 and v["BoilerPSI"] <= 180, name, "pressure")
        require(bool(v.get("WhistleActive")) == (name == "whistle"), name, "whistle")
        require(v["stack"]["axis"] == [0, 1, 0] and v["stack"]["origin"] == [11.21, 15.58, .07], name, "stack")
        require(v["whistle"]["origin"] == [-5.3, 14.02, .67], name, "whistle point")
        require(v["whistle"]["cloud"] == (name == "whistle") and v["whistle"]["axis"] == [0, 1, 0], name, "whistle steam")
        require(len(v["valves"]) == 2, name, "Porter valves")
        for side, jet in zip((-1, 1), v["valves"]):
            require(jet["origin"] == [-6, 12.43, round(.08 + 1.82 * side, 2)], name, side, "Porter valve point")
            require(jet["axis"] == [0, .91, .42 * side] and jet["jet"] == jet["cloud"] == open_now, name, side, "Porter vent")
    cars = r["cars"]
    vehicle_ids = {f"{k}/{i+1}" for k, n in r["spawn"]["sets"].items() for i in range(n)}
    car_rows = matching(cars["rows"], vehicle_ids, "cars")
    for k, v in car_rows.items():
        require(v["trucks"] and v["axles"] in (4, 6) and v["worst"] < .015 and v["angle"] < .01, k, "truck")
    require(sum(v["axles"] for v in car_rows.values()) == cars["axles"] == 272 and cars["trucks"] == 130, "car wheels")
    print(count["motors"], "visible engine joints,", count["emitterChecks"], "emitter directions and", cars["axles"], "car axles")


def check_cabs(r, ids, diesel, replicas):
    specs = r["specs"]
    cab = r["cab"]
    require(cab["remote"] == cab["driver"] == 60 and cab["fireman"] == 50 and not cab["fit"], "cab coverage")
    controls = matching(cab["rows"], ids, "cabs")
    for k, row in controls.items():
        require(("fireman" in row) == specs[k]["crew"], k, "crew")
        label = r["spawn"]["names"][k]
        require(row["driver"]["heading"] == label, k, "engineer title")
        require(all(v["display"] == label and "Rail Drive" not in v["heading"]
                    for role, v in row.items() if role != "id"), k, "display name")
        require("view" not in row["remote"], k, "remote camera")
        for role in (("driver", "fireman") if "fireman" in row else ("driver",)):
            x, y, z, dx, dy, dz, ahead, distance = row[role]["view"]
            require(row[role]["restored"], k, role, "camera or crew visibility")
            require(ahead and dx > .94 and 2 <= distance < 5, k, role, "first person view")
            require(9 < y < 19 and 1 < abs(z) < 8 and (z > 0) == (role == "driver"), k, role, "cab eye")
            require(abs(dx**2 + dy**2 + dz**2 - 1) < .003, k, role, "camera direction")
        for role in ("driver", "remote"):
            hud = row[role]
            require(hud["name"] and hud["air"] and hud["status"], k, role)
            if k in replicas:
                require("HELPER" in hud["status"], k, role, "helper")
            elif k in diesel:
                require(hud["coldLock"] and "gal" in hud["fuel"] and hud["boiler"] == "P O W E R", k, role, "diesel")
            else:
                require(hud["boiler"] == "B O I L E R", k, role, "boiler")
    render = viewer.by_id(r["render"]["rows"])
    towed = matching(r["tow"]["rows"], replicas, "tow")
    for k, v in towed.items():
        require(v["helper"] in ids - replicas and v["moving"] == render[k]["motors"], k, "towed movement")
        require(v["speed"] * v["returnSpeed"] < 0 and 0 < abs(v["contact"]) < 4 and v["travel"] > 1, k, "pickup")
        require(v["limit"] == 20 and v["load"] == specs[k]["weight"], k, "replica load")
        require((v["air"], v["service"], v["dump"]) == (90, 64, 77), k, "replica brakes")
        require(v["cut"]["signal"] and "HELPER REQUIRED" in v["cut"]["after"] and v["cut"]["solo"] == 0, k, "replica cut")
    road = matching(r["road"]["rows"], ids - replicas, "road")
    for k, row in road.items():
        require(row["joints"] == render[k]["visible"] and not row["static"], k, "driving animation")
        require(row["fwd"] >= 5 and row["reverse"] <= -5 and row["force"] > 0, k, "real-time drive")
        require(row["horn"] and row["air"] >= 90 and 0 < row["ready"] < row["duration"], k, "startup")
        require(0 < row["before"] < row["after"] and row["endFeet"] < row["after"], k, "distance")
        require(row["service"] == 64 and row["emergency"] == 77 and 68 <= row["stopped"] <= 77, k, "real-time braking")
        if k in diesel:
            require(row["rpm"] > 0 and row["loadedFuel"] > row["idleFuel"] > 0, k, "loaded burn")
            require(row["tank"] == specs[k]["tankGal"], k, "refill")
        else:
            require(0 < row["boiler"] <= specs[k]["psi"], k, "steam pressure")
    for v in r["fuelButton"].values():
        require(v["before"]["speed"] == 0 and v["before"]["psi"] > 0, "refuel interlock")
        require(v["after"]["stamp"] > 0 and v["after"]["text"] == "Filled", "refuel button")
    print("170 cab and remote checks, 2 helper tests,", len(road), "real-time drives")

def check_rolling(r):
    geometry = viewer.by_id(r["geometry"]["rows"])
    vehicles = matching(r["road"]["rows"] + r["tow"]["rows"], geometry, "rolling trials")
    errors, frames = [], 0
    for key, row in vehicles.items():
        g = geometry[key]
        for label, sign in (("rollForward", 1), ("rollReverse", -1)):
            v = row[label]
            frames += v["samples"]
            distance = v["studs"]
            require(v["maxStep"] < math.pi / 2 and v["samples"] > 30 and v["slip"] == 0, key, label, "sample quality")
            require(distance * sign > 10, key, label, "direction")
            count = Counter(wheel[0] for wheel in v["wheels"])
            require(count == Counter(D=g["drivers"], W=g["idlers"]), key, label, "axle count")
            for kind, radius, radians, arc in v["wheels"]:
                require(radius > 0 and abs(radius * radians - arc) < .0001 * (abs(radians) + radius + 1), key, kind, label, "radius or arc")
                if kind == "D":
                    require(radians * sign >= 3.11 * math.tau, key, label, "driver turns")
                error = abs(arc / distance - 1)
                require(error < .02, key, label, kind, "rolling error", error)
                errors.append(error)
    require(len(errors) == 962, "rolling coverage")
    print(f"{len(errors)} signed axle distances across {frames:,} frames, worst difference {100 * max(errors):.3f}%")


def check_duty(r, steam, diesel):
    specs = r["specs"]
    by_kind = {x["kind"] for x in r["performance"]["fleet"] if x["id"] in steam | diesel}
    steam_kinds = {specs[k].get("class", specs[k]["family"]) for k in steam}
    require(set(r["duty"]) == by_kind and set(r["depletion"]) == steam_kinds, "operating coverage")
    for name, v in r["duty"].items():
        spec = specs[v["id"]]
        require(name == spec.get("class", spec["family"]), name, "duty assignment")
        require(0 < v["outTime"] < v["stopTime"] < 2700 and v["minAir"] >= 90, name, "duty time or air")
        for leg in ("outFeet", "returnFeet"):
            require(abs(v[leg] - 4.5 * 5280) < 100, name, leg)
        if name in steam_kinds:
            require(0 < v["lowestBoiler"] <= spec["psi"] and 45 <= v["lowestGlass"] <= 70, name, "duty boiler")
            for supply, capacity in (("water", "gallons"), ("coal", "coal")):
                used = v["use"][supply]
                require(0 < v["idle"][supply] < used < spec[capacity], name, "consumption", supply)
                require(0 < v["finish"][supply] < v["start"][supply] <= spec[capacity], name, "reserve", supply)
                case = r["depletion"][name][supply]
                require(case["id"] == v["id"] and 0 < case["empty"] < case["cut"] < case["stop"], name, "cutoff", supply)
                require(0 < case["psi"] <= spec["psi"] and .8 * spec["psi"] - 1 <= case["recharged"] <= spec["psi"], name, "reheat")
                require(0 < case["speed"] <= spec["limit"] and 0 < case["recovery"] <= 500 and case["restart"] > 0, name, "restart")
            require(abs(v["use"]["water"] * 8.34 / v["use"]["coal"] - v["use"]["ratio"]) < .06, name, "evaporation ratio")
        else:
            require(0 < v["idle"]["fuel"] < v["use"]["fuel"] < spec["tankGal"], name, "duty fuel")
            require(abs(v["finish"]["fuel"] + v["use"]["fuel"] - v["start"]["fuel"]) < .01, name, "fuel accounting")
    print("15 duty cycles and 26 steam depletion and restart tests")


def check_audio(r, steam):
    road = viewer.by_id(r["road"]["rows"])
    travel = {row["class"]: row for row in r["valves"]["results"]}
    readings, errors = [], []
    for k, row in road.items():
        if k not in steam:
            require("cadence" not in row and "backwards" not in row, k, "diesel chuff")
            continue
        engine = r["specs"][k]
        kind = "E7s" if engine.get("class") == "E7s" else engine["family"]
        for bank, direction, sign in (("cadence", "forward", 1), ("backwards", "reverse", -1)):
            v = row[bank]
            require(v["frames"] > 30 and 3.11 <= v["turns"] < 3.3 and v["endMPH"] * sign > 2, k, direction, "wheel motion")
            require(v["onsets"] in (12, 13) and v["missed"] == 0, k, direction, "beat sequence", v)
            require(abs(v["beatsPerTurn"] - 4) < .16 and abs((v["onsets"] - 1) / v["span"] - v["beatsPerTurn"]) < .014, k, direction, "beat rate")
            readings.append(v["beatsPerTurn"])
            if kind == "Lady":
                require(not v["stemIn"], k, "unexpected stems")
                continue
            require(len(v["stemIn"]) == 2, k, direction, "rendered stem count")
            for measured, reference in zip(v["stemIn"], travel[kind][direction]):
                diff = abs(measured - reference["strokeIn"])
                require(diff < .12, k, direction, "rendered stroke", measured, reference)
                errors.append(diff)
    require(len(errors) == 212, "stem checks")
    print(f"{len(readings)} exhaust samples at {min(readings):.2f}–{max(readings):.2f} clip starts per revolution")
    print(f"{len(errors)} rendered valve strokes within {max(errors):.3f} in of calculation")


def check_report(r):
    data = viewer.report_data(r)
    gallery = data["gallery"]
    require(set(v[0] for v in gallery.values()) == set(data["families"]) | {"Cars"}, "Studio view coverage")
    photos = set()
    for key, engine in data["engines"].items():
        image = engine["photo"]
        require(gallery[image][0] == engine["kind"], "wrong exterior photo", key)
        if not engine["spec"].get("replica"):
            require(image == key, "missing individual view", key)
        digest = sha256((viewer.OUT / (image + ".jpg")).read_bytes()).hexdigest()
        require(digest not in photos, "duplicate exterior", key)
        photos.add(digest)
    require(len(photos) == 60, "exterior coverage")
    detail_kinds = {kind for key, (kind, _, _) in gallery.items() if key not in data["engines"]}
    expected_kinds = {engine["kind"] for engine in data["engines"].values()} | {"Cars"}
    require(detail_kinds == expected_kinds, "missing or unassigned detail groups", detail_kinds ^ expected_kinds)
    for name, (_, label, caption) in gallery.items():
        photo = (viewer.OUT / (name + ".jpg")).read_bytes()
        require(label and caption and photo.startswith(b"\xff\xd8") and photo.endswith(b"\xff\xd9"), name, "Studio view")
    rendered = (viewer.OUT / "review.html").read_text("utf-8")
    require(rendered == viewer.render(data), "Run python tools/fleet_report.py to update the report")
    version = r["meta"]["savedVersion"]
    require(isinstance(version, int) and version > 0, "development save")
    for document in (ROOT / "RAIL-DRIVE-REVIEW.md", ROOT / "RAIL-FLEET.md", FOLDER / "README.md"):
        contents = document.read_text("utf-8")
        if document.parent == ROOT:
            require(str(version) in contents, document, "missing build number")
        for link in re.findall(r"\]\(([^)]+)\)", contents):
            if link.startswith(("https://", "http://", "#")):
                continue
            path = document.parent / link.split("#", 1)[0]
            require(path.exists(), document, "broken link", link)
    print(f"{len(gallery)} Studio views, report build, local links and development version {version} verified")


def main():
    r = json.loads(viewer.RESULTS.read_bytes())
    check_sources(r["meta"], r["reproducedSHA256"])
    ids, steam, diesel, replicas = check_roster(r)
    check_gear(r, ids, steam, diesel)
    check_performance(r, ids, steam, diesel, replicas)
    check_duty(r, steam, diesel)
    check_track(r, steam | diesel)
    check_render(r, ids, steam, diesel)
    check_cabs(r, ids, diesel, replicas)
    check_audio(r, steam)
    check_rolling(r)
    check_report(r)


if __name__ == "__main__":
    main()
