"""Read-only smoke check for Strasburg Railroad Studio captures.

Usage: python -B tools/verify-captures.py [path/to/performance/raw]
Exit 1 for invalid captures or hard regressions. Warnings alone exit 0.
Python 3.10+, standard library only. Never writes files.
"""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path

DEFAULT = Path(__file__).resolve().parents[1] / "performance" / "raw"
FILES = ("fleet-before", "fleet-after", "map-before", "map-after", "catalog-pairs")
LOADS = ("0", "1", "5", "10")
DIRECTIONS = {"+X", "-X", "+Z", "-Z"}
POINTS = {"spawn", "station", "gift shop", "engines", "freight", "hoppers",
          "red caboose", "Esbenshade", "Leamans", "Paradise", "turntable"}
# 101 models, 83 selectable IDs. When present, previews.json also checks names.
IDS = {f"stock-{n:03}" for n in range(1, 102)
       if n not in {*range(5, 17), 44, 45, 46, 55, 89, 95}}
RENDER = "tri draw frames fps median p95 cpu gpu moving instances world rx"
SERVER = "physics heartbeat contacts step moving tx".split()
SPAWN = "create worst over32"
RIG = "roots loose anchored hinges motors wheels"
PAIRED = RIG + " axles seats broken"
PASSES = "Terrain Grass Opaque Transparent Shadows Particles Cloud UI".split()


def finite(v):
    return type(v) in (int, float) and math.isfinite(v)


def unique(items):
    result = {}
    for key, val in items:
        if key in result:
            raise ValueError(f"duplicate JSON key {key!r}")
        result[key] = val
    return result


def parse_float(text):
    value = float(text)
    if not math.isfinite(value):
        raise ValueError(f"non-finite value {text}")
    return value


def read(path):
    value = json.loads(path.read_bytes(), object_pairs_hook=unique,
                       parse_constant=parse_float, parse_float=parse_float)
    if value is None:
        raise ValueError("null capture")
    return value


def dimensions(raw):
    match = re.fullmatch(r"\s*(\d+)\s*[,x×]\s*(\d+)\s*", str(raw))
    if not match or min(map(int, match.groups())) <= 0:
        raise ValueError(f"invalid scene dimensions {raw!r}")
    return "x".join(match.groups())


