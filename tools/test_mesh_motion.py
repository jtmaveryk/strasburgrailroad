"""Reject broken or incomparable Studio samples in the powered ride report."""
import copy
import json
import runpy
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOOLS = HERE / "mesh"
EXPERIMENT = HERE.parent / "benchmarks" / "mesh"
RIDES = runpy.run_path(str(TOOLS / "ride_results.py"))


class TestRideComparison(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.raw = json.loads((EXPERIMENT / "paired-rides.json").read_bytes())

    def trial(self):
        fresh = copy.deepcopy(self.raw)
        return fresh, fresh["originalFirst"][0]["rows"][1]

    def test_all_attempts_accounted_for(self):
        rows = RIDES["validate"](self.raw)
        self.assertEqual(32, len(rows))
        self.assertEqual(32, sum(row["linked"] for row in rows))
        self.assertEqual(2, sum(not row["passed"] for row in rows))
        self.assertEqual({"RideOriginals"}, {row["catalog"] for row in rows if not row["passed"]})

    def test_lost_coupler_is_not_a_braking_exception(self):
        data, v = self.trial()
        v["linksAtStop"] -= 1
        with self.assertRaisesRegex(ValueError, "link loss"):
            RIDES["validate"](data)

    def test_probe_count_must_match_each_car(self):
        data, v = self.trial()
        v["probes"][0] += 1
        with self.assertRaisesRegex(ValueError, "different rider"):
            RIDES["validate"](data)

    def test_velocity_components_must_add_in_quadrature(self):
        data, v = self.trial()
        v["curve"]["rider"] += .1
        with self.assertRaisesRegex(ValueError, "RMS motion"):
            RIDES["validate"](data)

    def test_faster_run_does_not_enter_motion_average(self):
        data, v = self.trial()
        v["curve"]["speed"] = data["originalFirst"][0]["rows"][0]["curve"]["speed"] * 1.04
        rows = RIDES["validate"](data)
        pairs = [r for r in rows if r["id"] == data["originalFirst"][0]["id"] and r["test"] == "consist"]
        self.assertEqual([False, False, True, True], [r["matched"] for r in pairs])
        self.assertEqual(RIDES["pair"](pairs, "rider"), tuple(r["rider"] for r in pairs[2:]))

    def test_incomplete_single_is_rejected(self):
        data, _ = self.trial()
        data["single"][2]["rows"][1]["cleaned"] = False
        with self.assertRaisesRegex(ValueError, "failed"):
            RIDES["validate"](data)

    def test_reversed_order_is_required(self):
        data, _ = self.trial()
        data["convertedFirst"][0]["rows"].reverse()
        with self.assertRaisesRegex(ValueError, "wrong order"):
            RIDES["validate"](data)


if __name__ == "__main__":
    unittest.main()
