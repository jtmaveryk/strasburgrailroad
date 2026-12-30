"""Check the draw experiment on fine train textures and its return to the original view."""
import argparse
import csv
import io
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT, RAW = ROOT / "performance" / "mesh", ROOT / "benchmarks" / "mesh"
SUBJECTS = {"stock-" + n for n in ("029", "026", "056", "042", "041", "090")}
ANGLES = {"framed":48, "yard":70, "close":70}


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def samples(raw, stock, trials):
    check(not raw.get("error") and raw["quality"].endswith(".Level21") and raw["viewport"]=="1296, 764",
          "Texture test settings")
    check(len(raw["rows"])==len(SUBJECTS) and {r["id"] for r in raw["rows"]}==SUBJECTS, "Texture subjects")
    rows = []
    for row in raw["rows"]:
        code = row["id"]
        reference = trials[code]
        check(sorted(row["failed"]) == sorted(reference["trials"][0]["missed"]), code + " preload changed")
        check(row["eligible"] == stock[code][1] and row["eligible"]>0, code + " candidate count")
        check([s["mode"] for s in row["samples"]] == list(ANGLES), code + " missing angle")
        for shot in row["samples"]:
            name = shot["mode"]
            label = code + " " + name
            expected = {"framed":reference["range"], "yard":800, "close":65}[name]
            focal = math.tan(math.radians(35))/math.tan(math.radians(ANGLES[name]/2))
            check(abs(shot["range"]-expected)<.02 and abs(shot["focal"]-focal)<.001, label+" incorrect framing")
            check(shot["dropped"]+shot["active"]+shot["blended"] == row["eligible"] and
                  0 <= shot["near"] <= shot["active"], label+" missing or affected near textures")
            if shot["dropped"] or shot["blended"]:
                check(shot["closest"] > 200*focal and shot["longest"] < 20 and shot["shortest"]<5.5,
                      label+" large or near surfaces")
            blank = shot["blank"]
            first, test, last = (shot[t] for t in ("original","test","back"))
            check(blank["tri"]<20000 and blank["frames"]>=8, label + " background")
            if name == "framed":
                control = reference["trials"][0]
                check(abs(first["netDraw"] - control["netDraw"]) <= 4 and
                      abs(first["netTri"] - control["netTri"]) <= control["netTri"]*.005,
                      label+" different from the reference framing")
            for t in first, test, last:
                check(t["frames"]>=12 and t["netDraw"]==t["draw"]-blank["draw"] and
                      t["netTri"]==t["tri"]-blank["tri"] and t["netTri"]>0 and
                      t["triP90"]-t["triP10"]<=max(80,t["tri"]*.005), label+" unstable counters")
            check(abs(first["netDraw"]-last["netDraw"])<=3 and
                  abs(first["netTri"]-last["netTri"])<=max(20,first["netTri"]*.005),
                  label+" restoration drift")
            rows.append(dict(id=code, view=name, distance=shot["range"], eligible=row["eligible"],
                             full=shot["active"], partial=shot["blended"], hidden=shot["dropped"],
                             near=shot["near"], min_distance=shot.get("closest"),
                             max_width_px=shot.get("longest"), max_height_px=shot.get("shortest"),
                             calls=first["netDraw"], trial_calls=test["netDraw"], restored_calls=last["netDraw"],
                             triangles=first["netTri"], trial_triangles=test["netTri"], restored_triangles=last["netTri"],
                             frames=sum(p["frames"] for p in (first,test,last))))
    return rows


