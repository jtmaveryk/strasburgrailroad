"""Validate isolated Studio render pairs and list the per-train tradeoffs."""
import argparse
import csv
import io
import json
import math
import re
from collections import Counter
from pathlib import Path
from statistics import median


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"
RAW = ROOT / "benchmarks" / "mesh" / "render-pairs.json"
METRICS = ("netTri", "netDraw", "fps", "ms", "p95", "cpu", "gpu", "frames", "blankTri", "blankDraw",
           "triP10", "triP90", "visible", "parts", "loadSec")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def matches_mesh(resource, ids):
    # A content callback can supply a raw ID, rbxassetid URI or asset delivery URL.
    return not set(re.findall(r"\d+", resource)).isdisjoint(ids)


def validate(trials, ledger, roster):
    catalog = {m["id"]: m for m in ledger["models"] if m["mode"] == "catalog"}
    active = {r["id"] for b in roster for r in b["rows"]}
    engines = {r["id"] for b in roster for r in b["rows"] if r["cabs"]}
    require((len(catalog), len(active), len(engines)) == (101, 83, 69), "Incorrect fleet size")
    rows = {}
    conditions = set()
    for batch in trials:
        info = {m["id"]: m for m in batch["info"]}
        view = batch["result"]
        conditions.add((view["quality"], view["viewport"], view["fov"], round(view["clock"], 3)))
        require(not view.get("error") and len(view["rows"]) == len(info) == len(batch["info"]), "Failed batch")
        for capture in view["rows"]:
            key = capture["id"]
            require(key in catalog and key not in rows and not capture.get("invalid"), key + " invalid or duplicate")
            m, source = catalog[key], info[key]
            require(m["name"] == source["name"] and source["after"]["faces"] == m["meshFaces"], key + " ledger")
            order = "AB" if int(key[-3:]) % 2 else "BA"
            require(capture["sequence"] == order and 2 < capture["range"] < 1800, key + " view")
            kind = "Locomotives" if key in engines else "Car sets" if key in active else "Unlisted"
            pair = dict(id=key, name=m["name"], kind=kind, order=capture["sequence"], range=capture["range"])
            for k, version in (("A", "before"), ("B", "after")):
                t = {**capture[k], **source[version]}
                require(t["valid"] and t["parts"] == m[version]["parts"] and 0 < t["visible"] <= t["parts"],
                        key + " geometry")
                require(all(math.isfinite(t[field]) and t[field] >= 0 for field in METRICS), key + " metrics")
                require(t["netTri"] == t["tri"]-t["blankTri"] > 200 and t["netDraw"] == t["draw"]-t["blankDraw"] > 0,
                        key + " background")
                require(t["blankTri"] < 20000 and t["frames"] >= 18 and t["fps"] > 0 and
                        t["triP10"] <= t["tri"] <= t["triP90"] and
                        t["triP90"]-t["triP10"] <= max(80, .005*t["tri"]), key + " stale or unstable capture")
                missing = set(t.get("misses", []))
                require(not any(matches_mesh(asset, m["assetIds"]) for asset in missing),
                        key + " missing a replacement mesh")
                pair[version] = t
            rows[key] = pair
    require(set(rows) == set(catalog), f"Missing {sorted(set(catalog)-set(rows))}")
    require(len(conditions) == 1, f"Different render conditions {conditions}")
    return [rows[key] for key in sorted(rows)], conditions.pop()


def percent(a, b):
    return 100*(b/a-1)


def sheet(rows):
    body = io.StringIO(newline="")
    cols = ["id", "name", "kind", "order", "range"]
    output = csv.writer(body, lineterminator="\n")
    output.writerow(cols + [k + "_" + side for k in METRICS for side in ("before", "after")]
                    + ["triangle_change_pct", "draw_change_pct", "preload_misses_before", "preload_misses_after"])
    for r in rows:
        a, b = r["before"], r["after"]
        output.writerow([r[c] for c in cols] + [v[k] for k in METRICS for v in (a, b)]
                        + [round(percent(a[k], b[k]), 3) for k in ("netTri", "netDraw")]
                        + [" | ".join(sorted(set(v["misses"]))) for v in (a, b)])
    return body.getvalue()


