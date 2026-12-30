"""Validate and summarize paired Strasburg Studio Play Server roadworthiness captures.

Use python -B tools/mesh/roadworthy.py --check for read-only validation and rendering.
Omit --check to write the CSV and Markdown reports. Requires Python 3.9+.
The input is an array of decoded FleetRoadworthy batch objects with compare="always".
"""

import argparse
import csv
import html
import io
import json
import math
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
CAPTURE = ROOT / "benchmarks/mesh/roadworthy.json"
MANIFEST = ROOT / "performance/raw/stock-manifest.json"
OUTPUT = ROOT / "performance/mesh"
DIESELS = {"stock-053", "stock-065"}
TIMES = ("spawnMs", "peakMs", "p95Ms")
TIMING = TIMES + ("frames", "over32")
COUNTS = ("parts", "roots", "meshes", "faces", "proxies", "motors", "couplers", "seats", "cabs", "controllers")
OPTIONAL = ("anchored", "incomplete", "untouchable", "removed")
INSPECTION = COUNTS + ("mass", "speed")
RIG = {
    "roots": "Assembly roots", "seats": "Seats", "motors": "Powered hinges",
    "cabs": "Cab seats", "controllers": "Motor configurations", "couplers": "Tagged couplers",
    "untouchable": "Couplers with touch disabled", "anchored": "Anchored parts",
    "incomplete": "Incomplete hinges",
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_keys(items):
    obj = {}
    for key, value in items:
        require(key not in obj, f"Repeated JSON key {key!r}")
        obj[key] = value
    return obj


def load(path):
    return json.loads(path.read_text(encoding="utf-8-sig"), object_pairs_hook=unique_keys)


def roster():
    templates = load(MANIFEST)["templates"]
    require(set(templates) == {f"stock-{n:03}" for n in range(1, 102)}, "Expected 101 catalog models")
    names = {key: obj["name"] for key, obj in templates.items() if obj.get("active") is True}
    require(len(names) == 83 and DIESELS <= names.keys(), "Expected 83 selectable models in the manifest")
    return names


def number(value, where, *, count=False, minimum=0):
    require(type(value) in (int, float) and math.isfinite(value)
            and (not count or type(value) is int)
            and (minimum is None or value >= minimum), f"{where} has invalid value {value!r}")
    return value


def validate_trial(row, where):
    require(isinstance(row, dict), f"{where} must be an object")
    for key in ("pass", "cleaned"):
        require(type(row.get(key)) is bool, f"{where}.{key} must be boolean")
    issues = row.get("issues", {})
    require(isinstance(issues, dict) and row["pass"] == (not issues), f"{where} pass and issues disagree")
    for code, info in issues.items():
        require(code and isinstance(info, dict) and isinstance(info.get("first"), str) and info["first"].strip(),
                f"{where} malformed issue {code}")
        number(info.get("n"), f"{where}.{code}.n", count=True, minimum=1)
    require(row["cleaned"] or "cleanup" in issues, f"{where} missing cleanup issue")

    # An actual early error can leave a trial without timings or an inspection.
    # Never fill missing measurements with zero or accept a truncated success.
    timed, inspected = "frames" in row, "parts" in row
    if not timed:
        require(issues.keys() & {"catalog", "berth", "preflight", "spawn", "settle"}
                and not any(k in row for k in TIMING[1:]), f"{where} missing timing data")
        if "spawnMs" in row:
            number(row["spawnMs"], f"{where}.spawnMs")
    else:
        for key in TIMING:
            number(row.get(key), f"{where}.{key}", count=key in ("frames", "over32"))
        require(row["frames"] > 0 and row["over32"] <= row["frames"]
                and 0 < row["p95Ms"] <= row["peakMs"], f"{where} inconsistent Heartbeat readings")
    if inspected:
        require(timed, f"{where} inspection without timing data")
        for key in INSPECTION + OPTIONAL:
            number(row.get(key, 0 if key in OPTIONAL else None), f"{where}.{key}",
                   count=key in COUNTS + OPTIONAL)
        require(row.get("untouchable", 0) <= row["couplers"], f"{where} invalid disabled coupler count")
    else:
        require(not any(k in row for k in INSPECTION + OPTIONAL)
                and (not timed or issues.keys() & {"settle", "inspect"}), f"{where} incomplete inspection")


# Each entry specifies the support count, required final roots, and the observed
# original triples of (assembly roots, missing parts, anchors). The changes are
# checked against exact runtime evidence. New errors remain open even on these IDs.
SUPPORTS = {
    **{f"stock-{n:03}": (2, 27, {(28, 1, 0)}, "tender cover and control")
       for n in (3, 86, 99, 100, 101)},
    "stock-039": (4, 37, {(37, 80, 0)}, "four holiday light curves"),
    "stock-041": (3, 32, {(35, 0, 3)}, "two spark emitters and a horn placeholder"),
    "stock-042": (3, 32, {(35, 0, 3)}, "two spark emitters and a horn placeholder"),
    "stock-059": (1, 32, {(33, 0, 0)}, "paired side markings"),
    "stock-091": (3, 27, {(27, 5, 0), (28, 2, 0)}, "two flags and the bell control"),
}


def assembly_review(row, where):
    key, old = row["id"], row["original"]
    if "supports" not in row:
        return None, set(), set()
    require(key in SUPPORTS, f"{where} unplanned supports")
    count, final, allowed, description = SUPPORTS[key]
    require(number(row["supports"], where, count=True) == count, f"{where} incorrect support count")
    require(number(row.get("maxSupportDrift"), where) <= .012, f"{where} support drift")
    require((old.get("roots"), old.get("removed", 0), old.get("anchored", 0)) in allowed
            and row.get("roots") == final and not row.get("removed") and not row.get("anchored"),
            f"{where} unexpected outcome on repaired train")
    permitted = {}
    original = {}
    if old["roots"] != final:
        diff = f"{old['roots']}->{final}"
        permitted["roots"] = diff
        permitted["original_roots"] = diff
    if old.get("anchored") == 3:
        permitted.update(anchored="3->0", original_anchored="3->nil")
    if key == "stock-091" and old["roots"] == 28:
        # The legacy bell control can either stay loose or disappear below the map.
        original = {"roots": "27->28", "startupRemovals": "5->2"}
        if set(old.get("issues", {})) == set(original):
            permitted["original"] = "Original run also needs inspection"
    def matched(trial, changes):
        return {code for code, text in changes.items()
                if trial.get("issues", {}).get(code) == {"n": 1, "first": text}}
    return description, matched(row, permitted), matched(old, original)


def validate_pair(row, where):
    key = row["id"]
    validate_trial(row, where)
    require("original" in row and "originalSkipped" not in row and row["cleaned"] and "spawnMs" in row,
            f"{where} missing a completed comparison attempt. Recapture this ID with compare=always")
    old = row["original"]
    validate_trial(old, f"{where}.original")
    require(old.get("id", key) == key, f"{where} mismatched original ID")
    issues = row.get("issues", {})
    require(("original" in issues) == (not old["pass"]), f"{where} original status disagrees")
    compared = "mass" in row and old.get("mass", 0) > 0
    if compared:
        delta = row.get("delta")
        require(isinstance(delta, dict), f"{where} missing deltas")
        expected = {k: row[k] - old[k] for k in TIMES + ("parts",)}
        expected["massPct"] = 100 * (row["mass"] - old["mass"]) / old["mass"]
        for field, expected_value in expected.items():
            value = number(delta.get(field), f"{where}.delta.{field}", minimum=None)
            require(math.isclose(value, expected_value, abs_tol=0.000051),
                    f"{where} inconsistent {field} delta")
    else:
        require("delta" not in row, f"{where} deltas with no usable mass baseline")
    for field in RIG:
        different = compared and old.get(field, 0) != row.get(field, 0)
        require(("original_" + field in issues) == different, f"{where} inconsistent {field} comparison")

    # Lua omits a zero untouchable count, so the emitted difference reads "2->nil".
    change = issues.get("original_untouchable", {})
    repair = (key in DIESELS and old.get("couplers") == row.get("couplers") == 2
              and old.get("untouchable") == 2 and row.get("untouchable", 0) == 0
              and change.get("n") == 1 and change.get("first") in ("2->nil", "2->0"))
    support, current_notes, original_notes = assembly_review(row, where)
    review = [(side, code, info)
              for trial, side in ((old, "Original"), (row, "Current / comparison"))
              for code, info in trial.get("issues", {}).items()
              if code not in (current_notes if trial is row else original_notes)
              and not (trial is row and repair and code == "original_untouchable")]
    return repair, review, support


def validate(batches, names):
    require(isinstance(batches, list) and batches, "Expected a nonempty JSON array of batch objects")
    indexed = {}
    for index, batch in enumerate(batches, 1):
        label = f"Batch {index}"
        require(isinstance(batch, dict), f"{label} is not an object")
        rows = batch.get("rows")
        require(isinstance(rows, list) and len(rows) <= 20, f"{label} expected up to 20 rows")
        for k in ("passed", "failed", "compared"):
            number(batch.get(k), f"{label}.{k}", count=True)
        require(batch["compared"] == len(rows), f"{label} needs a matching original for every row")
        require(1 <= number(batch.get("settle"), f"{label}.settle") <= 4, f"{label} invalid settle window")
        number(batch.get("seconds"), f"{label}.seconds")
        skipped = batch.get("unlisted")
        require(isinstance(skipped, list) and (rows or skipped) and all(type(n) is int and 1 <= n <= 101
                and f"stock-{n:03}" not in names for n in skipped)
                and len(set(skipped)) == len(skipped), f"{label} invalid unlisted IDs")
        if "nextFirst" in batch:
            n = number(batch["nextFirst"], f"{label}.nextFirst", count=True)
            require(f"stock-{n:03}" in names, f"{label} invalid continuation ID")
        for position, row in enumerate(rows):
            key = row.get("id") if isinstance(row, dict) else None
            require(isinstance(key, str) and key in names, f"{label} unknown or unlisted ID {key!r}")
            require(key not in indexed, f"{label} duplicate ID {key}")
            repair, review, support = validate_pair(row, f"{label} {key}")
            require(row["original"]["cleaned"] or position == len(rows) - 1,
                    f"{label} continued after a cleanup failure")
            indexed[key] = dict(row, name=names[key], batch=index, settle=batch["settle"],
                                repair=repair, review=review, support=support)
        passed = sum(row["pass"] for row in rows)
        require((batch["passed"], batch["failed"]) == (passed, len(rows) - passed),
                f"{label} pass/fail counters disagree")
        cleaned = rows[-1]["original"]["cleaned"] if rows else True
        require(batch.get("cleaned") is cleaned, f"{label} cleanup status disagrees")
    missing = sorted(names.keys() - indexed.keys())
    require(not missing, "Missing selectable stock IDs " + ", ".join(missing))
    found = {k for k, row in indexed.items() if row["support"]}
    require(not found or found == SUPPORTS.keys(), "Missing part of support check")
    return [indexed[k] for k in sorted(indexed)]


def metric(row, field):
    if field in OPTIONAL and "parts" in row:
        return row.get(field, 0)
    return row.get(field)


def as_csv(rows):
    buf = io.StringIO(newline="")
    fields = TIMING + INSPECTION + OPTIONAL
    writer = csv.writer(buf, lineterminator="\n")
    writer.writerow(["id", "name", "batch", "settle_s", "raw_pair_pass", "original_pass",
                     "original_cleaned", "current_cleaned", "expected_coupler_repair", "needs_review",
                     *(f"{field}_{suffix}" for field in fields for suffix in ("original", "current", "delta")),
                     "mass_delta_pct", "original_first", "verified_supports", "max_support_drift_studs", "parts_attached",
                     "original_issues", "current_and_comparison_issues"])
    for row in rows:
        old = row["original"]
        values = []
        for field in fields:
            before, after = metric(old, field), metric(row, field)
            values.extend((before, after, round(after - before, 2) if None not in (before, after) else None))
        writer.writerow([row["id"], row["name"], row["batch"], row["settle"], row["pass"], old["pass"],
                         old["cleaned"], row["cleaned"], row["repair"], bool(row["review"]), *values,
                         row.get("delta", {}).get("massPct"),
                         row.get("originalFirst"), row.get("supports", 0), row.get("maxSupportDrift"), row["support"],
                         *(json.dumps(t.get("issues", {}), sort_keys=True, ensure_ascii=False) for t in (old, row))])
    return buf.getvalue()


def clean(text):
    return html.escape(" ".join(text.split()), quote=False).replace("|", "&#124;").replace(chr(96), "&#96;")


def selection(rows, test):
    return ", ".join(r["id"] for r in rows if test(r))


def markdown(rows, batches):
    size = len(rows)
    orig = [r["original"] for r in rows]
    raw = sum(r["pass"] for r in rows)
    review = [r for r in rows if r["review"]]
    repairs = [r for r in rows if r["repair"]]
    supports = [r for r in rows if r["support"]]
    inspected = [r for r in rows if "parts" in r and "parts" in r["original"]]
    timed = [r for r in rows if "frames" in r and "frames" in r["original"]]
    windows = ", ".join(f"{w:g}" for w in sorted({r["settle"] for r in rows}))
    lines = [
        "# Selectable fleet · Studio roadworthiness",
        "",
        f"**{size} of 83 selectable models** had paired test attempts in {len(batches)} batches. "
        "The catalog also contains 18 unlisted models outside this test.",
        "",
        f"- The initial comparison recorded **{raw} passing and {size - raw} failing pairs**. "
        f"The original model triggered a flag in {sum(not r['pass'] for r in orig)} of {size} trials. "
        "This check flags all changes to the original assembly and coupler counts, including repairs.",
        f"- **{len(review)} pairs need review** after checking {len(repairs)} models with contact repairs and "
        f"{len(supports)} models with repaired body attachments against their specific expected changes.",
        f"- Cleanup succeeded for {sum(r['cleaned'] for r in rows + orig)} of {2 * size} test copies.",
        f"- {len(timed)} pairs returned full timing windows and {len(inspected)} returned both inspections.",
        f"- Recorded settle windows were {windows} seconds. Batch elapsed times totaled "
        f"{sum(b['seconds'] for b in batches):,.2f} seconds.",
        "",
        "The [per-train CSV](roadworthy.csv) includes every pair and both issue records. "
        "Blank cells mean the measurement was unavailable. Deltas are current minus original.",
        "",
        "## Findings",
        "",
    ]
    if repairs:
        for r in repairs:
            lines.append(f"- {r['id']} {clean(r['name'])} retained two couplers. "
                         "Touch was disabled on both original ends and enabled on both current ends.")
    else:
        lines.append("No paired reading showed the exact two-end diesel contact repair.")
    lines.extend(["", "Only stock-053 and stock-065 qualify for that exception. "
                  "The test inspects CanTouch and attachment wiring. An actual coupling requires a contact test.", ""])
    if supports:
        lines.extend([f"Verified {sum(r['supports'] for r in supports)} support welds after release. "
                      f"The largest offset from the authored frame was "
                      f"{max(r['maxSupportDrift'] for r in supports):.5f} studs. "
                      "The raw test records a difference whenever a free assembly becomes attached, "
                      "including the removal of the six stationary parts from the two No. 611 variants.",
                      "", "| Model | Attached components | Assembly roots | Parts lost at startup |",
                      "| --- | --- | ---: | ---: |"])
        for r in supports:
            old = r["original"]
            lines.append(f"| {r['id']} {clean(r['name'])} | {r['support']} | "
                         f"{old['roots']} → {r['roots']} | {old.get('removed',0)} → {r.get('removed',0)} |")
        lines.extend(["", "The earlier startup trace and both raw issue records stay in the project. "
                      "SilverStar's original control can either fall through the map or remain loose. "
                      "Only those two measured outcomes qualify as expected differences.", ""])
    if review:
        lines.extend(["| Model | Trial | Issue | Count | First detail |", "| --- | --- | --- | ---: | --- |"])
        for r in review:
            for trial, code, info in sorted(r["review"], key=lambda x: x[:2]):
                lines.append(f"| {r['id']} {clean(r['name'])} | {trial} | {clean(code)} | "
                             f"{info['n']} | {clean(info['first'])} |")
    else:
        lines.append("The recorded issue lists contain no additional findings.")
    lines.extend(["", "## Server timing", "",
                  "Each column uses paired trials with both timing windows, including flagged models. "
                  "The paired median uses each model's own difference. Lower times are faster.", ""])
    if timed:
        lines.extend(["| Reading | Original median | Current median | Paired median Δ | Lower / equal / higher |",
                      "| --- | ---: | ---: | ---: | ---: |"])
        slowest = []
        for key, title in zip(TIMES, ("Factory spawn", "Peak Heartbeat gap", "p95 Heartbeat gap")):
            before = [r["original"][key] for r in timed]
            after = [r[key] for r in timed]
            diffs = [round(b - a, 2) for a, b in zip(before, after)]
            groups = (sum(d < 0 for d in diffs), diffs.count(0), sum(d > 0 for d in diffs))
            lines.append(f"| {title} | {median(before):,.2f} ms | {median(after):,.2f} ms | "
                         f"{median(diffs):+,.2f} ms | {' / '.join(map(str, groups))} |")
            if max(diffs) > 0:
                r = timed[diffs.index(max(diffs))]
                slowest.append(f"- Largest increase for {title.lower()} was {max(diffs):+,.2f} ms "
                               f"on {r['id']} {clean(r['name'])}.")
        lines.extend(["", *slowest])
        for name, trials in (("Original", [r["original"] for r in timed]), ("Current", timed)):
            gaps, frames = sum(t["over32"] for t in trials), sum(t["frames"] for t in trials)
            lines.append(f"- {name} runs had {gaps:,} of {frames:,} Heartbeat intervals over 32 ms "
                         f"({gaps / frames:.2%}).")
    else:
        lines.append("No paired timing window was available.")
    lines.extend(["", "## Geometry, controls and physics", "",
                  "Totals use models with both inspections. The change column counts pairs with unequal values, "
                  "including intentional changes. Counts refer to surviving parts after settling.", ""])
    if inspected:
        lines.extend(["| Measure | Original | Current | Δ | Pairs changed |",
                      "| --- | ---: | ---: | ---: | ---: |"])
        fields = {"parts": "Parts", "meshes": "Replacement meshes", "faces": "Tagged mesh faces",
                  "proxies": "DetailMass parts", **RIG, "mass": "Finite assembly mass (RMU)"}
        for field, label in fields.items():
            pairs = [(metric(r["original"], field), metric(r, field)) for r in inspected]
            old, new = sum(a for a, _ in pairs), sum(b for _, b in pairs)
            digits = 2 if field == "mass" else 0
            lines.append(f"| {label} | {old:,.{digits}f} | {new:,.{digits}f} | "
                         f"{new - old:+,.{digits}f} | {sum(a != b for a, b in pairs)} |")
        for field, description in (("anchored", "anchored parts"), ("untouchable", "couplers with touch disabled")):
            ids = selection(inspected, lambda r: r.get(field))
            lines.extend(["", f"Current trials found {description} on {ids}." if ids else
                          f"Current trials found no {description}."])
        masses = [(r["delta"]["massPct"], r["id"]) for r in inspected if "delta" in r]
        if masses:
            worst, model = max(masses, key=lambda item: abs(item[0]))
            lines.extend(["", f"Across {len(masses)} positive original mass readings, the median paired change was "
                          f"{median(x for x, _ in masses):+.4f}%. The largest absolute change was "
                          f"{worst:+.4f}% on {model}."])
    else:
        lines.append("No paired inspection was available.")
    lines.extend(["", "## Scope", "",
                  "The server spawned each empty model on a clear berth. The original ran first on even stock IDs. "
                  "One run per variant leaves results sensitive to loading, cache order and Studio scheduling. "
                  "Factory time includes intentional setup waits. Heartbeat gaps cover spawning and settling.",
                  "",
                  "The original roster recorded three anchored parts on each No. 611 variant and 266 incomplete "
                  "hinges across selectable stock. The fixture checks counts against those baselines. "
                  "Static checks cannot establish ride quality, player controls, braking or live multiplayer behavior.",
                  "",
                  "Finite mass excludes infinite assemblies and can change with ride adjustments. "
                  "Face counts cover replacement mesh metadata only. Client rendering, draw calls, frame rates "
                  "and on-screen triangles require separate captures.", ""])
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate and render in memory without writing files.")
    args = parser.parse_args()
    try:
        batches = load(CAPTURE)
        rows = validate(batches, roster())
        sheet, report = as_csv(rows), markdown(rows, batches)
        if not args.check:
            OUTPUT.mkdir(parents=True, exist_ok=True)
            (OUTPUT / "roadworthy.csv").write_bytes(sheet.encode("utf-8"))
            (OUTPUT / "ROADWORTHY.md").write_bytes(report.encode("utf-8"))
    except (OSError, KeyError, TypeError, ValueError, OverflowError) as exc:
        parser.error(f"Could not build the roadworthiness report. {exc}")
    print(f"Validated {len(rows)} paired attempts. {sum(not r['pass'] for r in rows)} raw failures, "
          f"{sum(r['repair'] for r in rows)} expected coupler changes, "
          f"{sum(bool(r['review']) for r in rows)} pairs need review.")
    print("Checked in memory." if args.check else f"Wrote roadworthy.csv and ROADWORTHY.md to {OUTPUT}")


if __name__ == "__main__":
    main()
