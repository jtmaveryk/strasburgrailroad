"""Compare the remaining draw costs by hiding one category per isolated train copy."""
import argparse
import csv
import io
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "performance" / "mesh"
RAW = ROOT / "benchmarks" / "mesh" / "draw-costs.json"
TITLES = {
    "image": "Decals and textures", "ui": "Surface GUIs", "seat": "Seats",
    "glass": "Glass and translucent parts", "union": "Other visible unions",
    "legacyMesh": "Other older mesh objects", "other": "Other parts",
    "new": "New mesh sections",
}
ROSTER = {"stock-" + n for n in ("029", "026", "056", "090", "041", "042")}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def roster():
    with (OUT / "render-pairs.csv").open(encoding="utf-8-sig") as stream:
        data = {r["id"]: r for r in csv.DictReader(stream) if r["kind"] != "Unlisted"}
    check(len(data) == 83, "Invalid active render counts")
    by_metric = [sorted(data, key=lambda k: -int(data[k][field]))[:4] for field in ("netTri_after","netDraw_after")]
    check(set(by_metric[0][:3] + by_metric[1]) == ROSTER, "Review draw test selection")
    return data


def verify(raw, lookup):
    check(len(raw["rows"]) == 6 and set(r["id"] for r in raw["rows"]) == ROSTER and
          not raw.get("error"), "Incomplete draw cost trials")
    pairs = json.loads(RAW.with_name("render-pairs.json").read_bytes())
    prior = {r["id"]: (sorted(r["A"]["misses"]), sorted(r["B"]["misses"]))
             for batch in pairs for r in batch["result"]["rows"]}
    cases = []
    for row in raw["rows"]:
        code = row["id"]
        ref = lookup[code]
        check(abs(float(ref["range"]) - row["range"]) < .01, code + " camera changed")
        blank = row["blank"]
        trials = row["trials"]
        first, last = trials[0], trials[-1]
        check(blank["tri"]<20000 and first["stage"]=="full" and last["stage"]=="repeatFull" and
              not first["count"] and not last["count"], code + " missing control")
        check(len({v["stage"] for v in trials}) == len(trials), code + " stage repeated")
        check(abs(first["netDraw"]-last["netDraw"])<=3 and
              abs(first["netTri"]-last["netTri"])<=first["netTri"]*.005, code + " control views differ")
        check(prior[code][0] == prior[code][1] == sorted(first["missed"]),
              code + " different preload results from original or converted controls")
        for v in trials:
            check(v["frames"] >= 8 and v["triP90"]-v["triP10"] <= max(80, v["tri"]*.005)
                  and v["netDraw"] == v["draw"]-blank["draw"] and v["netTri"]==v["tri"]-blank["tri"],
                  code + " unstable scene counters")
        for stage in trials[1:-1]:
            group = stage["stage"]
            check(group in TITLES and stage["count"]>0, code + " invalid hidden set")
            cases.append(dict(id=code, train=ref["name"].strip(), category=TITLES[group], hidden=stage["count"],
                              calls=first["netDraw"], calls_hidden=stage["netDraw"],
                              calls_removed=first["netDraw"]-stage["netDraw"],
                              triangles=first["netTri"], triangles_hidden=stage["netTri"],
                              triangles_removed=first["netTri"]-stage["netTri"],
                              repeat_calls=last["netDraw"], repeat_triangles=last["netTri"]))
        check(any(r["stage"]=="new" and r["netTri"] < first["netTri"] for r in trials), code+" missing meshes")
    return cases


def render(rows):
    sheet = io.StringIO(newline="")
    writer = csv.DictWriter(sheet, fieldnames=rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    lines = [
        "# What still costs draw calls", "",
        "I tested the four models with the most draw calls and the three with the most triangles "
        "among the 83 selectable models in the [isolated views](RENDERING.md). Each train uses its own "
        "original camera framing. The two lists overlap. These measurements show which categories cost the most in that framing.", "",
        "For each test, I hid just one category on a fresh client copy of the converted train. I captured "
        "the complete train first and last, with the same background subtracted from all the trials. "
        "A positive difference means the complete train used more draw calls or triangles than the "
        "copy with that category hidden. All parts remained present on the saved trains.", "",
        "| Train | Full draw calls | Largest difference | Calls removed | Share |",
        "|---|---:|---|---:|---:|"]
    blocks = []
    for code in dict.fromkeys(r["id"] for r in rows):
        parts = sorted([r for r in rows if r["id"]==code], key=lambda r: -r["calls_removed"])
        top = parts[0]
        title = top["train"].replace("&", "&amp;")
        lines.append(f"| {title} | {top['calls']:,} | {top['category']} | {top['calls_removed']:,} | "
                     f"{top['calls_removed']/top['calls']:.1%} |")
        blocks.extend(["", f"## {title}", "",
                       f"The two complete views measured {top['calls']:,} and "
                       f"{top['repeat_calls']:,} calls, {top['triangles']:,} and {top['repeat_triangles']:,} triangles.",
                       "", "| Hidden | Items | Fewer draw calls | Fewer triangles |", "|---|---:|---:|---:|"])
        for p in parts:
            blocks.append(f"| {p['category']} | {p['hidden']:,} | {p['calls_removed']:+,} | {p['triangles_removed']:+,} |")
    lines += ["", "Do not add the differences. Hiding a part may also hide an image on it and change the "
              "occlusion of nearby details. Glass includes retained translucent parts. The new mesh group "
              "takes priority over material for converted sections. Seats precede both. Decals, textures "
              "and Surface GUIs use separate tests. Only categories found on each copy are listed. "
              "Removing all images or glass from a train would change its appearance.", "",
              "The full views reported the same failed fetches as their original and converted controls. "
              "These were 416350030 on Hourly, 5764369133 on Half Hourly and an older Arial font on both "
              "No. 611 variants. The other two controls reported no failures. See [the paired views](RENDERING.md).",
              *blocks, "",
              "[Values in CSV](draw-costs.csv) · [Raw captures](../../benchmarks/mesh/draw-costs.json) · "
              "[Client test](../../benchmarks/mesh/DrawCosts.luau) · [Return to report](REPORT.md)", ""]
    return {"DRAW-COSTS.md":"\n".join(lines), "draw-costs.csv":sheet.getvalue()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    results = verify(json.loads(RAW.read_bytes()), roster())
    for name, value in render(results).items():
        if args.check:
            check((OUT / name).read_text(encoding="utf-8")==value, "Stale " + name)
        else:
            (OUT / name).write_bytes(value.encode("utf-8"))
    print(f"Verified {len(results)} isolated detail trials across six trains.")
