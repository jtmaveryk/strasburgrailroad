"""Offline checks for the train renderer and the additional dashboard comparisons."""
from pathlib import Path
import json
import runpy
import unittest


TOOLS = Path(__file__).parent
page = runpy.run_path(str(TOOLS / "mesh-dashboard.py"))
renderer = runpy.run_path(str(TOOLS / "mesh" / "render_pairs.py"))


class CabMeasurements(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        mod = runpy.run_path(str(TOOLS / "mesh" / "keyboard.py"))
        cls.verify = staticmethod(mod["verify_actions"])
        cls.file = mod["RAW"] / "keyboard.json"

    def setUp(self):
        self.runs = json.loads(self.file.read_bytes())["runs"]
        self.catalog = {code: (trial["seat"]["name"], trial["ready"]["H"], trial["ready"].get("B"))
                        for code, trial in self.runs.items()}

    def test_observed_driver_keys(self):
        self.verify(self.runs, self.catalog)

    def test_release_during_mouse_hold_is_detected(self):
        self.runs["stock-083"]["mixed"][4]["fx"] = 0
        with self.assertRaisesRegex(ValueError, "stock-083 H"):
            self.verify(self.runs, self.catalog)

    def test_keyboard_leak_into_typing_is_detected(self):
        self.runs["stock-053"]["typing"]["Typed"]["events"]["B"] += 1
        with self.assertRaisesRegex(ValueError, "typing"):
            self.verify(self.runs, self.catalog)

    def test_bell_left_running_is_detected(self):
        self.runs["stock-001"]["left"]["clanger"] = True
        with self.assertRaisesRegex(ValueError, "mechanism"):
            self.verify(self.runs, self.catalog)

    def test_missing_bell_has_no_remote_commands(self):
        self.runs["stock-057"]["off"]["events"]["B"] = 2
        with self.assertRaisesRegex(ValueError, "input count"):
            self.verify(self.runs, self.catalog)


class RepeatSpawnMeasurements(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = runpy.run_path(str(TOOLS / "mesh" / "spawn_repeats.py"))
        cls.names = cls.mod["BASE"]["roster"]()

    def setUp(self):
        source = self.mod["source"]
        self.initial = self.mod["load"](source)
        self.other = self.mod["load"](source.with_name("spawn-repeats.json"))

    def test_total_includes_original_dropped_parts(self):
        rows, _ = self.mod["evaluate"](self.initial, self.other, self.names)
        self.assertEqual(sum(len(v) for v in rows.values()), 214)
        old = [v["original"] for v in rows["stock-091"]]
        self.assertEqual([r["removed"] for r in old], [2, 5])
        self.assertEqual(len({r["parts"] + r["removed"] for r in old}), 1)

    def test_unexplained_original_loss(self):
        raw = next(r for b in self.other["reversed"] for r in b["rows"] if r["id"] == "stock-091")
        raw["original"]["parts"] -= 1
        raw["delta"]["parts"] += 1
        with self.assertRaisesRegex(ValueError, "original geometry"):
            self.mod["evaluate"](self.initial, self.other, self.names)

    def test_missing_key_cannot_count_as_equipped(self):
        kb = runpy.run_path(str(TOOLS / "mesh" / "keyboard.py"))
        evidence = json.loads((kb["RAW"] / "keyboard.json").read_bytes())
        trials = self.other["reversed"]
        self.assertEqual(len(kb["coverage"](evidence, trials)), 69)
        next(r for b in trials for r in b["rows"] if r["id"] == "stock-083").pop("keyB")
        with self.assertRaisesRegex(ValueError, "wrong installed action"):
            kb["coverage"](evidence, trials)


class TimelineMeasurements(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.history = runpy.run_path(str(TOOLS / "mesh" / "history.py"))
        cls.parts = runpy.run_path(str(TOOLS / "mesh" / "geometry.py"))

    def test_checks_same_train_order_at_first_load(self):
        first = json.loads((self.history["OUT"] / "before.json").read_bytes())
        order = [v["name"] for v in first["samples"]["10"]["server"]["stock"]]
        result = self.history["capture"](first, order)
        self.assertEqual(result["setup"]["client"]["replicated"], 64)
        first["samples"]["5"]["server"]["stock"].reverse()
        with self.assertRaisesRegex(ValueError, "spawns"):
            self.history["capture"](first, order)

    def test_union_categories_must_reconcile_per_model(self):
        load = self.parts["load"]
        remaining = load("remaining-unions.json")
        remaining["models"][0]["structure"] += 1
        with self.assertRaisesRegex(ValueError, "unclassified unions"):
            self.parts["report"](load("conversion.json"), load("static-inventory.json"), remaining)

    def test_physical_pair_rows_use_matching_pairs_only(self):
        labels = {"stock-032": ("Mixed", 4), "stock-033": ("Mixed Paradise", 5)}
        def row(x):
            return dict(speed=21.5, motion=x, p95=2, vertical=.3, lateral=.5,
                        median_physics_ms=1, maximum_gap=1)
        data = {"stock-032": dict(matches=[(row(2), row(1)), (row(4), row(1))], stops=[], count=2),
                "stock-033": dict(matches=[], stops=[], count=2)}
        groups = list(page["contact_groups"](data, labels))
        self.assertEqual(len(groups), 1)
        self.assertEqual(len(groups[0]["rows"]), 1)
        self.assertEqual(groups[0]["rows"][0][1][0][:2], [3, 1])


class LegacyFittings(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tool = runpy.run_path(str(TOOLS / "mesh" / "mesh_repairs.py"))
        cls.legacy = json.loads((cls.tool["OUT"] / "legacy-meshes.json").read_bytes())

    def setUp(self):
        self.archive = json.loads((self.tool["OUT"] / "mesh-repairs.json").read_bytes())

    def test_all_nine_original_references_present(self):
        records = self.tool["report"](self.legacy, self.archive)
        self.assertEqual(len(records["mesh-repairs.csv"].splitlines()), 10)

    def test_original_asset_swap_caught(self):
        self.archive["parts"][0]["original"] = "rbxassetid://0"
        with self.assertRaisesRegex(ValueError, "ID or name"):
            self.tool["report"](self.legacy, self.archive)

    def test_different_position_for_same_name(self):
        parts = self.archive["parts"]
        parts[1]["world"] = parts[0]["world"]
        with self.assertRaisesRegex(ValueError, "Ambiguous"):
            self.tool["report"](self.legacy, self.archive)


class MovingKeysTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.moving = runpy.run_path(str(TOOLS / "mesh" / "moving_keys.py"))

    def setUp(self):
        self.data = json.loads(self.moving["RAW"].read_bytes())

    def test_moving_power_must_not_change(self):
        self.data["stock-041"]["forward"]["both"]["events"]["Power"] += 1
        with self.assertRaisesRegex(ValueError, "power packet"):
            self.moving["validate"](self.data)

    def test_horn_release_and_bell(self):
        self.data["stock-053"]["reverse"]["bell"]["horns"] = 1
        with self.assertRaisesRegex(ValueError, "H state"):
            self.moving["validate"](self.data)

    def test_motor_drift(self):
        self.data["stock-083"]["reverse"]["off"]["motors"][0] += 1
        with self.assertRaisesRegex(ValueError, "motor setting"):
            self.moving["validate"](self.data)


class ExtraComparisons(unittest.TestCase):
    def test_content_callback_formats(self):
        ids = ["137500000000000"]
        for form in ("137500000000000", "rbxassetid://137500000000000",
                     "https://assetdelivery.roblox.com/v1/asset/?id=137500000000000&version=2"):
            self.assertTrue(renderer["matches_mesh"](form, ids))
        self.assertFalse(renderer["matches_mesh"]("rbxassetid://1375000000000000", ids))
        self.assertFalse(renderer["matches_mesh"]("rbxasset://fonts/arialbd.ttf", ids))

    def test_only_complete_pairs_enter_traction_charts(self):
        def engine(speed):
            return dict(phase="complete", name="Engine", forward={"speed": -speed}, reverse={"speed": speed},
                        brake={"exit": .1}, idle={"exit": .2}, maximumVertical=.2, maximumLateral=.3,
                        motors=3, contacts=10)
        data = page["traction_group"]({"stock-001": (engine(5), engine(4)),
                                       "stock-002": (dict(phase="aborted"), engine(7))})
        self.assertEqual(len(data["rows"]), 1)
        self.assertEqual(data["rows"][0][1][0], [5, 4, -1.0, -20.0])
        self.assertIn("1 of 2", data["note"])

    def test_coast_is_context(self):
        a = dict(speed=10, distance=20, pairs=2)
        b = dict(a, distance=25)
        data = page["coast_group"]({"Test car": (a, b)})
        self.assertEqual(data["metrics"][0][3], "context")
        self.assertEqual(data["rows"][0][1][0], [20, 25, 5.0, 25.0])

    def test_repeats_disjoint_from_first_pass(self):
        def trial(ms):
            return dict(name="Test", spawnMs=ms, original={"spawnMs": 100})
        rows = {"stock-001": [trial(9), trial(15)],
                "stock-002": [trial(n) for n in (90, 80, 60, 50, 30, 20)]}
        output = dict(groups=[dict(metrics=[("spawnMs", "Spawn", "ms", "lower")])])
        page["add_spawn_groups"](output, rows)
        _, reversed_order, targeted = output["groups"]
        self.assertEqual([row[1][0][1] for row in reversed_order["rows"]], [15, 80])
        self.assertEqual([row[1][0][1] for row in targeted["rows"]], [55.0])


if __name__ == "__main__":
    unittest.main()