def yard_report(capture, inventory, label):
    check(not capture.get("error") and capture["viewport"]=="1296, 764" and
          capture["quality"].endswith(".Level21"), label+" settings")
    models = capture["models"]
    local = {"stock-"+k for k in ("041","083","029","026","090","004","032")}
    distant = {"stock-"+k for k in ("018","033","020")}
    check(set(models)==local | distant and all(models[k]==0 for k in distant),
          label+" different replicated set")
    check(all(inventory[key][1]==models[key] for key in local), label+" missing layers")
    rows = capture["samples"]
    check(len(rows)==16 and all(t["frames"]>=60 and t["draw"]>100 and t["tri"]>100000 for t in rows),
          label+" missing yard frames")
    table = ["| View | FPS | p95, ms | Draw calls | Triangles | CPU, ms | GPU, ms |",
             "|---|---:|---:|---:|---:|---:|---:|"]
    controls = set()
    for i, view in enumerate(("yard","platform","engines","zoom")):
        group = rows[4*i:4*i+4]
        check([t["name"] for t in group]==[view]*4 and [t["enabled"] for t in group]==[False,True,True,False],
              label+" order")
        check(all(0<=t["hidden"]+t["partial"]<=sum(models.values()) and
                  (t["enabled"] or t["hidden"]+t["partial"]==0) for t in group), label+" counts")
        check(abs(group[0]["tri"]-group[3]["tri"]) < group[0]["tri"]*.02 and
              abs(group[0]["draw"]-group[3]["draw"]) < group[0]["draw"]*.02, label+" changed scene")
        controls.add(group[0]["tri"])
        def pair(key, n):
            a,b,c,d = [t[key] for t in group]
            return f"{(a+d)*.5:,.{n}f} → {(b+c)*.5:,.{n}f}"
        name = ["Yard","Platform","Engine house","Yard at 20°"][i]
        table.append(f"| {name} | {pair('fps',2)} | {pair('p95',2)} | {pair('draw',1)} | {pair('tri',1)} | "
                     f"{pair('cpu',2)} | {pair('gpu',2)} |")
    check(len(controls)==4, label+" camera counters frozen")
    return table


