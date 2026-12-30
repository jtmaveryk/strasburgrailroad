"""Regression tests for tracked and deliberately unlisted train inventory."""
import copy
import json
from pathlib import Path
import runpy
import unittest


HERE = Path(__file__).resolve().parent
VERIFY = runpy.run_path(str(HERE / "verify-captures.py"))
Audit = VERIFY["Audit"]
IDS = VERIFY["IDS"]
EXTRA = sorted({f"stock-{n:03}" for n in range(1, 102)} - IDS)


class RailCatalogTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = HERE.parent / "performance" / "raw" / "fleet-clean-initial.json"
        cls.capture = json.loads(path.read_text(encoding="utf-8"))

    def setUp(self):
        self.sample = copy.deepcopy(self.capture)
        self.inv = self.sample["catalog"]
        self.inv["unlistedIds"] = list(EXTRA)

    def failures(self):
        audit = Audit()
        audit.fleet(self.sample, "fleet-after")
        return audit.errors

    def test_known_unlisted_models(self):
        self.assertEqual(len(EXTRA), 18)
        self.assertEqual(self.failures(), [])

    def test_misassigned_template(self):
        self.inv["unlistedIds"][0] = sorted(IDS)[0]
        self.assertTrue(self.failures())

    def test_duplicate_unlisted_id(self):
        self.inv["unlistedIds"][0] = self.inv["unlistedIds"][1]
        self.assertTrue(self.failures())

    def test_unbuilt_extra(self):
        self.inv["unaddressed"].append("Missing from board")
        self.assertTrue(self.failures())

    def test_missing_model_link(self):
        self.inv["missing"].append("Board.Model")
        self.assertTrue(self.failures())

    def test_unknown_duplicate(self):
        self.inv["duplicate"].append("Coach")
        self.assertTrue(self.failures())

    def test_unexpected_menu_count(self):
        self.inv["refs"] = 85
        self.assertTrue(self.failures())


if __name__ == "__main__":
    unittest.main()
