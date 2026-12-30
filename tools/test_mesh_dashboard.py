"""Run from the project root with python -B tools/test_mesh_dashboard.py."""
import csv
import io
import json
import re
import runpy
import unittest
from pathlib import Path
from unittest.mock import patch

app = runpy.run_path(str(Path(__file__).with_name("mesh-dashboard.py")))
compare, build = app["compare"], app["build"]


def capture(draws=(20, 100, 30)):
    """Synthetic readings for testing only. Nothing is written to performance/."""
    def values(schema):
        return {field: 0 for field, *_ in app[schema]}

    def camera(name, calls):
        return dict(values("CLIENT"), view=name, draw=calls, tri=10 * calls, fps=60, frames=210)

    def reading(n, prev, calls):
        names = [f"Model {i}" for i in range(n)]
        return dict(client=[camera("engines", 25), camera("yard", calls)],
                    created=[dict(values("SPAWN"), name=k) for k in names[prev:]],
                    server=dict(values("SERVER"), stock=[dict(values("STOCK"), name=k, parts=10) for k in names]))

    samples = {str(n): reading(n, prev, draws[0]) for n, prev in [(0, 0), (1, 0), (5, 1), (10, 5)]}
    return dict(samples=samples, repeat1=reading(10, 10, draws[1]), repeat2=reading(10, 10, draws[2]),
                setup=[1, 2, 3, 4, True, "800, 600", "Test"],
                visual=dict(fov=70, brightness=2, clock=12, player=987654321),
                integrity={f"Model {i}": dict(values("INTEGRITY"), driver=[]) for i in range(10)},
                drive=[[t, 0, 1, 0, 0, -5, 5] for t in [1, 0, -1, 0]],
                details=[camera("shed", 16), camera("platform", 18), camera("yard", 21)])


def displays():
    return [dict(dict.fromkeys((field for field, *_ in app["CLIENT"]), 0),
                 view=name, draw=100 + i, tri=1000 + i, frames=150, fps=60, median=16, p95=17, peak=19)
            for i, name in enumerate(app["STATIC_VIEWS"])]


