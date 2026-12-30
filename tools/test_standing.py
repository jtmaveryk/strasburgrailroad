"""Regression checks for the standing performance comparison."""
from pathlib import Path
import json
import runpy
import unittest

MODULE = runpy.run_path(str(Path(__file__).parent / "mesh" / "standing.py"))


class StandingTests(unittest.TestCase):
    def setUp(self):
        self.data=json.loads((MODULE["RAW"]/"standing.json").read_bytes())

    def test_pairing(self):
        arrivals, settled = MODULE["validate"](self.data)
        self.assertEqual((len(arrivals),len(settled)), (80,24))
        for side in MODULE["summary"](self.data):
            self.assertEqual(side["spawns"],40)
            self.assertAlmostEqual(side["seconds"],140,delta=1.25)

    def test_paired_yard_average(self):
        _, settled = MODULE["validate"](self.data)
        before, after = MODULE["views"](settled, None, "yard")
        self.assertEqual((round(before["fps"],2), round(after["fps"],2)), (50.67,53.36))
        self.assertEqual((before["draw"],after["draw"]), (4843.5,4509.75))
        for site in ("shed","station"):
            a,b = MODULE["views"](settled, site, "yard")
            self.assertGreater(b["fps"], a["fps"])

    def test_player_drift(self):
        self.data["shed"][0]["ServerIdle"]["root"]["position"]="634, 27, 26"
        with self.assertRaises(ValueError):
            MODULE["validate"](self.data)

    def test_anchoring(self):
        self.data["station"][0]["ClientIdle"]["root"]["anchored"]=True
        with self.assertRaises(ValueError):
            MODULE["validate"](self.data)

    def test_order_matters(self):
        batch=self.data["station"]
        batch[0],batch[1] = batch[1],batch[0]
        with self.assertRaises(ValueError):
            MODULE["validate"](self.data)

    def test_duplicated_scene(self):
        cameras=self.data["shed"][0]["view"]
        cameras[2]["tri"]=cameras[0]["tri"]
        with self.assertRaises(ValueError):
            MODULE["validate"](self.data)

    def test_unexpected_replication(self):
        self.data["shed"][0]["ClientIdle"]["stock"]["stock-018"]["count"]=12
        with self.assertRaises(ValueError):
            MODULE["validate"](self.data)


if __name__=="__main__":
    unittest.main()
