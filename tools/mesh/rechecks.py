"""Check clean Studio benchmark repeats, including the two avatar positions."""
import argparse
import json
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"
RAW = ROOT / "benchmarks" / "mesh"


def check(value, description):
    if not value:
        raise ValueError(description)


def read(path):
    return json.loads(path.read_bytes())


def capture(stage, index, view):
    row, = [s for s in stage["samples"][str(index)]["client"] if s["view"]==view]
    return row


def position(value):
    return [float(v) for v in value.split(",")]


def validate(data, before, after):
    tests = [before, after, *data["repeats"]]
    check(tests[2]["clean"] and not tests[2]["fresh"] and tests[3]["fresh"], "Unexpected repeat order")
    order = [r["name"] for r in before["samples"]["10"]["server"]["stock"]]
    for i, test in enumerate(tests):
        check(test["setup"][4:] == before["setup"][4:] and test["visual"] == before["visual"],
              "Changed settings")
        for n in (0,1,5,10):
            row = test["samples"][str(n)]
            models = row["server"]["stock"]
            check([r["name"] for r in models] == order[:n], "Wrong fleet")
            if i>0:
                check([r["parts"] for r in models] == [r["parts"] for r in after["samples"][str(n)]["server"]["stock"]],
                      "Wrong part count")
            a,b = (capture(test,n,k) for k in ("engines","yard"))
            check(a["tri"]!=b["tri"] and min(a["tri"],b["tri"])>500000 and min(a["frames"],b["frames"])>50,
                  "Missing or stale camera")
    sequence = data["position"]
    check(len(sequence)==4, "Missing position test")
    for trial,sync in zip(sequence, [False,True,True,False]):
        client, server, cameras = trial["client"], trial["server"], trial["views"]
        check(client["client"] and not server["client"] and client["root"]["anchored"] and
              server["root"]["anchored"]==sync and not client["root"]["seated"] and not server["root"]["seated"],
              "Unexpected player state")
        a,b = (position(r["root"]["position"]) for r in (client,server))
        check(a==[-702,12,-68] and (abs(a[0]-b[0])<1)==sync,"Wrong avatar location")
        check(len(server["stock"])==10 and all(m["count"]>0 for m in server["stock"].values()), "Wrong roster")
        check([t["view"] for t in cameras]==["empty","engines","yard"] and
              cameras[0]["tri"]<100000 and min(c["tri"] for c in cameras[1:])>500000 and
              len({q["tri"] for q in cameras})==3, "Invalid diagnostic views")
    for test in (after,tests[3]):
        for key in ("repeat1","repeat2"):
            r = test[key]
            check({t["view"] for t in r["client"]}=={"yard","engines"} and
                  len({t["tri"] for t in r["client"]})==2 and [v["name"] for v in r["server"]["stock"]]==order,
                  "Missing repeated ten-train readings")
        check(len(test["drive"])==4 and len(test["integrity"])==10, "Incomplete second drive")
        for a,b in zip(before["drive"],test["drive"]):
            check(a[:2]==b[:2] and a[5:]==b[5:] and abs(a[4]-b[4])<3 and abs(a[3]-b[3])<1, "Drive check")
    static = data["static"]
    check(len(static)==len({v["tri"] for v in static})==10 and all(x["frames"]>50 for x in static),
          "Invalid display camera")
    return tests


