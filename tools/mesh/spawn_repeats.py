"""Compare two complete spawn passes and the targeted repeat timings."""
import argparse
import csv
from io import StringIO
from pathlib import Path
import runpy
from statistics import median

BASE = runpy.run_path(str(Path(__file__).with_name("roadworthy.py")))
load, validate, require, source, out = (BASE[k] for k in ("load", "validate", "require", "CAPTURE", "OUTPUT"))


def evaluate(original, repeats, names):
    all_runs = []
    for i, batches in enumerate((original, repeats["reversed"])):
        rows = validate(batches, names)
        require(all(r["support"] for r in rows if r["id"] in BASE["SUPPORTS"]), "Support record")
        all_runs.append({r["id"]: r for r in rows})
    first = all_runs[0]
    repeat_keys = {k: v for k, v in names.items() if first[k]["delta"]["spawnMs"] > 0 or k == "stock-029"}
    require(len(repeat_keys) == 12 and len(repeats["targeted"]) == 4, "Targeted coverage")
    for batch in repeats["targeted"]:
        all_runs.append({r["id"]: r for r in validate([batch], repeat_keys)})
    result = {}
    sheet = StringIO(newline="")
    writer = csv.writer(sheet, lineterminator="\n")
    fields = ("spawnMs", "peakMs", "p95Ms", "over32", "frames")
    writer.writerow(["stockId", "name", "round", "first", "factory"] +
                    [k + side for k in fields for side in ("Original", "Installed")])
    for key in sorted(names):
        trials = [runs[key] for runs in all_runs if key in runs]
        require(len(trials) == (6 if key in repeat_keys else 2), key + " trial count")
        for j, r in enumerate(trials):
            require(not r["review"] and r["settle"] == 2.25 and r["cleaned"] and r["original"]["cleaned"],
                    key + " review required")
            require(r["originalFirst"] == (int(key[-3:]) % 2 == (j % 2 if j < 2 else (j + 1) % 2)),
                    key + " pair order")
            # Inspection happens after the settle period. Account for original parts
            # lost in that interval, which assembly_review validates by model.
            require(not r.get("removed") and r["parts"] == trials[0]["parts"], key + " installed geometry")
            first_old, old = trials[0]["original"], r["original"]
            require(old["parts"] + old.get("removed", 0) ==
                    first_old["parts"] + first_old.get("removed", 0), key + " original geometry")
            require(all((r[k], old[k]) == (trials[0][k], first_old[k])
                        for k in ("motors", "seats", "couplers", "controllers")), key + " mechanisms")
            writer.writerow([key, names[key], j+1, "original" if r["originalFirst"] else "installed",
                             "full pass" if j < 2 else "targeted"] +
                            [v[k] for k in fields for v in (r["original"], r)])
        result[key] = trials
    return result, sheet.getvalue()


def report(tests):
    lines = [
        "# Spawn times in both orders", "",
        "Every selectable model went through the factory twice per library. The second pass swapped "
        "which library spawned first for each model. The first pass preceded the PC key addition. "
        "The second pass also checked the new keyboard bindings. Both libraries shared the same "
        "controller within each pass. The 11 trains that took longer after conversion "
        "in the first pass and the Hourly set, which had the largest P95 increase, received four more "
        "paired trials. Those extra trials are excluded from the two fleet rows.", "",
        "| Pass | Pairs | Median spawn in ms | Median peak frame in ms | Intervals over 32 ms | Faster spawns |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    for i, name in enumerate(("First", "Reversed")):
        new = [v[i] for v in tests.values()]
        old = [r["original"] for r in new]
        def field(k, func=median):
            return f"{func(r[k] for r in old):.2f} → {func(r[k] for r in new):.2f}"
        faster = sum(b["spawnMs"] < a["spawnMs"] for a, b in zip(old, new))
        lines.append(f"| {name} | {len(new)} | {field('spawnMs')} | {field('peakMs')} | "
                     f"{sum(r['over32'] for r in old)} → {sum(r['over32'] for r in new)} | {faster} |")
    losses = [sum(v[i]["original"].get("removed", 0) for v in tests.values()) for i in (0, 1)]
    lines += ["", f"Originals lost {losses[0]} and {losses[1]} parts during settling. "
              "The difference came from stock-091, which lost two parts in one run and five in the other. "
              "The converted trains retained all their parts in both passes.", "",
              "## Trains selected for extra trials", "",
              "Times below are in milliseconds. Each side uses six runs with each library going first "
              "three times. The final column counts pairs where the installed train took longer to spawn. "
              "Absolute gaps of a few milliseconds can reflect where a spawn landed within the frame. "
              "These rows are selected because of their first results, so they cannot estimate the "
              "proportion of regressions for the full catalog.", "",
              "| Model | First spawn | Median spawn | Median peak frame | Median P95 frame | Slower |",
              "|---|---:|---:|---:|---:|---:|"]
    for key, trials in tests.items():
        if len(trials) < 6:
            continue
        def field(k, runs=trials):
            return (f"{median(v['original'][k] for v in runs):.2f} → "
                    f"{median(v[k] for v in runs):.2f}")
        slower = sum(r["spawnMs"] > r["original"]["spawnMs"] for r in trials)
        name = BASE["clean"](trials[0]["name"])
        lines.append(f"| {key} {name} | {field('spawnMs', trials[:1])} | {field('spawnMs')} | "
                     f"{field('peakMs')} | {field('p95Ms')} | {slower}/6 |")
    lines += ["", "All timing windows include the same 2.25-second settling period following the "
              "measured factory call. The large-object registration delays are included in spawn time. "
              "All model comparisons use the installed factory and their corresponding templates.", "",
              "[Every trial](spawn-repeats.csv) · [First pass](ROADWORTHY.md) · "
              "[Additional raw runs](../../benchmarks/mesh/spawn-repeats.json)", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rows, table = evaluate(load(source), load(source.with_name("spawn-repeats.json")), BASE["roster"]())
    for name, text in (("SPAWNS.md", report(rows)), ("spawn-repeats.csv", table)):
        if args.check:
            require((out / name).read_text(encoding="utf-8") == text, name + " stale")
        else:
            (out / name).write_bytes(text.encode("utf-8"))
    print(f"Validated {sum(len(v) for v in rows.values())} paired spawns with reversed order.")
