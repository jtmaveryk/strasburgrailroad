"""Check two unanchored Studio positions with original and converted server stock."""
import argparse
import csv
import io
import json
import math
from pathlib import Path
import runpy
from statistics import mean

BASE = Path(__file__).resolve().parents[2]
RAW, OUT = BASE / "benchmarks" / "mesh", BASE / "performance" / "mesh"
arrival = runpy.run_path(str(Path(__file__).with_name("arrivals.py")))
A, B = arrival["A"], arrival["B"]
check, combined = arrival["check"], arrival["combined"]
PLACES = {"shed": (-702, 5, -110), "station": (-170, 5, -68)}
ORDER = {"shed": (A,B,B,A), "station": (B,A,A,B)}
TITLES = {"shed":"By the engine house", "station":"By the station"}
CAMS = {"yard":"Yard","engines":"Engine house","person":"Standing view"}


def validate(captures):
    check(set(captures)==set(PLACES), "Missing standing location")
    all_rows, settled, metadata = [], [], None
    original = json.loads((OUT/"before.json").read_bytes())
    converted = json.loads((OUT/"after.json").read_bytes())
    models = {c:{m["name"]:m["parts"] for m in dataset["samples"]["10"]["server"]["stock"]}
              for c,dataset in ((A,original),(B,converted))}
    archived=json.loads((RAW/"standing-controls.json").read_bytes())
    check(len(archived)==10 and {m["name"]:m["parts"] for m in archived}==models[A],
          "Standing test used different original models")
    reference={m["name"]:m["id"] for m in archived}
    for name, point in PLACES.items():
        batch = captures[name]
        records,_ = arrival["inspect"](batch,order=ORDER[name],extra_views=("person",))
        all_rows.extend(dict(site=name,**r) for r in records)
        for i,run in enumerate(batch):
            check(run["where"]==name, "Wrong player location")
            settings = {k:v for k,v in run["client"]["setup"].items() if k!="initial"}
            if metadata is None:
                metadata=settings
            check(settings==metadata and settings["viewport"]=="1296, 764" and
                  settings["quality"].endswith(".Level21") and settings["fov"]==70, "Changed camera")
            client,server = run["ClientIdle"],run["ServerIdle"]
            positions=[]
            for obj,local in ((client,True),(server,False)):
                pos = list(map(float, obj["root"]["position"].split(",")))
                positions.append(pos)
                check(obj["client"] is local and not obj["root"]["anchored"] and not obj["root"]["seated"] and
                      math.dist(pos,point)<1, "Player outside standing test")
            check(math.dist(*positions)<.1, "Different client and server positions")
            side = run["server"]["catalog"]
            check({t["name"]:t["id"] for t in run["server"]["observations"]}==reference, "Stock identity changed")
            counts = {r["id"]:models[side][r["name"]] for r in run["server"]["observations"]}
            check({id_:v["count"] for id_,v in server["stock"].items()}==counts and
                  {r["name"]:r["parts"] for r in run["parked"]["stock"]}==models[side],
                  "Server stock changed")
            check(len({r["tri"] for r in run["client"]["observations"]})>=3,
                  "Render counters did not update while loading")
            expected = {id_:n if id_ not in ("stock-018","stock-020","stock-033") else 0
                        for id_,n in counts.items()}
            check({id_:v["count"] for id_,v in client["stock"].items()}==expected, "Streamed stock changed")
            for view in run["view"]:
                check(view["frames"]>=60 and 3.49<=view["frames"]/view["fps"]<3.7 and
                      view["tri"]>=1000 and view["draw"]>=10 and view["gpu"]>0 and view["cpu"]>0,
                      "Missing frames or renderer timing")
                settled.append(dict(site=name,run=i+1,catalog=side,view=view["view"],
                    **{k:view[k] for k in ("fps","frames","p95","peak","draw","tri","cpu","gpu","moving","mem")},
                    server_physics=run["parked"]["physics"], server_physics95=run["parked"]["physics95"],
                    server_parts=sum(counts.values()), local_parts=sum(expected.values()),
                    user_roots=sum(s["owned"] for s in server["stock"].values())))
    check(len(all_rows)==80 and len(settled)==24, "Missing samples")
    return all_rows,settled


def summary(captures):
    runs=[r for batch in captures.values() for r in batch]
    def pool(catalog):
        def rows(source):
            return [t for trial in runs if trial["server"]["catalog"]==catalog
                    for t in trial[source]["observations"]]
        return combined(rows("client"),rows("server"))
    return pool(A),pool(B)


def pair(data, key, dp=2):
    a,b = data
    return f"{a[key]:,.{dp}f} → {b[key]:,.{dp}f}"


def views(results, site, cam):
    return [{k:mean(v[k] for v in results if (site is None or v["site"]==site) and v["view"]==cam and v["catalog"]==side)
             for k in ("fps","p95","peak","tri","draw","cpu","gpu","server_physics","moving","user_roots")}
            for side in (A,B)]