def motion_report(capture, roster):
    check(not capture.get("error") and capture["viewport"]=="1296, 764" and capture["quality"].endswith(".Level21")
          and capture["models"] == roster, "Motion trial roster")
    order = [False,True,True,False,True,False,False,True]
    cases = capture["samples"]
    check([r["fade"] for r in cases] == order, "Missing moving trial")
    cols = ["| Run | Fade | FPS | p95, ms | p99, ms | Worst, ms | Over 32 ms | Mean calls | Mean triangles |",
            "|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    for i,row in enumerate(cases,1):
        t = row["frames"]
        check(14<=row["elapsed"]<14.5 and row["tri"]["worst"]-row["tri"]["p50"]>10000 and
              0<t["p50"]<=t["p95"]<=t["p99"]<=t["worst"] and
              t["count"]==row["tri"]["count"]==row["draw"]["count"] and
              abs(t["count"]/row["elapsed"]-row["fps"])<.001, "Invalid moving sample")
        check(row["fade"] == ("updates" in row) and
              (not row["fade"] or row["updates"]["count"]>55), "Missing moving updates")
        state = "On" if row["fade"] else "Off"
        cols.append(f"| {i} | {state} | {row['fps']:.2f} | {t['p95']/1000:.2f} | {t['p99']/1000:.2f} | "
                    f"{t['worst']/1000:.2f} | {t['high']} | {row['draw']['mean']:,.0f} | {row['tri']['mean']:,.0f} |")
    return cols


def outputs(rows, names, tables, motion):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    lines = [
        "# Fine texture detail at a distance", "",
        "This experiment used the converted train in each view. I recorded the normal view, "
        "faded selected details on a disposable client copy and restored them for a third reading. "
        "The camera and model stayed in place during each group of three readings.", "",
        "The test considers just three repeating texture IDs, 319943116, 10371675 and 321649430. "
        "The texture must be at least 74% transparent, on an opaque surface at most 15 by 5 studs, "
        "outside Glass and Neon. The test does not touch decals, lettering, windows or the underlying paint. "
        "In the 83 selectable models 3,147 textures on 619 parts meet these limits.", "",
        "At 764 pixels tall and a 70° field of view the test keeps every qualifying surface within "
        "200 studs. The threshold increases on larger faces, taller viewports and narrower fields of view. "
        "Fading happens in four steps. The trial uses distance and face dimensions to estimate the size "
        "a surface would have when facing the camera. Edge-on details appear smaller.", "",
        "Full framing uses the same 48° camera as the original [render comparison](RENDERING.md). "
        "The distant and close views look toward the center of the train from 800 and 65 studs at 70°. "
        "A car at one end of a long train can be far from the camera even in the close view. "
        "Counts subtract a fresh empty background. The last column checks that the scene came back.", "",
        "| Train | View | Faded in part | Fully hidden | Calls | Trial | Restored |",
        "|---|---|---:|---:|---:|---:|---:|"]
    views = {"framed":"Full", "yard":"Distant", "close":"Close"}
    for r in rows:
        name = names[r["id"]].strip().replace("&", "&amp;")
        lines.append(f"| {name} | {views[r['view']]} | {r['partial']:,} | {r['hidden']:,} | {r['calls']:,} | "
                     f"{r['trial_calls']:,} | {r['restored_calls']:,} |")
    def totals(view, field):
        return sum(s[field] for s in rows if s["view"] == view)
    before = totals("yard","calls")
    after = totals("yard","trial_calls")
    close = [s for s in rows if s["view"]=="close"]
    check(all(s["calls"]==s["trial_calls"] and s["triangles"]==s["trial_triangles"] for s in close),
          "Close view changed")
    lines += ["",
              f"At 800 studs those six views totalled {before:,} → {after:,} draw calls ({after/before-1:+.1%}). "
              f"The six close views each had the same triangle and draw counts with and without the trial. "
              f"All the near finishes stayed visible. The close cameras saw {totals('close','near'):,} "
              "candidate layers inside the protected distance, counting all six sets.", "",
              "## The full scene", "",
              "The server spawned ten converted trains on the map. All ten roots reached the client, seven with local geometry. The three "
              "trains at Paradise had no local parts. Each camera measured "
              "two 3.5-second samples per setting. The order was normal, faded twice, then normal. "
              "These are the averages of the two captures for each setting. "
              "Render CPU and GPU figures are frame times. The last view zooms in from the yard position.", "",
              *tables, "",
              "The timings use a local prototype. Testing both extremes in one frame changed the transparency "
              "of hundreds of layers at once. Normal stationary passes often needed no property writes. "
              "The GPU counter varied from 1.67 to 4.85 ms in the two yard trials with fading, so these "
              "short readings give a poor estimate of GPU speed.", "",
              "## Moving the camera", "",
              "Each flyby moved in and out over the same stock in 14 seconds and briefly zoomed to 20°. "
              "I reversed the order in the second group of four. The control keeps all images visible. "
              "With fading enabled, the local prototype checked the distances every 0.18 seconds. "
              "The sample starts after the camera resets and the scene has a second to settle.", "",
              *motion, "", "I kept the original finish at all distances. The moving camera averaged 56.18 → 56.35 FPS. Mean draw calls were 3,569 → 3,460 (−3.0%). Averaging the four runs per setting, p95 frame time was 20.58 → 20.72 ms and p99 was 24.53 → 24.33 ms. Across roughly 56 seconds per setting, there was one frame above 32 ms in the control and none with fading. This is too little evidence of a pacing improvement to justify adding another client update or changing the appearance. No texture tags or runtime changes from this experiment are in the saved edit.", "",
              "[Camera path](../../benchmarks/mesh/FinishMotion.luau) · "
              "[Per-run measurements](../../benchmarks/mesh/finish-motion.json) · "
              "[Surface placement on stock](../../benchmarks/mesh/finish-geometry.json)", "",
              "[Inventory scan](../../benchmarks/mesh/TextureInventory.luau) · "
              "[Yard trial](../../benchmarks/mesh/FinishYard.luau) · [Raw yard trial](../../benchmarks/mesh/finish-yard.json)", "",
              "[Counters and per-view distances](texture-cost.csv) · [Raw data](../../benchmarks/mesh/texture-cost.json) "
              "· [Client test](../../benchmarks/mesh/TextureCost.luau) · [Draw costs](DRAW-COSTS.md) · [Train report](REPORT.md)", ""]
    return {"texture-cost.csv":stream.getvalue(), "TEXTURE-COST.md":"\n".join(lines)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    data = json.loads((RAW / "texture-cost.json").read_bytes())
    controls = json.loads((RAW / "draw-costs.json").read_bytes())
    stock = data["inventory"]["totals"]
    check(len(stock)==80 and [sum(v[i] for v in stock.values()) for i in range(3)]==[14006, 3147, 619],
          "Eligible surfaces changed")
    rows = samples(data, stock, {r["id"]:r for r in controls["rows"]})
    with (OUT / "render-pairs.csv").open(encoding="utf-8-sig") as source:
        names = {r["id"]:r["name"] for r in csv.DictReader(source)}
    yard = json.loads((RAW / "finish-yard.json").read_bytes())
    tables = yard_report(yard, stock, "Trial")
    contents = json.loads((RAW / "finish-geometry.json").read_bytes())
    check(len(contents)==10 and {k for k,v in contents.items() if v["parts"]} ==
          {k for k,n in yard["models"].items() if n>0}, "Different geometry resident")
    motion = motion_report(json.loads((RAW / "finish-motion.json").read_bytes()), yard["models"])
    for file, content in outputs(rows, names, tables, motion).items():
        if args.check:
            check((OUT/file).read_text(encoding="utf-8")==content, "Stale " + file)
        else:
            (OUT/file).write_bytes(content.encode("utf-8"))
    print(f"Verified {len(rows)} comparisons of distant texture detail.")
