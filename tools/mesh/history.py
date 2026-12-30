"""Put the four matched fleet sessions on the same timeline without mixing scopes."""
import argparse
import csv
import io
import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "performance" / "mesh"
PATHS = ("../raw/fleet-before.json", "../raw/fleet-after.json", "before.json", "after.json")
STAGES = ("Pre-fleet", "Fleet", "Pre-mesh", "Mesh")
FIELDS = {
    "yard": (("fps", "FPS", 2), ("tri", "Triangles", 0), ("draw", "Draw calls", 0),
             ("p95", "Frame p95, ms", 2), ("cpu", "Render CPU, ms", 2), ("gpu", "GPU, ms", 2)),
    "engines": (("fps", "FPS", 2), ("tri", "Triangles", 0), ("draw", "Draw calls", 0),
                ("p95", "Frame p95, ms", 2), ("cpu", "Render CPU, ms", 2), ("gpu", "GPU, ms", 2)),
    "server": (("physics", "Physics, ms", 3), ("physics95", "Physics p95, ms", 3),
               ("heartbeat95", "Heartbeat p95, ms", 3), ("instances", "Instances", 0),
               ("contacts", "Contacts", 0), ("moving", "Moving primitives", 0)),
    "stock": tuple((k, title, 0) for k, title in (("parts", "Parts"), ("total", "Objects"),
              ("scripts", "Enabled scripts"), ("collidable", "Collidable parts"), ("welds", "Welds")))}


def check(value, message):
    if not value:
        raise ValueError(message)


def capture(data, order):
    setup = data.get("setup") or data["samples"]["setup"]
    check(setup[4:] == [True, "1296, 764", "Enum.QualityLevel.Level21"], "Incompatible test settings")
    rows = {"setup": {"client": {"replicated": setup[1], "instances": setup[3], "mem": setup[2]}}}
    for load in ("0", "1", "5", "10", "settled"):
        n = int(load) if load != "settled" else 10
        sample = (data.get("steady") or data["repeat1"]) if load == "settled" else data["samples"][load]
        rendered = {t["view"]: {k: v for k, v in t.items() if k != "view"} for t in sample["client"]}
        check(set(rendered) == {"yard", "engines"} and rendered["yard"]["tri"] != rendered["engines"]["tri"],
              f"{load} cameras")
        server = {k: v for k, v in sample["server"].items() if k != "stock"}
        trains = sample["server"]["stock"]
        check([t["name"] for t in trains] == order[:n], f"{load} spawns")
        stock = {k: sum(t[k] for t in trains) for k in ("parts","total","scripts","collidable","welds","hinges","anchored")}
        rows[load] = dict(**rendered, server=server, stock=stock)
    return rows


def compare(data):
    versions = [v["version"] for v in data]
    check(versions[:3] == [6058, 6085, 6105] and len(data) == 4 and versions[-1] > 6105, "Unexpected captures")
    names = [v["name"] for v in data[0]["samples"]["10"]["server"]["stock"]]
    check(len(names) == len(set(names)) == 10, "Expected ten spawns")
    stages = [capture(d, names) for d in data]
    def values(load, device, field):
        vs = [s[load][device][field] for s in stages]
        check(all(type(v) in (float, int) and math.isfinite(v) for v in vs), f"Invalid {field}")
        return vs
    sheet = io.StringIO(newline="")
    csv_rows = csv.writer(sheet, lineterminator="\n")
    csv_rows.writerow(["load", "view", "metric", *versions, "last_minus_first", "change_percent"])
    for load, groups in stages[0].items():
        for device, fields in groups.items():
            for key in fields:
                vs = values(load, device, key)
                change = vs[-1] - vs[0]
                csv_rows.writerow([load, device, key, *vs, change, 100 * change / vs[0] if vs[0] else None])
    lines = [
        "# Performance across the fleet and mesh work", "",
        "This timeline uses the same two views and spawn order in four private Studio sessions. "
        "It starts at the earlier fleet rollback, after the first scenery work. "
        "Each version used streaming, quality level 21 and a 1296 × 764 viewport. The sessions "
        "were separate, with different caches and background activity. The last column is "
        "the direct difference between the first and last sessions.", "",
        "The main rows use the first ten-train reading from each session. The final row of "
        "each camera section shows the next reading with that same fleet. See the "
        "[mesh comparison](REPORT.md) for the three-run medians that isolate the most recent pass.", ""]
    columns = [f"[{s} {v}]({p})" for s, v, p in zip(STAGES, versions, PATHS)]
    for label, device in (("Yard", "yard"), ("Engine house exterior", "engines"), ("Server","server"),
                          ("Inside the ten trains", "stock")):
        lines += [f"## {label}", "", "| Measurement | " + " | ".join(columns) + " | Overall |",
                  "|---|---:|---:|---:|---:|---:|"]
        def show(load, metric, title, precision):
            vs = values(load, device, metric)
            diff = f"{vs[-1]/vs[0]-1:+.1%}" if vs[0] else "—"
            formatted = " | ".join(f"{v:,.{precision}f}" for v in vs)
            lines.append(f"| {title} | {formatted} | {diff} |")
        for field, title, p in FIELDS[device]:
            show("10", field, title, p)
        if device in ("yard","engines"):
            show("settled", "fps", "Settled FPS", 2)
        if device == "server":
            show("settled", "physics", "Settled physics, ms", 3)
        lines.append("")
    replicated = " → ".join(f"{v:,}" for v in values("setup", "client", "replicated"))
    lines += [
        f"ReplicatedStorage descendants at client setup went {replicated}. Enabled script totals above "
        "cover the spawned models. Shared controllers run outside those models.", "",
        "All four sessions used the same ten server spawns. Streaming can keep distant cars outside "
        "the view. The CSV includes both cameras, the full server readings and train totals at 0, 1, 5 "
        "and 10 spawns, plus the next ten-train reading and client setup. Process memory and contact "
        "activity are particularly sensitive to the test environment.", "",
        "[Full timeline CSV](history.csv) · [Earlier fleet work](../FLEET.md) · "
        "[Map and streaming](../RESULTS.md) · [Latest dashboard](index.html)", ""]
    return {"HISTORY.md": "\n".join(lines), "history.csv": sheet.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    captures = [json.loads((OUT / p).read_bytes()) for p in PATHS]
    for name, value in compare(captures).items():
        file = OUT / name
        if args.check:
            check(file.read_text(encoding="utf-8") == value, name + " stale")
        else:
            file.write_bytes(value.encode("utf-8"))
    print("Reconciled the fleet and mesh timeline.")
