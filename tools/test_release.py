"""Check recorded behavior independently of the historical source comparisons."""
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return json.loads((ROOT / "performance" / "raw" / (name + ".json")).read_bytes())


class ReleaseChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.saved = read("release-final")
        cls.fleet = read("fleet-after")
        cls.parking = read("parking-final")

    def test_saved_version(self):
        self.assertTrue(self.saved["unpublished"])
        self.assertEqual(self.saved["version"], self.fleet["version"])
        self.assertGreater(self.saved["version"], read("fleet-before")["version"])
        self.assertEqual(self.saved["details"]["place"], self.fleet["place"])

    def test_recorded_engineer_behavior(self):
        access = json.loads((ROOT / "benchmarks/engineer/access.json").read_bytes())
        startup = json.loads((ROOT / "benchmarks/engineer/startup.json").read_bytes())
        hud = json.loads((ROOT / "benchmarks/engineer/hud.json").read_bytes())
        polish = json.loads((ROOT / "benchmarks/engineer/ui-review.json").read_bytes())
        fit = json.loads((ROOT / "benchmarks/engineer/keycaps.json").read_bytes())
        for rows in (fit["pilot"], fit["standard"]):
            self.assertTrue(rows)
            for key, label, left, top, bottom, width, height, glyph, caption in rows:
                self.assertLessEqual(max(left, top, bottom) - min(left, top, bottom), 0.1, label)
                self.assertEqual(width, height, label)
                self.assertTrue(glyph and caption, key)
        self.assertLessEqual(len(polish["afterRelease"]["lines"]), 1)
        self.assertNotIn("Point at a locomotive", polish["afterRelease"]["lines"])
        self.assertFalse(polish["connected"]["visible"])
        self.assertFalse(polish["classic"]["old"])
        self.assertTrue(polish["classic"]["h"] and polish["classic"]["hud"])
        self.assertEqual(hud["server"], hud["client"])
        self.assertTrue(hud["server"]["Emergency"])
        self.assertEqual((hud["server"]["Regulator"], hud["server"]["Brake"]), (0, 4))
        self.assertFalse(hud["release"]["Emergency"])
        self.assertEqual(hud["keyServer"], hud["keyClient"])
        self.assertTrue(hud["keyServer"]["WhistleActive"] and hud["keyServer"]["BellActive"])
        self.assertEqual(hud["keyServer"]["Regulator"], 5)
        self.assertTrue(hud["remote"]["pilotOn"]["fire"])
        self.assertEqual(hud["remote"]["pilotOff"]["OperatorCount"], 0)
        self.assertFalse(hud["remote"]["standardOff"]["control"])
        for layout in hud["viewport"].values():
            self.assertFalse(layout["clipped"])
        self.assertLess(hud["viewport"]["minimal"]["coverage"], 5)
        for voice in ["No90Pump", "CylinderCockRush", "FirstBellStroke", "BrakePipeExhaust",
                      "SafetyValveHiss", *[f"No90{k}{i}" for k in ("Power", "Slow") for i in range(1, 5)]]:
            self.assertGreater(hud["audioTrial"]["voices"][voice][2], 0)
        self.assertEqual(len(hud["mix"]["sounds"]), 28)
        self.assertTrue(all(v[3] for v in hud["mix"]["sounds"].values()))
        self.assertEqual(len(hud["simulated"]), 2)
        for trial in hud["simulated"].values():
            self.assertEqual(trial["operators"], 3)
            self.assertTrue(trial["finalReset"] and trial["whistleHeld"])
        self.assertEqual(startup["sources"]["files"]["EngineerCab.client.luau"]["count"], 1)
        self.assertFalse(startup["cold"]["ready"] or startup["cold"]["smoke"])
        self.assertTrue(startup["ready"]["ready"] and startup["charging"]["pump"])
        self.assertFalse(startup["cutout"]["pump"])
        valves = json.loads((ROOT / "benchmarks/engineer/valves.json").read_bytes())
        idle = valves["play"]["idle"]
        self.assertTrue(any(r[1] == 1 and r[3] and not r[4] and r[5] and r[6] and r[8] > 0 for r in idle))
        self.assertEqual(idle[-1][3:6], [False, False, False])
        self.assertTrue(any(r[1] == 2 for r in valves["simulation"]["hotCruise"]))
        self.assertFalse(any(r[1] for r in valves["simulation"]["highSpeed"]))
        cases = access["play"]
        for key in ("rankMissing", "rank249", "rank250", "rank255"):
            menu = cases[key]
            self.assertTrue(menu["standard"] and menu["enabled"])
            self.assertFalse(menu["public"])
            self.assertEqual(menu["pilot"], key in ("rank250", "rank255"))
        self.assertFalse(cases["denied249"]["preview"] or cases["denied249"]["spawned"])
        self.assertEqual(cases["standard249"]["preview"], "stock-083")
        self.assertFalse(cases["rankRevoked"]["menu"])
        self.assertEqual(cases["preview250"]["preview"], "stock-102")
        self.assertTrue(cases["spawn250"]["spawned"])

    def test_engineer_operations(self):
        run = json.loads((ROOT / "benchmarks/engineer/startup.json").read_bytes())
        self.assertTrue(20 < run["warmResult"]["time"] < 30)
        self.assertGreater(run["warmResult"]["wraps"], 0)
        self.assertTrue(run["manualFinal"]["auto"] is False and run["autoReturned"]["auto"])
        self.assertGreater(run["manualEnd"]["glass"], run["manualFinal"]["glass"])
        self.assertEqual(run["finalIn"]["type"], "Scriptable")
        self.assertTrue(run["finalDrag"]["icon"] and run["finalClick"]["heat"] > 0)
        self.assertNotEqual(run["finalIn"]["dir"], run["finalDrag"]["dir"])
        self.assertTrue(run["finalOut"]["seated"] and run["finalOut"]["type"] == "Custom")
        self.assertGreaterEqual(max(row[2] for row in run["finalRun"]["rows"]), 49.5)
        self.assertTrue(any(row[4] for row in run["finalRun"]["rows"]))
        self.assertLess(max(row[4] for row in run["oneCoach"]), 50)
        self.assertTrue(any(row[5] for row in run["emergencyFinal"]["rows"]))
        self.assertFalse(any(row[5] for row in run["serviceFirst"]["rows"]))
        self.assertTrue(run["normalTaken"]["selected"] and not run["normalTaken"]["seat"])
        self.assertFalse(run["remoteOff"]["selected"])
        self.assertTrue(run["legacyGo"]["control"] and not run["legacyGo"]["highlight"])
        self.assertFalse(run["legacyRelease"]["control"] or run["legacyRelease"]["speed"])
        self.assertTrue(run["legacyTakeover"]["seat"] and not run["legacyTakeover"]["control"])
        self.assertEqual(sum(len(x) for x in run["crossingPlay"]), 8)
        for site in run["crossingPlay"]:
            for bell in site:
                self.assertTrue(bell[0] and bell[1] and bell[6] > 0)
                self.assertEqual(bell[3:6], [40, 360, "InverseTapered"])
        regions = json.loads((ROOT / "audio/90/regions.json").read_bytes())
        self.assertEqual(len(regions), 11)
        for name, (start, end) in regions.items():
            voice = {"Pump": "No90Pump", "Start": "CylinderCockRush",
                     "Bell": "FirstBellStroke"}.get(name, "No90" + name)
            low, high, peak, samples = run["finalRun"]["voices"][voice]
            self.assertGreater(peak, 0)
            self.assertGreater(samples, 0)
            self.assertGreaterEqual(low, start - .01)
            self.assertLessEqual(high, end + .01)

    def test_model_ready(self):
        edit = self.saved["audit"]
        self.assertTrue(edit["loader"] and edit["streaming"])
        self.assertEqual((edit["min"], edit["target"]), (256, 1024))
        self.assertEqual((edit["models"], edit["selected"], edit["refs"]), (101, 83, 86))
        self.assertEqual(edit["tools"], {"Presidents_Car_Ticket": True, "First_Class_Ticket": True})
        self.assertFalse(edit["other"] or edit["work"])
        details = self.saved["details"]
        self.assertTrue(details["autoPark"] and details["parkingEnabled"] and details["workRemoved"])
        self.assertFalse(details["missing"] or details["invalid"])
        self.assertEqual((details["fleet"], details["ambient"], details["muteTotal"]), (205, 12, 217))

    def test_truck_checks(self):
        checks = self.parking["final"]["checks"]
        self.assertEqual(len(checks), 9)
        self.assertTrue(all(checks.values()))
        alternating = self.parking["alternating"]
        self.assertEqual([v["parked"] for v in alternating], [False, True, False, True, False])
        self.assertEqual([v["moving"][0] for v in alternating], [376, 28, 376, 28, 376])

    def test_parking_with_ten_spawns(self):
        passes = self.parking["loaded"]["passes"]
        self.assertEqual([p["toggle"]["automatic"] for p in passes], [True, False, True, False, True])
        for p in passes:
            self.assertEqual(p["n"], 10)
            self.assertTrue(p["toggle"]["reached"])
            self.assertEqual(p["toggle"]["after"], 16 if p["toggle"]["automatic"] else 0)
            if p["view"]:
                engines, yard = p["view"]
                self.assertNotEqual(engines["tri"], yard["tri"])

    def test_drive(self):
        drive = self.fleet["drive"]
        self.assertEqual([v[0] for v in drive], [1, 0, -1, 0])
        for row in drive:
            self.assertEqual(row[5:], [-5 * row[0]] * 5)
            if row[0]:
                self.assertGreater(row[4], 5)
            else:
                self.assertLess(row[4], 0.5)


if __name__ == "__main__":
    unittest.main()
