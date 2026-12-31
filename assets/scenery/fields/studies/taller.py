import bpy, json, os
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
sc = bpy.context.scene
assert Path(bpy.data.filepath).name == "West Crossing - Refined.blend"
assert len([im for im in bpy.data.images if im.packed_file]) == 12
scale = 1.20
counts = {}
for name in ("Wheat", "Corn"):
    pts, faces, _ = json.load(open(name + ".json"))
    ground = [(-x / 100, y / 100, z / 100) for x, y, z in pts]
    surface = BVHTree.FromPolygons(ground, [[i - 1 for i in f] for f in faces], all_triangles=True)
    plan = BVHTree.FromPolygons(
        [(x, y, 0) for x, y, z in ground], [[i - 1 for i in f] for f in faces], all_triangles=True
    )

    def level(x, y):
        point = surface.ray_cast((x, y, 110), (0, 0, -1))[0]
        if point is not None:
            return point.z
        near, _, idx, _ = plan.find_nearest((x, y, 0))
        a, b, c = [Vector(ground[k - 1]) for k in faces[idx]]
        n = (b - a).cross(c - a)
        return a.z - ((near.x - a.x) * n.x + (near.y - a.y) * n.y) / n.z

    for part in ("Canopy", "Leaves"):
        obj = bpy.data.objects["E  /  " + name + "  /  " + part]
        mesh = obj.data
        original = [v.co.copy() for v in mesh.vertices]
        levels = [level(v.x, v.y) for v in original]
        for vertex, base, z0 in zip(mesh.vertices, original, levels):
            if base.z > z0:
                vertex.co.z = z0 + scale * (base.z - z0)
        mesh.update()
        mesh.calc_loop_triangles()
        assert not mesh.validate()
        assert len(mesh.loop_triangles) == obj["Triangle count"]
        counts[obj.name] = len(mesh.loop_triangles)
        for vertex, base, z0 in zip(mesh.vertices, original, levels):
            assert vertex.co.xy == base.xy
            assert abs(vertex.co.z - base.z - max(0, base.z - z0) * (scale - 1)) < 0.00001
        print(
            name,
            part,
            "root vertices preserved",
            sum(p.z <= z for p, z in zip(original, levels)),
            "triangles",
            len(mesh.loop_triangles),
            flush=True,
        )
assert sum(counts.values()) == 12557
sc["Crop height multiplier"] = scale
sc.camera = bpy.data.objects["04  Lane"]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.camera = sc.camera
            view.region_3d.view_location = Vector((-427, -211, 39))
            view.region_3d.view_distance = 85
            view.region_3d.view_perspective = "CAMERA"
            view.region_3d.view_camera_zoom = 10
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("West Crossing - Taller.blend"))
for name, file in [
    ("04  Lane", "Tall-Lane"),
    ("01  Wheat detail", "Tall-Wheat"),
    ("03  Corn detail", "Tall-Corn"),
    ("05  Overhead", "Tall-Overhead"),
]:
    sc.camera = bpy.data.objects[name]
    sc.render.filepath = os.path.abspath(file + ".png")
    bpy.ops.render.render(write_still=True)