class Audit:
    def __init__(self):
        self.errors, self.warnings, self.info = [], [], []

    def check(self, condition, message):
        if not condition:
            self.errors.append(message)

    def run(self, label, check, *args):
        """A malformed section must not prevent checks of other files."""
        try:
            return check(*args)
        except (OSError, ValueError, KeyError, TypeError, AttributeError, IndexError, OverflowError) as exc:
            self.errors.append(f"{label} - {type(exc).__name__} {exc}")
            return None

    def keys(self, where, actual, expected):
        actual, expected = set(actual), set(expected)
        for label, items in (("missing", expected - actual), ("unexpected", actual - expected)):
            if items:
                self.errors.append(f"{where} {label} {', '.join(sorted(map(str, items)))}")

    def numbers(self, where, record, fields):
        bad = [k for k in fields.split() if not finite(record.get(k)) or record[k] < 0]
        self.check(not bad, f"{where} missing or invalid {', '.join(bad)}")
        return not bad

    def named(self, where, rows):
        result = {}
        if not isinstance(rows, list):
            raise ValueError(f"{where} expected an array")
        for row in rows:
            name = row.get("name")
            if not isinstance(name, str) or not name.strip():
                self.errors.append(f"{where} lacks a model name")
                continue
            self.check(name not in result, f"{where} duplicate {name}")
            result[name] = row
        return result

    def cameras(self, where, views, expected, route=False):
        fields = RENDER + (" worst memory parts tx request physics heartbeat" if route else " peak mem")
        seen, geometry = set(), {}
        for v in views:
            name = v["dir" if route else "view"]
            at = where + " / " + name
            self.check(name not in seen, f"{at} duplicate camera")
            seen.add(name)
            if not self.numbers(at, v, fields):
                continue
            self.check(v["frames"] > 0 and v["fps"] > 0, f"{at} no measured frames")
            self.check(v["median"] <= v["p95"] <= v["worst" if route else "peak"],
                       f"{at} invalid frame percentiles")
            key = (v["draw"], v["tri"])
            if key in geometry:
                self.errors.append(f"{at} counters match {geometry[key]} {key}. Check for a frozen camera.")
            geometry[key] = name
            if route:
                for channel in PASSES:
                    if channel in v:
                        p = v[channel]
                        self.check(isinstance(p, list) and len(p) == 2 and all(finite(n) and n >= 0 for n in p),
                                   f"{at} invalid {channel} pass")
        self.keys(where + " cameras", seen, expected)

    def route(self, raw, label):
        rows, viewport, fov, stream = raw
        size = dimensions(viewport)
        self.check(finite(fov) and 0 < fov <= 120, f"{label} invalid field of view")
        self.check(type(stream) is bool, f"{label} invalid streaming state")
        stations = {}
        for rec in rows:
            stations.setdefault(rec["name"], []).append(rec)
        self.keys(label + " stations", stations, POINTS)
        for name, views in stations.items():
            self.cameras(f"{label} / {name}", views, DIRECTIONS, True)
        self.info.append(f"{label} | {size}, {fov} deg FOV, {len(rows)} views at {len(stations)} points")
        return size, fov, stream

    def sample(self, label, step, sample, order):
        at = f"{label} / {step}"
        count = 10 if step == "steady" else int(step)
        self.cameras(at, sample["client"], {"yard", "engines"})
        if step != "steady":
            for name, rec in self.named(at + " spawns", sample["created"]).items():
                self.check(name not in order, f"{at} duplicate spawn {name}")
                self.numbers(at + " / " + name, rec, SPAWN)
                order.append(name)
        server = sample["server"]
        fields = " ".join(k + suffix for k in SERVER for suffix in ("", "95", "Peak"))
        if self.numbers(at + " server", server, fields + " mem instances world"):
            for k in SERVER:
                self.check(server[k] <= server[k+"95"] <= server[k+"Peak"], f"{at} unordered {k} samples")
        stock = self.named(at + " stock", server["stock"])
        self.check(len(stock) == count, f"{at} expected {count} trains, found {len(stock)}")
        self.keys(at + " stock", stock, order)
        for name, obj in stock.items():
            self.numbers(at + " / " + name, obj, "parts welds scripts collidable total anchored hinges")

    def fleet(self, raw, label):
        samples = raw["samples"]
        ws, catalog, memory, instances, stream, viewport, quality = samples["setup"]
        size = dimensions(viewport)
        self.check(raw.get("place") == 5690559708, f"{label} wrong place ID")
        self.check(all(finite(v) and v >= 0 for v in (ws, catalog, memory, instances)),
                   f"{label} invalid setup readings")
        self.check(type(stream) is bool and isinstance(quality, str) and quality, f"{label} invalid settings")
        self.check(not raw.get("unusableViews"), f"{label} flagged unusable views")
        order = []
        for step in LOADS:
            if step not in samples:
                self.errors.append(f"{label} missing load step {step}")
            else:
                self.run(f"{label} / {step}", self.sample, label, step, samples[step], order)
        if "steady" in raw:
            self.run(label + " steady", self.sample, label, "steady", raw["steady"], order)
        if "details" in raw:
            self.cameras(label + " close-ups", raw["details"], {"shed", "platform", "yard"})
        for view in ("yard", "engines"):
            signatures = {(v.get("draw"), v.get("tri")) for step in LOADS
                          for v in samples.get(step, {}).get("client", []) if v.get("view") == view}
            self.check(len(signatures) > 1, f"{label} frozen {view} counters across loads")
        for area, fields in (("integrity", RIG + " parts mass"), ("mechanisms", "ang vel motion hingeR missing")):
            self.keys(f"{label} {area}", raw[area], order)
            for name, obj in raw[area].items():
                self.numbers(f"{label} {area} / {name}", obj, fields)
        if "catalog" in raw:
            inv = raw["catalog"]
            self.check(inv.get("ids") == 83, f"{label} expected 83 menu IDs")
            self.check(not any(inv.get(k) for k in ("missing", "duplicate")),
                       f"{label} catalog has broken or duplicate references")
            self.check((inv.get("models"), inv.get("refs"), inv.get("unavailable")) == (101, 86, 1),
                       f"{label} unexpected catalog or menu reference count")
            # StockAudit identifies untouched models separately from missing or duplicate references.
            # The pre-migration capture did not assign IDs to these unlisted, trackless models.
            if label == "fleet-after" or inv.get("unaddressed") or inv.get("unlistedIds"):
                expected = {f"stock-{n:03}" for n in range(1, 102)} - IDS
                unlisted = inv.get("unlistedIds", [])
                names = inv.get("unaddressed", [])
                self.check(isinstance(names, list) and len(names) == len(expected)
                           and all(isinstance(name, str) and name.strip() for name in names)
                           and isinstance(unlisted, list) and len(unlisted) == len(expected)
                           and set(unlisted) == expected,
                           f"{label} unexpected set of unbuilt templates")
            self.numbers(label + " inventory", inv, "refs models clientCatalog unavailable")
            self.numbers(label + " inventory", inv["counts"], "parts instances sources")
        else:
            self.warnings.append(f"{label} no catalog inventory")
        self.info.append(f"{label} | {size}, {str(quality).split('.')[-1]}, {len(order)} models, "
                         f"{catalog} ReplicatedStorage descendants")
        return size, quality, stream, order

    def compare_rig(self, where, before, after, fields):
        changes = []
        for k in fields.split():
            old, new = before.get(k), after.get(k)
            if finite(old) and finite(new) and old != new:
                if k in ("broken", "loose") and new > old:
                    self.errors.append(f"{where} increased {k} {old} -> {new}")
                else:
                    changes.append(f"{k} {old} -> {new}")
        if changes:
            self.warnings.append(f"{where} changed mechanism counts | {', '.join(changes)}")

    def drift(self, where, before, after, speed_key, spin_key):
        prior, speed, spin = before.get(speed_key), after.get(speed_key), after.get(spin_key)
        if not all(map(finite, (prior, speed, spin))):
            return
        # Review thresholds, not an assertion that all wheels should be completely stationary.
        if speed > 0.5 or spin > 0.25:
            findings = self.errors if speed > 2 and speed > prior + 0.5 else self.warnings
            findings.append(f"{where} at rest | maximum speed {prior:.3f} -> {speed:.3f} studs/s, "
                            f"angular speed after {spin:.3f} rad/s")

    def compare_fleets(self, before, after):
        for key in ("steady", "details"):
            self.check((key in before) == (key in after), f"Unpaired fleet field {key}")
        for name, rec in before["integrity"].items():
            if name in after["integrity"]:
                self.compare_rig("Fleet " + name, rec, after["integrity"][name], RIG)
        for name, rec in before["mechanisms"].items():
            if "#611" in name and name in after["mechanisms"]:
                self.drift("Fleet " + name, rec, after["mechanisms"][name], "vel", "ang")

    def preview_ids(self, rows):
        names = {}
        for entry in rows:
            ident, name = entry[6], entry[0]
            self.check(ident not in names, f"Duplicate preview ID {ident}")
            names[ident] = name
        self.keys("Preview IDs", names, IDS)
        return names

    def pair(self, stock_id, item, names):
        name = item["name"]
        at = f"{stock_id} / {name}"
        self.check(isinstance(name, str) and name.strip(), f"{stock_id} missing model name")
        if stock_id in names:
            self.check(name == names[stock_id], f"{at} mismatched preview name {names[stock_id]!r}")
        for side in ("before", "after"):
            obj = item[side]
            key = f"{at} {side}"
            self.check(obj.get("name", name) == name, f"{key} mismatched model")
            counts = PAIRED + " parts welds scripts collision over32"
            if self.numbers(key, obj, counts):
                self.check(all(int(obj[k]) == obj[k] for k in counts.split()), f"{key} fractional count")
            self.numbers(key, obj, "mass spin moving create worst")
            low, high = obj.get("low"), obj.get("high")
            heights = (low, high) if obj.get("wheels") else [v for v in (low, high) if v is not None]
            self.check(all(finite(v) for v in heights) and (len(heights) < 2 or low <= high),
                       f"{key} missing or invalid marker heights")
        a, b = item["before"], item["after"]
        self.compare_rig(at, a, b, PAIRED)
        if stock_id in ("stock-041", "stock-042") or "#611" in name:
            self.drift(at, a, b, "moving", "spin")
        if finite(a.get("broken")) and a["broken"] > 0:
            self.info.append(f"{at} pre-existing incomplete hinges {a['broken']} -> {b.get('broken')}")

    def inventory(self, pairs, names):
        self.keys("Stock IDs", pairs, names or IDS)
        for stock_id, item in pairs.items():
            self.run(stock_id, self.pair, stock_id, item, names)
        self.info.append(f"Individual stock | {len(pairs)} pairs, {len(names)} preview references checked")

    def verify(self, path):
        files = {key: self.run(key, read, path / (key + ".json")) for key in FILES}
        for key, raw in files.items():
            if raw is None and not any(msg.startswith(key + " —") for msg in self.errors):
                self.errors.append(f"{key} is null")
        preview_path = path / "previews.json"
        names = {}
        if preview_path.is_file():
            names = self.run("previews", lambda: self.preview_ids(read(preview_path))) or {}
        else:
            self.warnings.append("previews.json absent. Using known selectable IDs without name matching.")
        if files["catalog-pairs"] is not None:
            self.run("catalog-pairs", self.inventory, files["catalog-pairs"], names)
        for section, check in (("fleet", self.fleet), ("map", self.route)):
            a, b = [section + "-" + phase for phase in ("before", "after")]
            x, y = [self.run(k, check, files[k], k) if files[k] is not None else None for k in (a, b)]
            if x and y:
                self.check(x[:2] == y[:2], f"{section} settings mismatch {x[:2]} vs {y[:2]}")
                if x[2] != y[2]:
                    self.warnings.append(f"{section} streaming changed {x[2]} -> {y[2]}")
                if section == "fleet":
                    self.check(x[3] == y[3], "Fleet model names or spawn order changed")
                    self.run("Fleet comparison", self.compare_fleets, files[a], files[b])
        return int(bool(self.errors))

    def report(self):
        for label, messages in (("INFO", self.info), ("WARN", self.warnings), ("FAIL", self.errors)):
            for message in messages:
                print(f"{label}  {message}")
        print(f"{'FAIL' if self.errors else 'PASS'}  {len(self.errors)} failures, {len(self.warnings)} warnings")


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="backslashreplace")
    parser = argparse.ArgumentParser(description="Check Studio measurements without writing any files.")
    parser.add_argument("raw", nargs="?", type=Path, default=DEFAULT, help="Raw directory, default performance/raw")
    audit = Audit()
    status = audit.verify(parser.parse_args().raw)
    audit.report()
    return status


if __name__ == "__main__":
    raise SystemExit(main())