def report(tests, data):
    lines = [
        "# Checking the slower yard run", "",
        "The main [before and after](REPORT.md) shows three readings of the same ten spawned trains. "
        "Here I also cleared and respawned the fleet. The comparison keeps the first capture from each "
        "load stage so the order and count stay the same. Repeating inside the same session can keep "
        "a different set of scenery in memory, particularly after visiting distant displays.", "",
        "All four series used streaming, the same spawn order, a 1296 × 764 viewport, graphics level 21, "
        "70° field of view and the same time of day. Five and ten are the total numbers of trains on the server. "
        "The last three remote spawns take place at Paradise.", ""]
    def middle(run, device, metric):
        values = []
        for s in (run["samples"]["10"],run["repeat1"],run["repeat2"]):
            target = s["server"] if device=="server" else next(x for x in s["client"] if x["view"]==device)
            values.append(target[metric])
        return median(values)
    lines.extend(["## Ten trains in two separate Studio sessions", "",
                  "These numbers use all three readings of the populated yard in each session. "
                  "I kept the first converted session as the primary result. Each session uses the "
                  "same original baseline. The second Studio session repeated the same checks on the same code.", "",
                  "| Median of three | Original | First session | Second session |",
                  "|---|---:|---:|---:|"])
    for view, metric, title, precision in [
            ("yard","fps","Yard FPS",2),("yard","p95","Frame p95, ms",2),
            ("yard","tri","Triangles",0), ("yard","draw","Draw calls",0),
            ("yard","cpu","Render CPU, ms",2),("yard","gpu","GPU, ms",2),
            ("engines","fps","Engine house FPS",2),("server","physics","Server physics, ms",3)]:
        values = [middle(tests[k],view,metric) for k in (0,1,3)]
        lines.append("| " + title + " | " + " | ".join(f"{v:,.{precision}f}" for v in values)+" |")
    lines.extend(["", "Session timing varied more than the geometry. Both sessions had nearly the same triangle and draw counts with ten trains loaded. Render CPU was higher in the first session. Even the unchanged Metroliner camera used more render CPU there than in the original test. The separate library comparison with both fleets in one session is a better way to estimate the effect of the moving stock alone.", "", "## Loading the yard", ""])
    for title, key in (("Yard","yard"),("Engine house exterior","engines")):
        lines += ["## "+title, "", "| Trains | Series | FPS | p95, ms | Render CPU, ms | GPU, ms | Draw calls | Triangles | Moving parts on client |",
                  "|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
        for n in (0,1,5,10):
            for stage, label in zip(tests,["Original","Converted","Same session again","New session"]):
                v = capture(stage,n,key)
                lines.append(f"| {n} | {label} | {v['fps']:.2f} | {v['p95']:.2f} | {v['cpu']:.2f} | "
                             f"{v['gpu']:.2f} | {v['draw']:,} | {v['tri']:,} | {v['moving']:,} |")
        lines.append("")
    lines.extend(["## Position check", "",
                  "The original benchmark moves the simulated player on the client only. I kept the ten "
                  "trains in place after the last series. I matched the server to the client for two "
                  "readings, then returned the server to the original position. The camera positions stayed fixed. "
                  "The blank view looks into the sky. The diagnostic also counts which moving assemblies the "
                  "test player owned on the server. Each view ran for 3.5 seconds.", "",
                  "| Server position | Client moving | Client parts in fleet | Player-owned roots | Sky CPU, ms | Engine FPS | Yard FPS | Yard CPU, ms | Yard draws | Yard triangles |",
                  "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|"])
    for run in data["position"]:
        sky, engine, yard = run["views"]
        server, client = run["server"], run["client"]
        state = "Matched" if server["root"]["anchored"] else "At spawn"
        owned = sum(r["owned"] for r in server["stock"].values())
        parts = sum(r["count"] for r in client["stock"].values())
        lines.append(f"| {state} | {yard['moving']:,} | {parts:,} | {owned:,} | {sky['cpu']:.2f} | "
                     f"{engine['fps']:.2f} | {yard['fps']:.2f} | {yard['cpu']:.2f} | {yard['draw']:,} | {yard['tri']:,} |")
    lines += ["", "The first two matched-position samples left 28 moving primitives on the client and showed 56.85 and 57.75 FPS in the yard. Returning the server to spawn left 201 moving primitives and 56.52 FPS. The first reading had 1,405 moving primitives and 51.63 FPS. Since the counter and timing did not return to their starting values, this does not isolate the effect of position. Roblox had time to settle the train physics and reassign ownership. No gameplay change came from this test.", "",
              "[Raw repeat captures](../../benchmarks/mesh/clean-repeats.json) · "
              "[Position snapshot](../../benchmarks/mesh/IdleState.luau) · "
              "[Extra camera](../../benchmarks/mesh/FleetSky.luau) · "
              "[Same-session library comparison](ARRIVALS.md) · [Return to report](REPORT.md)", ""]
    return "\n".join(lines)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args=parser.parse_args()
    data=read(RAW/"clean-repeats.json")
    tests=validate(data, read(OUT/"before.json"), read(OUT/"after.json"))
    content=report(tests,data)
    target=OUT/"RECHECKS.md"
    if args.check:
        check(target.read_text(encoding="utf-8")==content,"Stale clean repeat report")
    else:
        target.write_bytes(content.encode("utf-8"))
    print("Checked the extra fleet sessions and four player-position samples.")
