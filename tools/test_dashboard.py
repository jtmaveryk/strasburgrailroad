"""Run with python -B tools/test_dashboard.py. No files or active captures are changed."""
from __future__ import annotations

import copy
import csv
import io
import json
import re
import runpy
import unittest
from pathlib import Path
from unittest.mock import patch

module = runpy.run_path(str(Path(__file__).with_name("build-performance.py")), run_name="dashboard")
raw = module["ROOT"] / "raw"
fleet = json.loads((raw / "fleet-before.json").read_bytes())
optional_details = fleet.pop("details", None)
optional_catalog = fleet.pop("catalog", None)
fleet.pop("detailNote", None)
route = json.loads((raw / "map-before.json").read_bytes())


class DashboardTests(unittest.TestCase):
    def setUp(self):
        self.after = copy.deepcopy(fleet)
        self.map_after = copy.deepcopy(route)

    def compare(self):
        return module["compare"](fleet, self.after, route, self.map_after)

    def test_identity(self):
        result = self.compare()
        self.assertEqual(len(result["map"]["rows"]), 44)
        self.assertEqual(len(result["spawn"]["rows"]), 10)
        self.assertEqual(len(result["fleet"]["rows"]), 10)
        self.assertIsNone(result["details"])
        for section in ("fleet", "setup", "spawn", "map", "server"):
            for row in result[section]["rows"]:
                for pair in row["values"].values():
                    self.assertEqual(*pair)

    def test_pairing_and_aggregate(self):
        sample = self.after["samples"]["10"]
        orig = sample["client"][0]
        view = orig["view"]
        orig["draw"] += 17
        sample["client"].reverse()
        sample["server"]["stock"].reverse()
        self.map_after[0].reverse()
        result = self.compare()
        row = next(r for r in result["fleet"]["rows"] if r["tag"] == view and r["name"] == "10 trains")
        self.assertEqual(module["differences"](row["values"]["draw"])[0], 17)
        self.assertEqual(result["server"]["rows"][3]["values"]["scripts"][0],
                         sum(v["scripts"] for v in sample["server"]["stock"]))
        for row in result["map"]["rows"]:
            self.assertEqual(*row["values"]["tri"])

    def test_optional_closeups(self):
        a, b = copy.deepcopy(fleet), self.after
        for record in (a, b):
            record["details"] = copy.deepcopy(optional_details) or [
                dict(record["samples"][step]["client"][0], view=view)
                for step, view in zip(("1", "5", "10"), ("shed", "platform", "yard"))
            ]
        b["details"].reverse()
        result = module["compare"](a, b, route, self.map_after)
        self.assertEqual([r["tag"] for r in result["details"]["rows"]], ["shed", "platform", "yard"])
        self.assertIn("details,shed", module["fleet_csv"](result))
        with self.assertRaisesRegex(ValueError, "Close-up"):
            self.compare()

    def test_catalog_and_detail_notes(self):
        a, b = copy.deepcopy(fleet), self.after
        inventory = optional_catalog or {"models": 101, "counts": {"parts": 10, "excessive": 1}}
        for capture in (a, b):
            capture["catalog"] = copy.deepcopy(inventory)
        b["catalog"]["counts"]["excessive"] = 0
        a["detailNote"] = "Detail view"
        result = module["compare"](a, b, route, self.map_after)
        self.assertEqual(result["detailNotes"][0], "Detail view")
        self.assertEqual(result["catalog"]["rows"][0]["values"]["excessive"],
                         [inventory["counts"]["excessive"], 0])
        self.assertIn("catalog,,Edit inventory", module["fleet_csv"](result))
        del b["catalog"]["counts"]["excessive"]
        result = module["compare"](a, b, route, self.map_after)
        self.assertIsNone(result["catalog"]["rows"][0]["values"]["excessive"][1])

    def test_missing_pass_not_treated_as_zero(self):
        first = self.map_after[0][0]
        first.pop("Terrain")
        result = self.compare()
        values = result["map"]["rows"][0]["values"]["Terrain_draw"]
        self.assertEqual(values, [route[0][0]["Terrain"][0], None])
        self.assertEqual(module["differences"](values), ("", ""))
        self.assertEqual(module["differences"]([0, 8]), (8, ""))

    def test_validate_viewport_and_frozen_counters(self):
        self.after["samples"]["setup"][5] = "360, 640"
        with self.assertRaisesRegex(ValueError, "viewport"):
            self.compare()
        self.after = copy.deepcopy(fleet)
        left, right = self.after["samples"]["1"]["client"]
        right.update({key: left[key] for key in ("tri", "draw")})
        with self.assertRaisesRegex(ValueError, "frozen"):
            self.compare()

    def test_bad_rows(self):
        self.map_after[0][0]["p95"] = float("nan")
        with self.assertRaisesRegex(ValueError, "finite"):
            self.compare()
        self.map_after[0][0] = self.map_after[0][1]
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            self.compare()
        self.map_after = copy.deepcopy(route)
        self.after["samples"]["5"]["server"]["stock"].pop()
        with self.assertRaisesRegex(ValueError, "stock"):
            self.compare()

    def test_individual_stock_pairs(self):
        name = "Same train name"
        values = dict.fromkeys(module["PAIR_METRICS"], 1)
        values.update(name=name, low=-0.08, broken=1, drives={})
        other = dict(values, worst=94.23, over32=3, roots=2, drives={"Drive": [2, 4, 0, 5, -1]})
        other.pop("low")
        other.pop("high")
        fixtures = {"stock-041": {"name": name, "before": values, "after": other},
                    "stock-004": {"name": name, "before": values, "after": values}}
        # Inject the optional file in memory, keeping all real captures untouched.
        snapshots = [fleet, self.after, route, self.map_after, fixtures]
        with patch.object(Path, "is_file", return_value=True), \
             patch.object(Path, "read_bytes", side_effect=[json.dumps(x).encode() for x in snapshots]):
            output = module["build"](raw)
        payload = json.loads(output["fleet.html"].split('id="source">')[1].split("</script>")[0])
        entries = payload["pairs"]["rows"]
        self.assertEqual([r["id"] for r in entries], ["stock-004", "stock-041"])
        self.assertEqual(entries[0]["changed"], [])
        self.assertEqual(entries[1]["changed"], ["roots"])
        self.assertEqual(entries[1]["values"]["low"], [-0.08, None])
        self.assertEqual(entries[1]["values"]["broken"], [1, 1])
        self.assertNotIn("drives", entries[1]["values"])
        records = list(csv.DictReader(io.StringIO(output["fleet-comparison.csv"])))
        worst = next(r for r in records if r["stock_id"] == "stock-041" and r["metric"] == "worst")
        self.assertEqual(worst["after"], "94.23")
        self.assertEqual(worst["unit"], "ms")
        self.assertEqual(next(r["preferred"] for r in records if r["metric"] == "create"), "")

    def test_bad_stock_pair(self):
        values = dict.fromkeys(module["PAIR_METRICS"], 0)
        original = {"name": "Coach", "before": values, "after": dict(values)}
        for key, invalid in (("name", "Other coach"), ("parts", 2.54), ("worst", -1),
                             ("over32", None), ("moving", float("nan")), ("low", 3.25)):
            with self.subTest(key=key), self.assertRaises(ValueError):
                fixture = {**original, "after": dict(values, **{key: invalid})}
                module["stock_pairs"]({"stock-041": fixture})
        with self.assertRaisesRegex(ValueError, "stock-041"):
            module["stock_pairs"]({"stock-041": {"name": "Coach", "before": values}})

    def test_exports(self):
        self.after.pop("version", None)
        # Exercise complete assembly without creating output files.
        samples = [fleet, self.after, route, self.map_after]
        with patch.object(Path, "is_file", return_value=False), \
             patch.object(Path, "read_bytes", side_effect=[json.dumps(r).encode() for r in samples]):
            files = module["build"](raw)
        self.assertEqual(set(files), {"fleet.html", "fleet-comparison.csv", "map-comparison.csv"})
        page = files["fleet.html"]
        self.assertNotIn("__PAYLOAD__", page)
        self.assertFalse(re.search(r"(?:src|href)\s*=\s*[\x22']https?://", page))
        payload = json.loads(page.split('id="source">')[1].split("</script>")[0])
        self.assertEqual(payload["exports"]["fleet-comparison.csv"], files["fleet-comparison.csv"])
        self.assertIsNone(payload["metadata"][1]["version"])
        self.assertIsNone(payload["pairs"])
        for name in ("fleet-comparison.csv", "map-comparison.csv"):
            rows = list(csv.reader(io.StringIO(files[name])))
            self.assertEqual(len({len(r) for r in rows}), 1)
            if name.startswith("map"):
                self.assertEqual(len(rows), 45)
        self.assertTrue(module["safe_text"]("=1+1").startswith("'"))


if __name__ == "__main__":
    unittest.main()
