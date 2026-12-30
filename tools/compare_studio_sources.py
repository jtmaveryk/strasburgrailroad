"""Strict comparisons against historical Studio sources. Run on a matching revision."""
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def fingerprint(script):
    # Matches the byte-wise integer accumulator used by benchmarks/VerifyRuntime.luau.
    value = 5381
    for byte in script.read_bytes().replace(b"\r", b"").rstrip():
        value = (33 * value + byte) % (2 ** 32)
    return value


class StudioSourceComparisons(unittest.TestCase):
    def test_runtime_matches_studio(self):
        access = json.loads((ROOT / "benchmarks/engineer/access.json").read_bytes())
        files = list((ROOT / "src").rglob("*.luau"))
        startup = json.loads((ROOT / "benchmarks/engineer/startup.json").read_bytes())
        hud = json.loads((ROOT / "benchmarks/engineer/hud.json").read_bytes())
        polish = json.loads((ROOT / "benchmarks/engineer/ui-review.json").read_bytes())
        fit = json.loads((ROOT / "benchmarks/engineer/keycaps.json").read_bytes())
        self.check_inventory(files, fit["sources"], 69, 83)
        archive = ROOT / "benchmarks/engineer/sources-6184"
        files = [archive / f.name if (archive / f.name).is_file() else f for f in files]
        self.check_inventory(files, polish["sources"], 69, 83)
        files = self.pre_review(files)
        self.check_inventory(files, hud["sources"], 69, 83)
        files = self.pre_hud(files)
        self.check_inventory(files, startup["sources"], 69, 83)
        files = self.pre_startup(files)
        self.check_inventory(self.pre_valve_sources(files), access["sources"], 70, 83)
        valves = json.loads((ROOT / "benchmarks/engineer/valves.json").read_bytes())
        self.check_inventory(files, valves["sources"], 70, 83)

    def test_pilot_sources(self):
        files = list((ROOT / "src").rglob("*.luau"))
        pilot = json.loads((ROOT / "benchmarks" / "engineer" / "results.json").read_bytes())
        self.assertEqual(pilot["save"]["version"], 6169)
        files = self.pre_startup(self.pre_hud(self.pre_review(files)))
        self.assertEqual(len(files), 35)
        self.check_historical_inventory(files, pilot["sources"], 70, 83)

    def test_mesh_release_sources(self):
        previous = {f.name: f for f in (ROOT / "benchmarks/mesh/sources-6158").glob("*.luau")}
        self.assertEqual(set(previous), {"RailroadEffects.client.luau", "Cab.client.luau", "StockControls.luau"})
        files = [previous.get(f.name, f) for f in (ROOT / "src").rglob("*.luau")
                 if f.name not in {"StockEngineer.luau", "EngineerEffects.client.luau", "EngineerCab.client.luau",
                                   "TrainRemote.server.luau", "RemoteCab.client.luau"}]
        files = [ROOT / "benchmarks/engineer/sources-6171" / f.name if f.name == "StockRetirement.luau"
                 else f for f in files]
        inventory = json.loads((ROOT / "performance" / "mesh" / "runtime-current.json").read_bytes())
        self.assertEqual(len(files), 33)
        self.check_historical_inventory(files, inventory, 69, 82)

    def pre_review(self, files):
        archive = ROOT / "benchmarks/engineer/sources-6182"
        return [archive / f.name if (archive / f.name).is_file() else f for f in files]

    def pre_hud(self, files):
        archive = ROOT / "benchmarks/engineer/sources-6178"
        return [archive / f.name if (archive / f.name).is_file() else f for f in files]

    def pre_startup(self, files):
        archive = ROOT / "benchmarks/engineer/sources-6171"
        return [archive / f.name if f.name in {"StockEngineer.luau", "EngineerEffects.client.luau",
                                                "StockControls.luau", "StockRetirement.luau"}
                else f for f in files if f.name not in {"EngineerCab.client.luau", "TrainRemote.server.luau",
                                                        "RemoteCab.client.luau"}]

    def pre_valve_sources(self, files):
        archive = ROOT / "benchmarks/engineer/sources-6170"
        return [archive / f.name if f.name in {"StockEngineer.luau", "EngineerEffects.client.luau"}
                else f for f in files]

    def check_historical_inventory(self, files, inventory, cabs, whistles):
        files = [ROOT / "benchmarks/engineer/sources-6182" / f.name if f.name == "SpawnerMenu.client.luau" else f for f in files]
        files = self.pre_valve_sources(files)
        prior = ROOT / "benchmarks/engineer/sources-6169/RailroadSpawners.server.luau"
        self.check_inventory([prior if f.name == prior.name else f for f in files], inventory, cabs, whistles)

    def check_inventory(self, files, inventory, cabs, whistles):
        self.assertEqual(inventory["files"]["StockKeys.client.luau"]["count"], 1)
        self.assertEqual(inventory["files"]["RemainSeated.client.luau"]["count"], 24)
        self.assertEqual(inventory["files"]["Cab.client.luau"]["count"], cabs)
        self.assertEqual(inventory["files"]["Whistle.client.luau"]["count"], whistles)
        self.assertEqual(inventory["files"]["SpawnerMenu.client.luau"]["count"], 4)
        self.assertFalse(inventory["missing"])
        self.assertEqual(sorted(f.name for f in files), sorted(inventory["files"]))
        for path in files:
            with self.subTest(source=path.name):
                group = inventory["files"][path.name]
                self.assertGreater(group["count"], 0)
                self.assertEqual(fingerprint(path), group["hash"])

if __name__ == "__main__":
    unittest.main()