class TestMesh(unittest.TestCase):
    def test_static_pairing_and_exports(self):
        fleet = capture(), capture()
        old, new = displays(), displays()
        new[0].update(draw=75, cpu=3.5)
        new[6].update(tri=1400)
        data = compare(*fleet, old[::-1], new[4:] + new[:4])
        section = next(t for t in data["tabs"] if t["tab"] == "Static displays")
        self.assertEqual([t for t in data["tabs"] if t != section], compare(*fleet)["tabs"])
        cameras = section["groups"][0]
        self.assertEqual([row[0] for row in cameras["rows"]], list(app["STATIC_VIEWS"]))
        self.assertEqual(cameras["rows"][0][1][0], [100, 75, -25, -25])
        self.assertEqual(cameras["rows"][0][1][4], [0, 3.5, 3.5, None])
        self.assertIn("Studio process", cameras["note"])
        html, text = build(data)
        self.assertIn('href="visuals/index.html"', html)
        self.assertEqual((html, text), build(compare(*fleet, old, new)))
        rows = [r for r in csv.DictReader(io.StringIO(text)) if r["Section"] == "Static displays"]
        self.assertEqual(len(rows), 10 * len(app["CLIENT"]))
        self.assertEqual(len({(r["Reading"], r["Metric"]) for r in rows}), len(rows))
        angles = {r["Reading"]: float(r["After minus before"]) for r in rows if r["Metric"] == "Triangles"}
        self.assertEqual((angles["Hoppers"], angles["HoppersBroad"]), (0, 394))
        self.assertTrue(all(r["Preferred"] == "context" for r in rows if r["Unit"] == "MB"))

    def test_optional_static_files_in_memory(self):
        files = {"before.json": capture(), "after.json": capture(), "static-before.json": displays()}

        def read(path, encoding):
            if path.name not in files:
                raise FileNotFoundError(path.name)
            return json.dumps(files[path.name])

        load = app["load_comparison"]
        with patch.object(Path, "read_text", read), patch.object(Path, "exists", lambda p: p.name in files):
            self.assertEqual(load(), compare(capture(), capture()))
            files["static-after.json"] = displays()
            self.assertEqual(load(), compare(capture(), capture(), displays(), displays()))
            files["static-after.json"] = None
            with self.assertRaises(ValueError):
                load()
            del files["static-before.json"]
            with self.assertRaises(FileNotFoundError):
                load()

    def test_invalid_static_readings(self):
        cases = [lambda rows: rows.pop(), lambda rows: rows.append(rows[0]),
                 lambda rows: rows[0].update(view="Other"), lambda rows: rows[0].pop("gpu"),
                 lambda rows: rows[0].pop("view"), lambda rows: rows[0].pop("draw"),
                 lambda rows: rows[0].update(tri=1001, draw=101), lambda rows: rows[0].update(p95=25),
                 lambda rows: rows[0].update(mem=float("inf")), lambda rows: rows[0].update(cpu=-1)]
        for i, mutate in enumerate(cases):
            with self.subTest(case=i):
                after = displays()
                mutate(after)
                with self.assertRaises(ValueError):
                    compare(capture(), capture(), displays(), after)

    def test_static_frame_window(self):
        # One extra frame is normal when the sampler crosses the time limit.
        rows = displays()
        rows[0].update(frames=151)
        compare(capture(), capture(), displays(), rows)
        for invalid in (dict(frames=149), dict(frames=152), dict(frames=210), dict(frames=150.5),
                        dict(fps=0), dict(draw=123.5), dict(median=0), dict(p95=16, peak=16.1)):
            with self.subTest(invalid=invalid):
                rows = displays()
                rows[0].update(invalid)
                with self.assertRaisesRegex(ValueError, "static-after.json / PRR"):
                    compare(capture(), capture(), displays(), rows)

    def test_static_swapped_labels(self):
        # Match complete rows by name and check for a swapped camera label.
        old = displays()
        new = displays()[::-1]
        compare(capture(), capture(), old, new)
        new[0]["view"], new[1]["view"] = new[1]["view"], new[0]["view"]
        with self.assertRaisesRegex(ValueError, "Wagons.*NW"):
            compare(capture(), capture(), old, new)

    def test_identical_static_capture_warning(self):
        fleet = capture(), capture()
        old, new = displays(), displays()
        self.assertIn("all ten static views", compare(*fleet, old, new)["warnings"][0])
        for row in new[1:]:
            row["cpu"] = 1
        self.assertIn("PRR", compare(*fleet, old, new)["warnings"][0])
        new[0]["cpu"] = 1
        self.assertEqual(compare(*fleet, old, new)["warnings"], [])

    def test_pairing_and_medians(self):
        before, after = capture(), capture((60, 15, 9))
        after["repeat1"]["client"].reverse()
        after["details"].reverse()
        after["samples"]["10"]["server"]["stock"].reverse()
        after["integrity"] = [dict(v, name=k) for k, v in after["integrity"].items()]
        tabs = compare(before, after)["tabs"]
        yard = tabs[0]["groups"][0]["rows"]
        self.assertEqual([row[1][0][:2] for row in yard[:3]], [[20, 60], [100, 15], [30, 9]])
        self.assertEqual(yard[3][1][0], [30, 15, -15, -50])
        self.assertEqual(tabs[1]["groups"][0]["rows"][3][1][0], [20, 60, 40, 200])
        self.assertEqual(tabs[1]["groups"][3]["rows"][2][1][0][:2], [50, 50])
        self.assertEqual(tabs[2]["groups"][0]["rows"][0][1][0][:2], [16, 16])

    def test_export_and_zero(self):
        before, after = capture(), capture()
        before["version"] = 6105
        after["visual"]["player"] = 123456789
        after["setup"][6] = '</script><img src="invalid">'
        after["samples"]["0"]["server"]["contacts"] = 5
        html, text = build(compare(before, after))
        raw = re.search(r'<script id="source" type="application/json">(.*?)</script>', html).group(1)
        self.assertEqual(json.loads(raw)["csv"], text)
        for token in ["987654321", "123456789", "<img", "__DATA__", "https://"]:
            self.assertNotIn(token, html)
        self.assertIn("REPORT.md", html)
        self.assertIn('href="visuals/index.html"', html)
        rows = list(csv.DictReader(io.StringIO(text)))
        row = next(r for r in rows if r["Metric"] == "Contacts median" and r["Reading"] == "0 trains")
        self.assertEqual(row["Before version"], "6105")
        self.assertEqual(row["After version"], "")
        self.assertEqual(float(row["After minus before"]), 5)
        self.assertEqual(row["Change (%)"], "")
        self.assertEqual(len({tuple(r.values())[:4] for r in rows}), len(rows))

    def test_invalid_readings(self):
        for problem in ("freeze", "duplicate", "missing run", "non-finite", "missing model"):
            with self.subTest(problem=problem):
                test = capture()
                if problem == "freeze":
                    test["repeat1"]["client"][1].update(draw=25, tri=250)
                elif problem == "duplicate":
                    test["details"][0]["view"] = "yard"
                elif problem == "missing run":
                    del test["repeat2"]
                elif problem == "non-finite":
                    test["repeat2"]["server"]["physics95"] = float("nan")
                else:
                    test["samples"]["5"]["server"]["stock"].pop()
                with self.assertRaises((ValueError, KeyError)):
                    compare(capture(), test)

    def test_context_and_small_deltas(self):
        self.assertEqual(app["change"](0.3, 0.1)[2], -0.2)
        self.assertEqual(app["change"](0, 0), [0, 0, 0.0, None])
        before, after = capture(), capture()
        after["setup"][5] = "1600, 900"
        diff = [k for k, a, b in compare(before, after)["conditions"] if a != b]
        self.assertEqual(diff, ["Viewport"])


if __name__ == "__main__":
    unittest.main()
