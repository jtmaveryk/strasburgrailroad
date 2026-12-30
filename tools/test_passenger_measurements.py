"""Guard the occupied comparisons against misleading or stale samples."""
import copy
import json
import runpy
import unittest
from pathlib import Path

DIR = Path(__file__).parent
PAX = runpy.run_path(str(DIR / "mesh" / "passengers.py"))
WHEEL = runpy.run_path(str(DIR / "mesh" / "handling.py"))
DASHBOARD = runpy.run_path(str(DIR / "mesh-dashboard.py"))


class PassengerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pairs = json.loads(PAX["RAW"].read_bytes())

    def test_camera_and_ride_summary(self):
        rows = PAX["evaluate"](self.pairs)
        groups = list(DASHBOARD["occupied_groups"](rows))
        self.assertEqual([g["label"] for g in groups], ["Passenger motion", "Passenger view"])
        self.assertTrue(all(len(g["rows"]) == 2 for g in groups))
        self.assertIn("Camera movement", PAX["report"](rows))

    def test_dashboard_separates_repeat_series(self):
        rows = PAX["evaluate"](self.pairs)
        groups = list(DASHBOARD["occupied_groups"](rows, "server", "Repeat. "))
        self.assertEqual([g["label"] for g in groups], ["Passenger motion · server", "Passenger view · server"])
        self.assertTrue(groups[0]["note"].startswith("Repeat. "))

    def test_auto_readings_require_observations(self):
        sample = copy.deepcopy(self.pairs[0])
        for run in sample:
            run["trial"]["rows"][0]["ownership"] = dict(checks=24, engine=22, passenger=23, allCars=21, changed=1)
        self.assertAlmostEqual(PAX["evaluate"]([sample], True)[0]["allCars_pct"], 87.5)
        with self.assertRaises(ValueError):
            PAX["evaluate"]([sample])
        sample[0]["trial"]["rows"][0]["ownership"]["passenger"] += 2
        with self.assertRaisesRegex(ValueError, "ownership"):
            PAX["evaluate"]([sample], True)

    def test_converted_first_braking_direction(self):
        cases = copy.deepcopy(self.pairs)
        cases[0].sort(key=lambda r: r["variant"], reverse=True)
        for sample in cases[0]:
            brake = sample["trial"]["rows"][0]["brake"]
            brake.update(speed=21.5, tailSpeed=21.5, tailStuds=17.1 if sample["variant"] == "B" else 17.5)
        rows = PAX["evaluate"](cases)
        self.assertIn("17.500 → 17.100 | -0.400", PAX["report"](rows))
        cases[0][0]["trial"]["rows"][0]["brake"]["tailSpeed"] = 15
        self.assertFalse(PAX["evaluate"](cases)[0]["matched_stop"])

    def reject(self, change):
        pair = copy.deepcopy(self.pairs[0])
        change(pair[0])
        with self.assertRaises(ValueError):
            PAX["evaluate"]([pair])

    def test_comparison_conditions(self):
        for field, invalid in (("seated", False), ("live", False), ("firstPerson", .5),
                               ("viewWorld", [0, 1, 0]), ("fov", 60), ("viewport", "other")):
            with self.subTest(field=field):
                self.reject(lambda s: s["client"].update({field: invalid}))
        self.reject(lambda s: s["client"]["motion"].update(speed=12))
        self.reject(lambda s: s["trial"]["rows"][0]["passenger"].update(seatZ=-8))
        self.reject(lambda s: s["trial"]["rows"][0].update(linksAtStop=1))
        self.reject(lambda s: s["client"]["range"].update(draw=[100, 100]))

    def test_incomplete_braking_flagged_separately(self):
        copy_of_trials = copy.deepcopy(self.pairs)
        r = copy_of_trials[0][0]["trial"]["rows"][0]
        r.update(stage="brake", passed=False)
        r["brake"]["settled"] = False
        result = PAX["evaluate"](copy_of_trials)
        self.assertFalse(result[0]["settled"])
        r["stage"] = "travel"
        with self.assertRaises(ValueError):
            PAX["evaluate"](copy_of_trials)


class PickupTest(unittest.TestCase):
    def test_pickup_counts(self):
        pairs = json.loads(WHEEL["SOURCE"].read_bytes())["motion"]
        results = WHEEL["combine"](pairs)
        self.assertEqual(len(results["RailroadStock"]), len(results["RideOriginals"]))
        pairs[0]["rows"][0]["pickups"].pop()
        with self.assertRaises(ValueError):
            WHEEL["combine"](pairs)


if __name__ == "__main__":
    unittest.main()