def csv_text(rows):
    f=io.StringIO(newline="")
    writer=csv.DictWriter(f,fieldnames=rows[0].keys(),lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return f.getvalue()


def build(captures):
    records, settled = validate(captures)
    totals = summary(captures)
    a,b = totals
    intro = [
        "# Standing near the yard", "",
        "I used one unanchored test player standing on asphalt at the engine house and then on the station side. "
        "The server loaded ten original templates from the checked version 6105 model file into temporary "
        "storage for this test. The test used the converted map, the same factory scripts and the same cameras "
        "for both fleets. It compares the train models under the same conditions. "
        "The player and server agreed on the player's position within a tenth of a stud at each check.", "",
        "## While trains were arriving", "",
        "The yard camera recorded the first 3.5 seconds of each spawn. Each build has 40 windows "
        "across both player positions. FPS uses the combined frame count and combined duration. "
        "The slow-frame counts use strict thresholds. Server times are Heartbeat intervals.", "",
        "| Metric | Original | Converted | Change |", "|---|---:|---:|---:|"]
    for field,label,d in [
        ("frames","Client frames",0), ("seconds","Client seconds",2), ("fps","Client FPS",2),
        ("p95","p95, ms",2), ("p99","p99, ms",2), ("peak","Longest frame, ms",2),
        ("over32","Frames over 32 ms",0), ("over50","Frames over 50 ms",0), ("over100","Frames over 100 ms",0),
        ("server_frames","Server intervals",0), ("server_p95","Server p95, ms",2),
        ("server_p99","Server p99, ms",2), ("server_peak","Longest server interval, ms",2),
        ("server_over32","Server intervals over 32 ms",0), ("server_over50","Server intervals over 50 ms",0),
        ("create","Mean factory time, ms",1)]:
        percent=f"{b[field]/a[field]-1:+.1%}" if a[field] else "—"
        intro.append(f"| {label} | {a[field]:,.{d}f} | {b[field]:,.{d}f} | {percent} |")
    intro.extend(["", "## With all ten spawned", "",
        "For each player position the readings below average the two tests of each fleet. Each row shows the "
        "original and then the converted value. The yard and engine cameras use the same settings as the clean "
        "build comparison. The third is a fixed view from a standing player's height, aimed toward the tracks. "
        "That view differs by location. The server measured physics separately for four seconds.", "",
        "| Position | Camera | FPS | p95, ms | Draw calls | Triangles | CPU, ms | GPU, ms |",
        "|---|---|---:|---:|---:|---:|---:|---:|"])
    yard = views(settled, None, "yard")
    intro.append(f"| Both positions | Yard | {pair(yard,'fps')} | {pair(yard,'p95')} | {pair(yard,'draw',1)} | "
                 f"{pair(yard,'tri',1)} | {pair(yard,'cpu')} | {pair(yard,'gpu')} |")
    for site,label in TITLES.items():
        for cam,title in CAMS.items():
            x=views(settled,site,cam)
            intro.append(f"| {label} | {title} | {pair(x,'fps')} | {pair(x,'p95')} | {pair(x,'draw',1)} | "
                         f"{pair(x,'tri',1)} | {pair(x,'cpu')} | {pair(x,'gpu')} |")
    intro += ["", "## Every run", "",
              "These are the yard camera readings. The player stood in both locations with Roblox’s default "
              "physics ownership. The ownership count includes distinct assembly roots assigned to the player "
              "at the end of the observation. The moving count is the client’s during the yard view. "
              "The client received geometry for seven of ten trains. The three at Paradise had no local parts.", "",
              "| Site | Run | Fleet | FPS | p95, ms | Calls | Triangles | Moving | Owned roots | Physics, ms |",
              "|---|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    for r in settled:
        if r["view"]!="yard":
            continue
        name="Original" if r["catalog"]==A else "Converted"
        intro.append(f"| {TITLES[r['site']]} | {r['run']} | {name} | {r['fps']:.2f} | "
                     f"{r['p95']:.2f} | {r['draw']:,} | {r['tri']:,} | {r['moving']:,} | "
                     f"{r['user_roots']} | {r['server_physics']:.3f} |")
    intro.extend(["", "## Which spawns caused delays", "",
        "Each row combines four 3.5-second intervals per build, two at each player position. "
        "The previous models remain loaded. The last three trains appear remotely at Paradise. "
        "A slow frame in a window can include other work done at the same time.", "",
        "| Spawn | Mean factory, ms | FPS | Client p99, ms | Worst frame, ms | Frames over 32 ms | Server intervals over 32 ms |",
        "|---|---:|---:|---:|---:|---:|---:|"])
    for train in arrival["NAMES"]:
        mixed=[]
        for who in (A,B):
            def records_for(side):
                return [obs for group in captures.values() for stage in group if stage["server"]["catalog"]==who
                        for obs in stage[side]["observations"] if obs["name"]==train]
            clients, hosts=records_for("client"), records_for("server")
            check(len(clients)==len(hosts)==4,"Wrong coverage on "+train)
            mixed.append(combined(clients,hosts))
        title=train.replace("&","&amp;")
        intro.append(f"| {title} | {pair(mixed,'create',1)} | {pair(mixed,'fps')} | {pair(mixed,'p99')} | "
                     f"{pair(mixed,'peak')} | {pair(mixed,'over32',0)} | {pair(mixed,'server_over32',0)} |")
    intro += ["", "The three distant spawns still ran on the server. Their client frames include rendering the loaded yard. "
              "Factory time includes creation and registration spread over several frames.", "",
              "This single-player Studio test used cached content. The converted static trains were present throughout. Results do not predict rates on a mobile client or on a public server.", "",
              "[Per-spawn CSV](standing-spawns.csv) · [Per-view CSV](standing-views.csv) · "
              "[Raw samples](../../benchmarks/mesh/standing.json) · [Benchmark guide](../../benchmarks/mesh/README.md) · "
              "[Clean sessions](RECHECKS.md) · [Train report](REPORT.md)", ""]
    return {"STANDING.md":"\n".join(intro), "standing-views.csv":csv_text(settled),
            "standing-spawns.csv":csv_text(records)}


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args=parser.parse_args()
    data=json.loads((RAW/"standing.json").read_bytes())
    for file,text in build(data).items():
        if args.check:
            check((OUT/file).read_text(encoding="utf-8")==text, "Stale "+file)
        else:
            (OUT/file).write_bytes(text.encode("utf-8"))
    print("Checked eight standing tests, 80 spawns, all three cameras and both player positions.")
