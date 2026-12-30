import json
from pathlib import Path
import runpy
import unittest


HERE = Path(__file__).resolve().parent
arrivals = runpy.run_path(str(HERE / "mesh" / "arrivals.py"))
coast = runpy.run_path(str(HERE / "mesh" / "coast.py"))
dashboard = runpy.run_path(str(HERE / "mesh-dashboard.py"))


def example():
    result = []
    for run, catalog in enumerate(arrivals["ORDER"]):
        start = run * 90
        setup = dict(streaming=True, fov=70, initial=dict(tri=21300, draw=83),
                     viewport="1296, 764", quality="Enum.QualityLevel.Level21")
        client = dict(setup=setup, started=start, ended=start+60,
                      observations=[], streamed=[], arrivals=[])
        server = dict(catalog=catalog, observations=[], starts=[])
        for i, name in enumerate(arrivals["NAMES"]):
            identifier = f"stock-{i+1:03}"
            server["starts"].append(start+2+i*4.25)
            server["observations"].append(dict(name=name, id=identifier, create=run+1, us=[17500]*200,
                                                physics=1.3, physics95=2.2, heartbeat95=3.3))
            client["observations"].append(dict(name=name, us=[17500]*200, tri=30000+i,
                                                draw=30+i, cpu=3, gpu=2))
            if i < 7:
                client["streamed"].append(dict(id=identifier, name=name, mesh=int(catalog==arrivals["B"])))
                client["arrivals"].append(dict(name=name))
        stock = [dict(name=name, parts=3) for name in arrivals["NAMES"]]
        view = [dict(view=name, fps=58, tri=100+i, draw=4, p95=18, peak=22)
                for i, name in enumerate(("yard", "engines"))]
        result.append(dict(live=True, removed=10, info=setup, client=client, server=server,
                           view=view, parked=dict(stock=stock, physics=1.5)))
    return result


class ArrivalTests(unittest.TestCase):
    def test_thresholds(self):
        f = arrivals["intervals"]([32000, 32001, 50000, 50001, 100000, 100001])
        self.assertEqual([f["over32"], f["over50"], f["over100"]], [5, 3, 1])
        self.assertEqual(f["peak"], 100.001)
        self.assertEqual(f["long_ms"], 332.003)
        self.assertAlmostEqual(f["fps"], 6 / .364003)

    def test_trace_integrity(self):
        data = example()
        rows, steady = arrivals["inspect"](data)
        self.assertEqual((len(rows), len(steady)), (40, 4))
        self.assertEqual(sum(r["appeared"] for r in rows), 28)
        self.assertEqual(len(arrivals["table"](rows).splitlines()), 41)
        self.assertIn("Fixed", dashboard["arrival_groups"](arrivals["groups"](data))[0]["note"])
        self.assertIn("Resident", arrivals["report"](data, rows, steady))

    def test_pair_order(self):
        data = example()
        a, b = arrivals["groups"](data)
        self.assertEqual(a["Original first"]["create"], 1)
        self.assertEqual(b["Original first"]["create"], 2)
        self.assertEqual(a["Converted first"]["create"], 4)
        self.assertEqual(b["Converted first"]["create"], 3)
        self.assertEqual(a["All 20 windows"]["frames"], 4000)
        self.assertEqual(a[arrivals["NAMES"][0]]["spawns"], 2)

    def test_bad_trial(self):
        for bad in ("capture", "overlap", "viewport", "order", "roster", "stream"):
            with self.subTest(bad=bad):
                data = example()
                item = data[-1]
                if bad == "capture":
                    item["view"][1]["tri"] = item["view"][0]["tri"]
                if bad == "overlap":
                    item["server"]["starts"][3] -= 1
                if bad == "viewport":
                    item["client"]["setup"]["viewport"] = "1, 2"
                if bad == "order":
                    data.reverse()
                    data[0], data[1] = data[1], data[0]
                if bad == "roster":
                    item["server"]["observations"].reverse()
                if bad == "stream":
                    item["client"]["streamed"][0]["mesh"] = 1
                with self.assertRaises(ValueError):
                    arrivals["inspect"](data)


class CoastTests(unittest.TestCase):
    def test_all_powered_releases_present(self):
        data = json.loads(coast["RAW"].read_bytes())
        values = {}
        text = coast["summarize"](data, values)
        self.assertEqual(len(values), 10)
        self.assertIn("Settling time", text)
        self.assertTrue(all(a["pairs"] == b["pairs"] >= 2 for a, b in values.values()))

    def test_missing_and_unsettled(self):
        for bad in ("truncated", "still moving", "bad velocity", "duplicate side", "wrong order"):
            with self.subTest(bad=bad):
                data = json.loads(coast["RAW"].read_bytes())
                runs = data["powered"]
                if bad == "truncated":
                    runs.pop()
                if bad == "still moving":
                    runs[-1]["rows"][0]["stopped"] = False
                if bad == "bad velocity":
                    runs[-1]["rows"][0]["motion"][-1]["v"] = 5
                if bad == "duplicate side":
                    runs[1] = runs[0]
                if bad == "wrong order":
                    runs[1]["rows"].reverse()
                with self.assertRaises(ValueError):
                    coast["summarize"](data)


if __name__ == "__main__":
    unittest.main()