def report(rows, config):
    quality, viewport, fov, hour = config
    lines = [
        "# Isolated train rendering", "",
        "Each original and conversion was viewed at the same angle and distance in Studio Play. The client "
        "used a copy anchored high above the map with scripts, joints, sounds and particle effects removed. "
        "The camera framed the whole original and stayed fixed for that pair. The order alternated by stock ID.",
        "",
        f"The viewport was {viewport.replace(', ', ' × ')}, quality {quality.split('.')[-1]}, "
        f"vertical field of view {fov}°, clock {hour} hours. Each view warmed for 0.85 seconds after "
        "preloading, then recorded at least 1.85 seconds. Each geometry reading subtracts the immediately "
        "preceding empty view. Frame timing covers the whole client. Instancing, shadows, distance, "
        "object motion and streaming change the cost in the actual yard.", "",
        "Totals add individual views. They are comparisons across the roster and cannot predict a single "
        "scene with the entire catalog. Changes in each row use those sums. The FPS and time columns use "
        "the median across views.", "",
        "| Group | Pairs | Triangles | Change | Draw calls | Change | FPS | Frame P95, ms | GPU, ms |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for group in ("All", "Locomotives", "Car sets", "Unlisted"):
        subset = [r for r in rows if group == "All" or r["kind"] == group]
        def values(k, fn):
            return tuple(fn(r[v][k] for r in subset) for v in ("before", "after"))
        def fmt(num, decimals):
            return " → ".join(f"{x:,.{decimals}f}" for x in num)
        tri = values("netTri", sum)
        draw = values("netDraw", sum)
        lines.append(f"| {group} | {len(subset)} | {fmt(tri, 0)} | {percent(*tri):+.1f}% | "
                     f"{fmt(draw, 0)} | {percent(*draw):+.1f}% | {fmt(values('fps', median), 2)} | "
                     f"{fmt(values('p95', median), 2)} | {fmt(values('gpu', median), 3)} |")
    for key, title in (("netTri", "Triangles"), ("netDraw", "Draw calls")):
        rising = [r for r in rows if r["after"][key] > r["before"][key]]
        falling = sum(r["after"][key] < r["before"][key] for r in rows)
        lines += ["", f"## {title}", "", f"{falling} decreased, {len(rows)-len(rising)-falling} were equal "
                  f"and {len(rising)} increased.", ""]
        if rising:
            lines += ["| Model | Before | After | Increase |", "|---|---:|---:|---:|"]
            for r in sorted(rising, key=lambda v: v["after"][key]-v["before"][key], reverse=True):
                a, b = r["before"][key], r["after"][key]
                name = r["name"].strip().replace("|", " / ")
                lines.append(f"| {r['id']} · {name} | {a:,} | {b:,} | {b-a:+,} ({percent(a,b):+.1f}%) |")
    lines += ["", "## Preloading", "",
              "These counts show how many models reported a failed fetch for a resource at least once. "
              "A preload callback alone cannot establish the cause. The verification rejects any failed "
              "fetch matching a replacement mesh in that train. Raw loadSec timings in the CSV include "
              "cached content, previously loaded assets and failed callbacks. They are unsuitable for "
              "estimating a new player's download time.", ""]
    missed = [Counter(asset for r in rows for asset in set(r[side]["misses"])) for side in ("before", "after")]
    targets = sorted(set(missed[0]) | set(missed[1]))
    if not targets:
        lines.append("No preload failures were recorded.")
    else:
        paths = json.loads(RAW.with_name("preload-paths.json").read_bytes())
        n = sum(bool(r["before"]["misses"]) for r in rows)
        agree = sum(Counter(r["before"]["misses"]) == Counter(r["after"]["misses"]) for r in rows)
        lines += [f"The original and converted callback lists matched, including duplicate counts, "
                  f"on {agree} of {len(rows)} models. The original run had at least one miss on "
                  f"{n} models. No failed resource matched a new mesh ID.", "",
                  "| Resource | Original models | Converted models | Source in templates |",
                  "|---|---:|---:|---|"]
        for k in targets:
            label = k or "Empty identifier"
            numeric = re.findall(r"\d{5,}", k)
            source = "Local font" if "fonts/" in k else "Unspecified"
            if numeric:
                records = list(paths[numeric[-1]].values())
                original = Counter()
                converted = Counter()
                for item in records:
                    target = converted if item["source"] == "RailroadStock" else original
                    target[(item["id"], item["kind"], item["property"])] += item["count"]
                require(original == converted and len(converted) > 0, "Investigate legacy reference " + k)
                source = ", ".join(sorted({v[1] + "." + v[2] for v in converted}))
                source += " · " + ", ".join(sorted({v[0][-3:] for v in converted}))
            lines.append(f"| {label} | {missed[0][k]} | {missed[1][k]} | {source} |")
        followup = json.loads(RAW.with_name("decal-check.json").read_bytes())
        probe = followup["probe"]
        require(probe["typeId"] == 1 and probe["name"] == "Images/CLW1" and
                probe["results"] == [{"id": "rbxassetid://8607056688", "status": "Success"}], "CLW1 load")
        fixed = {m["id"]: m for batch in followup["runs"] for m in batch["result"]["rows"]}
        require(set(fixed) == {"stock-059", "stock-066"}, "Missing CLW1 check")
        for trial in rows:
            if trial["id"] not in fixed:
                continue
            check = fixed[trial["id"]]
            for job, letter in (("before", "A"), ("after", "B")):
                require(check[letter]["valid"] and all(check[letter][field] == trial[job][field]
                        for field in ("netTri", "netDraw")), trial["id"] + " texture costs")
            require(Counter(check["A"]["misses"]) - Counter(check["B"]["misses"]) ==
                    {"rbxassetid://rbxassetid://8607056688": 1} and
                    not (Counter(check["B"]["misses"]) - Counter(check["A"]["misses"])), "CLW1 correction")
        lines += ["", "After the full pass, a second check verified that image 8607056688 loaded "
                  "under its proper name. RDG 1887 and SRC 4 had a repeated rbxassetid prefix. "
                  "The installed decals now keep the previous value in OriginalTrainTexture. "
                  "A second paired render of both trains cleared the two decal failures and returned "
                  "the same triangle and draw counts. The original table retains the first pass.", "",
                  "[Decal repair check](../../benchmarks/mesh/decal-check.json) · "
                  "[Source object paths](../../benchmarks/mesh/preload-paths.json) · "
                  "[Reference lookup](../../benchmarks/mesh/TracePreloads.luau)"]
    lines += ["", "[All models](render-pairs.csv) · [Dashboard](index.html) · "
              "[Raw measurements](../../benchmarks/mesh/render-pairs.json) · "
              "[Camera fixture](../../benchmarks/mesh/RenderPairs.luau)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rows, config = validate(*(json.loads(path.read_bytes()) for path in
                              (RAW, OUT/"conversion.json", RAW.parent/"roadworthy.json")))
    for name, body in (("RENDERING.md", report(rows, config)), ("render-pairs.csv", sheet(rows))):
        if args.check:
            require((OUT/name).read_text(encoding="utf-8") == body, name + " is stale")
        else:
            (OUT/name).write_bytes(body.encode("utf-8"))
    print(f"Validated {len(rows)} isolated render pairs at {config}.")
