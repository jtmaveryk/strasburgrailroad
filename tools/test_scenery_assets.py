"""Cross-check the museum and field records without running Studio installers."""
import base64
import json
import struct
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
STOCK = ASSETS / "rolling-stock"
FIELDS = ASSETS / "scenery/fields"
FARM = ASSETS / "scenery/cherry-crest/experience"


def read(path):
    return json.loads(path.read_bytes())


def hydrated(path):
    with path.open("rb") as stream:
        return not stream.read(48).startswith(b"version https://git-lfs.github.com/spec/")


class SceneryAssets(unittest.TestCase):
    def test_source_references(self):
        for path in ASSETS.rglob("*.json"):
            def check(value):
                if isinstance(value, dict):
                    for item in value.values():
                        check(item)
                elif isinstance(value, list):
                    for item in value:
                        check(item)
                elif isinstance(value, str) and value.endswith((".blend", ".glb", ".luau", ".png")):
                    target = (path.parent / value).resolve()
                    self.assertTrue(target.is_relative_to(ROOT) and target.is_file(), (path, value))

            check(read(path))

    def test_museum_meshes_and_couplers(self):
        capture = read(STOCK / "studio-6782.json")
        exhibits = {item["path"]: item for item in capture["exhibits"]}
        self.assertEqual(len(exhibits), len(capture["exhibits"]))
        for path in STOCK.glob("*/*-assets.json"):
            record = read(path)
            if "meshIds" in record:
                ids = [mesh for group in record["meshIds"].values() for mesh in group]
            else:
                ids = [mesh["meshId"] for mesh in record["meshes"].values()]
            item = exhibits["Workspace." + path.parent.name]
            for key, count in Counter(ids).items():
                self.assertEqual(item["meshes"]["rbxassetid://" + key], count, path)
        for name, item in exhibits.items():
            if name.startswith("Workspace."):
                self.assertEqual(item["loose"], 0, name)
                count = 10 if name == "Workspace.WreckTrain" else 2
                self.assertEqual(len(item["couplers"]), count, name)
                self.assertEqual(item["meshes"]["rbxassetid://4758068060"], count)
                for _, transform in item["couplers"]:
                    self.assertAlmostEqual(transform[1], 2.712, places=3)

    def test_farm_placement_revisions(self):
        saved = read(FARM / "PlacedFinal.json")
        catalog = read(FARM / "CurrentAssets.json")
        capture = read(FARM / "studio-6782.json")["placements"]
        self.assertEqual(len(saved), 62)
        self.assertEqual(len(capture), 56)
        self.assertEqual(catalog["CoopAndLeanTo"]["id"], (FARM / "bay-revision/Coop.id").read_text().strip())
        remaining = list(saved)
        for part in capture:
            key = part["key"]
            self.assertEqual(part["mesh"], "rbxassetid://" + catalog[key]["id"])
            xyz = part["transform"][:3]
            matches = [r for r in remaining if r[0] == key and
                       max(abs(a - b) for a, b in zip(r[5:8], xyz)) < 0.01]
            self.assertEqual(len(matches), 1, part["path"])
            remaining.remove(matches[0])
        self.assertEqual([row[0] for row in remaining], ["FlowerBed"] * 6)

    def test_south_corn_repair(self):
        parts = read(FIELDS / "studio-6782.json")["parts"]
        studies = FIELDS / "studies"
        for number, name in [(1, "SouthCornOne"), (5, "MotelCorn")]:
            specs = read(studies / (name + "Spec.json"))
            for role in ("Canopy", "Stalks"):
                key = name + role
                path = f"Workspace.Rail Mud Crops.South Corn{number}.{role}"
                mesh = (studies / (key + ".id")).read_text().strip()
                self.assertEqual([p["mesh"] for p in parts if p["path"] == path], ["rbxassetid://" + mesh])
                pack = studies / (key + ".pack")
                if hydrated(pack):
                    data = base64.b64decode(pack.read_bytes(), validate=True)
                    self.assertEqual(len(data), specs[key]["n"] * 12 + specs[key]["t"] * 30)

    def test_export_geometry(self):
        for path in ASSETS.rglob("*.glb"):
            if not hydrated(path):
                continue
            with path.open("rb") as stream:
                magic, version, size, length, kind = struct.unpack("<4sIII4s", stream.read(20))
                self.assertEqual((magic, version, size, kind), (b"glTF", 2, path.stat().st_size, b"JSON"), path)
                model = json.loads(stream.read(length))
            triangles = 0
            for mesh in model["meshes"]:
                for primitive in mesh["primitives"]:
                    self.assertEqual(primitive.get("mode", 4), 4, path)
                    self.assertIn("POSITION", primitive["attributes"])
                    count = model["accessors"][primitive["indices"]]["count"]
                    self.assertEqual(count % 3, 0, path)
                    triangles += count // 3
            self.assertGreater(triangles, 0, path)
            manifest = path.parents[1] / (path.stem + "-assets.json")
            if manifest.exists():
                record = read(manifest)
                expected = record.get("trianglesGLB") or sum(m["triangles"] for m in record["meshes"].values())
                self.assertEqual(triangles, expected, path)
